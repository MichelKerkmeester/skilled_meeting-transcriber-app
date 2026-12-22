// ───────────────────────────────────────────────────────────────
// MODULE: Meetings List Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

// MARK: - 1. HELPERS
private enum ListFixture {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        return calendar
    }

    /// 11 December 2026, 10:30 in Amsterdam.
    static var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 10, minute: 30))!
    }

    static func date(day: Int = 11, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    static func iso(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }

    static func meeting(
        _ id: Int64,
        _ title: String,
        start: Date,
        minutes: Double = 30,
        status: MeetingStatus = .completed,
        calendarEventID: String? = nil,
        folderID: Int64? = nil
    ) -> MeetingRecord {
        MeetingRecord(
            id: id, title: title, startTime: iso(start), durationSeconds: minutes * 60,
            rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: folderID,
            calendarEventID: calendarEventID, status: status
        )
    }

    static func folder(_ id: Int64, _ name: String, parentID: Int64? = nil) -> MeetingFolder {
        MeetingFolder(id: id, name: name, parentID: parentID, createdAt: "2026-12-01T09:00:00Z")
    }

    static func event(_ id: String, _ title: String, start: Date, minutes: Double = 30, url: Bool = true) -> UnifiedCalendarEvent {
        UnifiedCalendarEvent(
            id: id, title: title, startDate: start, endDate: start.addingTimeInterval(minutes * 60),
            isAllDay: false, source: .eventKit,
            meetingURL: url ? URL(string: "https://meet.example.com/abc") : nil
        )
    }
}

/// Counts the stop calls the warning presenter makes.
private final class StopRecordingSpy {
    private(set) var stopCount = 0
    func stopMeetingRecording() { stopCount += 1 }
}

// MARK: - 2. SELECTION
@Suite("Transcriber list selection")
struct TranscriberListSelectionTests {
    @Test("Up and down move one step and stop at either end")
    func movesAndClamps() {
        let order = ["a", "b", "c"]
        #expect(TranscriberListSelection.moved("a", in: order, by: 1) == "b")
        #expect(TranscriberListSelection.moved("c", in: order, by: 1) == "c")
        #expect(TranscriberListSelection.moved("a", in: order, by: -1) == "a")
        #expect(TranscriberListSelection.moved(nil, in: order, by: 1) == "a")
        #expect(TranscriberListSelection.moved(nil, in: order, by: -1) == "c")
        #expect(TranscriberListSelection.moved("a", in: [String](), by: 1) == nil)
    }

    @Test("The selection survives a refresh, and a removed item hands it to its neighbour")
    func survivesRefresh() {
        let before = ["a", "b", "c", "d"]
        #expect(TranscriberListSelection.reconciled("c", previousOrder: before, newOrder: ["x", "a", "b", "c", "d"]) == "c")
        #expect(TranscriberListSelection.reconciled("c", previousOrder: before, newOrder: ["a", "b", "d"]) == "d")
        #expect(TranscriberListSelection.reconciled("d", previousOrder: before, newOrder: ["a", "b"]) == "b")
        #expect(TranscriberListSelection.reconciled("d", previousOrder: before, newOrder: []) == nil)
    }

