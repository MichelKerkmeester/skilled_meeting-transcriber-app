// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Row Body Runs Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// What one arrow key in the meetings list may rebuild. The page is hosted over an invented library
// in a window far outside every screen that is never ordered in, the way the performance budget
// hosts it, with a store, a home and defaults of this test's own. Six arrow presses may run at
// most three row bodies each and may build the panel's action tree not at all, because a plain
// arrow reads none of it. What the rows draw must still follow the library: a changed title, a
// changed folder, changed people and a changed zoom must reach the accessibility labels, Return
// must open the meeting the highlight stands on, and an action's shortcut must still run with the
// panel closed.
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meetings row body runs", .serialized)
struct MeetingsRowBodyRunsTests {
    @Test("an arrow key rebuilds only the rows that change and builds no action tree")
    @MainActor
    func arrowKeyRebuildsOnlyChangedRows() async throws {
        let fixture = try RowBodyFixture()
        defer { fixture.close() }
        try fixture.prepare()
        fixture.hostPage()
        fixture.draw()
        try await fixture.settle(400)
        fixture.draw()
        try await fixture.settle(100)

        let monitor = try #require(fixture.keyMonitor(), "no key monitor took the page")
        // A release build counts nothing and a wrong name would pass every limit below.
        try #require(PerformanceCounters.value(.meetingRowBodyRuns) > 0, "the row bodies are not counted")

        // Six arrow presses. Each moves the highlight one row, so only the row that lost it and
        // the row that gained it may draw again, and no press may build the action tree.
        for press in 0..<6 {
            let rowsBefore = PerformanceCounters.value(.meetingRowBodyRuns)
            let treeBefore = PerformanceCounters.value(.meetingsActionTreeBuilds)
            try #require(monitor.configuration?.handler(.moveDown, .none) == true,
                         "the list did not take arrow press \(press)")
            fixture.draw()
            try await fixture.settle()
            fixture.draw()
            let rows = PerformanceCounters.value(.meetingRowBodyRuns) - rowsBefore
            let tree = PerformanceCounters.value(.meetingsActionTreeBuilds) - treeBefore
            #expect(rows <= 2, "arrow press \(press) ran \(rows) row bodies")
            #expect(tree == 0, "arrow press \(press) built the action tree \(tree) times")
            let selected = fixture.selectedMeetingIDs()
            #expect(selected.count <= 1, "after arrow press \(press) these meetings all draw as selected: \(selected.sorted()) \(fixture.selectedWords())")
        }

