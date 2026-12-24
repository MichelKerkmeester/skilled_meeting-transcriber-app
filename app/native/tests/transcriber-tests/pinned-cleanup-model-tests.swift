// ───────────────────────────────────────────────────────────────
// MODULE: Pinned Cleanup Model Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CryptoKit
import Foundation
import Testing
@testable import TranscriberApp

/// S1-mini and Qwen Basic Cleanup once came from a moving branch, and only the
/// first four bytes of the file were checked.
@Suite("Pinned cleanup models")
struct PinnedCleanupModelTests {
    private func isHex(_ text: String, count: Int) -> Bool {
        text.count == count && text.allSatisfy { "0123456789abcdef".contains($0) }
    }

    @Test("every offered cleanup model comes from one fixed build with size and digest")
    func offeredModelsArePinned() throws {
        for option in PostProcessorOption.all {
            let build = try #require(option.cleanupSlot?.bundled.artifact ?? option.pinnedBuilds.first, "\(option.id)")
            #expect(build.files.allSatisfy { ($0.expectedByteCount ?? 0) > 0 && isHex($0.sha256 ?? "", count: 64) })
            #expect(!option.downloadURL.absoluteString.contains("/resolve/main/"))
            #expect(option.downloadURL == build.files[0].remoteURL)
            #expect(option.filename == build.modelFilename)
        }
        for option in [PostProcessorOption.s1Mini, .qwen35_0_8b] {
            for build in option.pinnedBuilds {
                #expect(isHex(build.revision, count: 40))
                #expect(build.modelFilename == option.filename)
            }
            // A known total lets the free space check run before the download.
            #expect(option.pinnedBuilds[0].manifest(id: option.id).totalExpectedByteCount == option.pinnedBuilds[0].modelByteCount)
        }
    }

    @Test("a known build loads, a damaged file of the same size does not")
    func validatesInstalledFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".gguf")
        defer { try? FileManager.default.removeItem(at: url) }
        func build(_ text: String) -> ManagedCleanupModel {
            let digest = SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
            return ManagedCleanupModel("test/model", "pin", [("model.gguf", Int64(text.utf8.count), digest)])
        }
        let builds = [build("GGUF-new-build"), build("GGUF-old")]

        for known in ["GGUF-new-build", "GGUF-old"] {
            try Data(known.utf8).write(to: url)
            try ManagedCleanupModel.validate(modelURL: url, anyOf: builds)
        }
        // The header is intact in both, which is all the old check looked at.
        for damaged in ["GGUF-new-bu1ld", "GGUF-other-size"] {
            try Data(damaged.utf8).write(to: url)
            #expect(throws: (any Error).self) { try ManagedCleanupModel.validate(modelURL: url, anyOf: builds) }
        }
    }
}
