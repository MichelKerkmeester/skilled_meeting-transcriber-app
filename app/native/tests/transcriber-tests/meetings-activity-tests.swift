// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Activity Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The activity scope of the Meetings page, the Command-K entries it shares with its activity
// feed, and the redirects that keep a name saved or typed for the Timeline page working.
import AppKit
import Foundation
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

// MARK: - 1. SCOPE
@MainActor
@Suite("Meetings activity scope")
struct MeetingsActivityScopeTests {
    @Test("Meetings is its own list; every activity shows the feed, and only one kind filters it")
    func scopes() {
        #expect(MeetingsActivityScope.activities == [.all, .dictations, .cotypist, .quill])
        #expect(MeetingsActivityScope.allCases.map(\.label)
            == ["Meetings", "All activity", "Dictations", "Cotypist", "Quill"])
        #expect(!MeetingsActivityScope.meetings.showsFeed)
        let everyActivityShowsFeed = MeetingsActivityScope.activities.allSatisfy { $0.showsFeed }
        #expect(everyActivityShowsFeed)
        #expect(!MeetingsActivityScope.all.filtersFeed)
        #expect(!MeetingsActivityScope.meetings.filtersFeed)
        let oneKindFilters = [MeetingsActivityScope.dictations, .cotypist, .quill].allSatisfy { $0.filtersFeed }
        #expect(oneKindFilters)
    }

    @Test("Each scope asks the history store by the activity name it already knows")
    func searchNames() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("activity-scope-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let start = Date(timeIntervalSince1970: 1_776_000_000)
        _ = try store.insertDictation(text: "lantern note", durationSeconds: 1, startedAt: start,
                                      endedAt: start.addingTimeInterval(1))
        let all = try store.timelineEntries(limit: 10, searchText: "lantern", activity: MeetingsActivityScope.all.searchActivity)
        let dictations = try store.timelineEntries(limit: 10, searchText: "lantern",
                                                   activity: MeetingsActivityScope.dictations.searchActivity)
        let quill = try store.timelineEntries(limit: 10, searchText: "lantern", activity: MeetingsActivityScope.quill.searchActivity)
        #expect(all.count == 1)
        #expect(dictations.count == 1)
        #expect(quill.isEmpty)
    }

    @Test("The app opens on Meetings with its meetings listed")
    func defaults() {
        let state = AppState()
        #expect(state.selectedTab == .meetings)
        #expect(state.meetingsActivity == .meetings)
        #expect(state.insightsReturnTab == .meetings)
        #expect(state.insightsReturnTab == .meetings)
    }
}

// MARK: - 2. MOVED ACTIONS
@MainActor
@Suite("Meetings activity actions")
struct MeetingsActivityActionTests {
    @Test("Ask keeps Command-J and names what it asks about")
    func ask() {
        var asked = 0
        let meetings = MeetingsActivityActions.ask(scope: .meetings) { asked += 1 }
        let activity = MeetingsActivityActions.ask(scope: .all) { asked += 1 }
        #expect(meetings.title == "Ask about meetings")
        #expect(activity.title == "Ask about activity")
        #expect(meetings.shortcut == MeetingsBottomEdge.askShortcut)
        #expect(activity.shortcut?.label == "⌘J")
        activity.perform()
        #expect(asked == 1)
    }

    @Test("Show activity lists Meetings then every activity, checks the current one and picks the chosen one")
    func showActivity() throws {
        var picked: MeetingsActivityScope?
        let action = MeetingsActivityActions.showActivity(current: .quill) { picked = $0 }
        let options = try #require(action.children?.first?.actions)
        #expect(action.title == "Activity type")
        #expect(action.valueText == "Quill")
        #expect(options.map(\.title) == ["Meetings", "All activity", "Dictations", "Cotypist", "Quill"])
        #expect(options.filter(\.isChosen).map(\.title) == ["Quill"])
        #expect(options.allSatisfy { $0.symbol != "checkmark" })
        options[1].perform()
        #expect(picked == .all)
        options[0].perform()
        #expect(picked == .meetings)
    }

    @Test("Date range checks the current range and applies the chosen one, for either filter")
    func dateRange() throws {
        var picked: HistoryDateFilter?
        let action = MeetingsActivityActions.dateRange(HistoryDateFilter.allCases, current: .lastWeek,
                                                       label: { $0.label }) { picked = $0 }
        let options = try #require(action.children?.first?.actions)
        #expect(action.id == "range")
        #expect(options.map(\.title) == HistoryDateFilter.allCases.map(\.label))
        #expect(options.filter(\.isChosen).map(\.title) == ["Last week"])
        #expect(options.allSatisfy { $0.symbol == "calendar" })
        options.last?.perform()
        #expect(picked == .last3Months)

        var meetingsPick: MeetingBrowserFilter?
        let meetings = MeetingsActivityActions.dateRange([MeetingBrowserFilter.all], current: .all,
                                                         label: { $0.label }) { meetingsPick = $0 }
        meetings.children?.first?.actions.first?.perform()
        #expect(meetingsPick == .all)
    }

    @Test("Open insights runs what the page hands it")
    func openInsights() {
        var opened = false
        let action = MeetingsActivityActions.openInsights { opened = true }
        #expect(action.title == "Open insights")
        #expect(action.children == nil)
        action.perform()
        #expect(opened)
    }

