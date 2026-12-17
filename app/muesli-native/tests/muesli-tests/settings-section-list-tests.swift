// ───────────────────────────────────────────────────────────────
// MODULE: Settings Section List Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import MuesliCore
import Testing
@testable import MuesliNativeApp

// MARK: - 1. SECTION LIST AND SEARCH
@Suite("Settings section list")
@MainActor
struct SettingsSectionListTests {
    @Test("The list holds the five panes, then one Models row that opens on the last category")
    func listOrder() {
        let rows = SettingsDestination.all(models: .quill)
        #expect(rows.map(\.title) == ["General", "Dictations", "Meetings", "Appearance", "Experimental", "Models"])
        #expect(rows.last == .models(.quill))
        #expect(SettingsDestination.all(models: .cotypist).filter { if case .models = $0 { true } else { false } }.count == 1)
    }

    @Test("A search finds rows by label in page order, and a heading or page match shows its whole section")
    func searchMatches() {
        let micro = SettingsSearchIndex.sections("micro")
        #expect(Array(micro.prefix(3).map(\.entry.destination)) == [.pane(.general), .pane(.dictation), .pane(.meetings)])
        #expect(Array(micro.prefix(3).map { $0.rows.map(\.title) }) == [["Microphone"], ["Microphone"], ["Microphone", "Filter speaker bleed from mic lines"]])
        #expect(Array(micro.prefix(3).map(\.entry.anchor)) == [SettingsSearchIndex.anchor("Permissions"),
                                                              SettingsSearchIndex.anchor("Transcription"),
                                                              SettingsSearchIndex.anchor("Transcription")])
        // A description counts too: auto-detection names the microphone in its description.
        #expect(micro.contains { $0.rows.map(\.title).contains("Auto-detected meetings") })

        for (query, heading) in [("speaker", "Transcription"), ("voices", "Transcription"), ("ocr", "Advanced"),
                                 ("timeout", "Advanced"), ("idle", "Recording indicator")] {
            #expect(SettingsSearchIndex.sections(query).first?.entry.heading == heading, "\(query)")
        }

        // Every word must match; the page name counts, so a shared heading can be told apart,
        // and a section the words name shows every row under it.
        let meetingsTranscription = SettingsSearchIndex.sections("transcription meetings")
        #expect(meetingsTranscription.map(\.entry.destination) == [.pane(.meetings)])
        #expect(meetingsTranscription.first?.rows == meetingsTranscription.first?.entry.rows)

        // A Models category opens at its top, with no heading to scroll to.
        let parakeet = SettingsSearchIndex.sections("parakeet")
        #expect(parakeet.map(\.entry.destination) == [.models(.dictation)])
        #expect(parakeet.first?.entry.anchor == nil)
    }

    @Test("A setting is found by its definition's label and by its description, with only the matching rows")
    func settingLevelMatches() {
        let labels = ["show_floating_indicator": "Always show floating indicator"]
        let floating = SettingsSearchIndex.sections("floating", settingLabels: labels)
        #expect(floating.map(\.entry.heading) == ["Recording indicator"])
        #expect(floating.first?.rows.map(\.title) == ["Keep visible when idle"])
        // Without the definition's label, nothing on the page says "floating".
        #expect(SettingsSearchIndex.sections("floating").isEmpty)
        // The row shows the label that matched as its gray line, so the reader sees why it is listed.
        let row = try? #require(floating.first?.rows.first)
        #expect(row.flatMap { SettingsSearchIndex.detail(for: $0, query: "floating", settingLabels: labels) }
                == "Always show floating indicator")
        let described = SettingsSearchRow("Microphone", detail: "Automatic uses system input", setting: "dictation_microphone")
        #expect(SettingsSearchIndex.detail(for: described, query: "micro", settingLabels: ["dictation_microphone": "Input"])
                == "Automatic uses system input")

        let airpods = SettingsSearchIndex.sections("airpods")
        #expect(airpods.map(\.entry.destination) == [.pane(.dictation)])
        #expect(airpods.first?.rows.map(\.settingID) == ["dictation_microphone"])

        // Each page in the left column counts its hits: rows, or one for a section without rows.
        let pages = SettingsSearchIndex.pages(SettingsSearchIndex.sections("microphone"))
        #expect(Array(pages.prefix(3).map(\.destination)) == [.pane(.general), .pane(.dictation), .pane(.meetings)])
        #expect(pages.first { $0.destination == .pane(.general) }?.hits == 1)
        #expect(pages.first { $0.destination == .pane(.meetings) }.map(\.hits) ?? 0 >= 2)
        let recording = SettingsSearchIndex.pages(SettingsSearchIndex.sections("recording"))
        #expect(recording.first { $0.destination == .pane(.meetings) }.map(\.hits) ?? 0 > 1)
        #expect(recording.first { $0.destination == .pane(.meetings) }?.anchor != nil)
    }

    @Test("An empty or unmatched query lists nothing, and a hidden heading never matches")
    func searchEdges() {
        #expect(SettingsSearchIndex.sections("   ").isEmpty)
        #expect(SettingsSearchIndex.sections("zzzz").isEmpty)
        #expect(SettingsSearchIndex.sections("cotypist").count == 2)
        #expect(SettingsSearchIndex.sections("cotypist", hiding: ["Cotypist"]).isEmpty)
        #expect(SettingsSearchIndex.pages([]).isEmpty)
        // The Models categories share one page, so their hits add up on one "Models" row.
        let models = SettingsSearchIndex.entries.filter { if case .models = $0.destination { true } else { false } }
        let modelPages = SettingsSearchIndex.pages(models.prefix(2).map { SettingsSearchSection(entry: $0, rows: $0.rows) })
        #expect(modelPages.count == 1)
        #expect(modelPages.first?.destination.title == "Models")
        #expect(modelPages.first?.destination == models.first?.destination)
    }

    @Test("Every setting id in the index names a definition the app offers")
    func indexSettingsExist() throws {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("muesli-settings-search-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        _ = NSApplication.shared
        let store = DictationStore(databaseURL: support.appendingPathComponent("muesli.db"))
        try store.migrateIfNeeded()
        let controller = MuesliController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: support)
        )
        let offered = Set(controller.settingsDefinitions().map(\.id) + controller.cleanupModelDefinitions().map(\.id))
        let indexed = Set(SettingsSearchIndex.entries.flatMap(\.rows).compactMap(\.settingID))
        #expect(indexed.count >= 60)
        #expect(indexed.subtracting(offered).isEmpty, "Unknown setting ids: \(indexed.subtracting(offered).sorted())")
        // The floating indicator row finds "floating" through its definition's label.
        let labels = Dictionary(controller.settingsDefinitions().map { ($0.id, $0.label) }, uniquingKeysWith: { a, _ in a })
        let floating = SettingsSearchIndex.sections("floating", settingLabels: labels)
        #expect(floating.map(\.entry.heading) == ["Recording indicator"])
        #expect(floating.first?.rows.map(\.title).first == "Keep visible when idle")
    }

    @Test("the call-end rows share plain copy and the class override stays out of Settings")
    func callEndRowsSharePlainCopy() {
        let rows = SettingsSearchIndex.entries.flatMap(\.rows)
        let stopRow = rows.first { $0.title == "Stop recording when a meeting ends" }
        #expect(stopRow?.detail == SettingsRowCopy.stopRecordingWhenMeetingEnds)
        let stopDetail = stopRow?.detail ?? ""
        #expect(!stopDetail.contains("10 "))
        #expect(!stopDetail.lowercased().contains("corroborated"))
        let callEndTitles = rows.map(\.title).filter { title in
            ["Countdown before stopping", "Silence safety net", "Wait before stopping", "Merge short gaps",
             "Start a new meeting after a gap"].contains(title)
        }
        #expect(Set(callEndTitles) == Set([
            "Countdown before stopping", "Silence safety net", "Wait before stopping", "Merge short gaps",
            "Start a new meeting after a gap",
        ]))
        #expect(!rows.contains { $0.title == "Call-end class override" })
        for detail in [SettingsRowCopy.stopRecordingWhenMeetingEnds, SettingsRowCopy.callEndCountdown,
                       SettingsRowCopy.callEndGrace, SettingsRowCopy.callEndMergeFloor,
                       SettingsRowCopy.callEndSplitThreshold, SettingsRowCopy.silenceSafetyNet] {
            #expect(!detail.lowercased().contains("corroborated"))
            #expect(!detail.lowercased().contains("observed class"))
            #expect(!detail.lowercased().contains("tracked input"))
        }
    }

    @Test("Opening a result selects its page, and its heading on the Settings page")
    func openDestinations() {
        let state = AppState()
        state.selectedTab = .models
        let anchor = SettingsSearchIndex.anchor("Recording")
        SettingsSearchIndex.open(.pane(.meetings), anchor: anchor, appState: state)
        #expect(state.selectedTab == .settings)
        #expect(state.selectedSettingsPane == .meetings)
        #expect(state.settingsSearchAnchor == anchor)

        SettingsSearchIndex.open(.models(.quill), appState: state)
        #expect(state.selectedTab == .models)
        #expect(state.selectedModelsCategory == .quill)
    }

    /// The index is hand-written beside hand-written panes, so it is checked against the source:
    /// every heading and every visible row label must be findable, and every label it offers
    /// must still be a string on a page.
    @Test("The search index names every Settings heading and row label, and every label it offers exists")
    func indexMatchesSource() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app")
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
        }
        let settings = try source("settings-view.swift")
        let timeTurner = try source("time-turner-settings-view.swift")
        let pages = [settings, timeTurner, try source("models-view.swift"), try source("local-storage-usage-view.swift")]
        func strings(_ pattern: String, in texts: [String]) throws -> Set<String> {
            let regex = try NSRegularExpression(pattern: pattern)
            var found = Set<String>()
            for text in texts {
                for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                    found.insert(String(text[Range(match.range(at: 1), in: text)!]))
                }
            }
            return found
        }

        var headings = try strings(#"(?:settingsSection|\bsection)\("([^"]+)""#, in: [settings, timeTurner])
        // The Marauder's Map section is a hidden extra, unlocked rather than looked up.
        headings.remove("Marauder\\u{2019}s Map")
        #expect(headings.count >= 20)
        let paneEntries = SettingsSearchIndex.entries.filter { if case .pane = $0.destination { true } else { false } }
        let indexed = Set(paneEntries.map(\.heading))
        #expect(headings.subtracting(indexed).isEmpty, "Add these headings to SettingsSearchIndex: \(headings.subtracting(indexed).sorted())")
        #expect(indexed.subtracting(headings).isEmpty, "These index headings are no longer on a page: \(indexed.subtracting(headings).sorted())")

        // Rows that only a chosen provider shows repeat under every provider; the heading and
        // the provider row find them.
        let providerOnly: Set<String> = [
            "", "Account", "Model", "API Key", "Custom model ID", "Workspace ID", "Ollama URL", "LM Studio URL",
            "Thinking", "Model preset", "Meeting countdown audio",
        ]
        let rowPattern = #"(?:settings(?:Compact)?Row|SettingsRow|screenContextRow|cotypistSubRow)\(\s*(?:label:\s*)?"([^"]*)""#
        let labels = try strings(rowPattern, in: [settings, timeTurner]).subtracting(providerOnly)
        let offered = Set(paneEntries.flatMap(\.keywords).map { $0.lowercased() })
        let missing = labels.filter { !offered.contains($0.lowercased()) }
        #expect(labels.count >= 80)
        #expect(missing.isEmpty, "Add these row labels to SettingsSearchIndex: \(missing.sorted())")

        // A label must be the start of a string literal on a page, not a word in a comment.
        // Expand the app-name interpolation the way the running app resolves it.
        let literals = pages.joined().lowercased()
            .replacingOccurrences(of: "\\(appidentity.displayname)", with: AppIdentity.displayName.lowercased())
        for entry in SettingsSearchIndex.entries {
            for keyword in entry.keywords {
                #expect(literals.contains("\"" + keyword.lowercased()), "\(entry.heading): \(keyword) is not on a page")
            }
            if case .models(let category) = entry.destination {
                #expect(entry.heading == category.title)
            }
        }
        #expect(Set(SettingsSearchIndex.entries.compactMap { entry -> ModelsCategory? in
            if case .models(let category) = entry.destination { return category }
            return nil
        }) == Set(ModelsCategory.allCases))
    }
}

