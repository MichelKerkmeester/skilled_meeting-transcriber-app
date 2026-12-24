// ───────────────────────────────────────────────────────────────
// MODULE: Veil Provenance Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing

/// Every file ported from Veil carries one standalone comment line naming its primary Veil
/// source file and line range, and the provenance record lists each ported file with that
/// source. These checks fail when a registered ported file lacks the line, when a line is
/// malformed, and when the live tree drifts from the registry or the recorded licence basis.
@Suite("Veil provenance")
struct VeilProvenanceTests {
    private static let linePattern = #"^// Veil source: Sources/Veil/[A-Za-z0-9_./-]+\.swift lines ([1-9][0-9]*)-([1-9][0-9]*)$"#
    private static let lineStart = "// Veil source"

    struct RegistryEntry: Equatable {
        let path: String
        let source: String
    }

    // MARK: - Record and source paths

    /// The test sits four folders deep inside the app folder, so four parents reach `app/`.
    private static var appURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static var repoURL: URL { appURL.deletingLastPathComponent() }
    private static var recordURL: URL { appURL.appendingPathComponent("design-system/styles/veil-provenance.md") }
    private static var sourcesURL: URL { appURL.appendingPathComponent("native/sources") }

    private static func recordText() throws -> String {
        try String(contentsOf: recordURL, encoding: .utf8)
    }

    // MARK: - Readers

