// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the global search panel: the scope menu beside the search field, what one
// result row shows, which actions the panel lists and the keys the panel answers itself.
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. SHORTCUTS
enum GlobalSearchShortcuts {
    /// Return opens the selected result, or the meetings of the selected person.
    static let primary = TranscriberShortcut.returnKey
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the panel answers itself. None may belong to a menu item.
    static let listShortcuts: [TranscriberShortcut] = [actions]
}

// MARK: - 3. SCOPE
/// What the search covers: everything, one kind of result, or the People directory. The scope
/// menu beside the search field lists them in the order the chips once did.
enum GlobalSearchScope: Hashable {
    case all
    case kind(GlobalSearchKind)
    case people

    /// All first, then every kind, with People right after Meetings.
    static var options: [GlobalSearchScope] {
        var options: [GlobalSearchScope] = [.all]
        for kind in GlobalSearchKind.allCases {
            options.append(.kind(kind))
            if kind == .meeting { options.append(.people) }
        }
        return options
    }

    init(_ request: GlobalSearchRequest) {
        if request.showsPeople {
            self = .people
        } else if let kind = request.kind {
            self = .kind(kind)
        } else {
            self = .all
        }
    }

    var label: String {
        switch self {
        case .all: return "All"
        case .kind(let kind): return kind.searchLabel
        case .people: return "People"
        }
    }

    /// The kind inside a sentence. Quill and Cotypist are names and keep their capital.
    var sentenceName: String {
        switch self {
        case .all: return "everything"
        case .kind(.quill), .kind(.cotypist): return label
        case .kind, .people: return label.lowercased()
        }
    }

    var symbol: String {
        switch self {
        case .all: return "square.grid.2x2"
        case .kind(let kind): return kind.listSymbol
        case .people: return "person.crop.circle"
        }
    }

    /// The request with this scope chosen. A chosen person is dropped, and People also clears the
    /// app filter it does not use, as the chips did.
    func applied(to request: GlobalSearchRequest) -> GlobalSearchRequest {
        var request = request
        request.person = nil
        switch self {
        case .all:
            request.showsPeople = false
            request.kind = nil
        case .kind(let kind):
            request.showsPeople = false
            request.kind = kind
        case .people:
            request.showsPeople = true
            request.kind = .meeting
            request.app = ""
        }
        return request
    }
}

// MARK: - 3b. SORT
/// The order of the results within each kind section. Date is the search's own order, newest
/// first after the title matches; Matches puts the items that mention the words most on top.
enum GlobalSearchSort: String, CaseIterable, Hashable {
    case date = "Date"
    case matches = "Matches"

    var symbol: String {
        switch self {
        case .date: return "calendar"
        case .matches: return "number"
        }
    }

    /// The scope trigger names both current choices, the kind and the sort, so the order is
    /// visible before anyone opens the trigger.
    static func chipTitle(scope: String, sort: GlobalSearchSort) -> String {
        scope + " · By " + sort.rawValue.lowercased()
    }
}

// MARK: - 4. ROWS
/// One result as one line: the kind icon, the title, the excerpt as the subtitle and the app,
/// a text-only mark and the date on the right.
struct GlobalSearchRow: Equatable {
    let id: String
    let icon: TranscriberListIcon
    let title: String
    let subtitle: String
    let accessories: [TranscriberListAccessory]
}

