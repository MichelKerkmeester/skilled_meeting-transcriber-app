// ───────────────────────────────────────────────────────────────
// MODULE: Native Dropdown Guard Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
import Foundation
import Testing
@testable import MuesliNativeApp

/// Every menu, pop-up button, pull-down and picker list in the app is the Menu panel. This
/// scans the app target for native dropdowns and fails on any match outside the allowlist.
/// The allowlist only shrinks as each conversion lands. The menu bar menus stay native because
/// the system draws the menu bar, and the content popovers that remain are cards and editors,
/// not choice lists, as the conversion map records.
@Suite("Native dropdown guard")
struct NativeDropdownGuardTests {
    enum Pattern: String, CaseIterable {
        case appKitMenu
        case popUpButton
        case swiftUIMenu
        case picker
        case pickerStyleMenu
        case popover
        case datePicker
        case statusItemMenu

        var regex: String {
            switch self {
            case .appKitMenu: return #"NSMenu\("#
            case .popUpButton: return #"NSPopUpButton"#
            case .swiftUIMenu: return #"\bMenu\s*[\{\(]"#
            case .picker: return #"\bPicker\s*\("#
            case .pickerStyleMenu: return #"\.pickerStyle\(\.menu\)"#
            case .popover: return #"\.popover\("#
            case .datePicker: return #"\bDatePicker\("#
            case .statusItemMenu: return #"statusItem\.menu\s*="#
            }
        }
    }

    /// The offenders still to convert, by pattern and file. Each conversion commit removes its
    /// own entries, and the test fails on a new one and on a stale entry alike.
    static let allowlist: [Pattern: [String: Int]] = [
        .appKitMenu: ["app-delegate.swift": 6, "meeting-notification-controller.swift": 1, "status-bar-controller.swift": 8],
        .popUpButton: ["meeting-exporter.swift": 2, "settings-view.swift": 5],
        .swiftUIMenu: [
            "activity-list-components.swift": 1, "dictations-view.swift": 1, "dictionary-view.swift": 2,
            "global-search-panel.swift": 1, "meeting-chat-view.swift": 1, "meeting-detail-view.swift": 10,
            "meeting-dropped-speaker-names-view.swift": 1, "meeting-now-overlay-view.swift": 1,
            "meeting-participants-view.swift": 2, "meeting-recording-player-view.swift": 1,
            "meetings-view.swift": 1, "models-list-layout.swift": 1, "models-view.swift": 1,
            "muesli-inline-table.swift": 1, "people-view.swift": 1, "settings-view.swift": 1,
            "target-application-icon-view.swift": 2, "time-turner-recap-view.swift": 2,
            "time-turner-todos-view.swift": 1, "time-turner-view.swift": 1,
        ],
        .picker: [
            "feedback-capture-view.swift": 1, "meeting-chat-scope-picker.swift": 1, "meeting-media-view.swift": 1,
            "models-view.swift": 2, "notch-instruction-preview.swift": 1, "time-turner-view.swift": 1,
        ],
        .pickerStyleMenu: ["models-view.swift": 10],
        .popover: [
            "dictionary-view.swift": 3, "insights-view.swift": 1, "meeting-chat-view.swift": 2,
            "meeting-detail-view.swift": 2, "meeting-list-item-view.swift": 1, "meeting-participants-view.swift": 2,
            "meeting-speaker-assignment-view.swift": 1, "meeting-templates-view.swift": 1,
            "time-turner-page.swift": 1, "time-turner-recap-view.swift": 2, "time-turner-view.swift": 1,
        ],
        .datePicker: ["meeting-chat-scope-picker.swift": 2, "time-turner-page.swift": 1, "time-turner-view.swift": 2],
        .statusItemMenu: ["status-bar-controller.swift": 1],
    ]

    static func sources() throws -> [String: String] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        var result: [String: String] = [:]
        for path in paths {
            result[path] = try String(contentsOf: folder.appendingPathComponent(path), encoding: .utf8)
        }
        return result
    }

    static func counts(in sources: [String: String]) -> [Pattern: [String: Int]] {
        var result: [Pattern: [String: Int]] = [:]
        for pattern in Pattern.allCases {
            guard let expression = try? NSRegularExpression(pattern: pattern.regex) else { continue }
            var perFile: [String: Int] = [:]
            for (path, text) in sources {
                var count = 0
                for line in text.components(separatedBy: "\n") where !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                    let range = NSRange(line.startIndex..., in: line)
                    if expression.firstMatch(in: line, range: range) != nil { count += 1 }
                }
                if count > 0 { perFile[path] = count }
            }
            result[pattern] = perFile
        }
        return result
    }

    static func findings(in sources: [String: String], allowlist: [Pattern: [String: Int]]) -> [String] {
        var findings: [String] = []
        let actual = counts(in: sources)
        for pattern in Pattern.allCases {
            let expected = allowlist[pattern] ?? [:]
            let found = actual[pattern] ?? [:]
            for (path, count) in found.sorted(by: { $0.key < $1.key }) {
                let allowed = expected[path] ?? 0
                if count > allowed {
                    findings.append("\(pattern.rawValue): \(path) has \(count), allowlist allows \(allowed)")
                } else if count < allowed {
                    findings.append("\(pattern.rawValue): \(path) has \(count), allowlist is stale at \(allowed)")
                }
            }
            for (path, allowed) in expected.sorted(by: { $0.key < $1.key }) where (found[path] ?? 0) < allowed {
                if !findings.contains(where: { $0.hasPrefix("\(pattern.rawValue): \(path) ") }) {
                    findings.append("\(pattern.rawValue): \(path) allowlist is stale at \(allowed)")
                }
            }
        }
        return findings
    }

    @Test("A probe source with a native dropdown fails, and a clean source passes")
    func probe() {
        let probe = [
            "probe-view.swift": """
            struct ProbeView: View {
                var body: some View {
                    Menu { Button("One") {} } label: { Text("Open") }
                }
            }
            """,
        ]
        let probeFindings = Self.findings(in: probe, allowlist: [:])
        #expect(probeFindings.contains { $0.contains("probe-view.swift") && $0.contains("swiftUIMenu") })
        #expect(Self.findings(in: ["clean-view.swift": "Text(\"ok\")"], allowlist: [:]).isEmpty)
    }

    @Test("No native dropdown exists in the app target outside the shrinking allowlist")
    func noNativeDropdowns() throws {
        let findings = Self.findings(in: try Self.sources(), allowlist: Self.allowlist)
        for finding in findings { Issue.record(Comment(rawValue: finding)) }
        #expect(findings.isEmpty)
    }
}
