// ───────────────────────────────────────────────────────────────
// MODULE: Managed Cleanup Model
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CryptoKit
import Foundation
import TranscriberCore

/// Immutable, checksum-pinned model artifacts. Validation also applies to local testing overrides.
struct ManagedCleanupModel: Sendable {
    let repoID: String
    let revision: String
    let files: [ModelDownloadFile]
    let modelByteCount: Int64

    var modelFilename: String { files[0].relativePath }
    var sizeLabel: String { "~" + Self.sizeText(fromByteCount: modelByteCount) }
    var downloadSizeLabel: String { "~" + Self.sizeText(fromByteCount: files.compactMap(\.expectedByteCount).reduce(0, +)) }

    /// ByteCountFormatter marks the decimals the way the region of the Mac does. The catalog
    /// writes every size with a point, like the labels standing beside these, so the mark is
    /// written as a point here too and a label reads the same on every Mac.
    private static func sizeText(fromByteCount byteCount: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
            .replacingOccurrences(of: ",", with: ".")
    }

    init(_ repoID: String, _ revision: String, _ artifacts: [(String, Int64, String)]) {
        precondition(!artifacts.isEmpty, "A cleanup release must include its model artifact first.")
        modelByteCount = artifacts[0].1
        self.repoID = repoID
        self.revision = revision
        files = artifacts.enumerated().map { index, artifact in
            ModelDownloadFile(relativePath: artifact.0,
                remoteURL: ModelSourceTable.fileURL(repository: repoID, revision: revision, index: index, path: artifact.0),
                expectedByteCount: artifact.1, sha256: artifact.2)
        }
    }

    func manifest(id: String) -> ModelDownloadManifest {
        ModelDownloadManifest(id: id, version: revision, files: files, maximumConcurrency: 1)
    }

    func isPresent(at directory: URL) -> Bool {
        files.allSatisfy { file in
            guard let attrs = try? FileManager.default.attributesOfItem(atPath: directory.appendingPathComponent(file.relativePath).path),
                  attrs[.type] as? FileAttributeType == .typeRegular else { return false }
            return (attrs[.size] as? NSNumber)?.int64Value == file.expectedByteCount
        }
    }

    func validate(modelURL: URL) throws {
        for (index, file) in files.enumerated() {
            let url = index == 0 ? modelURL : modelURL.deletingLastPathComponent().appendingPathComponent(file.relativePath)
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            guard attrs[.type] as? FileAttributeType == .typeRegular,
                  (attrs[.size] as? NSNumber)?.int64Value == file.expectedByteCount else {
                throw NSError(domain: "ManagedCleanupModel", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid size or file type: \(file.relativePath)"])
            }
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            var hash = SHA256()
            while let data = try handle.read(upToCount: 1024 * 1024), !data.isEmpty { hash.update(data: data) }
            guard hash.finalize().map({ String(format: "%02x", $0) }).joined() == file.sha256 else {
                throw NSError(domain: "ManagedCleanupModel", code: 2, userInfo: [NSLocalizedDescriptionKey: "SHA-256 mismatch: \(file.relativePath)"])
            }
        }
    }

    static let qwen08 = Self(ModelSourceTable.qwen08CleanupV12GGUF, "0e6b7446a64b170881bfe1af4b3ba892d18ecf3a", [
        ("qwen35-0.8b-cleanup-v12-Q4_K_M.gguf", 529_296_832, "3e3eabc91542e66f672230b7361917f5fa3a1e06ace61e8157c7a34d121abf8a")
    ])
    static let qwen = Self(ModelSourceTable.qwen2BCleanupV12GGUF, "e35af097", [
        ("qwen35-2b-cleanup-v12-Q4_K_M.gguf", 1_274_396_096, "2d59d2118170e0170fa294d71eba0a701c4f26063f284f68a8bed880322c4143")
    ])
    static let qwen35Basic = Self(ModelSourceTable.qwen35Basic, "6ab461498e2023f6e3c1baea90a8f0fe38ab64d0", [
        ("Qwen3.5-0.8B-Q4_K_M.gguf", 532_517_120, "bd258782e35f7f458f8aced1adc053e6e92e89bc735ba3be89d38a06121dc517")
    ])
    static let s1Mini = Self(ModelSourceTable.s1Mini, "34add00a48a2e5d24e5a4ee5405a99620a3a240c", [
        ("s1-mini-q4_k_m.gguf", 484_219_808, "3b41ebe2502cbd03e811d5d16b022f5ab551eda58d62597d152f89535003c634")
    ])
    /// The first published build. The app followed the newest build before it
    /// pinned one, so a person can still have this file, and it keeps working.
    static let s1MiniFirstBuild = Self(ModelSourceTable.s1Mini, "35b0de04181736dc0d8ec1c4cf4c649b952fd407", [
        ("s1-mini-q4_k_m.gguf", 484_219_776, "459d4a5aad2a7af1ea294845ed32b369c4e6afe08d5b22757e1ade4e549a7bd9")
    ])

    /// Accepts the file when it is one of the known builds. The size picks the
    /// build, so the file is hashed once.
    static func validate(modelURL: URL, anyOf builds: [ManagedCleanupModel]) throws {
        let size = (try FileManager.default.attributesOfItem(atPath: modelURL.path)[.size] as? NSNumber)?.int64Value
        guard let build = builds.first(where: { $0.modelByteCount == size }) ?? builds.first else { return }
        try build.validate(modelURL: modelURL)
    }
}
