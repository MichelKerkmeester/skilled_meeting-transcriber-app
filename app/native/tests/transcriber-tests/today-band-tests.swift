// ───────────────────────────────────────────────────────────────
// MODULE: Today Band Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import EventKit
import Foundation
import HeadlessPresentationTestSupport
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

/// Stands in for macOS: the access it grants and the events it hands out only with that access.
private final class CalendarStub: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: EKAuthorizationStatus
    private var asked = 0
    let events: [UnifiedCalendarEvent]

    init(_ status: EKAuthorizationStatus, events: [UnifiedCalendarEvent]) {
        stored = status
        self.events = events
    }

    var status: EKAuthorizationStatus { lock.withLock { stored } }
    var requests: Int { lock.withLock { asked } }

    var reader: CalendarReader {
        CalendarReader(
            availableCalendars: { [] },
            upcomingEvents: { _, _, _, _ in self.status == .fullAccess ? self.events : [] },
            accessStatus: { self.status },
            requestAccess: {
                self.lock.withLock {
                    self.asked += 1
                    self.stored = .fullAccess
                }
                return true
            })
    }
}

@Suite("Calendar access in the Today band")
@MainActor
struct TodayBandCalendarTests {
    /// Noon, so an hour either side stays on the same day.
    private let now = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!

    private func event(_ id: String, days: Int = 0, hour: Int = 13) -> UnifiedCalendarEvent {
        let day = Calendar.current.date(byAdding: .day, value: days, to: now)!
        let start = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
        return UnifiedCalendarEvent(id: id, title: id, startDate: start, endDate: start.addingTimeInterval(1_800),
                                    isAllDay: false, source: .eventKit,
                                    meetingURL: URL(string: "https://meet.example.com/\(id)"))
    }

    private func makeController(_ stub: CalendarStub, accounts: [CalendarAccount] = []) -> TranscriberController {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("today-band-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
        try? store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore())
        controller.updateConfig { $0.onboardingUseCase = OnboardingUseCase.meetings.rawValue }
        controller.calendarReader = stub.reader
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: accounts)
        return controller
    }

    private func overview(_ controller: TranscriberController) -> TodayOverview {
        TodayOverviewLogic.overview(meetings: [], upcoming: controller.appState.todayBandEvents, now: now, calendar: .current)
    }

    @Test("Without access the row names what is missing and offers the one way to mend it", arguments: [
        (EKAuthorizationStatus.notDetermined, "Calendar access has not been given", "Allow access"),
        (.denied, "Calendar access is off", "Open System Settings"),
        (.restricted, "Calendar access is off", "Open System Settings"),
        (.writeOnly, "Calendar access only allows adding events", "Open System Settings"),
    ])
    func noAccess(status: EKAuthorizationStatus, message: String, action: String) async {
        let controller = makeController(CalendarStub(status, events: [event("sync")]))
        await controller.refreshUpcomingCalendarEvents()
        #expect(controller.appState.calendarAccessNotice == CalendarAccessNotice(message: message, action: action))
        #expect(overview(controller).statusLine(calendar: controller.appState.calendarAccess) == "Nothing recorded today")
        #expect(overview(controller).closingLine(calendar: controller.appState.calendarAccess) == nil)
    }

    @Test("Nothing is claimed before the calendar was read")
    func beforeTheFirstRead() {
        let controller = makeController(CalendarStub(.denied, events: []))
        #expect(controller.appState.calendarAccessNotice == nil)
        #expect(overview(controller).closingLine(calendar: controller.appState.calendarAccess) == nil)
    }

    @Test("A closed row stays closed, also after a restart, and a dictation-only setup never sees it")
    func closedRow() async throws {
        let controller = makeController(CalendarStub(.denied, events: []))
        await controller.refreshUpcomingCalendarEvents()
        #expect(controller.appState.calendarAccessNotice != nil)
        controller.updateConfig { $0.showCalendarAccessRow = false }
        #expect(controller.appState.calendarAccessNotice == nil)
        let saved = try JSONEncoder().encode(controller.config)
        #expect(try JSONDecoder().decode(AppConfig.self, from: saved).showCalendarAccessRow == false)
        #expect(try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8)).showCalendarAccessRow)

        controller.updateConfig {
            $0.showCalendarAccessRow = true
            $0.onboardingUseCase = OnboardingUseCase.dictation.rawValue
        }
        #expect(controller.appState.calendarAccessNotice == nil)
    }

    @Test("The button asks while macOS still asks, and the events appear without a restart")
    func grant() async {
        let stub = CalendarStub(.notDetermined, events: [event("sync", days: 1)])
        let controller = makeController(stub)
        var opened = 0
        controller.openCalendarPrivacy = { opened += 1 }
        await controller.refreshUpcomingCalendarEvents()
        #expect(overview(controller).cards.isEmpty)

        await controller.grantCalendarAccess()

        #expect(stub.requests == 1)
        #expect(opened == 0)
        #expect(controller.appState.calendarAccessNotice == nil)
        #expect(controller.appState.todayBandEvents.map(\.id) == ["sync"])
    }

    @Test("The button opens System Settings when macOS no longer asks",
          arguments: [EKAuthorizationStatus.denied, .restricted, .writeOnly])
    func openSettings(status: EKAuthorizationStatus) async {
        let stub = CalendarStub(status, events: [])
        let controller = makeController(stub)
        var opened = 0
        controller.openCalendarPrivacy = { opened += 1 }

        await controller.grantCalendarAccess()

        #expect(opened == 1)
        #expect(stub.requests == 0)
    }

    @Test("A connected account that answers needs no access from macOS, and one that fails does not count")
    func connectedAccount() async {
        let account = CalendarAccount(id: "google:a@example.com", email: "a@example.com", provider: .google)
        let controller = makeController(CalendarStub(.denied, events: []), accounts: [account])
        let meeting = event("remote", days: 1)
        controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(events: [meeting]) }
        await controller.refreshUpcomingCalendarEvents()
        #expect(controller.appState.calendarAccessNotice == nil)
        #expect(controller.appState.todayBandEvents.map(\.id) == ["remote"])
        controller.calendarAccountFetcher = { _, _, _ in throw URLError(.userAuthenticationRequired) }
        await controller.refreshUpcomingCalendarEvents()
        #expect(controller.appState.calendarAccessNotice?.message == "Calendar access is off")
    }

    @Test("With nothing left today the band names the next meeting of the coming days, outside the reminder window")
    func nextOfTheComingDays() async {
        let stub = CalendarStub(.fullAccess, events: [event("far", days: 2), event("early", days: 1, hour: 9)])
        let controller = makeController(stub)
        await controller.refreshUpcomingCalendarEvents()
        #expect(controller.appState.upcomingCalendarEvents.isEmpty)
        #expect(overview(controller).isEmpty)
        #expect(overview(controller).closingLine(calendar: controller.appState.calendarAccess)?
            .hasPrefix("Next: early, tomorrow ") == true)

        controller.appState.hiddenCalendarEventIDs = ["early"]
        #expect(overview(controller).nextLine?.hasPrefix("Next: far, ") == true)
        controller.appState.hiddenCalendarEventIDs = ["early", "far"]
        #expect(overview(controller).nextLine == nil)
    }

    @Test("A finished day without another meeting says so, and only with a readable calendar")
    func closingWords() {
        let done = ListFixture.meeting(1, "Standup", start: ListFixture.date(hour: 9))
        let day = TodayOverviewLogic.overview(meetings: [done], upcoming: [], now: ListFixture.now, calendar: ListFixture.calendar)
        #expect(day.closingLine(calendar: CalendarAccessSnapshot(status: .fullAccess, accountReadable: false)) == "No more meetings today")
        #expect(day.closingLine(calendar: CalendarAccessSnapshot(status: .denied, accountReadable: true)) == "No more meetings today")
        #expect(day.closingLine(calendar: CalendarAccessSnapshot(status: .denied, accountReadable: false)) == nil)
        #expect(day.closingLine(calendar: nil) == nil)
    }
}

// MARK: - THE BAND ON THE PAGE
/// The Meetings page beside the sidebar, read off what it draws. The page treats a fixed noon as
/// now, so invented meetings fall on today at any hour of the run.
@MainActor
final class TodayBandPage {
    static let wide = CGSize(width: 1028, height: 762)
    static let narrow = CGSize(width: 663, height: 722)
    /// The page of a 1225 by 800 window at 150 percent.
    static let zoomed = CGSize(width: 930, height: 742)
    /// The page of a 1410 by 690 window at 150 percent.
    static let zoomedWide = CGSize(width: 1115, height: 632)

    let controller: TranscriberController
    let probe: RenderedViewProbe<AnyView>
    private let root: URL
    private let store: DictationStore
    let now = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
    private(set) var ids: [String: Int64] = [:]

    struct Seed {
        var title: String
        var minutesAgo: Double
        var status: MeetingStatus = .completed
    }

