// ───────────────────────────────────────────────────────────────
// MODULE: Operator Navigation Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

/// A controller over a store and settings of its own.
@MainActor
private struct NavigationFixture {
    let root: URL
    let store: DictationStore
    let controller: TranscriberController

    init() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-operator-nav-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        store = DictationStore(databaseURL: root.appendingPathComponent("nav.db"))
        try store.migrateIfNeeded()
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: root))
    }

    func remove() { try? FileManager.default.removeItem(at: root) }

    /// Templates first, then People, so there is a page to go back to.
    func visitTemplatesThenPeople() {
        controller.appState.selectedTab = .templates
        controller.appState.pageVisits.record(controller.appState.pageVisit)
        controller.appState.selectedTab = .people
        controller.appState.pageVisits.record(controller.appState.pageVisit)
    }
}

/// Counts the times a field gives up its text, which is when an edit is saved.
@MainActor
private final class EditRecorder: NSObject, NSTextFieldDelegate {
    var ended: [String] = []

    func controlTextDidEndEditing(_ notification: Notification) {
        ended.append((notification.object as? NSTextField)?.stringValue ?? "")
    }
}

@MainActor
private func window(holding field: NSTextField? = nil) -> NSWindow {
    _ = NSApplication.shared
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 200), styleMask: [.titled],
                          backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    if let field {
        field.frame = NSRect(x: 20, y: 20, width: 200, height: 24)
        window.contentView?.addSubview(field)
    }
    return window
}

/// Lets the queued work of the main actor run until `condition` holds, for up to three seconds.
@MainActor
private func eventually(_ condition: () -> Bool) async -> Bool {
    for _ in 0..<150 {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(20))
    }
    return condition()
}

@MainActor
@Suite("Page history routing", .serialized)
struct PageHistoryRoutingTests {
    private func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("Mouse button 3 is back, button 4 is forward and every other button is ignored")
    func mouseButtons() {
        #expect(PageHistoryEvent.direction(of: .button(3)) == .back)
        #expect(PageHistoryEvent.direction(of: .button(4)) == .forward)
        #expect(PageHistoryEvent.direction(of: .button(2)) == nil)
        #expect(PageHistoryEvent.direction(of: .button(5)) == nil)
        #expect(PageHistoryEvent.direction(of: .button(0)) == nil)
    }

    @Test("A swipe to the left, a positive delta, goes back and a swipe to the right goes forward")
    func swipeDirections() {
        #expect(PageHistoryEvent.direction(of: .swipe(deltaX: 1)) == .back)
        #expect(PageHistoryEvent.direction(of: .swipe(deltaX: -1)) == .forward)
        // A swipe up or down has no horizontal delta.
        #expect(PageHistoryEvent.direction(of: .swipe(deltaX: 0)) == nil)
    }

