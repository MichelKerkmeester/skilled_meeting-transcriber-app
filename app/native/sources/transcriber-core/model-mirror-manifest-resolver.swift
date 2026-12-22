// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Model Mirror Manifest Resolver
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import CryptoKit
import Foundation

// MARK: - 2. TRANSCRIBER MODEL MIRROR
/// A pinned, public Transcriber model manifest hosted at the trusted asset origin.
///
/// The manifest is immutable for a released app build. It supplies the exact
/// files, sizes, and checksums used by the existing resumable downloader.
public struct TranscriberModelMirror: Hashable, Sendable {
    public let manifestURL: URL
    /// The digest this build pins. A manifest with any other bytes is refused before it is read.
    public let sha256: String

    public init(manifestURL: URL, sha256: String) {
        self.manifestURL = manifestURL
        self.sha256 = sha256
    }
}

// MARK: - 3. TRANSCRIBER MODEL MIRROR MANIFEST ERROR
/// Errors raised while validating a Transcriber-hosted model manifest.
public enum TranscriberModelMirrorManifestError: Error, LocalizedError, Sendable {
    case untrustedManifestURL(URL)
    case invalidHTTPStatus(Int, URL)
    case digestMismatch(URL)
    case invalidManifest(URL)
    case unexpectedFormat(String)
    case unexpectedModelID(expected: String, actual: String)
    case invalidVersion
    case invalidFile(String)
    case duplicatePath(String)

    public var errorDescription: String? {
        switch self {
        case .untrustedManifestURL(let url):
            return "The model mirror manifest is not hosted at the trusted asset origin: \(url.host ?? url.absoluteString)"
        case .invalidHTTPStatus(let status, _):
            return "The model mirror returned HTTP \(status)"
        case .digestMismatch:
            return "The model mirror manifest does not match the version this app was built for"
        case .invalidManifest:
            return "The model mirror returned an invalid manifest"
        case .unexpectedFormat(let format):
            return "The model mirror manifest has an unsupported format: \(format)"
        case .unexpectedModelID(let expected, let actual):
            return "The model mirror manifest is for \(actual), not \(expected)"
        case .invalidVersion:
            return "The model mirror manifest has no immutable version"
        case .invalidFile(let path):
            return "The model mirror has an invalid file entry: \(path)"
        case .duplicatePath(let path):
            return "The model mirror lists \(path) more than once"
        }
    }
}

// MARK: - 4. TRANSCRIBER MODEL MIRROR MANIFEST RESOLVER
/// Resolves the project's immutable model manifests into downloader manifests.
///
/// A manifest is read only from the pinned release of the project's own repository and only when
/// its bytes match the digest compiled into the app. Its files are assets of that same release
/// that carry the manifest's own model name, so a manifest cannot point a client at another host
/// or another model. The release host redirects to its storage, which the digests make safe.
public final class TranscriberModelMirrorManifestResolver: @unchecked Sendable {
    public static let shared = TranscriberModelMirrorManifestResolver()

    private let session: URLSession

    public init(configuration: URLSessionConfiguration = .default) {
        let configuration = configuration.copy() as? URLSessionConfiguration ?? configuration
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 15
        session = URLSession(configuration: configuration)
    }

    public func resolve(
        modelID: String,
        mirror: TranscriberModelMirror,
        maximumConcurrency: Int = 2
    ) async throws -> ModelDownloadManifest {
        guard Self.isTrustedAssetURL(mirror.manifestURL) else {
            throw TranscriberModelMirrorManifestError.untrustedManifestURL(mirror.manifestURL)
        }

        let (data, response) = try await session.data(from: mirror.manifestURL)
        // See the Hugging Face resolver: a completed URLSession request does
        // not by itself mean the enclosing model operation is still wanted.
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse else {
            throw TranscriberModelMirrorManifestError.invalidManifest(mirror.manifestURL)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw TranscriberModelMirrorManifestError.invalidHTTPStatus(http.statusCode, mirror.manifestURL)
        }

        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == mirror.sha256 else { throw TranscriberModelMirrorManifestError.digestMismatch(mirror.manifestURL) }

        let payload: Payload
        do {
            payload = try JSONDecoder().decode(Payload.self, from: data)
        } catch {
            throw TranscriberModelMirrorManifestError.invalidManifest(mirror.manifestURL)
        }
        guard payload.format == "transcriber-model-manifest-v1" else {
            throw TranscriberModelMirrorManifestError.unexpectedFormat(payload.format)
        }
        guard payload.modelID == modelID else {
            throw TranscriberModelMirrorManifestError.unexpectedModelID(
                expected: modelID,
                actual: payload.modelID
            )
        }
        let version = payload.version?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !version.isEmpty else { throw TranscriberModelMirrorManifestError.invalidVersion }

        let assetPrefix = Self.slug(of: mirror.manifestURL) + "__"
        var seenPaths = Set<String>()
        let files = try payload.files.map { entry -> ModelDownloadFile in
            guard Self.isSafeRelativePath(entry.relativePath),
                  entry.bytes > 0,
                  Self.isSHA256(entry.sha256),
                  entry.assetName.hasPrefix(assetPrefix),
                  Self.isSafeAssetName(entry.assetName)
            else {
                throw TranscriberModelMirrorManifestError.invalidFile(entry.relativePath)
            }
            guard seenPaths.insert(entry.relativePath).inserted else {
                throw TranscriberModelMirrorManifestError.duplicatePath(entry.relativePath)
            }
            return ModelDownloadFile(
                relativePath: entry.relativePath,
                remoteURL: ModelSourceTable.mirrorBaseURL.appendingPathComponent(entry.assetName),
                expectedByteCount: entry.bytes,
                sha256: entry.sha256
            )
        }
        guard !files.isEmpty else { throw TranscriberModelMirrorManifestError.invalidManifest(mirror.manifestURL) }

        return ModelDownloadManifest(
            id: modelID,
            version: version,
            files: files.sorted { $0.relativePath < $1.relativePath },
            maximumConcurrency: maximumConcurrency
        )
    }

    private struct Payload: Decodable {
        let format: String
        let modelID: String
        let version: String?
        let files: [File]

        struct File: Decodable {
            let relativePath: String
            let assetName: String
            let bytes: Int64
            let sha256: String
        }
    }

    private static func isTrustedAssetURL(_ url: URL) -> Bool {
        url.deletingLastPathComponent() == ModelSourceTable.mirrorBaseURL
            && url.query == nil
            && url.fragment == nil
            && url.lastPathComponent.hasPrefix("manifest-")
            && url.pathExtension == "json"
    }

    private static func slug(of manifestURL: URL) -> String {
        String(manifestURL.deletingPathExtension().lastPathComponent.dropFirst("manifest-".count))
    }

    private static func isSafeRelativePath(_ path: String) -> Bool {
        let components = path.split(separator: "/", omittingEmptySubsequences: false)
        return !path.isEmpty
            && !path.hasPrefix("/")
            && !path.contains("\\")
            && components.allSatisfy { $0 != "." && $0 != ".." && !$0.isEmpty }
    }

    private static func isSafeAssetName(_ name: String) -> Bool {
        name.unicodeScalars.allSatisfy { $0.isASCII && (CharacterSet.alphanumerics.contains($0) || "-_.".unicodeScalars.contains($0)) }
    }

    private static func isSHA256(_ value: String) -> Bool {
        guard value.utf8.count == 64 else { return false }
        return value.unicodeScalars.allSatisfy { scalar in
            (48...57).contains(scalar.value)
                || (65...70).contains(scalar.value)
                || (97...102).contains(scalar.value)
        }
    }
}
