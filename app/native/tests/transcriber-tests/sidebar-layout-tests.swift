// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp
import TranscriberCore

// MARK: - 1. SECTIONS
@Suite("Sidebar sections")
struct SidebarSectionTests {
    @Test("Every destination sits under Library or Capture once, Chat and the Settings row under App")
    func grouping() {
        let sections = SidebarOrder.sections(from: "")
        #expect(sections.map(\.section) == [.library, .capture])
        #expect(sections[0].tabs == [.meetings, .templates, .people, .dictionary, .widgets])
        #expect(sections[1].tabs == [.dictations, .insights])
        #expect(SidebarOrder.footer == [.meetingChat, .settings])
        #expect(Set(SidebarOrder.displayOrder(from: "")) == Set(SidebarOrder.defaults).subtracting([.meetingChat]))
        #expect(SidebarOrder.footer.allSatisfy { SidebarSection.of($0) == .app })
        #expect(SidebarSection.allCases.map(\.title) == ["Library", "Capture", "App"])
    }

    @Test("Insights is a Capture destination with its label, icon and numbered shortcut")
    func insightsIsCaptureDestination() throws {
        #expect(SidebarSection.of(.insights) == .capture)
        #expect(DashboardTab.insights.sidebarLabel == "Insights")
        #expect(DashboardTab.insights.sidebarIcon == "chart.bar.xaxis")
        #expect(SidebarOrder.defaults.filter { $0 == .insights }.count == 1)
        #expect(SidebarOrder.defaults.firstIndex(of: .insights) == 1)
        let destinations = SidebarShortcuts.destinations(in: "")
        let shortcut = try #require(destinations.first { $0.tab == .insights }?.shortcut)
        #expect(shortcut.label == "⌘7")
    }

    /// Fails when a page added to the enum is left out of a list of rows, when an order saved before
    /// Widgets existed loses a row or its place, or when the keys do not follow the rows.
    @Test("Widgets is the last Library row with Command-5, also in an order saved before it existed")
    @MainActor
    func widgetsRow() throws {
        #expect(SidebarSection.of(.widgets) == .library)
        #expect(DashboardTab.widgets.sidebarLabel == "Widgets")
        #expect(DashboardTab.restored("widgets") == .widgets)
        #expect(TranscriberGlyphTranslation.descriptor(for: DashboardTab.widgets.sidebarIcon) != nil)
        let keys = Dictionary(uniqueKeysWithValues: SidebarShortcuts.destinations(in: "").map { ($0.tab, $0.shortcut.label) })
        #expect(keys == [.meetings: "⌘1", .templates: "⌘2", .people: "⌘3", .dictionary: "⌘4",
                         .widgets: "⌘5", .dictations: "⌘6", .insights: "⌘7", .meetingChat: "⌘8"])

        let before = "dictations,insights,meetings,templates,people,meetingChat,dictionary"
        #expect(SidebarOrder.sections(from: before)[0].tabs == [.meetings, .templates, .people, .dictionary, .widgets])
        #expect(SidebarShortcuts.shortcut(for: .widgets, in: before)?.label == "⌘5")

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("widgets-page-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory))
        #expect(controller.appState.widgetsPageScreen == .widgets)
        controller.openWidgetsPage(.home)
        #expect(controller.appState.selectedTab == .widgets)
        #expect(controller.appState.widgetsPageScreen == .home)
    }

    /// Fails when a saved order that names the Board opens on nothing, loses a row or a place, or
    /// when the stored name leads to no page.
    @Test("A saved order and a stored name of the Board work on without it", arguments: [
        "board,dictations,insights,meetings,templates,people,meetingChat,dictionary",
        "dictations,insights,meetings,templates,people,meetingChat,dictionary,board,widgets",
        "widgets,people,board,dictionary,insights,meetingChat,meetings,dictations,templates",
        "board",
    ])
    func savedBoardDropsOut(saved: String) {
        #expect(DashboardTab(rawValue: "board") == nil)
        #expect(DashboardTab.restored("board") == .meetings)
        let restored = SidebarOrder.tabs(from: saved)
        let named = saved.split(separator: ",").map(String.init).filter { $0 != "board" }
        #expect(Array(restored.map(\.rawValue).prefix(named.count)) == named)
        #expect(Set(restored) == Set(SidebarOrder.defaults) && restored.count == SidebarOrder.defaults.count)
        #expect(SidebarOrder.tabs(from: SidebarOrder.encode(restored)) == restored)
        #expect(SidebarShortcuts.destinations(in: saved).map(\.shortcut.label) == (1...8).map { "⌘\($0)" })
    }

    @Test("An older saved order gains missing defaults once and keeps its arrangement")
    func oldSavedOrderGainsInsights() {
        let saved = "dictionary,meetings,dictations"
        let restored = SidebarOrder.tabs(from: saved)
        #expect(restored.filter { $0 == .insights }.count == 1)
        let sections = SidebarOrder.sections(from: saved)
        #expect(sections[0].tabs == [.dictionary, .meetings, .templates, .people, .widgets])
        #expect(sections[1].tabs == [.dictations, .insights])
        #expect(SidebarOrder.tabs(from: SidebarOrder.encode(restored)) == restored)
    }

    @Test("A saved order drops retired rows and keeps every other entry in order with missing defaults appended")
    func savedSidebarOrderDropsRemovedRowsAndKeepsEveryOtherEntry() {
        let retiredFirst = "time" + "Turner"
        let retiredSecond = "vid" + "shots"
        let saved = "dictionary,\(retiredSecond),meetings,\(retiredFirst),people,meetingChat,insights"
        let restored = SidebarOrder.tabs(from: saved)
        #expect(restored == [.dictionary, .meetings, .people, .meetingChat, .insights, .dictations, .templates, .widgets])
        #expect(restored.filter { $0 == .insights }.count == 1)
        let sections = SidebarOrder.sections(from: saved)
        #expect(sections[1].section == .capture)
        #expect(sections[1].tabs == [.insights, .dictations])
        #expect(sections[0].tabs == [.dictionary, .meetings, .people, .templates, .widgets])
        #expect(SidebarOrder.tabs(from: SidebarOrder.encode(restored)) == restored)
    }

    @Test("A saved order keeps its order inside each section")
    func savedOrderWithinSections() {
        let saved = "dictionary,meetings,dictations,people"
        let sections = SidebarOrder.sections(from: saved)
        #expect(sections[0].tabs.prefix(3) == [.dictionary, .meetings, .people])
        #expect(sections[1].tabs.prefix(2) == [.dictations, .insights])
    }

    @Test("A drag lands only in its own section; a Move up keeps the row in its section")
    func dropsStayInSection() {
        #expect(SidebarOrder.acceptsDrop(of: .dictionary, onto: .meetings))
        #expect(!SidebarOrder.acceptsDrop(of: .dictionary, onto: .dictations))
        #expect(SidebarOrder.acceptsDrop(of: nil, onto: .dictations))
        let up = SidebarOrder.neighbors(of: .dictionary, in: "").above
        #expect(up == .people)
        let moved = SidebarOrder.moving(.dictionary, to: .people, in: "")
        #expect(SidebarOrder.sections(from: moved)[0].tabs == [.meetings, .templates, .dictionary, .people, .widgets])
        #expect(SidebarOrder.sections(from: moved)[1].tabs == SidebarOrder.sections(from: "")[1].tabs)
    }

    @Test("Move up and Move down see the neighbours of the same section only")
    func neighbours() {
        let first = SidebarOrder.neighbors(of: .dictations, in: "")
        #expect(first.above == nil && first.below == .insights)
        let second = SidebarOrder.neighbors(of: .insights, in: "")
        #expect(second.above == .dictations && second.below == nil)
        let last = SidebarOrder.neighbors(of: .dictionary, in: "")
        #expect(last.above == .people && last.below == .widgets)
        let widgets = SidebarOrder.neighbors(of: .widgets, in: "")
        #expect(widgets.above == .dictionary && widgets.below == nil)
        let footer = SidebarOrder.neighbors(of: .settings, in: "")
        #expect(footer.above == nil && footer.below == nil)
    }
}

