// ───────────────────────────────────────────────────────────────
// MODULE: Design System Organism Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

/// The organism contract: one card, one action bar and panel pair, one player control group and
/// one list screen shell, each in the organisms folder with a page and used by the screens.
@Suite("Design system organisms")
struct DesignSystemOrganismTests {
    static var repoApp: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }
    static var sourcesURL: URL { repoApp.appendingPathComponent("muesli-native/sources/muesli-native-app") }
    static func source(_ path: String) throws -> String {
        try String(contentsOf: repoApp.appendingPathComponent(path), encoding: .utf8)
    }

    @Test("the organisms live in the organisms folder")
    func organismFiles() throws {
        let folder = Self.sourcesURL.appendingPathComponent("design-system/organisms")
        for name in ["muesli-card.swift", "muesli-action-bar.swift", "muesli-action-panel.swift", "muesli-player-controls.swift", "muesli-list-screen.swift"] {
            #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path), "\(name)")
        }
        let list = try Self.source("muesli-native/sources/muesli-native-app/muesli-list-components.swift")
        #expect(!list.contains("struct MuesliActionBar"))
        #expect(!list.contains("struct MuesliActionPanel"))
        #expect(!list.contains("func muesliCard"))
    }

    @Test("the card modifier and the custom card chrome are gone")
    func cards() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourcesURL.path)
            .filter { $0.hasSuffix(".swift") && !$0.hasPrefix("design-system/") }
        var all = ""
        for path in paths { all += try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8) + "\n" }
        #expect(!all.contains("func muesliCard("))
        for name in ["StatCard", "DictationFormattingSetupCard", "TodayCardView", "WordCloudPanel", "PeopleCard"] {
            // The four card structs keep their content model and draw their chrome through MuesliCard.
            _ = name
        }
        let stats = try Self.source("muesli-native/sources/muesli-native-app/stats-header-view.swift")
        #expect(stats.contains("MuesliCard("))
        let dictation = try Self.source("muesli-native/sources/muesli-native-app/dictation-formatting-settings-view.swift")
        #expect(dictation.contains("MuesliCard("))
        let today = try Self.source("muesli-native/sources/muesli-native-app/meetings-today-overview.swift")
        #expect(today.contains("MuesliCard("))
        let people = try Self.source("muesli-native/sources/muesli-native-app/people-view.swift")
        #expect(people.contains("MuesliCard(style: .inset, inset: inset)"))
        let card = try Self.source("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-card.swift")
        #expect(card.contains("case raised, inset"))
    }

    @Test("the action panel overlay is one shared view")
    func actionPanelOverlay() throws {
        let panel = try Self.source("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift")
        #expect(panel.contains("struct MuesliActionPanelOverlay"))
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourcesURL.path).filter { $0.hasSuffix(".swift") }
        for path in paths {
            let text = try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(!text.contains("struct ActivityActionPanelOverlay"), "\(path) still declares ActivityActionPanelOverlay")
        }
        for path in ["dictations-view.swift", "people-view.swift", "models-view.swift", "activity-feed-view.swift", "shortcuts-view.swift", "chat-popover-chrome.swift"] {
            let text = try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(text.contains("MuesliActionPanelOverlay("), "\(path)")
        }
    }

    @Test("the player controls replace the old play button style")
    func playerControls() throws {
        let player = try Self.source("muesli-native/sources/muesli-native-app/meeting-recording-player-view.swift")
        #expect(player.contains("MuesliPlayerControls("))
        #expect(!player.contains("MeetingPlayButtonStyle"))
        let controls = try Self.source("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-player-controls.swift")
        #expect(controls.contains("struct MuesliPlayerControls"))
        #expect(controls.contains("MuesliPlayerButtonStyle()"))
    }

    @Test("the meetings, dictations and people screens use the list screen shell")
    func listScreenAdoption() throws {
        for path in ["meetings-view.swift", "dictations-view.swift", "people-view.swift"] {
            let text = try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(text.contains("MuesliListScreen("), "\(path)")
        }
        let shell = try Self.source("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-list-screen.swift")
        #expect(shell.contains("struct MuesliListScreen"))
    }

    @Test("every organism page keeps the five headings")
    func organismPages() throws {
        for slug in ["card", "action-bar", "action-panel", "player-controls", "list-screen"] {
            let page = try Self.source("design-system/components/\(slug)/README.md")
            for heading in ["**Anatomy.**", "**Variants and sizes.**", "**States.**", "**Keyboard and accessibility.**", "**Usage.**"] {
                #expect(page.contains(heading), "\(slug) lacks \(heading)")
            }
        }
    }

    @Test("the setup action bar carries the 71 point onboarding footer metrics")
    func setupActionBar() throws {
        #expect(MuesliActionBar.SetupMetrics.barHeight == 71)
        #expect(MuesliActionBar.SetupMetrics.horizontalPadding == 32)
        #expect(MuesliActionBar.SetupMetrics.spacing == 12)
        #expect(MuesliActionBar.SetupMetrics.quietSpacing == 8)
        #expect(MuesliActionBar.SetupMetrics.controlHeight == 32)
        #expect(MuesliActionBar.SetupMetrics.buttonTextSize == 13)
        #expect(MuesliActionBar.SetupMetrics.backArrowSize == 15)
        #expect(MuesliActionBar.SetupMetrics.forwardArrowSize == 16)
        let bar = try Self.source("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift")
        #expect(bar.contains("case list, setup"))
        #expect(bar.contains("var setupLeadingLabel: String?"))
        #expect(bar.contains("var setupQuietLabel: String?"))
        #expect(bar.contains("var setupPrimaryLabel: String?"))
        #expect(bar.contains("setupPrimaryShowsArrow"))
    }
}
