// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliCore
@testable import MuesliNativeApp

// MARK: - 1. HELPERS
private enum SearchFixture {
    static let utc = TimeZone(identifier: "UTC")!
    static let gb = Locale(identifier: "en_GB")
    static let morning = Date(timeIntervalSince1970: 1_760_003_580)

    static func result(
        _ kind: GlobalSearchKind = .dictation,
        title: String = "Weekly review",
        excerpt: String = "Send the notes",
        app: String = "",
        media: Bool = true
    ) -> GlobalSearchResult {
        GlobalSearchResult(kind: kind, sourceID: "1", date: morning, title: title, excerpt: excerpt,
                           appName: app, bundleID: "", mediaAvailable: media)
    }
}

// MARK: - 2. SCOPE
@Suite("Global search scope menu")
struct GlobalSearchScopeTests {
    @Test("The menu lists All, every kind once and People right after Meetings")
    func optionsOrder() throws {
        let options = GlobalSearchScope.options
        #expect(options.first == .all)
        #expect(options.count == GlobalSearchKind.allCases.count + 2)
        let meetings = try #require(options.firstIndex(of: .kind(.meeting)))
        #expect(options[meetings + 1] == .people)
        #expect(Set(options).count == options.count)
        #expect(options.map(\.label).prefix(4) == ["All", "Dictations", "Meetings", "People"])
    }

    @Test("Choosing a scope sets the request as the chips did and reads back as the same scope")
    func applyingAScope() {
        var request = GlobalSearchRequest(text: "budget", app: "Slack")
        request.person = MeetingParticipantDraft(participantIdentifier: "p", displayName: "A", emailAddress: nil)

        let kind = GlobalSearchScope.kind(.dictation).applied(to: request)
        #expect(kind.kind == .dictation && !kind.showsPeople && kind.person == nil && kind.app == "Slack")
        #expect(GlobalSearchScope(kind) == .kind(.dictation))

        let people = GlobalSearchScope.people.applied(to: request)
        #expect(people.showsPeople && people.kind == .meeting && people.app.isEmpty && people.person == nil)
        #expect(GlobalSearchScope(people) == .people)

        let all = GlobalSearchScope.all.applied(to: people)
        #expect(all.kind == nil && !all.showsPeople)
        #expect(GlobalSearchScope(all) == .all)
        #expect(all.text == "budget")
    }
}