    @Test("The selection walks active Today cards, the finished disclosure, expanded finished rows only while open, then the rows")
    func todayCardsComeFirst() {
        let calendar = ListFixture.calendar
        let today = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Standup", start: ListFixture.date(hour: 9))],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 14))],
            now: ListFixture.now, calendar: calendar
        )
        let groups = MeetingBrowserLogic.dayGroups(
            [ListFixture.meeting(1, "Standup", start: ListFixture.date(hour: 9)),
             ListFixture.meeting(2, "Older", start: ListFixture.date(day: 9, hour: 9))],
            now: ListFixture.now, calendar: calendar
        )
        let collapsedOrder = MeetingsListLogic.order(today: today, groups: groups)
        let expandedOrder = MeetingsListLogic.order(today: today, groups: groups, isFinishedExpanded: true)
        #expect(collapsedOrder == [.today(.event("e1")), .todayFinishedToggle, .meeting(1), .meeting(2)])
        #expect(expandedOrder == [.today(.event("e1")), .todayFinishedToggle, .today(.meeting(1)), .meeting(1), .meeting(2)])
        #expect(collapsedOrder.contains(.today(.meeting(1))) == false)
        #expect(MeetingsListLogic.effectiveSelection(nil, order: collapsedOrder) == .meeting(1))
        #expect(MeetingsListLogic.effectiveSelection(.meeting(2), order: collapsedOrder) == .meeting(2))
        #expect(MeetingsListLogic.effectiveSelection(.meeting(99), order: collapsedOrder) == .meeting(1))
        #expect(MeetingsListLogic.effectiveSelection(nil, order: [.today(.event("e1"))]) == .today(.event("e1")))
        #expect(MeetingsListLogic.effectiveSelection(.today(.meeting(1)), order: collapsedOrder) == .meeting(1))
        #expect(MeetingsListLogic.nextMeetingItem(in: collapsedOrder, today: today, now: ListFixture.now)
                == MeetingsNextMeeting(item: .today(.event("e1")), expandsFinished: false))
        #expect(MeetingsListLogic.nextMeetingItem(in: [.meeting(1)], today: nil, now: ListFixture.now) == nil)
    }

    @Test("Command-T picks the live card, else the next unended card, else the latest finished row and opens its group")
    func nextMeetingTarget() {
        let calendar = ListFixture.calendar
        let live = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Earlier", start: ListFixture.date(hour: 9)),
                       ListFixture.meeting(2, "Live", start: ListFixture.date(hour: 10), minutes: 60, status: .recording)],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 14))],
            now: ListFixture.now, calendar: calendar
        )
        let liveOrder = MeetingsListLogic.order(today: live, groups: [])
        #expect(MeetingsListLogic.nextMeetingItem(in: liveOrder, today: live, now: ListFixture.now)
                == MeetingsNextMeeting(item: .today(.meeting(2)), expandsFinished: false))

        let next = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Standup", start: ListFixture.date(hour: 9))],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 14))],
            now: ListFixture.now, calendar: calendar
        )
        let nextOrder = MeetingsListLogic.order(today: next, groups: [])
        #expect(MeetingsListLogic.nextMeetingItem(in: nextOrder, today: next, now: ListFixture.now)
                == MeetingsNextMeeting(item: .today(.event("e1")), expandsFinished: false))

        let ended = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Standup", start: ListFixture.date(hour: 9, minute: 30))],
            upcoming: [],
            now: ListFixture.now, calendar: calendar
        )
        let endedOrder = MeetingsListLogic.order(today: ended, groups: [])
        #expect(endedOrder == [.todayFinishedToggle])
        #expect(MeetingsListLogic.nextMeetingItem(in: endedOrder, today: ended, now: ListFixture.now)
                == MeetingsNextMeeting(item: .today(.meeting(1)), expandsFinished: true))

        let processingOnly = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Stuck", start: ListFixture.date(hour: 9), status: .failed)],
            upcoming: [],
            now: ListFixture.now, calendar: calendar
        )
        let processingOrder = MeetingsListLogic.order(today: processingOnly, groups: [])
        #expect(processingOrder == [.today(.meeting(1))])
        #expect(MeetingsListLogic.nextMeetingItem(in: processingOrder, today: processingOnly, now: ListFixture.now)
                == MeetingsNextMeeting(item: .today(.meeting(1)), expandsFinished: false))
    }

    @Test("Collapsed and expanded selection order puts active cards, the disclosure and visible finished rows in place")
    func collapsedAndExpandedSelectionOrder() {
        let meetings = [
            ListFixture.meeting(1, "Finished morning", start: ListFixture.date(hour: 9), status: .completed),
            ListFixture.meeting(2, "Processing sync", start: ListFixture.date(hour: 8), status: .processing),
            ListFixture.meeting(3, "Note follow-up", start: ListFixture.date(hour: 9, minute: 30), status: .noteOnly),
            ListFixture.meeting(4, "Live standup", start: ListFixture.date(hour: 10, minute: 15), minutes: 0, status: .recording),
        ]
        let overview = TodayOverviewLogic.overview(
            meetings: meetings,
            upcoming: [
                ListFixture.event("e1", "Review", start: ListFixture.date(hour: 13)),
                ListFixture.event("e2", "Planning", start: ListFixture.date(hour: 15)),
            ],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        let groups = [MeetingDayGroup(id: ListFixture.calendar.startOfDay(for: ListFixture.now), header: "Today", meetings: meetings)]
        let collapsed = MeetingsListLogic.order(today: overview, groups: groups)
        let expanded = MeetingsListLogic.order(today: overview, groups: groups, isFinishedExpanded: true)

        #expect(collapsed == [.today(.meeting(2)), .today(.meeting(4)), .today(.event("e1")), .today(.event("e2")),
                              .todayFinishedToggle, .meeting(1), .meeting(2), .meeting(3), .meeting(4)])
        #expect(expanded == [.today(.meeting(2)), .today(.meeting(4)), .today(.event("e1")), .today(.event("e2")),
                             .todayFinishedToggle, .today(.meeting(1)), .today(.meeting(3)),
                             .meeting(1), .meeting(2), .meeting(3), .meeting(4)])
        #expect(!collapsed.contains(.today(.meeting(1))))
        #expect(!collapsed.contains(.today(.meeting(3))))
        #expect(expanded.contains(.today(.meeting(1))))
        #expect(expanded.contains(.today(.meeting(3))))
    }

    @Test("Disclosure toggles by click, Return and Space; Return on a finished row opens the meeting")
    func disclosureToggleAndFinishedRowActions() {
        let space = TranscriberShortcut(" ")
        #expect(TranscriberKeyRouting.command(for: space, focus: .none, menuOwnsShortcut: false) == .shortcut(space))
        #expect(TranscriberKeyRouting.command(for: space, focus: .singleLineField, menuOwnsShortcut: false) == nil)
        #expect(TranscriberKeyRouting.command(for: space, focus: .singleLineField, menuOwnsShortcut: false,
                                         fieldTakesSpace: true) == .shortcut(space))
        #expect(TranscriberKeyRouting.command(for: space, focus: .multiLineEditor, menuOwnsShortcut: false,
                                         fieldTakesSpace: true) == nil)
        #expect(TranscriberKeyRouting.command(for: space, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
        #expect(TranscriberKeyRouting.command(for: .returnKey, focus: .none, menuOwnsShortcut: false) == .activate)

        #expect(MeetingsListLogic.activation(for: .activate, selection: .todayFinishedToggle) == .toggleFinishedDisclosure)
        #expect(MeetingsListLogic.activation(for: .shortcut(space), selection: .todayFinishedToggle) == .toggleFinishedDisclosure)
        #expect(MeetingsListLogic.activation(for: .activate, selection: .today(.meeting(3))) == .activateSelection)
        #expect(MeetingsListLogic.activation(for: .shortcut(space), selection: .today(.meeting(3))) == .none)
        #expect(MeetingsListLogic.activation(for: .activate, selection: nil) == .none)
        // The search field holds the focus, so Space reaches the disclosure only while the field
        // is empty and the disclosure is the selected stop.
        #expect(MeetingsListLogic.takesSpaceFromSearch(selection: .todayFinishedToggle, query: ""))
        #expect(!MeetingsListLogic.takesSpaceFromSearch(selection: .todayFinishedToggle, query: "plan"))
        #expect(!MeetingsListLogic.takesSpaceFromSearch(selection: .today(.meeting(3)), query: ""))
        #expect(!MeetingsListLogic.takesSpaceFromSearch(selection: nil, query: ""))
        #expect(TodayFinishedGroupLogic.toggledExpansion(isExpanded: false))
        #expect(!TodayFinishedGroupLogic.toggledExpansion(isExpanded: true))
        #expect(MeetingsListItemID.today(.meeting(3)).meetingID == 3)
    }

    @Test("Collapsing the group reconciles selection and returns focus to the disclosure")
    func collapseReconcilesSelectionAndFocus() {
        let meetings = [
            ListFixture.meeting(1, "Finished morning", start: ListFixture.date(hour: 9), status: .completed),
            ListFixture.meeting(2, "Processing sync", start: ListFixture.date(hour: 8), status: .processing),
            ListFixture.meeting(3, "Note follow-up", start: ListFixture.date(hour: 9, minute: 30), status: .noteOnly),
        ]
        let overview = TodayOverviewLogic.overview(
            meetings: meetings,
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 13))],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        let groups = [MeetingDayGroup(id: ListFixture.calendar.startOfDay(for: ListFixture.now), header: "Today", meetings: meetings)]
        let expanded = MeetingsListLogic.order(today: overview, groups: groups, isFinishedExpanded: true)
        let collapsed = MeetingsListLogic.order(today: overview, groups: groups, isFinishedExpanded: false)

        #expect(MeetingsListLogic.isFinishedRow(.today(.meeting(1)), today: overview))
        #expect(MeetingsListLogic.isFinishedRow(.today(.meeting(3)), today: overview))
        #expect(!MeetingsListLogic.isFinishedRow(.today(.meeting(2)), today: overview))
        #expect(!MeetingsListLogic.isFinishedRow(.todayFinishedToggle, today: overview))
        #expect(MeetingsListLogic.selectionAfterFinishedCollapse(
            stored: .today(.meeting(1)), effective: .meeting(1), today: overview,
            previousOrder: expanded, newOrder: collapsed) == .todayFinishedToggle)
        #expect(MeetingsListLogic.selectionAfterFinishedCollapse(
            stored: .today(.event("e1")), effective: .today(.event("e1")), today: overview,
            previousOrder: expanded, newOrder: collapsed) == .today(.event("e1")))
        #expect(MeetingsListLogic.selectionAfterFinishedCollapse(
            stored: .meeting(2), effective: .meeting(2), today: overview,
            previousOrder: expanded, newOrder: collapsed) == .meeting(2))
        #expect(MeetingsListLogic.selectionAfterFinishedCollapse(
            stored: nil, effective: .meeting(1), today: overview,
            previousOrder: expanded, newOrder: collapsed) == .meeting(1))
    }

    @Test("Finished rows select on click and open on Return, with no action row or capture control")
    func finishedRowSelectionAndNoActions() {
        let start = ListFixture.date(hour: 9)
        let card = TodayCard(id: .meeting(1), kind: .recorded(.completed), title: "Morning review",
                             start: start, end: start.addingTimeInterval(1_500))
        let label = TodayFinishedGroupLogic.rowAccessibilityLabel(for: card)
        #expect(label.hasPrefix("Morning review, "))
        #expect(label.hasSuffix("25m, Notes ready"))
        #expect(!label.localizedCaseInsensitiveContains("stop"))
        #expect(!label.localizedCaseInsensitiveContains("join"))
        #expect(!label.localizedCaseInsensitiveContains("live meeting"))
        #expect(!label.localizedCaseInsensitiveContains("in person"))
        #expect(TodayFinishedGroupLogic.isFinished(card))
        let group = TodayFinishedGroupLogic.group(cards: [card])
        #expect(group.active.isEmpty)
        #expect(group.expandedRows == [card])
        #expect(MeetingsListLogic.activation(for: .activate, selection: .today(card.id)) == .activateSelection)
    }

    @Test("Active card action compatibility stays unchanged; finished rows carry no action or capture")
    func activeCardCompatibilityUnchanged() {
        let overview = TodayOverviewLogic.overview(
            meetings: [
                ListFixture.meeting(1, "Done", start: ListFixture.date(hour: 8), minutes: 20, status: .completed),
                ListFixture.meeting(2, "Failed call", start: ListFixture.date(hour: 8, minute: 30), status: .failed),
                ListFixture.meeting(3, "Working", start: ListFixture.date(hour: 9), status: .processing),
                ListFixture.meeting(4, "Live", start: ListFixture.date(hour: 10, minute: 15), minutes: 0, status: .recording),
            ],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 13))],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        let group = TodayFinishedGroupLogic.group(overview)
        #expect(group.active.map(\.kind) == [.recorded(.failed), .recorded(.processing), .live, .upcoming])
        #expect(group.active.first { $0.kind == .upcoming }?.event?.id == "e1")
        #expect(group.finished.map(\.id) == [.meeting(1)])
        #expect(Set(group.active.map(\.id)).isDisjoint(with: Set(group.finished.map(\.id))))
        for card in group.finished {
            #expect(TodayFinishedGroupLogic.isFinished(card))
            #expect(!TodayFinishedGroupLogic.rowAccessibilityLabel(for: card).localizedCaseInsensitiveContains("stop"))
        }
    }
}

// MARK: - 3. KEY ROUTING
@Suite("Transcriber key routing")
@MainActor
struct TranscriberKeyRoutingTests {
    @Test("Arrows, return and escape drive the list from the search field and from no field")
    func listKeys() {
        for focus in [TranscriberKeyRouting.Focus.none, .singleLineField] {
            #expect(TranscriberKeyRouting.command(for: .downArrow, focus: focus, menuOwnsShortcut: false) == .moveDown)
            #expect(TranscriberKeyRouting.command(for: .upArrow, focus: focus, menuOwnsShortcut: false) == .moveUp)
            #expect(TranscriberKeyRouting.command(for: .returnKey, focus: focus, menuOwnsShortcut: false) == .activate)
            #expect(TranscriberKeyRouting.command(for: .escape, focus: focus, menuOwnsShortcut: false) == .escape)
        }
    }