    init(_ meetings: [Seed], events: [String] = [], eventsHaveCalls: Bool = true, size: CGSize = TodayBandPage.wide,
         location: MeetingsFolderLocation = .all, view: FolderBrowserViewMode? = .list, search: String? = nil,
         prepare: (TranscriberController) -> Void = { _ in }) throws {
        let now = self.now
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("today-band-page-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        store = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore())
        controller.updateConfig {
            // Without a finished setup a click on a card opens the setup window, which outlives the
            // page and takes the keyboard from the windows of later tests.
            $0.hasCompletedOnboarding = true
            $0.onboardingUseCase = OnboardingUseCase.meetings.rawValue
            $0.calendarMeetingLinksOnly = eventsHaveCalls
        }
        for seed in meetings {
            let start = now.addingTimeInterval(-seed.minutesAgo * 60)
            let id = try store.insertMeeting(
                title: seed.title, calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(1_200),
                rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
            if seed.status != .completed { try store.updateMeetingStatus(id: id, status: seed.status) }
            ids[seed.title] = id
        }
        controller.appState.upcomingCalendarEvents = events.enumerated().map { index, title in
            let start = now.addingTimeInterval(Double(index + 1) * 1_800)
            return UnifiedCalendarEvent(id: title, title: title, startDate: start, endDate: start.addingTimeInterval(1_200),
                                        isAllDay: false, source: .eventKit,
                                        meetingURL: eventsHaveCalls ? URL(string: "https://meet.example.com/\(index)") : nil)
        }
        controller.appState.isMeetingRecording = meetings.contains { $0.status == .recording }
        prepare(controller)
        controller.syncAppState()
        controller.openFolderBrowser(location)
        probe = RenderedViewProbe(AnyView(
            MeetingsView(appState: controller.appState, controller: controller)
                .environment(\.meetingsTodayNow, now)
                .environment(\.transcriberPresetSearch, search)
                .environment(\.meetingsFolderBrowserRender, view.map { MeetingsFolderBrowserRenderState(view: $0) })
        ), width: size.width, height: size.height)
    }

    /// The root in Icons with more folders than one row of the narrow page holds.
    static func manyFolders(size: CGSize) throws -> TodayBandPage {
        try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], events: ["Review"], size: size, location: .library, view: .icons) {
            for index in 1...8 { _ = $0.createFolder(name: "Folder \(index)") }
        }
    }

