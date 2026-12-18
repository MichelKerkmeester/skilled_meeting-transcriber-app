// ───────────────────────────────────────────────────────────────
// MODULE: Meetings View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import MuesliCore

enum MeetingBrowserFilter: Hashable {
    case all, last2Days, lastWeek, last2Weeks, lastMonth, last3Months

    var label: String {
        switch self {
        case .all: return "All time"
        case .last2Days: return "Last 2 days"
        case .lastWeek: return "Last week"
        case .last2Weeks: return "Last 2 weeks"
        case .lastMonth: return "Last month"
        case .last3Months: return "Last 3 months"
        }
    }
}

enum MeetingBrowserSort: Hashable {
    case newestFirst
    case oldestFirst

    var label: String {
        switch self {
        case .newestFirst: return "Newest first"
        case .oldestFirst: return "Oldest first"
        }
    }
}

struct MeetingBrowserPresentation {
    let meetings: [MeetingRecord]
    let meetingIDsWithFollowUps: Set<Int64>
}

struct MeetingDayGroup: Identifiable, Equatable {
    let id: Date
    let header: String
    let meetings: [MeetingRecord]

    // MeetingRecord carries no Equatable conformance, so the meeting ids are compared.
    // They are the part of the row list a redraw can meaningfully observe.
    static func == (lhs: MeetingDayGroup, rhs: MeetingDayGroup) -> Bool {
        lhs.id == rhs.id
            && lhs.header == rhs.header
            && lhs.meetings.map(\.id) == rhs.meetings.map(\.id)
    }
}

enum MeetingBrowserLogic {

    enum MeetingsEmptyStateAction: Equatable {
        case clearFilters
        case quickNote
        case importAudio
    }

