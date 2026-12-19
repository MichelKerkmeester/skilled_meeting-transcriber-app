// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the global search panel: the scope menu beside the search field, what one
// result row shows, which actions the panel lists and the keys the panel answers itself.
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. SHORTCUTS
enum GlobalSearchShortcuts {
    /// Return opens the selected result, or the meetings of the selected person.
    static let primary = MuesliShortcut.returnKey
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the panel answers itself. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [actions]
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
    let icon: MuesliListIcon
    let title: String
    let subtitle: String
    let accessories: [MuesliListAccessory]
}

enum GlobalSearchRowLogic {
    static func row(
        for result: GlobalSearchResult,
        now: Date = Date(),
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> GlobalSearchRow {
        var accessories: [MuesliListAccessory] = []
        if !result.appName.isEmpty { accessories.append(.text(result.appName)) }
        if result.kind == .screenHistory && !result.mediaAvailable { accessories.append(.tag("Text only", .neutral)) }
        if let count = MuesliMatchCount.accessory(result.matchCount) { accessories.append(count) }
        accessories.append(.column(shortDate(result.date, now: now, locale: locale, timeZone: timeZone)))
        let title = result.title.isEmpty ? result.kind.searchLabel : result.title
        return GlobalSearchRow(
            id: result.id,
            icon: .symbol(result.kind.listSymbol),
            title: title,
            subtitle: subtitle(excerpt: result.excerpt, title: title),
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

    /// The flattened excerpt without the title it repeats: nothing when the excerpt is the title
    /// or already shown inside it, only what follows when it begins with the whole title.
    static func subtitle(excerpt: String, title: String) -> String {
        let flat = excerpt.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        let plainTitle = title.trimmingCharacters(in: .whitespaces)
        guard !plainTitle.isEmpty else { return flat }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive, .anchored]
        if plainTitle.range(of: flat, options: [.caseInsensitive, .diacriticInsensitive]) != nil { return "" }
        if let range = flat.range(of: plainTitle, options: options) {
            return flat[range.upperBound...].trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
        }
        return flat
    }

    /// The bar's left side: how many rows the list holds and whether there are more. Until the
    /// first search completes the bar names the library instead of announcing zero results.
    static func countLine(count: Int, showsPeopleList: Bool, hasPerson: Bool, hasMore: Bool,
                          hasCompleted: Bool = true) -> String {
        guard hasCompleted else { return "All history" }
        if hasPerson && hasMore { return "\(count) meetings · more available" }
        if !showsPeopleList && !hasPerson && count == 100 { return "Top 100 results · narrow your search for more" }
        if showsPeopleList { return count == 1 ? "1 person" : "\(count) people" }
        return count == 1 ? "1 result" : "\(count) results"
    }

    /// Copy shown before a query is typed, teaching that People can be browsed without one.
    static let preSearchMessage = "Search your words, meetings, chats and screen history, or choose People to browse people without typing."
    /// Copy shown when a complete search returned nothing and no filter narrows it.
    static let noMatchUnfilteredMessage = "No matches. Try a shorter word."
    /// Copy shown when a complete search returned nothing while a filter narrows it.
    static let noMatchFilteredMessage = "No matches with these filters."
    static let clearFiltersTitle = "Clear filters"

    /// Whether a kind, date or app filter narrows the search, which decides whether a no-match
    /// state offers Clear filters.
    static func hasActiveFilters(scope: GlobalSearchScope, period: GlobalSearchPeriod, app: String) -> Bool {
        if scope != .all { return true }
        if period != .all { return true }
        return !app.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The no-match sentence for a complete response: a shorter term when nothing narrows the
    /// search, and the filter notice when something does.
    static func noMatchMessage(hasFilters: Bool) -> String {
        hasFilters ? noMatchFilteredMessage : noMatchUnfilteredMessage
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

    /// The fixed order of the kind sections: meetings, dictations and recaps first, as the
    /// mockup lists them, then the other kinds in their declared order.
    static let sectionOrder: [GlobalSearchKind] = {
        let lead: [GlobalSearchKind] = [.meeting, .dictation, .recap]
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
    var shortcut: MuesliShortcut? = nil
    var isEnabled = true
    var mark: MuesliActionMark = .none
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
            items.append(GlobalSearchActionItem(id: .showMeetings, title: "Show meetings", symbol: "person.2",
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

    /// The background screens leave keys to the floating panel, so only the foreground panel
    /// receives Command-K while the overlay is open.
    static func backgroundMonitorsActive(panelPresented: Bool) -> Bool {
        !panelPresented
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
        case action(MuesliShortcut)
    }

    /// What a key does while the action panel is closed. The panel's field is the shared search
    /// field, so the panel moves, opens and closes from its key monitor, and leaves every key to
    /// an input method that is still composing.
    static func outcome(for command: MuesliListCommand) -> Outcome {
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
    static let duration: TimeInterval = 0.14

    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: duration)
    }

    static var transition: AnyTransition { .opacity }

    /// The dimmed window behind the panel, as the approved mockup draws it: black at 60 percent.
    static let scrimOpacity: Double = 0.6
    /// The panel's distance from the top of the window and from its sides, its corner radius and
    /// its shadow, the mockup's 30 point drop with an 80 point blur in black at 90 percent.
    static let topInset: CGFloat = 70
    static let sideInset: CGFloat = 24
    static let cornerRadius: CGFloat = 14
    static let shadowRadius: CGFloat = 40
    static let shadowOffset: CGFloat = 30
    static let shadowOpacity: Double = 0.9
}

// MARK: - 6. PANEL SIZE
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
    static let minimumRows = 3

    static var minimumHeight: CGFloat {
        searchLineHeight + actionBarHeight + sectionHeaderHeight
            + CGFloat(minimumRows) * MuesliListMetrics.rowHeight + listBottomPadding
    }

    /// Room between the search line and the top of an open action panel, and between the
    /// panel and the action bar.
    static let actionPanelTopGap: CGFloat = 7
    static let actionPanelBottomGap: CGFloat = 6

    /// The root action panel's height estimate before its first layout measure, so the sheet grows
    /// to its 283 point open state instead of clamping the panel on the first frame.
    static let rootActionPanelHeight: CGFloat = 184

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

    /// `fillsCap` is for content with no row count to fit, such as a preview, an error or the
    /// people list, which takes the full height.
    static func height(sections: Int, rows: Int, hasMore: Bool = false, extraLines: CGFloat = 0, fillsCap: Bool = false) -> CGFloat {
        if fillsCap { return maximumHeight }
        let list = CGFloat(sections) * sectionHeaderHeight + CGFloat(rows) * MuesliListMetrics.rowHeight
            + listBottomPadding + (hasMore ? showMoreHeight : 0)
        return min(maximumHeight, max(minimumHeight, searchLineHeight + actionBarHeight + extraLines + list))
    }
}