    /// How far under the top of the page the first meeting row of the list starts, on the day of
    /// the pictures: a finished, a processing and a live meeting with more coming up.
    static func firstRowTop(size: CGSize) async throws -> CGFloat {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 180), Seed(title: "Working", minutesAgo: 90, status: .processing),
                                      Seed(title: "Live", minutesAgo: 20, status: .recording)],
                                     events: ["Review", "Planning", "Handover"], size: size)
        defer { page.close() }
        page.record("Live")
        #expect(await page.reaches { page.card("Review") != nil && page.row("Live") != nil })
        await page.settle()
        // Screen coordinates grow upwards, so the top of the row is its greatest y.
        return page.probe.window.frame.maxY - frame(try #require(page.row("Live"))).maxY
    }

    var foldButton: RenderedAccessibilityNode? { button(TodayFinishedGroupLogic.foldTitle(isFolded: false)) }

    func close() {
        probe.close()
        try? FileManager.default.removeItem(at: root)
    }

    var host: NSView { probe.window.contentView! }

    func settle(_ rounds: Int = 10) async {
        for _ in 0..<rounds {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    /// Waits for the page to draw it. The deadline is generous, so a busy machine only waits longer.
    func reaches(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<150 {
            if condition() { return true }
            await settle(2)
        }
        return condition()
    }

    var nodes: [RenderedAccessibilityNode] { RenderedAccessibilityNode.all(host) }
    var labels: [String] { nodes.flatMap(\.text) }

    static func frame(_ node: RenderedAccessibilityNode) -> CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.node.responds(to: selector) else { return .null }
        let read = unsafeBitCast(node.node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return read(node.node, selector)
    }

    var band: RenderedAccessibilityNode? { nodes.first { $0.label == "Today" && !$0.children.isEmpty } }
    var bandNodes: [RenderedAccessibilityNode] { band.map { RenderedAccessibilityNode.all($0.node) } ?? [] }
    var bandLabels: [String] { bandNodes.flatMap(\.text) }
    var bandHeight: CGFloat { band.map { Self.frame($0).height } ?? 0 }
    /// What the page keeps under the band.
    var roomBelow: CGFloat {
        guard let band else { return 0 }
        return Self.frame(band).minY - probe.window.frame.minY
    }

    func card(_ title: String) -> RenderedAccessibilityNode? {
        bandNodes.first { $0.label?.hasPrefix("\(title), ") == true }
    }

    func isSelected(_ title: String) -> Bool {
        guard let node = card(title)?.node else { return false }
        return (node.value(forKey: "accessibilitySelected") as? Bool) ?? false
    }

    /// Everything drawn right of the page, by name. The page clips what a wider child pushes out.
    var outside: [String] {
        let edge = probe.window.frame.maxX + 1
        return nodes.filter { !($0.label ?? "").isEmpty && Self.frame($0).maxX > edge && Self.frame($0).width > 0 }.compactMap(\.label)
    }

    /// A meeting row of the list below the band. The row is one control that hints "Open meeting":
    /// its title stands on one of its children when the row draws faces, and in its own label
    /// when it combines its texts.
    func row(_ title: String) -> RenderedAccessibilityNode? {
        let matches = { (node: RenderedAccessibilityNode) -> Bool in
            node.label == title || node.label?.hasPrefix("\(title), ") == true
        }
        return nodes.first { $0.help == "Open meeting" && RenderedAccessibilityNode.all($0.node).contains(where: matches) }
            ?? nodes.first(where: matches)
    }

    func isMarked(_ title: String) -> Bool {
        // The marked row is the selected control whose own texts name the meeting.
        nodes.contains { node in
            (node.node.value(forKey: "accessibilitySelected") as? Bool) == true
                && RenderedAccessibilityNode.all(node.node).contains {
                    $0.label == title || $0.label?.hasPrefix("\(title), ") == true
                }
        }
    }

    /// The named actions a card offers, as VoiceOver lists them.
    func actions(_ title: String) -> [String] {
        guard let node = card(title)?.node, node.responds(to: NSSelectorFromString("accessibilityCustomActions")) else { return [] }
        return (node.value(forKey: "accessibilityCustomActions") as? [NSAccessibilityCustomAction])?.map(\.name) ?? []
    }

    /// Lets one meeting record, as the controller publishes it.
    func record(_ title: String) {
        controller.appState.activeMeetingCaptureID = ids[title]
        controller.appState.activeMeetingCaptureMode = .call
        controller.appState.isMeetingRecording = true
    }

    func button(_ label: String) -> RenderedAccessibilityNode? {
        bandNodes.first { $0.label == label && $0.role == "AXButton" }
    }

    /// One click in the middle of a card or a finished row, through the window as the mouse sends it.
    func click(_ title: String, at place: (CGRect) -> CGPoint = { CGPoint(x: $0.midX, y: $0.midY) }) async throws {
        TranscriberHeadlessPresentationOrderInTransparent(probe.window)
        await settle(4)
        let point = probe.window.convertPoint(fromScreen: place(Self.frame(try #require(card(title)))))
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            probe.window.sendEvent(try #require(NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: probe.window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)))
        }
        await settle(4)
    }

    /// The capture mode Command-L chose for an event, nil before any choice.
    func chosenMode(_ event: String) -> MeetingCaptureMode? {
        controller.appState.upcomingCalendarEvents.first { $0.id == event }
            .flatMap { controller.appState.eventCaptureModes[MeetingCaptureModeControl.choiceKey(for: $0)] }
    }

    /// Walks up from the list to the event, then runs its actions by key: Command-L, Shift-Command-M,
    /// and the arrows, Return and a listed shortcut with the Actions panel open.
    func checkEventKeys(_ event: String) async throws {
        #expect(await reaches { card(event) != nil })
        for _ in 0..<4 where !isSelected(event) { await key(.moveUp) }
        #expect(isSelected(event))

        #expect(await key(.shortcut(MeetingsBottomEdge.captureModeShortcut)))
        let first = try #require(chosenMode(event))

        #expect(await key(.shortcut(MeetingsBottomEdge.actionsShortcut)))
        #expect(await key(.shortcut(MeetingsBottomEdge.captureModeShortcut)))
        #expect(chosenMode(event) == first.toggled)

        #expect(await key(.shortcut(MeetingsBottomEdge.actionsShortcut)))
        // The join the card runs and its alternatives stand above the capture mode action.
        let alternatives = TodayEventPrimary.alternatives(
            hasMeetingURL: true, joinDefault: controller.config.meetingJoinDefaultAction, isRecordingBusy: false)
        for _ in 0...alternatives.count { #expect(await key(.moveDown)) }
        #expect(await key(.activate))
        #expect(chosenMode(event) == first)
        #expect(isSelected(event))

        #expect(!labels.contains { $0.contains("Target folder") })
        #expect(await key(.shortcut(MeetingsBottomEdge.moveShortcut)))
        #expect(await reaches { labels.contains { $0.contains("Target folder") } })
        #expect(await key(.escape))
    }

    /// Sends a command to the page as its key monitor does.
    @discardableResult
    func key(_ command: TranscriberListCommand) async -> Bool {
        func monitors(_ view: NSView) -> [TranscriberKeyMonitor.MonitorView] {
            ((view as? TranscriberKeyMonitor.MonitorView).map { [$0] } ?? []) + view.subviews.flatMap(monitors)
        }
        let used = monitors(host).contains { $0.configuration?.isActive == true && $0.configuration?.handler(command, .none) == true }
        await settle(4)
        return used
    }
}

@Suite("Today band on the Meetings page", .serialized)
@MainActor
struct TodayBandPageTests {
    typealias Seed = TodayBandPage.Seed
    private let foldTitle = TodayFinishedGroupLogic.foldTitle(isFolded: false)
    private let unfoldTitle = TodayFinishedGroupLogic.foldTitle(isFolded: true)

    @Test("Recorded, processing, live and upcoming meetings stand as cards in every view and at the root",
          arguments: [(MeetingsFolderLocation.all, FolderBrowserViewMode.list), (.all, .columns), (.library, .columns), (.library, .list)])
    func cards(location: MeetingsFolderLocation, view: FolderBrowserViewMode) async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 180), Seed(title: "Working", minutesAgo: 90, status: .processing),
                                      Seed(title: "Live", minutesAgo: 20, status: .recording)],
                                     events: ["Review", "Planning"], location: location, view: view)
        defer { page.close() }
        page.record("Live")
        #expect(await page.reaches { page.card("Live")?.label?.contains("Recording") == true })
        #expect(page.card("Working")?.label?.contains("Processing") == true)
        #expect(page.card("Live")?.label?.contains("Recording") == true)
        #expect(page.card("Review")?.label?.contains("Coming up") == true)
        #expect(page.card("Planning") != nil)
        #expect(page.card("Done") == nil)
        #expect(page.bandLabels.contains("Finished, 1 meeting"))
        #expect(!page.labels.contains { $0.hasPrefix("Up next") })
        let band = try #require(page.band)
        #expect(TodayBandPage.frame(band).width >= TodayBandPage.wide.width - 40)
    }

    @Test("A folder shows its own meetings of today without events or a word about the calendar, and no band without one")
    func folder() async throws {
        var folders: [Int64] = []
        let page = try TodayBandPage([Seed(title: "Filed", minutesAgo: 90, status: .failed), Seed(title: "Loose", minutesAgo: 60, status: .failed)],
                                     events: ["Review"]) {
            folders = ["Team", "Quiet"].compactMap($0.createFolder)
            $0.appState.calendarAccess = CalendarAccessSnapshot(status: .denied, accountReadable: false)
        }
        defer { page.close() }
        try #require(folders.count == 2)
        page.controller.moveMeeting(id: try #require(page.ids["Filed"]), toFolder: folders[0])
        #expect(await page.reaches { page.card("Review") != nil && page.card("Loose") != nil })
        #expect(page.bandLabels.contains { $0.contains("Calendar access is off") })

        page.controller.openFolderBrowser(.folder(folders[0]))
        #expect(await page.reaches { page.card("Filed") != nil && page.card("Loose") == nil })
        #expect(page.card("Review") == nil)
        #expect(!page.bandLabels.contains { $0.contains("Calendar access") || $0.contains("No more meetings") })

        page.controller.openFolderBrowser(.folder(folders[1]))
        #expect(await page.reaches { page.band == nil })
    }

    @Test("Unfiled shows its own meetings of today and no events, and a search shows no band")
    func hidden() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], events: ["Review"])
        defer { page.close() }
        #expect(await page.reaches { page.card("Review") != nil })
        page.controller.openFolderBrowser(.unfiled)
        #expect(await page.reaches { page.band != nil && page.card("Review") == nil })

        let search = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], events: ["Review"], search: "Done")
        defer { search.close() }
        #expect(await search.reaches { search.labels.contains { $0.hasPrefix("Done") } && search.band == nil })
    }

    @Test("A day without events keeps its finished meetings and says that nothing follows")
    func noEvents() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)]) {
            $0.appState.calendarAccess = CalendarAccessSnapshot(status: .fullAccess, accountReadable: false)
        }
        defer { page.close() }
        #expect(await page.reaches { page.bandLabels.contains { $0.contains("1 recorded · No more meetings today") } })
        #expect(page.bandLabels.contains("Finished, 1 meeting"))
    }

    @Test("Without calendar access the recorded meetings stay beside one row, and closing it is remembered")
    func accessRow() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)]) {
            $0.appState.calendarAccess = CalendarAccessSnapshot(status: .denied, accountReadable: false)
        }
        defer { page.close() }
        var opened = 0
        page.controller.openCalendarPrivacy = { opened += 1 }
        page.controller.calendarReader = CalendarStub(.denied, events: []).reader
        #expect(await page.reaches { page.bandLabels.contains { $0.contains("Calendar access is off") } })
        #expect(page.bandLabels.contains("Finished, 1 meeting"))
        #expect(page.button("Open System Settings")?.press() == true)
        #expect(await page.reaches { opened == 1 })
        page.controller.updateConfig { $0.showCalendarAccessRow = false }
        #expect(await page.reaches { !page.bandLabels.contains { $0.contains("Calendar access is off") } })
        #expect(page.band != nil)
    }

    @Test("Folded, the Up next line takes the place of the cards, and the choice is saved")
    func fold() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], events: ["Review", "Planning"])
        defer { page.close() }
        #expect(await page.reaches { page.button(foldTitle) != nil })
        let open = page.bandHeight
        #expect(page.button(foldTitle)?.press() == true)
        #expect(await page.reaches { page.button(unfoldTitle) != nil })
        #expect(page.controller.config.meetingsTodayFolded)
        #expect(page.bandLabels.contains { $0.hasPrefix("Up next, ") })
        #expect(page.card("Review") == nil)
        #expect(page.bandHeight <= 52 && page.bandHeight < open / 2)
        let saved = try JSONEncoder().encode(page.controller.config)
        #expect(try JSONDecoder().decode(AppConfig.self, from: saved).meetingsTodayFolded)
        #expect(page.button(unfoldTitle)?.press() == true)
        #expect(await page.reaches { page.card("Review") != nil })
        #expect(!page.bandLabels.contains { $0.hasPrefix("Up next, ") })
    }

    @Test("The arrows walk from the list into the band, through its cards and the finished group, and out again",
          arguments: [TodayBandPage.wide, TodayBandPage.narrow])
    func arrows(size: CGSize) async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 180), Seed(title: "Failed call", minutesAgo: 90, status: .failed)],
                                     events: ["Review"], size: size)
        defer { page.close() }
        #expect(await page.reaches { page.card("Review") != nil })
        #expect(!page.isSelected("Failed call"))
        for _ in 0..<4 where !page.bandNodes.contains(where: { $0.label == "Finished, 1 meeting" && $0.node.value(forKey: "accessibilitySelected") as? Bool == true }) {
            await page.key(.moveUp)
        }
        #expect(await page.key(.shortcut(TranscriberShortcut(" "))))
        #expect(await page.reaches { page.card("Done") != nil })
        #expect(await page.key(.moveDown))
        #expect(page.isSelected("Done"))
        await page.key(.moveUp)
        await page.key(.moveUp)
        #expect(page.isSelected("Review"))
        await page.key(.shortcut(.leftArrow))
        #expect(page.isSelected("Failed call"))
        await page.key(.activate)
        #expect(page.controller.appState.meetingsNavigationState == .document(try #require(page.ids["Failed call"])))
    }

    @Test("The search stands above the band and the band above the list, the order Tab walks",
          arguments: [TodayBandPage.wide, TodayBandPage.narrow])
    func pageOrder(size: CGSize) async throws {
        let page = try TodayBandPage([Seed(title: "Older call", minutesAgo: 1_800)], events: ["Review"], size: size)
        defer { page.close() }
        #expect(await page.reaches { page.card("Review") != nil && page.row("Older call") != nil })
        let search = TodayBandPage.frame(try #require(page.nodes.first { $0.role == "AXTextField" }))
        let band = TodayBandPage.frame(try #require(page.band))
        let row = TodayBandPage.frame(try #require(page.row("Older call")))
        // Screen coordinates grow upwards, so above means a larger y.
        #expect(search.minY >= band.maxY - 1)
        #expect(band.minY >= row.maxY - 1)
    }

    @Test("Down past the last stop of the band lands on the first row below")
    func leaveBand() async throws {
        let page = try TodayBandPage([Seed(title: "Failed call", minutesAgo: 90, status: .failed)])
        defer { page.close() }
        #expect(await page.reaches { page.card("Failed call") != nil })
        #expect(await page.key(.shortcut(MeetingsBottomEdge.todayShortcut)))
        #expect(page.isSelected("Failed call"))
        #expect(await page.key(.moveDown))
        #expect(!page.isSelected("Failed call"))
    }

    @Test("Command-T selects the card that records, a next one without a call, or the latest finished one")
    func commandT() async throws {
        let live = try TodayBandPage([Seed(title: "Live", minutesAgo: 20, status: .recording)], events: ["Review"])
        live.record("Live")
        #expect(await live.reaches { live.card("Live") != nil })
        await live.key(.shortcut(MeetingsBottomEdge.todayShortcut))
        #expect(live.isSelected("Live"))
        live.close()

        let noCall = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], events: ["Review"], eventsHaveCalls: false)
        #expect(await noCall.reaches { noCall.bandLabels.contains("next meeting") })
        await noCall.key(.shortcut(MeetingsBottomEdge.todayShortcut))
        #expect(noCall.isSelected("Review"))
        noCall.close()

        let done = try TodayBandPage([Seed(title: "First", minutesAgo: 180), Seed(title: "Last", minutesAgo: 60)])
        defer { done.close() }
        #expect(await done.reaches { done.band != nil })
        await done.key(.shortcut(MeetingsBottomEdge.todayShortcut))
        #expect(await done.reaches { done.isSelected("Last") })
    }

    @Test("The narrow page runs the shortcuts and the Actions panel of a selected event")
    func narrowEventKeys() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], events: ["Review"], size: TodayBandPage.narrow, view: nil) {
            _ = $0.createFolder(name: "Target folder")
        }
        defer { page.close() }
        try await page.checkEventKeys("Review")
    }

    @Test("On the narrow page the shortcuts reach the row the page marks")
    func narrowRowKeys() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], size: TodayBandPage.narrow, view: nil) {
            _ = $0.createFolder(name: "Target folder")
        }
        defer { page.close() }
        #expect(await page.reaches { page.band != nil })
        #expect(await page.key(.shortcut(MeetingsBottomEdge.moveShortcut)))
        #expect(await page.reaches { page.labels.contains { $0.contains("Target folder") } })
    }

    @Test("On the narrow List the arrows keep the marked meeting inside the window")
    func narrowListFollowsTheArrows() async throws {
        let seeds = (1...20).map { Seed(title: String(format: "Call %02d", $0), minutesAgo: 3_000 + Double($0) * 90) }
        let page = try TodayBandPage(seeds, size: TodayBandPage.narrow, view: nil)
        defer { page.close() }
        #expect(await page.reaches { page.row("Call 01") != nil })
        for _ in 0..<9 { #expect(await page.key(.moveDown)) }
        #expect(await page.reaches { page.isMarked("Call 09") })
        await page.settle(20)
        let row = TodayBandPage.frame(try #require(page.row("Call 09")))
        let window = page.probe.window.frame
        #expect(row.height > 0)
        #expect(row.minY >= window.minY - 1 && row.maxY <= window.maxY + 1, "the marked row stands at \(row) in \(window)")
        await page.key(.activate)
        #expect(page.controller.appState.meetingsNavigationState == .document(try #require(page.ids["Call 09"])))
    }

    @Test("On the narrow List the arrows walk the places too, and a marked place reaches no meeting")
    func narrowListWalksPlaces() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 3_000)], size: TodayBandPage.narrow,
                                     location: .library, view: nil) {
            _ = $0.createFolder(name: "Target folder")
        }
        defer { page.close() }
        #expect(await page.reaches { page.labels.contains { $0.contains("Target folder") } })
        #expect(await page.key(.shortcut(MeetingsBottomEdge.deleteShortcut)) == false)
        await page.key(.moveDown)
        await page.key(.moveDown)
        await page.key(.moveDown)
        await page.key(.activate)
        let folder = try #require(page.controller.appState.folders.first { $0.name == "Target folder" })
        #expect(page.controller.appState.folderBrowserLocation == .folder(folder.id))
    }

    @Test("A new folder on the narrow List opens its name field inside the window")
    func narrowNewFolderField() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 3_000)], size: TodayBandPage.narrow,
                                     location: .library, view: nil) {
            for index in 1...12 { _ = $0.createFolder(name: String(format: "Folder %02d", index)) }
        }
        defer { page.close() }
        #expect(await page.reaches { page.labels.contains { $0.contains("Folder 01") } })
        let plus = try #require(page.nodes.first { $0.role == "AXButton" && $0.label?.hasPrefix("New folder in") == true })
        #expect(plus.press())
        #expect(await page.reaches { (page.probe.window.firstResponder as? NSTextView)?.isFieldEditor == true })
        #expect(await page.reaches { (page.probe.window.firstResponder as? NSTextView)?.string == "New Folder" })
    }

    @Test("Back at the library root no words of a search are left")
    func rootHasNoSearch() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], events: ["Review"], search: "zebra")
        defer { page.close() }
        #expect(await page.reaches { page.band == nil })
        page.controller.openFolderBrowser(.library)
        #expect(await page.reaches { page.band != nil })
    }

    @Test("With a folder or All meetings marked no key and no action reaches a meeting", arguments: [
        TodayBandPage.narrow, TodayBandPage.wide,
    ], [FolderBrowserViewMode.icons, .columns])
    func placeMarked(size: CGSize, view: FolderBrowserViewMode) async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], size: size, location: .library, view: view) {
            _ = $0.createFolder(name: "Target folder")
        }
        defer { page.close() }
        #expect(await page.reaches { page.band != nil })
        for shortcut in [MeetingsBottomEdge.deleteShortcut, MeetingsBottomEdge.renameShortcut, MeetingsBottomEdge.moveShortcut] {
            #expect(await page.key(.shortcut(shortcut)) == false)
        }
        await page.key(.shortcut(MeetingsBottomEdge.actionsShortcut))
        #expect(await page.reaches { page.labels.contains { $0.contains("New folder") } })
        #expect(!page.labels.contains { $0.contains("Delete meeting") || $0.contains("Move to folder") })
        await page.key(.escape)
        await page.key(.activate)
        #expect(page.controller.appState.meetingsNavigationState == .browser)
        #expect(page.controller.appState.folderBrowserLocation == .all)
    }

    @Test("In Icons and Columns on the narrow page the shortcuts reach a marked meeting", arguments: [FolderBrowserViewMode.icons, .columns])
    func meetingMarked(view: FolderBrowserViewMode) async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 60)], size: TodayBandPage.narrow, view: view) {
            _ = $0.createFolder(name: "Target folder")
        }
        defer { page.close() }
        #expect(await page.reaches { page.band != nil })
        #expect(await page.key(.shortcut(MeetingsBottomEdge.moveShortcut)))
        await page.key(.escape)
        await page.key(.escape)
        await page.key(.activate)
        #expect(page.controller.appState.meetingsNavigationState == .document(try #require(page.ids["Done"])))
    }

    @Test("Only the meeting that records can be stopped, paused or switched from its card and row",
          arguments: [TodayBandPage.wide, TodayBandPage.narrow])
    func leftOverRecording(size: CGSize) async throws {
        let page = try TodayBandPage([Seed(title: "Left over", minutesAgo: 30, status: .recording),
                                      Seed(title: "Real one", minutesAgo: 10, status: .recording)],
                                     events: ["Review"], size: size)
        defer { page.close() }
        #expect(await page.reaches { page.card("Left over") != nil })
        // With a call to join and nothing recording, the hint names the one press.
        page.controller.appState.isMeetingRecording = false
        #expect(await page.reaches { page.bandLabels.contains("join next meeting") })
        page.record("Real one")
        #expect(await page.reaches { page.actions("Real one").contains { $0.contains("Stop") } })
        let switchTitle = MeetingCaptureModeControl.switchTitle(from: .call)
        #expect(page.actions("Real one").contains(switchTitle))
        #expect(page.card("Left over") != nil)
        #expect(!page.actions("Left over").contains { $0.contains("Stop") || $0 == switchTitle })
        #expect(page.card("Left over")?.label?.contains("Interrupted") == true)
        #expect(page.bandLabels.contains { $0.contains("1 interrupted") })
        #expect(page.bandLabels.contains("next meeting"))

        // The rows stand newest first, so the first is the real one and the next the left-over one.
        await page.key(.shortcut(MeetingsBottomEdge.actionsShortcut))
        #expect(await page.reaches { page.labels.contains { $0.contains("Pause recording") } })
        #expect(page.labels.contains { $0.contains("Stop recording") })
        await page.key(.escape)
        await page.key(.moveDown)
        await page.key(.moveDown)
        await page.key(.shortcut(MeetingsBottomEdge.actionsShortcut))
        #expect(await page.reaches { page.labels.contains { $0.contains("Open Real one") } })
        #expect(!page.labels.contains { $0.contains("Pause recording") || $0.contains("Stop recording") || $0 == switchTitle })
        #expect(await page.key(.shortcut(MeetingsBottomEdge.captureModeShortcut)) == false)
        await page.key(.escape)

        await page.key(.shortcut(MeetingsBottomEdge.todayShortcut))
        #expect(page.isSelected("Real one"))
        #expect(!page.isSelected("Left over"))
    }

    /// No session runs behind the page, so the controls do nothing here and only the page can move.
    @Test("On the narrow page a click on Stop or a capture icon does not open the meeting")
    func controlClicks() async throws {
        let page = try TodayBandPage([Seed(title: "Live", minutesAgo: 20, status: .recording)], events: ["Review"], size: TodayBandPage.narrow)
        defer { page.close() }
        page.record("Live")
        #expect(await page.reaches { page.actions("Live").contains { $0.contains("Stop") } })
        // A second click inside the double-click time would count as a double click, which opens the meeting.
        func pause() async { try? await Task.sleep(for: .seconds(NSEvent.doubleClickInterval + 0.2)) }
        let footer = CGFloat(17)
        // The In person icon first, then Stop.
        let controls: [(CGRect) -> CGPoint] = [
            { CGPoint(x: $0.maxX - 16, y: $0.maxY - 16) },
            // This card has no room for the badge beside Stop, its word and its key cap, so the
            // badge is gone and the Stop glyph stands on the card's text line, 12 points in.
            { CGPoint(x: $0.minX + 18, y: $0.minY + footer) },
        ]
        for (index, control) in controls.enumerated() {
            try await page.click("Live", at: control)
            #expect(page.controller.appState.meetingsNavigationState == .browser, "control \(index)")
            await pause()
        }
        // The room past Stop in the same line belongs to the card.
        try await page.click("Live") { CGPoint(x: $0.maxX - 16, y: $0.minY + footer) }
        #expect(page.controller.appState.meetingsNavigationState == .document(try #require(page.ids["Live"])))
    }

    @Test("The Icons view keeps its folders and the band inside the narrow page")
    func narrowIcons() async throws {
        let page = try TodayBandPage.manyFolders(size: TodayBandPage.narrow)
        defer { page.close() }
        #expect(await page.reaches { page.foldButton != nil })
        #expect((1...8).allSatisfy { index in page.nodes.contains { $0.label?.hasPrefix("Folder \(index)") == true } })
        #expect(page.outside == [])
    }

    @Test("One click opens a meeting where no preview shows it, and selects it where one does", arguments: ["Failed call", "Done"])
    func click(title: String) async throws {
        for (size, opens) in [(TodayBandPage.narrow, true), (TodayBandPage.wide, false)] {
            let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 180), Seed(title: "Failed call", minutesAgo: 90, status: .failed)],
                                         events: ["Review"], size: size)
            defer { page.close() }
            #expect(await page.reaches { page.card("Review") != nil })
            #expect(page.bandNodes.first { $0.label == "Finished, 1 meeting" }?.press() == true)
            #expect(await page.reaches { page.card("Done") != nil })
            try await page.click("Review")
            #expect(page.isSelected("Review"))
            #expect(page.controller.appState.meetingsNavigationState == .browser)
            try await page.click(title)
            if opens {
                #expect(page.controller.appState.meetingsNavigationState == .document(try #require(page.ids[title])))
            } else {
                #expect(page.isSelected(title))
                #expect(page.controller.appState.meetingsNavigationState == .browser)
            }
        }
    }

    /// The window keeps 38 points above the page, and the day may take the list no lower than
    /// 392 points of the window.
    @Test("At 1225 by 800 the first meeting row starts high enough under the band")
    func firstRowAtActualSize() async throws {
        let top = try await TodayBandPage.firstRowTop(size: TodayBandPage.wide)
        #expect(top <= 392 - 38, "the first row starts at \(top) of the page")
    }

    /// The ring of Stop or Join reaches 4 points past its face. The inset is a view modifier with
    /// no measure of its own in the card's combined element, so this reads the source.
    @Test("The footer button of a card stands clear of the title in both forms of the band")
    func footerClearsTheTitle() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/meetings-today-overview.swift"), encoding: .utf8)
        #expect(source.contains(".frame(height: footerHeight, alignment: .leading)"))
        #expect(source.contains(".padding(.top, TranscriberTheme.spacing4)\n            }\n            .padding(.horizontal, MeetingsTodayOverviewMetrics.cardHorizontalInset)"))
        // The full card gives up under the button what the gap over it takes, so it keeps its height.
        #expect(source.contains(".padding(.bottom, TranscriberTheme.spacing4)\n            .frame(maxWidth: .infinity, alignment: .topLeading)"))
    }

    @Test("A tight header shortens the date and the Command-T hint before a count leaves, and drops the date last")
    func headerLadder() {
        typealias Form = TodayHeaderLogic.Form
        #expect(TodayHeaderLogic.forms(parts: 3) == [
            Form(date: .full, parts: 3, hint: .words),
            Form(date: .short, parts: 3, hint: .words),
            Form(date: .short, parts: 3, hint: .cap),
            Form(date: .full, parts: 2, hint: .words),
            Form(date: .short, parts: 2, hint: .words),
            Form(date: .short, parts: 2, hint: .cap),
            Form(date: .full, parts: 1, hint: .words),
            Form(date: .short, parts: 1, hint: .words),
            Form(date: .short, parts: 1, hint: .cap),
            Form(date: .full, parts: 0, hint: .words),
            Form(date: .short, parts: 0, hint: .words),
            Form(date: .short, parts: 0, hint: .cap),
            Form(date: .short, parts: 0, hint: .none),
            Form(date: .none, parts: 0, hint: .cap),
        ])
    }

    /// 588 points is the page at 150 percent in a window of 1225 points.
    @Test("At 150 percent a busy day keeps every count and the Command-T cap beside a short date")
    func headerKeepsTheHint() {
        let counts = ["2 recorded", "1 live", "3 coming up"]
        let dates: [TodayHeaderLogic.DateForm: String] = [.full: "Thursday, 9 October", .short: "Thu, 9 Oct"]
        let first = TodayHeaderLogic.forms(parts: 3).first { form in
            TodayHeaderLogic.rowWidth(
                date: dates[form.date], parts: Array(counts.prefix(form.parts)), finished: "Finished (1)",
                showsArrows: true, shortcut: form.hint == .none ? nil : MeetingsBottomEdge.todayShortcut.label,
                hintWords: form.hint == .words ? "next meeting" : nil, showsFold: true) <= 588
        }
        #expect(first == TodayHeaderLogic.Form(date: .short, parts: 3, hint: .cap))
    }

    @Test("A named next meeting outlasts the counts, keeps the date and is cut before it moves down")
    func headerLadderWithNextMeeting() {
        typealias Form = TodayHeaderLogic.Form
        #expect(TodayHeaderLogic.forms(parts: 2, namesNext: true) == [
            Form(date: .full, parts: 2, hint: .none),
            Form(date: .full, parts: 1, hint: .none),
            Form(date: .full, parts: 0, hint: .none),
            Form(date: .full, parts: 0, hint: .none, shortensTitle: true),
        ])
        let next = TodayNextLine(title: "Quillet weekly sync with the whole launch group", time: ", tomorrow 9:30")
        func width(_ shortens: Bool) -> CGFloat {
            TodayHeaderLogic.rowWidth(date: nil, parts: [], finished: nil, showsArrows: false, shortcut: nil,
                                      hintWords: nil, showsFold: false, next: next, shortensTitle: shortens)
        }
        #expect(width(true) < width(false))
        #expect(next.line == "Next: Quillet weekly sync with the whole launch group, tomorrow 9:30")
    }

    @Test("The compact band caps its finished rows and scrolls a second row of cards sideways")
    func compactRules() {
        #expect(TodayBandLayout.isCompact(height: TodayBandPage.zoomed.height, factor: 1.5))
        #expect(!TodayBandLayout.isCompact(height: TodayBandPage.wide.height, factor: 1))
        #expect(!TodayBandLayout.isCompact(height: TodayBandPage.narrow.height, factor: 1))
        #expect(TodayBandLayout.usesStrip(cards: 1, columns: 4, isCompact: true))
        #expect(!TodayBandLayout.usesStrip(cards: 14, columns: 7, isCompact: false))
        #expect(TodayBandLayout.usesStrip(cards: 15, columns: 7, isCompact: false))
        // A page too low for two rows keeps one, so the list still has more than half of it.
        #expect(!TodayBandLayout.usesStrip(cards: 7, columns: 7, isCompact: false, holdsSecondRow: false))
        #expect(TodayBandLayout.usesStrip(cards: 8, columns: 7, isCompact: false, holdsSecondRow: false))
        #expect(!TodayBandLayout.holdsSecondRow(height: TodayBandPage.wide.height, factor: 1))
        #expect(TodayBandLayout.holdsSecondRow(height: 900, factor: 1))
        #expect(!TodayBandLayout.holdsSecondRow(height: 900, factor: 1.5))
        #expect(TodayBandLayout.finishedRowLimit(isCompact: true) < TodayBandLayout.finishedRowLimit(isCompact: false))
    }

    @Test("A recording without a running capture counts as interrupted, not as live")
    func interrupted() {
        let card = TodayCard(id: .meeting(1), kind: .live, title: "Left over", start: Date(), end: Date())
        #expect(TodayOverviewLogic.isInterrupted(card, recordingID: nil))
        #expect(TodayOverviewLogic.isInterrupted(card, recordingID: 2))
        #expect(!TodayOverviewLogic.isInterrupted(card, recordingID: 1))
        #expect(TodayOverviewLogic.countLine(recorded: 1, live: 0, upcoming: 2, interrupted: 1)
            == "1 recorded · 1 interrupted · 2 coming up")
    }

    @Test("The arrows move the card row by whole cards and know which side hides some")
    func stripRules() {
        let content = TodayStripLogic.contentWidth(cards: 4, card: 168, spacing: 8)
        #expect(content == 696)
        #expect(!TodayStripLogic.hidesBefore(offset: 0))
        #expect(TodayStripLogic.hidesAfter(offset: 0, viewport: 588, content: content))
        #expect(!TodayStripLogic.hidesAfter(offset: 108, viewport: 588, content: content))
        #expect(!TodayStripLogic.hidesAfter(offset: 0, viewport: 0, content: content))
        #expect(TodayStripLogic.target(offset: 0, stride: 176, shown: 1, cards: 4, forward: true) == 1)
        #expect(TodayStripLogic.target(offset: 108, stride: 176, shown: 1, cards: 4, forward: true) == 1)
        #expect(TodayStripLogic.target(offset: 176, stride: 176, shown: 1, cards: 4, forward: false) == 0)
        #expect(TodayStripLogic.target(offset: 108, stride: 176, shown: 1, cards: 4, forward: false) == 0)
        #expect(TodayStripLogic.target(offset: 528, stride: 176, shown: 1, cards: 4, forward: true) == 3)
        // An arrow moves a page of whole cards and stops where the last page starts.
        #expect(TodayStripLogic.target(offset: 0, stride: 200, shown: 3, cards: 8, forward: true) == 3)
        #expect(TodayStripLogic.target(offset: 600, stride: 200, shown: 3, cards: 8, forward: true) == 5)
        #expect(TodayStripLogic.target(offset: 1000, stride: 200, shown: 3, cards: 8, forward: false) == 2)
    }

    @Test("The card row holds whole cards of one share and rests with the wanted card whole")
    func stripWholeCards() {
        // The row of a 1225 point window at 150 percent, then of a 1410 point one.
        for (viewport, shown) in [(CGFloat(882), 3), (CGFloat(1068), 3)] {
            let slots = TodayStripLogic.slots(viewport: viewport, cards: 6, minimum: 176, gap: 8, slots: 5, factor: 1.5)
            #expect(slots == shown)
            let width = TodayStripLogic.cardWidth(viewport: viewport, shown: slots, gap: 12)
            #expect(width >= 176 * 1.5)
            let row = TodayStripLogic.contentWidth(cards: slots, card: width, spacing: 12)
            #expect(row <= viewport && viewport - row < CGFloat(slots))
        }
        // Two meetings do not stretch across a wide band.
        #expect(TodayStripLogic.slots(viewport: 1200, cards: 2, minimum: 176, gap: 8, slots: 5, factor: 1) == 5)
        #expect(TodayStripLogic.lead(showing: 1, current: 0, shown: 3, cards: 6) == 0)
        #expect(TodayStripLogic.lead(showing: 3, current: 0, shown: 3, cards: 6) == 1)
        #expect(TodayStripLogic.lead(showing: 0, current: 2, shown: 3, cards: 6) == 0)
        #expect(TodayStripLogic.lead(showing: 5, current: 9, shown: 3, cards: 6) == 3)
    }

    @Test("Empty places give their room to the cards once a title would be cut")
    func emptyPlacesGiveWay() {
        let long = ["Vantor budget review", "Halvik launch standup"]
        // The three places of a 452 point pane, whose row is 420 wide.
        let share = TodayStripLogic.cardWidth(viewport: 420, shown: 3, gap: 8)
        #expect(TodayStripLogic.places(slots: 3, titles: long, share: share, factor: 1) == 2)
        #expect(TodayStripLogic.places(slots: 3, titles: long, share: share * 1.5, factor: 1.5) == 2)
        // Titles that fit keep the width of a quiet day.
        #expect(TodayStripLogic.places(slots: 3, titles: ["Sync", "Review"], share: share, factor: 1) == 3)
        // No place stands empty, and an unmeasured row is left alone.
        #expect(TodayStripLogic.places(slots: 2, titles: long, share: 100, factor: 1) == 2)
        #expect(TodayStripLogic.places(slots: 3, titles: long, share: 0, factor: 1) == 3)
    }

    @Test("The recording card's badge leaves first, then Stop's word, and Paused stays")
    func liveFooterForms() {
        #expect(TodayCardFooterLogic.liveForms(isPaused: false) == [
            TodayLiveFooterForm(showsShortcut: true),
            TodayLiveFooterForm(showsBadge: false, showsShortcut: true),
            TodayLiveFooterForm(showsBadge: false, showsStopLabel: false, showsShortcut: true),
            TodayLiveFooterForm(showsBadge: false, showsStopLabel: false),
        ])
        #expect(TodayCardFooterLogic.liveForms(isPaused: true) == [
            TodayLiveFooterForm(showsShortcut: true),
            TodayLiveFooterForm(),
            TodayLiveFooterForm(showsStopLabel: false, showsShortcut: true),
            TodayLiveFooterForm(showsStopLabel: false),
        ])
    }

    @Test("The paused footer keeps Paused and the Stop word while its key cap leaves")
    func pausedFooterKeepsBadgeAndStopWord() throws {
        let forms = TodayCardFooterLogic.liveForms(isPaused: true)
        let withoutShortcut = try #require(forms.first { $0.showsBadge && $0.showsStopLabel && !$0.showsShortcut })
        #expect(withoutShortcut == TodayLiveFooterForm())
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/meetings-today-overview.swift"), encoding: .utf8)
        #expect(source.contains("HStack(spacing: TranscriberTheme.spacing2) {\n            if form.showsBadge"))
        #expect(source.contains("static var stopLabelInset: CGFloat { TranscriberTheme.spacing2 }"))
        #expect(source.contains("let size: TranscriberControlSize = isCompact || row.action == .stop ? .compact : .regular"))
    }

    @Test("On a very wide page a card and a meeting row stop growing",
          arguments: [FolderBrowserViewMode.list, .columns])
    func veryWidePage(view: FolderBrowserViewMode) async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 180)], events: ["Review"],
                                     size: CGSize(width: 3000, height: 900), view: view)
        defer { page.close() }
        #expect(await page.reaches { page.card("Review") != nil && page.row("Done") != nil })
        let card = TodayBandPage.frame(try #require(page.card("Review")))
        #expect(card.width <= rem(TodayOverviewBand.cardMaximumWidth) + 1)
        // The row reads as its title, which stands right after the glyph at the row's leading edge.
        let title = TodayBandPage.frame(try #require(page.row("Done")))
        // The row stands in the middle of the pane between the places column and the preview.
        let panes = MeetingsPaneWidths.resolve(pane: 3000).fitted(pane: 3000)
        let middle = rem(panes.places) + (3000 - rem(panes.places) - rem(panes.preview)) / 2
        let leading = middle - rem(TranscriberPageGrid.wideColumn) / 2
        let titleX = title.minX - page.probe.window.frame.minX
        #expect(titleX > leading && titleX < leading + 60)
    }

    @Test("The header names a next meeting only while one follows")
    func nextMeetingHintRule() {
        #expect(TodayFinishedGroupLogic.showsNextMeetingHint(upcomingCount: 1))
        #expect(!TodayFinishedGroupLogic.showsNextMeetingHint(upcomingCount: 0))
    }

    @Test("Marks of the day line that touch stop a gap apart, overlapping ones keep their length")
    func dayLineMarks() {
        #expect(TodayDayLineLogic.markWidth(x: 0, end: 40, nextX: 40, minimum: 4, gap: 1) == 39)
        #expect(TodayDayLineLogic.markWidth(x: 0, end: 40, nextX: 60, minimum: 4, gap: 1) == 40)
        #expect(TodayDayLineLogic.markWidth(x: 0, end: 40, nextX: 20, minimum: 4, gap: 1) == 40)
        #expect(TodayDayLineLogic.markWidth(x: 0, end: 40, nextX: nil, minimum: 4, gap: 1) == 40)
    }

    @Test("An interrupted meeting's mark ends at the length it saved, and only the recording runs to now")
    func interruptedMarkEndsAtItsLength() throws {
        let start = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 9)))
        let windowStart = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 8)))
        let windowEnd = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 18)))
        let interrupted = TodayCard(id: .meeting(1), kind: .live, title: "Left over", start: start,
                                    end: windowEnd, storedLength: 1_800)
        // Thirty minutes from 9:00 in a window from 8:00 to 18:00 ends at 0.15, not at now.
        #expect(TodayDayLineLogic.endFraction(for: interrupted, recordingID: nil, spanEnd: 0.9,
                                               windowStart: windowStart, windowEnd: windowEnd) == 0.15)
        #expect(TodayDayLineLogic.endFraction(for: interrupted, recordingID: 2, spanEnd: 0.9,
                                               windowStart: windowStart, windowEnd: windowEnd) == 0.15)
        // The card that actually records keeps the span that runs to now.
        #expect(TodayDayLineLogic.endFraction(for: interrupted, recordingID: 1, spanEnd: 0.9,
                                               windowStart: windowStart, windowEnd: windowEnd) == 0.9)
        // With nothing saved the mark ends at its start and markWidth gives it the least width.
        let empty = TodayCard(id: .meeting(3), kind: .live, title: "Unstarted", start: start,
                              end: windowEnd, storedLength: 0)
        let end = TodayDayLineLogic.endFraction(for: empty, recordingID: nil, spanEnd: 0.9,
                                                windowStart: windowStart, windowEnd: windowEnd)
        #expect(TodayDayLineLogic.markWidth(x: end * 1_000, end: end * 1_000, nextX: nil, minimum: 4, gap: 1) == 4)
    }

    @Test("However many meetings a day has, the list keeps more than half of the page at 1225 by 800")
    func roomAtActualSize() async throws {
        let page = try TodayBandPage([Seed(title: "Done", minutesAgo: 180)], events: (1...16).map { "Event \($0)" })
        defer { page.close() }
        #expect(await page.reaches { page.card("Event 1") != nil })
        #expect(page.bandHeight <= 200)
        #expect(page.roomBelow >= page.host.bounds.height * 0.5)
    }

    @Test("A paused and resumed recording shows the sidebar's length on its card, not the time since the start")
    func liveClockWithoutPauses() async throws {
        let page = try TodayBandPage([Seed(title: "Standup", minutesAgo: 30, status: .recording)])
        defer { page.close() }
        let start = page.now.addingTimeInterval(-30 * 60)
        var recorded = MeetingRecordedTime(startedAt: start)
        recorded.setPaused(true, at: start.addingTimeInterval(10 * 60))
        recorded.setPaused(false, at: start.addingTimeInterval(25 * 60))
        #expect(TodayLiveClockLogic.clock(recorded: recorded, start: start, now: page.now, isPaused: false)
            == recorded.clock(at: page.now))
        #expect(recorded.clock(at: page.now) == "15:00")
        // Without a published recorded time the start stands in, and a paused length is not guessed.
        #expect(TodayLiveClockLogic.clock(recorded: nil, start: start, now: page.now, isPaused: false) == "30:00")
        #expect(TodayLiveClockLogic.clock(recorded: nil, start: start, now: page.now, isPaused: true) == nil)

        // The card ticks on the real clock, so a held reading keeps the drawn length still.
        var held = recorded
        held.setPaused(true, at: page.now)
        #expect(await page.reaches { page.card("Standup") != nil })
        page.record("Standup")
        page.controller.appState.meetingRecordedTime = held
        #expect(await page.reaches { page.card("Standup")?.label?.contains("live 15:00") == true })
    }

    @Test("A finished row of the band takes the list row's time and length columns")
    func finishedColumns() {
        let start = Date(timeIntervalSince1970: 1_765_447_200)
        let time = start.formatted(date: .omitted, time: .shortened)
        let done = TodayCard(id: .meeting(1), kind: .recorded(.completed), title: "Done",
                             start: start, end: start.addingTimeInterval(25 * 60))
        #expect(TodayFinishedGroupLogic.rowAccessories(for: done) == [.column(time, .time), .column("25m", .length)])
        // A note has no length and still keeps the column, so its time stays in line.
        let note = TodayCard(id: .meeting(2), kind: .recorded(.noteOnly), title: "Note", start: start, end: start)
        #expect(TodayFinishedGroupLogic.rowAccessories(for: note) == [.column(time, .time), .column("", .length)])
    }

    @Test("The panel's Interrupted row reads in the amber of the row and the card, though nothing runs it")
    func interruptedInk() {
        var state = TranscriberAction(id: "interrupted", title: "Interrupted", symbol: "record.circle", isEnabled: false)
        #expect(TranscriberActionPanelLogic.ink(of: state, resting: TranscriberTheme.textPrimary) == TranscriberTheme.textTertiary)
        state.stateTone = .warning
        #expect(TranscriberActionPanelLogic.ink(of: state, resting: TranscriberTheme.textPrimary) == TranscriberTheme.warningText)
    }
}