// MARK: - 3. ROWS
@Suite("Global search rows")
struct GlobalSearchRowTests {
    @Test("A result is one line: kind icon, title, flattened excerpt, app and date")
    func resultRow() {
        let row = GlobalSearchRowLogic.row(
            for: SearchFixture.result(excerpt: "Send the notes\nto finance", app: "Mail"),
            locale: SearchFixture.gb, timeZone: SearchFixture.utc)
        #expect(row.icon == .symbol("waveform"))
        #expect(row.title == "Weekly review")
        #expect(row.subtitle == "Send the notes to finance")
        #expect(row.accessories.first == .text("Mail"))
        #expect(row.accessories.count == 2)
        if case .column(let date) = row.accessories.last { #expect(date.contains("2025")) } else { Issue.record("no date column") }
    }

    @Test("A date in the current year reads as day and short month; another year adds the year")
    func shortDate() {
        let sameYear = SearchFixture.morning.addingTimeInterval(86_400 * 30)
        #expect(GlobalSearchRowLogic.shortDate(SearchFixture.morning, now: sameYear,
                                               locale: SearchFixture.gb, timeZone: SearchFixture.utc) == "9 Oct")
        let nextYear = SearchFixture.morning.addingTimeInterval(86_400 * 400)
        #expect(GlobalSearchRowLogic.shortDate(SearchFixture.morning, now: nextYear,
                                               locale: SearchFixture.gb, timeZone: SearchFixture.utc) == "9 Oct 2025")
    }

    @Test("A subtitle that only repeats the title is dropped; a real excerpt stays")
    func subtitleRepeatsTitle() {
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "Vantor budget review", title: "Vantor budget review") == "")
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "vantor budget", title: "Vantor budget review") == "")
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "Vantor budget review: cut travel", title: "Vantor budget review")
            == "cut travel")
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "agreed to ship\nthe beta", title: "Vantor budget review")
            == "agreed to ship the beta")
        let row = GlobalSearchRowLogic.row(for: SearchFixture.result(title: "Send the notes", excerpt: "Send the notes"),
                                           locale: SearchFixture.gb, timeZone: SearchFixture.utc)
        #expect(row.subtitle.isEmpty)
    }

    @Test("The panel is 620 points wide and as tall as its rows, between three rows and the cap")
    func panelSize() {
        #expect(GlobalSearchPanelLayout.width == 620)
        #expect(GlobalSearchPanelLayout.height(sections: 1, rows: 1) == GlobalSearchPanelLayout.minimumHeight)
        let six = GlobalSearchPanelLayout.height(sections: 3, rows: 6)
        #expect(six > GlobalSearchPanelLayout.minimumHeight && six < GlobalSearchPanelLayout.maximumHeight)
        #expect(GlobalSearchPanelLayout.height(sections: 4, rows: 40) == GlobalSearchPanelLayout.maximumHeight)
        #expect(GlobalSearchPanelLayout.height(sections: 0, rows: 0, fillsCap: true) == GlobalSearchPanelLayout.maximumHeight)
        // An open action panel grows a short panel only as far as it needs, never to the cap.
        let short = GlobalSearchPanelLayout.height(sections: 2, rows: 3)
        let withPanel = GlobalSearchPanelLayout.height(withActionPanel: 184, over: short)
        #expect(abs(withPanel - 283) < 0.001, "48 + 7 + 184 + 6 + 38, got \(withPanel)")
        #expect(GlobalSearchPanelLayout.height(withActionPanel: 100, over: short) == short)
        #expect(GlobalSearchPanelLayout.height(withActionPanel: 900, over: short) == GlobalSearchPanelLayout.maximumHeight)
    }

    @Test("An untitled result shows its kind, and text-only screen history says so")
    func untitledAndTextOnly() {
        let row = GlobalSearchRowLogic.row(for: SearchFixture.result(.screenHistory, title: "", media: false),
                                           locale: SearchFixture.gb, timeZone: SearchFixture.utc)
        #expect(row.title == "Screen history")
        #expect(row.icon == .symbol("clock.arrow.circlepath"))
        #expect(row.accessories.contains(.tag("Text only", .neutral)))
        #expect(!row.accessories.contains { if case .text(let text) = $0 { return text.isEmpty } else { return false } })
    }

    @Test("The bar counts results, people and the top 100 cap")
    func countLine() {
        #expect(GlobalSearchRowLogic.countLine(count: 1, showsPeopleList: false, hasPerson: false, hasMore: false) == "1 result")
        #expect(GlobalSearchRowLogic.countLine(count: 7, showsPeopleList: false, hasPerson: false, hasMore: false) == "7 results")
        #expect(GlobalSearchRowLogic.countLine(count: 3, showsPeopleList: true, hasPerson: false, hasMore: false) == "3 people")
        #expect(GlobalSearchRowLogic.countLine(count: 100, showsPeopleList: false, hasPerson: false, hasMore: false)
            == "Top 100 results · narrow your search for more")
        #expect(GlobalSearchRowLogic.countLine(count: 100, showsPeopleList: false, hasPerson: true, hasMore: true)
            == "100 meetings · more available")
        // Before any query the bar names the library until the first search completes.
        #expect(GlobalSearchRowLogic.countLine(count: 0, showsPeopleList: false, hasPerson: false, hasMore: false,
                                               hasCompleted: false) == "All history")
    }

    @Test("The trigger names both choices, and the no-match copy follows the active filters")
    func triggerAndNoMatchCopy() {
        #expect(GlobalSearchSort.chipTitle(scope: "All kinds", sort: .date) == "All kinds · By date")
        #expect(GlobalSearchSort.chipTitle(scope: "All kinds", sort: .matches) == "All kinds · By matches")
        #expect(!GlobalSearchRowLogic.hasActiveFilters(scope: .all, period: .all, app: "  "))
        #expect(GlobalSearchRowLogic.hasActiveFilters(scope: .kind(.meeting), period: .all, app: ""))
        #expect(GlobalSearchRowLogic.hasActiveFilters(scope: .all, period: .week, app: ""))
        #expect(GlobalSearchRowLogic.hasActiveFilters(scope: .all, period: .all, app: "Notes"))
        #expect(GlobalSearchRowLogic.noMatchMessage(hasFilters: false).contains("shorter"))
        #expect(GlobalSearchRowLogic.noMatchMessage(hasFilters: true) == GlobalSearchRowLogic.noMatchFilteredMessage)
        #expect(GlobalSearchRowLogic.preSearchMessage.contains("People"))
        #expect(GlobalSearchActionLogic.filtersTitle == "Search filters")
        #expect(GlobalSearchActionLogic.hasActiveFilters(.init(scope: .all, period: .all, appFilter: "")) == false)
        #expect(GlobalSearchActionLogic.hasActiveFilters(.init(scope: .all, period: .week, appFilter: "")) == true)
    }

    @Test("Results group by kind in a fixed order, meetings, dictations and recaps first, keeping their order inside")
    func groupedByKind() {
        let results = [
            SearchFixture.result(.dictation, title: "D1"),
            SearchFixture.result(.meeting, title: "M1"),
            SearchFixture.result(.meeting, title: "M2"),
            SearchFixture.result(.recap, title: "R1"),
            SearchFixture.result(.dictation, title: "D2"),
        ]
        #expect(GlobalSearchRowLogic.groupedByKind(results).map(\.title) == ["M1", "M2", "D1", "D2", "R1"])
        #expect(GlobalSearchRowLogic.sections(results).map(\.kind) == [.meeting, .dictation, .recap])
        #expect(GlobalSearchRowLogic.sections([]).isEmpty)
        let chatFirst = [SearchFixture.result(.chat, title: "C1"), SearchFixture.result(.recap, title: "R1")]
        #expect(GlobalSearchRowLogic.sections(chatFirst).map(\.kind) == [.recap, .chat])
    }
}