// MARK: - 2. SHORTCUTS AND ACCESSORIES
@Suite("Sidebar shortcuts")
@MainActor
struct SidebarShortcutTests {
    @Test("Command-1 to Command-8 count the rows from the top, as the View menu binds them")
    func viewMenuBindsEveryHint() throws {
        let destinations = SidebarShortcuts.destinations(in: "")
        // Seven pages and Chat: Models and Shortcuts live in the Settings page.
        #expect(destinations.map(\.shortcut.label) == (1...8).map { "⌘\($0)" })
        #expect(destinations.map(\.tab) == Array((SidebarOrder.displayOrder(from: "") + [.meetingChat]).prefix(9)))

        let delegate = AppDelegate()
        delegate.sidebarOrderDefaults = try #require(UserDefaults(suiteName: "sidebar-keys-\(UUID())"))
        let mainMenu = delegate.standardMenus().mainMenu
        let viewMenu = try #require(mainMenu.item(withTitle: "View")?.submenu)
        #expect(Array(viewMenu.items.prefix(destinations.count)).map(\.title) == destinations.map(\.tab.sidebarLabel))
        for (tab, shortcut) in destinations {
            let item = try #require(viewMenu.item(withTitle: tab.sidebarLabel), "no View item for \(tab)")
            guard case .character(let key) = shortcut.key else { Issue.record("not a character key"); continue }
            #expect(item.keyEquivalent == key)
            #expect(item.keyEquivalentModifierMask == [.command])
            #expect(shortcut.isOwned(by: mainMenu))
            if tab != .dictations && tab != .meetings {
                #expect(item.action == #selector(AppDelegate.showSidebarDestination(_:)))
                #expect(item.representedObject as? String == tab.rawValue)
            }
        }
        #expect(SidebarShortcuts.search.isOwned(by: mainMenu))
    }

    @Test("Moving a row moves its number, and the View menu renumbers to match")
    func movingRenumbers() throws {
        let before = SidebarShortcuts.destinations(in: "")
        let moved = SidebarOrder.moving(.dictionary, to: .meetings, in: "")
        let after = SidebarShortcuts.destinations(in: moved)
        #expect(after.map(\.tab) == Array((SidebarOrder.displayOrder(from: moved) + [.meetingChat]).prefix(9)))
        #expect(SidebarShortcuts.shortcut(for: .dictionary, in: moved)?.label == "⌘1")
        #expect(SidebarShortcuts.shortcut(for: .dictionary, in: "") != SidebarShortcuts.shortcut(for: .dictionary, in: moved))
        #expect(Set(after.map(\.shortcut.label)) == Set(before.map(\.shortcut.label)))

        let defaults = try #require(UserDefaults(suiteName: "sidebar-renumber-\(UUID())"))
        let delegate = AppDelegate()
        delegate.sidebarOrderDefaults = defaults
        let mainMenu = delegate.standardMenus().mainMenu
        defaults.set(moved, forKey: SidebarOrder.preferenceKey)
        delegate.refreshDestinationItems(in: mainMenu)
        let viewMenu = try #require(mainMenu.item(withTitle: "View")?.submenu)
        #expect(viewMenu.item(withTitle: "Dictionary")?.keyEquivalent == "1")
        #expect(viewMenu.items.first?.title == "Dictionary")
        #expect(viewMenu.items.filter { $0.tag == AppDelegate.sidebarDestinationTag }.count == 8)
    }

    @Test("A destination without a key has none, and its tooltip is its name")
    func noKey() {
        #expect(SidebarShortcuts.shortcut(for: .settings, in: "") == nil)
        #expect(SidebarShortcuts.shortcut(for: .about, in: "") == nil)
        #expect(SidebarShortcuts.shortcut(for: .models, in: "") == nil)
        #expect(SidebarShortcuts.shortcut(for: .shortcuts, in: "") == nil)
        #expect(SidebarShortcuts.settings.label == "⌘,")
        #expect(SidebarShortcuts.help(for: .settings, label: "Settings", in: "") == "Settings")
        let first = SidebarOrder.displayOrder(from: "")[0]
        #expect(SidebarShortcuts.help(for: first, label: "Row", in: "") == "Row (⌘1)")
    }

    @Test("A saved order from before Chat moved to App drops Chat from the saved sections")
    func savedOrderWithChat() {
        let sections = SidebarOrder.sections(from: "timeline,meetingChat,meetings")
        #expect(!sections.flatMap(\.tabs).contains(.meetingChat))
        #expect(sections[0].tabs.first == .meetings)
    }

    @Test("Rows are Raycast's 28 points")
    func rowHeight() {
        #expect(SidebarMetrics.rowHeight == 28)
    }

