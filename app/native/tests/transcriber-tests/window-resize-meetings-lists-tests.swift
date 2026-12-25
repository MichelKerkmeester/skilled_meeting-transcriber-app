// ───────────────────────────────────────────────────────────────
// MODULE: Window Resize Meetings Lists Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// What a width step may rebuild on the Meetings page, and what an arrow key may rebuild there.
// The page is hosted on its own in a window far outside every screen that is never ordered in,
// with an invented library of sixty meetings in four folders, a store, a home and defaults of
// this test's own. Ten steps inside one layout class run no shell and compute no Today overview.
// An arrow key runs neither the path bar's controls, the search row nor the Today band, and
// computes no Today overview.
//
// Counting bodies cannot prove that what the page shows still reaches the drawing, so after
// steps across every breakpoint and back, and after each kind of state change, the hosted page
// is compared with a freshly hosted page of the same state and width, by its accessibility nodes
// with their frames and by its bitmap. Where an old page keeps a scroll place or an accessibility
// name a fresh one has not built, the fresh page is given the same preset state first.
import AppKit
import Foundation
import Observation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Window resize meetings lists", .serialized)
struct WindowResizeMeetingsListsTests {
    @Test("ten width steps inside one layout class run no shell and no Today overview")
    @MainActor
    func widthStepsRunNoShell() async throws {
        for view in [FolderBrowserViewMode.list, .columns, .icons] {
            try await runWidthSteps(view: view)
        }
    }

    @Test("an arrow key runs the header controls, the search row and the Today band zero times")
    @MainActor
    func arrowKeySparesControlsSearchAndBand() async throws {
        let fixture = try MeetingsListsFixture()
        defer { fixture.close() }
        try fixture.prepare()
        let pageState = fixture.makeState(view: .list)
        let scope = fixture.home.path + "-arrow"
        fixture.hostPage(pageState, scope: scope, width: 1_500, height: 800)
        fixture.draw()
        try await fixture.settleInitial()

        let before = try await fixture.quietCounts(scope: scope)
        try #require(before.headerControls > 0, "the header controls are not counted")
        try #require(before.search > 0, "the search row is not counted")
        try #require(before.todayBand > 0, "the Today band is not counted")
        try #require(before.overviews > 0, "the Today overview is not counted")

        let monitor = try #require(fixture.keyMonitor(), "no key monitor took the page")
        for press in 0..<4 {
            try #require(monitor.configuration?.handler(.moveDown, .none) == true,
                         "the list did not take arrow press \(press)")
            fixture.draw()
            try await fixture.settle(120)
            fixture.draw()
        }
        let after = try await fixture.quietCounts(scope: scope)
        #expect(after.headerControls == before.headerControls, "an arrow key ran the header controls")
        #expect(after.search == before.search, "an arrow key ran the search row")
        #expect(after.todayBand == before.todayBand, "an arrow key ran the Today band")
        #expect(after.overviews == before.overviews, "an arrow key computed the Today overview")
    }

    @Test("breakpoints and state changes match a fresh page in every view")
    @MainActor
    func breakpointsAndStateChangesMatchFreshHost() async throws {
        for view in [FolderBrowserViewMode.list, .columns, .icons] {
            try await runStateSequence(view: view)
        }
    }
}

// MARK: - Width steps

@MainActor
private func runWidthSteps(view: FolderBrowserViewMode) async throws {
    let fixture = try MeetingsListsFixture()
    defer { fixture.close() }
    try fixture.prepare()
    let pageState = fixture.makeState(view: view)
    let scope = fixture.home.path + "-steps-" + view.rawValue
    let width: CGFloat = 1_500
    fixture.hostPage(pageState, scope: scope, width: width, height: 800)
    fixture.draw()
    try await fixture.settleInitial()

    let before = try await fixture.quietCounts(scope: scope)
    try #require(before.todayBand > 0, "the Today band is not counted in \(view.rawValue)")
    try #require(before.header > 0, "the path bar is not counted in \(view.rawValue)")
    try #require(before.headerControls > 0, "the header controls are not counted in \(view.rawValue)")
    try #require(before.search > 0, "the search row is not counted in \(view.rawValue)")
    try #require(before.panes > 0, "the panes are not counted in \(view.rawValue)")
    try #require(before.preview > 0, "the preview pane is not counted in \(view.rawValue)")
    try #require(before.modelControl > 0, "the model control is not counted in \(view.rawValue)")
    try #require(before.overviews > 0, "the Today overview is not counted in \(view.rawValue)")
    if view == .columns {
        try #require(before.columns > 0, "the columns are not counted")
    }

    for step in 1...10 {
        fixture.setWidth(width - CGFloat(8 * step))
        fixture.draw()
        try await fixture.settle(16)
    }
    fixture.draw()
    try await fixture.settle(200)
    let after = try await fixture.quietCounts(scope: scope)
    #expect(after == before,
            "a width step inside one layout class ran a shell or the Today overview in \(view.rawValue): \(after) vs \(before)")
}