        // Walk on until the highlight stands on a meeting row, reading the selected row from the
        // accessibility tree, so Return and the shortcut act on a meeting in any order.
        var highlighted: Int64?
        for _ in 0..<20 {
            if let id = fixture.selectedMeetingIDs().first { highlighted = id; break }
            try #require(monitor.configuration?.handler(.moveDown, .none) == true,
                         "the list stopped taking arrow presses")
            fixture.draw()
            try await fixture.settle()
        }
        let meetingID = try #require(highlighted, "no arrow press landed the highlight on a meeting row")

        // An action's shortcut still runs with the panel closed. Shift-Command-M is the Move
        // action's key, and finding it needs the action tree the key handler builds on demand.
        let treeBeforeShortcut = PerformanceCounters.value(.meetingsActionTreeBuilds)
        try #require(monitor.configuration?.handler(.shortcut(MeetingsBottomEdge.moveShortcut), .none) == true,
                     "the move shortcut did not run with the panel closed")
        fixture.draw()
        try await fixture.settle(300)
        #expect(PerformanceCounters.value(.meetingsActionTreeBuilds) > treeBeforeShortcut,
                "the shortcut built no action tree, so the counter proves nothing")
        #expect(fixture.label(containing: "Back to Move to folder") != nil,
                "the move shortcut opened no Move page")
        // The panel's own key closes it again.
        try #require(monitor.configuration?.handler(.shortcut(MeetingsBottomEdge.actionsShortcut), .none) == true,
                     "the panel key did not close the panel")
        fixture.draw()
        try await fixture.settle(300)
        #expect(fixture.label(containing: "Back to Move to folder") == nil, "the panel did not close")

        // Return opens the meeting the highlight stands on.
        try #require(monitor.configuration?.handler(.activate, .none) == true, "Return did not run")
        #expect(fixture.state.meetingsNavigationState == .document(meetingID),
                "Return opened \(fixture.state.meetingsNavigationState) instead of the highlighted meeting")
        fixture.controller.showMeetingsHome()
        fixture.draw()
        try await fixture.settle(400)
        fixture.draw()

        // A changed title must reach the drawn row, and the row must draw again to show it.
        let renamed = "Invented arrow meeting renamed"
        let rowsBeforeTitle = PerformanceCounters.value(.meetingRowBodyRuns)
        fixture.controller.updateMeetingTitle(id: fixture.firstMeetingID, title: renamed)
        fixture.draw()
        try await fixture.settle(300)
        #expect(PerformanceCounters.value(.meetingRowBodyRuns) > rowsBeforeTitle,
                "the renamed row never drew again")
        #expect(fixture.label(containing: renamed) != nil, "the new title never reached the drawn row")

        // A changed folder must reach the drawn row's second line. The destination is a subfolder,
        // so its name stands nowhere else on the page but the moved row. The move notice names the
        // folder too, so it is cleared before the row is read.
        let rowsBeforeFolder = PerformanceCounters.value(.meetingRowBodyRuns)
        fixture.controller.moveMeeting(id: fixture.firstMeetingID, toFolder: fixture.destinationFolderID)
        fixture.draw()
        try await fixture.settle(300)
        #expect(PerformanceCounters.value(.meetingRowBodyRuns) > rowsBeforeFolder,
                "the moved row never drew again")
        fixture.state.filingNotice = nil
        fixture.draw()
        try await fixture.settle(300)
        #expect(fixture.label(containingAll: [renamed, fixture.destinationFolderName]) != nil,
                "the row kept its old folder name")

        // Changed people must reach the drawn row's faces.
        let rowsBeforePeople = PerformanceCounters.value(.meetingRowBodyRuns)
        for index in 0..<5 {
            try fixture.store.attachMeetingParticipant(
                meetingID: fixture.secondMeetingID,
                participant: MeetingParticipantDraft(participantIdentifier: "manual:arrow-\(index)",
                                                     displayName: "Invented arrow person \(index)"))
        }
        fixture.controller.syncAppState()
        fixture.draw()
        try await fixture.settle(300)
        #expect(PerformanceCounters.value(.meetingRowBodyRuns) > rowsBeforePeople,
                "the row with new people never drew again")
        #expect(fixture.anyText(containing: "Invented arrow person"),
                "the new people never reached the drawn row")

        // A changed zoom must reach the drawn rows: the geometry rescales and no row keeps stale
        // words. The scale is set directly, the way a picture sets one, and goes back after. The
        // step stays inside one layout class, so the rows keep their form and only rescale.
        let zoom = TranscriberTheme.zoom
        let restingScale = zoom.scale
        let frameBefore = fixture.frameOfNode(containing: renamed)
        zoom.setScale(restingScale == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settle(400)
        fixture.draw()
        let frameAfter = fixture.frameOfNode(containing: renamed)
        #expect(frameBefore != nil && frameAfter != nil, "the row vanished across the zoom change")
        if let frameBefore, let frameAfter {
            #expect(frameBefore != frameAfter, "the row kept its old geometry across the zoom change")
        }
        #expect(fixture.label(containing: renamed) != nil, "the row kept stale words across the zoom change")
        #expect(fixture.anyText(containing: "Invented arrow person"),
                "the people went stale across the zoom change")
        zoom.setScale(restingScale)
        fixture.draw()
        try await fixture.settle(200)
    }
}

// MARK: - The fixture

/// The page over an invented library, hosted the way the performance budget hosts it. Defaults of
/// this test's own sit in the argument domain, which is searched first and never stored, and go
/// back when the fixture closes.
@MainActor
private final class RowBodyFixture {
    let home: URL
    private(set) var store: DictationStore!
    private(set) var controller: TranscriberController!
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private(set) var firstMeetingID: Int64 = 0
    private(set) var secondMeetingID: Int64 = 0
    private(set) var destinationFolderID: Int64 = 0
    let destinationFolderName = "Invented arrow destination"
    /// The invented titles by meeting id, for reading the highlighted row back.
    private(set) var titles: [String: Int64] = [:]
    private var previousDefaults: [String: Any]?
    private var previousScale: CGFloat = 1
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    var state: AppState { controller.appState }