enum GlobalSearchRowLogic {
    static func row(
        for result: GlobalSearchResult,
        now: Date = Date(),
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> GlobalSearchRow {
        var accessories: [TranscriberListAccessory] = []
        if !result.appName.isEmpty { accessories.append(.text(result.appName)) }
        if let count = TranscriberMatchCount.accessory(result.matchCount) { accessories.append(count) }
        accessories.append(.column(shortDate(result.date, now: now, locale: locale, timeZone: timeZone)))
        let title = result.title.isEmpty ? result.kind.searchLabel : result.title
        return GlobalSearchRow(
            id: result.id,
            icon: .symbol(result.kind.rowSymbol),
            title: title,
            subtitle: subtitle(excerpt: result.excerpt, title: title,
                               titleIsText: result.kind == .dictation || result.kind == .command),
            accessories: accessories
        )
    }

    /// A result's date as Raycast's list accessory: day and short month, "9 Oct", with the year
    /// only for a date outside the current year.
    static func shortDate(_ date: Date, now: Date = Date(), locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var style = Date.FormatStyle().day().month(.abbreviated)
        if calendar.component(.year, from: date) != calendar.component(.year, from: now) { style = style.year() }
        style.locale = locale
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// The flattened excerpt without the title it repeats: nothing when the excerpt is the title,
    /// stands inside it or is mostly the title again, only what follows when it begins with the
    /// whole title. Ellipses of a cut excerpt or title do not count in the comparison.
    /// `titleIsText` marks a result whose title is the first words of its own text, such as a
    /// dictation, so an excerpt that opens where the title ends repeats it too.
    static func subtitle(excerpt: String, title: String, titleIsText: Bool = false) -> String {
        let flat = flattened(excerpt)
        let shown = withoutEllipses(flat), plain = withoutEllipses(flattened(title))
        guard !shown.isEmpty else { return "" }
        guard !plain.isEmpty else { return flat }
        let loose: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        if plain.range(of: shown, options: loose) != nil { return "" }
        if let range = shown.range(of: plain, options: loose) {
            let rest = shown[range.upperBound...]
            if range.lowerBound == shown.startIndex, let next = rest.first, !next.isLetter, !next.isNumber {
                return rest.trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
            }
            // A title that is most of the excerpt is repeated by it. A title a longer sentence only
            // mentions is not.
            return plain.count * 2 >= shown.count ? "" : flat
        }
        return titleIsText && opensOnEnd(of: plain, shown) ? "" : flat
    }

    /// The shortest run of shared words that counts as the title's end said again.
    static let shortestRepeat = 12

    private static func flattened(_ text: String) -> String {
        text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
    }

    private static func withoutEllipses(_ text: String) -> String {
        var text = text[...]
        while true {
            if text.hasPrefix("…") || text.hasPrefix(" ") { text = text.dropFirst() }
            else if text.hasSuffix("…") || text.hasSuffix(" ") { text = text.dropLast() }
            else if text.hasPrefix("...") { text = text.dropFirst(3) }
            else if text.hasSuffix("...") { text = text.dropLast(3) }
            else { return String(text) }
        }
    }

    /// Whether `excerpt` opens with the words `title` ends on, in a run long enough to read as the
    /// same sentence: at least half of the excerpt, from the start of a word.
    private static func opensOnEnd(of title: String, _ excerpt: String) -> Bool {
        let shortest = max(shortestRepeat, excerpt.count / 2)
        var start = title.startIndex
        while start < title.endIndex, title[start...].count >= shortest {
            if start == title.startIndex || title[title.index(before: start)].isWhitespace,
               excerpt.range(of: String(title[start...]),
                             options: [.caseInsensitive, .diacriticInsensitive, .anchored]) != nil {
                return true
            }
            start = title.index(after: start)
        }
        return false
    }

    /// A section's title with its count, such as "Meetings · 6", with a plus while more can load.
    static func sectionTitle(kind: GlobalSearchKind, count: Int, hasMore: Bool) -> String {
        "\(kind.searchLabel) · \(count)" + (hasMore ? "+" : "")
    }

    /// The most results one search without a person lists.
    static let resultLimit = 100

    /// Whether more results exist than the list holds, so every section count is a lower bound.
    static func isCut(count: Int, hasPerson: Bool, hasMore: Bool) -> Bool {
        hasMore || (!hasPerson && count >= resultLimit)
    }

    /// The bar's left side: how many rows the list holds and whether there are more. Until the
    /// first search completes the bar names what the search covers instead of announcing zero
    /// results. While the rows do not answer what is typed, and after an error, it counts nothing.
    static func countLine(count: Int, showsPeopleList: Bool, hasPerson: Bool, hasMore: Bool,
                          hasCompleted: Bool = true, scope: GlobalSearchScope = .all, isSettled: Bool = true) -> String {
        guard isSettled else { return "Search" }
        guard hasCompleted else { return scope == .all ? "All history" : "All " + scope.sentenceName }
        if hasPerson && hasMore { return "\(count) meetings · more available" }
        if !showsPeopleList && !hasPerson && count >= resultLimit { return "Top 100 results · narrow your search for more" }
        if showsPeopleList { return count == 1 ? "1 person" : "\(count) people" }
        return count == 1 ? "1 result" : "\(count) results"
    }

    /// Copy shown before a query is typed, above the kinds the search can start with.
    static let preSearchMessage = "Search everything, or start with"
    /// The field's placeholder, following the chosen kind so the words never contradict the scope.
    static func searchPlaceholder(for scope: GlobalSearchScope) -> String {
        scope == .all ? "Search all history…" : "Search \(scope.sentenceName)…"
    }
    /// The same sentence once a kind is chosen, so it never promises more than the search covers.
    static func preSearchMessage(for scope: GlobalSearchScope) -> String {
        scope == .all ? preSearchMessage : "Search \(scope.sentenceName), or start with"
    }
    /// The kinds offered before a query is typed. All is what the field already searches.
    static var startScopes: [GlobalSearchScope] { GlobalSearchScope.options.filter { $0 != .all } }
    /// The kinds in their two rows, four and three, so none stands alone on a line of its own.
    static let startRowLength = 4
    static var startRows: [[GlobalSearchScope]] {
        let scopes = startScopes
        return stride(from: 0, to: scopes.count, by: startRowLength).map {
            Array(scopes[$0..<min($0 + startRowLength, scopes.count)])
        }
    }
    /// Copy of a search that is running, and of the error and no-match states' way on.
    static let searchingMessage = "Searching…"
    static let openingMessage = "Opening…"
    static let loadingMoreTitle = "Loading more…"
    static let unavailableMessage = "No matches in what could be searched"
    static let retryTitle = "Try again"
    static let clearFiltersTitle = "Clear filters"
    static let clearSearchTitle = "Clear search"
    /// The one sentence under each empty title, saying what the button is for.
    static let noMatchDetail = "Try other words."
    static let noMatchFilteredDetail = "Clear the filters to search everything."
    static let errorDetail = "Your library is unchanged."
    static let noPeopleTitle = "No people found"
    static let noPeopleDetail = "People appear here once a meeting lists them."
    static let unavailableTitle = "Nothing found"

    /// The error as a title, without the full stop it carries as a sentence.
    static func errorTitle(_ reason: String) -> String {
        reason.hasSuffix(".") ? String(reason.dropLast()) : reason
    }

    /// Whether a kind, date or app filter narrows the search, which decides whether a no-match
    /// state offers Clear filters.
    static func hasActiveFilters(scope: GlobalSearchScope, period: GlobalSearchPeriod, app: String) -> Bool {
        if scope != .all { return true }
        if period != .all { return true }
        return !app.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The no-match sentence for a complete response, naming the words that found nothing. A list
    /// of one person's meetings has no typed words to name.
    static func noMatchMessage(query: String) -> String {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty ? "No matches" : "No matches for “\(query)”"
    }

    /// The results with each kind kept together, the kinds in the fixed section order and each
    /// kind's results in their own order, so the list reads in kind sections and the arrow keys
    /// walk it as drawn.
    static func groupedByKind(_ results: [GlobalSearchResult]) -> [GlobalSearchResult] {
        sections(results).flatMap(\.results)
    }

    /// The results grouped by kind and, within each kind, in the chosen order: the search's own
    /// date order, or the most matches first with the date order breaking ties.
    static func grouped(_ results: [GlobalSearchResult], sort: GlobalSearchSort) -> [GlobalSearchResult] {
        sections(results).flatMap { section -> [GlobalSearchResult] in
            guard sort == .matches else { return section.results }
            return section.results.enumerated().sorted { lhs, rhs in
                let left = lhs.element.matchCount ?? 0, right = rhs.element.matchCount ?? 0
                return left == right ? lhs.offset < rhs.offset : left > right
            }.map(\.element)
        }
    }

    /// A person row's gray accessory: how many meetings they are in.
    static func meetingCountLabel(_ count: Int) -> String {
        count == 1 ? "1 meeting" : "\(count) meetings"
    }

    /// The fixed order of the kind sections: meetings and dictations first, as the
    /// mockup lists them, then the other kinds in their declared order.
    static let sectionOrder: [GlobalSearchKind] = {
        let lead: [GlobalSearchKind] = [.meeting, .dictation]
        return lead + GlobalSearchKind.allCases.filter { !lead.contains($0) }
    }()

    /// One section per kind that came back, in the fixed kind order, each keeping its results'
    /// ranked order.
    static func sections(_ results: [GlobalSearchResult]) -> [(kind: GlobalSearchKind, results: [GlobalSearchResult])] {
        var byKind: [GlobalSearchKind: [GlobalSearchResult]] = [:]
        for result in results { byKind[result.kind, default: []].append(result) }
        return sectionOrder.compactMap { kind in byKind[kind].map { (kind, $0) } }
    }
}

// MARK: - 5. ACTIONS
/// One command of the panel as the action panel lists it, without what it does.
struct GlobalSearchActionItem: Equatable {
    enum ID: Equatable {
        case open, showMeetings, copyText, backToResults, backToPeople, showMore
        case scope(GlobalSearchScope)
        case period(GlobalSearchPeriod)
    }

    let id: ID
    let title: String
    let symbol: String
    var shortcut: TranscriberShortcut? = nil
    var isEnabled = true
    var mark: TranscriberActionMark = .none
}

/// Where the panel stands when the action panel opens.
struct GlobalSearchActionContext: Equatable {
    var scope: GlobalSearchScope = .all
    var period: GlobalSearchPeriod = .all
    var hasSelection = false
    var showsPeopleList = false
    var hasPerson = false
    var hasMore = false
    var isPreviewing = false
    var canCopyPreview = false
    var appFilter = ""
}

enum GlobalSearchActionLogic {
    static let scopeTitle = "Search in"
    static let periodTitle = "Date range"
    static let appFilterTitle = "Filter by app…"
    static let filtersTitle = "Search filters"

    /// Whether a narrowing filter is active, so the search offers Clear filters on no matches.
    static func hasActiveFilters(_ context: GlobalSearchActionContext) -> Bool {
        GlobalSearchRowLogic.hasActiveFilters(scope: context.scope, period: context.period, app: context.appFilter)
    }

    /// The first section: what Return does, then copy, more meetings and the ways back. A
    /// preview offers its copy first.
    static func primary(_ context: GlobalSearchActionContext) -> [GlobalSearchActionItem] {
        if context.isPreviewing {
            var items = [
                GlobalSearchActionItem(id: .copyText, title: "Copy text", symbol: "doc.on.doc",
                                       isEnabled: context.canCopyPreview),
            ]
            if context.hasMore {
                items.append(GlobalSearchActionItem(id: .showMore, title: "Show more meetings", symbol: "ellipsis"))
            }
            items.append(GlobalSearchActionItem(id: .backToResults, title: "Back to results", symbol: "chevron.left"))
            return items
        }
        var items: [GlobalSearchActionItem] = []
        if context.showsPeopleList {
            items.append(GlobalSearchActionItem(id: .showMeetings, title: "Show meetings", symbol: "person.wave.2",
                                                shortcut: GlobalSearchShortcuts.primary, isEnabled: context.hasSelection))
        } else {
            items.append(GlobalSearchActionItem(id: .open, title: "Open", symbol: "arrow.up.right.square",
                                                shortcut: GlobalSearchShortcuts.primary, isEnabled: context.hasSelection))
        }
        if context.canCopyPreview {
            items.append(GlobalSearchActionItem(id: .copyText, title: "Copy text", symbol: "doc.on.doc"))
        }
        if context.hasMore {
            items.append(GlobalSearchActionItem(id: .showMore, title: "Show more meetings", symbol: "ellipsis"))
        }
        if context.hasPerson {
            items.append(GlobalSearchActionItem(id: .backToPeople, title: "Back to people", symbol: "chevron.left"))
        }
        return items
    }

    /// The scope choices with the mark column on the current one, so the row keeps its icon.
    static func scopes(_ context: GlobalSearchActionContext) -> [GlobalSearchActionItem] {
        GlobalSearchScope.options.map { scope in
            GlobalSearchActionItem(id: .scope(scope), title: scope.label, symbol: scope.symbol,
                                   mark: scope == context.scope ? .on : .off)
        }
    }

    /// The date ranges with the mark column on the current one. The People list has none.
    static func periods(_ context: GlobalSearchActionContext) -> [GlobalSearchActionItem] {
        guard !context.showsPeopleList || context.hasPerson else { return [] }
        return GlobalSearchPeriod.allCases.map { period in
            GlobalSearchActionItem(id: .period(period), title: period.rawValue, symbol: "calendar",
                                   mark: period == context.period ? .on : .off)
        }
    }
}

// MARK: - 6. KEYS
/// Focus rules that keep typing and list movement apart: the list answers arrows and Return only
/// while the search field holds the caret and no input method is composing text.
enum GlobalSearchFocusLogic {
    static func routesListKey(fieldFocused: Bool, composing: Bool) -> Bool {
        fieldFocused && !composing
    }
}

enum GlobalSearchKeyLogic {
    enum Outcome: Equatable {
        /// Left to the search field.
        case passThrough
        /// Move the selection by one row.
        case move(Int)
        /// Open the selected result.
        case open
        /// Empty a typed query, or close the panel when the field is empty.
        case escape
        case toggleActions
        case itemMenu
        case action(TranscriberShortcut)
    }

    /// What a key does while the action panel is closed. The panel's field is the shared search
    /// field, so the panel moves, opens and closes from its key monitor, and leaves every key to
    /// an input method that is still composing.
    static func outcome(for command: TranscriberListCommand) -> Outcome {
        switch command {
        case .moveUp: return .move(-1)
        case .moveDown: return .move(1)
        case .activate: return .open
        case .escape: return .escape
        case .itemMenu: return .itemMenu
        case .shortcut(let shortcut):
            return shortcut == GlobalSearchShortcuts.actions ? .toggleActions : .action(shortcut)
        }
    }
}

// MARK: - 6b. TRANSITION
/// How the panel comes and goes: an opacity fade only, no slide and no scale, quick enough to
/// read as instant, and no animation at all with Reduce Motion on.
enum GlobalSearchTransition {
    static let duration: TimeInterval = TranscriberMotion.navigationDuration

    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: duration)
    }

    static var transition: AnyTransition { .opacity }

    /// The dimmed window behind the panel, as the approved mockup draws it: black at 60 percent.
    static let scrimOpacity: Double = 0.6
    /// The panel's distance from the top of the window and from its sides and its corner radius. Its
    /// shadow is the spotlight elevation.
    static let topInset: CGFloat = 70
    static let sideInset: CGFloat = 24
    static let cornerRadius: CGFloat = 14
}

// MARK: - 6. PANEL SIZE
/// A cut list in unzoomed points: the whole rows it shows and the panel that holds them over the
/// More below line.
struct GlobalSearchListFit: Equatable {
    let rows: CGFloat
    let panel: CGFloat
}

/// The panel's size in unzoomed points: Raycast's 620 point floating window, as tall as what it
/// lists. The search line, the action bar, the section headers and the 36 point rows add up, from
/// three rows' room at the least to the 580 point cap.
enum GlobalSearchPanelLayout {
    static let width: CGFloat = 620
    static let maximumHeight: CGFloat = 580
    static let searchLineHeight: CGFloat = 48
    static let actionBarHeight: CGFloat = 38
    static let sectionHeaderHeight: CGFloat = 27
    static let listBottomPadding: CGFloat = 8
    static let showMoreHeight: CGFloat = 44
    /// The room over the first person, in a list without section titles.
    static let peopleListTopPadding: CGFloat = 6
    /// The app filter row and a line that says something is unavailable.
    static let filterRowHeight: CGFloat = 44
    static let messageRowHeight: CGFloat = 44
    static let minimumRows = 3
    /// How long a search may run before the word Searching shimmers, so a quick answer never
    /// flashes it.
    static let shimmerDelay: Duration = .milliseconds(300)

