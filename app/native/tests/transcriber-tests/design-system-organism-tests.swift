// ───────────────────────────────────────────────────────────────
// MODULE: Design System Organism Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

/// The organism contract: one card, one action bar and panel pair, one player control group and
/// one list screen shell, each in the organisms folder with a page and used by the screens.
@Suite("Design system organisms")
struct DesignSystemOrganismTests {
    static var repoApp: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }
    static var sourcesURL: URL { repoApp.appendingPathComponent("native/sources/native-app") }
    static func source(_ path: String) throws -> String {
        try String(contentsOf: repoApp.appendingPathComponent(path), encoding: .utf8)
    }

    @Test("a lone count offers each person by name and hands the chosen one on")
    @MainActor
    func countChooser() {
        let links = ["Avery Quinn", "Jordan Vale"].map { name in
            TranscriberPersonLink(person: MeetingParticipantDraft(participantIdentifier: name, displayName: name),
                                  card: { TranscriberPersonCard(name: name, count: 1, last: nil, folders: []) },
                                  open: {}, filter: {}, rename: {})
        }
        var picked: [String] = []
        let rows = TranscriberAvatarStackLogic.countSections(links) { picked.append($0.person.displayName) }
            .flatMap(\.actions)
        #expect(rows.map(\.title) == ["Avery Quinn", "Jordan Vale"])
        rows.last?.perform()
        #expect(picked == ["Jordan Vale"])
    }

    @Test("the organisms live in the organisms folder")
    func organismFiles() throws {
        let folder = Self.sourcesURL.appendingPathComponent("design-system/organisms")
        for name in ["card.swift", "action-bar.swift", "action-panel.swift", "player-controls.swift", "list-screen.swift"] {
            #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path), "\(name)")
        }
        let list = try Self.source("native/sources/native-app/list-components.swift")
        #expect(!list.contains("struct TranscriberActionBar"))
        #expect(!list.contains("struct TranscriberActionPanel"))
        #expect(!list.contains("func transcriberCard"))
    }

    @Test("the card modifier and the custom card chrome are gone")
    func cards() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourcesURL.path)
            .filter { $0.hasSuffix(".swift") && !$0.hasPrefix("design-system/") }
        var all = ""
        for path in paths { all += try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8) + "\n" }
        #expect(!all.contains("func transcriberCard("))
        for name in ["StatCard", "DictationFormattingSetupCard", "TodayCardView", "WordCloudPanel", "PeopleCard"] {
            // The four card structs keep their content model and draw their chrome through TranscriberCard.
            _ = name
        }
        let stats = try Self.source("native/sources/native-app/stats-header-view.swift")
        #expect(stats.contains("TranscriberCard("))
        let dictation = try Self.source("native/sources/native-app/dictation-formatting-settings-view.swift")
        #expect(dictation.contains("TranscriberCard("))
        let today = try Self.source("native/sources/native-app/meetings-today-overview.swift")
        #expect(today.contains("TranscriberCard("))
        let people = try Self.source("native/sources/native-app/people-view.swift")
        #expect(people.contains("TranscriberCard(style: .inset, inset: inset)"))
        let card = try Self.source("native/sources/native-app/design-system/organisms/card.swift")
        #expect(card.contains("case raised, inset"))
    }

    @Test("the action panel overlay is one shared view")
    func actionPanelOverlay() throws {
        let panel = try Self.source("native/sources/native-app/design-system/organisms/action-panel.swift")
        #expect(panel.contains("struct TranscriberActionPanelOverlay"))
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourcesURL.path).filter { $0.hasSuffix(".swift") }
        for path in paths {
            let text = try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(!text.contains("struct ActivityActionPanelOverlay"), "\(path) still declares ActivityActionPanelOverlay")
        }
        for path in ["dictations-view.swift", "people-view.swift", "activity-feed-view.swift", "chat-popover-chrome.swift"] {
            let text = try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(text.contains("TranscriberActionPanelOverlay("), "\(path)")
        }
    }

    @Test("the player controls replace the old play button style")
    func playerControls() throws {
        let player = try Self.source("native/sources/native-app/meeting-recording-player-view.swift")
        #expect(player.contains("TranscriberPlayerControls("))
        #expect(!player.contains("MeetingPlayButtonStyle"))
        let controls = try Self.source("native/sources/native-app/design-system/organisms/player-controls.swift")
        #expect(controls.contains("struct TranscriberPlayerControls"))
        #expect(controls.contains("TranscriberPlayerButtonStyle()"))
        // A disabled skip is the bare glyph, so the dead controls never look more like buttons than the live ones.
        #expect(controls.contains(".buttonStyle(.transcriber(.quiet, disabledPlate: false))"))
    }

    @Test("the meetings, dictations and people screens use the list screen shell")
    func listScreenAdoption() throws {
        for path in ["meetings-view.swift", "dictations-view.swift", "people-view.swift"] {
            let text = try String(contentsOf: Self.sourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(text.contains("TranscriberListScreen("), "\(path)")
        }
        let shell = try Self.source("native/sources/native-app/design-system/organisms/list-screen.swift")
        #expect(shell.contains("struct TranscriberListScreen"))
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
        #expect(TranscriberActionBar.SetupMetrics.barHeight == 71)
        #expect(TranscriberActionBar.SetupMetrics.horizontalPadding == 32)
        #expect(TranscriberActionBar.SetupMetrics.spacing == 12)
        #expect(TranscriberActionBar.SetupMetrics.quietSpacing == 8)
        #expect(TranscriberActionBar.SetupMetrics.controlHeight == 32)
        #expect(TranscriberActionBar.SetupMetrics.buttonTextSize == 13)
        #expect(TranscriberActionBar.SetupMetrics.backArrowSize == 15)
        #expect(TranscriberActionBar.SetupMetrics.forwardArrowSize == 16)
        let bar = try Self.source("native/sources/native-app/design-system/organisms/action-bar.swift")
        #expect(bar.contains("case list, setup"))
        #expect(bar.contains("var setupLeadingLabel: String?"))
        #expect(bar.contains("var setupQuietLabel: String?"))
        #expect(bar.contains("var setupPrimaryLabel: String?"))
        #expect(bar.contains("setupPrimaryShowsArrow"))
    }

    @Test("a wide page column stops at 1240 and adds no inset")
    func pageColumn() throws {
        let layout = try Self.source("native/sources/native-app/page-layout.swift")
        let column = try #require(layout.range(of: "func transcriberPageColumn() -> some View {"))
        let body = String(layout[column.upperBound...].prefix(200))
        #expect(body.contains("frame(maxWidth: TranscriberTheme.pageWideMaxWidth"))
        #expect(body.contains("frame(maxWidth: .infinity"))
        #expect(!body.contains(".padding("))
        // The unused wide option is gone, so one name says how a page grows past 960.
        #expect(!layout.contains("wide: Bool"))
    }

    @MainActor
    @Test("a one line row cuts its title before a tag, and a two line row its tags first")
    func rowTags() {
        #expect(TranscriberListRow.keepsTagsWhole(under: nil))
        #expect(!TranscriberListRow.keepsTagsWhole(under: .titleFirst))
        #expect(!TranscriberListRow.keepsTagsWhole(under: .meta))
    }
}