// MARK: - Breakpoints and state changes

@MainActor
private func runStateSequence(view: FolderBrowserViewMode) async throws {
    let fixture = try MeetingsListsFixture()
    defer { fixture.close() }
    try fixture.prepare()
    let pageState = fixture.makeState(view: view)
    let scope = fixture.home.path + "-state-" + view.rawValue
    fixture.hostPage(pageState, scope: scope, width: 1_500, height: 800)
    fixture.draw()
    try await fixture.settleInitial()

    // Across every breakpoint of the page and back.
    try await fixture.stepWidths(from: 1_500, through: 360, by: -20)
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 360, height: 800),
        label: "\(view.rawValue) narrow", comparesX: view != .icons, comparesScrollerKnob: false)
    try await fixture.stepWidths(from: 360, through: 1_500, by: 20)
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 1_500, height: 800),
        label: "\(view.rawValue) wide again", leavingOut: [], comparesScrollerKnob: false)

    // A changed title.
    fixture.controller.updateMeetingTitle(id: fixture.parentMeetingIDs[0], title: "Invented parent meeting renamed")
    fixture.draw()
    try await fixture.settle(300)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 1_500, height: 800),
        label: "\(view.rawValue) changed title", comparesScrollerKnob: false)

    // A changed state inside the same minute. The rows of a place do not carry it.
    for status in [MeetingStatus.processing, .completed] {
        try fixture.store.updateMeetingStatus(id: fixture.parentMeetingIDs[0], status: status)
        fixture.controller.syncAppState()
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(
            fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 1_500, height: 800),
            label: "\(view.rawValue) state \(status.rawValue)", comparesX: view != .icons,
            comparesScrollerKnob: false)
    }

    // A moved meeting.
    fixture.controller.moveMeeting(id: fixture.parentMeetingIDs[1], toFolder: fixture.childFolderIDs[2])
    fixture.appState.filingNotice = nil
    fixture.draw()
    try await fixture.settle(300)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 1_500, height: 800),
        label: "\(view.rawValue) moved meeting", comparesScrollerKnob: false)

    // A new sort.
    pageState.sort = FolderSort(key: .name, ascending: true)
    fixture.draw()
    try await fixture.settle(300)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 1_500, height: 800),
        label: "\(view.rawValue) new sort", comparesScrollerKnob: false)

    // Another view, then the view this case draws.
    let other: FolderBrowserViewMode = view == .columns ? .icons : .columns
    pageState.view = other
    fixture.draw()
    try await fixture.settle(400)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 1_500, height: 800),
        label: "\(view.rawValue) in \(other.rawValue)", comparesScrollerKnob: false)
    pageState.view = view
    fixture.draw()
    try await fixture.settle(400)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(), scope: "fresh-" + UUID().uuidString, width: 1_500, height: 800),
        label: "\(view.rawValue) back again", comparesScrollerKnob: false)

    // Another selection through the arrow key, the first item of the folder: the newest child folder.
    let monitor = try #require(fixture.keyMonitor(), "no key monitor took the page")
    try #require(monitor.configuration?.handler(.moveDown, .none) == true, "the list did not take an arrow key")
    fixture.draw()
    try await fixture.settle(200)
    fixture.draw()
    let chosen = FolderBrowserItem.folder(fixture.childFolderIDs[0])
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(selection: chosen), scope: "fresh-" + UUID().uuidString,
                     width: 1_500, height: 800),
        label: "\(view.rawValue) another selection", comparesScrollerKnob: false)

    // New notes of the selected meeting inside the same minute, which only the preview draws.
    if view == .list {
        for _ in 0..<3 {
            try #require(monitor.configuration?.handler(.moveDown, .none) == true, "the list did not take an arrow key")
            fixture.draw()
        }
        let meetingID = fixture.parentMeetingIDs[0]
        try fixture.store.updateMeetingNotes(id: meetingID, formattedNotes: "Invented words for the preview.")
        fixture.controller.syncAppState()
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(
            fixture.page(pageState.snapshot(selection: .meeting(meetingID)), scope: "fresh-" + UUID().uuidString,
                         width: 1_500, height: 800),
            label: "list new notes", comparesScrollerKnob: false)
        for _ in 0..<3 {
            try #require(monitor.configuration?.handler(.moveUp, .none) == true, "the list did not take an arrow key")
            fixture.draw()
        }
    }

    // A search text typed into the field, mirrored on the fresh page from the preset query.
    let query = "Invented"
    fixture.typeSearch(query)
    fixture.draw()
    try await fixture.settle(500)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(selection: chosen, query: query), scope: "fresh-" + UUID().uuidString,
                     width: 1_500, height: 800),
        label: "\(view.rawValue) search text", comparesScrollerKnob: false)

    // A folded Today band.
    fixture.controller.updateConfig { $0.meetingsTodayFolded = true }
    fixture.draw()
    try await fixture.settle(400)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(selection: chosen, query: query), scope: "fresh-" + UUID().uuidString,
                     width: 1_500, height: 800),
        label: "\(view.rawValue) folded band", comparesScrollerKnob: false)

    // A new minute, handed in through the fixed clock.
    pageState.now = pageState.now.addingTimeInterval(61)
    fixture.draw()
    try await fixture.settle(400)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(selection: chosen, query: query), scope: "fresh-" + UUID().uuidString,
                     width: 1_500, height: 800),
        label: "\(view.rawValue) new minute", comparesScrollerKnob: false)

    // A changed zoom.
    let zoom = TranscriberTheme.zoom
    let resting = zoom.scale
    defer { zoom.setScale(resting) }
    zoom.setScale(resting == 1 ? 1.25 : 1)
    fixture.draw()
    try await fixture.settle(400)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(selection: chosen, query: query), scope: "fresh-" + UUID().uuidString,
                     width: 1_500, height: 800),
        label: "\(view.rawValue) zoomed", comparesScrollerKnob: false)
    zoom.setScale(resting)
    fixture.draw()
    try await fixture.settle(400)
    fixture.draw()
    try await fixture.expectMatchesFreshHost(
        fixture.page(pageState.snapshot(selection: chosen, query: query), scope: "fresh-" + UUID().uuidString,
                     width: 1_500, height: 800),
        label: "\(view.rawValue) zoom restored", comparesScrollerKnob: false)
}