    static var minimumHeight: CGFloat {
        searchLineHeight + actionBarHeight + sectionHeaderHeight
            + CGFloat(minimumRows) * TranscriberListMetrics.rowHeight + listBottomPadding
    }

    /// The list area of an empty, no match or error block: that of the shortest list, so these
    /// states and the start stand in a panel of one height.
    static var emptyStateHeight: CGFloat { minimumHeight - searchLineHeight - actionBarHeight }

    /// Room between the search line and the top of an open action panel, and between the
    /// panel and the action bar.
    static let actionPanelTopGap: CGFloat = 7
    static let actionPanelBottomGap: CGFloat = 6

    /// The root action panel's height estimate before its first layout measure, so the sheet grows
    /// to its 283 point open state instead of clamping the panel on the first frame.
    static let rootActionPanelHeight: CGFloat = 184

    /// The panel with its list area set to the empty, no match or error block.
    static func emptyHeight(extraLines: CGFloat = 0) -> CGFloat {
        min(maximumHeight, searchLineHeight + actionBarHeight + extraLines + emptyStateHeight)
    }

    /// The bottom edge of every row from the top of a list: the results in sections of these
    /// sizes, each under its title, or `people` in one run under the top padding.
    static func rowEdges(sections: [Int] = [], people: Int = 0) -> [CGFloat] {
        var y: CGFloat = people > 0 ? peopleListTopPadding : 0
        var edges: [CGFloat] = []
        for rows in sections {
            y += sectionHeaderHeight
            for _ in 0..<rows {
                y += TranscriberListMetrics.rowHeight
                edges.append(y)
            }
        }
        for _ in 0..<people {
            y += TranscriberListMetrics.rowHeight
            edges.append(y)
        }
        return edges
    }