private func todayMeeting(_ id: Int64, _ title: String, at start: Date, minutes: Double,
                          status: MeetingStatus) -> MeetingRecord {
    MeetingRecord(id: id, title: title, startTime: ISO8601DateFormatter().string(from: start),
                  durationSeconds: minutes * 60, rawTranscript: "", formattedNotes: "", wordCount: 0,
                  folderID: nil, calendarEventID: nil, status: status)
}

private func todayEvent(_ title: String, at start: Date) -> UnifiedCalendarEvent {
    UnifiedCalendarEvent(id: title, title: title, startDate: start, endDate: start.addingTimeInterval(1_800),
                         isAllDay: false, source: .eventKit, meetingURL: URL(string: "https://meet.example.com/fixture"))
}

/// The band alone while nothing records, folded when it is given the line that takes its place.
@MainActor
private func todayBand(_ overview: TodayOverview, now: Date, upNext: AnyView? = nil) -> AnyView {
    AnyView(TodayOverviewBand(
        overview: overview,
        now: now,
        selection: nil,
        recordingID: nil,
        columns: TodayOverviewBand.columns(forWidth: 620),
        rowAction: { card in
            TodayCardActionLogic.resolve(kind: card.kind, hasMeetingURL: card.event?.meetingURL != nil,
                                         joinDefault: .joinAndRecord, isRecordingBusy: false)
        },
        isFolded: upNext != nil,
        onToggleFold: {},
        upNext: upNext,
        onSelect: { _ in },
        onActivate: { _ in },
        onRunRowAction: { _, _ in },
        onToggleFinished: {}
    ))
}