// MARK: - 2. FORM STYLE
@Suite("Settings form style")
@MainActor
struct SettingsFormStyleTests {
    private func height(_ style: SettingsGroupStyle, stacked: Bool = false, controlWidth: CGFloat? = nil) -> CGFloat {
        let row = SettingsRow(label: "Launch at login", controlWidth: controlWidth) {
            Color.clear.frame(width: 30, height: 18)
        }
        .environment(\.settingsGroupStyle, style)
        .environment(\.settingsStacksControls, stacked)
        .frame(width: 520)
        let host = NSHostingView(rootView: row)
        host.layoutSubtreeIfNeeded()
        return host.fittingSize.height
    }

    @Test("A form row and its hairline make one 46 point line; a card row keeps its 36")
    func rowHeights() {
        #expect(abs(height(.form) + 1 - SettingsFormMetrics.rowHeight) < 0.5)
        #expect(abs(height(.card) - 36) < 0.5)
    }

    @Test("A bounded control still stacks under its label in a narrow form")
    func formStacks() {
        let stacked = height(.form, stacked: true, controlWidth: SettingsLayout.controlWidth)
        #expect(stacked > SettingsFormMetrics.rowHeight + 10)
        // A switch keeps its width and never stacks.
        #expect(abs(height(.form, stacked: true, controlWidth: nil) + 1 - SettingsFormMetrics.rowHeight) < 0.5)
    }