    /// How a list longer than a panel of `panel` points is cut: on the last whole row that leaves
    /// room for the More below line, with the panel drawn exactly that high. `chrome` is what the
    /// panel holds beside the list and `trailing` what the list holds under its last row. Nil
    /// when every row shows.
    static func listFit(panel: CGFloat, chrome: CGFloat, edges: [CGFloat], trailing: CGFloat = 0) -> GlobalSearchListFit? {
        let room = panel - chrome
        // Half a point of slack, so a height that was scaled and divided again is not a cut.
        guard let last = edges.last, last + trailing > room + 0.5,
              let rows = edges.last(where: { $0 <= room - TranscriberListMetrics.actionPanelMoreHeight }) else { return nil }
        return GlobalSearchListFit(rows: rows, panel: chrome + rows + TranscriberListMetrics.actionPanelMoreHeight)
    }

    /// Which sections, of these row counts, a cut after `shownRows` points goes through: their
    /// head is drawn over fewer rows than it counts. A section wholly under the cut shows no head
    /// at rest and all its rows once scrolled to, so it is not one of them.
    static func sectionsCut(sections: [Int], shownRows: CGFloat?) -> [Bool] {
        var y: CGFloat = 0
        return sections.map { rows in
            y += sectionHeaderHeight
            let first = y
            y += CGFloat(rows) * TranscriberListMetrics.rowHeight
            guard let shownRows else { return false }
            return shownRows > first && shownRows < y - 0.5
        }
    }

