// ───────────────────────────────────────────────────────────────
// MODULE: Item Context Menu Convention Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Item context menu conventions")
struct ItemContextMenuConventionTests {
    struct Surface {
        let name: String
        let files: [String]
        let hasItemActions: Bool
        let reason: String?
    }

    /// The surveyed surfaces of the app. Every surface with item actions adopts the modifier;
    /// the two without item actions are recorded with their reason.
    static let surfaces: [Surface] = [
        .init(name: "Meetings list row", files: ["meetings-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Today band card", files: ["meetings-today-overview.swift"], hasItemActions: true, reason: nil),
        .init(name: "Activity feed row", files: ["activity-list-components.swift"], hasItemActions: true, reason: nil),
        .init(name: "Dictations row", files: ["activity-list-components.swift"], hasItemActions: true, reason: nil),
        .init(name: "Vidshot row", files: ["activity-list-components.swift"], hasItemActions: true, reason: nil),
        .init(name: "People row", files: ["people-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Person voice sample", files: ["person-voice-detail-view.swift"], hasItemActions: false,
              reason: "No item actions: a sample plays from its person's row, and the row's menu deletes it."),
        .init(name: "Dictionary row", files: ["dictionary-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Models row", files: ["models-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Shortcuts row", files: ["shortcuts-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Chat index row", files: ["meeting-chat-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Chat history row", files: ["meeting-chat-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Composer skill row", files: ["meeting-chat-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Browser folder", files: ["meetings-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Sidebar tab", files: ["sidebar-order.swift"], hasItemActions: true, reason: nil),
        .init(name: "Meeting page", files: ["meeting-detail-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Transcript bubble", files: ["live-transcript-view.swift", "meeting-detail-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Speaker chip", files: ["meeting-speaker-assignment-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Search result row", files: ["global-search-panel.swift"], hasItemActions: true, reason: nil),
        .init(name: "Insights", files: ["insights-view.swift"], hasItemActions: false,
              reason: "No item actions: refresh and share are page buttons only."),
        .init(name: "Meeting template row", files: ["meeting-templates-manager-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Templates page row", files: ["meeting-templates-view.swift"], hasItemActions: true, reason: nil),
        .init(name: "Time Turner rows", files: ["time-turner-view.swift", "time-turner-todos-view.swift", "time-turner-recap-view.swift"],
              hasItemActions: false,
              reason: "No item actions: Time Turner is off by design and its rows carry only filter and mode controls."),
    ]

    /// No native context menu is allowed in the app target. A text range keeps the AppKit
    /// menu, which is not written with the view modifier and stays outside this allowlist.
    static let allowlist: [String: Set<Int>] = [:]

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

    static func nativeMenuFindings(in sources: [String: String],
                                   allowlist: [String: Set<Int>] = [:]) -> [String] {
        var findings: [String] = []
        for path in sources.keys.sorted() {
            guard let text = sources[path] else { continue }
            let lines = text.components(separatedBy: "\n")
            for (offset, line) in lines.enumerated() where line.contains(".contextMenu") {
                if allowlist[path]?.contains(offset + 1) == true { continue }
                findings.append("\(path):\(offset + 1): \(line.trimmingCharacters(in: .whitespaces))")
            }
        }
        return findings
    }

    static func surfaceFindings(in sources: [String: String],
                                table: [Surface]) -> [String] {
        var findings: [String] = []
        for surface in table {
            if surface.hasItemActions {
                for file in surface.files {
                    guard let text = sources[file] else {
                        findings.append("\(file):1: \(surface.name) has no source file")
                        continue
                    }
                    if !text.contains(".muesliItemContextMenu") {
                        findings.append("\(file):1: \(surface.name) has item actions and no .muesliItemContextMenu")
                    }
                }
            } else {
                let reason = surface.reason ?? ""
                if !reason.lowercased().contains("no item actions") {
                    findings.append("\(surface.files.first ?? surface.name):1: \(surface.name) has no item actions reason")
                }
                for file in surface.files where sources[file]?.contains(".muesliItemContextMenu") == true {
                    findings.append("\(file):1: \(surface.name) has no item actions but uses .muesliItemContextMenu")
                }
            }
        }
        return findings
    }

    @Test("A probe file with a native context menu fails naming file and line")
    func probeNativeMenuFails() {
        let probe = [
            "probe-view.swift": """
            struct ProbeView: View {
                var body: some View {
                    row.contextMenu { Button("Edit") {} }
                }
            }
            """,
        ]
        let findings = Self.nativeMenuFindings(in: probe)
        #expect(findings.count == 1)
        #expect(findings.first?.contains("probe-view.swift:3") == true)
        #expect(Self.nativeMenuFindings(in: ["clean-view.swift": "Text(\"ok\")"]).isEmpty)
    }

    @Test("A probe surface without the modifier fails naming file and line")
    func probeSurfaceWithoutModifierFails() {
        let probeTable = [
            Self.Surface(name: "Probe row", files: ["probe-view.swift"], hasItemActions: true, reason: nil),
        ]
        let probe = ["probe-view.swift": "struct ProbeRow: View { var body: some View { MuesliListRow() } }"]
        let findings = Self.surfaceFindings(in: probe, table: probeTable)
        #expect(findings.count == 1)
        #expect(findings.first?.contains("probe-view.swift:1") == true)
        let adopted = ["probe-view.swift": "MuesliListRow().muesliItemContextMenu(itemID: \"1\", title: \"One\", sections: [])"]
        #expect(Self.surfaceFindings(in: adopted, table: probeTable).isEmpty)
    }

    @Test("No native context menu remains in the app target")
    func noNativeContextMenus() throws {
        let findings = Self.nativeMenuFindings(in: try Self.sources(), allowlist: Self.allowlist)
        for finding in findings { Issue.record(Comment(rawValue: finding)) }
        #expect(findings.isEmpty)
    }

    @Test("Every surveyed surface adopts the anchored item context menu or records no item actions")
    func surfacesFollowConvention() throws {
        let findings = Self.surfaceFindings(in: try Self.sources(), table: Self.surfaces)
        for finding in findings { Issue.record(Comment(rawValue: finding)) }
        #expect(findings.isEmpty)
        #expect(Self.surfaces.count == 23)
        let passive = Self.surfaces.filter { !$0.hasItemActions }
        #expect(passive.contains { $0.name == "Insights" && ($0.reason ?? "").lowercased().contains("no item actions") })
        #expect(passive.contains { $0.name == "Time Turner rows" && ($0.reason ?? "").lowercased().contains("no item actions") })
    }
}