    @Test("A side button press is read from the event, and a scroll is no source at all")
    func eventSources() throws {
        for number: Int64 in [3, 4] {
            let press = try #require(CGEvent(mouseEventSource: nil, mouseType: .otherMouseDown,
                                             mouseCursorPosition: .zero, mouseButton: .center))
            press.setIntegerValueField(.mouseEventButtonNumber, value: number)
            let event = try #require(NSEvent(cgEvent: press))
            #expect(PageHistoryEvent.source(of: event) == .button(Int(number)))
        }
        let scroll = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                                          wheel1: 0, wheel2: 40, wheel3: 0))
        #expect(PageHistoryEvent.source(of: try #require(NSEvent(cgEvent: scroll))) == nil)
    }

    @Test("Settings steps its own sections and every other page is a visit of the one history")
    func activePage() {
        for tab in DashboardTab.allCases {
            #expect(PageHistoryPage.resolve(selectedTab: tab) == (tab == .settings ? .settings : .visit))
        }
    }

    @Test("Every page goes both ways, and Settings through its sections")
    func pageActions() {
        #expect(PageHistoryRouter.outcome(direction: .back, page: .visit) == .step(.pageBack))
        #expect(PageHistoryRouter.outcome(direction: .forward, page: .visit) == .step(.pageForward))
        #expect(PageHistoryRouter.outcome(direction: .back, page: .settings) == .step(.settingsBack))
        #expect(PageHistoryRouter.outcome(direction: .forward, page: .settings) == .step(.settingsForward))
    }

    @Test("A menu closes first, and a sheet or another window keeps the press")
    func blockers() {
        let menu = PageHistoryFocus(hasSheet: false, hasMenu: true)
        let sheet = PageHistoryFocus(hasSheet: true, hasMenu: false)
        for direction in [PageHistoryDirection.back, .forward] {
            #expect(PageHistoryRouter.outcome(direction: direction, page: .visit, focus: menu) == .closeMenu)
            #expect(PageHistoryRouter.outcome(direction: direction, page: .visit, focus: sheet) == .pass)
            #expect(PageHistoryRouter.outcome(direction: direction, page: .visit, isOverMainWindow: false) == .pass)
        }
        // A menu opened by a sheet belongs to the sheet.
        #expect(PageHistoryRouter.outcome(direction: .back, page: .visit,
                                          focus: PageHistoryFocus(hasSheet: true, hasMenu: true)) == .pass)
    }

    @Test("With the cursor in a text field both directions step, the field keeps its text and takes the cursor back")
    func stepsFromATextField() async throws {
        let fixture = try NavigationFixture()
        defer { fixture.remove() }
        fixture.visitTemplatesThenPeople()
        let field = NSTextField()
        let recorder = EditRecorder()
        field.delegate = recorder
        let page = window(holding: field)
        defer { page.close() }
        #expect(page.makeFirstResponder(field))
        let editor = try #require(field.currentEditor() as? NSTextView)
        editor.insertText("half typed", replacementRange: editor.selectedRange())

        #expect(fixture.controller.routePageHistory(.back, from: page, mainWindow: page))
        #expect(await eventually { fixture.controller.appState.selectedTab == .templates })
        #expect(recorder.ended == ["half typed"], "The field did not save what was typed")
        // The field is still on the screen, as a page's search field is, so it types on.
        #expect(await eventually { (page.firstResponder as? NSTextView)?.delegate === field })
        #expect(field.stringValue == "half typed")
        #expect(field.currentEditor()?.selectedRange == NSRange(location: 10, length: 0))

        #expect(fixture.controller.routePageHistory(.forward, from: page, mainWindow: page))
        #expect(await eventually { fixture.controller.appState.selectedTab == .people })
    }

    @Test("A panel that hangs from the main window counts as it, and no window or another one does not")
    func windows() async throws {
        let fixture = try NavigationFixture()
        defer { fixture.remove() }
        fixture.visitTemplatesThenPeople()
        let main = window()
        let other = window()
        let child = window()
        main.addChildWindow(child, ordered: .above)
        defer {
            main.removeChildWindow(child)
            for each in [child, other, main] { each.close() }
        }
        #expect(!fixture.controller.routePageHistory(.back, from: other, mainWindow: main))
        #expect(!fixture.controller.routePageHistory(.back, from: nil, mainWindow: main))
        #expect(!fixture.controller.routePageHistory(.back, from: main, mainWindow: nil))
        fixture.controller.appState.globalSearchPresented = true
        #expect(!fixture.controller.routePageHistory(.back, from: main, mainWindow: main))
        fixture.controller.appState.globalSearchPresented = false
        #expect(fixture.controller.appState.selectedTab == .people)
        #expect(fixture.controller.routePageHistory(.back, from: child, mainWindow: main))
        #expect(fixture.controller.appState.selectedTab == .templates)
    }

    @Test("The controller installs one app-level monitor and the pages install none")
    func singleMonitor() throws {
        let controller = try source("controller.swift")
        #expect(controller.contains("NSEvent.addLocalMonitorForEvents(matching: [.otherMouseDown, .swipe])"))
        #expect(controller.contains("func installPageHistoryMonitor()"))
        #expect(controller.contains("PageHistoryRouter.outcome("))
        #expect(controller.contains("performPageHistoryAction(action"))
        #expect(controller.contains("case .pageBack: stepPage(forward: false)"))
        #expect(controller.contains("case .pageForward: stepPage(forward: true)"))
        #expect(controller.contains("attachedSheet != nil"))
        #expect(controller.contains("closeMenusForPageHistory()"))
        let views = try ["meetings-view.swift", "meeting-detail-view.swift", "settings-page.swift", "dashboard-root-view.swift"]
        for view in views {
            let text = try source(view)
            #expect(!text.contains(".otherMouseDown"), "\(view) installs a page-local back monitor")
            #expect(!text.contains(".swipe"), "\(view) installs a page-local swipe monitor")
        }
        let routing = try source("page-history-routing.swift")
        #expect(routing.contains("static let backMouseButton = 3"))
        #expect(routing.contains("static let forwardMouseButton = 4"))
    }
}