    @Test("Typing and editing keys stay with the field")
    func typingStaysInField() {
        #expect(TranscriberKeyRouting.command(for: TranscriberShortcut("a"), focus: .singleLineField, menuOwnsShortcut: false) == nil)
        #expect(TranscriberKeyRouting.command(for: TranscriberShortcut("a", .shift), focus: .singleLineField, menuOwnsShortcut: false) == nil)
        #expect(TranscriberKeyRouting.command(for: TranscriberShortcut(key: .delete, .command), focus: .singleLineField, menuOwnsShortcut: false) == nil)
        let move = TranscriberShortcut("m", [.command, .shift])
        #expect(TranscriberKeyRouting.command(for: move, focus: .singleLineField, menuOwnsShortcut: false) == .shortcut(move))
    }

    @Test("The chat composer keeps every key except the one that closes it")
    func composerKeepsKeys() {
        let ask = MeetingsBottomEdge.askShortcut
        #expect(TranscriberKeyRouting.command(for: .returnKey, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
        #expect(TranscriberKeyRouting.command(for: .downArrow, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
        #expect(TranscriberKeyRouting.command(for: MeetingsBottomEdge.actionsShortcut, focus: .multiLineEditor,
                                         menuOwnsShortcut: false, editorShortcuts: [ask]) == nil)
        #expect(TranscriberKeyRouting.command(for: ask, focus: .multiLineEditor,
                                         menuOwnsShortcut: false, editorShortcuts: [ask]) == .shortcut(ask))
    }

    @Test("A key a menu item owns is never taken")
    func menuKeysAreLeftAlone() {
        let stop = MeetingsBottomEdge.stopShortcut
        #expect(TranscriberKeyRouting.command(for: stop, focus: .none, menuOwnsShortcut: true) == nil)
    }

    @Test("The Meetings list keys are free in the app menu, and Stop's key belongs to it")
    func listShortcutsAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in MeetingsBottomEdge.listShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
        #expect(MeetingsBottomEdge.stopShortcut.isOwned(by: menu))
        #expect(MeetingsBottomEdge.listShortcuts.contains(MeetingsBottomEdge.todayShortcut))
        #expect(!MeetingsBottomEdge.listShortcuts.contains(MeetingsBottomEdge.stopShortcut))
        #expect(TranscriberShortcut("z", [.command, .shift]).isOwned(by: menu))
        #expect(!TranscriberShortcut("z", [.command, .option]).isOwned(by: menu))
    }

    @Test("The side arrows stay with a field's caret unless a screen takes them, and never leave the composer")
    func sideArrowsAreOptIn() {
        for key in [TranscriberShortcut.leftArrow, .rightArrow] {
            #expect(TranscriberKeyRouting.command(for: key, focus: .singleLineField, menuOwnsShortcut: false) == nil)
            #expect(TranscriberKeyRouting.command(for: key, focus: .none, menuOwnsShortcut: false) == nil)
            #expect(TranscriberKeyRouting.command(for: key, focus: .singleLineField, menuOwnsShortcut: false,
                                             takesSideArrows: true) == .shortcut(key))
            #expect(TranscriberKeyRouting.command(for: key, focus: .multiLineEditor, menuOwnsShortcut: false,
                                             takesSideArrows: true) == nil)
        }
        #expect(TranscriberShortcut(keyCode: 123, characters: nil, flags: [.function, .numericPad]) == .leftArrow)
        #expect(TranscriberShortcut(keyCode: 124, characters: nil, flags: [.function, .numericPad]) == .rightArrow)
        #expect(TranscriberShortcut.rightArrow.label == "→")
        #expect(TranscriberShortcut(" ").label == "Space")
    }

    @Test("An input method keeps candidate keys even when a table takes Space and arrows")
    func composingTextKeepsKeys() {
        for key in [TranscriberShortcut.returnKey, .escape, .rightArrow, .leftArrow, TranscriberShortcut(" ")] {
            #expect(TranscriberKeyRouting.command(for: key, focus: .singleLineField, menuOwnsShortcut: false,
                                             hasMarkedText: true, fieldTakesSpace: true, takesSideArrows: true) == nil)
        }
    }

    @Test("A key press reads as the shortcut it shows")
    func readsKeyPresses() {
        #expect(TranscriberShortcut(keyCode: 125, characters: nil, flags: [.function, .numericPad]) == .downArrow)
        #expect(TranscriberShortcut(keyCode: 36, characters: "\r", flags: []) == .returnKey)
        #expect(TranscriberShortcut(keyCode: 46, characters: "M", flags: [.command, .shift]) == MeetingsBottomEdge.moveShortcut)
        #expect(MeetingsBottomEdge.moveShortcut.label == "⇧⌘M")
        #expect(MeetingsBottomEdge.deleteShortcut.label == "⌃X")
    }
}

// MARK: - 4. ACTION PANEL
@Suite("Transcriber action panel")
struct TranscriberActionPanelTests {
    private var sections: [TranscriberActionSection] {
        [
            TranscriberActionSection(id: "meeting", title: "Meeting", actions: [
                TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square", shortcut: .returnKey),
                TranscriberAction(id: "move", title: "Move to folder…", symbol: "folder", shortcut: MeetingsBottomEdge.moveShortcut),
                TranscriberAction(id: "stop", title: "Stop recording", symbol: "stop.fill",
                             shortcut: MeetingsBottomEdge.stopShortcut, shortcutIsMenuOwned: true),
                TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash",
                             shortcut: MeetingsBottomEdge.deleteShortcut, role: .destructive, isEnabled: false),
            ]),
            TranscriberActionSection(id: "screen", title: "Meetings", actions: [
                TranscriberAction(id: "new", title: "New meeting", symbol: "plus", shortcut: MeetingsBottomEdge.newMeetingShortcut),
                TranscriberAction(id: "import", title: "Import audio file…", symbol: "square.and.arrow.down"),
            ]),
        ]
    }

    @Test("Typing filters by every word, keeps section order and drops empty sections")
    func filters() {
        let meeting = TranscriberActionPanelLogic.filtered(sections, query: "MEETING")
        #expect(meeting.map(\.id) == ["meeting", "screen"])
        #expect(TranscriberActionPanelLogic.flattened(meeting).map(\.id) == ["open", "delete", "new"])

        let folder = TranscriberActionPanelLogic.filtered(sections, query: "to fold")
        #expect(folder.map(\.id) == ["meeting"])
        #expect(TranscriberActionPanelLogic.flattened(folder).map(\.id) == ["move"])

        #expect(TranscriberActionPanelLogic.filtered(sections, query: "zzz").isEmpty)
        #expect(TranscriberActionPanelLogic.filtered(sections, query: "  ").count == 2)
    }

    @Test("A shortcut runs its enabled action, never a disabled one or one a menu owns")
    func shortcutsMatch() {
        #expect(TranscriberActionPanelLogic.action(for: MeetingsBottomEdge.moveShortcut, in: sections)?.id == "move")
        #expect(TranscriberActionPanelLogic.action(for: MeetingsBottomEdge.deleteShortcut, in: sections) == nil)
        #expect(TranscriberActionPanelLogic.action(for: MeetingsBottomEdge.stopShortcut, in: sections) == nil)
    }

    @Test("iCloud sync is a panel command that syncs, retries or sets up, and waits while a sync runs")
    func iCloudSyncAction() {
        var ran: [String] = []
        let on = DashboardICloudSyncAction.make(isEnabled: true, isSyncing: false, hasError: false,
                                                onSync: { ran.append("sync") }, onSetUp: { ran.append("setup") })
        #expect(on.title == "Sync with iCloud" && on.isEnabled)
        on.perform()
        let off = DashboardICloudSyncAction.make(isEnabled: false, isSyncing: false, hasError: false,
                                                 onSync: { ran.append("sync") }, onSetUp: { ran.append("setup") })
        #expect(off.title == "Set up iCloud sync…")
        off.perform()
        #expect(ran == ["sync", "setup"])
        #expect(DashboardICloudSyncAction.title(isEnabled: true, isSyncing: false, hasError: true) == "Retry iCloud sync")
        let busy = DashboardICloudSyncAction.make(isEnabled: true, isSyncing: true, hasError: false, onSync: {}, onSetUp: {})
        #expect(!busy.isEnabled && busy.title == "Syncing with iCloud…")
        let sections = [TranscriberActionSection(id: "screen", actions: [on])]
        #expect(TranscriberActionPanelLogic.flattened(TranscriberActionPanelLogic.filtered(sections, query: "icloud")).map(\.id)
            == ["icloud-sync"])
    }

    @Test("The panel selection skips disabled actions")
    func selectionSkipsDisabled() {
        #expect(TranscriberActionPanelLogic.firstEnabledID(in: sections) == "open")
        #expect(TranscriberActionPanelLogic.moved("stop", in: sections, by: 1) == "new")
        #expect(TranscriberActionPanelLogic.moved("new", in: sections, by: -1) == "stop")
    }
}

