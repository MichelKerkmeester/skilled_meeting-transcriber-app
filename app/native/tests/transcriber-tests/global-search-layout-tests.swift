// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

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

    /// Guards a button, a row or a menu line with an empty gap where its glyph should be.
    @Test("Every scope and every kind of row has a shipped glyph")
    func scopeGlyphs() {
        for symbol in GlobalSearchScope.options.map(\.symbol) + GlobalSearchKind.allCases.map(\.rowSymbol) {
            #expect(TranscriberGlyphTranslation.descriptor(for: symbol) != nil, "\(symbol) has no glyph")
        }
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

    /// Guards a Clear filters button that leaves the People list as it was.
    @Test("Clearing filters keeps the words and leaves the People list, but not an opened person")
    func clearingFilters() {
        let people = GlobalSearchScope.people.applied(to: GlobalSearchRequest(text: "zeppelin", period: .week))
        let cleared = people.clearingFilters()
        #expect(GlobalSearchScope(cleared) == .all && cleared.period == .all && cleared.text == "zeppelin")

        var opened = people
        opened.person = MeetingParticipantDraft(participantIdentifier: "p", displayName: "A", emailAddress: nil)
        let kept = opened.clearingFilters()
        #expect(kept.showsPeople && kept.person == opened.person && kept.kind == nil && kept.period == .all)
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
        #expect(row.icon == .symbol("mic"))
        #expect(row.title == "Weekly review")
        #expect(row.subtitle == "Send the notes to finance")
        #expect(row.accessories.first == .text("Mail"))
        #expect(row.accessories.count == 2)
        if case .column(let date, _) = row.accessories.last { #expect(date.contains("2025")) } else { Issue.record("no date column") }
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

    /// Guards a dictation that prints its own sentence twice on one line.
    @Test("An elided excerpt of the title is dropped, and a real one stays")
    func elidedExcerptRepeatsTitle() {
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "… the Quillet review notes to th…",
                                              title: "Send the Quillet review notes t…", titleIsText: true) == "")
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "... review notes ...", title: "Send the review notes today") == "")
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "… and the launch moved to May …",
                                              title: "Send the Quillet review notes today", titleIsText: true)
            == "… and the launch moved to May …")
        // A meeting's title is its own words, so an excerpt that goes on from them still says something.
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "planning review moved to May", title: "Quarterly planning review")
            == "planning review moved to May")
        // A short title a long sentence mentions is not a repeat.
        #expect(GlobalSearchRowLogic.subtitle(excerpt: "we agreed in the weekly sync to cut travel", title: "Weekly sync")
            == "we agreed in the weekly sync to cut travel")
    }

    @Test("A section names its kind and count, with a plus while more can load")
    func sectionTitles() {
        #expect(GlobalSearchRowLogic.sectionTitle(kind: .meeting, count: 6, hasMore: false) == "Meetings · 6")
        #expect(GlobalSearchRowLogic.sectionTitle(kind: .meeting, count: 100, hasMore: true) == "Meetings · 100+")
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

    /// Guards three people in a panel of 580 points, and a foot below the edge of a window of 600.
    @Test("People fit their rows, and the drawn panel stays inside its window")
    func peopleAndSmallWindows() {
        let top = GlobalSearchPanelLayout.peopleListTopPadding
        #expect(GlobalSearchPanelLayout.height(sections: 0, rows: 3, extraLines: top) == GlobalSearchPanelLayout.minimumHeight)
        #expect(GlobalSearchPanelLayout.height(sections: 0, rows: 30, extraLines: top) == GlobalSearchPanelLayout.maximumHeight)
        // 600 less 70 above and 24 below.
        #expect(GlobalSearchPanelLayout.drawnHeight(content: 580, zoom: 1, available: 506, inWindow: true) == 506)
        #expect(GlobalSearchPanelLayout.drawnHeight(content: 229, zoom: 1.5, available: 659, inWindow: true) == 343.5)
        #expect(GlobalSearchPanelLayout.drawnHeight(content: 580, zoom: 1, available: 506, inWindow: false) == 580)
    }

    /// Guards a list that ends in half a row with nothing to say it goes on.
    @Test("A longer list ends on a whole row over the More below line")
    func longListsEndOnWholeRows() throws {
        let chrome = GlobalSearchPanelLayout.searchLineHeight + GlobalSearchPanelLayout.actionBarHeight
        // Thirty people at the cap: twelve whole rows, the line and no more.
        let people = try #require(GlobalSearchPanelLayout.listFit(
            panel: GlobalSearchPanelLayout.maximumHeight, chrome: chrome,
            edges: GlobalSearchPanelLayout.rowEdges(people: 30)))
        let peopleRows: CGFloat = 6 + 12 * 36
        #expect(people.rows == peopleRows)
        #expect(people.panel == chrome + people.rows + 24)
        // Six sections of five over a window of 520 by 600 stop under the second section's fourth row.
        let results = try #require(GlobalSearchPanelLayout.listFit(
            panel: 506, chrome: chrome, edges: GlobalSearchPanelLayout.rowEdges(sections: Array(repeating: 5, count: 6))))
        let wholeRows: CGFloat = 2 * 27 + 9 * 36
        #expect(results.rows == wholeRows)
        #expect(results.panel <= 506)
        #expect(GlobalSearchPanelLayout.listFit(panel: 580, chrome: chrome,
                                                edges: GlobalSearchPanelLayout.rowEdges(people: 3)) == nil)
        // A Show more button under the last row counts as list, so a hidden one is said too.
        let edges = GlobalSearchPanelLayout.rowEdges(sections: [3])
        let room = chrome + (edges.last ?? 0) + 8
        #expect(GlobalSearchPanelLayout.listFit(panel: room, chrome: chrome, edges: edges) == nil)
        #expect(GlobalSearchPanelLayout.listFit(panel: room, chrome: chrome, edges: edges, trailing: 44) != nil)
        #expect(GlobalSearchRowLogic.errorTitle("Search couldn’t load.") == "Search couldn’t load")
        #expect(GlobalSearchPanelLayout.emptyHeight() == chrome + GlobalSearchPanelLayout.emptyStateHeight)
    }

    /// Guards a no match, no people or error panel that stands taller than the start and the
    /// shortest list.
    @Test("The empty, no match and error panels are as high as the shortest list")
    func emptyPanelHeight() {
        #expect(GlobalSearchPanelLayout.emptyHeight() == 229)
        #expect(GlobalSearchPanelLayout.emptyHeight() == GlobalSearchPanelLayout.minimumHeight)
    }

    /// Guards a long query that wraps its title and pushes the button out of the low panel.
    @Test("The empty panel's words keep to one line each")
    func emptyPanelWordsKeepOneLine() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("sources/native-app/global-search-panel.swift")
        let panel = try String(contentsOf: file, encoding: .utf8)
        let block = try #require(panel.range(of: "private func emptyBlock"))
        #expect(String(panel[block.lowerBound...].prefix(800)).contains(".lineLimit(1)"))
    }

    /// Guards a head that counts eight meetings over six drawn rows as if the list were whole.
    @Test("A section cut by the panel's height takes the plus")
    func sectionsCutByHeight() {
        // One head of 27 and six of eight rows of 36.
        #expect(GlobalSearchPanelLayout.sectionsCut(sections: [8], shownRows: 27 + 6 * 36) == [true])
        #expect(GlobalSearchPanelLayout.sectionsCut(sections: [8], shownRows: nil) == [false])
        // The cut goes through the second section alone: the first is whole, the third not drawn.
        let shown: CGFloat = 27 + 3 * 36 + 27 + 2 * 36
        #expect(GlobalSearchPanelLayout.sectionsCut(sections: [3, 5, 4], shownRows: shown) == [false, true, false])
        #expect(GlobalSearchRowLogic.sectionTitle(kind: .meeting, count: 8, hasMore: true) == "Meetings · 8+")
    }

    /// Guards Back to results and Copy text that are only as high as their words.
    @Test("The preview's two buttons stand at the regular height")
    func previewButtonsAreRegular() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("sources/native-app/global-search-panel.swift")
        let panel = try String(contentsOf: file, encoding: .utf8)
        let preview = try #require(panel.range(of: "private func previewView"))
        #expect(String(panel[preview.lowerBound...].prefix(900)).contains(".transcriber(.quiet, size: .regular)"))
    }

    /// Guards a preview that opens plain text while the rows behind it mark the searched word.
    @Test("The preview marks the searched words in the opened text")
    func previewMarksSearchedWords() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("sources/native-app/global-search-panel.swift")
        let panel = try String(contentsOf: file, encoding: .utf8)
        let preview = try #require(panel.range(of: "private func previewView"))
        let body = String(panel[preview.lowerBound...].prefix(1_900))
        #expect(body.contains("TranscriberSearchHighlight(text, terms: TranscriberSearchHighlightLogic.terms(in: request.text)"))
        #expect(body.contains(".textSelection(.enabled)"))
    }

    /// Guards one kind alone on a second row, and a sentence that says everything once a kind is chosen.
    @Test("The start names the chosen kind and stands in rows of four and three")
    func startFollowsTheKind() {
        #expect(GlobalSearchRowLogic.startRows.map(\.count) == [4, 3])
        #expect(GlobalSearchRowLogic.startRows.flatMap { $0 } == GlobalSearchRowLogic.startScopes)
        #expect(GlobalSearchRowLogic.preSearchMessage(for: .all) == GlobalSearchRowLogic.preSearchMessage)
        #expect(GlobalSearchRowLogic.preSearchMessage(for: .kind(.meeting)) == "Search meetings, or start with")
        #expect(GlobalSearchRowLogic.preSearchMessage(for: .kind(.quill)) == "Search Quill, or start with")
        #expect(GlobalSearchScope.kind(.chat).label == "Chats")
        #expect(GlobalSearchRowLogic.countLine(count: 0, showsPeopleList: false, hasPerson: false, hasMore: false,
                                               hasCompleted: false, scope: .kind(.meeting)) == "All meetings")
    }

    /// Guards sections cut at 100 rows that read as complete, and a foot that counts rows of an
    /// earlier query or none after an error.
    @Test("Counts say when the list was cut and stay away while they are not true")
    func countsAreTrue() {
        #expect(GlobalSearchRowLogic.isCut(count: 100, hasPerson: false, hasMore: false))
        #expect(!GlobalSearchRowLogic.isCut(count: 99, hasPerson: false, hasMore: false))
        #expect(!GlobalSearchRowLogic.isCut(count: 100, hasPerson: true, hasMore: false))
        #expect(GlobalSearchRowLogic.isCut(count: 100, hasPerson: true, hasMore: true))
        #expect(GlobalSearchRowLogic.countLine(count: 7, showsPeopleList: false, hasPerson: false, hasMore: false,
                                               isSettled: false) == "Search")
    }

    @Test("An untitled result shows its kind")
    func untitledResult() {
        let row = GlobalSearchRowLogic.row(for: SearchFixture.result(.meeting, title: "", media: true),
                                           locale: SearchFixture.gb, timeZone: SearchFixture.utc)
        #expect(row.title == "Meetings")
        #expect(row.icon == .symbol("waveform"))
        #expect(GlobalSearchScope.kind(.meeting).symbol == "person.wave.2")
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
        #expect(GlobalSearchRowLogic.noMatchMessage(query: " zeppelin ") == "No matches for “zeppelin”")
        #expect(GlobalSearchRowLogic.noMatchMessage(query: "") == "No matches")
        #expect(GlobalSearchRowLogic.preSearchMessage == "Search everything, or start with")
        // Every kind and People can be started with a click. All is what the field already does.
        #expect(GlobalSearchRowLogic.startScopes == GlobalSearchScope.options.filter { $0 != .all })
        #expect(GlobalSearchRowLogic.startScopes.contains(.people))
        #expect(GlobalSearchActionLogic.filtersTitle == "Search filters")
        #expect(GlobalSearchActionLogic.hasActiveFilters(.init(scope: .all, period: .all, appFilter: "")) == false)
        #expect(GlobalSearchActionLogic.hasActiveFilters(.init(scope: .all, period: .week, appFilter: "")) == true)
    }

    @Test("Results group by kind in a fixed order, meetings and dictations first, keeping their order inside")
    func groupedByKind() {
        let results = [
            SearchFixture.result(.dictation, title: "D1"),
            SearchFixture.result(.meeting, title: "M1"),
            SearchFixture.result(.meeting, title: "M2"),
            SearchFixture.result(.chat, title: "C1"),
            SearchFixture.result(.dictation, title: "D2"),
        ]
        #expect(GlobalSearchRowLogic.groupedByKind(results).map(\.title) == ["M1", "M2", "D1", "D2", "C1"])
        #expect(GlobalSearchRowLogic.sections(results).map(\.kind) == [.meeting, .dictation, .chat])
        #expect(GlobalSearchRowLogic.sections([]).isEmpty)
        let chatFirst = [SearchFixture.result(.chat, title: "C1"), SearchFixture.result(.quill, title: "Q1")]
        #expect(GlobalSearchRowLogic.sections(chatFirst).map(\.kind) == [.quill, .chat])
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
        // The action leads to meetings, so it wears the Meetings glyph and not one of people.
        #expect(people.first?.symbol == GlobalSearchScope.kind(.meeting).symbol)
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
        let other = TranscriberShortcut("e", .command)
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
        let cap = TranscriberActionPanelLogic.listHeight(
            maximumHeight: 184, showsFilterField: true, hasBackRow: false,
            hasPreview: false, footerReserved: 0)
        #expect(cap == 149)
        #expect(cap < TranscriberListMetrics.actionPanelScrollCap)
        let withFooter = TranscriberActionPanelLogic.listHeight(
            maximumHeight: 184, showsFilterField: true, hasBackRow: true,
            hasPreview: false, footerReserved: TranscriberListMetrics.actionPanelFooterHeight + 1)
        #expect(withFooter < cap && withFooter >= TranscriberListMetrics.minimumActionPanelListHeight)
        // Without a bound the shared scroll cap is unchanged for every existing caller.
        #expect(TranscriberActionPanelLogic.listHeight(
            maximumHeight: nil, showsFilterField: true, hasBackRow: false,
            hasPreview: false, footerReserved: 0) == TranscriberListMetrics.actionPanelScrollCap)
    }

    @Test("Arrows and Return stay with the search field, and a suspended monitor stands aside")
    func focusRules() {
        #expect(GlobalSearchFocusLogic.routesListKey(fieldFocused: true, composing: false))
        #expect(!GlobalSearchFocusLogic.routesListKey(fieldFocused: true, composing: true))
        #expect(!GlobalSearchFocusLogic.routesListKey(fieldFocused: false, composing: false))
        #expect(TranscriberKeyMonitor.isActive(true, suspended: false))
        #expect(!TranscriberKeyMonitor.isActive(true, suspended: true))
        #expect(!TranscriberKeyMonitor.isActive(false, suspended: false))
    }
}