@Suite("Today card of an interrupted meeting")
@MainActor
struct TodayInterruptedCardTests {
    @Test("A recording without an end reads the length it saved, as its row does")
    func interruptedCardReadsItsLength() async throws {
        let now = try #require(Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date()))
        let meeting = todayMeeting(1, "Halvik handover", at: now.addingTimeInterval(-7_200), minutes: 25,
                                   status: .recording)
        let overview = TodayOverviewLogic.overview(meetings: [meeting], upcoming: [], now: now, calendar: .current)
        #expect(overview.cards.first?.storedLength == 1_500)
        let probe = RenderedViewProbe(todayBand(overview, now: now), width: rem(620), height: rem(300))
        defer { probe.close() }
        await probe.settle()
        #expect(probe.strings.contains { $0.hasPrefix("Halvik handover, ") && $0.contains(" · 25m, Interrupted") })
    }
}

// Extends the process-wide zoom suite and so shares its opt-in gate.
extension TranscriberZoomGlobalTests {
    @Test("At the 620 pane the head picks the same form at 100 and 150 percent, the date among it")
    func headerFormFollowsPaneWidth() async throws {
        defer { setGlobalZoom(.actualSize) }
        let now = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 30)))
        let meetings = [todayMeeting(1, "Quillet standup", at: now.addingTimeInterval(-9_000), minutes: 30, status: .recording),
                        todayMeeting(2, "Vantor budget review", at: now.addingTimeInterval(-5_400), minutes: 30, status: .processing),
                        todayMeeting(3, "Design handover", at: now.addingTimeInterval(-3_600), minutes: 30, status: .failed)]
        let overview = TodayOverviewLogic.overview(meetings: meetings,
                                                   upcoming: [todayEvent("Fixture review", at: now.addingTimeInterval(1_800))],
                                                   now: now, calendar: .current)
        let date = overview.day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        var forms: [[Bool]] = []
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(step)
            let probe = RenderedViewProbe(todayBand(overview, now: now), width: rem(620), height: rem(300))
            defer { probe.close() }
            await probe.settle()
            forms.append([probe.strings.contains(date), probe.strings.contains { $0.contains("1 coming up") }])
        }
        #expect(forms == [[true, true], [true, true]])
    }

    @Test("At the 620 pane the head keeps the date and tomorrow's time, however long the meeting's name",
          arguments: ["Quillet weekly sync",
                      "Quarterly planning review with the whole Vantor launch group and its partners"])
    func headerNamesTomorrow(title: String) async throws {
        defer { setGlobalZoom(.actualSize) }
        // A fixed day, so the date beside the line is as wide on every run.
        let now = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 12)))
        let start = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 9, minute: 30)))
        let meetings = [todayMeeting(1, "Vantor budget review", at: now.addingTimeInterval(-9_000), minutes: 30, status: .processing),
                        todayMeeting(2, "Design handover", at: now.addingTimeInterval(-3_600), minutes: 30, status: .completed)]
        let overview = TodayOverviewLogic.overview(meetings: meetings, upcoming: [todayEvent(title, at: start)],
                                                   now: now, calendar: .current)
        let next = try #require(overview.next)
        #expect(next.title == title)
        #expect(next.time.hasPrefix(", tomorrow "))
        let day = overview.day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(step)
            let probe = RenderedViewProbe(todayBand(overview, now: now), width: rem(620), height: rem(300))
            defer { probe.close() }
            await probe.settle()
            #expect(probe.strings.contains(day), "\(step.rawValue)%")
            let line = try #require(probe.nodes.first { ($0.label ?? "").hasSuffix(next.line) }).frame
            let head = try #require(probe.nodes.first { ($0.value ?? $0.label) == day }).frame
            #expect(abs(line.midY - head.midY) <= rem(4), "\(step.rawValue)%: the line stands beside the date")
            #expect(line.maxX <= probe.window.frame.maxX, "\(step.rawValue)%: \(line)")
        }
    }

    @Test("At the 620 pane a long title takes its own line and the controls stand under it")
    func foldedLineTakesTwoLines() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let now = try #require(Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date()))
        let title = "Quarterly planning review with the whole Vantor launch group and its partners"
        let overview = TodayOverviewLogic.overview(meetings: [], upcoming: [todayEvent(title, at: now.addingTimeInterval(1_800))],
                                                   now: now, calendar: .current)
        let card = try #require(overview.cards.first)
        let models = MeetingModelMenu(
            scope: .upcomingEvent, final: .mistral, live: .off, hasOwnChoice: true,
            defaultFinal: .local(.parakeetMultilingual), defaultLive: .off,
            finalOptions: MeetingModelCatalog.finalOptions(compatible: [.parakeetMultilingual],
                                                           isDownloaded: { _ in true }, mistral: .ready, languages: []),
            liveOptions: MeetingModelCatalog.liveOptions(availableIDs: [], finalModelHasPreview: true,
                                                         mistral: .ready, languages: []),
            needsConsent: false)
        let line = FolderBrowserTodayLine(card: card, more: 2, action: "Join & transcribe", onJoinNext: {},
                                          captureMode: .call, onSelectCaptureMode: { _ in }, models: models)
        let probe = RenderedViewProbe(todayBand(overview, now: now, upNext: AnyView(line)),
                                      width: rem(620), height: rem(300))
        defer { probe.close() }
        await probe.settle()

        let name = try #require(probe.nodes.first { $0.label == title || $0.value == title }).frame
        let join = try #require(probe.nodes.first { $0.role == "AXButton" && $0.label?.contains("Join & transcribe") == true }).frame
        let fold = try #require(probe.node(label: TodayFinishedGroupLogic.foldTitle(isFolded: true))).frame
        #expect(name.width >= rem(FolderBrowserTodayLine.titleFloor) - 1)
        #expect(join.maxY <= name.minY, "Join stands on the second line")
        #expect(abs(fold.midY - join.midY) <= rem(4), "the caret stands beside Join")
        #expect(fold.minX >= join.maxX)
        #expect(fold.maxX <= probe.window.frame.maxX)
    }

    @Test("At 150 percent the band is one row of cards and the list keeps more than half of the page")
    func todayBandHeights() async throws {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(step)
            for count in [1, 3, 12] {
                let page = try TodayBandPage([.init(title: "Done", minutesAgo: 180), .init(title: "Working", minutesAgo: 90, status: .processing)],
                                             events: (1...count).map { "Event \($0)" },
                                             size: step == .percent150 ? TodayBandPage.zoomed : TodayBandPage.wide, view: nil)
                defer { page.close() }
                #expect(await page.reaches { page.card("Working") != nil })
                #expect(page.bandHeight <= rem(step == .percent150 ? 146 : 250), "\(step.rawValue)% with \(count) events: \(page.bandHeight)")
                #expect(page.roomBelow >= page.host.bounds.height * 0.5, "\(step.rawValue)% with \(count) events: \(page.roomBelow)")
            }
        }
    }

    @Test("At 150 percent the Icons view keeps its folders and the fold button of the band inside the window")
    func todayBandIconsZoomed() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let page = try TodayBandPage.manyFolders(size: TodayBandPage.zoomed)
        defer { page.close() }
        #expect(await page.reaches { page.foldButton != nil })
        #expect((1...8).allSatisfy { index in page.nodes.contains { $0.label?.hasPrefix("Folder \(index)") == true } })
        #expect(page.outside == [])
        #expect(await page.key(.shortcut(MeetingsBottomEdge.deleteShortcut)) == false)
    }

    @Test("At 150 percent in the 1225 by 800 window the band answers its keys, and one click opens a meeting")
    func todayBandActionsZoomed() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let page = try TodayBandPage([.init(title: "Working", minutesAgo: 90, status: .processing)], events: ["Review"],
                                     size: TodayBandPage.zoomed, view: nil) { _ = $0.createFolder(name: "Target folder") }
        defer { page.close() }
        try await page.checkEventKeys("Review")
        try await page.click("Review")
        #expect(page.controller.appState.meetingsNavigationState == .browser)
        try await page.click("Working")
        #expect(page.controller.appState.meetingsNavigationState == .document(try #require(page.ids["Working"])))
    }

    @Test("At 150 percent the head keeps the date in a 1225 and a 1410 point window",
          arguments: [TodayBandPage.zoomed, TodayBandPage.zoomedWide], [true, false])
    func headerKeepsDate(size: CGSize, comingUp: Bool) async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let page = try TodayBandPage([.init(title: "Done", minutesAgo: 180),
                                      .init(title: "Working", minutesAgo: 90, status: .processing),
                                      .init(title: "Live one", minutesAgo: 20, status: .recording)],
                                     events: comingUp ? ["First", "Second", "Third"] : [], size: size, view: nil)
        defer { page.close() }
        #expect(await page.reaches { page.card("Working") != nil })
        if comingUp { page.record("Live one") }
        let day = page.now.formatted(.dateTime.weekday(.wide).day().month(.wide))
        #expect(await page.reaches { page.bandLabels.contains(day) }, "\(day) on \(size)")
        // The cards scroll sideways, so an event card may wait past the edge. Nothing else may.
        #expect(page.outside.filter { !$0.contains("Coming up") } == [])
        // The hint may leave for the date, the key it names does not.
        if comingUp { #expect(await page.key(.shortcut(MeetingsBottomEdge.todayShortcut))) }
    }

    @Test("At 150 percent the upcoming card keeps its footer in its column in both windows, and the list keeps half of the short page")
    func upcomingFooterStaysInItsColumn() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        // The pane beside the sidebar, in points before the zoom: 620 in a 1225 point window
        // and 743 in a 1410 point one. A column there holds the Join & transcribe word on its
        // own, without its key cap, which leaves first on a narrow card.
        for pane in [CGFloat(620), 743] {
            let columns = TodayOverviewBand.columns(forWidth: pane)
            let share = ((pane - 32) - CGFloat(columns - 1) * 8) / CGFloat(columns)
            #expect(share >= TodayOverviewBand.cardMinimumWidth, "the \(pane) pane: \(share)")
            #expect(share >= TodayStripLogic.cardWidth(holding: "Join & transcribe"), "the \(pane) pane: \(share)")
        }
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/meetings-today-overview.swift"), encoding: .utf8)
        #expect(source.contains("showsShortcut: showsReturnShortcut, leadsFooter: true)"))
        #expect(source.contains("showsShortcut: false, leadsFooter: true)"))
        for size in [TodayBandPage.zoomed, TodayBandPage.zoomedWide] {
            let page = try TodayBandPage([.init(title: "Done", minutesAgo: 180),
                                          .init(title: "Working", minutesAgo: 90, status: .processing)],
                                         events: ["Review", "Planning", "Handover"], size: size, view: nil)
            defer { page.close() }
            #expect(await page.reaches { page.card("Review") != nil })
            let card = TodayBandPage.frame(try #require(page.card("Review")))
            #expect(card.width >= rem(TodayOverviewBand.cardMinimumWidth) - 1, "\(card) on \(size)")
            #expect(card.maxX <= page.probe.window.frame.maxX + 1, "\(card) on \(size)")
            #expect(page.outside.filter { !$0.contains("Coming up") } == [], "\(size)")
            #expect(page.bandHeight <= rem(146), "\(size): \(page.bandHeight)")
            #expect(page.roomBelow >= page.host.bounds.height * 0.5, "\(size): \(page.roomBelow)")
        }
    }

    @Test("At 150 percent the first meeting row of a 1225 by 800 window starts high enough under the band")
    func firstRowZoomed() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        // The window keeps 58 points above the page at this zoom, and the day may take the list
        // no lower than 430 points of the window.
        let top = try await TodayBandPage.firstRowTop(size: TodayBandPage.zoomed)
        #expect(top <= 430 - 58, "the first row starts at \(top) of the page")
    }

    @Test("Folded on the 620 pane while a meeting records, Join only stays on the line of the title")
    func foldedLineStaysOneRow() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let title = "Quillet weekly sync"
        let page = try TodayBandPage([.init(title: "Done", minutesAgo: 180), .init(title: "Live", minutesAgo: 20, status: .recording)],
                                     events: [title, "Second", "Third"], size: TodayBandPage.zoomed) {
            $0.updateConfig { $0.meetingsTodayFolded = true }
        }
        defer { page.close() }
        page.record("Live")
        #expect(await page.reaches { page.button("Join only") != nil || page.bandLabels.contains { $0.contains("Join only") } })
        await page.settle()
        let name = TodayBandPage.frame(try #require(page.bandNodes.first { $0.label == title || $0.value == title }))
        let join = TodayBandPage.frame(try #require(page.bandNodes.first { $0.role == "AXButton" && $0.label?.contains("Join only") == true }))
        #expect(abs(name.midY - join.midY) <= rem(4), "the title and Join stand on one row")
        #expect(name.width >= rem(FolderBrowserTodayLine.titleFloor) - 1)
        #expect(page.outside == [])
        // The list may start one text line lower than on a quiet page, for the recording sentence.
        let top = page.probe.window.frame.maxY - TodayBandPage.frame(try #require(page.row("Live"))).maxY
        #expect(top <= 315 - 58, "the first row starts at \(top) of the page")
    }

    @Test("Folded on the 620 pane, the Up next line keeps every control inside the page")
    func foldedLineFitsZoomed() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let page = try TodayBandPage([.init(title: "Done", minutesAgo: 60)],
                                     events: ["Quarterly planning review", "Second"],
                                     size: TodayBandPage.zoomed, view: nil) { $0.updateConfig { $0.meetingsTodayFolded = true } }
        defer { page.close() }
        #expect(await page.reaches { page.bandLabels.contains { $0.hasPrefix("Up next, ") } })
        #expect(page.outside == [])
    }
}