    @Test("Hover shows the key in place of the count; Dictations counts its dictations")
    func accessories() {
        #expect(SidebarRowAccessory.accessory(for: .dictations, isHovered: false, dictationCount: 312) == .count(312))
        #expect(SidebarRowAccessory.accessory(for: .dictations, isHovered: true, dictationCount: 312)
            == SidebarShortcuts.shortcut(for: .dictations, in: "").map(SidebarRowAccessory.shortcut))
        #expect(SidebarRowAccessory.accessory(for: .dictations, isHovered: false, dictationCount: 0) == .none)
        #expect(SidebarRowAccessory.accessory(for: .about, isHovered: true, dictationCount: 5) == .none)
        #expect(SidebarRowAccessory.accessory(for: .dictionary, isHovered: false, dictationCount: 0, dictionaryCount: 35) == .count(35))
        #expect(SidebarRowAccessory.accessory(for: .dictionary, isHovered: false, dictationCount: 0, dictionaryCount: 0) == .none)
    }

    @Test("a capture that only closes its devices is not shown as a recording")
    func endingCaptureIsNotLive() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/organisms/sidebar-view.swift"), encoding: .utf8)
        #expect(source.contains("isRecording: appState.isMeetingRecording && !appState.isMeetingCaptureEnding"))
        #expect(SidebarCaptureLogic.state(activeID: 7, processingIDs: [], isRecording: false, isPaused: false) == .idle)
        #expect(SidebarCaptureLogic.state(activeID: 7, processingIDs: [7], isRecording: false, isPaused: false) == .processing(id: 7))
    }

    @Test("the sidebar capture control starts a meeting from every page and shows the live meeting")
    func captureControlState() {
        #expect(SidebarCaptureLogic.state(activeID: nil, processingIDs: [], isRecording: false, isPaused: false) == .idle)
        #expect(SidebarCaptureLogic.state(activeID: 7, processingIDs: [3], isRecording: true, isPaused: false) == .live(id: 7, paused: false))
        #expect(SidebarCaptureLogic.state(activeID: 7, processingIDs: [], isRecording: true, isPaused: true) == .live(id: 7, paused: true))
        #expect(SidebarCaptureLogic.state(activeID: nil, processingIDs: [3, 9], isRecording: false, isPaused: false) == .processing(id: 9))
        // A paused recording beside a processing meeting shows both: the paused pill with Stop,
        // and the processing pill under Start meeting.
        #expect(SidebarCaptureLogic.state(activeID: 7, processingIDs: [3], isRecording: true, isPaused: true)
            == .pausedAndProcessing(liveID: 7, processingID: 3))
        #expect(SidebarCaptureLogic.state(activeID: 7, processingIDs: [3, 9], isRecording: true, isPaused: true)
            == .pausedAndProcessing(liveID: 7, processingID: 9))
        for tab in DashboardTab.allCases {
            let folder = SidebarCaptureLogic.folderForNewMeeting(tab: tab, selectedFolderID: 42)
            #expect(folder == (tab == .meetings ? 42 : nil))
        }
        #expect(SidebarCaptureLogic.pillTitle(meetingTitle: "Weekly sync", live: true) == "Weekly sync")
        #expect(SidebarCaptureLogic.pillTitle(meetingTitle: nil, live: true) == "Live meeting")
        #expect(SidebarCaptureLogic.pillTitle(meetingTitle: "  ", live: false) == "Finished meeting")
        #expect(SidebarCaptureLogic.pillStatus(live: true, paused: false) == "Recording")
        #expect(SidebarCaptureLogic.pillStatus(live: true, paused: true) == "Paused")
        #expect(SidebarCaptureLogic.pillStatus(live: false, paused: false) == "Processing")
        let start = Date(timeIntervalSince1970: 0)
        #expect(TranscriberDateFormatting.elapsedClock(from: start, to: start.addingTimeInterval(1_269)) == "21:09")
        #expect(TranscriberDateFormatting.elapsedClock(from: start, to: start.addingTimeInterval(3_729)) == "1:02:09")
    }

    /// Fails when the clock runs on during a pause, or when a pause is counted twice.
    @Test("the recorded time stands still while the meeting is paused")
    func recordedTimeWithoutPauses() {
        let start = Date(timeIntervalSince1970: 0)
        func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }
        var time = MeetingRecordedTime(startedAt: start)
        #expect(time.clock(at: at(252)) == "04:12")
        time.setPaused(true, at: at(300))
        time.setPaused(true, at: at(360))
        #expect(time.isPaused)
        #expect(time.clock(at: at(301)) == "05:00" && time.clock(at: at(900)) == "05:00")
        time.setPaused(false, at: at(900))
        time.setPaused(false, at: at(950))
        #expect(!time.isPaused && time.seconds(at: at(960)) == 360)
        #expect(time.clock(at: at(600 + 3_724)) == "1:02:04")
    }

    @Test("no page or panel stops a recording without the question every other Stop asks")
    func stopAlwaysAsks() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        var asking: [String] = []
        for case let file as URL in files where file.pathExtension == "swift" {
            let text = try String(contentsOf: file, encoding: .utf8)
            #expect(!text.contains("controller.stopMeetingRecording("), "\(file.lastPathComponent) stops without asking")
            if text.contains("controller.requestStopMeetingRecording()") { asking.append(file.lastPathComponent) }
        }
        #expect(asking.contains("sidebar-view.swift"))
    }

    @Test("the arrows walk the folder tree, fold and unfold it and never leave it stuck")
    func treeKeys() {
        let folders = [
            MeetingFolder(id: 1, name: "Client projects", createdAt: "2026-01-01T10:00:00Z"),
            MeetingFolder(id: 2, name: "Workshops", parentID: 1, createdAt: "2026-01-01T10:00:00Z"),
            MeetingFolder(id: 4, name: "Research", createdAt: "2026-01-01T10:00:00Z"),
        ]
        let children: [Int64: [Int64]] = [1: [2]]
        func step(_ key: KeyEquivalent, _ id: Int64?, folded: Bool = false, open: Bool = true) -> SidebarTreeKeys.Step? {
            SidebarTreeKeys.step(key, on: id, visible: !open ? [] : folded ? [folders[0], folders[2]] : folders, childrenByParent: children,
                                 collapsed: folded ? [1] : [], isTreeOpen: open)
        }
        #expect(step(.downArrow, nil) == .focus(1))
        #expect(step(.rightArrow, nil) == .focus(1))
        #expect(step(.leftArrow, nil) == .toggleTree)
        #expect(step(.rightArrow, nil, open: false) == .toggleTree)
        #expect(step(.leftArrow, nil, open: false) == nil)
        #expect(step(.upArrow, 1) == .focusMeetings)
        #expect(step(.downArrow, 1) == .focus(2))
        #expect(step(.downArrow, 1, folded: true) == .focus(4))
        #expect(step(.downArrow, 4) == nil)
        #expect(step(.leftArrow, 1) == .toggle(1))
        #expect(step(.leftArrow, 1, folded: true) == .focusMeetings)
        #expect(step(.rightArrow, 1, folded: true) == .toggle(1))
        #expect(step(.rightArrow, 1) == .focus(2))
        #expect(step(.leftArrow, 2) == .focus(1))
        #expect(step(.rightArrow, 2) == nil)
        #expect(SidebarTreeKeys.accessibilityValue(depth: 1, isExpanded: nil, heldSelection: nil) == "Level 2")
        #expect(SidebarTreeKeys.accessibilityValue(depth: 0, isExpanded: false, heldSelection: "Workshops")
            == "Level 1, collapsed, contains selected folder Workshops")
        #expect(SidebarTreeKeys.heldText("Workshops") == "contains selected folder Workshops")
        #expect(SidebarTreeKeys.heldText(nil) == nil)
    }

    @Test("a focused sidebar row keeps the list keys and leaves commands to the page")
    func sidebarKeepsListKeys() {
        for key in [TranscriberShortcut.upArrow, .downArrow, .leftArrow, .rightArrow, .returnKey, .escape] {
            #expect(TranscriberKeyRouting.isListKey(key))
        }
        #expect(!TranscriberKeyRouting.isListKey(TranscriberShortcut("k", .command)))
        #expect(!TranscriberKeyRouting.isListKey(MeetingsBottomEdge.newMeetingShortcut))
    }

    @Test("a press in the page ends the sidebar's hold on the list keys, a press in the sidebar keeps it")
    @MainActor
    func pagePressEndsTheHold() async throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 400), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let content = try #require(window.contentView)
        let sidebar = SidebarPagePressMonitor.MonitorView(frame: NSRect(x: 0, y: 0, width: 196, height: 400))
        content.addSubview(sidebar)
        defer { sidebar.configure(isActive: false, onPress: {}) }
        func press(_ x: CGFloat, window number: Int) throws -> NSEvent {
            try #require(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: x, y: 200), modifierFlags: [], timestamp: 0,
                                            windowNumber: number, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        }
        var released = 0
        sidebar.configure(isActive: true) { released += 1 }
        #expect(sidebar.isPagePress(try press(400, window: window.windowNumber)))
        #expect(!sidebar.isPagePress(try press(100, window: window.windowNumber)))
        #expect(!sidebar.isPagePress(try press(400, window: 0)))
        // The press reaches the monitor through the app, and the hold ends after it.
        NSApplication.shared.sendEvent(try press(100, window: window.windowNumber))
        NSApplication.shared.sendEvent(try press(400, window: window.windowNumber))
        for _ in 0..<20 where released == 0 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(released == 1)
        sidebar.configure(isActive: false) { released += 1 }
        #expect(!sidebar.isPagePress(try press(400, window: window.windowNumber)))
    }

    @Test("the menu keys open the panel of the focused folder or destination row")
    func focusedRowMenu() {
        #expect(TranscriberKeyRouting.command(for: TranscriberShortcut(key: .f10, [.shift]), focus: .none, menuOwnsShortcut: false) == .itemMenu)
        #expect(TranscriberKeyRouting.command(for: TranscriberShortcut(key: .menuKey, []), focus: .none, menuOwnsShortcut: false) == .itemMenu)
        #expect(SidebarItemMenu.itemID(focusedFolder: 7, focusedTab: nil) == "sidebar-folder-7")
        // The Meetings page names its own row of the same folder folder-7.
        #expect(SidebarItemMenu.itemID(folder: 7) != "folder-7")
        #expect(SidebarItemMenu.itemID(focusedFolder: nil, focusedTab: .insights) == "sidebar-tab-\(DashboardTab.insights.rawValue)")
        #expect(SidebarItemMenu.itemID(focusedFolder: nil, focusedTab: nil) == nil)
    }

    @Test("every control of the column holds the keyboard, and each sidebar releases only its own hold")
    @MainActor
    func everyControlHoldsTheKeys() async throws {
        let state = AppState()
        #expect(!state.sidebarHoldsKeys)
        let rail = UUID(), overlay = UUID()
        state.sidebarKeyHolders.insert(overlay)
        state.sidebarKeyHolders.insert(rail)
        state.sidebarKeyHolders.remove(overlay)
        #expect(state.sidebarHoldsKeys)
        state.sidebarKeyHolders.remove(rail)
        #expect(!state.sidebarHoldsKeys)

        // The column binds one focus state around everything it draws, which this window proves for a
        // control without a focus state of its own.
        final class Log { var holds = false }
        struct Column: View {
            let log: Log
            @FocusState private var holdsKeys: Bool
            @FocusState private var start: Bool
            var body: some View {
                VStack { Text("Start").focusable(interactions: .edit).focused($start) }
                    .focused($holdsKeys)
                    .onChange(of: holdsKeys, initial: true) { _, holds in log.holds = holds }
                    .onAppear { start = true }
            }
        }
        let log = Log()
        let window = OffscreenFocusWindow(NSHostingView(rootView: Column(log: log)))
        defer { window.orderOut(nil) }
        try await window.settle { log.holds }
        #expect(log.holds)
        let source = try sourceText("design-system/organisms/sidebar-view.swift")
        #expect(source.contains("        .focused($holdsKeys)\n"))
    }

    @Test("Space presses a focused control of the page and types or plays without one")
    func spacePressesTheFocusedControl() {
        let space = TranscriberShortcut(" ")
        #expect(TranscriberKeyRouting.pressesControl(space, focus: .none, controlHoldsFocus: true))
        #expect(!TranscriberKeyRouting.pressesControl(space, focus: .none, controlHoldsFocus: false))
        #expect(!TranscriberKeyRouting.pressesControl(space, focus: .singleLineField, controlHoldsFocus: true))
        #expect(!TranscriberKeyRouting.pressesControl(.returnKey, focus: .none, controlHoldsFocus: true))
        #expect(!TranscriberKeyRouting.pressesControl(TranscriberShortcut("a"), focus: .none, controlHoldsFocus: true))
    }

    @Test("the overlay opens on the open folder, else on the row of the page, else on its close button")
    func overlayFocusTarget() {
        let folders = [MeetingFolder(id: 2, name: "Workshops", createdAt: "2026-01-01T10:00:00Z")]
        #expect(SidebarOverlayFocus.target(selectedTab: .meetings, selectedFolderID: 2, folders: folders) == .folder(2))
        #expect(SidebarOverlayFocus.target(selectedTab: .meetings, selectedFolderID: 9, folders: folders) == .tab(.meetings))
        #expect(SidebarOverlayFocus.target(selectedTab: .meetings, selectedFolderID: nil, folders: folders) == .tab(.meetings))
        #expect(SidebarOverlayFocus.target(selectedTab: .insights, selectedFolderID: 2, folders: folders) == .tab(.insights))
        #expect(SidebarOverlayFocus.target(selectedTab: .settings, selectedFolderID: nil, folders: []) == .tab(.settings))
        #expect(SidebarOverlayFocus.target(selectedTab: .about, selectedFolderID: nil, folders: []) == nil)
    }

    private func sourceText(_ path: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/\(path)"), encoding: .utf8)
    }

    @Test("a rename refuses an empty name and a sibling's name, and allows the same name elsewhere")
    func renameWarnings() {
        let folders = [
            MeetingFolder(id: 1, name: "Client projects", createdAt: "2026-01-01T10:00:00Z"),
            MeetingFolder(id: 2, name: "Workshops", parentID: 1, createdAt: "2026-01-01T10:00:00Z"),
            MeetingFolder(id: 4, name: "Research", createdAt: "2026-01-01T10:00:00Z"),
        ]
        #expect(SidebarFolderRename.warning(for: "  ", renaming: folders[2], in: folders) == "Enter a folder name")
        #expect(SidebarFolderRename.warning(for: " client PROJECTS ", renaming: folders[2], in: folders) == "Name already in use")
        #expect(SidebarFolderRename.warning(for: "Workshops", renaming: folders[2], in: folders) == nil)
        #expect(SidebarFolderRename.warning(for: "Research", renaming: folders[2], in: folders) == nil)
    }

    @Test("the rename warning clears the field's focus ring and the pills under Start meeting keep one gap")
    func renameWarningAndPillGaps() throws {
        let source = try sourceText("design-system/organisms/sidebar-view.swift")
        let warning = try #require(source.range(of: "Text(renameWarning)"))
        let leading = try #require(source.range(of: ".padding(.leading,", range: warning.upperBound..<source.endIndex))
        #expect(source[warning.upperBound..<leading.lowerBound].contains(".padding(.top, TranscriberTheme.spacing4)"))
        let both = try #require(source.range(of: "case .pausedAndProcessing(let liveID, let processingID):"))
        let end = try #require(source.range(of: "private var startMeetingButton", range: both.upperBound..<source.endIndex))
        #expect(source[both.upperBound..<end.lowerBound]
            .components(separatedBy: ".padding(.top, -TranscriberTheme.spacing6)").count == 3)
    }

    @Test("a folded parent names the selected folder it holds at any depth")
    func foldedParentHoldsSelection() {
        let folders = [
            MeetingFolder(id: 1, name: "Client projects", createdAt: "2026-01-01T10:00:00Z"),
            MeetingFolder(id: 2, name: "Workshops", parentID: 1, createdAt: "2026-01-01T10:00:00Z"),
            MeetingFolder(id: 3, name: "Archive", parentID: 2, createdAt: "2026-01-01T10:00:00Z"),
            MeetingFolder(id: 4, name: "Research", createdAt: "2026-01-01T10:00:00Z"),
        ]
        #expect(SidebarFolderSelection.heldName(parentID: 1, selectedID: 2, folders: folders) == "Workshops")
        #expect(SidebarFolderSelection.heldName(parentID: 1, selectedID: 3, folders: folders) == "Archive")
        #expect(SidebarFolderSelection.heldName(parentID: 1, selectedID: 1, folders: folders) == nil)
        #expect(SidebarFolderSelection.heldName(parentID: 1, selectedID: 4, folders: folders) == nil)
        #expect(SidebarFolderSelection.heldName(parentID: 1, selectedID: nil, folders: folders) == nil)
    }

    @Test("Start meeting sits above the sections in both sidebar widths")
    func startMeetingIsPinned() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/organisms/sidebar-view.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(source.contains("            sidebarHeader\n            captureControl\n            searchBar"))
        #expect(source.contains("                .padding(.bottom, TranscriberTheme.spacing12)\n\n            captureControl"))
        #expect(source.contains("            sidebarHeader\n            captureControl\n            ScrollViewReader"))
        // Command-N belongs to the window, which stays mounted when a narrow window hides the sidebar.
        #expect(!source.contains(".keyboardShortcut(\"n\", modifiers: .command)"))
        let root = try String(contentsOf: url.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("dashboard-root-view.swift"), encoding: .utf8)
        #expect(root.contains(".keyboardShortcut(\"n\", modifiers: .command)"))
        #expect(root.contains("controller.startMeetingFromCurrentPage()"))
        #expect(DictionaryShortcuts.add != MeetingsBottomEdge.newMeetingShortcut)
        #expect(TemplatesShortcuts.newTemplate != MeetingsBottomEdge.newMeetingShortcut)
        #expect(source.contains("controller.startMeetingFromCurrentPage()"))
    }
}