// MARK: - The observed page state

/// The state a test parent gives the Meetings page through its environment: the view, the place,
/// the sort, the icon size, a preset selection and query, and the fixed clock. Holding these in an
/// observed parent lets the hosted page follow each change as the app's own parent does.
@MainActor
@Observable
private final class MeetingsPageTestState {
    var view: FolderBrowserViewMode
    var location: MeetingsFolderLocation
    var sort: FolderSort?
    var iconSize: FolderIconSize?
    var selection: FolderBrowserItem?
    var expanded: Set<Int64>?
    var query: String?
    var now: Date

    init(view: FolderBrowserViewMode, location: MeetingsFolderLocation, sort: FolderSort? = nil,
         iconSize: FolderIconSize? = nil, selection: FolderBrowserItem? = nil,
         expanded: Set<Int64>? = nil, query: String? = nil, now: Date) {
        self.view = view
        self.location = location
        self.sort = sort
        self.iconSize = iconSize
        self.selection = selection
        self.expanded = expanded
        self.query = query
        self.now = now
    }

    var render: MeetingsFolderBrowserRenderState {
        MeetingsFolderBrowserRenderState(location: location, view: view, sort: sort, iconSize: iconSize,
                                         selection: selection, expanded: expanded, query: query)
    }

    func snapshot(selection newSelection: FolderBrowserItem? = nil, query newQuery: String? = nil) -> MeetingsPageTestState {
        var chosen = selection
        if let newSelection { chosen = newSelection }
        return MeetingsPageTestState(view: view, location: location, sort: sort, iconSize: iconSize,
                                     selection: chosen, expanded: expanded,
                                     query: newQuery ?? query, now: now)
    }
}