// MARK: - 5. TODAY BAND
@Suite("Today overview")
struct TodayOverviewTests {
    @Test("Recorded, live and upcoming meetings of today in time order, with the count line")
    func groupsTheDay() {
        let overview = TodayOverviewLogic.overview(
            meetings: [
                ListFixture.meeting(1, "Design review", start: ListFixture.date(hour: 9), status: .completed),
                ListFixture.meeting(2, "Budget", start: ListFixture.date(hour: 8), status: .processing),
                ListFixture.meeting(3, "Launch standup", start: ListFixture.date(hour: 10, minute: 15), status: .recording),
                ListFixture.meeting(4, "Yesterday", start: ListFixture.date(day: 10, hour: 15)),
            ],
            upcoming: [
                ListFixture.event("e2", "Planning", start: ListFixture.date(hour: 15)),
                ListFixture.event("e1", "Sync", start: ListFixture.date(hour: 13)),
                ListFixture.event("e3", "Tomorrow intro", start: ListFixture.date(day: 12, hour: 9)),
            ],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        #expect(overview.cards.map(\.id) == [.meeting(2), .meeting(1), .meeting(3), .event("e1"), .event("e2")])
        #expect(overview.cards.map(\.kind) == [.recorded(.processing), .recorded(.completed), .live, .upcoming, .upcoming])
        #expect(overview.cards.map(\.statusLabel) == ["Processing", "Notes ready", "Recording", "Coming up", "Coming up"])
        #expect(overview.countLine == "2 recorded · 1 live · 2 coming up")
        #expect(overview.nextLine == nil)
        #expect(overview.nowFraction > 0 && overview.nowFraction < 1)
        #expect(overview.spans.count == 5)
    }

    @Test("An empty day shows the quiet line and names the next event")
    func emptyDay() {
        let overview = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(4, "Yesterday", start: ListFixture.date(day: 10, hour: 15))],
            upcoming: [ListFixture.event("e3", "Partner intro", start: ListFixture.date(day: 12, hour: 9))],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        #expect(overview.isEmpty)
        #expect(overview.emptyLine == "Nothing today yet")
        #expect(overview.countLine == "No meetings")
        #expect(overview.nextLine?.hasPrefix("Next: Partner intro, tomorrow ") == true)

        let nothing = TodayOverviewLogic.overview(meetings: [], upcoming: [], now: ListFixture.now, calendar: ListFixture.calendar)
        #expect(nothing.isEmpty && nothing.nextLine == nil)
    }

    @Test("The day ends at local midnight")
    func localMidnightBoundary() {
        let lateNight = ListFixture.date(hour: 23, minute: 59)
        let afterMidnight = ListFixture.date(day: 12, hour: 0, minute: 1)
        let meetings = [ListFixture.meeting(1, "Late call", start: ListFixture.date(hour: 23, minute: 30), minutes: 20)]
        let events = [ListFixture.event("e1", "Early call", start: ListFixture.date(day: 12, hour: 0, minute: 30))]

        let before = TodayOverviewLogic.overview(meetings: meetings, upcoming: events, now: lateNight, calendar: ListFixture.calendar)
        #expect(before.cards.map(\.id) == [.meeting(1)])
        #expect(before.nextLine?.contains("Early call") == true)

        let after = TodayOverviewLogic.overview(meetings: meetings, upcoming: events, now: afterMidnight, calendar: ListFixture.calendar)
        #expect(after.cards.map(\.id) == [.event("e1")])
        #expect(after.day == ListFixture.calendar.startOfDay(for: afterMidnight))
    }

    @Test("A recording that crossed midnight stays live; a stale one does not")
    func liveAcrossMidnight() {
        let afterMidnight = ListFixture.date(day: 12, hour: 0, minute: 10)
        let overview = TodayOverviewLogic.overview(
            meetings: [
                ListFixture.meeting(1, "Late call", start: ListFixture.date(hour: 23, minute: 50), status: .recording),
                ListFixture.meeting(2, "Stale", start: ListFixture.date(day: 9, hour: 9), status: .recording),
            ],
            upcoming: [], now: afterMidnight, calendar: ListFixture.calendar
        )
        #expect(overview.cards.map(\.id) == [.meeting(1)])
        #expect(overview.liveCount == 1)
    }

    @Test("Ended events, all-day events and events already recorded are left out")
    func upcomingFilters() {
        var allDay = ListFixture.event("e4", "Offsite", start: ListFixture.date(hour: 0), minutes: 1_440)
        allDay = UnifiedCalendarEvent(id: allDay.id, title: allDay.title, startDate: allDay.startDate,
                                      endDate: allDay.endDate, isAllDay: true, source: .eventKit)
        let overview = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Sync", start: ListFixture.date(hour: 10), calendarEventID: "e2")],
            upcoming: [
                ListFixture.event("e1", "Over", start: ListFixture.date(hour: 9)),
                ListFixture.event("e2", "Sync", start: ListFixture.date(hour: 10)),
                ListFixture.event("e3", "In progress", start: ListFixture.date(hour: 10, minute: 15)),
                allDay,
            ],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        #expect(overview.cards.map(\.id) == [.meeting(1), .event("e3")])
        #expect(overview.countLine == "1 recorded · 1 coming up")
    }

    @Test("Many meetings keep their order and every one gets a span inside the day line")
    func manyMeetings() {
        let meetings = (0..<14).map { index in
            ListFixture.meeting(Int64(index + 1), "Meeting \(index)",
                                start: ListFixture.date(hour: 0, minute: 30).addingTimeInterval(Double(index) * 2_400), minutes: 25)
        }
        let overview = TodayOverviewLogic.overview(meetings: meetings, upcoming: [],
                                                   now: ListFixture.date(hour: 23), calendar: ListFixture.calendar)
        #expect(overview.cards.count == 14)
        #expect(overview.cards.map(\.start) == overview.cards.map(\.start).sorted())
        #expect(overview.spans.allSatisfy { $0.start >= 0 && $0.end <= 1 && $0.start <= $0.end })
    }

    @Test("Durations read in minutes and hours, and a note has none")
    func durations() {
        #expect(MeetingsListFormatting.duration(25 * 60) == "25 min")
        #expect(MeetingsListFormatting.duration(65 * 60) == "1 h 5 min")
        #expect(MeetingsListFormatting.duration(120 * 60) == "2 h")
        #expect(MeetingsListFormatting.duration(0) == nil)
        #expect(MeetingsListFormatting.shortDuration(25 * 60) == "25m")
        #expect(MeetingsListFormatting.shortDuration(65 * 60) == "1h 5m")
        #expect(MeetingsListFormatting.shortDuration(120 * 60) == "2h")
        #expect(MeetingsListFormatting.shortDuration(0) == nil)
    }

    @Test("The pane draws the whole notes as markdown, never cut, and falls back to the transcript")
    func paneNotesWhole() {
        let long = "## Summary\n**Bold** start\n> A quote\n" + String(repeating: "- [ ] Item\n", count: 300)
        let notes = MeetingRecord(id: 1, title: "A", startTime: "", durationSeconds: 0, rawTranscript: "talk",
                                  formattedNotes: long, wordCount: 0, folderID: nil, calendarEventID: nil, status: .completed)
        #expect(MeetingsDetailPane.notesMarkdown(notes) == long.trimmingCharacters(in: .whitespacesAndNewlines))
        #expect(MeetingsDetailPane.notesMarkdown(notes).contains("**Bold**"))
        let bare = MeetingRecord(id: 2, title: "B", startTime: "", durationSeconds: 0, rawTranscript: " talk ",
                                 formattedNotes: "", wordCount: 0, folderID: nil, calendarEventID: nil, status: .completed)
        #expect(MeetingsDetailPane.notesMarkdown(bare) == "talk")
        #expect(MeetingsDetailPane.summaryTitle(bare) == "Transcript")
    }

    @Test("Pane people read as two names and a count, and a bare address as its name")
    func panePeopleSummary() {
        let people = ["Avery Quinn", "jordan.vale@example.com", "sam_ortega@example.com", "Riley Park"]
        let summary = MeetingsDetailPane.peopleSummary(people)
        #expect(summary.shown == "Avery Quinn, Jordan Vale")
        #expect(summary.hidden == 2)
        #expect(MeetingsDetailPane.peopleNames(people)[2] == "Sam Ortega")
        #expect(MeetingsDetailPane.peopleSummary(["Avery Quinn"]).hidden == 0)
        #expect(MeetingsDetailPane.displayName("12345@example.com") == "12345@example.com")
        #expect(MeetingsDetailPane.displayName("Avery Quinn <avery@example.com>") == "Avery Quinn <avery@example.com>")
    }