/// The folder browser before a person has moved to a row, and at the first move.
@MainActor
@Suite("Resting row", .serialized)
struct RestingRowTests {
    private let items: [FolderBrowserItem] = [.all, .unfiled, .folder(7)]

    @Test("No row is chosen at rest, a picture's preset or a row moved to is, and so is a search's first result")
    func chosenRow() {
        func chosen(presets: [FolderBrowserItem?] = [], stored: FolderBrowserItem? = nil, query: String = "") -> FolderBrowserItem? {
            FolderBrowserLogic.chosenItem(presets: presets, stored: stored, items: items, query: query)
        }
        #expect(chosen() == nil)
        #expect(chosen(query: "  ") == nil)
        #expect(chosen(stored: .folder(7)) == .folder(7))
        #expect(chosen(stored: .folder(8)) == nil)
        #expect(chosen(presets: [nil, .unfiled], stored: .folder(7)) == .unfiled)
        #expect(chosen(query: "launch") == .all)
    }

    @Test("Return runs the next card only while nothing is chosen and the card is drawn with an action")
    func returnAtRest() {
        func runs(chosen: FolderBrowserItem? = nil, today: MeetingsListItemID? = nil,
                  folded: Bool = false, action: TodayCardAction = .addToMeetings) -> Bool {
            FolderBrowserLogic.returnRunsNextCard(chosen: chosen, todaySelection: today, isFolded: folded, action: action)
        }
        #expect(runs())
        #expect(!runs(chosen: .all))
        #expect(!runs(today: .todayFinishedToggle))
        #expect(!runs(folded: true))
        #expect(!runs(action: .none))
    }

    @Test("At rest no row wears the plate, Return takes the coming meeting and the first arrow down chooses the first row")
    func restThenFirstArrow() async throws {
        let fixture = try NavigationFixture()
        defer { fixture.remove() }
        let controller = fixture.controller
        controller.updateConfig {
            $0.onboardingUseCase = OnboardingUseCase.meetings.rawValue
            // The coming meeting below has no call, and the calendar hides those unless told otherwise.
            $0.calendarMeetingLinksOnly = false
        }
        #expect(controller.createFolder(name: "Fixture folder") != nil)
        let now = try #require(Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date()))
        // An empty library draws its own first page, so one meeting of last week stands in it.
        let earlier = now.addingTimeInterval(-604_800)
        _ = try fixture.store.insertMeeting(
            title: "Synthetic review", calendarEventID: nil, startTime: earlier, endTime: earlier.addingTimeInterval(1_200),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
        let start = now.addingTimeInterval(1_800)
        // Without a call to join the card's action adds the meeting, which opens nothing outside.
        controller.appState.upcomingCalendarEvents = [
            UnifiedCalendarEvent(id: "resting-row", title: "Synthetic planning", startDate: start,
                                 endDate: start.addingTimeInterval(1_200), isAllDay: false, source: .eventKit,
                                 meetingURL: nil),
        ]
        controller.syncAppState()
        controller.openFolderBrowser(.library)
        let chrome = MeetingsListChrome()
        let probe = RenderedViewProbe(
            MeetingsView(appState: controller.appState, controller: controller, chrome: chrome)
                .environment(\.meetingsTodayNow, now)
                .defaultAppStorage(UserDefaults(suiteName: fixture.root.lastPathComponent) ?? .standard),
            width: rem(1_028), height: rem(760))
        defer { probe.close() }
        await probe.settle(20)
        func row(_ title: String) -> RenderedAccessibilityNode? {
            probe.nodes.first { $0.role == NSAccessibility.Role.button.rawValue && $0.label?.contains(title) == true }
        }
        func press(_ characters: String, code: UInt16) async throws {
            NSApp.sendEvent(try #require(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                windowNumber: probe.window.windowNumber, context: nil, characters: characters,
                charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)))
            await probe.settle(12)
        }
        for title in ["All meetings", "Unfiled", "Fixture folder"] {
            #expect(try #require(row(title)).isSelected == false, "\(title) looks chosen at rest")
        }
        #expect(chrome.bar?.primaryLabel == TodayEventPrimary.addToMeetings.label)

        try await press("\r", code: 36)
        #expect(try fixture.store.recentMeetings(limit: 5).contains { $0.title == "Synthetic planning" })
        #expect(controller.appState.folderBrowserLocation == .library, "Return opened a row nobody chose")

        try await press("\u{F701}", code: 125)
        #expect(row("All meetings")?.isSelected == true)
        #expect(row("Unfiled")?.isSelected == false)
        #expect(chrome.bar?.primaryLabel == "Open All meetings")
    }
}