/// Holds the Meetings page the way the app does: the page's parent owns its state and hands the
/// place, the view and the clock in through the environment.
@MainActor
private struct MeetingsListsPageHost: View {
    let appState: AppState
    let controller: TranscriberController
    let chrome: MeetingsListChrome
    let pageState: MeetingsPageTestState
    let counterScope: String

    var body: some View {
        let _ = pageState.render
        let _ = pageState.now
        MeetingsView(appState: appState, controller: controller, chrome: chrome, counterScope: counterScope)
            .environment(\.meetingsTodayNow, pageState.now)
            .environment(\.meetingsFolderBrowserRender, pageState.render)
    }
}

// MARK: - Run counts

private struct MeetingsShellCounts: Equatable {
    let todayBand: Int
    let header: Int
    let headerControls: Int
    let search: Int
    let panes: Int
    let preview: Int
    let modelControl: Int
    let columns: Int
    let overviews: Int
}

// MARK: - Accessibility nodes and bitmaps

/// One node of a hosted page's accessibility tree, read through the selectors the rendered view
/// probe uses, plus the identifier and the label the probe reads.
@MainActor
private struct ListsHostedNode {
    let node: NSObject

    private func object(_ name: String) -> Any? {
        let selector = NSSelectorFromString(name)
        return node.responds(to: selector) ? node.perform(selector)?.takeUnretainedValue() : nil
    }

    var identifier: String? { object("accessibilityIdentifier") as? String }
    var label: String? { object("accessibilityLabel") as? String }
    var children: [Any] { object("accessibilityChildren") as? [Any] ?? [] }

    var frame: CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.responds(to: selector) else { return .null }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return method(node, selector)
    }

    static func all(_ node: Any) -> [ListsHostedNode] {
        guard let node = node as? NSObject else { return [] }
        let element = ListsHostedNode(node: node)
        return [element] + element.children.flatMap { all($0) }
    }
}

/// One accessibility node of a hosted page, with its frame relative to the window.
private struct ListsPageNode: Equatable {
    let label: String?
    let identifier: String?
    let frame: CGRect
    var kind = ""
}

/// The complete content of one hosted page: its accessibility nodes and its bitmap.
private struct ListsPageSnapshot {
    let nodes: [ListsPageNode]
    let bitmap: NSBitmapImageRep
}

// MARK: - The fixture

/// The invented library and page host. Every path resolves under a temporary home, and the
/// defaults live in the argument domain, which is searched first and never stored.
@MainActor
private final class MeetingsListsFixture {
    let home: URL
    private(set) var store: DictationStore!
    private(set) var controller: TranscriberController!
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    let fixedNow: Date
    private(set) var parentFolderID: Int64 = 0
    private(set) var childFolderIDs: [Int64] = []
    private(set) var parentMeetingIDs: [Int64] = []
    private(set) var childMeetingIDs: [[Int64]] = [[], [], []]
    private var contentHeight: CGFloat = 800
    private var previousDefaults: [String: Any]?
    private var previousScale: CGFloat = 1
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    var appState: AppState { controller.appState }