    static func availableFilters(
        for meetings: [MeetingRecord],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [MeetingBrowserFilter] {
        var filters: [MeetingBrowserFilter] = [.all]
        let oldestDate = meetings.compactMap { parseDate($0.startTime) }.min()

        guard let oldest = oldestDate else { return filters }
        let daysSinceOldest = calendar.dateComponents([.day], from: oldest, to: now).day ?? 0

        if daysSinceOldest >= 1 { filters.append(.last2Days) }
        if daysSinceOldest >= 3 { filters.append(.lastWeek) }
        if daysSinceOldest >= 8 { filters.append(.last2Weeks) }
        if daysSinceOldest >= 15 { filters.append(.lastMonth) }
        if daysSinceOldest >= 31 { filters.append(.last3Months) }

        return filters
    }

    static func filteredMeetings(
        from meetings: [MeetingRecord],
        filter: MeetingBrowserFilter,
        sort: MeetingBrowserSort,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [MeetingRecord] {
        presentation(
            from: meetings,
            filter: filter,
            sort: sort,
            now: now,
            calendar: calendar
        ).meetings
    }

    static func presentation(
        from meetings: [MeetingRecord],
        filter: MeetingBrowserFilter,
        sort: MeetingBrowserSort,
        titleQuery: String = "",
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> MeetingBrowserPresentation {
        let threshold = threshold(for: filter, now: now, calendar: calendar)
        let normalizedTitleQuery = titleQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        var meetingIDsWithFollowUps = Set<Int64>()
        var filtered: [MeetingRecord] = []

        for meeting in meetings {
            if let followUpToID = meeting.followUpToID {
                meetingIDsWithFollowUps.insert(followUpToID)
            }
            if isAfterThreshold(meeting, threshold: threshold),
               matchesTitleQuery(meeting, query: normalizedTitleQuery) {
                filtered.append(meeting)
            }
        }

        // Parse each start time once. Parsing inside the comparator costs
        // O(n log n) ISO8601 parses, which is seconds of CPU for a few hundred rows.
        let dated = filtered.map { ($0, parseDate($0.startTime) ?? Date.distantPast) }
        let sorted = dated.sorted { lhs, rhs in
            switch sort {
            case .newestFirst:
                return lhs.1 > rhs.1
            case .oldestFirst:
                return lhs.1 < rhs.1
            }
        }.map(\.0)

        return MeetingBrowserPresentation(
            meetings: sorted,
            meetingIDsWithFollowUps: meetingIDsWithFollowUps
        )
    }

    /// A filter that hides every meeting is an invitation to undo it, while a scope
    /// that truly holds no meetings is an invitation to create one.
    static func emptyStateActions(hasFilters: Bool) -> [MeetingsEmptyStateAction] {
        hasFilters ? [.clearFilters] : [.quickNote, .importAudio]
    }

    /// The wait until an upcoming event starts, rounded up to the next minute so a
    /// running countdown never reads zero while the meeting is still ahead. Nil keeps
    /// the row quiet for events too far out to count down and for events already over.
    static func timeUntilLabel(start: Date, end: Date, now: Date) -> String? {
        if now >= end { return nil }
        if start <= now { return "now" }

        let minutes = Int((start.timeIntervalSince(now) / 60).rounded(.up))
        if minutes < 60 { return "in \(minutes) min" }
        if minutes > 720 { return nil }

        let hours = minutes / 60
        let remainder = minutes % 60
        return remainder == 0 ? "in \(hours) h" : "in \(hours) h \(remainder) min"
    }

    static func dayGroups(
        _ meetings: [MeetingRecord],
        now: Date,
        calendar: Calendar
    ) -> [MeetingDayGroup] {
        var groups: [MeetingDayGroup] = []
        var currentStart: Date?
        var currentMeetings: [MeetingRecord] = []

        func appendCurrentGroup() {
            guard let currentStart else { return }
            groups.append(MeetingDayGroup(
                id: currentStart,
                header: dayHeader(for: currentStart, now: now, calendar: calendar),
                meetings: currentMeetings
            ))
        }

        for meeting in meetings {
            // An unparseable start time still needs a home; distantPast comes after
            // every real day and keeps the input order the caller already chose.
            let date = parseDate(meeting.startTime) ?? Date.distantPast
            let start = calendar.startOfDay(for: date)
            if start != currentStart {
                appendCurrentGroup()
                currentStart = start
                currentMeetings = []
            }
            currentMeetings.append(meeting)
        }
        appendCurrentGroup()

        return groups
    }

    private static func dayHeader(for day: Date, now: Date, calendar: Calendar) -> String {
        if let relative = relativeDay(for: day, now: now, calendar: calendar) { return relative }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    /// "Today" or "Yesterday" for a date on either day, else nil. The day headers and the rows
    /// that stand without one share it, so both say the same thing about the same day.
    static func relativeDay(for date: Date, now: Date, calendar: Calendar) -> String? {
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "Yesterday"
        }
        return nil
    }

    private static func matchesTitleQuery(_ meeting: MeetingRecord, query: String) -> Bool {
        guard !query.isEmpty else { return true }
        return meeting.title.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }

    private static func threshold(
        for filter: MeetingBrowserFilter,
        now: Date,
        calendar: Calendar
    ) -> Date? {
        switch filter {
        case .all:
            return nil
        case .last2Days:
            return calendar.date(byAdding: .day, value: -2, to: now)
        case .lastWeek:
            return calendar.date(byAdding: .day, value: -7, to: now)
        case .last2Weeks:
            return calendar.date(byAdding: .day, value: -14, to: now)
        case .lastMonth:
            return calendar.date(byAdding: .month, value: -1, to: now)
        case .last3Months:
            return calendar.date(byAdding: .month, value: -3, to: now)
        }
    }

    private static func isAfterThreshold(_ meeting: MeetingRecord, threshold: Date?) -> Bool {
        guard let threshold else { return true }
        guard let date = parseDate(meeting.startTime) else { return false }
        return date >= threshold
    }

    // Start times repeat on every render of the list, the timeline and the filter
    // menu, and each uncached parse is an ICU call. Only strings with an explicit
    // UTC offset are cached: a local-time string means a different instant when the
    // system time zone changes. Failed parses are not cached.
    private static let parsedDates = NSCache<NSString, NSDate>()
    private static let localParserLock = NSLock()

    static func parseDate(_ raw: String) -> Date? {
        let key = raw as NSString
        if let cached = parsedDates.object(forKey: key) { return cached as Date }
        if let parsed = isoParsers.lazy.compactMap({ $0.date(from: raw) }).first {
            parsedDates.setObject(parsed as NSDate, forKey: key)
            return parsed
        }
        // Local timestamps follow the current zone; refresh and parse atomically
        // because background exports share these formatters with the meeting list.
        localParserLock.lock()
        defer { localParserLock.unlock() }
        let timeZone = TimeZone.current
        for parser in localParsers {
            if parser.timeZone != timeZone { parser.timeZone = timeZone }
            if let parsed = parser.date(from: raw) { return parsed }
        }
        return nil
    }

    static func formatStartTime(
        _ raw: String,
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> String {
        guard let date = parseDate(raw) else {
            return formatStartTimeFallback(raw)
        }
        return startTimeFormatter(locale: locale, timeZone: timeZone).string(from: date)
    }

    // DateFormatter construction loads ICU symbol tables, which dominated list
    // rendering when every row built its own. One formatter per locale and zone.
    private static let startTimeFormatterLock = NSLock()
    nonisolated(unsafe) private static var startTimeFormatters: [String: DateFormatter] = [:]

    // The 12/24-hour preference can change without changing the locale identifier,
    // so the identifier key alone would keep serving a stale clock format.
    private static let localeChangeObserver: NSObjectProtocol = NotificationCenter.default.addObserver(
        forName: NSLocale.currentLocaleDidChangeNotification,
        object: nil,
        queue: nil
    ) { _ in
        startTimeFormatterLock.lock()
        startTimeFormatters.removeAll()
        startTimeFormatterLock.unlock()
    }

    private static func startTimeFormatter(locale: Locale, timeZone: TimeZone) -> DateFormatter {
        _ = localeChangeObserver
        let key = "\(locale.identifier)|\(timeZone.identifier)"
        startTimeFormatterLock.lock()
        defer { startTimeFormatterLock.unlock() }
        if let cached = startTimeFormatters[key] { return cached }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        startTimeFormatters[key] = formatter
        return formatter
    }

    private static func formatStartTimeFallback(_ raw: String) -> String {
        let clean = raw.replacingOccurrences(of: "T", with: " ")
        if clean.count > 16 {
            return String(clean.prefix(16))
        }
        return clean
    }

    private static let isoParsers: [ISO8601DateFormatter] = {
        let iso1 = ISO8601DateFormatter()
        iso1.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let iso2 = ISO8601DateFormatter()
        iso2.formatOptions = [.withInternetDateTime]
        return [iso1, iso2]
    }()

    private static let localParsers: [DateFormatter] = {
        let local1: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = .current
            f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS"
            return f
        }()
        let local2: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = .current
            f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
            return f
        }()
        return [local1, local2]
    }()
}

struct MeetingsView: View {
    let appState: AppState
    let controller: MuesliController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    /// Shared with the dashboard, which draws the bottom edge of the list.
    var chrome = MeetingsListChrome()
    @Environment(\.meetingsTodayNow) private var fixedNow
    @Environment(\.meetingsTodayFinishedExpanded) private var finishedExpandedPreset
    @Environment(\.meetingsListRenderSelection) private var renderSelection
    @Environment(\.meetingsListCollapsedSections) private var collapsedPreset
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.meetingsListOpenPanelQuery) private var openPanelQuery
    @Environment(\.meetingsFolderBrowserRender) private var folderRenderState
    @Environment(\.muesliPresetSearch) private var presetSearch
    @State private var isGranolaImportPresented = false
    @State private var selectedFilter: MeetingBrowserFilter = .all
    @State private var titleQuery = ""
    @State private var selectedSort: MeetingBrowserSort = .newestFirst
    @FocusState private var titleQueryFocused: Bool
    /// How often the search matches in each listed meeting, read from the search index once
    /// the typing settles, keyed by meeting id.
    @State private var matchCounts: [Int64: Int] = [:]
    // Bumped when the system locale changes so cached start-time labels redraw.
    @State private var localeChangeVersion = 0
    @State private var listSelection: MeetingsListItemID?
    /// The day whose finished group is open in the Today band. The local day keys the state,
    /// so a new day starts collapsed and a new launch or view starts collapsed again.
    @State private var finishedExpandedDay: Date?
    @State private var scrollTarget: MeetingsListItemID?
    @State private var panel = MuesliActionPanelState()
    @State private var toast: String?
    @State private var toastGeneration = 0
    @State private var renameTarget: MeetingRecord?
    @State private var lastJoinActivation: TodayCardJoinActivation?
    @State private var renameText = ""
    @State private var deleteTarget: MeetingRecord?
    @State private var newFolderTarget: MeetingRecord?
    @State private var newFolderName = ""
    /// Folds the meetings column away beside an open meeting, remembered between launches.
    @AppStorage(MeetingsColumnLogic.hiddenKey) private var columnHidden = false
    /// The column's width as dragged, remembered between launches; 0 is the default width.
    @AppStorage(MeetingsColumnLogic.widthKey) private var columnStoredWidth = 0.0
    /// The grouping choice, remembered between launches; Date is the default.
    @AppStorage(MeetingsListLogic.groupingKey) private var groupingStored = MeetingsGrouping.date.rawValue
    /// The folder browser's view, sort and icon size per folder, stored as JSON in the user defaults.
    @AppStorage(MeetingsFolderBrowserMemory.storageKey) private var folderBrowserStored = ""
    /// The folder browser's selection in the current place; nil follows the first item.
    @State private var folderSelection: FolderBrowserItem?
    /// The folders folded open in list view.
    @State private var folderExpanded: Set<Int64> = []
    /// Type-to-select: the letters typed in a row and when the last one arrived.
    @State private var folderTypePrefix = ""
    @State private var folderTypeLastAt = Date.distantPast
    /// How many tiles fit across the icon view at the current width.
    @State private var folderGridColumns = 6
    /// True while the icon-size slider holds the keyboard, so the side arrows step it.
    @State private var folderSliderFocused = false
    /// The folder sections folded away in this view; every section opens again with a new view.
    @State private var collapsedSections: Set<String> = []
    /// The width while a drag runs, stored once the drag ends.
    @State private var columnLiveWidth: CGFloat?
    @State private var columnQuery = ""
    @FocusState private var columnQueryFocused: Bool

    /// Everything the keyboard, the action panel and the bottom bar read from one render.
    private struct ListContext {
        let order: [MeetingsListItemID]
        let selection: MeetingsListItemID?
        let selectedMeeting: MeetingRecord?
        let selectedEvent: UnifiedCalendarEvent?
        let meetingCount: Int
        let showsPane: Bool
        /// The Today band as this render drew it, for the Command-T target.
        let today: TodayOverview?
        /// Whether the finished group of the drawn day is open.
        let isFinishedExpanded: Bool
        /// Whether the bar names the Group by key at this width.
        let showsGroupingHint: Bool
    }

    /// The chosen grouping read from its stored raw value, Date when the value is unknown.
    private var grouping: MeetingsGrouping {
        get { MeetingsGrouping(stored: groupingStored) }
        nonmutating set { groupingStored = newValue.rawValue }
    }

    /// The grouping the list draws: Folder needs at least one folder, so a library with none
    /// reads as Date.
    private var effectiveGrouping: MeetingsGrouping {
        MeetingsListLogic.groupingUnavailable(folders: appState.folders) ? .date : grouping
    }

    /// The folder sections drawn folded: none in Date mode, whose day headers never fold.
    private var effectiveCollapsed: Set<String> {
        guard MeetingsListLogic.foldsSections(effectiveGrouping) else { return [] }
        return collapsedPreset ?? collapsedSections
    }

    private var scopedMeetings: [MeetingRecord] {
        appState.meetingRows
    }

    private var browserPresentation: MeetingBrowserPresentation {
        MeetingBrowserLogic.presentation(
            from: scopedMeetings,
            filter: selectedFilter,
            sort: selectedSort,
            titleQuery: titleQuery
        )
    }

    private var currentScopeName: String {
        guard let folderID = appState.selectedFolderID else { return "Meetings" }
        return appState.folders.first(where: { $0.id == folderID })?.name ?? "Meetings"
    }

    private var currentDocumentMeeting: MeetingRecord? {
        guard case let .document(id) = appState.meetingsNavigationState else { return nil }
        if appState.selectedMeetingID == id, let selectedMeeting = appState.selectedMeeting {
            return selectedMeeting
        }
        return controller.meeting(id: id)
    }

    var body: some View {
        Group {
            if let meeting = currentDocumentMeeting {
                let onBack = {
                    if appState.meetingChatDocumentTarget != nil { controller.returnToMeetingChat() }
                    else { controller.showMeetingsHome(folderID: appState.selectedFolderID) }
                }
                GeometryReader { proxy in
                    let width = proxy.size.width
                    let allowed = appState.meetingChatDocumentTarget == nil
                    let groups = columnGroups
                    let pageWidth = width / MuesliTheme.zoom.factor
                    let columnWidth = MeetingsColumnLogic.drawnWidth(live: columnLiveWidth, stored: columnStoredWidth,
                                                                     pageWidth: pageWidth)
                    HStack(spacing: 0) {
                        if MeetingsColumnLogic.shows(width: width, hidden: columnHidden, allowed: allowed) {
                            MeetingsColumn(groups: groups, currentID: meeting.id, placeholder: searchPlaceholder,
                                           query: $columnQuery, queryFocused: $columnQueryFocused,
                                           width: columnWidth,
                                           onOpen: { controller.showMeetingDocument(id: $0) },
                                           onHide: { toggleColumn(width: width) })
                            MeetingsColumnResizeHandle(
                                width: columnWidth,
                                pageWidth: pageWidth,
                                onResize: { columnLiveWidth = $0 },
                                onCommit: { committed in
                                    columnStoredWidth = MeetingsColumnLogic.storedValue(for: committed)
                                    columnLiveWidth = nil
                                },
                                onReset: {
                                    columnLiveWidth = nil
                                    columnStoredWidth = 0
                                }
                            )
                            // Above the page, so the handle's grab area reaches over the page's edge.
                            .zIndex(1)
                        }
                        MeetingDetailView(
                            meeting: meeting,
                            controller: controller,
                            appState: appState,
                            onBack: onBack,
                            backLabel: appState.meetingChatDocumentTarget != nil ? (appState.meetingSourceReturnsToTimeTurner ? "Back to Time Turner" : "Back to Chat") : "Back to Meetings",
                            chrome: chrome,
                            extraActions: allowed ? columnActions(width: width, current: meeting.id, groups: groups) : [],
                            headerLeading: MeetingsColumnLogic.showsRevealButton(width: width, hidden: columnHidden, allowed: allowed)
                                ? AnyView(columnRevealButton(width: width)) : nil
                        )
                        .id(meeting.id)
                    }
                    .muesliKeyMonitor(isActive: allowed) { command, _ in
                        handleColumnKey(command, current: meeting.id, width: width, groups: groups)
                    }
                }
            } else {
                browserView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MuesliTheme.backgroundBase)
        .sheet(isPresented: $isGranolaImportPresented) {
            GranolaImportView(controller: controller)
        }
    }

    /// The column's rows: the library in the Meetings list's own filter and sort, kept to the
    /// column's search, grouped by day.
    private var columnGroups: [MeetingDayGroup] {
        MeetingsColumnLogic.groups(scopedMeetings, filter: selectedFilter, sort: selectedSort,
                                   query: columnQuery, now: fixedNow ?? Date())
    }

    /// Folds the column away or brings it back; a page too narrow to show it keeps the choice.
    private func toggleColumn(width: CGFloat) {
        guard let hidden = MeetingsColumnLogic.toggled(hidden: columnHidden, width: width) else { return }
        // A hidden column's search would still narrow the step keys unseen, so it is cleared.
        if hidden { columnQuery = ""; columnQueryFocused = false }
        withAnimation(.easeInOut(duration: 0.18)) { columnHidden = hidden }
    }

    /// Brings the column back if needed and puts the keyboard in its search field. A page too
    /// narrow for the column opens the app's search instead, which finds meetings too.
    private func focusColumnSearch(width: CGFloat) {
        switch MeetingsColumnLogic.searchTarget(width: width) {
        case .appSearch:
            appState.globalSearchPresented = true
        case .column:
            if columnHidden { toggleColumn(width: width) }
            DispatchQueue.main.async { columnQueryFocused = true }
        }
    }

    /// The column's rows in the Command-K panel. A page too narrow for the column keeps only the
    /// search row, so the panel still names what Option-Command-F does there.
    private func columnActions(width: CGFloat, current: Int64, groups: [MeetingDayGroup]) -> [MuesliAction] {
        let search = MuesliAction(id: "meetingsColumnSearch", title: MeetingsColumnLogic.searchTitle(width: width),
                                  symbol: "magnifyingglass", shortcut: MeetingsColumnLogic.searchShortcut,
                                  perform: { focusColumnSearch(width: width) })
        guard MeetingsColumnLogic.fits(width: width) else { return [search] }
        return [
            MuesliAction(id: "meetingsColumn", title: MeetingsColumnLogic.toggleTitle(hidden: columnHidden),
                         symbol: MeetingsColumnLogic.toggleSymbol, shortcut: MeetingsColumnLogic.toggleShortcut,
                         perform: { toggleColumn(width: width) }),
            search,
            MuesliAction(id: "meetingsColumnPrevious", title: "Previous meeting", symbol: "chevron.up",
                         shortcut: MeetingsColumnLogic.previousShortcut,
                         perform: { _ = handleColumnKey(.shortcut(MeetingsColumnLogic.previousShortcut), current: current, width: width, groups: groups) }),
            MuesliAction(id: "meetingsColumnNext", title: "Next meeting", symbol: "chevron.down",
                         shortcut: MeetingsColumnLogic.nextShortcut,
                         perform: { _ = handleColumnKey(.shortcut(MeetingsColumnLogic.nextShortcut), current: current, width: width, groups: groups) }),
        ]
    }

    /// The quiet button at the start of the header that brings a hidden column back.
    private func columnRevealButton(width: CGFloat) -> some View {
        Button { toggleColumn(width: width) } label: {
            MuesliStoredIcon(symbol: MeetingsColumnLogic.toggleSymbol, size: MuesliTheme.glyphSmall)
                .frame(width: rem(24), height: rem(24))
        }
        .buttonStyle(.muesli(.quiet))
        .help("Show the meetings list (\(MeetingsColumnLogic.toggleShortcut.label))")
        .accessibilityLabel("Show the meetings list")
    }

    /// Option-Command-Up and Down open the meeting before or after the open one in the order the
    /// column draws; Option-Command-L folds the column. In the column's search field the plain
    /// arrows step the same way and Return opens the first match.
    private func handleColumnKey(_ command: MuesliListCommand, current: Int64, width: CGFloat,
                                 groups: [MeetingDayGroup]) -> Bool {
        if MuesliContextMenuCoordinator.isAnyOpen { return false }
        let order = MeetingsColumnLogic.order(groups)
        func step(_ offset: Int) -> Bool {
            if let id = MeetingsColumnLogic.neighbour(of: current, in: order, step: offset), id != current {
                controller.showMeetingDocument(id: id)
            }
            return true
        }
        switch command {
        case .moveUp, .moveDown:
            guard columnQueryFocused else { return false }
            return step(command == .moveUp ? -1 : 1)
        case .activate:
            guard columnQueryFocused, let first = order.first else { return false }
            if first != current { controller.showMeetingDocument(id: first) }
            return true
        case .escape:
            guard columnQueryFocused else { return false }
            switch MeetingsColumnLogic.escapeStep(query: columnQuery) {
            case .clearQuery: columnQuery = ""
            case .leaveField: columnQueryFocused = false
            }
            return true
        case .itemMenu:
            return false
        case .shortcut(let shortcut):
            switch shortcut {
            case MeetingsColumnLogic.toggleShortcut:
                toggleColumn(width: width)
                return true
            case MeetingsColumnLogic.searchShortcut:
                focusColumnSearch(width: width)
                return true
            case MeetingsColumnLogic.previousShortcut: return step(-1)
            case MeetingsColumnLogic.nextShortcut: return step(1)
            default: return false
            }
        }
    }

    // MARK: - 1. BROWSER

    @ViewBuilder
    private var browserView: some View {
        if chrome.showsPeople {
            peopleView
        } else if appState.meetingsActivity.showsFeed {
            ActivityFeedView(appState: appState, controller: controller, chrome: chrome,
                             search: $titleQuery, scopeChip: AnyView(scopeMenu))
        } else {
            listView
        }
    }

    /// The People directory keeps the page layout, and the dashboard docks the composer under it.
    private var peopleView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing24) {
                MuesliSegmentedSwitch(
                    options: [false, true],
                    selection: Binding(get: { chrome.showsPeople }, set: { chrome.showsPeople = $0 }),
                    accessibilityLabel: "Meetings view",
                    title: { $0 ? "People" : "Meetings" }
                )
                .frame(maxWidth: .infinity, alignment: .center)
                MeetingPeopleDirectory(controller: controller)
            }
            .muesliPage()
        }
    }

    @ViewBuilder
    private var listView: some View {
        if effectiveGrouping == .folder {
            folderBrowserPage
        } else {
            dateListView
        }
    }

    private var dateListView: some View {
        let now = fixedNow ?? Date()
        let presentation = browserPresentation
        let sections = MeetingsListLogic.sections(
            meetings: presentation.meetings,
            grouping: effectiveGrouping,
            folders: appState.folders,
            browsedFolderID: appState.selectedFolderID,
            now: now,
            calendar: .current
        )
        let scope = todayScope
        let overview = TodayOverviewLogic.overview(
            meetings: scopedMeetings,
            upcoming: scope.events(appState.visibleUpcomingCalendarEvents),
            now: now,
            calendar: .current
        )
        let today = scope.shows(overview) ? overview : nil
        let isFinishedExpanded = finishedExpandedPreset ?? (finishedExpandedDay != nil && finishedExpandedDay == today?.day)
        let collapsed = effectiveCollapsed
        let order = MeetingsListLogic.order(today: today, sections: sections, collapsed: collapsed,
                                            isFinishedExpanded: isFinishedExpanded)
        let selection = MeetingsListLogic.effectiveSelection(renderSelection ?? listSelection, order: order)

        return GeometryReader { proxy in
            // An empty list has nothing to detail, so the pane only takes room beside items.
            let showsPane = MeetingsListLogic.showsDetailPane(width: proxy.size.width) && !order.isEmpty
            let context = ListContext(
                order: order,
                selection: selection,
                selectedMeeting: selection?.meetingID.flatMap { id in scopedMeetings.first { $0.id == id } },
                selectedEvent: selection?.eventID.flatMap { id in today?.cards.first { $0.id == .event(id) }?.event },
                meetingCount: presentation.meetings.count,
                showsPane: showsPane,
                today: today,
                isFinishedExpanded: isFinishedExpanded,
                showsGroupingHint: MeetingsListLogic.showsGroupingHint(width: proxy.size.width, folders: appState.folders)
            )
            VStack(spacing: 0) {
                searchRow
                if MeetingsListLogic.showsStatsLine(meetings: appState.meetingStats, dictation: appState.dictationStats) {
                    statsLine
                }
                if today != nil {
                    todayBand(context: context, columns: TodayOverviewBand.columns(forWidth: proxy.size.width / MuesliTheme.zoom.factor))
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
                        }
                }
                HStack(spacing: 0) {
                    listScroll(presentation: presentation, sections: sections, collapsed: collapsed, now: now,
                               context: context)
                    if showsPane {
                        Rectangle().fill(MuesliTheme.listHairline).frame(width: 1)
                        MeetingsDetailPane(
                            meeting: context.selectedMeeting,
                            event: context.selectedEvent,
                            folders: appState.folders,
                            controller: controller,
                            onCopySummary: { copySummary($0) }
                        )
                        .frame(width: rem(MeetingsListLogic.detailPaneWidth))
                    }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if panel.isOpen {
                    actionPanelOverlay(context)
                }
            }
            .muesliKeyMonitor(
                isActive: true,
                editorShortcuts: [MeetingsBottomEdge.askShortcut],
                fieldTakesSpace: !panel.isOpen
                    && MeetingsListLogic.takesSpaceFromSearch(selection: context.selection, query: titleQuery)
            ) { command, focus in
                handleKey(command, focus: focus, context: context)
            }
            .onChange(of: order) { previous, current in
                listSelection = MeetingsListLogic.selectionAfterFinishedCollapse(
                    stored: listSelection,
                    effective: selection,
                    today: today,
                    previousOrder: previous,
                    newOrder: current
                )
            }
            .onChange(of: barContent(context), initial: true) { _, content in
                chrome.bar = content
            }
            .onChange(of: chrome.primaryRequest) { _, _ in
                if let selection = context.selection { runPrimary(selection, context: context) }
            }
            .onChange(of: chrome.actionsRequest) { _, _ in
                toggleActionPanel()
            }
            .onChange(of: chrome.secondaryRequest) { _, _ in
                if let action = MuesliActionPanelLogic.action(for: MeetingsBottomEdge.moveShortcut, in: actionSections(context)) {
                    run(action)
                }
            }
            .onChange(of: chrome.hintRequest) { _, _ in
                toggleGrouping()
            }
        }
        .onChange(of: titleQuery) { _, _ in
            listSelection = nil
            scrollTarget = order.first
        }
        .task(id: matchCountKey) { await refreshMatchCounts() }
        .onAppear {
            if let id = appState.selectedMeetingID, order.contains(.meeting(id)) {
                listSelection = .meeting(id)
                scrollTarget = .meeting(id)
            }
            titleQueryFocused = true
            if let presetSearch { titleQuery = presetSearch }
            switch openPanelOnAppear {
            case .actions: openActionPanel()
            case .chat: toggleChatPanel()
            case .none: break
            }
        }
        .onDisappear {
            chrome.chatPanelOpen = false
        }
        .onChange(of: chrome.chatPanelOpen) { _, open in
            // The composer can close itself with Escape; the search field takes the caret back.
            if !open && !panel.isOpen { titleQueryFocused = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSLocale.currentLocaleDidChangeNotification)) { _ in
            localeChangeVersion &+= 1
        }
        .onDrop(of: ["public.file-url"], isTargeted: nil) { providers in
            guard let provider = providers.first else { return false }
            let folderID = appState.selectedFolderID
            provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
                guard let data = item as? Data,
                      let urlString = String(data: data, encoding: .utf8),
                      let url = URL(string: urlString) else { return }
                guard AudioFileImportController.isSupportedFileURL(url) else { return }
                DispatchQueue.main.async {
                    controller.importAudioFileFromURL(url, folderID: folderID)
                }
            }
            return true
        }
        .alert("Rename meeting", isPresented: Binding(get: { renameTarget != nil }, set: { if !$0 { renameTarget = nil } })) {
            TextField("Meeting title", text: $renameText)
            Button("Rename") {
                let title = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                if let meeting = renameTarget, !title.isEmpty, title != meeting.title {
                    controller.updateMeetingTitle(id: meeting.id, title: title)
                    showToast("Renamed to \(title)")
                }
                renameTarget = nil
            }
            Button("Cancel", role: .cancel) { renameTarget = nil }
        }
        .alert("Delete Meeting", isPresented: Binding(get: { deleteTarget != nil }, set: { if !$0 { deleteTarget = nil } })) {
            Button("Delete", role: .destructive) {
                if let meeting = deleteTarget {
                    controller.deleteMeeting(id: meeting.id)
                    showToast("Deleted \(meeting.title)")
                }
                deleteTarget = nil
            }
            Button("Cancel", role: .cancel) { deleteTarget = nil }
        } message: {
            Text("Are you sure you want to delete this meeting? Saved notes, transcript, and any retained recording will be removed.")
        }
        .alert("New Folder", isPresented: Binding(get: { newFolderTarget != nil }, set: { if !$0 { newFolderTarget = nil } })) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") {
                let name = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                if let meeting = newFolderTarget, !name.isEmpty {
                    controller.createFolderAndMoveMeeting(name: name, meetingID: meeting.id)
                    showToast("Moved to \(name)")
                }
                newFolderTarget = nil
            }
            Button("Cancel", role: .cancel) { newFolderTarget = nil }
        } message: {
            Text("Create a new folder and move this meeting into it.")
        }
    }

    /// The band shows the day on the whole library, a folder's own meetings of today in a folder,
    /// and steps aside while a search narrows the list.
    private var todayScope: TodayBandScope {
        MeetingsListLogic.todayBandScope(selectedFolderID: appState.selectedFolderID, query: titleQuery)
    }

    // MARK: - 2. SEARCH ROW

    /// The top of the page: the search field filters the list and the scope menu beside it picks
    /// the whole library, a folder, a source or the People directory.
    private var searchRow: some View {
        searchRow(folderTools: false)
    }

    /// The search row with the Date mode's accessories, or with the folder browser's view switch
    /// and sort chip beside them. A narrow window shows the sort chip without its key words.
    private func searchRow(folderTools: Bool, compactTools: Bool = false) -> some View {
        MuesliSearchBar(folderTools ? folderSearchPlaceholder : searchPlaceholder,
                        text: $titleQuery, isFocused: $titleQueryFocused,
                        count: MuesliMatchCount.total(matchCounts.values),
                        accessibilityIdentifier: "meetings.titleFilter") {
            if folderTools {
                folderViewSwitch
                folderSortChip(compact: compactTools)
            }
            if !MeetingsListLogic.groupingUnavailable(folders: appState.folders) {
                groupingSwitch
            }
            scopeMenu
        }
    }

    /// The Date and Folder switch beside the scope chip, so the list says how it is grouped
    /// without opening a menu. A library with no folder has nothing to group by, so it hides.
    private var groupingSwitch: some View {
        MuesliSegmentedSwitch(
            selection: Binding(get: { effectiveGrouping }, set: { grouping = $0 }),
            accessibilityLabel: "Group by",
            selectedKind: .tinted,
            size: .compact,
            title: { $0.label },
            symbol: { $0.symbol }
        )
        .help("Group by date or folder (\(MeetingsBottomEdge.groupingShortcut.label))")
    }

    /// Switches between Date and Folder grouping, when the library has a folder to group by.
    private func toggleGrouping() {
        guard !MeetingsListLogic.groupingUnavailable(folders: appState.folders) else { return }
        grouping = effectiveGrouping.toggled
    }

    /// The meetings the counts are read for: the listed ones after the folder, date filter and
    /// sort, up to the index's summary limit.
    private var matchCountIDs: [String] {
        browserPresentation.meetings.prefix(GlobalSearchIndex.maximumSummaryCount).map { "meeting:\($0.id)" }
    }

    /// What the match counts answer to: the query and the exact meetings it lists, so a changed
    /// filter or sort reads the counts again.
    private var matchCountKey: String {
        ([titleQuery.trimmingCharacters(in: .whitespacesAndNewlines)] + matchCountIDs).joined(separator: "|")
    }

    /// Counts the matches of the typed words in the listed meetings with one read of the search
    /// index, never per row as the list draws. The last counts stay up until the new read lands,
    /// so they do not blink on each keystroke. Counts only decorate the rows, so a failed read
    /// leaves the rows without them.
    private func refreshMatchCounts() async {
        let query = titleQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            matchCounts = [:]
            return
        }
        let ids = matchCountIDs
        do {
            try await Task.sleep(for: .milliseconds(150))
            let summaries = try await controller.globalSearchWorker.matchSummaries(text: query, resultIDs: ids)
            try Task.checkCancellation()
            matchCounts = MeetingsListLogic.matchCounts(summaries)
        } catch is CancellationError {
            return
        } catch {
            matchCounts = [:]
        }
    }

    /// The figures, the Privacy switch and the date range in one gray line under the search row;
    /// each figure opens its Insights section, and the privacy note shows under it while privacy
    /// is on.
    private var statsLine: some View {
        VStack(alignment: .leading, spacing: rem(4)) {
            HStack(spacing: MuesliTheme.spacing12) {
                ActivityStatsLine(
                    stats: ActivityStatsLogic.stats(dictation: appState.dictationStats,
                                                    meetings: appState.meetingStats,
                                                    showsMeetings: MeetingsListLogic.showsMeetingsFigure(
                                                        on: appState.meetingsActivity)),
                    onSelect: { controller.openInsights(section: $0) }
                )
                .featureTourTarget(.insightsEntry)
                Spacer(minLength: rem(8))
                PrivacyStatlineControl(appState: appState, controller: controller)
                StatlineDateMenu(filters: availableFilters, current: selectedFilter, all: .all,
                                 label: { $0.label }) { selectedFilter = $0 }
            }
            .frame(minHeight: rem(18))
            if appState.privateMode {
                PrivacyStatlineNote()
            }
        }
        .padding(.horizontal, rem(16))
        .padding(.vertical, rem(8))
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var searchPlaceholder: String {
        appState.selectedFolderID == nil ? "Search meetings…" : "Search \(currentScopeName)…"
    }

    /// The scope chip: the whole library or a folder, a source, an activity feed, or People.
    private var scopeMenu: some View {
        let showsMeetings = !appState.meetingsActivity.showsFeed
        let title = showsMeetings
            ? (appState.selectedFolderID == nil ? "All meetings" : currentScopeName)
            : appState.meetingsActivity.label
        return MuesliMenuTrigger(itemID: "meetings.scope", title: "Meetings scope",
                                 sections: scopeSections(showsMeetings: showsMeetings),
                                 keepsSectionTitles: true,
                                 help: "Choose which meetings or activity to show, and how to group them",
                                 variant: .list) {
            MuesliScopeChipLabel(title: title)
                .muesliScopeChip()
        }
        .accessibilityLabel("Meetings scope")
    }

    /// The scope chip's sections: meetings and folders, Activity, Sources when shown, Group by
    /// while the list shows meetings, then People. What to show comes before how to arrange it.
    private func scopeSections(showsMeetings: Bool) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        var meetingRows: [MuesliAction] = [
            MuesliAction(id: "scope-all", title: "All meetings", symbol: "tray",
                         mark: (showsMeetings && appState.selectedFolderID == nil) ? .on : .off) {
                appState.meetingsActivity = .meetings
                controller.showMeetingsHome(folderID: nil)
            },
        ]
        for folder in appState.folders {
            let title = MeetingsListLogic.folderPath(folder.id, folders: appState.folders) ?? folder.name
            let chosen = showsMeetings && appState.selectedFolderID == folder.id
            meetingRows.append(MuesliAction(id: "scope-folder-\(folder.id)", title: title, symbol: "folder",
                                            mark: chosen ? .on : .off) {
                appState.meetingsActivity = .meetings
                controller.showMeetingsHome(folderID: folder.id)
            })
        }
        sections.append(MuesliActionSection(id: "meetings-scope", actions: meetingRows, kind: .radio))
        sections.append(MuesliActionSection(id: "activity-scope", title: "Activity",
                                            actions: MeetingsActivityScope.activities.map { activity in
            MuesliAction(id: "activity-\(activity.rawValue)", title: activity.label, symbol: activity.symbol,
                         mark: appState.meetingsActivity == activity ? .on : .off) {
                appState.meetingsActivity = activity
            }
        }, kind: .radio))
        if appState.showsDeviceOriginFilter {
            sections.append(MuesliActionSection(id: "sources-scope", title: "Sources",
                                                actions: RecordOriginFilter.allCases.map { origin in
                let chosen = MeetingsListLogic.marksSource(origin, current: appState.meetingOriginFilter,
                                                           showsMeetings: showsMeetings)
                return MuesliAction(id: "source-\(origin.rawValue)",
                                    title: origin == .all ? "All sources" : origin.label,
                                    symbol: "iphone.and.arrow.forward", mark: chosen ? .on : .off) {
                    appState.meetingsActivity = .meetings
                    controller.filterMeetings(origin: origin)
                }
            }, kind: .radio))
        }
        if showsMeetings {
            sections.append(MuesliActionSection(id: "grouping-scope", title: "Group by",
                                                actions: MeetingsGrouping.allCases.map { option in
                let disabled = option == .folder && MeetingsListLogic.groupingUnavailable(folders: appState.folders)
                return MuesliAction(id: "group-\(option.rawValue)", title: option.label, symbol: option.symbol,
                                    isEnabled: !disabled, mark: effectiveGrouping == option ? .on : .off) {
                    grouping = option
                }
            }, kind: .radio))
        }
        sections.append(MuesliActionSection(id: "people-scope", actions: [
            MuesliAction(id: "scope-people", title: "People", symbol: "users") {
                chrome.showsPeople = true
            },
        ]))
        return sections
    }

    // MARK: - 3. LIST

    private func listScroll(
        presentation: MeetingBrowserPresentation,
        sections: [MeetingsListSection],
        collapsed: Set<String>,
        now: Date,
        context: ListContext
    ) -> some View {
        let folds = MeetingsListLogic.foldsSections(effectiveGrouping)
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if appState.isMeetingStarting {
                        MeetingPreparationBanner(
                            status: appState.meetingStartStatus,
                            onCancel: { controller.cancelMeetingPreparation() }
                        )
                        .padding(.top, rem(8))
                    }

                    if presentation.meetings.isEmpty {
                        emptyState
                    } else {
                        ForEach(sections) { section in
                            let isCollapsed = collapsed.contains(section.id)
                            MuesliListSectionHeader(
                                title: section.header,
                                count: folds ? section.meetings.count : nil,
                                countLabel: folds ? MeetingsListLogic.sectionCountLabel(section.meetings.count) : nil,
                                isCollapsed: folds ? isCollapsed : nil,
                                onToggle: folds ? { toggleSection(section.id) } : nil
                            )
                            .id("\(section.id)-\(localeChangeVersion)")
                            if !isCollapsed {
                                ForEach(section.meetings) { meeting in
                                    meetingRow(meeting, sectionFolderID: section.folderID, now: now, context: context)
                                        .id(MeetingsListItemID.meeting(meeting.id))
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, rem(6))
                .padding(.top, rem(4))
                .padding(.bottom, rem(12))
            }
            .onChange(of: scrollTarget) { _, target in
                // The band is pinned above the list, so only a row needs scrolling to.
                guard let target, case .meeting = target else { return }
                proxy.scrollTo(target)
            }
        }
    }

    /// The band redraws on its own minute schedule so its countdowns and the day line stay
    /// current without rebuilding the list below it.
    private func todayBand(context: ListContext, columns: Int) -> some View {
        SwiftUI.TimelineView(.everyMinute) { timeline in
            let now = fixedNow ?? timeline.date
            let overview = TodayOverviewLogic.overview(
                meetings: scopedMeetings,
                upcoming: todayScope.events(appState.visibleUpcomingCalendarEvents),
                now: now,
                calendar: .current
            )
            let selectedCard: TodayCardID? = {
                if case .today(let id) = context.selection { return id }
                return nil
            }()
            TodayOverviewBand(
                overview: overview,
                now: now,
                selection: selectedCard,
                isRecordingActive: appState.isMeetingRecording,
                columns: columns,
                rowAction: { card in
                    todayCardRowAction(for: card)
                },
                isFinishedExpanded: context.isFinishedExpanded,
                isFinishedDisclosureSelected: context.selection == .todayFinishedToggle,
                captureMode: { todayCaptureMode(for: $0) },
                onSetCaptureMode: { card, mode in setCaptureMode(mode, for: card) },
                menuSections: { card in todayMenuSections(card) },
                onMenuSelect: { card in listSelection = .today(card.id) },
                onMenuClose: { titleQueryFocused = true },
                onSelect: { id in select(.today(id), context: context) },
                onActivate: { id in runPrimary(.today(id), context: context) },
                onRunRowAction: { card, row in runTodayAction(row.action, for: card, context: context) },
                onToggleFinished: { toggleFinishedGroup(day: overview.day, context: context) }
            )
        }
    }

    /// Toggles the finished group from the disclosure and keeps the disclosure as the selected
    /// stop, so a collapse lands focus on the control that closed the rows.
    private func toggleFinishedGroup(day: Date, context: ListContext) {
        setFinishedExpanded(!context.isFinishedExpanded, day: day, context: context)
        listSelection = .todayFinishedToggle
    }

    private func setFinishedExpanded(_ expanded: Bool, day: Date, context: ListContext) {
        finishedExpandedDay = expanded ? day : nil
        if !expanded, MeetingsListLogic.isFinishedRow(listSelection, today: context.today) {
            listSelection = .todayFinishedToggle
        }
    }

    // MARK: - CAPTURE MODE

    /// The live switch as the controller publishes it: the mode it reads back, a switch in flight
    /// and a refusal notice.
    private var liveCaptureMode: TodayCardCaptureMode? {
        let state = appState.meetingCaptureModeSwitch
        guard let mode = state.displayed(active: appState.activeMeetingCaptureMode) else { return nil }
        return TodayCardCaptureMode(mode: mode, isSwitching: state.isSwitching, notice: state.notice)
    }

    private func eventCaptureMode(_ event: UnifiedCalendarEvent) -> MeetingCaptureMode {
        MeetingCaptureModeControl.eventMode(
            choices: appState.eventCaptureModes,
            eventID: MeetingCaptureModeControl.choiceKey(for: event),
            hasMeetingLink: event.meetingURL != nil,
            fallback: appState.config.meetingCaptureModeDefault
        )
    }

    /// Upcoming cards show the mode their recording will start in; the live card the mode it
    /// records in now. A recorded meeting has no control.
    private func todayCaptureMode(for card: TodayCard) -> TodayCardCaptureMode? {
        switch card.kind {
        case .upcoming:
            return card.event.map { TodayCardCaptureMode(mode: eventCaptureMode($0)) }
        case .live:
            return liveCaptureMode
        case .recorded:
            return nil
        }
    }

    private func setCaptureMode(_ mode: MeetingCaptureMode, for card: TodayCard) {
        switch card.kind {
        case .upcoming:
            guard let event = card.event else { return }
            setCaptureMode(mode, for: event)
        case .live:
            controller.setActiveMeetingCaptureMode(mode)
        case .recorded:
            break
        }
    }

    private func setCaptureMode(_ mode: MeetingCaptureMode, for event: UnifiedCalendarEvent) {
        controller.setCaptureMode(mode, forEventID: MeetingCaptureModeControl.choiceKey(for: event))
        showToast("\(event.title) records \(mode.label)")
    }

    /// Folds or opens one folder section. A selected row inside a folded section hands the
    /// selection on through the list's order change, as any row that leaves the list does.
    private func toggleSection(_ id: String) {
        MuesliMotion.perform(.easeOut(duration: 0.15)) {
            collapsedSections = MeetingsListLogic.toggledCollapse(collapsedSections, sectionID: id)
        }
    }

    private func meetingRow(_ meeting: MeetingRecord, sectionFolderID: Int64?, now: Date, context: ListContext) -> some View {
        let id = MeetingsListItemID.meeting(meeting.id)
        let hidesFolder = MeetingsListLogic.folderAccessoryHidden(
            for: meeting,
            sectionFolderID: sectionFolderID,
            browsedFolderID: appState.selectedFolderID
        )
        let folder = hidesFolder
            ? nil
            : MeetingsListLogic.folderPath(of: meeting, folders: appState.folders, browsedFolderID: appState.selectedFolderID)
        return MuesliListRow(
            icon: MeetingsListLogic.icon(for: meeting),
            title: meeting.title,
            accessories: MeetingsListLogic.accessories(for: meeting, folderName: folder, matchCount: matchCounts[meeting.id],
                                                       grouping: effectiveGrouping, now: now),
            isSelected: context.selection == id,
            accessibilityHint: "Open meeting",
            onSelect: { select(id, context: context) },
            onActivate: { runPrimary(id, context: context) }
        )
        .muesliItemContextMenu(
            itemID: "meeting-\(meeting.id)",
            title: meeting.title,
            sections: meetingSections(meeting),
            onSelect: { listSelection = id },
            onClose: { titleQueryFocused = true }
        )
    }

    private func todayMenuSections(_ card: TodayCard) -> [MuesliActionSection] {
        if case .meeting(let id) = card.id,
           let meeting = scopedMeetings.first(where: { $0.id == id }) {
            return meetingSections(meeting, title: card.title)
        }
        if let event = card.event {
            var sections = eventSections(event)
            if !sections.isEmpty {
                sections[0] = MuesliActionSection(id: sections[0].id, title: card.title, actions: sections[0].actions)
            }
            return sections
        }
        return []
    }

    private func menuItemID(_ id: MeetingsListItemID?) -> String? {
        switch id {
        case .meeting(let id): return "meeting-\(id)"
        case .today(.meeting(let id)): return "today-meeting-\(id)"
        case .today(.event(let id)): return "today-event-\(id)"
        case .todayFinishedToggle, nil: return nil
        }
    }

    /// A click selects while the detail pane is there to show it; in a narrow window, where the
    /// selection shows nothing more, a click opens the meeting as before.
    private func select(_ id: MeetingsListItemID, context: ListContext) {
        listSelection = id
        if !context.showsPane, id.meetingID != nil {
            runPrimary(id, context: context)
        }
    }

    // MARK: - 4. ACTIONS

    private func primaryAction(
        for id: MeetingsListItemID,
        meeting: MeetingRecord?,
        event: UnifiedCalendarEvent?
    ) -> (label: String, perform: () -> Void)? {
        if let meetingID = id.meetingID {
            let isLive = meeting?.status == .recording
            return (isLive ? "Open notes" : "Open meeting", { controller.showMeetingDocument(id: meetingID) })
        }
        guard let event else { return nil }
        let primary = eventPrimary(event)
        switch primary {
        case .join(let action):
            guard let meetingURL = event.meetingURL else { return nil }
            return (primary.label, { performJoinAction(action, for: event, meetingURL: meetingURL) })
        case .addToMeetings:
            return (primary.label, {
                controller.createMeetingFromCalendarEvent(event, folderID: nil)
                showToast("Added \(event.title)")
            })
        }
    }

    private var isRecordingBusy: Bool {
        appState.isMeetingRecording || appState.isMeetingStarting
    }

    private func eventPrimary(_ event: UnifiedCalendarEvent) -> TodayEventPrimary {
        TodayEventPrimary.resolve(hasMeetingURL: event.meetingURL != nil,
                                  joinDefault: appState.config.meetingJoinDefaultAction,
                                  isRecordingBusy: isRecordingBusy)
    }

    private func runPrimary(_ id: MeetingsListItemID, context: ListContext) {
        listSelection = id
        let meeting = id.meetingID.flatMap { meetingID in scopedMeetings.first { $0.id == meetingID } }
        let event = id.eventID.flatMap { eventID in appState.visibleUpcomingCalendarEvents.first { $0.id == eventID } }
        primaryAction(for: id, meeting: meeting, event: event)?.perform()
    }

    private func actionSections(_ context: ListContext) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if let meeting = context.selectedMeeting {
            sections.append(contentsOf: meetingSections(meeting))
        } else if let event = context.selectedEvent {
            sections.append(contentsOf: eventSections(event))
        }
        sections.append(MuesliActionSection(id: "view", title: "View", actions: viewActions()))
        sections.append(MuesliActionSection(id: "screen", title: "Meetings", actions: screenActions()))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    /// The view choices of the Meetings list: how the rows group, in what order they sort and
    /// which dates they cover. Each single-choice row marks its pick in the mark column and keeps
    /// its own symbol, as the scope chip does. The grouping not in use carries the Group by key.
    private func viewActions() -> [MuesliAction] {
        var actions = MeetingsGrouping.allCases.map { option in
            MuesliAction(
                id: "group-by-\(option.rawValue)",
                title: "Group by \(option.label)",
                symbol: option.symbol,
                shortcut: effectiveGrouping == option ? nil : MeetingsBottomEdge.groupingShortcut,
                isEnabled: !(option == .folder && MeetingsListLogic.groupingUnavailable(folders: appState.folders)),
                isChosen: effectiveGrouping == option
            ) {
                grouping = option
            }
        }
        actions.append(MuesliAction(id: "sort", title: "Sort order", symbol: "arrow.up.arrow.down", children: [
            MuesliActionSection(id: "sort-options", actions: [MeetingBrowserSort.newestFirst, .oldestFirst].map { option in
                MuesliAction(id: "sort-\(option.label)", title: option.label,
                             symbol: MeetingsListLogic.sortSymbol(option),
                             isChosen: selectedSort == option) { selectedSort = option }
            }),
        ]))
        actions.append(MeetingsActivityActions.dateRange(availableFilters, current: selectedFilter,
                                                         label: { $0.label }) { selectedFilter = $0 })
        return actions
    }

    /// One meeting's actions in the order every surface lists them: go to the meeting, the
    /// recording with Stop first, organize, then the destructive rows last and apart.
    private func meetingSections(_ meeting: MeetingRecord, title: String? = nil) -> [MuesliActionSection] {
        let isLive = meeting.status == .recording
        let canDiscardProcessing = meeting.status == .processing
            && appState.discardableStopMeetingIDs.contains(meeting.id)
        let layout = MeetingsMeetingActionLayout.sections(isLive: isLive, hasCaptureMode: isLive && liveCaptureMode != nil,
                                                          canDiscardProcessing: canDiscardProcessing)
        let actions = meetingActions(meeting)
        return layout.map { section in
            MuesliActionSection(id: section.id,
                                title: section.id == "meeting" ? (title ?? meeting.title)
                                    : MeetingsMeetingActionLayout.title(of: section.id),
                                actions: section.actionIDs.compactMap { actions[$0] })
        }
    }

    private func meetingActions(_ meeting: MeetingRecord) -> [String: MuesliAction] {
        let isLive = meeting.status == .recording
        var actions: [MuesliAction] = [
            MuesliAction(id: "open", title: isLive ? "Open notes" : "Open meeting", symbol: "arrow.up.right.square",
                         shortcut: .returnKey) { controller.showMeetingDocument(id: meeting.id) },
            MuesliAction(id: "copy-summary", title: MeetingsPreviewCopy.title(for: meeting), symbol: "doc.on.doc",
                         shortcut: MeetingsBottomEdge.copySummaryShortcut,
                         isEnabled: MeetingsPreviewCopy.hasText(meeting)) { _ = copySummary(meeting) },
        ]
        if isLive {
            let paused = appState.isMeetingRecordingPaused
            actions.append(MuesliAction(id: "stop", title: "Stop recording", symbol: "stop.fill",
                                        shortcut: MeetingsBottomEdge.stopShortcut, isEnabled: appState.isMeetingRecording,
                                        shortcutIsMenuOwned: true) { controller.requestStopMeetingRecording() })
            actions.append(MuesliAction(id: "pause", title: paused ? "Resume recording" : "Pause recording",
                                        symbol: paused ? "play.fill" : "pause.fill",
                                        isEnabled: appState.isMeetingRecording) { controller.toggleMeetingRecordingPause() })
            if let live = liveCaptureMode {
                actions.append(MuesliAction(id: "capture-mode", title: MeetingCaptureModeControl.switchTitle(from: live.mode),
                                            symbol: MeetingCaptureModeControl.symbol(for: live.mode.toggled),
                                            shortcut: MeetingsBottomEdge.captureModeShortcut,
                                            isEnabled: appState.isMeetingRecording && !live.isSwitching) {
                    controller.setActiveMeetingCaptureMode(live.mode.toggled)
                })
            }
            actions.append(MuesliAction(id: "discard", title: MeetingDiscardCopy.panelTitle, symbol: MeetingDiscardCopy.symbol,
                                        shortcut: MeetingsBottomEdge.discardShortcut, role: .destructive,
                                        isEnabled: appState.isMeetingRecording,
                                        shortcutIsMenuOwned: true) { controller.discardMeetingWithConfirmation() })
        }
        if meeting.status == .processing {
            actions.append(MuesliAction(id: "discard-processing", title: MeetingDiscardCopy.processingPanelTitle,
                                        symbol: MeetingDiscardCopy.symbol, shortcut: MeetingsBottomEdge.discardShortcut,
                                        role: .destructive, shortcutIsMenuOwned: true) {
                controller.discardProcessingMeetingWithConfirmation(id: meeting.id)
            })
        }
        actions.append(MuesliAction(id: "rename", title: "Rename…", symbol: "pencil",
                                    shortcut: MeetingsBottomEdge.renameShortcut) {
            renameText = meeting.title
            renameTarget = meeting
        })
        actions.append(MuesliAction(id: "move", title: "Move to folder", symbol: "folder",
                                    shortcut: MeetingsBottomEdge.moveShortcut,
                                    children: folderSections(selected: meeting.folderID) { folderID, name in
            controller.moveMeeting(id: meeting.id, toFolder: folderID)
            showToast(folderID == nil ? "Moved to Unfiled" : "Moved to \(name)")
        } onCreate: {
            newFolderName = ""
            newFolderTarget = meeting
        }))
        actions.append(MuesliAction(id: "edit-people", title: "Edit people…", symbol: "person.2",
                                    shortcut: MeetingDetailShortcuts.people) {
            controller.showMeetingDocument(id: meeting.id)
        })
        actions.append(MuesliAction(id: "delete", title: "Delete meeting…", symbol: "trash",
                                    shortcut: MeetingsBottomEdge.deleteShortcut, role: .destructive,
                                    isEnabled: controller.canDeleteMeeting(meeting)) { deleteTarget = meeting })
        return Dictionary(uniqueKeysWithValues: actions.map { ($0.id, $0) })
    }

    /// Puts the meeting's summary on the pasteboard and names what was copied in the action bar.
    /// Answers whether the pasteboard took it.
    private func copySummary(_ meeting: MeetingRecord) -> Bool {
        let copy = MeetingsPreviewCopy.copy(for: meeting)
        guard !copy.text.isEmpty else { return false }
        NSPasteboard.general.clearContents()
        guard NSPasteboard.general.setString(copy.text, forType: .string) else { return false }
        showToast(copy.toast)
        return true
    }

    /// A calendar event's actions in sections: the join rows and capture mode under the event
    /// title, Add to meetings and Add to folder, then Hide from Today apart.
    private func eventSections(_ event: UnifiedCalendarEvent) -> [MuesliActionSection] {
        var joinActions: [MuesliAction] = []
        let primary = eventPrimary(event)
        if let meetingURL = event.meetingURL {
            if case .join(let armed) = primary {
                joinActions.append(MuesliAction(id: "join-armed", title: armed.buttonLabel, symbol: armed.symbolName,
                                                shortcut: .returnKey) { performJoinAction(armed, for: event, meetingURL: meetingURL) })
            }
            let alternatives = TodayEventPrimary.alternatives(hasMeetingURL: true,
                                                              joinDefault: appState.config.meetingJoinDefaultAction,
                                                              isRecordingBusy: isRecordingBusy)
            for alternative in alternatives {
                joinActions.append(MuesliAction(id: "join-\(alternative.buttonLabel)", title: alternative.buttonLabel,
                                                symbol: alternative.symbolName) {
                    performJoinAction(alternative, for: event, meetingURL: meetingURL)
                })
            }
        }
        let mode = eventCaptureMode(event)
        joinActions.append(MuesliAction(id: "capture-mode", title: MeetingCaptureModeControl.switchTitle(from: mode),
                                        symbol: MeetingCaptureModeControl.symbol(for: mode.toggled),
                                        shortcut: MeetingsBottomEdge.captureModeShortcut) {
            setCaptureMode(mode.toggled, for: event)
        })
        var addActions: [MuesliAction] = [
            MuesliAction(id: "add", title: "Add to meetings", symbol: "plus.square",
                         shortcut: primary == .addToMeetings ? .returnKey : nil) {
                controller.createMeetingFromCalendarEvent(event, folderID: nil)
                showToast("Added \(event.title)")
            },
        ]
        if !appState.folders.isEmpty {
            addActions.append(MuesliAction(id: "add-folder", title: "Add to folder", symbol: "folder.badge.plus",
                                           shortcut: MeetingsBottomEdge.moveShortcut,
                                           children: folderSections(selected: nil, includesUnfiled: false) { folderID, name in
                controller.createMeetingFromCalendarEvent(event, folderID: folderID)
                showToast("Added to \(name)")
            }))
        }
        let hideActions = [
            MuesliAction(id: "hide", title: "Hide from Today", symbol: "eye.slash") {
                MuesliMotion.perform(.easeOut(duration: 0.2)) { controller.hideCalendarEvent(event) }
            },
        ]
        return [
            MuesliActionSection(id: "event", title: event.title, actions: joinActions),
            MuesliActionSection(id: "event-add", actions: addActions),
            MuesliActionSection(id: "event-hide", actions: hideActions),
        ]
    }

    private func screenActions() -> [MuesliAction] {
        let busy = appState.isMeetingRecording || appState.isMeetingStarting
        var actions = [
            MuesliAction(id: "new", title: "New meeting", symbol: "person.wave.2",
                         shortcut: MeetingsBottomEdge.newMeetingShortcut, isEnabled: !busy) {
                controller.startQuickNoteMeeting(folderID: appState.selectedFolderID)
            },
            MeetingsActivityActions.ask(scope: .meetings) { controller.showMeetingChatWindow() },
            MuesliAction(id: "import-audio", title: "Import audio file…", symbol: "square.and.arrow.down",
                         isEnabled: !busy) { controller.importAudioFile(folderID: appState.selectedFolderID) },
            MuesliAction(id: "import-granola", title: "Import from Granola…", symbol: "tray.and.arrow.down",
                         isEnabled: !busy) {
                NewFeatureDiscovery.shared.markUsed(.granolaImport)
                isGranolaImportPresented = true
            },
            MuesliAction(id: "templates", title: "Meeting templates…", symbol: "square.and.pencil") {
                controller.showMeetingTemplatesManager()
            },
            MeetingsActivityActions.showActivity(current: .meetings) { appState.meetingsActivity = $0 },
            MuesliAction(id: "people", title: "Show people", symbol: "person.2") { chrome.showsPeople = true },
            MeetingsActivityActions.openInsights { controller.openInsights(section: .meetings) },
            DashboardICloudSyncAction.make(appState: appState, controller: controller),
        ]
        if emptyStateHasFilters {
            actions.append(MuesliAction(id: "clear", title: "Clear filters", symbol: "xmark.circle") { clearMeetingFilters() })
        }
        return actions
    }

    /// The folder page of a move: the shared folder list, Unfiled, the folder paths and New folder….
    private func folderSections(
        selected: Int64?,
        includesUnfiled: Bool = true,
        onPick: @escaping (Int64?, String) -> Void,
        onCreate: (() -> Void)? = nil
    ) -> [MuesliActionSection] {
        MuesliFolderSections.sections(idPrefix: "meeting-folder", folders: appState.folders, selected: selected,
                                      includesUnfiled: includesUnfiled, onPick: onPick, onNewFolder: onCreate)
    }

    // MARK: - 5. ACTION PANEL AND BAR

    private func actionPanelOverlay(_ context: ListContext) -> some View {
        let root = actionSections(context)
        return ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { closeActionPanel() }
                .accessibilityHidden(true)
            MuesliActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: { run($0) }
            )
            .padding(.trailing, rem(8))
            .padding(.bottom, rem(6))
        }
        .onChange(of: panel.query) { _, _ in panel.selection = nil }
    }

    private func barContent(_ context: ListContext) -> MeetingsActionBarContent {
        MeetingsActionBarContent(
            title: currentScopeName,
            detail: barDetail(meetingCount: context.meetingCount),
            toast: toast,
            hintLabel: context.showsGroupingHint ? "Group by" : nil,
            hintShortcut: context.showsGroupingHint ? MeetingsBottomEdge.groupingShortcut : nil,
            secondaryLabel: context.selectedMeeting == nil ? nil : "Move",
            secondaryShortcut: context.selectedMeeting == nil ? nil : MeetingsBottomEdge.moveShortcut,
            primaryLabel: context.selection.flatMap {
                primaryAction(for: $0, meeting: context.selectedMeeting, event: context.selectedEvent)?.label
            }
        )
    }

    private func barDetail(meetingCount: Int) -> String {
        var parts = ["\(meetingCount) meeting\(meetingCount == 1 ? "" : "s")"]
        if selectedFilter != .all { parts.append(selectedFilter.label) }
        if selectedSort != .newestFirst { parts.append(selectedSort.label) }
        if appState.meetingOriginFilter != .all { parts.append(appState.meetingOriginFilter.label) }
        return parts.joined(separator: " · ")
    }

    private func run(_ action: MuesliAction) {
        guard let action = panel.run(action) else { return }
        titleQueryFocused = true
        action.perform()
    }

    private func toggleActionPanel() {
        if panel.isOpen { closeActionPanel() } else { openActionPanel() }
    }

    private func openActionPanel() {
        chrome.chatPanelOpen = false
        panel.open()
        if let openPanelQuery { panel.query = openPanelQuery }
    }

    private func closeActionPanel() {
        panel.close()
        titleQueryFocused = true
    }

    private func toggleChatPanel() {
        panel.close()
        chrome.toggleChatPanel()
        // The composer takes the caret as it opens; the search field takes it back on close.
        titleQueryFocused = !chrome.chatPanelOpen
    }

    private func showToast(_ text: String) {
        toast = text
        toastGeneration &+= 1
        let generation = toastGeneration
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if toastGeneration == generation { toast = nil }
        }
    }

    // MARK: - 6. KEYBOARD

    private func handleKey(_ command: MuesliListCommand, focus: MuesliKeyRouting.Focus, context: ListContext) -> Bool {
        if MuesliContextMenuCoordinator.isAnyOpen { return false }
        if panel.isOpen { return handlePanelKey(command, root: actionSections(context)) }
        switch command {
        case .moveUp, .moveDown:
            guard !context.order.isEmpty else { return false }
            let next = MuesliListSelection.moved(context.selection, in: context.order, by: command == .moveUp ? -1 : 1)
            listSelection = next
            scrollTarget = next
            return true
        case .activate:
            switch MeetingsListLogic.activation(for: command, selection: context.selection) {
            case .toggleFinishedDisclosure:
                guard let today = context.today else { return false }
                toggleFinishedGroup(day: today.day, context: context)
                return true
            case .activateSelection:
                guard let selection = context.selection else { return false }
                runPrimary(selection, context: context)
                return true
            case .none:
                return false
            }
        case .escape:
            if chrome.chatPanelOpen { chrome.chatPanelOpen = false; titleQueryFocused = true; return true }
            if !titleQuery.isEmpty { titleQuery = ""; return true }
            return false
        case .itemMenu:
            guard let itemID = menuItemID(context.selection) else { return false }
            return MuesliSecondaryClickRegistry.shared.trigger(itemID: itemID)
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }
            if focus == .multiLineEditor { return false }
            if shortcut == MeetingsBottomEdge.actionsShortcut { toggleActionPanel(); return true }
            if shortcut == MeetingsBottomEdge.todayShortcut {
                guard let next = MeetingsListLogic.nextMeetingItem(in: context.order, today: context.today, now: fixedNow ?? Date()) else { return false }
                if next.expandsFinished, let today = context.today {
                    setFinishedExpanded(true, day: today.day, context: context)
                }
                listSelection = next.item
                return true
            }
            if MeetingsListLogic.activation(for: command, selection: context.selection) == .toggleFinishedDisclosure {
                guard let today = context.today else { return false }
                toggleFinishedGroup(day: today.day, context: context)
                return true
            }
            guard let action = MuesliActionPanelLogic.action(for: shortcut, in: actionSections(context)) else { return false }
            run(action)
            return true
        }
    }

    private func handlePanelKey(_ command: MuesliListCommand, root: [MuesliActionSection]) -> Bool {
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return true
        case .activate:
            let current = panel.selectedID(root: root)
            if let action = MuesliActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
                run(action)
            }
            return true
        case .escape:
            panel.back()
            if !panel.isOpen { titleQueryFocused = true }
            return true
        case .itemMenu:
            return false
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.actionsShortcut { closeActionPanel(); return true }
            if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }
            guard let action = MuesliActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
            run(action)
            return true
        }
    }

    // MARK: - 7. JOIN

    private func performJoinAction(
        _ action: MeetingJoinDefaultAction,
        for event: UnifiedCalendarEvent,
        meetingURL: URL
    ) {
        let now = Date()
        guard TodayCardActionLogic.allowsJoinActivation(
            lastJoinActivation,
            eventID: event.id,
            now: now,
            interval: NSEvent.doubleClickInterval
        ) else { return }
        lastJoinActivation = TodayCardJoinActivation(eventID: event.id, at: now)
        // Both transcribe actions must carry calendar occurrence identity: it is
        // what keeps the calendar title (MeetingSession.calendarTitleCandidate)
        // and what createMeetingFromCalendarEvent dedupes against. Without it
        // the same event can end up as two meetings.
        switch action {
        case .joinAndRecord:
            controller.joinAndRecord(
                title: event.title,
                meetingURL: meetingURL,
                endDate: event.endDate,
                calendarOccurrence: event.resolvedCalendarOccurrence
            )
        case .joinOnly:
            controller.joinOnly(meetingURL: meetingURL, endDate: event.endDate)
        case .recordOnly:
            controller.recordOnly(
                title: event.title,
                meetingURL: meetingURL,
                endDate: event.endDate,
                calendarOccurrence: event.resolvedCalendarOccurrence
            )
        }
    }

    // MARK: - 8. EMPTY STATE

    private var availableFilters: [MeetingBrowserFilter] {
        MeetingBrowserLogic.availableFilters(for: scopedMeetings)
    }

    private var emptyState: some View {
        MuesliEmptyState(
            symbol: appState.selectedFolderID == nil ? "person.2.wave.2" : "folder",
            title: emptyStateTitle,
            detail: emptyStateInstruction
        ) {
            emptyStateActions
        }
        .padding(.vertical, MuesliTheme.spacing32)
        .frame(maxWidth: .infinity)
    }

    // Filters that hide every meeting make the empty state an undo, not a dead end.
    private var emptyStateHasFilters: Bool {
        !titleQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || appState.meetingOriginFilter != .all
            || selectedFilter != .all
    }

    private var emptyStateActions: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            if MeetingBrowserLogic.emptyStateActions(hasFilters: emptyStateHasFilters).contains(.clearFilters) {
                Button { clearMeetingFilters() } label: {
                    emptyStateActionLabel("Clear filters")
                }
                .buttonStyle(.muesli(.secondary))
            } else {
                Button {
                    controller.startQuickNoteMeeting(folderID: appState.selectedFolderID)
                } label: {
                    emptyStateActionLabel("New meeting")
                }
                .buttonStyle(.muesli(.secondary))
                .disabled(appState.isMeetingRecording || appState.isMeetingStarting)

                Button {
                    controller.importAudioFile(folderID: appState.selectedFolderID)
                } label: {
                    emptyStateActionLabel("Import audio")
                }
                .buttonStyle(.muesli(.secondary))
            }
        }
    }

    private func emptyStateActionLabel(_ title: String) -> some View {
        Text(title)
            .font(MuesliTheme.font(size: 12, weight: .semibold))
            .padding(.horizontal, MuesliTheme.spacing12)
            .frame(minHeight: rem(28))
    }

    private func clearMeetingFilters() {
        selectedFilter = .all
        titleQuery = ""
        controller.filterMeetings(origin: .all)
    }

    private var emptyStateTitle: String {
        switch appState.meetingOriginFilter {
        case .thisMac:
            return "No meetings from this Mac"
        case .fromIPhone:
            return "No meetings from iPhone"
        case .all:
            return appState.selectedFolderID == nil ? "No meetings yet" : "No meetings in this folder"
        }
    }

    private var emptyStateInstruction: String {
        if !titleQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Try another title, source, time range, or folder."
        }
        if emptyStateHasFilters {
            return "Try another source, time range, or folder."
        }
        return appState.selectedFolderID == nil
            ? "Start a new meeting with Command-N or import a recording to create your first meeting note."
            : "Choose another folder or move a meeting here with Move to folder in Actions."
    }

    // MARK: - 9. TODAY CARD ACTION

    /// The row action a Today card's footer shows for its state, shared by the live Stop row
    /// and the upcoming join or Add to meetings row.
    private func todayCardRowAction(for card: TodayCard) -> TodayCardRowAction? {
        TodayCardActionLogic.resolve(
            kind: card.kind,
            hasMeetingURL: card.event?.meetingURL != nil,
            joinDefault: appState.config.meetingJoinDefaultAction,
            isRecordingBusy: isRecordingBusy
        )
    }

    /// Runs the action a Today card's footer row resolved to. Stop asks through the shared
    /// warning first; a join or Add to meetings reaches the same entry points Return uses.
    private func runTodayAction(_ action: TodayCardAction, for card: TodayCard, context: ListContext) {
        switch action {
        case .stop:
            controller.requestStopMeetingRecording()
        case .join(let joinAction):
            guard let event = card.event, let meetingURL = event.meetingURL else { return }
            performJoinAction(joinAction, for: event, meetingURL: meetingURL)
        case .addToMeetings:
            guard let event = card.event else { return }
            controller.createMeetingFromCalendarEvent(event, folderID: nil)
            showToast("Added \(event.title)")
        case .none:
            select(.today(card.id), context: context)
        }
    }
    // MARK: - 10. FOLDER BROWSER

    /// One render's worth of folder browser facts, computed once per body and handed to the
    /// drawing helpers and the keyboard handler.
    private struct FolderContext {
        let now: Date
        let location: MeetingsFolderLocation
        let settings: FolderBrowserSettings
        let summaries: [FolderSummary]
        let entries: FolderBrowserEntries
        /// The list view's outline rows, empty in the other views.
        let listRows: [FolderBrowserLogic.ListRow]
        /// What the current view shows in order: the selection, arrows and type-to-select walk it.
        let visibleItems: [FolderBrowserItem]
        let selection: FolderBrowserItem?
        let meetingsByID: [Int64: FolderMeetingRow]
        let locationTitle: String
        let locationSymbol: String
        let selectedMeeting: MeetingRecord?
        let selectedFolder: FolderSummary?
    }

    /// One tile in the icon grid: a folder summary or a meeting.
    private struct FolderGridItem: Identifiable {
        let id: String
        let item: FolderBrowserItem
        let folder: FolderSummary?
        let meeting: FolderMeetingRow?
    }

    private var effectiveFolderLocation: MeetingsFolderLocation {
        folderRenderState?.location ?? appState.folderBrowserLocation
    }

    private var folderBrowserStore: FolderBrowserStore {
        MeetingsFolderBrowserMemory.decode(folderBrowserStored)
    }

    private func folderSettings(for location: MeetingsFolderLocation) -> FolderBrowserSettings {
        var settings = MeetingsFolderBrowserMemory.settings(for: location, in: folderBrowserStore)
        if let preset = folderRenderState {
            if let view = preset.view { settings.view = view }
            if let sort = preset.sort { settings.sort = sort }
            if let iconSize = preset.iconSize { settings.iconSize = iconSize }
        }
        return settings
    }

    private func saveFolderSettings(_ change: (inout FolderBrowserSettings) -> Void) {
        let location = effectiveFolderLocation
        folderBrowserStored = MeetingsFolderBrowserMemory.encode(
            MeetingsFolderBrowserMemory.updating(folderBrowserStore, location: location, change))
    }

    private func setFolderView(_ view: FolderBrowserViewMode) {
        saveFolderSettings { $0.view = view }
    }

    private func setFolderSort(_ sort: FolderSort) {
        saveFolderSettings { $0.sort = sort }
    }

    private func setFolderIconSize(_ size: FolderIconSize) {
        saveFolderSettings { $0.iconSize = size }
    }

    private func useFolderSettingsAsDefaults() {
        let location = effectiveFolderLocation
        folderBrowserStored = MeetingsFolderBrowserMemory.encode(
            MeetingsFolderBrowserMemory.usingAsDefaults(folderBrowserStore, location: location))
        showToast("View defaults saved")
    }

    private func folderLocationTitle(_ location: MeetingsFolderLocation) -> String {
        switch location {
        case .library: return "Meetings"
        case .unfiled: return "Unfiled"
        case .folder(let id): return appState.folders.first { $0.id == id }?.name ?? "Folder"
        }
    }

    private func folderLocationSymbol(_ location: MeetingsFolderLocation) -> String {
        switch location {
        case .library: return "person.wave.2"
        case .unfiled: return "tray"
        case .folder: return "folder"
        }
    }

    private var folderSearchPlaceholder: String {
        let location = effectiveFolderLocation
        let query = titleQuery.isEmpty
        switch location {
        case .library: return query ? "Search meetings and folders…" : "Search meetings…"
        case .folder(let id): return query ? "Search \(appState.folders.first { $0.id == id }?.name ?? "folder")…" : "Search meetings…"
        case .unfiled: return query ? "Search Unfiled…" : "Search meetings…"
        }
    }

    private func folderGridID(_ item: FolderBrowserItem) -> String {
        switch item {
        case .folder(let id): return "folder-\(id)"
        case .unfiled: return "unfiled"
        case .meeting(let id): return "meeting-\(id)"
        }
    }

    private func makeFolderContext() -> FolderContext {
        let now = fixedNow ?? Date()
        let location = effectiveFolderLocation
        let settings = folderSettings(for: location)
        let summaries = FolderSummaryLogic.summaries(
            meetings: appState.folderBrowserMeetings,
            folders: appState.folders,
            participants: appState.meetingPeopleByMeeting,
            now: now
        )
        let entries = FolderBrowserLogic.entries(
            location: location,
            folders: appState.folders,
            summaries: summaries,
            meetings: appState.folderBrowserMeetings,
            query: titleQuery,
            sort: settings.sort
        )
        let listRows = settings.view == .list
            ? FolderBrowserLogic.listRows(entries: entries, folders: appState.folders, summaries: summaries,
                                          expanded: folderExpanded, sort: settings.sort)
            : []
        let items = FolderBrowserLogic.visibleItems(view: settings.view, entries: entries, rows: listRows)
        let selection: FolderBrowserItem?
        if let preset = folderRenderState?.selection, items.contains(preset) {
            selection = preset
        } else if let stored = folderSelection, items.contains(stored) {
            selection = stored
        } else {
            selection = items.first
        }
        let byID = Dictionary(appState.folderBrowserMeetings.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var selectedMeeting: MeetingRecord?
        if case .meeting(let id)? = selection {
            selectedMeeting = appState.meetingRows.first { $0.id == id } ?? controller.meeting(id: id)
        }
        let selectedFolder: FolderSummary? = selection.flatMap { FolderBrowserLogic.summary(for: $0, in: summaries) }
        return FolderContext(
            now: now,
            location: location,
            settings: settings,
            summaries: summaries,
            entries: entries,
            listRows: listRows,
            visibleItems: items,
            selection: selection,
            meetingsByID: byID,
            locationTitle: folderLocationTitle(location),
            locationSymbol: folderLocationSymbol(location),
            selectedMeeting: selectedMeeting,
            selectedFolder: selectedFolder
        )
    }

    private func folderMainWidth(_ width: CGFloat, showsPane: Bool) -> CGFloat {
        width - (showsPane ? rem(MeetingsListLogic.detailPaneWidth) + 1 : 0)
    }

    private var folderBrowserPage: some View {
        let context = makeFolderContext()
        let crumbs = FolderBrowserLogic.crumbs(
            location: context.location,
            selection: context.selection,
            folders: appState.folders,
            summaries: context.summaries,
            meetings: appState.folderBrowserMeetings
        )
        let columns = FolderBrowserLogic.columns(
            location: context.location,
            folders: appState.folders,
            summaries: context.summaries,
            meetings: appState.folderBrowserMeetings,
            query: titleQuery,
            sort: context.settings.sort
        )
        let overview = folderTodayOverview(now: context.now, location: context.location)
        return GeometryReader { proxy in
            let width = proxy.size.width
            let showsPane = MeetingsListLogic.showsDetailPane(width: width)
            let mainWidth = folderMainWidth(width, showsPane: showsPane)
            VStack(spacing: 0) {
                searchRow(folderTools: true, compactTools: width < rem(940))
                if let overview {
                    FolderBrowserTodayLine(
                        overview: overview,
                        onJoinNext: { _ = folderJoinNext(context: context) },
                        onShowToday: { grouping = .date }
                    )
                }
                FolderBrowserLocationRow(
                    title: context.locationTitle,
                    symbol: context.locationSymbol,
                    meta: FolderBrowserLogic.locationMeta(
                        location: context.location, summaries: context.summaries,
                        folders: appState.folders, totalMeetings: appState.totalMeetingCount),
                    canGoBack: appState.folderBrowserHistory.canGoBack,
                    canGoForward: appState.folderBrowserHistory.canGoForward,
                    onBack: { folderStepBack() },
                    onForward: { folderStepForward() }
                )
                HStack(spacing: 0) {
                    folderBrowserMain(context: context, columns: columns, mainWidth: mainWidth, showsPane: showsPane)
                    if showsPane {
                        Rectangle().fill(MuesliTheme.listHairline).frame(width: 1)
                        folderPreviewPane(context: context)
                            .frame(width: rem(MeetingsListLogic.detailPaneWidth))
                    }
                }
                FolderBrowserPathBar(
                    crumbs: crumbs,
                    meta: FolderBrowserLogic.pathMeta(location: context.location, entries: context.entries,
                                                      selection: context.selection),
                    menuSections: { crumb in folderCrumbSections(crumb, context: context) },
                    showsSizeSlider: context.settings.view == .icons,
                    iconSize: Binding(
                        get: { context.settings.iconSize },
                        set: { setFolderIconSize($0) }
                    ),
                    onSliderFocusChange: { folderSliderFocused = $0 }
                )
            }
            .overlay(alignment: .bottomTrailing) {
                if panel.isOpen { folderActionPanelOverlay(context) }
            }
            .muesliKeyMonitor(
                isActive: true,
                editorShortcuts: [MeetingsBottomEdge.askShortcut],
                takesSideArrows: titleQuery.isEmpty && !panel.isOpen && !folderSliderFocused,
                onTypeSelect: { characters in
                    !folderSliderFocused && !panel.isOpen && folderTypeSelect(characters, context: context)
                }
            ) { command, focus in
                handleFolderKey(command, focus: focus, context: context, columns: columns)
            }
            .onChange(of: folderBarContent(context), initial: true) { _, content in
                chrome.bar = content
            }
            .onChange(of: chrome.primaryRequest) { _, _ in
                if let selection = context.selection { _ = folderOpen(selection, context: context) }
            }
            .onChange(of: chrome.actionsRequest) { _, _ in
                toggleActionPanel()
            }
            .onChange(of: chrome.secondaryRequest) { _, _ in
                _ = folderGoEnclosing(context: context)
            }
            .onChange(of: chrome.hintRequest) { _, _ in
                setFolderView(context.settings.view.toggled)
            }
            .onChange(of: width) { _, _ in
                folderGridColumns = FolderBrowserLogic.gridColumns(
                    width: max(mainWidth - rem(32), rem(96)), iconSize: context.settings.iconSize)
            }
            .onChange(of: context.settings.iconSize) { _, size in
                folderGridColumns = FolderBrowserLogic.gridColumns(
                    width: max(mainWidth - rem(32), rem(96)), iconSize: size)
            }
            .onAppear {
                folderGridColumns = FolderBrowserLogic.gridColumns(
                    width: max(mainWidth - rem(32), rem(96)), iconSize: context.settings.iconSize)
                if let preset = folderRenderState {
                    if let location = preset.location, location != appState.folderBrowserLocation {
                        controller.openFolderBrowser(location)
                    }
                    if let query = preset.query { titleQuery = query }
                    if let selection = preset.selection { folderSelection = selection }
                    folderExpanded = preset.expanded ?? []
                }
                titleQueryFocused = true
                if let presetSearch { titleQuery = presetSearch }
                switch openPanelOnAppear {
                case .actions: openActionPanel()
                case .chat: toggleChatPanel()
                case .none: break
                }
                chrome.bar = folderBarContent(context)
            }
            .onDisappear {
                chrome.chatPanelOpen = false
            }
            .onChange(of: chrome.chatPanelOpen) { _, open in
                if !open && !panel.isOpen { titleQueryFocused = true }
            }
            .onChange(of: appState.folderBrowserLocation) { _, _ in
                folderSelection = nil
                folderExpanded = []
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSLocale.currentLocaleDidChangeNotification)) { _ in
            localeChangeVersion &+= 1
        }
        .alert("Rename meeting", isPresented: Binding(get: { renameTarget != nil }, set: { if !$0 { renameTarget = nil } })) {
            TextField("Meeting title", text: $renameText)
            Button("Rename") {
                let title = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                if let meeting = renameTarget, !title.isEmpty, title != meeting.title {
                    controller.updateMeetingTitle(id: meeting.id, title: title)
                    showToast("Renamed to \(title)")
                }
                renameTarget = nil
            }
            Button("Cancel", role: .cancel) { renameTarget = nil }
        }
        .alert("Delete Meeting", isPresented: Binding(get: { deleteTarget != nil }, set: { if !$0 { deleteTarget = nil } })) {
            Button("Delete", role: .destructive) {
                if let meeting = deleteTarget {
                    controller.deleteMeeting(id: meeting.id)
                    showToast("Deleted \(meeting.title)")
                }
                deleteTarget = nil
            }
            Button("Cancel", role: .cancel) { deleteTarget = nil }
        } message: {
            Text("Are you sure you want to delete this meeting? Saved notes, transcript, and any retained recording will be removed.")
        }
        .alert("New Folder", isPresented: Binding(get: { newFolderTarget != nil }, set: { if !$0 { newFolderTarget = nil } })) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") {
                let name = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                if let meeting = newFolderTarget, !name.isEmpty {
                    controller.createFolderAndMoveMeeting(name: name, meetingID: meeting.id)
                    showToast("Moved to \(name)")
                }
                newFolderTarget = nil
            }
            Button("Cancel", role: .cancel) { newFolderTarget = nil }
        } message: {
            Text("Create a new folder and move this meeting into it.")
        }
    }

    @ViewBuilder
    private func folderBrowserMain(context: FolderContext, columns: [FolderBrowserColumn],
                                   mainWidth: CGFloat, showsPane: Bool) -> some View {
        switch context.settings.view {
        case .icons:
            folderIconGrid(context: context)
        case .list:
            folderListView(context: context, mainWidth: mainWidth)
        case .columns:
            FolderBrowserColumnView(
                columns: columns,
                selection: context.selection,
                now: context.now,
                onNavigate: { folderNavigate(to: $0) },
                onSelect: { folderSelection = $0 },
                onOpenMeeting: { controller.showMeetingDocument(id: $0) },
                availableWidth: mainWidth
            )
        }
    }

    @ViewBuilder
    private func folderPreviewPane(context: FolderContext) -> some View {
        if let meeting = context.selectedMeeting {
            MeetingsDetailPane(
                meeting: meeting,
                event: nil,
                folders: appState.folders,
                controller: controller,
                onCopySummary: { copySummary($0) }
            )
        } else if let folder = context.selectedFolder {
            FolderSummaryDetail(summary: folder, now: context.now) { id in
                controller.showMeetingDocument(id: id)
            }
        } else {
            Text("Nothing selected")
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textTertiary)
                .padding(.horizontal, rem(18))
                .padding(.vertical, rem(16))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(MuesliTheme.backgroundBase)
        }
    }

    // MARK: FOLDER ICON VIEW

    private func folderGridItems(_ context: FolderContext) -> [FolderGridItem] {
        var items: [FolderGridItem] = []
        for folder in context.entries.folders {
            let key: FolderBrowserItem = folder.id.map { .folder($0) } ?? .unfiled
            items.append(FolderGridItem(id: folderGridID(key), item: key, folder: folder, meeting: nil))
        }
        if let unfiled = context.entries.unfiled {
            items.append(FolderGridItem(id: "unfiled", item: .unfiled, folder: unfiled, meeting: nil))
        }
        return items
    }

    private func folderMeetingGridItems(_ context: FolderContext) -> [FolderGridItem] {
        context.entries.meetings.map { meeting in
            FolderGridItem(id: "meeting-\(meeting.id)", item: .meeting(meeting.id), folder: nil, meeting: meeting)
        }
    }

    @ViewBuilder
    private func folderIconGrid(context: FolderContext) -> some View {
        let folderWidth = context.settings.iconSize.width
        let cellWidth = context.settings.iconSize.cellWidth
        let meetingWidth: CGFloat = folderWidth >= 120 ? 84 : (folderWidth >= 64 ? 56 : 40)
        let folderItems = folderGridItems(context)
        let meetingItems = folderMeetingGridItems(context)
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: rem(14)) {
                    if context.entries.isEmpty {
                        folderEmptyState(context: context)
                    } else {
                        if !folderItems.isEmpty {
                            if !context.entries.folders.isEmpty {
                                folderSectionLabel("Folders", count: context.entries.folders.count, note: nil)
                            }
                            MuesliTileGrid(
                                items: folderItems,
                                selection: Binding(
                                    get: { context.selection.map { folderGridID($0) } },
                                    set: { id in if let id, let item = folderItems.first(where: { $0.id == id }) { folderSelection = item.item } }
                                ),
                                columns: folderGridColumns,
                                itemWidth: cellWidth,
                                spacing: rem(4),
                                rowSpacing: rem(14),
                                accessibilityLabel: { item in
                                    item.folder.map { FolderBrowserLogic.tileAccessibilityLabel($0, now: context.now) } ?? ""
                                },
                                media: { item, state in
                                    if let folder = item.folder {
                                        FolderTile(summary: folder, width: folderWidth, state: state)
                                    }
                                },
                                label: { item, state in
                                    if let folder = item.folder {
                                        FolderTileLabel(text: folder.name, state: state)
                                    }
                                },
                                meta: { item, _ in
                                    if let folder = item.folder {
                                        FolderTileMeta(text: FolderBrowserLogic.tileInfoLabel(folder))
                                    }
                                },
                                onOpen: { item in _ = folderOpen(item.item, context: context) }
                            )
                        }
                        if !meetingItems.isEmpty {
                            folderSectionLabel(
                                "Meetings", count: meetingItems.count,
                                note: context.entries.folders.isEmpty ? "Sorted by \(context.settings.sort.key.label.lowercased())" : nil)
                            MuesliTileGrid(
                                items: meetingItems,
                                selection: Binding(
                                    get: { context.selection.map { folderGridID($0) } },
                                    set: { id in if let id, let item = meetingItems.first(where: { $0.id == id }) { folderSelection = item.item } }
                                ),
                                columns: folderGridColumns,
                                itemWidth: cellWidth,
                                spacing: rem(4),
                                rowSpacing: rem(14),
                                accessibilityLabel: { item in
                                    guard let meeting = item.meeting else { return "" }
                                    let date = MeetingBrowserLogic.parseDate(meeting.startTime)
                                    let when = date.map { FolderBrowserLogic.shortDate($0, now: context.now) } ?? ""
                                    return "\(meeting.title), \(when)"
                                },
                                media: { item, state in
                                    if let meeting = item.meeting {
                                        MeetingThumbnail(duration: meeting.durationSeconds, width: meetingWidth, state: state)
                                    }
                                },
                                label: { item, state in
                                    if let meeting = item.meeting {
                                        FolderTileLabel(text: meeting.title, state: state)
                                    }
                                },
                                meta: { item, _ in
                                    if let meeting = item.meeting {
                                        let date = MeetingBrowserLogic.parseDate(meeting.startTime)
                                        FolderTileMeta(text: date.map { FolderBrowserLogic.shortDate($0, now: context.now) } ?? "")
                                    }
                                },
                                onOpen: { item in _ = folderOpen(item.item, context: context) }
                            )
                        }
                    }
                }
                .padding(.horizontal, rem(16))
                .padding(.top, rem(14))
                .padding(.bottom, rem(24))
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            // The arrows and type-to-select can land on a tile below the fold.
            .onChange(of: context.selection) { _, selected in
                if let selected { proxy.scrollTo(folderGridID(selected)) }
            }
        }
    }

    private func folderSectionLabel(_ title: String, count: Int, note: String?) -> some View {
        HStack(spacing: rem(6)) {
            Text(title.uppercased())
                .font(MuesliTheme.font(size: 11, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(MuesliTheme.textTertiary)
            Text("\(count)")
                .font(MuesliTheme.font(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textTertiary)
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: 1)
            if let note {
                Text(note)
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .lineLimit(1)
            }
        }
        .frame(height: rem(20))
    }

    @ViewBuilder
    private func folderEmptyState(context: FolderContext) -> some View {
        let searching = !titleQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        MuesliEmptyState(
            symbol: searching ? "magnifyingglass" : (context.location == .library ? "folder" : "tray"),
            title: searching ? "No meetings match" : (context.location == .library ? "No folders yet" : "Empty folder"),
            detail: searching
                ? "Try another title."
                : (context.location == .library
                    ? "Create a folder in the sidebar or move a meeting into one."
                    : "Nothing is filed here yet.")
        ) { EmptyView() }
        .padding(.vertical, MuesliTheme.spacing32)
        .frame(maxWidth: .infinity)
    }

    // MARK: FOLDER LIST VIEW

    @ViewBuilder
    private func folderListView(context: FolderContext, mainWidth: CGFloat) -> some View {
        let layout = MuesliInlineTableLayout.layout(
            FolderBrowserLogic.listColumns,
            tableWidth: max(mainWidth - rem(16), rem(240)),
            scale: MuesliTheme.zoom.factor)
        let rows = context.listRows
        let activeColumn = FolderListColumn.allCases.first { $0.sortKey == context.settings.sort.key }
        VStack(spacing: 0) {
            MuesliTableHeader(
                layout: layout,
                activeKey: activeColumn,
                ascending: context.settings.sort.ascending,
                onSort: { column in
                    setFolderSort(FolderBrowserLogic.headerClick(column.sortKey, current: context.settings.sort))
                }
            )
            if rows.isEmpty {
                ScrollView { folderEmptyState(context: context) }
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: rem(1)) {
                            ForEach(rows) { row in
                                FolderBrowserListRowView(
                                    row: row,
                                    layout: layout,
                                    now: context.now,
                                    isSelected: context.selection == row.item,
                                    onSelect: { folderSelection = row.item },
                                    onOpen: { _ = folderOpen(row.item, context: context) },
                                    onToggleDisclosure: {
                                        if let id = row.summary?.id { toggleFolderExpanded(id) }
                                    }
                                )
                                .id(row.id)
                            }
                        }
                        .padding(.vertical, rem(4))
                    }
                    .onChange(of: context.selection) { _, selected in
                        if let selected { proxy.scrollTo(folderGridID(selected)) }
                    }
                }
            }
        }
        .padding(.horizontal, rem(8))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func toggleFolderExpanded(_ id: Int64) {
        if folderExpanded.contains(id) {
            folderExpanded.remove(id)
            // Folding a folder away hides its subfolders, so a selection inside moves up to it
            // rather than jumping to the top of the list.
            if case .folder(let selected)? = folderSelection, selected != id,
               FolderBrowserLogic.ancestorChain(of: selected, in: appState.folders).contains(where: { $0.id == id }) {
                folderSelection = .folder(id)
            }
        } else {
            folderExpanded.insert(id)
        }
    }

    // MARK: FOLDER NAVIGATION AND TOOLBAR

    private func folderNavigate(to location: MeetingsFolderLocation) {
        folderSelection = nil
        folderExpanded = []
        folderTypePrefix = ""
        controller.openFolderBrowser(location)
    }

    private func folderStepBack() {
        folderSelection = nil
        folderExpanded = []
        controller.folderBrowserBack()
    }

    private func folderStepForward() {
        folderSelection = nil
        folderExpanded = []
        controller.folderBrowserForward()
    }

    private func folderGoEnclosing(context: FolderContext) -> Bool {
        guard let up = FolderBrowserLogic.enclosing(of: context.location, folders: appState.folders) else {
            return false
        }
        let cameFrom = context.location
        folderNavigate(to: up)
        if case .folder(let id) = cameFrom { folderSelection = .folder(id) }
        return true
    }

    private func folderOpen(_ item: FolderBrowserItem, context: FolderContext) -> Bool {
        switch item {
        case .folder(let id):
            folderNavigate(to: .folder(id))
            return true
        case .unfiled:
            folderNavigate(to: .unfiled)
            return true
        case .meeting(let id):
            controller.showMeetingDocument(id: id)
            return true
        }
    }

    private func folderCrumbSections(_ crumb: FolderBrowserCrumb, context: FolderContext) -> [MuesliActionSection] {
        let choices = FolderBrowserLogic.menuChoices(
            for: crumb, location: context.location, folders: appState.folders, summaries: context.summaries)
        guard !choices.isEmpty else { return [] }
        let actions = choices.map { choice in
            MuesliAction(
                id: "crumb-\(folderGridID(folderItem(for: choice.location)))",
                title: choice.title,
                symbol: choice.location == .unfiled ? "tray" : "folder",
                isChosen: choice.isChosen
            ) {
                folderNavigate(to: choice.location)
            }
        }
        return [MuesliActionSection(id: "crumb-\(crumb.id)-folders",
                                    title: crumb.kind == .root ? "Meetings" : crumb.title,
                                    actions: actions)]
    }

    private func folderItem(for location: MeetingsFolderLocation) -> FolderBrowserItem {
        switch location {
        case .library: return .unfiled
        case .folder(let id): return .folder(id)
        case .unfiled: return .unfiled
        }
    }

    private var folderViewSwitch: some View {
        let settings = folderSettings(for: effectiveFolderLocation)
        return MuesliSegmentedSwitch(
            options: FolderBrowserViewMode.allCases,
            selection: Binding(get: { settings.view }, set: { setFolderView($0) }),
            accessibilityLabel: "View",
            selectedKind: .tinted,
            size: .compact,
            title: { _ in "" },
            symbol: { $0.symbol },
            accessibilityTitle: { $0.label }
        )
        .help("View: icons, list or columns (⌃⌘1, ⌃⌘2, ⌃⌘3)")
    }

    private func folderSortChip(compact: Bool) -> some View {
        let settings = folderSettings(for: effectiveFolderLocation)
        return MuesliSortChip(
            itemID: "folder-sort-chip",
            title: settings.sort.key.label,
            ascending: settings.sort.ascending,
            sections: folderSortMenuSections(settings.sort),
            compact: compact
        )
    }

    private func folderSortMenuSections(_ sort: FolderSort) -> [MuesliActionSection] {
        let keys = FolderSortKey.allCases.map { key in
            MuesliAction(
                id: "folder-sort-\(key.rawValue)",
                title: key.label,
                symbol: key.symbol,
                isChosen: sort.key == key
            ) {
                setFolderSort(FolderSort(key: key, ascending: key == sort.key ? sort.ascending : key.defaultAscending))
            }
        }
        let directions = [true, false].map { ascending in
            MuesliAction(
                id: "folder-order-\(ascending ? "asc" : "desc")",
                title: sort.key.directionLabel(ascending: ascending),
                symbol: ascending ? "arrow.up" : "arrow.down",
                isChosen: sort.ascending == ascending
            ) {
                setFolderSort(FolderSort(key: sort.key, ascending: ascending))
            }
        }
        return [
            MuesliActionSection(id: "sort-by", title: "Sort by", actions: keys),
            MuesliActionSection(id: "order", title: "Order", actions: directions),
        ]
    }

    // MARK: FOLDER ACTION PANEL AND BAR

    private func folderActionSections(context: FolderContext) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if let meeting = context.selectedMeeting {
            sections.append(contentsOf: meetingSections(meeting))
        }
        sections.append(MuesliActionSection(id: "view", title: "View", actions: folderViewActions(context)))
        sections.append(MuesliActionSection(id: "sort-by", title: "Sort by",
                                            actions: folderSortMenuSections(context.settings.sort).first?.actions ?? []))
        sections.append(MuesliActionSection(id: "order", title: "Order",
                                            actions: folderSortMenuSections(context.settings.sort).last?.actions ?? []))
        let sizes = FolderIconSize.allCases.map { size in
            MuesliAction(
                id: "folder-size-\(size.rawValue)",
                title: size.label,
                symbol: "square",
                isChosen: context.settings.iconSize == size
            ) {
                setFolderIconSize(size)
            }
        }
        sections.append(MuesliActionSection(id: "icon-size", title: "Icon size", actions: sizes))
        sections.append(MuesliActionSection(id: "defaults", actions: [
            MuesliAction(id: "folder-use-defaults", title: "Use as defaults", symbol: "pin") {
                useFolderSettingsAsDefaults()
            },
        ]))
        sections.append(MuesliActionSection(id: "screen", title: "Meetings", actions: screenActions()))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    private func folderViewActions(_ context: FolderContext) -> [MuesliAction] {
        var actions = FolderBrowserViewMode.allCases.map { mode in
            MuesliAction(
                id: "folder-view-\(mode.rawValue)",
                title: mode.label,
                symbol: mode.symbol,
                shortcut: mode.shortcut,
                isChosen: mode == context.settings.view
            ) {
                setFolderView(mode)
            }
        }
        actions.append(MuesliAction(id: "group-by-date", title: "Group by Date", symbol: "calendar",
                                    shortcut: MeetingsBottomEdge.groupingShortcut) {
            grouping = .date
        })
        actions.append(MuesliAction(id: "group-by-folder", title: "Group by Folder", symbol: MeetingsGrouping.folder.symbol,
                                    isChosen: true) {
            grouping = .folder
        })
        return actions
    }

    private func folderActionPanelOverlay(_ context: FolderContext) -> some View {
        let root = folderActionSections(context: context)
        return ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { closeActionPanel() }
                .accessibilityHidden(true)
            MuesliActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: { run($0) }
            )
            .padding(.trailing, rem(8))
            .padding(.bottom, rem(6))
        }
        .onChange(of: panel.query) { _, _ in panel.selection = nil }
    }

    private func folderBarContent(_ context: FolderContext) -> MeetingsActionBarContent {
        let enclosing = FolderBrowserLogic.enclosing(of: context.location, folders: appState.folders)
        let primary: String? = context.selection.map { item in
            switch item {
            case .meeting: return "Open meeting"
            case .folder, .unfiled: return "Open"
            }
        }
        return MeetingsActionBarContent(
            title: context.locationTitle,
            detail: FolderBrowserLogic.locationDetail(
                location: context.location, summaries: context.summaries,
                folders: appState.folders, totalMeetings: appState.totalMeetingCount),
            toast: toast,
            hintLabel: "View",
            hintShortcut: context.settings.view.shortcut,
            secondaryLabel: enclosing == nil ? nil : "Enclosing folder",
            secondaryShortcut: enclosing == nil ? nil : FolderBrowserLogic.enclosingShortcut,
            primaryLabel: primary
        )
    }

    // MARK: FOLDER TODAY LINE

    private func folderTodayOverview(now: Date, location: MeetingsFolderLocation) -> TodayOverview? {
        guard titleQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        switch location {
        case .library:
            return TodayOverviewLogic.overview(
                meetings: scopedMeetings,
                upcoming: appState.visibleUpcomingCalendarEvents,
                now: now,
                calendar: .current
            )
        case .folder:
            let overview = TodayOverviewLogic.overview(meetings: scopedMeetings, upcoming: [], now: now, calendar: .current)
            return overview.isEmpty ? nil : overview
        case .unfiled:
            let known = Set(appState.folders.map(\.id))
            let loose = appState.meetingRows.filter { meeting in
                guard let folderID = meeting.folderID else { return true }
                return !known.contains(folderID)
            }
            let overview = TodayOverviewLogic.overview(meetings: loose, upcoming: [], now: now, calendar: .current)
            return overview.isEmpty ? nil : overview
        }
    }

    private func folderJoinNext(context: FolderContext) -> Bool {
        let upcoming = context.location == .library ? appState.visibleUpcomingCalendarEvents : []
        let overview = TodayOverviewLogic.overview(
            meetings: scopedMeetings, upcoming: upcoming, now: context.now, calendar: .current)
        guard let card = overview.cards.first(where: { $0.kind == .live })
            ?? overview.cards.first(where: { $0.kind == .upcoming })
            ?? overview.cards.last else { return false }
        if let event = card.event {
            switch eventPrimary(event) {
            case .join(let action):
                guard let url = event.meetingURL else { return false }
                performJoinAction(action, for: event, meetingURL: url)
                return true
            case .addToMeetings:
                controller.createMeetingFromCalendarEvent(event, folderID: appState.selectedFolderID)
                showToast("Added \(event.title)")
                return true
            }
        }
        if case .meeting(let id) = card.id {
            controller.showMeetingDocument(id: id)
            return true
        }
        return false
    }

    // MARK: FOLDER KEYBOARD

    private func folderTypeSelect(_ characters: String, context: FolderContext) -> Bool {
        guard !characters.isEmpty,
              characters.allSatisfy({ $0.isLetter || $0.isNumber || $0 == " " }) else { return false }
        if Date().timeIntervalSince(folderTypeLastAt) > 1.0 { folderTypePrefix = "" }
        folderTypeLastAt = Date()
        folderTypePrefix += characters
        let items = context.visibleItems
        let titles = items.map { item -> String in
            switch item {
            case .folder(let id): return appState.folders.first { $0.id == id }?.name ?? ""
            case .unfiled: return "Unfiled"
            case .meeting(let id): return context.meetingsByID[id]?.title ?? ""
            }
        }
        let current = context.selection.flatMap { items.firstIndex(of: $0) }
        guard let index = FolderBrowserLogic.typeSelectIndex(titles: titles, prefix: folderTypePrefix, from: current) else {
            return true
        }
        folderSelection = items[index]
        return true
    }

    private func folderMove(_ offset: Int, context: FolderContext) -> Bool {
        switch context.settings.view {
        case .icons:
            return folderGridMove(offset < 0 ? .up : .down, context: context)
        case .list, .columns:
            let order = context.visibleItems
            guard !order.isEmpty else { return false }
            if let next = MuesliListSelection.moved(context.selection, in: order, by: offset) {
                folderSelection = next
            }
            return true
        }
    }

    /// One arrow move in icon view. The meetings start their own row under the folders, so Down
    /// from the last folder row lands on the meeting below it rather than a tile further on.
    private func folderGridMove(_ direction: MuesliTileGridDirection, context: FolderContext) -> Bool {
        let items = context.visibleItems
        guard !items.isEmpty else { return false }
        let current = context.selection.flatMap { items.firstIndex(of: $0) }
        let sectionStart = items.count - context.entries.meetings.count
        if let next = FolderBrowserLogic.movedIndex(current, count: items.count, columns: folderGridColumns,
                                                    sectionStart: sectionStart, direction: direction) {
            folderSelection = items[next]
        }
        return true
    }

    private func folderLeftArrow(context: FolderContext) -> Bool {
        switch context.settings.view {
        case .icons:
            return folderGridMove(.left, context: context)
        case .list:
            guard let selection = context.selection, case .folder(let id) = selection else { return false }
            if folderExpanded.contains(id) {
                toggleFolderExpanded(id)
                return true
            }
            guard let folder = appState.folders.first(where: { $0.id == id }),
                  let parentID = folder.parentID,
                  appState.folders.contains(where: { $0.id == parentID }) else { return false }
            folderSelection = .folder(parentID)
            return true
        case .columns:
            return folderGoEnclosing(context: context)
        }
    }

    private func folderRightArrow(context: FolderContext) -> Bool {
        switch context.settings.view {
        case .icons:
            return folderGridMove(.right, context: context)
        case .list:
            guard let selection = context.selection, case .folder(let id) = selection else { return false }
            guard appState.folders.contains(where: { $0.parentID == id }) else { return false }
            if !folderExpanded.contains(id) {
                toggleFolderExpanded(id)
                return true
            }
            return false
        case .columns:
            guard let selection = context.selection else { return false }
            switch selection {
            case .folder, .unfiled: return folderOpen(selection, context: context)
            case .meeting: return false
            }
        }
    }

    private func handleFolderKey(_ command: MuesliListCommand, focus: MuesliKeyRouting.Focus,
                                 context: FolderContext, columns: [FolderBrowserColumn]) -> Bool {
        if MuesliContextMenuCoordinator.isAnyOpen { return false }
        let root = folderActionSections(context: context)
        if panel.isOpen { return handlePanelKey(command, root: root) }
        // The icon-size slider steps with Up and Down too while it holds the keyboard, and
        // Return means nothing to it, so those keys go to the slider rather than the tiles.
        if folderSliderFocused {
            switch command {
            case .moveUp, .moveDown, .activate: return false
            default: break
            }
        }
        switch command {
        case .moveUp: return folderMove(-1, context: context)
        case .moveDown: return folderMove(1, context: context)
        case .activate:
            guard let selection = context.selection else { return false }
            return folderOpen(selection, context: context)
        case .escape:
            if chrome.chatPanelOpen { chrome.chatPanelOpen = false; titleQueryFocused = true; return true }
            if !titleQuery.isEmpty { titleQuery = ""; return true }
            return false
        case .itemMenu:
            return false
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }
            if focus == .multiLineEditor { return false }
            if shortcut == MeetingsBottomEdge.actionsShortcut { toggleActionPanel(); return true }
            if shortcut == MeetingsBottomEdge.todayShortcut { return folderJoinNext(context: context) }
            if shortcut == FolderBrowserTodayLine.showTodayShortcut { grouping = .date; return true }
            if shortcut == FolderBrowserLogic.backShortcut { folderStepBack(); return true }
            if shortcut == FolderBrowserLogic.forwardShortcut { folderStepForward(); return true }
            if shortcut == FolderBrowserLogic.enclosingShortcut { return folderGoEnclosing(context: context) }
            if shortcut == FolderBrowserLogic.openShortcut {
                guard let selection = context.selection else { return false }
                return folderOpen(selection, context: context)
            }
            if shortcut == .leftArrow { return folderLeftArrow(context: context) }
            if shortcut == .rightArrow { return folderRightArrow(context: context) }
            if let action = MuesliActionPanelLogic.action(for: shortcut, in: root) {
                run(action)
                return true
            }
            return false
        }
    }

}


