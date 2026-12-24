// ───────────────────────────────────────────────────────────────
// MODULE: Nemotron35 Model Store
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. NEMOTRON35 MODEL STORE
/// The shared on-disk Nemotron 3.5 model store used by the app and CLI.
///
/// The app's RNNT engine and FluidAudio's multilingual manager can both load
/// this top-level CoreML layout. Keeping the downloader and path here prevents
/// the two products from maintaining separate copies of the same model.
public enum Nemotron35ModelStore {
    public static let repoID = ModelSourceTable.nemotron35Multilingual
    public static let variantPath = "multilingual/2240ms"
    public static let cacheRelativePath = ".cache/transcriber/models/nemotron35-multilingual-2240ms"
    public static let requiredFileRelativePath = "encoder.mlmodelc/coremldata.bin"
    public static let requiredFileRelativePaths = [
        "encoder.mlmodelc/analytics/coremldata.bin",
        "encoder.mlmodelc/coremldata.bin",
        "encoder.mlmodelc/model.mil",
        "encoder.mlmodelc/weights/weight.bin",
        "decoder.mlmodelc/analytics/coremldata.bin",
        "decoder.mlmodelc/coremldata.bin",
        "decoder.mlmodelc/model.mil",
        "decoder.mlmodelc/weights/weight.bin",
        "joint.mlmodelc/analytics/coremldata.bin",
        "joint.mlmodelc/coremldata.bin",
        "joint.mlmodelc/model.mil",
        "joint.mlmodelc/weights/weight.bin",
        "preprocessor.mlmodelc/analytics/coremldata.bin",
        "preprocessor.mlmodelc/coremldata.bin",
        "preprocessor.mlmodelc/model.mil",
        "preprocessor.mlmodelc/weights/weight.bin",
        "metadata.json",
        "tokenizer.json",
    ]

    public static func cacheDirectory(fileManager: FileManager = .default) -> URL {
        fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent(cacheRelativePath, isDirectory: true)
    }

    public static func revisionFileURL(fileManager: FileManager = .default) -> URL {
        cacheDirectory(fileManager: fileManager).appendingPathComponent(".revision")
    }

    public static func isModelDownloaded(fileManager: FileManager = .default) -> Bool {
        let directory = cacheDirectory(fileManager: fileManager)
        return requiredFileRelativePaths.allSatisfy { relativePath in
            let url = directory.appendingPathComponent(relativePath)
            guard let attributes = try? fileManager.attributesOfItem(atPath: url.path),
                  let type = attributes[.type] as? FileAttributeType,
                  type == .typeRegular else {
                return false
            }
            return true
        }
    }

    /// Ensure the app-compatible multilingual/2240ms model exists locally.
    /// Existing files are reused, so an interrupted download can resume.
    @discardableResult
    public static func ensureDownloaded(
        progress: ((Double, String?) -> Void)? = nil,
        progressSnapshot: ModelDownloadProgressHandler? = nil
    ) async throws -> URL {
        let directory = cacheDirectory()
        if isModelDownloaded() {
            return directory
        }

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        progress?(0.0, "Downloading Nemotron 3.5 model...")

        let (revision, manifest) = try await resolveManifest()
        try await ModelDownloadCoordinator.shared.download(manifest, to: directory) { snapshot in
            progress?(snapshot.fractionCompleted ?? 0, "Downloading Nemotron 3.5 model...")
            progressSnapshot?(snapshot)
        }

        recordInstalledRevision(revision)
        progress?(1.0, "Nemotron 3.5 model ready")
        return directory
    }

    /// Asks for the commit first and lists the files of that commit, so the files,
    /// their digests and the recorded revision belong together when the repository
    /// changes during a download.
    public static func resolveManifest(
        configuration: URLSessionConfiguration = .default
    ) async throws -> (revision: String, manifest: ModelDownloadManifest) {
        guard let revision = await fetchRemoteRevision(session: URLSession(configuration: configuration)) else {
            // A paused download ends here too, and is not a failure.
            try Task.checkCancellation()
            throw HuggingFaceModelManifestError.invalidResponse(repoID)
        }
        let artifacts = Set(requiredFileRelativePaths.compactMap { $0.split(separator: "/").first.map(String.init) })
        let manifest = try await HuggingFaceModelManifestResolver(configuration: configuration).resolve(
            modelID: repoID,
            repository: repoID,
            revision: revision,
            selections: [HuggingFaceModelSelection(remoteDirectory: variantPath, includedPaths: artifacts)]
        )
        return (revision, manifest)
    }

    /// The Hugging Face commit currently backing the shared model repository.
    public static func fetchRemoteRevision(session: URLSession = .shared) async -> String? {
        guard let url = URL(string: "https://huggingface.co/api/models/\(repoID)") else {
            return nil
        }
        guard let (data, response) = try? await session.data(from: url),
              let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let revision = object["sha"] as? String
        else {
            return nil
        }
        return revision
    }

    public static func installedRevision(fileManager: FileManager = .default) -> String? {
        guard let value = try? String(
            contentsOf: revisionFileURL(fileManager: fileManager),
            encoding: .utf8
        ) else {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    public static func recordInstalledRevision(
        _ revision: String,
        fileManager: FileManager = .default
    ) {
        try? revision.write(
            to: revisionFileURL(fileManager: fileManager),
            atomically: true,
            encoding: .utf8
        )
    }
}