// MARK: - 2b. TREE, RAIL AND FADE
@Suite("Sidebar tree, rail and fade")
@MainActor
struct SidebarTreeAndRailTests {
    @Test("A tree row keeps the chevron slot inside its plate, one step further in per level")
    func treeColumns() {
        #expect(SidebarTreeLayout.slotLeading(depth: 0) == 0)
        #expect(SidebarTreeLayout.iconLeading(depth: 0) > 0)
        let step = SidebarTreeLayout.slotLeading(depth: 1)
        #expect(step > 0)
        #expect(SidebarTreeLayout.slotLeading(depth: 2) == step * 2)
        #expect(SidebarTreeLayout.iconLeading(depth: 2) - SidebarTreeLayout.slotLeading(depth: 2)
            == SidebarTreeLayout.iconLeading(depth: 0))
        // A root row has no guide, and each level below adds one under its parent's chevron.
        #expect(SidebarTreeLayout.guideOffsets(depth: 0).isEmpty)
        #expect(SidebarTreeLayout.guideOffsets(depth: 2)
            == [SidebarTreeLayout.iconLeading(depth: 0) / 2, step + SidebarTreeLayout.iconLeading(depth: 0) / 2])
    }

    // Fails when a tour step rings a sidebar row the list does not know to scroll to.
    @Test("A tour step names the sidebar row it rings")
    func tourRows() {
        #expect(SidebarRowKey.tourRow(.chatSidebar) == .tab(.meetingChat))
        #expect(SidebarRowKey.tourRow(.meetingsSidebar) == .tab(.meetings))
        #expect(SidebarRowKey.tourRow(.insightsEntry) == .tab(.insights))
        #expect(SidebarRowKey.tourRow(.searchSidebar) == .search)
        #expect(SidebarRowKey.tourRow(.liveDictation) == nil)
        #expect(SidebarRowKey.tourRow(nil) == nil)
    }

    @Test("The keyboard brings in the row beyond the one it reaches, so neither rests under a fade")
    func focusReveal() {
        let order: [SidebarRowKey] = [.top, .tab(.meetings), .folder(1), .folder(2), .tab(.templates)]
        #expect(SidebarFocusReveal.target(from: .folder(1), to: .folder(2), in: order) == .tab(.templates))
        #expect(SidebarFocusReveal.target(from: .folder(1), to: .tab(.meetings), in: order) == .top)
        #expect(SidebarFocusReveal.target(from: .folder(2), to: .tab(.templates), in: order) == .tab(.templates))
        #expect(SidebarFocusReveal.target(from: nil, to: .folder(1), in: order) == .folder(1))
        // A focus a picture forces has no direction, so the row below it comes in.
        #expect(SidebarFocusReveal.beyond(.folder(2), in: order) == .tab(.templates))
        #expect(SidebarFocusReveal.beyond(.tab(.templates), in: order) == nil)
    }

    @Test("The selected row is brought in only when the list cuts it, past the edge that cuts it")
    func selectionReveal() {
        let order: [SidebarRowKey] = [.top, .tab(.meetings), .folder(1), .folder(2), .tab(.insights), .tab(.meetingChat)]
        #expect(SidebarFocusReveal.selection(.tab(.insights), standing: .whole, in: order) == nil)
        let below = SidebarFocusReveal.selection(.tab(.insights), standing: .below, in: order)
        #expect(below?.row == .tab(.meetingChat))
        #expect(below?.anchor == .bottom)
        let above = SidebarFocusReveal.selection(.tab(.insights), standing: .above, in: order)
        #expect(above?.row == .folder(2))
        #expect(above?.anchor == .top)
        // The last row has nothing past it, so it comes in itself.
        #expect(SidebarFocusReveal.selection(.tab(.meetingChat), standing: .below, in: order)?.row == .tab(.meetingChat))

        let window: CGFloat = 200
        func row(_ y: CGFloat) -> CGRect { CGRect(x: 0, y: y, width: 100, height: 28) }
        #expect(SidebarRowStanding.of(row: row(172), viewportHeight: window) == .whole)
        #expect(SidebarRowStanding.of(row: row(190), viewportHeight: window) == .below)
        #expect(SidebarRowStanding.of(row: row(-10), viewportHeight: window) == .above)
    }

    @Test("The plate is read on the selected folder, on the parent that hides it, or on the page's own row")
    func selectedRow() {
        let folders = [MeetingFolder(id: 1, name: "Clients", createdAt: ""),
                       MeetingFolder(id: 2, name: "Acme", parentID: 1, createdAt: "")]
        let open: [SidebarRowKey] = [.top, .tab(.meetings), .folder(1), .folder(2), .tab(.insights)]
        let folded: [SidebarRowKey] = [.top, .tab(.meetings), .folder(1), .tab(.insights)]
        let treeless: [SidebarRowKey] = [.top, .tab(.meetings), .tab(.insights)]
        func row(_ tab: DashboardTab, _ folder: Int64?, _ order: [SidebarRowKey]) -> SidebarRowKey? {
            SidebarFocusReveal.selectedRow(tab: tab, folderID: folder, folders: folders, in: order)
        }
        #expect(row(.meetings, 2, open) == .folder(2))
        #expect(row(.meetings, 2, folded) == .folder(1))
        #expect(row(.meetings, 2, treeless) == .tab(.meetings))
        #expect(row(.meetings, nil, open) == .tab(.meetings))
        #expect(row(.insights, 2, open) == .tab(.insights))
        #expect(row(.settings, nil, open) == nil)
    }

    @MainActor
    @Test("A short column shows the selected row, when it first stands and after a page change")
    func shortColumnShowsTheSelectedRow() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sidebar-reveal-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory))

        func standsInList(_ probe: RenderedViewProbe<SidebarView>) throws -> Bool {
            let scroll = try #require(probe.scrollViews.first)
            let list = probe.window.convertToScreen(scroll.convert(scroll.bounds, to: nil))
            let row = try #require(probe.node(containing: DashboardTab.insights.sidebarLabel)).frame
            return row.minY >= list.minY - 1 && row.maxY <= list.maxY + 1
        }
        // Tall enough to pin Settings, and too short for every row under Search.
        func column() -> RenderedViewProbe<SidebarView> {
            RenderedViewProbe(SidebarView(appState: controller.appState, controller: controller),
                              width: 208, height: 400)
        }

        controller.appState.selectedTab = .insights
        let fresh = column()
        await fresh.settle(16)
        #expect(try standsInList(fresh))
        fresh.close()

        controller.appState.selectedTab = .meetings
        let changed = column()
        defer { changed.close() }
        await changed.settle(16)
        // The Meetings row already stands whole, so the list has not moved.
        #expect(try #require(changed.scrollViews.first).contentView.bounds.origin.y == 0)
        controller.appState.selectedTab = .insights
        await changed.settle(16)
        #expect(try standsInList(changed))
    }

    @Test("The rail draws the groups of the full sidebar in order, with Chat after them and Settings pinned")
    func railFollowsTheSidebarGroups() {
        let saved = "dictionary,meetings,dictations"
        let tabs = SidebarRailLogic.scrollingTabs(from: saved)
        #expect(tabs == SidebarOrder.sections(from: saved).flatMap(\.tabs) + [.meetingChat])
        #expect(tabs.first == .dictionary)
        #expect(!tabs.contains(.settings))
        #expect(SidebarRailLogic.scrollTarget(selected: .meetingChat, in: tabs) == .meetingChat)
    }

    @Test("Meetings has the one speaking person glyph the full sidebar draws")
    func meetingsGlyph() {
        #expect(DashboardTab.meetings.sidebarIcon == "person.wave.2")
        #expect(TranscriberPhosphorName.userSound == TranscriberGlyphTranslation.descriptor(for: DashboardTab.meetings.sidebarIcon)?.name)
    }

    @Test("A folder delete or fold counts the row's grip as the row's own keyboard")
    func gripKeepsTheKeyboard() throws {
        // The hand-over runs only inside a focused view, so this reads the source for both places.
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/organisms/sidebar-view.swift"), encoding: .utf8)
        #expect(source.contains("let hadFocus = (focusedFolder ?? focusedGrip) == folder.id"))
        #expect(source.contains("selectedID: focusedFolder ?? focusedGrip, folders: appState.folders"))
    }

    @Test("A list fades only at an edge that hides rows")
    func fadeEdges() {
        let fits = SidebarScrollFadeLogic.hidden(content: CGRect(x: 0, y: 0, width: 180, height: 300), viewportHeight: 400)
        #expect(!fits.above && !fits.below)
        let top = SidebarScrollFadeLogic.hidden(content: CGRect(x: 0, y: 0, width: 180, height: 600), viewportHeight: 400)
        #expect(!top.above && top.below)
        let middle = SidebarScrollFadeLogic.hidden(content: CGRect(x: 0, y: -100, width: 180, height: 600), viewportHeight: 400)
        #expect(middle.above && middle.below)
        let end = SidebarScrollFadeLogic.hidden(content: CGRect(x: 0, y: -200, width: 180, height: 600), viewportHeight: 400)
        #expect(end.above && !end.below)
        let unmeasured = SidebarScrollFadeLogic.hidden(content: .zero, viewportHeight: 0)
        #expect(!unmeasured.above && !unmeasured.below)
        // The bottom inset lets the last row rest whole above the fade: scrolled to the end, the
        // list no longer hides rows below, while a list still short of its end keeps hiding them.
        let rested = SidebarScrollFadeLogic.hidden(content: CGRect(x: 0, y: -176, width: 180, height: 600),
                                                   viewportHeight: 400, bottomInset: 24)
        #expect(rested.above && !rested.below)
        let shortOfEnd = SidebarScrollFadeLogic.hidden(content: CGRect(x: 0, y: -100, width: 180, height: 600),
                                                       viewportHeight: 400, bottomInset: 24)
        #expect(shortOfEnd.above && shortOfEnd.below)
        // A list that fits keeps no fade even with the inset inside its measured frame.
        let fitsWithInset = SidebarScrollFadeLogic.hidden(content: CGRect(x: 0, y: 0, width: 180, height: 324),
                                                          viewportHeight: 400, bottomInset: 24)
        #expect(!fitsWithInset.above && !fitsWithInset.below)
    }

    @Test("A list draws a row only while it stands whole in its window")
    func wholeRows() {
        let row = { (top: CGFloat) in CGRect(x: 0, y: top, width: 180, height: 28) }
        #expect(SidebarScrollFadeLogic.standsWhole(row: row(0), viewportHeight: 400))
        #expect(SidebarScrollFadeLogic.standsWhole(row: row(372), viewportHeight: 400))
        #expect(!SidebarScrollFadeLogic.standsWhole(row: row(373), viewportHeight: 400))
        #expect(!SidebarScrollFadeLogic.standsWhole(row: row(-1), viewportHeight: 400))
        // An unmeasured window hides nothing, and a row taller than the window is never hidden.
        #expect(SidebarScrollFadeLogic.standsWhole(row: row(-1), viewportHeight: 0))
        #expect(SidebarScrollFadeLogic.standsWhole(row: row(-10), viewportHeight: 20))
    }

    @Test("the column says More below in a band under the list, pins Settings at 360 and gives a folder name the room up to its count")
    func columnCuesAndFooter() throws {
        // The drawing decisions live in the view, so this reads the source for them.
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/organisms/sidebar-view.swift"), encoding: .utf8)
        #expect(source.contains("Text(\"More below\")"))
        #expect(source.contains("SidebarMoreBelow(reach: reach, cue: cue)"))
        #expect(source.contains(".frame(height: SidebarViewMetrics.scrollFadeHeight)"))
        #expect(source.contains("private var pinnedFooterMinimumHeight: CGFloat { rem(360) }"))
        // A folder's count takes its own width, so no fixed column narrows the name beside it.
        let start = try #require(source.range(of: "private func meetingFilterRowContent("))
        let end = try #require(source.range(of: "private func hoverFolder("))
        #expect(!source[start.lowerBound..<end.lowerBound].contains("trailingColumnWidth"))
        // The sidebar Stop draws the coral glyph, not the filled shape the recording bar keeps.
        #expect(source.contains("TranscriberIcon(.stop, size: TranscriberTheme.glyphMedium)"))
        #expect(!source.contains("TranscriberIcon(.stop, size: TranscriberTheme.glyphMedium, weight: .state)"))
    }

    @Test("A heading leaves with its first row, a folded tree marks its row and the update tag ends on the count edge")
    func headingsHeldCaretAndUpdateTag() throws {
        // A heading of 30 over a row of 28 with 1 between them: at 341 both just fit in 400.
        let room: CGFloat = 1 + 28
        let heading = { (top: CGFloat) in CGRect(x: 0, y: top, width: 180, height: 30 + room) }
        #expect(SidebarScrollFadeLogic.standsWhole(row: heading(341), viewportHeight: 400))
        #expect(!SidebarScrollFadeLogic.standsWhole(row: heading(342), viewportHeight: 400))

        // The drawing decisions live in the view, so this reads the source for them.
        let source = try sourceOfSidebar()
        #expect(source.contains(".modifier(SidebarWholeRow(room: sidebarRowSpacing + sidebarRowHeight))"))
        let header = try #require(source.range(of: "private var meetingsSection: some View {"))
        let tree = try #require(source.range(of: "if meetingsExpanded {", range: header.upperBound..<source.endIndex))
        let row = source[header.lowerBound..<tree.lowerBound]
        // The row and the unseen copy that places the New folder button take the same column.
        #expect(row.components(separatedBy: "meetingsCount(heldSelection: heldSelection)").count == 3)
        let settings = try #require(source.range(of: "private func settingsRowContent("))
        let rail = try #require(source.range(of: "private var collapsedSettingsItem"))
        #expect(source[settings.lowerBound..<rail.lowerBound].contains(".padding(.trailing, sidebarRowHorizontalPadding)\n            }"))
    }

    /// Fails when the held caret takes its own room beside the count column again, which cuts a
    /// name that the same row shows whole without it.
    @Test("The held caret stands inside the count column and costs a folder name little")
    func heldCaretInsideTheCountColumn() {
        func width(_ count: String, held: Bool, column: CGFloat = 0) -> CGFloat {
            NSHostingView(rootView: SidebarCount(text: count, holdsSelection: held, minWidth: column)).fittingSize.width
        }
        let column = rem(SidebarRowAccessory.trailingColumnWidth)
        // Two digits and the caret fit the column of the Meetings row, three widen it.
        #expect(abs(width("37", held: false, column: column) - column) <= 0.5)
        #expect(abs(width("37", held: true, column: column) - column) <= 0.5)
        #expect(width("128", held: true, column: column) > column + 0.5)

        // A folder row leads its count by 4, or by 2 before the caret's own clear space.
        let unheld = width("14", held: false) + TranscriberTheme.spacing4
        let held = width("14", held: true) + TranscriberTheme.spacing2
        #expect(held - unheld <= rem(10) + 1)

        // "Design reviews" at the root keeps its whole name beside the caret. The row is the
        // plate of 180 less the slot, the icon, the gap before the name and the trailing inset.
        let name = ("Design reviews" as NSString).size(
            withAttributes: [.font: AppFonts.font(size: 13, weight: .regular)]).width
        let room = rem(180) - SidebarTreeLayout.iconLeading(depth: 0) - rem(20) - TranscriberTheme.spacing6 - rem(8)
        #expect(name.rounded(.up) <= room - held)
    }

    @Test("A cue above takes no room, so the list counts its whole height")
    func cueAboveTakesNoHeightFromTheWindow() {
        let reach = SidebarScrollReach()
        reach.listHeight = 400
        reach.content = CGRect(x: 0, y: 0, width: 56, height: 390)
        #expect(!reach.above && !reach.below)
        reach.content = CGRect(x: 0, y: 0, width: 56, height: 600)
        #expect(!reach.above && reach.below)
        reach.content = CGRect(x: 0, y: -100, width: 56, height: 600)
        #expect(reach.above && reach.below)
        reach.content = CGRect(x: 0, y: -200, width: 56, height: 600)
        #expect(reach.above && !reach.below)
    }

    /// Fails when a row is drawn under the words More above, or when the reveal of a row leaves it
    /// there.
    @Test("While rows hide above, no row is drawn under the cue and a revealed row stands below it")
    func rowsStandClearOfTheCueAbove() {
        let row = { (top: CGFloat) in CGRect(x: 0, y: top, width: 180, height: 28) }
        #expect(!SidebarScrollFadeLogic.standsWhole(row: row(0), viewportHeight: 400, topInset: 24))
        #expect(!SidebarScrollFadeLogic.standsWhole(row: row(23), viewportHeight: 400, topInset: 24))
        #expect(SidebarScrollFadeLogic.standsWhole(row: row(24), viewportHeight: 400, topInset: 24))
        #expect(SidebarScrollFadeLogic.standsWhole(row: row(372), viewportHeight: 400, topInset: 24))
        #expect(!SidebarScrollFadeLogic.standsWhole(row: row(373), viewportHeight: 400, topInset: 24))
        // A row taller than the room under the cue is drawn anyway.
        #expect(SidebarScrollFadeLogic.standsWhole(row: row(0), viewportHeight: 40, topInset: 24))

        #expect(SidebarRowStanding.of(row: row(10), viewportHeight: 400) == .whole)
        #expect(SidebarRowStanding.of(row: row(10), viewportHeight: 400, topInset: 24) == .above)
        #expect(SidebarRowStanding.of(row: row(390), viewportHeight: 400, topInset: 24) == .below)
        // A row under the cue comes in with the row above it at the top edge, so it rests a whole
        // row and the gap down, past the cue.
        let order: [SidebarRowKey] = [.top, .tab(.meetings), .folder(1), .folder(2), .tab(.templates)]
        let move = SidebarFocusReveal.selection(.folder(2), standing: .above, in: order)
        #expect(move?.row == .folder(1) && move?.anchor == .top)
        #expect(SidebarMetrics.rowHeight + 1 >= 24)
    }

    /// Fails when the cue above gets a band of its own again, which takes a row from the list at rest.
    @MainActor
    @Test("A list with a cue above starts at its top edge, in the column and in the rail",
          arguments: [SidebarMoreCue.words(leadingInset: 0), .caret])
    func cueAboveTakesNoRoom(cue: SidebarMoreCue) async throws {
        let list = SidebarFadingScroll(surface: .black, cue: cue, cuesAbove: true) {
            VStack(spacing: 0) {
                ForEach(0..<20, id: \.self) { _ in Color.white.frame(height: 28).modifier(SidebarWholeRow()) }
            }
        }
        let probe = RenderedViewProbe(list, width: 196, height: 200)
        defer { probe.close() }
        await probe.settle()
        let scroll = try #require(probe.scrollViews.first)
        // Only the band under the list takes room.
        let height = 200 - rem(24)
        #expect(abs(scroll.frame.height - height) < 1)
        scroll.contentView.scroll(to: NSPoint(x: 0, y: 100))
        scroll.reflectScrolledClipView(scroll.contentView)
        await probe.settle()
        #expect(abs(scroll.frame.height - height) < 1)
    }

    /// A press has no headless event that leaves the drag alone, so this reads the source.
    @Test("A folder row shows a press and keeps its tap and its drag")
    func folderRowShowsAPress() throws {
        let source = try sourceOfSidebar()
        let start = try #require(source.range(of: "private func meetingFilterRow("))
        let end = try #require(source.range(of: "private func folderRenameField("))
        let row = source[start.lowerBound..<end.lowerBound]
        #expect(row.contains("isPressed: pressedFolder == folder.id"))
        #expect(row.contains(".onTapGesture(perform: chooseDestination)"))
        #expect(row.contains(".onLongPressGesture(minimumDuration: .infinity"))
        // A started drag swallows the release, so the drag itself lets the plate go.
        #expect(source.contains("pressedFolder = nil\n                                return appState.folderDrag.begin(.folder(folder.id))"))
    }

    @Test("The room under a list's last row never counts as more below")
    func paddingIsNotHiddenContent() {
        let reach = SidebarScrollReach()
        reach.bottomInset = 16
        reach.listHeight = 400
        reach.content = CGRect(x: 0, y: 0, width: 300, height: 414)
        #expect(!reach.below)
        reach.content = CGRect(x: 0, y: 0, width: 300, height: 420)
        #expect(reach.below)
        reach.content = CGRect(x: 0, y: -20, width: 300, height: 420)
        #expect(reach.above && !reach.below)
    }

    @Test("Both forms of the full column say More above, from the inset of More below")
    func fullColumnCuesAbove() throws {
        // The drawing decisions live in the view, so this reads the source for them.
        let source = try sourceOfSidebar()
        let site = "SidebarFadingScroll(surface: surface, cue: moreBelowWords, cuesAbove: true,"
        #expect(source.components(separatedBy: site).count == 3)
        #expect(source.components(separatedBy: "fadesBelow: wholeRowFade.fadesBelow").count == 3)
        #expect(source.components(separatedBy: "sidebarWholeRowFade, wholeRowFade").count == 3)
        #expect(source.contains("SidebarFadingScroll(surface: surface, cue: .caret, cuesAbove: true)"))
        #expect(source.contains("if cuesAbove { SidebarMoreAbove(reach: reach, cue: cue) }"))
        #expect(source.contains("SidebarMoreAbove(reach: reach, cue: cue)"))
        #expect(source.contains("SidebarCueMark(cue: cue, words: Text(\"More above\"), glyph: .caretUp)"))
    }

    @Test("A rail rule leaves with its first row and the processing pill keeps the height of its line")
    func railRuleAndProcessingPill() throws {
        // The drawing decisions live in the view, so this reads the source for them.
        let source = try sourceOfSidebar()
        #expect(source.contains(".modifier(SidebarWholeRow(room: TranscriberTheme.spacing8 + SidebarViewMetrics.railItem.height))"))
        #expect(source.contains("ProgressView().transcriberSpinner().frame(height: TranscriberTheme.spacing12)"))
    }

    @Test("A recovery block that rests on a whole row takes no fade over it")
    @MainActor
    func restingRecoveryBlock() {
        let rows = [0, 36, 72].map { CGRect(x: 0, y: CGFloat($0), width: 300, height: 28) }
        func rests(content: CGFloat, rows: [CGRect]) -> Bool {
            FailedDictationsLayout.restsOnWholeRow(contentHeight: content, cap: 100, rows: rows, band: 24)
        }
        #expect(rests(content: 200, rows: rows))
        #expect(!rests(content: 90, rows: rows))
        // A row too tall for the block is drawn cut, so the fade stays over it.
        #expect(!rests(content: 200, rows: rows + [CGRect(x: 0, y: 36, width: 300, height: 120)]))
        #expect(SidebarFadingScroll(surface: .black) { Color.clear }.fadesBelow)
    }

    /// Fails when the fade covers a whole last row at rest, and when it stays down while the
    /// foot cuts a row after scrolling, a zoom step or a resize.
    @Test("The full column fade stands down only while its foot rests whole, also at 150 percent")
    func wholeRestFade() {
        func rows(shift: CGFloat) -> [CGRect] {
            (-10...20).map { index in
                CGRect(x: 0, y: 372 + CGFloat(index) * 29 + shift, width: 180, height: 28)
            }
        }
        // The row at the foot ends whole at 400 while more rows hide below the band.
        let whole = rows(shift: 0)
        #expect(!SidebarWholeRowFade.shouldFade(viewportHeight: 400, rows: whole, band: 24))
        // One point of scroll still rests in the gap after that row.
        #expect(!SidebarWholeRowFade.shouldFade(viewportHeight: 400, rows: rows(shift: -1), band: 24))
        // Scrolling on cuts the row entering at the foot, so the fade returns at once.
        #expect(SidebarWholeRowFade.shouldFade(viewportHeight: 400, rows: rows(shift: -10), band: 24))
        // A smaller window cuts the same standing at its new foot, as after a resize.
        #expect(SidebarWholeRowFade.shouldFade(viewportHeight: 350, rows: whole, band: 24))
        // The same standing scaled once at 150 percent rests whole, and a cut brings the fade back.
        let zoomedWhole = whole.map { CGRect(x: $0.minX * 3 / 2, y: $0.minY * 3 / 2,
                                             width: $0.width * 3 / 2, height: $0.height * 3 / 2) }
        #expect(!SidebarWholeRowFade.shouldFade(viewportHeight: 600, rows: zoomedWhole, band: 36))
        let zoomedCut = zoomedWhole.map { CGRect(x: $0.minX, y: $0.minY - 15, width: $0.width, height: $0.height) }
        #expect(SidebarWholeRowFade.shouldFade(viewportHeight: 600, rows: zoomedCut, band: 36))
        // An unmeasured viewport keeps the fade it would otherwise stand down.
        #expect(SidebarWholeRowFade.shouldFade(viewportHeight: 0, rows: whole, band: 24))
    }

    @Test("The measured fade holds its answer across scroll steps that change nothing")
    @MainActor
    func measuredWholeRestFade() {
        let fade = SidebarWholeRowFade()
        #expect(fade.fadesBelow)
        let viewport = rem(400)
        let step = rem(29)
        let height = rem(28)
        func frames(shift: CGFloat) -> [CGRect] {
            (-10...20).map { index in
                CGRect(x: 0, y: viewport - height + CGFloat(index) * step + shift, width: 180, height: height)
            }
        }
        let ids = (0..<31).map { _ in UUID() }
        func report(_ shift: CGFloat) {
            for (id, frame) in zip(ids, frames(shift: shift)) {
                fade.report(id: id, frame: frame, viewportHeight: viewport)
            }
        }
        report(0)
        #expect(!fade.fadesBelow)
        // Scroll steps that keep a row cut hold the answer the cut set.
        report(-rem(10))
        #expect(fade.fadesBelow)
        report(-rem(12))
        #expect(fade.fadesBelow)
        report(0)
        #expect(!fade.fadesBelow)
    }

    private func sourceOfSidebar() throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/organisms/sidebar-view.swift"), encoding: .utf8)
    }

    /// Fails when the scrolling rows of the rail leave room for a scroll bar, which moves their
    /// icons and plates off the axis of the toggle, record, Search and Settings.
    @MainActor
    @Test("The rail's rows stand on its axis also with a scroll bar style that takes room")
    func railRowsStandOnTheAxis() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sidebar-rail-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory))
        controller.appState.selectedTab = .meetings
        // Low enough that the rows between Search and Settings overflow, as a bar needs them to.
        let probe = RenderedViewProbe(SidebarView(appState: controller.appState, controller: controller, isCollapsed: true),
                                      width: 68, height: 420)
        defer { probe.close() }
        await probe.settle()
        let scroll = try #require(probe.scrollViews.first)
        scroll.scrollerStyle = .legacy
        await probe.settle()
        #expect(!scroll.hasVerticalScroller)
        let meetings = try #require(probe.node(label: DashboardTab.meetings.sidebarLabel)).frame
        let settings = try #require(probe.node(label: DashboardTab.settings.sidebarLabel)).frame
        #expect(abs(meetings.midX - probe.window.frame.midX) < 1)
        #expect(abs(meetings.midX - settings.midX) < 1)
        // A machine without a mouse shows no bar either way, so the rule itself is read too.
        #expect(try sourceOfSidebar().contains(".scrollIndicators(.never)\n                .onAppear { scrollRail(proxy) }"))
    }

    /// Fails when the list centres a row that is too wide for it, as a deeply nested folder can be:
    /// the row then starts left of the column and loses its icon.
    @MainActor
    @Test("A row wider than the sidebar keeps its leading edge in the column")
    func wideRowKeepsItsLeadingEdge() async throws {
        final class Edge { var x: CGFloat? }
        let edge = Edge()
        let list = SidebarFadingScroll(surface: .black) {
            Color.white
                .frame(width: 300, height: 28)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .scrollView).minX } action: { edge.x = $0 }
        }
        let probe = RenderedViewProbe(list, width: 196, height: 200)
        defer { probe.close() }
        await probe.settle()
        #expect(abs(try #require(edge.x)) < 0.5)
    }
}

