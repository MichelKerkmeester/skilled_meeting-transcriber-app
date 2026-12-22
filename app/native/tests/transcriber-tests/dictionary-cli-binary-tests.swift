// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary CLI Binary Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing

private final class DictionaryCLIBinaryTestBundle: NSObject {}

/// Runs the built `transcriber-cli` the way an agent does, so a dictionary refusal is tested at the
/// process boundary: the exit status and the failure envelope on stdout, not the in-process
/// error. Every call names a temporary support folder of its own, so nothing reaches the
/// operator's settings.
@Suite("Dictionary CLI binary", .serialized)
struct DictionaryCLIBinaryTests {
    private struct Result {
        let code: Int32
        let stdout: String
        let stderr: String
        var json: [String: Any]? {
            (try? JSONSerialization.jsonObject(with: Data(stdout.utf8))) as? [String: Any]
        }
    }

    private func runCLI(_ arguments: [String], supportDir: URL) throws -> Result {
        let directory = Bundle(for: DictionaryCLIBinaryTestBundle.self).bundleURL.deletingLastPathComponent()
        let binary = directory.appendingPathComponent("transcriber-cli")
        try #require(FileManager.default.isExecutableFile(atPath: binary.path))
        let process = Process(), output = Pipe(), errors = Pipe()
        process.executableURL = binary
        process.arguments = ["dictionary"] + arguments + ["--support-dir", supportDir.path]
        var env = ProcessInfo.processInfo.environment
        env.removeValue(forKey: "TRANSCRIBER_DB_PATH")
        env.removeValue(forKey: "TRANSCRIBER_SUPPORT_DIR")
        process.environment = env
        process.standardOutput = output
        process.standardError = errors
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        let stderr = errors.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return Result(
            code: process.terminationStatus,
            stdout: String(decoding: data, as: UTF8.self),
            stderr: String(decoding: stderr, as: UTF8.self)
        )
    }

    /// A support folder whose config.json holds an empty stored dictionary, so a refusal comes
    /// from the command and not from a missing file.
    private func withSupport<T>(_ body: (URL) throws -> T) throws -> T {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-dictionary-binary-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        try Data("{\n  \"custom_words\" : []\n}\n".utf8).write(to: support.appendingPathComponent("config.json"))
        return try body(support)
    }

    @Test("a word the dictionary does not hold exits 3 with not_found in the failure envelope")
    func unknownWordExitsNotFound() throws {
        try withSupport { support in
            let result = try runCLI(["show", "Nosuchword"], supportDir: support)
            #expect(result.code == 3, "exit \(result.code), stdout \(result.stdout), stderr \(result.stderr)")
            let json = try #require(result.json, "stdout holds one JSON envelope: \(result.stdout) \(result.stderr)")
            #expect(json["ok"] as? Bool == false)
            #expect((json["command"] as? String)?.contains("dictionary show Nosuchword") == true)
            let error = try #require(json["error"] as? [String: Any])
            #expect(error["code"] as? String == "not_found")
            let meta = try #require(json["meta"] as? [String: Any])
            #expect(meta["schemaVersion"] as? Int == 1)
        }
    }

    @Test("a flag value the command refuses exits 4 with invalid_input in the failure envelope")
    func refusedFlagValueExitsInvalidInput() throws {
        try withSupport { support in
            let result = try runCLI(["list", "--sort", "sideways"], supportDir: support)
            #expect(result.code == 4, "exit \(result.code), stdout \(result.stdout), stderr \(result.stderr)")
            let json = try #require(result.json, "stdout holds one JSON envelope: \(result.stdout) \(result.stderr)")
            #expect(json["ok"] as? Bool == false)
            let error = try #require(json["error"] as? [String: Any])
            #expect(error["code"] as? String == "invalid_input")
        }
    }
}