/// The meeting directory uses the same bounded indexed queries as global search.
private struct MeetingPeopleDirectory: View {
    let controller: MuesliController
    @State private var query = ""
    @State private var people: [MeetingParticipantDraft] = []
    @State private var selected: MeetingParticipantDraft?
    @State private var meetings: [GlobalSearchResult] = []
    @State private var moreMeetings = false
    @State private var displayedMeetingsRevision: [Int64]?
    @State private var meetingPageGeneration = UUID()
    @State private var duplicates: [DuplicateMeetingPeople] = []
    @State private var history: [MeetingPeopleMerge] = []
    @State private var candidate: DuplicateMeetingPeople?
    @State private var peopleError: String?
    @State private var meetingsError: String?
    @State private var reviewError: String?
    @State private var actionError: String?
    @State private var busy = false
    @State private var revision = 0
    @FocusState private var peopleQueryFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: rem(16)) {
            if let selected {
                Button { self.selected = nil; meetings = [] } label: {
                    Label { Text("People") } icon: { MuesliIcon(.caretLeft, size: MuesliTheme.glyphMedium) }
                }.buttonStyle(.muesli(.quiet))
                Text(selected.displayName).font(MuesliTheme.title2())
                if let email = selected.emailAddress { Text(email).foregroundStyle(MuesliTheme.textSecondary) }
                if meetings.isEmpty { Text("No meetings found.").foregroundStyle(MuesliTheme.textSecondary) }
                ForEach(meetings) { meeting in
                    Button {
                        if let id = Int64(meeting.sourceID) { controller.showMeetingDocument(id: id) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: rem(4)) {
                                Text(meeting.title).font(MuesliTheme.headline())
                                Text(meeting.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                            }
                            Spacer()
                            MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall).foregroundStyle(MuesliTheme.textSecondary)
                        }.padding(.horizontal, rem(12)).frame(minHeight: rem(28)).contentShape(Rectangle())
                    }.buttonStyle(.muesli(.quiet))
                }
                if moreMeetings {
                    Button("Show more meetings") { Task { await loadMeetings(selected, append: true) } }
                        .buttonStyle(.muesli(.quiet)).disabled(busy)
                }
            } else {
                MuesliSearchField("Search people…", text: $query, isFocused: $peopleQueryFocused,
                                  accessibilityLabel: "Search people")
                    .muesliListSearchBar(dragsWindow: false)
                if !duplicates.isEmpty {
                    VStack(alignment: .leading, spacing: rem(8)) {
                        Label { Text("Possible duplicates") } icon: { MuesliIcon(.users, size: MuesliTheme.glyphMedium, weight: .state) }
                            .font(MuesliTheme.headline())
                            .foregroundStyle(MuesliTheme.warningText)
                        if duplicates.count == 100 {
                            Text("Showing the first 100 pairs.").font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                        }
                        ForEach(duplicates) { pair in
                            HStack {
                                VStack(alignment: .leading, spacing: rem(4)) {
                                    Text("\(pair.first.displayName) · \(pair.second.displayName)")
                                    Text(pair.evidence.hasPrefix("contact:") ? "Same contact" : "Same email: \(pair.evidence)")
                                        .font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.warningText)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                                Button { candidate = pair } label: {
                                    Text("Review")
                                        .font(MuesliTheme.callout())
                                        .padding(.horizontal, rem(12))
                                        .padding(.vertical, rem(8))
                                }
                                .buttonStyle(.muesli(.secondary))
                                .fixedSize()
                                .disabled(busy)
                            }
                            .padding(rem(16))
                            .background {
                                RoundedRectangle(cornerRadius: rem(10))
                                    .fill(MuesliTheme.backgroundRaised)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: rem(10))
                                            .fill(MuesliTheme.warningText.opacity(MuesliTheme.opacitySubtle))
                                    }
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: rem(10))
                                    .strokeBorder(MuesliTheme.warningText.opacity(MuesliTheme.opacityMedium), lineWidth: 1)
                                    .allowsHitTesting(false)
                            }
                        }
                    }
                }
                if !history.isEmpty {
                    DisclosureGroup("Merged people") {
                        ForEach(history) { merge in
                            HStack {
                                Text("\(merge.sourceName) → \(merge.targetName)")
                                Spacer()
                                Button("Undo") { Task { await undo(merge) } }.disabled(busy)
                            }.padding(.vertical, rem(4))
                        }
                    }
                }
                if people.isEmpty {
                    Text("No people found.").foregroundStyle(MuesliTheme.textSecondary)
                } else {
                    if people.count == 100 {
                        Text("Showing the first 100 people. Search to narrow the list.").font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                    }
                    LazyVStack(spacing: 0) {
                        ForEach(people, id: \.participantIdentifier) { person in
                            Button { selected = person } label: {
                                HStack {
                                    PeopleMonogram(name: person.displayName)
                                    VStack(alignment: .leading, spacing: rem(4)) {
                                        Text(person.displayName).font(MuesliTheme.headline())
                                        if let email = person.emailAddress {
                                            Text(email).font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                                        }
                                    }
                                    Spacer()
                                    MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall).foregroundStyle(MuesliTheme.textSecondary)
                                }.padding(.horizontal, rem(12)).frame(minHeight: rem(28)).contentShape(Rectangle())
                            }.buttonStyle(.muesli(.quiet))
                        }
                    }
                }
            }
            Group {
                if let peopleError { PeopleErrorLine(message: peopleError) }
                if let meetingsError { PeopleErrorLine(message: meetingsError) }
                if let reviewError { PeopleErrorLine(message: reviewError) }
                if let actionError { PeopleErrorLine(message: actionError) }
            }
        }
        .task(id: "\(query)|\(revision)") {
            do {
                try await Task.sleep(for: .milliseconds(200))
                let result = try await controller.globalSearchWorker.people(matching: query)
                guard !Task.isCancelled else { return }
                people = result
                peopleError = nil
            } catch is CancellationError {} catch {
                guard !Task.isCancelled else { return }
                peopleError = "People couldn’t load. Try again."
            }
        }
        .task(id: selected?.personID) {
            meetingPageGeneration = UUID()
            meetings = []; moreMeetings = false; displayedMeetingsRevision = nil; meetingsError = nil
            if let selected { await loadMeetings(selected, append: false) }
        }
        .task(id: revision) { await refreshReview() }
        .onReceive(NotificationCenter.default.publisher(for: .meetingParticipantsDidChange)) { _ in revision += 1 }
        .confirmationDialog("Merge these people?", isPresented: Binding(get: { candidate != nil }, set: { if !$0 { candidate = nil } }), titleVisibility: .visible, presenting: candidate) { pair in
            Button("Merge as \(pair.first.displayName)") { Task { await merge(pair, keep: pair.first) } }
            Button("Merge as \(pair.second.displayName)") { Task { await merge(pair, keep: pair.second) } }
            Button("Cancel", role: .cancel) { candidate = nil }
        } message: { pair in
            Text("Choose a name for the merged person. Their meetings and email addresses will be combined. You can undo this from Merged people.")
        }
    }

    private func refreshReview() async {
        do {
            duplicates = try await controller.globalSearchWorker.duplicatePeople()
            history = try await controller.globalSearchWorker.peopleMergeHistory()
            guard !Task.isCancelled else { return }
            reviewError = nil
        } catch is CancellationError {} catch {
            guard !Task.isCancelled else { return }
            reviewError = "Duplicate review couldn’t load."
        }
    }

    private func merge(_ pair: DuplicateMeetingPeople, keep: MeetingParticipantDraft) async {
        guard let target = keep.personID else { return }
        let other = pair.first.personID == target ? pair.second.personID : pair.first.personID
        guard let other else { return }
        busy = true; defer { busy = false }
        do {
            try await controller.globalSearchWorker.mergePeople(targetID: target, sourceID: other)
            candidate = nil; actionError = nil; revision += 1
        } catch { actionError = error.localizedDescription; revision += 1 }
    }

    private func undo(_ merge: MeetingPeopleMerge) async {
        busy = true; defer { busy = false }
        do {
            try await controller.globalSearchWorker.undoPeopleMerge(id: merge.id)
            actionError = nil; revision += 1
        } catch { actionError = error.localizedDescription }
    }

    private func loadMeetings(_ person: MeetingParticipantDraft, append: Bool) async {
        guard !append || !busy else { return }
        if !append { meetingPageGeneration = UUID() }
        let generation = meetingPageGeneration
        if append { busy = true }
        defer { if append { busy = false } }
        do {
            var token = try await controller.globalSearchWorker.changeToken()
            guard !Task.isCancelled, meetingPageGeneration == generation, selected?.participantIdentifier == person.participantIdentifier else { return }
            if append, displayedMeetingsRevision != token {
                await loadMeetings(person, append: false)
                return
            }
            var request = GlobalSearchQuery(text: "", kinds: [.meeting], person: person, limit: 101)
            if append { request.offset = meetings.count }
            var found = try await controller.globalSearchWorker.search(request)
            guard !Task.isCancelled, meetingPageGeneration == generation, selected?.participantIdentifier == person.participantIdentifier else { return }
            var latest = try await controller.globalSearchWorker.changeToken()
            guard !Task.isCancelled, meetingPageGeneration == generation, selected?.participantIdentifier == person.participantIdentifier else { return }
            if !append && latest != token {
                token = latest
                found = try await controller.globalSearchWorker.search(request)
                latest = try await controller.globalSearchWorker.changeToken()
                guard !Task.isCancelled, meetingPageGeneration == generation, selected?.participantIdentifier == person.participantIdentifier else { return }
            }
            if latest != token {
                if append { await loadMeetings(person, append: false) }
                else { meetingsError = "Meetings changed. Try again." }
                return
            }
            if append { meetings.append(contentsOf: found.prefix(100)) }
            else { meetings = Array(found.prefix(100)) }
            moreMeetings = found.count > 100
            displayedMeetingsRevision = latest
            meetingsError = nil
        } catch is CancellationError {} catch {
            guard !Task.isCancelled, meetingPageGeneration == generation, selected?.participantIdentifier == person.participantIdentifier else { return }
            meetingsError = "Meetings couldn’t load."
        }
    }
}