    @Test("The form column stacks below 540 points and not at 540")
    func breakpoint() {
        #expect(SettingsLayout.stacksControls(contentWidth: 539))
        #expect(!SettingsLayout.stacksControls(contentWidth: 540))
    }

    /// The list, its hairline and the insets take 235 points at 100 percent zoom, so the menu
    /// takes over below a 555 point page: the 520 point minimum window gets the menu, the
    /// default 985 point page keeps the list.
    @Test("The section list gives way to a menu only when it would leave the form under 320 points")
    func sectionMenuWidth() {
        let zoom = MuesliTheme.zoom.step
        defer { MuesliTheme.zoom.set(zoom) }
        MuesliTheme.zoom.set(MuesliZoomStep(rawValue: 100)!)
        #expect(SettingsFormMetrics.usesSectionMenu(pageWidth: DashboardWindowLayout.minimumContentWidth))
        #expect(SettingsFormMetrics.usesSectionMenu(pageWidth: 554))
        #expect(!SettingsFormMetrics.usesSectionMenu(pageWidth: 555))
        #expect(!SettingsFormMetrics.usesSectionMenu(pageWidth: 985))
    }
}

// MARK: - 3. CALENDAR READER
@Suite("Calendar reader")
@MainActor
struct CalendarReaderTests {
    @Test("Settings lists the calendars its reader returns, so the harness draws only invented ones")
    func readerFeedsSettings() async throws {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("muesli-calendar-reader-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let store = DictationStore(databaseURL: support.appendingPathComponent("muesli.db"))
        try store.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: support)
        configStore.save(AppConfig())
        let controller = MuesliController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: configStore
        )
        controller.calendarReader = Fixture.calendarReader
        await controller.refreshAvailableEventKitCalendars()
        #expect(controller.appState.availableEventKitCalendars.map(\.title) == ["Work", "Team", "Holidays"])
        #expect(Set(controller.appState.availableEventKitCalendars.map(\.sourceTitle))
                == ["Fixture account", "Subscribed Calendars"])
    }

    @Test("The harness reader offers no events, whatever window it is asked for")
    func harnessHasNoEvents() {
        #expect(Fixture.calendarReader.upcomingEvents(30, nil, [], Date()).isEmpty)
        #expect(Fixture.calendarReader.upcomingEvents(1, 2, ["fixture-work"], .distantPast).isEmpty)
    }
}