    init() throws {
        home = FileManager.default.temporaryDirectory
            .appendingPathComponent("row-body-runs-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: home.appendingPathComponent("Library/Preferences"), withIntermediateDirectories: true)
        // Defaults of this test's own, held in the argument domain, which is searched first and
        // never stored. The previous values go back when the fixture closes.
        let defaults = UserDefaults.standard
        previousDefaults = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        var values = previousDefaults ?? [:]
        values[TranscriberZoom.preferenceKey] = TranscriberZoomStep.actualSize.rawValue
        // All meetings as a list, the view in which the list draws, and marked as migrated, so the
        // page does not rewrite the view when it appears.
        values[MeetingsFolderBrowserMemory.storageKey] =
            #"{"defaults":{"iconSize":"medium","sort":{"key":"lastMeeting","ascending":false}},"folders":{"all":{"pickedView":"list","sort":{"key":"lastMeeting","ascending":false},"iconSize":"medium"}}}"#
        values[MeetingsFolderBrowserMemory.storageKey + ".responsive"] = true
        defaults.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
        // The zoom reads its step once, so it reads this test's step now and keeps scale 1.
        previousScale = TranscriberTheme.zoom.scale
        TranscriberTheme.zoom.reload()
        TranscriberTheme.zoom.setScale(1)
        // The accessibility tree of a window that is never shown, read the way the rendered view
        // probe reads it.
        _ = NSApplication.shared
        previousEnhanced = NSApp.accessibilityAttributeValue(enhancedAttribute)
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
    }

    func prepare() throws {
        let support = home.appendingPathComponent("library", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let folderID = try store.createFolder(name: "Invented arrow folder")
        destinationFolderID = try store.createFolder(name: destinationFolderName, parentID: folderID)
        // A fixed moment after every meeting, so no day header or band card follows the clock.
        let now = Date(timeIntervalSince1970: 1_760_000_000)
        let start = Date(timeIntervalSince1970: 1_750_000_000)
        for index in 0..<10 {
            let when = start.addingTimeInterval(-Double(index) * 5_400)
            let id = try store.insertMeeting(
                title: "Invented arrow meeting \(index)", calendarEventID: nil,
                startTime: when, endTime: when.addingTimeInterval(1_800),
                rawTranscript: "You: an invented sentence about the agenda.\n",
                formattedNotes: "## Summary\n\nInvented notes \(index).\n",
                micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil,
                folderID: index == 0 ? folderID : nil)
            titles["Invented arrow meeting \(index)"] = id
            if index == 0 { firstMeetingID = id }
            if index == 1 { secondMeetingID = id }
        }
        let configStore = makeTestConfigStore(supportDirectory: support)
        var config = AppConfig()
        config.hasCompletedOnboarding = true
        configStore.save(config)
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore, downloadedBackendOptions: { [] })
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.showMeetingsHome()
        // The fixed moment the page draws its day headers and band from.
        fixedNow = now
    }

    /// The fixed moment, set on the hosted page so no render follows the clock.
    private var fixedNow: Date?

    /// Hosts the page in a window far outside every screen that is never ordered in.
    func hostPage() {
        let size = NSSize(width: 1400, height: 1200)
        let page = MeetingsView(appState: state, controller: controller, chrome: MeetingsListChrome())
            .environment(\.meetingsTodayNow, fixedNow)
        host = NSHostingView(rootView: AnyView(page))
        window = NSWindow(
            contentRect: NSRect(origin: NSPoint(x: -20_000, y: -20_000), size: size),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: size)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func settle(_ milliseconds: Int = 150) async throws {
        await Task.yield()
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    private func views(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(views) }

    /// The page's own key monitor, the one the budget presses its keys through.
    func keyMonitor() -> TranscriberKeyMonitor.MonitorView? {
        views(host).compactMap { $0 as? TranscriberKeyMonitor.MonitorView }
            .first { $0.configuration?.isActive == true }
    }

    private func nodes() -> [RenderedAccessibilityNode] {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        return RenderedAccessibilityNode.all(host)
    }

    /// A label in the page's accessibility tree that contains the given words.
    func label(containing words: String) -> String? {
        nodes().flatMap(\.text).first { $0.contains(words) }
    }

    /// A label that contains every given word, so one element is read as a whole, such as a row
    /// whose combined label carries its title and its second line.
    func label(containingAll words: [String]) -> String? {
        nodes().flatMap(\.text).first { label in words.allSatisfy { label.contains($0) } }
    }

    /// Whether any label, value or help in the tree contains the given words.
    func anyText(containing words: String) -> Bool {
        nodes().contains { node in
            [node.label, node.value, node.help].compactMap { $0 }.contains { $0.contains(words) }
        }
    }

    /// The frame of the first node whose label contains the given words.
    func frameOfNode(containing words: String) -> CGRect? {
        nodes().first { ($0.label ?? "").contains(words) }?.frame
    }

    /// The meeting the highlight stands on, read from the selected row of the accessibility tree.
    /// Every meeting whose row draws as selected. A row that kept an old highlight shows up here.
    func selectedMeetingIDs() -> Set<Int64> {
        var found: Set<Int64> = []
        for node in nodes() where node.isSelected {
            let words = RenderedAccessibilityNode.all(node.node).flatMap { element in
                [element.label, element.value, element.help].compactMap { $0 }
            }
            // The row of a place names its latest meeting and is selected beside the meeting's own row.
            if words.contains(where: { $0.hasPrefix("Latest, ") }) { continue }
            for (title, id) in titles where words.contains(where: { $0.contains(title) }) { found.insert(id) }
        }
        return found
    }

    /// What each selected element says, for the message of a failed check.
    func selectedWords() -> [String] {
        nodes().filter(\.isSelected).map { node in
            "\(node.role ?? "?") \(node.frame) " + node.text.joined(separator: " / ")
        }
    }

    func close() {
        if let window {
            window.contentView = nil
            window.close()
        }
        if let previousDefaults {
            UserDefaults.standard.setVolatileDomain(previousDefaults, forName: UserDefaults.argumentDomain)
        }
        TranscriberTheme.zoom.reload()
        TranscriberTheme.zoom.setScale(previousScale)
        NSApp.accessibilitySetValue(previousEnhanced, forAttribute: enhancedAttribute)
        try? FileManager.default.removeItem(at: home)
    }
}