    @Test("The Today band fits as many cards a row as stay readable, so a normal day is one row")
    func bandColumns() {
        #expect(TodayOverviewBand.columns(forWidth: 985) == 6)
        #expect(TodayOverviewBand.columns(forWidth: 3000) == TodayOverviewBand.maximumColumns)
        #expect(TodayOverviewBand.columns(forWidth: 600) == 4)
        #expect(TodayOverviewBand.columns(forWidth: 200) == 1)
    }

    @Test("Every card state resolves to one row action with its label and spoken shortcut")
    func resolvesTheRowActionForEveryCardState() {
        let live = TodayCardActionLogic.resolve(kind: .live, hasMeetingURL: false,
                                                joinDefault: .joinAndRecord, isRecordingBusy: true)
        #expect(live.action == .stop)
        #expect(live.label == "Stop")
        #expect(live.shortcut == MeetingsBottomEdge.stopShortcut)
        #expect(live.spokenShortcut == "Command-period")
        #expect(live.accessibilityName == "Stop recording, Command-period")
        #expect(live.helpText == "Stop recording (Command-period)")

        let busyUpcoming = TodayCardActionLogic.resolve(kind: .upcoming, hasMeetingURL: true,
                                                        joinDefault: .joinAndRecord, isRecordingBusy: true)
        #expect(busyUpcoming.action == .join(.joinOnly))
        #expect(busyUpcoming.label == "Join only")
        #expect(busyUpcoming.shortcut == .returnKey)
        #expect(busyUpcoming.spokenShortcut == "Return")
        #expect(busyUpcoming.accessibilityName == "Join only, Return")
        #expect(busyUpcoming.helpText == "Join only (Return)")

        let armedUpcoming = TodayCardActionLogic.resolve(kind: .upcoming, hasMeetingURL: true,
                                                         joinDefault: .joinAndRecord, isRecordingBusy: false)
        #expect(armedUpcoming.action == .join(.joinAndRecord))
        #expect(armedUpcoming.label == "Join & transcribe")
        #expect(armedUpcoming.spokenShortcut == "Return")

        let transcribeOnly = TodayCardActionLogic.resolve(kind: .upcoming, hasMeetingURL: true,
                                                          joinDefault: .recordOnly, isRecordingBusy: true)
        #expect(transcribeOnly.action == .addToMeetings)
        #expect(transcribeOnly.label == "Add to meetings")
        #expect(transcribeOnly.spokenShortcut == "Return")

        let noLink = TodayCardActionLogic.resolve(kind: .upcoming, hasMeetingURL: false,
                                                  joinDefault: .joinAndRecord, isRecordingBusy: false)
        #expect(noLink.action == .addToMeetings)
        #expect(noLink.label == "Add to meetings")

        let recorded = TodayCardActionLogic.resolve(kind: .recorded(.completed), hasMeetingURL: false,
                                                    joinDefault: .joinAndRecord, isRecordingBusy: false)
        #expect(recorded.action == .none)
        #expect(recorded.label.isEmpty)
        #expect(recorded.spokenShortcut.isEmpty)
    }

    @Test("Hit routing keeps the action row, the capture mode control and the body apart")
    func routesEachHitTargetToItsOwnAction() {
        let stop = TodayCardActionLogic.resolve(kind: .live, hasMeetingURL: false,
                                                joinDefault: .joinAndRecord, isRecordingBusy: true)
        let join = TodayCardActionLogic.resolve(kind: .upcoming, hasMeetingURL: true,
                                                joinDefault: .joinAndRecord, isRecordingBusy: false)
        let recorded = TodayCardActionLogic.resolve(kind: .recorded(.completed), hasMeetingURL: false,
                                                    joinDefault: .joinAndRecord, isRecordingBusy: false)

        #expect(TodayCardHitRouting.resolve(target: .actionRow, rowAction: stop) == .run(.stop))
        #expect(TodayCardHitRouting.resolve(target: .actionRow, rowAction: join) == .run(.join(.joinAndRecord)))
        #expect(TodayCardHitRouting.resolve(target: .actionRow, rowAction: recorded) == .select)
        #expect(TodayCardHitRouting.resolve(target: .captureMode, rowAction: stop) == .switchCaptureMode)
        #expect(TodayCardHitRouting.resolve(target: .captureMode, rowAction: join) == .switchCaptureMode)
        #expect(TodayCardHitRouting.resolve(target: .body, rowAction: stop) == .select)
        #expect(TodayCardHitRouting.resolve(target: .body, rowAction: join) == .select)

        for target in [TodayCardHitTarget.body, .captureMode] {
            for row in [stop, join, recorded] {
                let outcome = TodayCardHitRouting.resolve(target: target, rowAction: row)
                #expect(outcome != .run(.stop))
                #expect(outcome != .run(.join(.joinAndRecord)))
                #expect(outcome != .run(.join(.joinOnly)))
                #expect(outcome != .run(.addToMeetings))
            }
        }
    }

    @Test("The stop warning presenter stops once on confirm and changes nothing on cancel")
    func stopWarningPresenterConfirmsOnce() {
        let warning = StopRecordingWarning(meetingTitle: "Fixture standup")
        #expect(StopRecordingWarning.title == "Stop recording?")
        #expect(StopRecordingWarning.confirmTitle == "Stop and process")
        #expect(StopRecordingWarning.cancelTitle == "Cancel")
        #expect(warning.message.contains("Fixture standup"))
        #expect(warning.message.contains("Recording will end and processing will begin."))
        #expect(warning.message.contains("You can’t resume this recording."))
        let spy = StopRecordingSpy()
        let presenter = StopRecordingWarningPresenter(stopMeetingRecording: { spy.stopMeetingRecording() })
        presenter.respond(.cancel)
        #expect(spy.stopCount == 0)
        presenter.respond(.confirm)
        #expect(spy.stopCount == 1)
    }

    @Test("Cancel is the default stop warning button and Stop takes Command-Delete")
    @MainActor
    func stopWarningAlertDefaultsToCancel() {
        let warning = StopRecordingWarning(meetingTitle: "Fixture standup")
        let alert = TranscriberController.stopRecordingAlert(for: warning)
        #expect(alert.messageText == StopRecordingWarning.title)
        #expect(alert.informativeText == warning.message)
        #expect(alert.buttons.map(\.title) == ["Cancel", "Stop and process", "Discard instead…"])
        #expect(alert.buttons[0].keyEquivalent == "\r")
        #expect(alert.buttons[0].hasDestructiveAction == false)
        #expect(alert.buttons[1].keyEquivalent == "\u{8}")
        #expect(alert.buttons[1].keyEquivalentModifierMask == [.command])
        #expect(alert.buttons[1].hasDestructiveAction == true)
        #expect(alert.buttons[2].keyEquivalent.isEmpty && !alert.buttons[2].hasDestructiveAction)
        #expect(alert.buttons[2].toolTip == "Opens a separate confirmation")
        #expect(TranscriberController.stopWarningConfirmation(for: .alertFirstButtonReturn) == .cancel)
        #expect(TranscriberController.stopWarningConfirmation(for: .alertSecondButtonReturn) == .confirm)
        #expect(TranscriberController.stopWarningConfirmation(for: .alertThirdButtonReturn) == .discard)
    }