    init() throws {
        home = FileManager.default.temporaryDirectory
            .appendingPathComponent("meetings-lists-widths-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: home.appendingPathComponent("Library/Preferences"), withIntermediateDirectories: true)
        let day = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_780_000_000))
        fixedNow = day.addingTimeInterval(12 * 3_600)
        let defaults = UserDefaults.standard
        previousDefaults = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        var values = previousDefaults ?? [:]
        values[TranscriberZoom.preferenceKey] = TranscriberZoomStep.actualSize.rawValue
        values[MeetingsFolderBrowserMemory.storageKey] =
            #"{"defaults":{"iconSize":"medium","sort":{"key":"lastMeeting","ascending":false}},"folders":{"all":{"pickedView":"list","sort":{"key":"lastMeeting","ascending":false},"iconSize":"medium"}}}"#
        values[MeetingsFolderBrowserMemory.storageKey + ".responsive"] = true
        values[SidebarOrder.preferenceKey] = ""
        defaults.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
        previousScale = TranscriberTheme.zoom.scale
        TranscriberTheme.zoom.reload()
        TranscriberTheme.zoom.setScale(1)
        _ = NSApplication.shared
        previousEnhanced = NSApp.accessibilityAttributeValue(enhancedAttribute)
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
    }

    func prepare() throws {
        let support = home.appendingPathComponent("library", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()

        parentFolderID = try store.createFolder(name: "Invented Parent")
        childFolderIDs = [
            try store.createFolder(name: "Invented Alpha", parentID: parentFolderID),
            try store.createFolder(name: "Invented Beta", parentID: parentFolderID),
            try store.createFolder(name: "Invented Gamma", parentID: parentFolderID),
        ]

        let transcript = String(repeating: "Invented transcript sentence with several invented words. ", count: 24)
        // The parent folder holds five meetings, two of them today so the Today band has cards.
        // The three child folders hold eighteen, eighteen and nineteen, newest first from Alpha.
        let parentStarts: [Date] = [
            fixedNow.addingTimeInterval(-1_800),
            fixedNow.addingTimeInterval(-5_400),
            fixedNow.addingTimeInterval(-11 * 86_400),
            fixedNow.addingTimeInterval(-12 * 86_400),
            fixedNow.addingTimeInterval(-13 * 86_400),
        ]
        for (index, start) in parentStarts.enumerated() {
            let title = "Invented parent meeting \(index)"
            let id = try store.insertMeeting(
                title: title, calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(1_800),
                rawTranscript: transcript, formattedNotes: "## Summary\n\nInvented notes for \(title).\n",
                micAudioPath: nil, systemAudioPath: nil, folderID: parentFolderID)
            parentMeetingIDs.append(id)
        }
        let childNames = ["alpha", "beta", "gamma"]
        let counts = [18, 18, 19]
        for (childIndex, name) in childNames.enumerated() {
            let baseDay = Double(childIndex + 1) * 2
            for index in 0..<counts[childIndex] {
                let title = "Invented \(name) meeting \(index)"
                let start = fixedNow.addingTimeInterval(-(baseDay * 86_400 + Double(index) * 3_600 + 7_200))
                let id = try store.insertMeeting(
                    title: title, calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(1_800),
                    rawTranscript: transcript, formattedNotes: "## Summary\n\nInvented notes for \(title).\n",
                    micAudioPath: nil, systemAudioPath: nil, folderID: childFolderIDs[childIndex])
                childMeetingIDs[childIndex].append(id)
            }
        }

        let configStore = makeTestConfigStore(supportDirectory: support)
        var config = AppConfig()
        config.hasCompletedOnboarding = true
        config.onboardingUseCase = OnboardingUseCase.meetings.rawValue
        configStore.save(config)
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore, downloadedBackendOptions: { [] })
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.settingsAvailabilityScan = { _ in SettingsModelAvailability() }
        controller.settingsAvailabilityFolderLook = { [:] }
        appState.upcomingCalendarEvents = [
            UnifiedCalendarEvent(id: "invented-event-1", title: "Invented calendar review",
                                 startDate: fixedNow.addingTimeInterval(1_800),
                                 endDate: fixedNow.addingTimeInterval(3_600),
                                 isAllDay: false, source: .eventKit, meetingURL: nil),
            UnifiedCalendarEvent(id: "invented-event-2", title: "Invented calendar handover",
                                 startDate: fixedNow.addingTimeInterval(9_000),
                                 endDate: fixedNow.addingTimeInterval(10_800),
                                 isAllDay: false, source: .eventKit, meetingURL: nil),
        ]
        controller.syncAppState()
        controller.openFolderBrowser(.folder(parentFolderID))
    }

    func makeState(view: FolderBrowserViewMode) -> MeetingsPageTestState {
        MeetingsPageTestState(view: view, location: .folder(parentFolderID), now: fixedNow)
    }

    func page(_ state: MeetingsPageTestState, scope: String, width: CGFloat, height: CGFloat) -> some View {
        MeetingsListsPageHost(appState: appState, controller: controller, chrome: MeetingsListChrome(),
                              pageState: state, counterScope: scope)
    }

    /// Hosts one page in a window far outside every screen that is never ordered in.
    func hostPage(_ state: MeetingsPageTestState, scope: String, width: CGFloat, height: CGFloat) {
        contentHeight = height
        host = NSHostingView(rootView: AnyView(page(state, scope: scope, width: width, height: height)))
        window = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: width, height: height),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        contentHeight = window.contentRect(forFrameRect: window.frame).height
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: window.frame).size)
    }

    func setWidth(_ width: CGFloat) {
        let frame = NSRect(x: -20_000, y: -20_000, width: width, height: contentHeight)
        window.setFrame(frame, display: false)
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: frame).size)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func settle(_ milliseconds: Int = 60) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    /// Lets the page's first appearance work finish before one check reads it.
    func settleInitial() async throws {
        try await settle(1_000)
        draw()
        try await settle(250)
        draw()
    }

    /// Waits until every shell count and the Today overview count have stood still for a while,
    /// so first appearance work that is not a width step cannot be taken for one.
    func quietCounts(scope: String) async throws -> MeetingsShellCounts {
        let deadline = ContinuousClock.now + .seconds(20)
        var last = MeetingsShellCounts(todayBand: -1, header: -1, headerControls: -1, search: -1,
                                       panes: -1, preview: -1, modelControl: -1, columns: -1, overviews: -1)
        var changedAt = ContinuousClock.now
        while ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(80))
            draw()
            let current = counts(scope: scope)
            if current == last {
                if changedAt.duration(to: .now) >= .milliseconds(1_500), !appState.settingsAvailabilityScanInFlight {
                    return current
                }
            } else {
                last = current
                changedAt = ContinuousClock.now
            }
        }
        Issue.record("the page never came to rest")
        return last
    }

    func counts(scope: String) -> MeetingsShellCounts {
        MeetingsShellCounts(
            todayBand: PerformanceCounters.value(.meetingsTodayBandRuns, scope: scope),
            header: PerformanceCounters.value(.meetingsHeaderRuns, scope: scope),
            headerControls: PerformanceCounters.value(.meetingsHeaderControlRuns, scope: scope),
            search: PerformanceCounters.value(.meetingsSearchRuns, scope: scope),
            panes: PerformanceCounters.value(.meetingsPanesRuns, scope: scope),
            preview: PerformanceCounters.value(.meetingsPreviewRuns, scope: scope),
            modelControl: PerformanceCounters.value(.meetingsModelControlRuns, scope: scope),
            columns: PerformanceCounters.value(.meetingsColumnRuns, scope: scope),
            overviews: PerformanceCounters.value(.meetingsTodayOverviewsMade, scope: scope))
    }

    /// Walks the width through the given steps, drawing and settling between them as a drag does.
    func stepWidths(from start: Int, through end: Int, by step: Int) async throws {
        for width in stride(from: start, through: end, by: step) {
            setWidth(CGFloat(width))
            draw()
            try await settle(16)
        }
        draw()
        try await settle(200)
    }

    private func views(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(views) }

    /// The page's own key monitor, the one the budget presses its keys through.
    func keyMonitor() -> TranscriberKeyMonitor.MonitorView? {
        views(host).compactMap { $0 as? TranscriberKeyMonitor.MonitorView }
            .first { $0.configuration?.isActive == true }
    }

    /// Types into the Meetings search field by giving its native field editor the text, as the
    /// person's keyboard does. A hidden window grants focus late or never, so the test gives the
    /// field the keyboard itself.
    func typeSearch(_ text: String) {
        func identifier(_ view: NSView) -> String? {
            let selector = NSSelectorFromString("accessibilityIdentifier")
            guard view.responds(to: selector) else { return nil }
            return view.perform(selector)?.takeUnretainedValue() as? String
        }
        func searchField(in view: NSView) -> NSTextField? {
            if let field = view as? NSTextField, field.isEditable, !field.isHiddenOrHasHiddenAncestor {
                if identifier(field) == "meetings.titleFilter" { return field }
                if (field.placeholderString ?? "").contains("Search") { return field }
            }
            for subview in view.subviews {
                if let found = searchField(in: subview) { return found }
            }
            return nil
        }
        guard let field = searchField(in: host) ?? views(host).compactMap({ $0 as? NSTextField })
            .first(where: { $0.isEditable && !$0.isHiddenOrHasHiddenAncestor }) else {
            Issue.record("the search field was not found")
            return
        }
        if field.currentEditor() == nil { _ = window.makeFirstResponder(field) }
        guard let editor = field.currentEditor() as? NSTextView else {
            Issue.record("the search field did not take the keyboard")
            return
        }
        editor.selectAll(nil)
        editor.insertText(text, replacementRange: editor.selectedRange())
    }

    /// The whole hosting view, with every finite accessibility frame relative to the window.
    func snapshot(host: NSView, window: NSWindow) -> ListsPageSnapshot? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        let origin = window.contentRect(forFrameRect: window.frame).origin
        var nodes: [ListsPageNode] = []
        for element in ListsHostedNode.all(host) {
            let screen = element.frame
            guard screen.minX.isFinite, screen.maxX.isFinite,
                  screen.minY.isFinite, screen.maxY.isFinite else { continue }
            nodes.append(ListsPageNode(label: element.label, identifier: element.identifier,
                                       frame: CGRect(x: screen.minX - origin.x, y: screen.minY - origin.y,
                                                     width: screen.width, height: screen.height),
                                       kind: String(describing: type(of: element.node))))
        }
        nodes.sort { a, b in
            if a.frame.minY != b.frame.minY { return a.frame.minY < b.frame.minY }
            if a.frame.minX != b.frame.minX { return a.frame.minX < b.frame.minX }
            if (a.identifier ?? "") != (b.identifier ?? "") {
                return (a.identifier ?? "") < (b.identifier ?? "")
            }
            return (a.label ?? "") < (b.label ?? "")
        }
        let rect = NSRect(origin: .zero, size: host.bounds.size)
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        host.cacheDisplay(in: rect, to: bitmap)
        return ListsPageSnapshot(nodes: nodes, bitmap: bitmap)
    }

    /// Every node of one page answers for one of the other. The cell of a text field reports a few
    /// points less height while its window holds the caret, so its height and top stay out.
    func nodesEqual(_ a: [ListsPageNode], _ b: [ListsPageNode], withX: Bool = true) -> Bool {
        guard a.count == b.count else { return false }
        var rest = b
        for node in a {
            guard let match = rest.firstIndex(where: {
                $0.label == node.label && $0.identifier == node.identifier && $0.kind == node.kind
                    && framesEqual($0.frame, node.frame, withX: withX, withHeight: node.kind != "_SystemTextFieldCell")
            }) else { return false }
            rest.remove(at: match)
        }
        return true
    }

    func framesEqual(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 0.5, withX: Bool = true,
                     withHeight: Bool = true) -> Bool {
        let across = abs(a.width - b.width) <= (withX ? tolerance : 1)
            && (!withX || abs(a.minX - b.minX) <= tolerance)
        return across && (withHeight
            ? abs(a.minY - b.minY) <= tolerance && abs(a.height - b.height) <= tolerance
            : abs(a.midY - b.midY) <= tolerance)
    }

    /// Two bitmaps of a page, equal within a small tolerance per pixel.
    func bitmapsEqual(_ a: NSBitmapImageRep, _ b: NSBitmapImageRep) -> Bool {
        guard a.pixelsWide == b.pixelsWide, a.pixelsHigh == b.pixelsHigh,
              a.samplesPerPixel == b.samplesPerPixel, a.bitsPerPixel == b.bitsPerPixel,
              let aData = a.bitmapData, let bData = b.bitmapData else { return false }
        let bytesPerPixel = max(1, a.bitsPerPixel / 8)
        let allowance = 100
        var mismatched = 0
        for y in 0..<a.pixelsHigh {
            let aRow = aData.advanced(by: y * a.bytesPerRow)
            let bRow = bData.advanced(by: y * b.bytesPerRow)
            for x in 0..<a.pixelsWide {
                let aPixel = aRow.advanced(by: x * bytesPerPixel)
                let bPixel = bRow.advanced(by: x * bytesPerPixel)
                var differs = false
                for byte in 0..<bytesPerPixel {
                    if abs(Int(aPixel[byte]) - Int(bPixel[byte])) > 4 { differs = true; break }
                }
                if differs {
                    mismatched += 1
                    if mismatched > allowance { return false }
                }
            }
        }
        return true
    }

    /// Hosts a fresh page of the same state and the width the window has now, next to the hosted
    /// one, and checks that the hosted page draws the same, by its accessibility nodes and by its
    /// bitmap. Polls until they agree, at most four seconds, so a busy machine does not fail.
    /// `leavingOut` names labels of nodes without an identifier that both sides skip.
    /// `comparesX` false skips the horizontal place and the bitmap: the gallery centres its tiles beside
    /// the room of a scroll bar, which a fresh page can measure one pass later than an open one.
    /// `comparesScrollerKnob` false skips the two parts a scroll bar is divided into by its knob.
    func expectMatchesFreshHost<Content: View>(_ content: Content, label: String,
                                               leavingOut: Set<String> = [],
                                               comparesX: Bool = true,
                                               comparesScrollerKnob: Bool = true) async throws {
        func kept(_ nodes: [ListsPageNode]) -> [ListsPageNode] {
            nodes.filter {
                !(leavingOut.contains($0.label ?? "") && ($0.identifier ?? "").isEmpty)
                    && (comparesScrollerKnob || $0.kind != "NSAccessibilityScrollerPart")
            }
        }
        let freshHost = NSHostingView(rootView: AnyView(content))
        let size = window.contentRect(forFrameRect: window.frame).size
        let freshWindow = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: size.width, height: size.height),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        freshWindow.isReleasedWhenClosed = false
        freshWindow.appearance = NSAppearance(named: .darkAqua)
        freshWindow.contentView = freshHost
        freshHost.frame = NSRect(origin: .zero, size: size)
        defer {
            freshWindow.contentView = nil
            freshWindow.close()
        }
        let deadline = ContinuousClock.now + .seconds(4)
        var nodesEqual = false
        var bitmapEqual = false
        var difference = ""
        while true {
            draw()
            freshHost.layoutSubtreeIfNeeded()
            freshWindow.displayIfNeeded()
            CATransaction.flush()
            if let mine = snapshot(host: host, window: window),
               let theirs = snapshot(host: freshHost, window: freshWindow) {
                nodesEqual = self.nodesEqual(kept(mine.nodes), kept(theirs.nodes), withX: comparesX)
                bitmapEqual = !comparesX || bitmapsEqual(mine.bitmap, theirs.bitmap)
                let pair = zip(kept(mine.nodes), kept(theirs.nodes)).first {
                    $0.label != $1.label || $0.identifier != $1.identifier || !framesEqual($0.frame, $1.frame)
                }
                // Counted, because two nodes without a label can stand at one place.
                func words(_ nodes: [ListsPageNode]) -> Set<String> {
                    var seen: [String: Int] = [:]
                    return Set(nodes.map { node in
                        let name = "\(node.kind) \(node.label ?? "no label") at \(node.frame)"
                        seen[name, default: 0] += 1
                        return "\(name) no. \(seen[name, default: 0])"
                    })
                }
                let (hosted, fresh) = (words(kept(mine.nodes)), words(kept(theirs.nodes)))
                difference = "\(mine.nodes.count) and \(theirs.nodes.count) nodes, first \(String(describing: pair)), "
                    + "only hosted \(hosted.subtracting(fresh).sorted()), only fresh \(fresh.subtracting(hosted).sorted())"
            }
            if nodesEqual && bitmapEqual { return }
            if ContinuousClock.now >= deadline { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(nodesEqual, "\(label): the hosted page did not draw the nodes a fresh host draws: \(difference)")
        #expect(bitmapEqual, "\(label): the hosted page did not draw the bitmap a fresh host draws")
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
