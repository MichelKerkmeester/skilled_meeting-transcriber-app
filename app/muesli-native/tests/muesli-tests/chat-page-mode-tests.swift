// ───────────────────────────────────────────────────────────────
// MODULE: Chat Page Mode Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliCore
@testable import MuesliNativeApp

@MainActor
@Suite("Chat page mode")
struct ChatPageModeTests {
    private func makeController() throws -> (MuesliController, URL) {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("chat-page-mode-\(UUID())")
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = MuesliController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: directory))
        return (controller, directory)
    }

    @Test("Chat is the default mode and the switch lists Chat then Terminal")
    func defaultModeAndLabels() {
        #expect(AppState().chatPageMode == .chat)
        #expect(ChatPageMode.allCases == [.chat, .terminal])
        #expect(ChatPageMode.allCases.map(\.label) == ["Chat", "Terminal"])
    }

    @Test("The chosen mode survives a trip to another page and back")
    func modeSurvivesPageChange() {
        let state = AppState()
        state.selectedTab = .meetingChat
        state.chatPageMode = .terminal
        state.selectedTab = .meetings
        state.selectedTab = .meetingChat
        #expect(state.chatPageMode == .terminal)
    }

    @Test("An entry opens the separate chat window in Chat mode and leaves the library page in place")
    func entriesSetOrKeepTheMode() throws {
        _ = NSApplication.shared
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        defer { controller.closeMeetingChatWindow() }
        controller.appState.chatPageMode = .terminal
        controller.appState.selectedTab = .meetings

        controller.showMeetingChatIndex()
        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.appState.chatPageMode == .chat)
        #expect(controller.isChatWindowShowing)

        controller.closeMeetingChatWindow()
        controller.appState.selectedTab = .meetings
        controller.showMeetingChat()
        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.appState.chatPageMode == .chat)
        #expect(controller.isChatWindowShowing)
    }

    @Test("Only Command-Return sends from the composer; Return and Shift-Return type a new line")
    func composerSendKeys() {
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: [.command]) == .send)
        #expect(MeetingChatComposerKeys.key(keyCode: 76, flags: [.command]) == .send)
        // Plain Return picks from an open suggestion list and otherwise falls through to a new line.
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: []) == .choose)
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: [.shift]) == nil)
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: [.command, .shift]) == nil)
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: [.option]) == nil)
    }

    @Test("Arrows reach the composer's menus only without Command, Option or Control")
    func composerArrowKeys() {
        #expect(MeetingChatComposerKeys.key(keyCode: 126, flags: [.function, .numericPad]) == .up)
        #expect(MeetingChatComposerKeys.key(keyCode: 125, flags: [.shift]) == .down)
        #expect(MeetingChatComposerKeys.key(keyCode: 126, flags: [.command]) == nil)
        #expect(MeetingChatComposerKeys.key(keyCode: 0, flags: []) == nil)
    }

    @Test("Escape stops a streaming answer first and closes the floating composer only when idle")
    func escapeStopsThenCloses() {
        #expect(MeetingChatComposerKeys.escapeAction(isAnswering: true, closesPanel: true) == .stopAnswer)
        #expect(MeetingChatComposerKeys.escapeAction(isAnswering: true, closesPanel: false) == .stopAnswer)
        #expect(MeetingChatComposerKeys.escapeAction(isAnswering: false, closesPanel: true) == .closePanel)
        #expect(MeetingChatComposerKeys.escapeAction(isAnswering: false, closesPanel: false) == .none)
    }

    @Test("Escape on the conversation page stops a streaming answer and does nothing else")
    func pageEscapeStopsAnswer() {
        #expect(MeetingChatComposerKeys.pageStopsAnswer(.escape, isAnswering: true))
        #expect(!MeetingChatComposerKeys.pageStopsAnswer(.escape, isAnswering: false))
        #expect(!MeetingChatComposerKeys.pageStopsAnswer(.activate, isAnswering: true))
        #expect(!MeetingChatComposerKeys.pageStopsAnswer(.shortcut(MeetingChatShortcuts.send), isAnswering: true))
        // Outside the composer the page monitor receives Escape; inside it the composer keeps it.
        #expect(MuesliKeyRouting.command(for: .escape, focus: .none, menuOwnsShortcut: false) == .escape)
        #expect(MuesliKeyRouting.command(for: .escape, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
    }

    @Test("Send and Stop show one key cap each, and no menu item owns either")
    func composerShortcutsAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        #expect(MeetingChatShortcuts.send.label == "⌘↵")
        #expect(MeetingChatShortcuts.stop.label == "esc")
        #expect(!MeetingChatShortcuts.send.isOwned(by: menu))
        #expect(!MeetingChatShortcuts.stop.isOwned(by: menu))
        // Command-period is Stop Recording, which is why the answer stops with Escape.
        #expect(MuesliShortcut(".", .command).isOwned(by: menu))
    }

    private func chat(_ title: String, _ updatedAt: Date) -> MeetingChatSession {
        MeetingChatSession(id: UUID(), title: title, scope: .init(), createdAt: updatedAt, updatedAt: updatedAt, contextStartOrdinal: 0)
    }

    @Test("The chat list groups chats by day, Today and Yesterday first, newest first within a day")
    func chatListSections() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Amsterdam"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 15)))
        let today = chat("Draft the follow-up", now.addingTimeInterval(-3_600))
        let laterToday = chat("Open items", now.addingTimeInterval(-600))
        let yesterday = chat("Budget split", now.addingTimeInterval(-86_400))
        let earlier = chat("Hiring loop", now.addingTimeInterval(-4 * 86_400))
        let sections = ChatIndexLogic.sections([earlier, today, yesterday, laterToday], query: "", now: now, calendar: calendar)
        #expect(sections.map(\.title).prefix(2) == ["Today", "Yesterday"])
        #expect(sections.count == 3)
        #expect(sections[0].chats.map(\.title) == ["Open items", "Draft the follow-up"])
        #expect(ChatIndexLogic.order(sections).first == ChatIndexLogic.itemID(laterToday.id))
        #expect(ChatIndexLogic.chatID(ChatIndexLogic.itemID(earlier.id)) == earlier.id)
    }

    @Test("The search keeps the chats whose titles hold every word, and an empty match lists nothing")
    func chatListSearch() {
        let now = Date()
        let chats = [chat("Quarterly planning budget", now), chat("Planning retro", now), chat("Hiring loop", now)]
        let matches = ChatIndexLogic.sections(chats, query: "planning BUDGET", now: now).flatMap(\.chats).map(\.title)
        #expect(matches == ["Quarterly planning budget"])
        #expect(ChatIndexLogic.sections(chats, query: "lanterns", now: now).isEmpty)
        let order = ChatIndexLogic.order(ChatIndexLogic.sections(chats, query: "", now: now))
        #expect(ChatIndexLogic.effectiveSelection("chat:gone", order: order) == order.first)
    }

    @Test("A chat row shows its message count and date, or what is happening to it")
    func chatRowAccessories() throws {
        let date = try #require(Calendar(identifier: .gregorian).date(from: DateComponents(timeZone: TimeZone(identifier: "UTC"), year: 2026, month: 12, day: 11, hour: 12)))
        let english = Locale(identifier: "en_GB"); let utc = try #require(TimeZone(identifier: "UTC"))
        let nextDay = date.addingTimeInterval(86_400)
        #expect(ChatIndexLogic.accessories(messages: 4, updatedAt: date, pending: nil, now: nextDay, locale: english, timeZone: utc) == [.text("4 messages"), .text("11 Dec")])
        #expect(ChatIndexLogic.accessories(messages: 1, updatedAt: date, pending: .deleting, now: nextDay, locale: english, timeZone: utc) == [.text("1 message"), .text("Deleting…")])
        #expect(ChatIndexLogic.accessories(messages: nil, updatedAt: date, pending: nil, now: nextDay, locale: english, timeZone: utc) == [.text("11 Dec")])
        // Under Today the header names the day, so the row shows the time.
        #expect(ChatIndexLogic.accessories(messages: 2, updatedAt: date, pending: nil, now: date.addingTimeInterval(3_600), locale: english, timeZone: utc) == [.text("2 messages"), .text("12:00")])
        #expect(ChatIndexLogic.chatCount(1) == "1 chat")
        #expect(ChatIndexLogic.chatCount(12) == "12 chats")
    }

    @Test("The chat list keys belong to no menu item")
    func chatListShortcutsAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in ChatIndexShortcuts.listShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
    }

    @Test("Message counts hold one per question and one per answer, and leave out chats with no turns")
    func messageCounts() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("chat-message-counts-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let database = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try database.migrateIfNeeded()
        let store = MeetingChatStore(databaseURL: database.resolvedDatabaseURL)
        let answered = try store.createSession(scope: .init(), title: "Answered")
        let first = try store.beginTurn(sessionID: answered.id, question: "One?", scope: .init(), provider: "openai", model: "m")
        _ = try store.finishTurn(turnID: first.id, answer: "Yes.", citations: [], dependencies: [])
        _ = try store.beginTurn(sessionID: answered.id, question: "Two?", scope: .init(), provider: "openai", model: "m")
        let empty = try store.createSession(scope: .init(), title: "Empty")
        let counts = try store.messageCounts()
        #expect(counts[answered.id] == 3)
        #expect(counts[empty.id] == nil)
    }
}