    @Test("A repeated join for the same event inside the double-click interval is ignored")
    func joinsOncePerDoubleClick() {
        let first = Date(timeIntervalSince1970: 1_000)
        let previous = TodayCardJoinActivation(eventID: "event-a", at: first)
        #expect(!TodayCardActionLogic.allowsJoinActivation(previous, eventID: "event-a",
                                                           now: first.addingTimeInterval(0.2), interval: 0.5))
        #expect(TodayCardActionLogic.allowsJoinActivation(previous, eventID: "event-a",
                                                          now: first.addingTimeInterval(0.5), interval: 0.5))
        #expect(TodayCardActionLogic.allowsJoinActivation(previous, eventID: "event-b",
                                                          now: first.addingTimeInterval(0.1), interval: 0.5))
        #expect(TodayCardActionLogic.allowsJoinActivation(nil, eventID: "event-a",
                                                          now: first, interval: 0.5))
    }

    @Test("Only the selected card shows its Return cap, or the next upcoming card when none is selected")
    func returnShortcutFollowsSelection() {
        let live = TodayCardID.meeting(1)
        let next = TodayCardID.event("event-a")
        let other = TodayCardID.event("event-b")
        #expect(TodayCardActionLogic.showsReturnShortcut(on: next, selection: nil, nextCardID: next))
        #expect(!TodayCardActionLogic.showsReturnShortcut(on: other, selection: nil, nextCardID: next))
        #expect(TodayCardActionLogic.showsReturnShortcut(on: other, selection: other, nextCardID: next))
        #expect(!TodayCardActionLogic.showsReturnShortcut(on: next, selection: other, nextCardID: next))
        #expect(!TodayCardActionLogic.showsReturnShortcut(on: next, selection: live, nextCardID: next))
        #expect(!TodayCardActionLogic.showsReturnShortcut(on: next, selection: nil, nextCardID: nil))
    }

    @Test("Finished status classification: only completed and noteOnly are finished")
    func finishedStatusClassification() {
        for status in [MeetingStatus.completed, .noteOnly] {
            #expect(TodayFinishedGroupLogic.isFinished(TodayCard.Kind.recorded(status)))
        }
        for status in [MeetingStatus.recording, .processing, .failed] {
            #expect(!TodayFinishedGroupLogic.isFinished(TodayCard.Kind.recorded(status)))
        }
        #expect(!TodayFinishedGroupLogic.isFinished(TodayCard.Kind.live))
        #expect(!TodayFinishedGroupLogic.isFinished(TodayCard.Kind.upcoming))
        let start = ListFixture.date(hour: 9)
        let completed = TodayCard(id: .meeting(1), kind: .recorded(.completed), title: "Done", start: start,
                                  end: start.addingTimeInterval(1_500))
        let noteOnly = TodayCard(id: .meeting(2), kind: .recorded(.noteOnly), title: "Note", start: start,
                                 end: start.addingTimeInterval(1_500))
        #expect(TodayFinishedGroupLogic.isFinished(completed))
        #expect(TodayFinishedGroupLogic.isFinished(noteOnly))
    }

    @Test("Active cards render first in time order, then finished meetings in time order")
    func activeFirstOrder() {
        let overview = TodayOverviewLogic.overview(
            meetings: [
                ListFixture.meeting(1, "Morning done", start: ListFixture.date(hour: 8), status: .completed),
                ListFixture.meeting(2, "Failed call", start: ListFixture.date(hour: 8, minute: 30), status: .failed),
                ListFixture.meeting(3, "Budget processing", start: ListFixture.date(hour: 9), status: .processing),
                ListFixture.meeting(4, "Quick note", start: ListFixture.date(hour: 10), status: .noteOnly),
                ListFixture.meeting(5, "Live standup", start: ListFixture.date(hour: 10, minute: 15), status: .recording),
            ],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 13))],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        let group = TodayFinishedGroupLogic.group(overview)
        #expect(group.active.map(\.id) == [.meeting(2), .meeting(3), .meeting(5), .event("e1")])
        #expect(group.active.map(\.kind) == [.recorded(.failed), .recorded(.processing), .live, .upcoming])
        #expect(group.finished.map(\.id) == [.meeting(1), .meeting(4)])
        #expect(group.finished.map(\.kind) == [.recorded(.completed), .recorded(.noteOnly)])
        #expect(group.finishedCount == 2)
        #expect(group.showsDisclosure)
        #expect(group.disclosureLabel == "Finished (2)")
    }

    @Test("No disclosure draws when no meeting is finished")
    func noDisclosureWithoutFinished() {
        let onlyActive = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Still working", start: ListFixture.date(hour: 9), status: .processing)],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 14))],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        let activeGroup = TodayFinishedGroupLogic.group(onlyActive)
        #expect(activeGroup.finished.isEmpty)
        #expect(!activeGroup.showsDisclosure)
        #expect(!MeetingsListLogic.order(today: onlyActive, groups: []).contains(.todayFinishedToggle))
        #expect(!MeetingsListLogic.order(today: onlyActive, groups: [], isFinishedExpanded: true)
            .contains(.todayFinishedToggle))
        let empty = TodayOverviewLogic.overview(meetings: [], upcoming: [], now: ListFixture.now, calendar: ListFixture.calendar)
        #expect(!TodayFinishedGroupLogic.group(empty).showsDisclosure)
        #expect(TodayFinishedGroupLogic.expandedRows(from: []).isEmpty)
        #expect(TodayFinishedGroupLogic.overflowLine(overflowCount: 0) == nil)
    }

    @Test("Zero upcoming day with only finished meetings keeps the header, next line, collapsed disclosure and day line")
    func zeroUpcomingFinishedOnly() {
        let overview = TodayOverviewLogic.overview(
            meetings: [
                ListFixture.meeting(1, "Morning done", start: ListFixture.date(hour: 9), status: .completed),
                ListFixture.meeting(2, "Quick note", start: ListFixture.date(hour: 9, minute: 30), status: .noteOnly),
            ],
            upcoming: [ListFixture.event("e3", "Tomorrow intro", start: ListFixture.date(day: 12, hour: 9))],
            now: ListFixture.now, calendar: ListFixture.calendar
        )
        let group = TodayFinishedGroupLogic.group(overview)
        #expect(!overview.isEmpty)
        #expect(overview.countLine == "2 recorded")
        #expect(overview.nextLine?.hasPrefix("Next: Tomorrow intro, tomorrow ") == true)
        #expect(overview.spans.count == 2)
        #expect(group.active.isEmpty)
        #expect(group.finished.map(\.id) == [.meeting(1), .meeting(2)])
        #expect(group.showsDisclosure)
        #expect(group.disclosureLabel == "Finished (2)")
        #expect(MeetingsListLogic.order(today: overview, groups: []) == [.todayFinishedToggle])
    }

    @Test("Seven finished meetings show five recent rows and a two-meeting overflow line")
    func sevenFinishedCapAndOverflow() {
        let meetings = (0..<7).map { index in
            ListFixture.meeting(Int64(index + 1), "Finished \(index)",
                                start: ListFixture.date(hour: 8 + index), minutes: 25)
        }
        let overview = TodayOverviewLogic.overview(meetings: meetings, upcoming: [],
                                                   now: ListFixture.date(hour: 16), calendar: ListFixture.calendar)
        let group = TodayFinishedGroupLogic.group(overview)
        #expect(TodayFinishedGroupLogic.expandedRowLimit == 5)
        #expect(group.finishedCount == 7)
        #expect(group.disclosureLabel == "Finished (7)")
        #expect(group.expandedRows.map(\.id) == [.meeting(3), .meeting(4), .meeting(5), .meeting(6), .meeting(7)])
        #expect(group.expandedRows.map(\.start) == group.expandedRows.map(\.start).sorted())
        #expect(group.overflowCount == 2)
        #expect(group.overflowLine == "2 earlier in the meetings list below")
        let cappedOrder = MeetingsListLogic.order(today: overview, groups: [], isFinishedExpanded: true)
        #expect(cappedOrder.filter { if case .today = $0 { return true }; return false }.count == 5)
        #expect(cappedOrder.prefix(6) == [.todayFinishedToggle, .today(.meeting(3)), .today(.meeting(4)),
                                          .today(.meeting(5)), .today(.meeting(6)), .today(.meeting(7))])
        #expect(!cappedOrder.contains(.today(.meeting(1))))
        let fits = (0..<5).map { index in
            ListFixture.meeting(Int64(index + 1), "Fits \(index)", start: ListFixture.date(hour: 8 + index), minutes: 25)
        }
        let fitsGroup = TodayFinishedGroupLogic.group(TodayOverviewLogic.overview(
            meetings: fits, upcoming: [], now: ListFixture.date(hour: 16), calendar: ListFixture.calendar))
        #expect(fitsGroup.overflowCount == 0)
        #expect(fitsGroup.overflowLine == nil)
    }

    @Test("A just-ended meeting stays active while live and processing, then joins the finished group on completed or noteOnly")
    func justEndedProgression() {
        let calendar = ListFixture.calendar
        let start = ListFixture.date(hour: 10)
        let liveOverview = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Launch standup", start: start, minutes: 30, status: .recording)],
            upcoming: [], now: ListFixture.now, calendar: calendar
        )
        let liveGroup = TodayFinishedGroupLogic.group(liveOverview)
        #expect(liveGroup.active.map(\.kind) == [.live])
        #expect(liveGroup.finished.isEmpty)
        #expect(TodayFinishedGroupLogic.commandTarget(overview: liveOverview, now: ListFixture.now)
                == TodayCommandTarget(cardID: .meeting(1), expandsFinished: false))

        let processingOverview = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Launch standup", start: start, minutes: 20, status: .processing)],
            upcoming: [], now: ListFixture.now, calendar: calendar
        )
        let processingGroup = TodayFinishedGroupLogic.group(processingOverview)
        #expect(processingGroup.active.map(\.kind) == [.recorded(.processing)])
        #expect(processingGroup.finished.isEmpty)
        #expect(TodayFinishedGroupLogic.commandTarget(overview: processingOverview, now: ListFixture.now)
                == TodayCommandTarget(cardID: .meeting(1), expandsFinished: false))

        for finishedStatus in [MeetingStatus.completed, .noteOnly] {
            let finishedOverview = TodayOverviewLogic.overview(
                meetings: [ListFixture.meeting(1, "Launch standup", start: start, minutes: 20, status: finishedStatus)],
                upcoming: [], now: ListFixture.now, calendar: calendar
            )
            let finishedGroup = TodayFinishedGroupLogic.group(finishedOverview)
            #expect(finishedGroup.active.isEmpty)
            #expect(finishedGroup.finished.map(\.id) == [.meeting(1)])
            #expect(finishedGroup.showsDisclosure)
            #expect(TodayFinishedGroupLogic.commandTarget(overview: finishedOverview, now: ListFixture.now)
                    == TodayCommandTarget(cardID: .meeting(1), expandsFinished: true))
        }
    }

    @Test("Command-T picks the next meeting for live, upcoming and only-finished days")
    func commandTTargetsFinishedGroup() {
        let calendar = ListFixture.calendar
        let live = TodayOverviewLogic.overview(
            meetings: [
                ListFixture.meeting(1, "Done", start: ListFixture.date(hour: 8), status: .completed),
                ListFixture.meeting(2, "Live", start: ListFixture.date(hour: 10), minutes: 60, status: .recording),
            ],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 14))],
            now: ListFixture.now, calendar: calendar
        )
        #expect(TodayFinishedGroupLogic.commandTarget(overview: live, now: ListFixture.now)
                == TodayCommandTarget(cardID: .meeting(2), expandsFinished: false))

        let upcoming = TodayOverviewLogic.overview(
            meetings: [ListFixture.meeting(1, "Done", start: ListFixture.date(hour: 8), status: .completed)],
            upcoming: [ListFixture.event("e1", "Review", start: ListFixture.date(hour: 14))],
            now: ListFixture.now, calendar: calendar
        )
        #expect(TodayFinishedGroupLogic.commandTarget(overview: upcoming, now: ListFixture.now)
                == TodayCommandTarget(cardID: .event("e1"), expandsFinished: false))
        let upcomingOrder = MeetingsListLogic.order(today: upcoming, groups: [])
        #expect(MeetingsListLogic.nextMeetingItem(in: upcomingOrder, today: upcoming, now: ListFixture.now)
                == MeetingsNextMeeting(item: .today(.event("e1")), expandsFinished: false))

        let onlyFinished = TodayOverviewLogic.overview(
            meetings: [
                ListFixture.meeting(1, "Earlier done", start: ListFixture.date(hour: 8), status: .completed),
                ListFixture.meeting(2, "Later note", start: ListFixture.date(hour: 9), status: .noteOnly),
            ],
            upcoming: [], now: ListFixture.now, calendar: calendar
        )
        #expect(TodayFinishedGroupLogic.commandTarget(overview: onlyFinished, now: ListFixture.now)
                == TodayCommandTarget(cardID: .meeting(2), expandsFinished: true))
        let onlyFinishedOrder = MeetingsListLogic.order(today: onlyFinished, groups: [])
        #expect(MeetingsListLogic.nextMeetingItem(in: onlyFinishedOrder, today: onlyFinished, now: ListFixture.now)
                == MeetingsNextMeeting(item: .today(.meeting(2)), expandsFinished: true))
        #expect(MeetingsListLogic.nextMeetingItem(in: onlyFinishedOrder, today: nil, now: ListFixture.now) == nil)

        let empty = TodayOverviewLogic.overview(meetings: [], upcoming: [], now: ListFixture.now, calendar: calendar)
        #expect(TodayFinishedGroupLogic.commandTarget(overview: empty, now: ListFixture.now) == nil)
    }

    @Test("Disclosure and finished rows name their count, state, hint and fields for VoiceOver")
    func finishedGroupAccessibilityLabels() {
        #expect(TodayFinishedGroupLogic.disclosureLabel(finishedCount: 7) == "Finished (7)")
        #expect(TodayFinishedGroupLogic.disclosureAccessibilityLabel(finishedCount: 7) == "Finished, 7 meetings")
        #expect(TodayFinishedGroupLogic.disclosureAccessibilityLabel(finishedCount: 1) == "Finished, 1 meeting")
        #expect(TodayFinishedGroupLogic.disclosureAccessibilityValue(isExpanded: false) == "collapsed")
        #expect(TodayFinishedGroupLogic.disclosureAccessibilityValue(isExpanded: true) == "expanded")
        #expect(TodayFinishedGroupLogic.disclosureAccessibilityHint(isExpanded: false) == "Show finished meetings")
        #expect(TodayFinishedGroupLogic.disclosureAccessibilityHint(isExpanded: true) == "Hide finished meetings")
        #expect(TodayFinishedGroupLogic.overflowLine(overflowCount: 2) == "2 earlier in the meetings list below")
        #expect(TodayFinishedGroupLogic.overflowLine(overflowCount: 0) == nil)

        let start = ListFixture.date(hour: 9)
        let card = TodayCard(id: .meeting(1), kind: .recorded(.completed), title: "Morning review",
                             start: start, end: start.addingTimeInterval(25 * 60))
        let time = start.formatted(date: .omitted, time: .shortened)
        #expect(TodayFinishedGroupLogic.rowAccessibilityLabel(for: card)
                == "Morning review, \(time), 25m, Notes ready")
        let note = TodayCard(id: .meeting(2), kind: .recorded(.noteOnly), title: "Quick note",
                             start: start, end: start)
        #expect(TodayFinishedGroupLogic.rowAccessibilityLabel(for: note)
                == "Quick note, \(time), Note")
    }

    @Test("Finished rows take the list row's icon and trailing time and length, with no status badge")
    func finishedRowsMatchListRows() {
        let start = ListFixture.date(hour: 9)
        let card = TodayCard(id: .meeting(1), kind: .recorded(.completed), title: "Morning review",
                             start: start, end: start.addingTimeInterval(25 * 60))
        let time = start.formatted(date: .omitted, time: .shortened)
        #expect(TodayFinishedGroupLogic.rowIcon(for: card) == .symbol("waveform"))
        #expect(TodayFinishedGroupLogic.rowAccessories(for: card) == [.text(time), .text("25m")])

        let note = TodayCard(id: .meeting(2), kind: .recorded(.noteOnly), title: "Quick note",
                             start: start, end: start)
        #expect(TodayFinishedGroupLogic.rowIcon(for: note) == .symbol("note.text"))
        #expect(TodayFinishedGroupLogic.rowAccessories(for: note) == [.text(time)])

        let imported = MeetingRecord(
            id: 3, title: "Imported call", startTime: ListFixture.iso(start), durationSeconds: 20 * 60,
            rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, source: .audioImport
        )
        let overview = TodayOverviewLogic.overview(meetings: [imported], upcoming: [],
                                                   now: ListFixture.date(hour: 16), calendar: ListFixture.calendar)
        #expect(overview.cards.first.map(TodayFinishedGroupLogic.rowIcon(for:)) == .symbol("square.and.arrow.down"))
    }
}