    /// The height with an action panel of `panelHeight` open above the bar: the fitted height
    /// when the panel already fits, otherwise just enough, never past the cap.
    static func height(withActionPanel panelHeight: CGFloat, over fitted: CGFloat) -> CGFloat {
        let needed = searchLineHeight + actionPanelTopGap + panelHeight + actionPanelBottomGap + actionBarHeight
        return min(maximumHeight, max(fitted, needed))
    }

    /// The most height an open action panel may take between the search line and the action bar
    /// at a given panel height, so its lower edge, filter row and footer stay visible.
    static func actionPanelMaximumHeight(panelHeight: CGFloat) -> CGFloat {
        max(120, panelHeight - searchLineHeight - actionPanelTopGap - actionBarHeight - actionPanelBottomGap)
    }

    /// The drawn height of the panel. Over the window it never grows past the room it has, so its
    /// last row and its foot stay inside. Over a bare screen it keeps its height at 100 percent.
    static func drawnHeight(content: CGFloat, zoom: CGFloat, available: CGFloat, inWindow: Bool) -> CGFloat {
        min(content * zoom, inWindow ? max(0, available) : max(content, available))
    }

    /// `fillsCap` is for content with no row count to fit, such as a preview, which takes the full
    /// height.
    static func height(sections: Int, rows: Int, hasMore: Bool = false, extraLines: CGFloat = 0, fillsCap: Bool = false) -> CGFloat {
        if fillsCap { return maximumHeight }
        let list = CGFloat(sections) * sectionHeaderHeight + CGFloat(rows) * TranscriberListMetrics.rowHeight
            + listBottomPadding + (hasMore ? showMoreHeight : 0)
        return min(maximumHeight, max(minimumHeight, searchLineHeight + actionBarHeight + extraLines + list))
    }
}