    /// Reads the ported file registry between its markers. A missing marker or a row that is not
    /// exactly two cells returns nil, so a broken registry stays loud rather than reading short.
    static func registryEntries(in record: String) -> [RegistryEntry]? {
        let lines = record.components(separatedBy: "\n")
        guard
            let start = lines.firstIndex(where: { $0.contains("<!-- veil-files:start -->") }),
            let end = lines.firstIndex(where: { $0.contains("<!-- veil-files:end -->") }),
            start < end
        else { return nil }

        var entries: [RegistryEntry] = []
        var headerSeen = false
        for line in lines[(start + 1)..<end] {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            let cells = tableCells(trimmed)
            guard cells.count == 2 else { return nil }
            if cells.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0 == "-" || $0 == ":" } }) { continue }
            if !headerSeen, cells[0].lowercased() == "ported file" {
                headerSeen = true
                continue
            }
            guard headerSeen else { return nil }
            entries.append(RegistryEntry(path: clean(cells[0]), source: clean(cells[1])))
        }
        return entries
    }

    /// The provenance lines in a source text, trimmed and in file order.
    static func provenanceLines(in text: String) -> [String] {
        text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.hasPrefix(lineStart) }
    }

    /// Nil when a line matches the convention, otherwise the reason it does not.
    static func lineError(_ line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard let groups = captures(linePattern, in: trimmed).first,
              groups.count == 2,
              let start = Int(groups[0]),
              let end = Int(groups[1])
        else {
            return "malformed provenance line: \(trimmed)"
        }
        guard end >= start else {
            return "line range \(start)-\(end) ends before it starts"
        }
        return nil
    }

    /// Findings for every Veil provenance line in one source file. A file with no line is not a
    /// finding here, because only the registry says which files are ported.
    static func sourceFindings(path: String, text: String) -> [String] {
        let lines = provenanceLines(in: text)
        if lines.isEmpty { return [] }
        if lines.count > 1 {
            return ["\(path): carries \(lines.count) Veil provenance lines, expected one"]
        }
        if let error = lineError(lines[0]) {
            return ["\(path): \(error)"]
        }
        return []
    }

    /// Findings for the registry against the files it names. A missing file, a missing line, a
    /// malformed line or a line naming another source all fail.
    static func registryFindings(entries: [RegistryEntry], files: [String: String]) -> [String] {
        var findings: [String] = []
        for entry in entries {
            let expected = "\(lineStart): \(entry.source)"
            if let error = lineError(expected) {
                findings.append("\(entry.path): registry source \(entry.source) is invalid: \(error)")
                continue
            }
            guard let text = files[entry.path] else {
                findings.append("\(entry.path): registered ported file is missing")
                continue
            }
            let lines = provenanceLines(in: text)
            guard !lines.isEmpty else {
                findings.append("\(entry.path): missing the Veil provenance line for \(entry.source)")
                continue
            }
            if let first = sourceFindings(path: entry.path, text: text).first {
                findings.append(first)
                continue
            }
            if lines[0] != expected {
                findings.append("\(entry.path): provenance line names \(lines[0]), expected \(expected)")
            }
        }
        return findings
    }

    // MARK: - Tests

    @Test("a registered ported file without the provenance line fails and with it passes")
    func missingLineIsReported() {
        let entry = RegistryEntry(
            path: "native/sources/native-app/sample-port.swift",
            source: "Sources/Veil/Urgency.swift lines 112-259"
        )
        let path = entry.path
        let without = [
            // A header and imports prove the file exists but carries no line.
            path: "// sample port\n// SPDX-License-Identifier: Apache-2.0\nimport SwiftUI\n",
        ]
        let findings = Self.registryFindings(entries: [entry], files: without)
        #expect(findings.count == 1)
        #expect(findings[0].contains("missing the Veil provenance line"))

        let with = [
            path: """
            // ───────────────────────────────────────────────────────────────
            // MODULE: Sample Port
            // ───────────────────────────────────────────────────────────────
            // SPDX-License-Identifier: Apache-2.0
            // Veil source: Sources/Veil/Urgency.swift lines 112-259
            import SwiftUI
            """,
        ]
        #expect(Self.registryFindings(entries: [entry], files: with).isEmpty)
    }

    @Test("a provenance line that breaks the convention is reported")
    func malformedLineIsReported() {
        let cases = [
            "// Veil source: Sources/Veil/Urgency.swift line 112",
            "// Veil source: Urgency.swift lines 112-259",
            "// Veil source: Sources/Veil/Urgency.swift lines 0-259",
            "// Veil source: Sources/Veil/Urgency.swift lines 259-112",
            "// Veil source: Sources/Veil/Urgency.swift lines 1-2 extra",
            "// Veil source: Sources/Veil/Urgency.swift:112-259",
            "// Veil source: Sources/Other/Urgency.swift lines 112-259",
        ]
        for line in cases {
            #expect(Self.lineError(line) != nil, "accepted malformed line: \(line)")
            #expect(!Self.sourceFindings(path: "sample.swift", text: "\(line)\n").isEmpty)
        }
        let twoLines = """
        // Veil source: Sources/Veil/Urgency.swift lines 112-259
        // Veil source: Sources/Veil/OverlayView.swift lines 1-10
        """
        let findings = Self.sourceFindings(path: "sample.swift", text: twoLines)
        #expect(findings.count == 1)
        #expect(findings[0].contains("expected one"))
        #expect(Self.lineError("// Veil source: Sources/Veil/Urgency.swift lines 112-259") == nil)
    }

    @Test("the provenance record names the licence basis and the line convention")
    func recordNamesLicenceBasis() throws {
        let record = try Self.recordText()
        for needle in [
            "specs/system/context/repositories/veil-main",
            "2026-12-17",
            "LICENSE",
            "// Veil source: Sources/Veil/",
            "Apache-2.0",
        ] {
            #expect(record.contains(needle), "the provenance record does not name \(needle)")
        }
        let entries = try #require(Self.registryEntries(in: record))
        #expect(entries.isEmpty || entries.allSatisfy { $0.path.hasSuffix(".swift") })

        #expect(Self.registryEntries(in: "no table markers") == nil)
        let broken = """
        <!-- veil-files:start -->
        | Ported file | Veil source |
        | --- | --- |
        | one | two | three |
        <!-- veil-files:end -->
        """
        #expect(Self.registryEntries(in: broken) == nil)
    }

    @Test("the live tree carries only well-formed provenance lines and every registered file has one")
    func liveTreeMatchesRegistry() throws {
        let record = try Self.recordText()
        let entries = try #require(Self.registryEntries(in: record))

        var files: [String: String] = [:]
        for entry in entries where files[entry.path] == nil {
            let direct = Self.repoURL.appendingPathComponent(entry.path)
            let relativeToApp = entry.path.hasPrefix("app/") ? String(entry.path.dropFirst(4)) : entry.path
            let alternate = Self.appURL.appendingPathComponent(relativeToApp)
            let url = FileManager.default.fileExists(atPath: direct.path) ? direct : alternate
            if let text = try? String(contentsOf: url, encoding: .utf8) { files[entry.path] = text }
        }
        let registryProblems = Self.registryFindings(entries: entries, files: files)
        #expect(registryProblems.isEmpty, "\(registryProblems.joined(separator: "; "))")

        let root = Self.sourcesURL
        let paths = try FileManager.default.subpathsOfDirectory(atPath: root.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        var marked: [String] = []
        var findings: [String] = []
        for path in paths {
            guard let text = try? String(contentsOf: root.appendingPathComponent(path), encoding: .utf8),
                  text.contains(Self.lineStart) else { continue }
            marked.append(path)
            findings.append(contentsOf: Self.sourceFindings(path: path, text: text))
        }
        #expect(findings.isEmpty, "\(findings.joined(separator: "; "))")
        print("VEIL-PROVENANCE registered=\(entries.count) marked=\(marked.count)")
    }

    // MARK: - Helpers

    private static func tableCells(_ row: String) -> [String] {
        var cells = row.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        if cells.first?.isEmpty == true { cells.removeFirst() }
        if cells.last?.isEmpty == true { cells.removeLast() }
        return cells
    }

    private static func clean(_ cell: String) -> String {
        var value = cell.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("`") { value.removeFirst() }
        if value.hasSuffix("`") { value.removeLast() }
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func captures(_ pattern: String, in text: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).map { match in
            (1..<match.numberOfRanges).compactMap { index in
                Range(match.range(at: index), in: text).map { String(text[$0]) }
            }
        }
    }
}