// MARK: - 6. BOTTOM EDGE
@Suite("Meetings bottom edge")
struct MeetingsBottomEdgeTests {
    private func layout(
        _ tab: DashboardTab,
        _ navigation: MeetingsNavigationState = .browser,
        search: Bool = false,
        people: Bool = false,
        open: Bool = false
    ) -> (composer: MeetingsBottomEdge.Composer, showsActionBar: Bool) {
        MeetingsBottomEdge.layout(tab: tab, navigation: navigation, searchActive: search,
                                  showsPeople: people, chatPanelOpen: open)
    }

    @Test("The list screens give the bottom edge to the action bar; People and search results keep the docked composer")
    func bottomEdgeOwner() {
        #expect(layout(.meetings) == (.collapsed, true))
        #expect(layout(.meetings, .document(1)) == (.docked, false))
        #expect(layout(.meetings, search: true) == (.docked, false))
        #expect(layout(.meetings, people: true) == (.docked, false))
        #expect(layout(.dictations) == (.collapsed, true))
        #expect(layout(.dictations, open: true) == (.panel, true))
        #expect(layout(.dictations, search: true) == (.docked, false))
        #expect(layout(.settings) == (.none, false))
    }

    @Test("Command-J opens the composer over the action bar, and the composer stays mounted while folded")
    @MainActor
    func composerStaysReachable() {
        #expect(layout(.meetings, open: true) == (.panel, true))
        // Folded, not removed: the native editor, its selection and its undo history survive.
        #expect(layout(.meetings).composer != .none)
        let chrome = MeetingsListChrome()
        let focus = chrome.chatFocusRequest
        chrome.toggleChatPanel()
        #expect(chrome.chatPanelOpen && chrome.chatFocusRequest == focus + 1)
        chrome.toggleChatPanel()
        #expect(!chrome.chatPanelOpen && chrome.chatFocusRequest == focus + 1)
        #expect(MeetingsBottomEdge.listShortcuts.contains(MeetingsBottomEdge.askShortcut))
    }

