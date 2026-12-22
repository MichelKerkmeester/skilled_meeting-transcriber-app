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
    var sizeLabel: String { "~" + ByteCountFormatter.string(fromByteCount: modelByteCount, countStyle: .file) }
    var downloadSizeLabel: String { "~" + ByteCountFormatter.string(fromByteCount: files.compactMap(\.expectedByteCount).reduce(0, +), countStyle: .file) }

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

    static let gemma = Self(ModelSourceTable.gemma4CleanupLiteRT, "ce4656b3be4788e48d7b8e2b4fbfaef77c31d939", [
        (ModelSourceTable.gemma4CleanupLiteRTFile, 2_946_098_832, "4d907d149a49c6b25c388b54e2e6b86bf34d50ba7f5bc78182ddf6350a1a7230")
    ])
    static let lfm = Self(ModelSourceTable.lfm25CleanupGGUF, "9f8b4e25", [
        (ModelSourceTable.lfm25CleanupGGUFFile, 730_898_432, "da13d32708d27d29446c895314e50aa7fb700b76460057fed2ad773e9fa9c258"),
        ("LICENSE", 10_644, "61d7e939a05911c765b7e98ffaa1ab5ca6c0174a65350766c25cb10197d19fc8")
    ])
    static let qwen08 = Self(ModelSourceTable.qwen08CleanupV12GGUF, "0e6b7446a64b170881bfe1af4b3ba892d18ecf3a", [
        ("qwen35-0.8b-cleanup-v12-Q4_K_M.gguf", 529_296_832, "3e3eabc91542e66f672230b7361917f5fa3a1e06ace61e8157c7a34d121abf8a")
    ])
    static let qwen = Self(ModelSourceTable.qwen2BCleanupV12GGUF, "e35af097", [
        ("qwen35-2b-cleanup-v12-Q4_K_M.gguf", 1_274_396_096, "2d59d2118170e0170fa294d71eba0a701c4f26063f284f68a8bed880322c4143")
    ])
}