// MARK: - 3. FOCUS WINDOW
/// A window far outside every screen that answers as key, so SwiftUI hands out focus in a test
/// without a window the reader could see or lose focus to.
@MainActor
final class OffscreenFocusWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var isKeyWindow: Bool { true }

    init(_ content: NSView, size: NSSize = NSSize(width: 600, height: 400)) {
        super.init(contentRect: NSRect(origin: NSPoint(x: -9000, y: -9000), size: size), styleMask: .borderless,
                   backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        contentView = content
        orderBack(nil)
    }

    /// The first text field in the window.
    var textField: NSTextField? {
        func find(_ view: NSView) -> NSTextField? {
            if let field = view as? NSTextField, field.isEditable { return field }
            return view.subviews.lazy.compactMap(find).first
        }
        return contentView.flatMap(find)
    }

    /// Lays the window out until the condition holds, since no screen refreshes it. The limit is
    /// generous because the whole suite shares the main thread, and it counts turns as well as time,
    /// since a stalled machine can spend the whole time in a turn or two. A passing wait ends early.
    func settle(until done: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(20)
        var turns = 0
        while !done(), turns < 300 || ContinuousClock.now < deadline {
            turns += 1
            contentView?.needsLayout = true
            layoutIfNeeded()
            displayIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
        }
    }
}