    @Test("Rows carry status, folder, start time and length as accessories")
    func rowAccessories() {
        let utc = TimeZone(identifier: "UTC")!
        let start = Date(timeIntervalSince1970: 1_765_447_200)
        let recording = ListFixture.meeting(1, "Standup", start: start, minutes: 25, status: .recording)
        let accessories = MeetingsListLogic.accessories(for: recording, folderName: "Clients",
                                                        locale: Locale(identifier: "en_GB"), timeZone: utc)
        #expect(accessories == [.tag("Recording", .destructive), .folder("Clients"), .text("10:00"), .text("25m")])
        let processing = ListFixture.meeting(2, "Budget", start: start, minutes: 0, status: .processing)
        #expect(MeetingsListLogic.accessories(for: processing, folderName: nil, locale: Locale(identifier: "en_GB"), timeZone: utc)
                == [.tag("Processing", .warning), .text("10:00")])
    }
}

// MARK: - 7. PREVIEW COPY
@Suite("Meetings preview copy")
struct MeetingsPreviewCopyTests {
    private func meeting(_ id: Int64 = 7, notes: String, agenda: String = "", transcript: String = "") -> MeetingRecord {
        MeetingRecord(id: id, title: "Sync", startTime: "", durationSeconds: 0, rawTranscript: transcript,
                      formattedNotes: notes, wordCount: 0, folderID: nil, calendarEventID: nil, status: .completed,
                      manualNotes: agenda)
    }

    @Test("The enabled check reads any text without parsing, and the title follows what a copy takes")
    @MainActor
    func titleFollowsTheFallback() {
        #expect(!MeetingsPreviewCopy.hasText(meeting(notes: " \n\t", agenda: "\n", transcript: "  ")))
        #expect(MeetingsPreviewCopy.hasText(meeting(notes: "", agenda: " Agenda")))
        #expect(MeetingsPreviewCopy.hasText(meeting(notes: "", transcript: "Hello")))
        #expect(MeetingsPreviewCopy.title(for: meeting(701, notes: "## Summary\nShipped")) == "Copy summary")
        #expect(MeetingsPreviewCopy.title(for: meeting(702, notes: "## Decisions\n- Ship it")) == "Copy notes")
        #expect(MeetingsPreviewCopy.title(for: meeting(703, notes: "## Summary failed\nTimed out")) == "Copy notes")
        #expect(MeetingsPreviewCopy.title(for: meeting(704, notes: "", transcript: "Hello")) == "Copy notes")
        // The same meeting with new notes is answered afresh, not from the kept answer.
        #expect(MeetingsPreviewCopy.title(for: meeting(705, notes: "Draft")) == "Copy notes")
        #expect(MeetingsPreviewCopy.title(for: meeting(705, notes: "### Summary\nFinal")) == "Copy summary")
    }

    @Test("Copy summary takes the markdown under the summary heading, up to the next heading of its level")
    func copiesTheSummarySection() {
        let notes = """
        # Weekly sync
        ## Meeting Summary:
        The team agreed to **ship Friday**.

        ### Context
        - Budget holds
        ## Action Items
        - [ ] Avery sends the deck
        """
        let copy = MeetingsPreviewCopy.copy(for: meeting(notes: notes))
        #expect(copy.text == "The team agreed to **ship Friday**.\n\n### Context\n- Budget holds")
        #expect(copy.toast == "Copied the summary")
    }

    @Test("Notes without a summary heading copy whole; a failed summary, a fenced heading or an empty section name none")
    func fallsBackToTheWholeNotes() {
        let plain = "## Decisions\n- Ship it"
        #expect(MeetingsPreviewCopy.copy(for: meeting(notes: plain)) == .init(text: plain, what: "notes"))
        #expect(MeetingsPreviewCopy.summarySection("## Summary failed\n\nThe model timed out.") == nil)
        #expect(MeetingsPreviewCopy.summarySection("```\n## Summary\n```\nText") == nil)
        #expect(MeetingsPreviewCopy.summarySection("## Summary\n\n## Next steps\n- Call") == nil)
        #expect(MeetingsPreviewCopy.summarySection("#Summary\ntext") == nil)
        #expect(MeetingsPreviewCopy.summarySection("**Notes**\n### **Summary** ###\nShort one") == "Short one")
        let transcriptOnly = MeetingsPreviewCopy.copy(for: meeting(notes: "", transcript: " Hello there "))
        #expect(transcriptOnly == .init(text: "Hello there", what: "transcript"))
        #expect(MeetingsPreviewCopy.copy(for: meeting(notes: "")).text.isEmpty)
    }

    @Test("Shift-Command-C copies from the list, the search field included, and is the meeting page's copy key")
    func copyKeyReachesTheList() {
        let key = MeetingsBottomEdge.copySummaryShortcut
        #expect(MeetingsBottomEdge.listShortcuts.contains(key))
        #expect(Set(MeetingsBottomEdge.listShortcuts).count == MeetingsBottomEdge.listShortcuts.count)
        #expect(key == MeetingDetailShortcuts.copy)
        #expect(key.label == "⇧⌘C")
        #expect(TranscriberKeyRouting.command(for: key, focus: .singleLineField, menuOwnsShortcut: false) == .shortcut(key))
        #expect(TranscriberKeyRouting.command(for: key, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
    }
}

// MARK: - 7. HEADER FIGURES
@Suite("Meetings figures line")
struct MeetingsFiguresLineTests {
    private let noDictation = DictationStats(totalWords: 0, totalSessions: 0, averageWordsPerSession: 0,
                                             averageWPM: 0, currentStreakDays: 0, longestStreakDays: 0)
    private let noMeetings = MeetingStats(totalWords: 0, totalMeetings: 0, averageWPM: 0)

    @Test("The figures line waits for the first meeting or dictation, so an empty library shows no row of zeros")
    func hidesOnAnEmptyLibrary() {
        #expect(!MeetingsListLogic.showsStatsLine(meetings: noMeetings, dictation: noDictation))
        let oneMeeting = MeetingStats(totalWords: 0, totalMeetings: 1, averageWPM: 0)
        #expect(MeetingsListLogic.showsStatsLine(meetings: oneMeeting, dictation: noDictation))
        let oneWord = DictationStats(totalWords: 1, totalSessions: 0, averageWordsPerSession: 0,
                                     averageWPM: 0, currentStreakDays: 0, longestStreakDays: 0)
        #expect(MeetingsListLogic.showsStatsLine(meetings: noMeetings, dictation: oneWord))
        let oneSession = DictationStats(totalWords: 0, totalSessions: 1, averageWordsPerSession: 0,
                                        averageWPM: 0, currentStreakDays: 0, longestStreakDays: 0)
        #expect(MeetingsListLogic.showsStatsLine(meetings: noMeetings, dictation: oneSession))
    }

    @Test("The activity feed counts meetings; the meetings face leaves that figure to its action bar")
    func meetingsFigureFollowsTheFeed() {
        #expect(MeetingsListLogic.showsMeetingsFigure(on: .all))
        #expect(MeetingsListLogic.showsMeetingsFigure(on: .dictations))
        #expect(!MeetingsListLogic.showsMeetingsFigure(on: .meetings))
        let dictation = DictationStats(totalWords: 18_240, totalSessions: 312, averageWordsPerSession: 58.4,
                                       averageWPM: 142, currentStreakDays: 6, longestStreakDays: 19)
        let meetings = MeetingStats(totalWords: 96_300, totalMeetings: 41, averageWPM: 151)
        let feed = ActivityStatsLogic.stats(dictation: dictation, meetings: meetings,
                                            showsMeetings: MeetingsListLogic.showsMeetingsFigure(on: .all))
        let face = ActivityStatsLogic.stats(dictation: dictation, meetings: meetings,
                                            showsMeetings: MeetingsListLogic.showsMeetingsFigure(on: .meetings))
        #expect(feed.map(\.text) == ["6 day streak", "18.2k words dictated", "142 avg WPM", "41 meetings"])
        #expect(face.map(\.text) == ["6 day streak", "18.2k words dictated", "142 avg WPM"])
    }

    @Test("Only the meetings face marks the chosen source, since a source leaves the activity feed")
    func marksTheSourceOnTheMeetingsFace() {
        #expect(MeetingsListLogic.marksSource(.all, current: .all, showsMeetings: true))
        #expect(MeetingsListLogic.marksSource(.thisMac, current: .thisMac, showsMeetings: true))
        #expect(!MeetingsListLogic.marksSource(.all, current: .thisMac, showsMeetings: true))
        #expect(!MeetingsListLogic.marksSource(.thisMac, current: .all, showsMeetings: true))
        #expect(!MeetingsListLogic.marksSource(.all, current: .all, showsMeetings: false))
        #expect(!MeetingsListLogic.marksSource(.thisMac, current: .thisMac, showsMeetings: false))
    }
}