// MARK: - 4. ACTIONS AND KEYS
@Suite("Global search actions and keys")
struct GlobalSearchActionTests {
    @Test("Open on Return comes first; a person adds the way back and more meetings")
    func primaryActions() {
        let plain = GlobalSearchActionLogic.primary(.init(hasSelection: true))
        #expect(plain.map(\.id) == [.open])
        #expect(plain.first?.shortcut == .returnKey)
        #expect(plain.first?.isEnabled == true)

        let person = GlobalSearchActionLogic.primary(.init(hasSelection: false, hasPerson: true, hasMore: true))
        #expect(person.map(\.id) == [.open, .showMore, .backToPeople])
        #expect(person.first?.isEnabled == false)

        let people = GlobalSearchActionLogic.primary(.init(hasSelection: true, showsPeopleList: true))
        #expect(people.map(\.id) == [.showMeetings])
    }

    @Test("A preview offers copy and back; a failed refresh cannot copy")
    func previewActions() {
        let items = GlobalSearchActionLogic.primary(.init(isPreviewing: true, canCopyPreview: false))
        #expect(items.map(\.id) == [.copyText, .backToResults])
        #expect(items.first?.isEnabled == false)
    }

    @Test("Scope and date pages check the current choice; the People list has no dates")
    func filterPages() {
        let context = GlobalSearchActionContext(scope: .people, period: .week)
        let scopes = GlobalSearchActionLogic.scopes(context)
        #expect(scopes.count == GlobalSearchScope.options.count)
        #expect(scopes.first { $0.id == .scope(.people) }?.mark == .on)
        #expect(scopes.filter { $0.mark == .on }.count == 1)
        #expect(scopes.first { $0.id == .scope(.people) }?.symbol == GlobalSearchScope.people.symbol)

        let periods = GlobalSearchActionLogic.periods(context)
        #expect(periods.count == GlobalSearchPeriod.allCases.count)
        #expect(periods.first { $0.id == .period(.week) }?.mark == .on)
        #expect(GlobalSearchActionLogic.periods(.init(showsPeopleList: true)).isEmpty)
        #expect(GlobalSearchActionLogic.periods(.init(showsPeopleList: true, hasPerson: true)).count == 4)
    }

    @Test("The panel moves, opens and closes from the arrows, Return and Escape; Command-K toggles the actions")
    func keys() {
        #expect(GlobalSearchKeyLogic.outcome(for: .moveUp) == .move(-1))
        #expect(GlobalSearchKeyLogic.outcome(for: .moveDown) == .move(1))
        #expect(GlobalSearchKeyLogic.outcome(for: .activate) == .open)
        #expect(GlobalSearchKeyLogic.outcome(for: .escape) == .escape)
        #expect(GlobalSearchKeyLogic.outcome(for: .shortcut(GlobalSearchShortcuts.actions)) == .toggleActions)
        let other = MuesliShortcut("e", .command)
        #expect(GlobalSearchKeyLogic.outcome(for: .shortcut(other)) == .action(other))
    }

    @Test("The panel keys are free in the app menu")
    @MainActor func keysAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in GlobalSearchShortcuts.listShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
    }

    @Test("A bounded action panel keeps its filter and footer and only its list scrolls")
    func boundedActionPanel() {
        // At the short 283 point panel the open action panel has 184 points between header and footer.
        #expect(GlobalSearchPanelLayout.actionPanelMaximumHeight(panelHeight: 283) == 184)
        let cap = MuesliActionPanelLogic.listHeight(
            maximumHeight: 184, showsFilterField: true, hasBackRow: false,
            hasPreview: false, footerReserved: 0)
        #expect(cap == 149)
        #expect(cap < MuesliListMetrics.actionPanelScrollCap)
        let withFooter = MuesliActionPanelLogic.listHeight(
            maximumHeight: 184, showsFilterField: true, hasBackRow: true,
            hasPreview: false, footerReserved: MuesliListMetrics.actionPanelFooterHeight + 1)
        #expect(withFooter < cap && withFooter >= MuesliListMetrics.minimumActionPanelListHeight)
        // Without a bound the shared scroll cap is unchanged for every existing caller.
        #expect(MuesliActionPanelLogic.listHeight(
            maximumHeight: nil, showsFilterField: true, hasBackRow: false,
            hasPreview: false, footerReserved: 0) == MuesliListMetrics.actionPanelScrollCap)
    }

    @Test("Arrows and Return stay with the search field, and a suspended monitor stands aside")
    func focusRules() {
        #expect(GlobalSearchFocusLogic.routesListKey(fieldFocused: true, composing: false))
        #expect(!GlobalSearchFocusLogic.routesListKey(fieldFocused: true, composing: true))
        #expect(!GlobalSearchFocusLogic.routesListKey(fieldFocused: false, composing: false))
        #expect(MuesliKeyMonitor.isActive(true, suspended: false))
        #expect(!MuesliKeyMonitor.isActive(true, suspended: true))
        #expect(!MuesliKeyMonitor.isActive(false, suspended: false))
    }
}