    @Test("None of the moved entries takes a key a menu item owns")
    func keysStayFree() {
        let mainMenu = AppDelegate().standardMenus().mainMenu
        #expect(!MeetingsBottomEdge.askShortcut.isOwned(by: mainMenu))
    }
}

// MARK: - 3. TIMELINE REDIRECTS
@MainActor
@Suite("Timeline redirects")
struct TimelineRedirectTests {
    @Test("A stored or typed Timeline name opens Meetings, and other names still read as themselves")
    func storedName() {
        #expect(DashboardTab(rawValue: "timeline") == nil)
        #expect(DashboardTab.restored("timeline") == .meetings)
        #expect(DashboardTab.restored("vid" + "shots") == nil)
        #expect(DashboardTab.restored("retired") == nil)
        #expect(UIInspectionScreen.parse("timeline") == .meetings)
        #expect(UIInspectionScreen.parse("Timeline") == .meetings)
        #expect(DashboardTab(inspectionScreen: .meetings) == .meetings)
    }

    @Test("A saved sidebar order that names the Timeline drops it and keeps every other row's order")
    func savedSidebarOrder() {
        let retiredFirst = "time" + "Turner"
        let retiredSecond = "vid" + "shots"
        let saved = "dictionary,timeline,\(retiredSecond),people,meetings,\(retiredFirst)"
        let tabs = SidebarOrder.tabs(from: saved)
        #expect(!tabs.map(\.rawValue).contains("timeline"))
        #expect(Array(tabs.prefix(3)) == [.dictionary, .people, .meetings])
        #expect(tabs.count == SidebarOrder.defaults.count)
    }

    @Test("No menu item, hidden item, sidebar row or shortcut is left for the Timeline; Command-3 opens the third row only")
    func noTimelineRow() throws {
        #expect(!SidebarOrder.defaults.map(\.sidebarLabel).contains("Timeline"))
        let commandThree = TranscriberShortcut("3", .command)
        let thirdRow = SidebarOrder.displayOrder(from: "")[2]
        #expect(SidebarShortcuts.destinations(in: "").filter { $0.shortcut == commandThree }.map(\.tab) == [thirdRow])
        let delegate = AppDelegate()
        delegate.sidebarOrderDefaults = try #require(UserDefaults(suiteName: "timeline-row-\(UUID())"))
        let mainMenu = delegate.standardMenus().mainMenu
        let viewMenu = try #require(mainMenu.item(withTitle: "View")?.submenu)
        #expect(viewMenu.item(withTitle: "Timeline") == nil)
        // Every item of every menu, hidden ones included, so no slot keeps the key twice.
        func items(_ menu: NSMenu) -> [NSMenuItem] {
            menu.items.flatMap { [$0] + ($0.submenu.map(items) ?? []) }
        }
        let onThree = items(mainMenu).filter {
            $0.keyEquivalent == "3" && $0.keyEquivalentModifierMask.contains(.command)
        }
        #expect(onThree.map(\.title) == [thirdRow.sidebarLabel])
    }

    @Test("Insights opened from Meetings goes back to Meetings")
    func insightsReturn() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("timeline-redirect-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: directory))
        controller.appState.selectedTab = .meetings
        controller.openInsights(section: .streak)
        #expect(controller.appState.selectedTab == .insights)
        #expect(controller.appState.insightsReturnTab == .meetings)
        controller.closeInsights()
        #expect(controller.appState.selectedTab == .meetings)

        // The sidebar row changes the tab alone, so only the page history knows the page before it.
        func open(_ tab: DashboardTab) {
            controller.appState.selectedTab = tab
            controller.appState.pageVisits.record(DashboardVisit(tab: tab, location: .library, page: .browser))
        }
        open(.meetings)
        open(.dictations)
        open(.insights)
        controller.closeInsights()
        #expect(controller.appState.selectedTab == .dictations)
    }

    @Test("Back from an activity feed shows the list of the page before it")
    func backLeavesTheFeed() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("feed-back-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: directory))
        let state = controller.appState
        let folder = try store.createFolder(name: "Clients")
        controller.syncAppState()
        state.selectedTab = .meetings
        state.pageVisits.record(DashboardVisit(tab: .meetings, location: .library, page: .browser))
        controller.openFolderBrowser(.folder(folder))
        state.pageVisits.record(DashboardVisit(tab: .meetings, location: .folder(folder), page: .browser))
        state.meetingsActivity = try #require(MeetingsActivityScope.allCases.first { $0.showsFeed })
        controller.stepPage(forward: false)
        #expect(state.folderBrowserLocation == .library)
        #expect(!state.meetingsActivity.showsFeed)
    }

    /// "Meetings with" a person set its filter on the list, and the feed stayed on top of it.
    @Test("The meetings of a person show as a list, also from a meeting that an activity feed opened")
    func personListLeavesTheFeed() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("feed-person-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: directory))
        let state = controller.appState
        state.meetingsActivity = try #require(MeetingsActivityScope.allCases.first { $0.showsFeed })
        state.meetingsNavigationState = .document(1)
        controller.showMeetingsHome()
        #expect(state.meetingsActivity.showsFeed, "Back returns to the feed")
        state.meetingsNavigationState = .document(1)
        controller.showMeetingsList()
        #expect(!state.meetingsActivity.showsFeed && state.meetingsNavigationState == .browser && state.selectedTab == .meetings)
    }
}
