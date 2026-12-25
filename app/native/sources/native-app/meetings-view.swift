// ───────────────────────────────────────────────────────────────
// MODULE: Meetings View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import TranscriberCore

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

    /// The ids of the meetings a filter, words and sort keep, without building the follow-up set.
    /// The match counts key on these ids and their order.
    static func matchingMeetingIDs(
        from meetings: [MeetingRecord],
        filter: MeetingBrowserFilter,
        sort: MeetingBrowserSort,
        titleQuery: String = "",
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [Int64] {
        let threshold = threshold(for: filter, now: now, calendar: calendar)
        let normalizedTitleQuery = titleQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        var filtered: [MeetingRecord] = []
        filtered.reserveCapacity(meetings.count)
        for meeting in meetings where
            isAfterThreshold(meeting, threshold: threshold)
                && matchesTitleQuery(meeting, query: normalizedTitleQuery) {
            filtered.append(meeting)
        }
        let dated = filtered.map { ($0, parseDate($0.startTime) ?? Date.distantPast) }
        return dated.sorted { lhs, rhs in
            switch sort {
            case .newestFirst:
                return lhs.1 > rhs.1
            case .oldestFirst:
                return lhs.1 < rhs.1
            }
        }.map(\.0.id)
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

    static func threshold(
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
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    /// Shared with the dashboard, which draws the bottom edge of the list.
    var chrome = MeetingsListChrome()
    /// The counter scope of this page, empty in the app and the home of a test's own page there.
    var counterScope = ""
    @Environment(\.meetingsTodayNow) private var fixedNow
    @Environment(\.meetingsTodayFinishedExpanded) private var finishedExpandedPreset
    @Environment(\.meetingsListRenderSelection) private var renderSelection
    @Environment(\.meetingsListCollapsedSections) private var collapsedPreset
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.meetingsListOpenPanelQuery) private var openPanelQuery
    @Environment(\.meetingsListOpenPanelPage) private var openPanelPage
    @Environment(\.meetingsFolderBrowserRender) private var folderRenderState
    @Environment(\.transcriberPresetSearch) private var presetSearch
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
    /// The selected stop of the Today band; nil while the browser below holds the selection.
    @State private var todaySelection: MeetingsListItemID?
    /// The day whose finished group is open in the Today band. The local day keys the state,
    /// so a new day starts collapsed and a new launch or view starts collapsed again.
    @State private var finishedExpandedDay: Date?
    /// The height the Today band asks for, which says whether the list fits under it.
    @State private var todayBandHeight: CGFloat = 0
    /// Counts the keyboard moves, each of which brings its part of a page that scrolls as one in sight.
    @State private var pageReveals = 0
    /// The height of the icon view's list, which says whether one row of folder tiles fits.
    @State private var iconListHeight: CGFloat = 0
    @State private var panel = TranscriberActionPanelState()
    @State private var toast: String?
    @State private var toastGeneration = 0
    @State private var renameTarget: MeetingRecord?
    @State private var lastJoinActivation: TodayCardJoinActivation?
    @State private var renameText = ""
    @State private var deleteTarget: MeetingRecord?
    @State private var newFolderTarget: MeetingRecord?
    @State private var newFolderName = ""
    @State private var personFilter: MeetingParticipantDraft?
    @State private var folderEdit: TranscriberInlineEdit<Int64>?
    @FocusState private var folderFocus: Int64?
    @State private var folderToDelete: MeetingFolder?
    @AppStorage(MeetingsFolderBrowserMemory.storageKey) private var folderBrowserStored = ""
    /// The folder browser's selection in the current place; nil follows the first item.
    @State private var browserSelection: FolderBrowserItem?
    /// Selecting below takes the selection out of the Today band, so one stop is selected at a time.
    private var folderSelection: FolderBrowserItem? {
        get { browserSelection }
        nonmutating set {
            browserSelection = newValue
            todaySelection = nil
        }
    }
    /// The folders folded open in list view.
    @State private var folderExpanded: Set<Int64> = []
    /// Type-to-select: the letters typed in a row and when the last one arrived.
    @State private var folderTypePrefix = ""
    @State private var folderTypeLastAt = Date.distantPast
    /// The measured columns of the list view, kept between redraws.
    @State private var listWidths = FolderBrowserLogic.ListWidthMemory()
    @State private var folderSummaries = FolderSummaryLogic.SummaryMemory()
    /// The filtered and grouped library of the place on screen, kept between redraws.
    @State private var placeMemory = FolderBrowserLogic.PlaceMemory()
    /// The Today overview of the last pass, kept under everything it reads so a width step
    /// inside one minute does not loop every meeting again.
    @State private var todayOverviews = TodayOverviewMemory()
    /// True while the icon-size slider holds the keyboard, so the side arrows step it.
    @State private var folderSliderFocused = false
    @State private var folderPathFocused = false
    /// Counts the clicks on the path. The list takes it as its identity, so each click draws it
    /// afresh from the top, also when the place and the selected row stay the same.
    @State private var pathVisits = 0
    /// The folder sections folded away in this view; every section opens again with a new view.
    @State private var collapsedSections: Set<String> = []

    /// Everything the keyboard, the action panel and the action bar read from one render.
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
                    MeetingDetailView(
                        meeting: meeting,
                        controller: controller,
                        appState: appState,
                        onBack: onBack,
                        backLabel: appState.meetingChatDocumentTarget != nil ? "Back to Chat" : "Back to Meetings",
                        chrome: chrome,
                        onFilterPerson: { person in
                            personFilter = person
                            controller.showMeetingsList()
                        },
                        onOpenPlace: openPathPlace,
                        initialPageSize: proxy.size
                    )
                    .id(meeting.id)
                }
            } else {
                browserView
                    .transcriberPageContainer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TranscriberTheme.backgroundBase)
        .onChange(of: appState.folders) { _, folders in reconcileFolderStates(folders) } .sheet(isPresented: $isGranolaImportPresented) {
            GranolaImportView(controller: controller)
        }
    }

    // MARK: - 1. BROWSER

    @ViewBuilder
    private var browserView: some View {
        if chrome.showsPeople || appState.meetingsActivity.showsFeed {
            VStack(spacing: 0) {
                meetingStartNotices
                if chrome.showsPeople {
                    peopleView
                } else {
                    ActivityFeedView(appState: appState, controller: controller, chrome: chrome,
                                     search: $titleQuery, scopeChip: AnyView(scopeMenu(maximum: MeetingsSearchRowForm.maximumScope)))
                }
            }
        } else {
            listView
        }
    }

    /// The People directory keeps the page layout, and the dashboard docks the composer under it.
    private var peopleView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing24) {
                TranscriberSegmentedControl(
                    options: [false, true],
                    selection: Binding(get: { chrome.showsPeople }, set: { chrome.showsPeople = $0 }),
                    accessibilityLabel: "Meetings view",
                    title: { $0 ? "People" : "Meetings" }
                )
                .frame(maxWidth: .infinity, alignment: .center)
                MeetingPeopleDirectory(controller: controller)
            }
            .transcriberPage()
        }
    }

    private var listView: some View { folderBrowserPage }

    /// The search row with everything that narrows the list: the field, the person, sort and scope
    /// chips, Privacy and the date range. A narrow page puts the field on a line of its own with all
    /// its controls in one group under it, so both lines read as one search. The sort arrives from
    /// the render's folder context, so the stored settings are resolved once per render, not again
    /// here for the row.
    private func searchRow(width: CGFloat, sort: FolderSort) -> some View {
        let zoom = TranscriberTheme.zoom.factor
        let inputs = MeetingsSearchInputs(
            announcements: appState.libraryAnnouncements,
            form: MeetingsSearchRowForm.resolve(width: width / zoom, hasFilteredDate: selectedFilter != .all),
            sort: sort, placeholder: folderSearchPlaceholder, query: titleQuery,
            matchTotal: TranscriberMatchCount.total(matchCounts.values),
            isFocused: titleQueryFocused,
            personFilter: personFilter, selectedFilter: selectedFilter,
            effectiveLocation: effectiveFolderLocation, zoomFactor: zoom)
        return MeetingsSearchShell(inputs: inputs, counterScope: counterScope) { inputs in
            searchRowBody(inputs)
        }.equatable()
    }

    /// The search row of one render. Its filters, scope sections and sort sections are built
    /// here inside the shell, so they follow live app state and are not built on a width step.
    private func searchRowBody(_ inputs: MeetingsSearchInputs) -> some View {
        let form = inputs.form
        let filters = availableFilters
        let menuSections = scopeSections(showsMeetings: !appState.meetingsActivity.showsFeed,
                                         location: inputs.effectiveLocation)
        let sortSections = folderSortMenuSections(inputs.sort)
        return VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                // The field keeps its place in the tree in every form, so it keeps the caret when
                // the window crosses from one row to two.
                HStack(spacing: TranscriberTheme.spacing8) {
                    TranscriberSearchField(inputs.placeholder, text: $titleQuery, isFocused: $titleQueryFocused,
                                           accessibilityIdentifier: "meetings.titleFilter",
                                           trailingText: inputs.matchTotal)
                        .frame(minWidth: rem(MeetingsSearchRowForm.minimumField),
                               idealWidth: rem(MeetingsSearchRowForm.minimumField), maxWidth: .infinity)
                    if form != .twoRows {
                        // The chips are offered the whole row less the field's least width.
                        ViewThatFits(in: .horizontal) {
                            ForEach(form.rungs, id: \.self) { rung in
                                searchChipRow(rung.form, shortNames: rung.shortNames, tight: rung.tight,
                                              filters: filters, menuSections: menuSections, sort: inputs.sort,
                                              sortSections: sortSections, personFilter: inputs.personFilter,
                                              selectedFilter: inputs.selectedFilter,
                                              effectiveLocation: inputs.effectiveLocation)
                            }
                            // Two filters on the narrowest of these pages fold onto a second line.
                            TranscriberWordFlowLayout(spacing: TranscriberTheme.spacing8) {
                                searchChips(.short, shortNames: true, filters: filters, menuSections: menuSections,
                                            sort: inputs.sort, sortSections: sortSections,
                                            personFilter: inputs.personFilter, selectedFilter: inputs.selectedFilter,
                                            effectiveLocation: inputs.effectiveLocation)
                            }
                        }
                        .layoutPriority(1)
                    }
                }
                .padding(.vertical, TranscriberTheme.spacing4)
                .frame(minHeight: rem(TranscriberPageGrid.searchRowHeight))
                if form == .twoRows {
                    // The line under the field starts at the pane's leading edge, so the Privacy
                    // explanation grows right from its control there.
                    ViewThatFits(in: .horizontal) {
                        ForEach([MeetingsSearchRowForm.twoRows, .shortPrivacy, .short], id: \.self) { step in
                            searchChipRow(step, leadsLine: true, filters: filters, menuSections: menuSections,
                                          sort: inputs.sort, sortSections: sortSections,
                                          personFilter: inputs.personFilter, selectedFilter: inputs.selectedFilter,
                                          effectiveLocation: inputs.effectiveLocation)
                        }
                        searchChipRow(.short, shortNames: true, leadsLine: true,
                                      filters: filters, menuSections: menuSections, sort: inputs.sort,
                                      sortSections: sortSections, personFilter: inputs.personFilter,
                                      selectedFilter: inputs.selectedFilter,
                                      effectiveLocation: inputs.effectiveLocation)
                        // The narrowest page folds whole chips onto a further line.
                        TranscriberWordFlowLayout(spacing: TranscriberTheme.spacing8) {
                            searchChips(.short, shortNames: true, leadsLine: true,
                                        filters: filters, menuSections: menuSections, sort: inputs.sort,
                                        sortSections: sortSections, personFilter: inputs.personFilter,
                                        selectedFilter: inputs.selectedFilter,
                                        effectiveLocation: inputs.effectiveLocation)
                        }
                    }
                    .padding(.bottom, TranscriberTheme.spacing8)
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .transcriberWindowDragArea()
            .overlay(alignment: .bottom) {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
            .dashboardReachesTopEdge()
            // The bubble of Privacy lies over the note under the row.
            .zIndex(1)
            if appState.privateMode {
                TranscriberPrivacyNote()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, TranscriberTheme.spacing16)
                    .padding(.vertical, TranscriberTheme.spacing8)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1).allowsHitTesting(false)
                    }
            }
        }
        .zIndex(1)
    }

    /// The controls of the search row on one line, each at its own width. `tight` closes them up.
    private func searchChipRow(_ form: MeetingsSearchRowForm, shortNames: Bool = false,
                               tight: Bool = false,
                               leadsLine: Bool = false,
                               filters: [MeetingBrowserFilter] = [],
                               menuSections: [TranscriberActionSection] = [],
                               sort: FolderSort? = nil,
                               sortSections: [TranscriberActionSection] = [],
                               personFilter: MeetingParticipantDraft? = nil,
                               selectedFilter: MeetingBrowserFilter = .all,
                               effectiveLocation: MeetingsFolderLocation = .library) -> some View {
        HStack(spacing: tight ? TranscriberTheme.spacing4 : TranscriberTheme.spacing8) {
            searchChips(form, shortNames: shortNames, leadsLine: leadsLine,
                        filters: filters, menuSections: menuSections, sort: sort, sortSections: sortSections,
                        personFilter: personFilter, selectedFilter: selectedFilter,
                        effectiveLocation: effectiveLocation)
        }
    }

    /// The person, sort and scope chips, Privacy and the date range. `shortNames` gives the person
    /// and the place their short forms.
    @ViewBuilder
    private func searchChips(_ form: MeetingsSearchRowForm, shortNames: Bool = false,
                             leadsLine: Bool = false,
                             filters: [MeetingBrowserFilter] = [],
                             menuSections: [TranscriberActionSection] = [],
                             sort: FolderSort? = nil,
                             sortSections: [TranscriberActionSection] = [],
                             personFilter: MeetingParticipantDraft? = nil,
                             selectedFilter: MeetingBrowserFilter = .all,
                             effectiveLocation: MeetingsFolderLocation = .library) -> some View {
        let height = rem(TranscriberControlSize.regular.height)
        if let personFilter {
            Button { self.personFilter = nil } label: {
                // A chip that clears itself has the cross in the place of the caret.
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberScopeChipLabel(title: shortNames
                        ? MeetingsSearchRowForm.shortName(personFilter.displayName) : personFilter.displayName)
                    TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                .padding(.horizontal, TranscriberTheme.spacing10)
                .transcriberTriggerChrome(.chip)
                .fixedSize()
            }
            .transcriberTriggerPress()
            .help("Remove filter for \(personFilter.displayName)")
            .accessibilityLabel("Remove filter for \(personFilter.displayName)")
        }
        folderSortChip(compact: !form.showsSortTitle, sort: sort,
                       sections: sortSections.isEmpty ? nil : sortSections)
        scopeMenu(short: shortNames, sections: menuSections.isEmpty ? nil : menuSections,
                  location: effectiveLocation)
        TranscriberPrivacyControl(appState: appState, controller: controller,
                                  showsTitle: form.showsPrivacyTitle,
                                  explanationGrowsFromLeading: leadsLine)
            .frame(height: height)
        StatlineDateMenu(filters: filters.isEmpty ? availableFilters : filters, current: selectedFilter, all: .all,
                         showsChip: true, showsGlyph: !shortNames, label: { $0.label }) { self.selectedFilter = $0 }
            .frame(height: height)
    }

    /// What the match counts answer to: the query and the exact meetings it lists, so a changed
    /// filter or sort reads the counts again. An empty query clears the counts either way.
    /// Derived once per render so the key and the read name the same set, and the library is
    /// filtered and sorted once per letter, not once for the key and again for the read.
    private struct MatchCountRequest {
        let query: String
        let key: String
        let ids: [String]
    }

    private var matchCountRequest: MatchCountRequest {
        let query = titleQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            return MatchCountRequest(query: query, key: "|\(selectedFilter)|\(selectedSort)|", ids: [])
        }
        let ids = MeetingBrowserLogic.matchingMeetingIDs(
            from: scopedMeetings, filter: selectedFilter, sort: selectedSort, titleQuery: titleQuery
        )
        .prefix(GlobalSearchIndex.maximumSummaryCount)
        .map { "meeting:\($0)" }
        let key = ([query, String(describing: selectedFilter), String(describing: selectedSort)] + ids)
            .joined(separator: "|")
        return MatchCountRequest(query: query, key: key, ids: ids)
    }

    /// Counts the matches of the typed words in the listed meetings with one read of the search
    /// index, never per row as the list draws. The last counts stay up until the new read lands,
    /// so they do not blink on each keystroke. Counts only decorate the rows, so a failed read
    /// leaves the rows without them.
    private func refreshMatchCounts(_ request: MatchCountRequest) async {
        guard !request.query.isEmpty else {
            matchCounts = [:]
            return
        }
        do {
            try await Task.sleep(for: .milliseconds(150))
            let summaries = try await controller.globalSearchWorker.matchSummaries(text: request.query, resultIDs: request.ids)
            try Task.checkCancellation()
            matchCounts = MeetingsListLogic.matchCounts(summaries)
        } catch is CancellationError {
            return
        } catch {
            matchCounts = [:]
        }
    }

    /// The scope chip: the whole library or a folder, a source, an activity feed, or People.
    /// A name longer than `maximum`, in unzoomed points, is cut. The search row passes none, so
    /// its name stands whole, or `short` where the chips have to make room.
    private func scopeMenu(maximum: CGFloat? = nil, short: Bool = false,
                           sections: [TranscriberActionSection]? = nil,
                           location: MeetingsFolderLocation? = nil) -> some View {
        let resolvedLocation = location ?? effectiveFolderLocation
        let showsMeetings = !appState.meetingsActivity.showsFeed
        let title = showsMeetings
            ? folderLocationTitle(resolvedLocation)
            : appState.meetingsActivity.label
        let isWholeLibrary = showsMeetings
            && (resolvedLocation == .all || resolvedLocation == .library)
        let shortTitle = MeetingsSearchRowForm.shortScope(title, isWholeLibrary: isWholeLibrary)
        return TranscriberMenuTrigger(itemID: "meetings.scope", title: "Meetings scope",
                                 sections: sections ?? scopeSections(showsMeetings: showsMeetings,
                                                                     location: resolvedLocation),
                                 keepsSectionTitles: true,
                                 help: short ? "\(title): choose which meetings or activity to show"
                                     : "Choose which meetings or activity to show",
                                 variant: .list) {
            Group {
                if let maximum {
                    MeetingsCappedLabel(maximum: rem(maximum)) { TranscriberScopeChipLabel(title: title) }
                } else if !short {
                    TranscriberScopeChipLabel(title: title)
                } else if let shortTitle {
                    TranscriberScopeChipLabel(title: shortTitle)
                } else {
                    TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            .transcriberScopeChip()
        }
        .accessibilityLabel("Meetings scope")
        .accessibilityValue(title)
    }

    /// The scope chip's sections: All meetings, Unfiled and the folders, Activity, Sources when
    /// shown, then People.
    private func scopeSections(showsMeetings: Bool, location: MeetingsFolderLocation) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        var meetingRows: [TranscriberAction] = [
            TranscriberAction(id: "scope-all", title: "All meetings", symbol: "calendar",
                         mark: (showsMeetings && location == .all) ? .on : .off) {
                appState.meetingsActivity = .meetings
                controller.showMeetingsHome(folderID: nil)
            },
        ]
        meetingRows.append(TranscriberAction(id: "scope-unfiled", title: "Unfiled", symbol: "tray",
                                        mark: showsMeetings && location == .unfiled ? .on : .off) {
            appState.meetingsActivity = .meetings
            folderNavigate(to: .unfiled)
        })
        let paths = MeetingsListLogic.folderPaths(folders: appState.folders)
        for folder in appState.folders {
            let title = paths[folder.id] ?? folder.name
            let chosen = showsMeetings && appState.selectedFolderID == folder.id
            meetingRows.append(TranscriberAction(id: "scope-folder-\(folder.id)", title: title, symbol: "folder",
                                            mark: chosen ? .on : .off) {
                appState.meetingsActivity = .meetings
                controller.showMeetingsHome(folderID: folder.id)
            })
        }
        sections.append(TranscriberActionSection(id: "meetings-scope", actions: meetingRows, kind: .radio))
        sections.append(TranscriberActionSection(id: "activity-scope", title: "Activity",
                                            actions: MeetingsActivityScope.activities.map { activity in
            TranscriberAction(id: "activity-\(activity.rawValue)", title: activity.label, symbol: activity.symbol,
                         mark: appState.meetingsActivity == activity ? .on : .off) {
                appState.meetingsActivity = activity
            }
        }, kind: .radio))
        if appState.showsDeviceOriginFilter {
            sections.append(TranscriberActionSection(id: "sources-scope", title: "Sources",
                                                actions: RecordOriginFilter.allCases.map { origin in
                let chosen = MeetingsListLogic.marksSource(origin, current: appState.meetingOriginFilter,
                                                           showsMeetings: showsMeetings)
                return TranscriberAction(id: "source-\(origin.rawValue)",
                                    title: origin == .all ? "All sources" : origin.label,
                                    symbol: "iphone.and.arrow.forward", mark: chosen ? .on : .off) {
                    appState.meetingsActivity = .meetings
                    controller.filterMeetings(origin: origin)
                }
            }, kind: .radio))
        }
        sections.append(TranscriberActionSection(id: "people-scope", actions: [
            TranscriberAction(id: "scope-people", title: "People", symbol: "users") {
                chrome.showsPeople = true
            },
        ]))
        return sections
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

    private func setCaptureMode(_ mode: MeetingCaptureMode, for event: UnifiedCalendarEvent) {
        controller.setCaptureMode(mode, forEventID: MeetingCaptureModeControl.choiceKey(for: event))
        showToast("\(event.title) records \(mode.label)")
    }

    private func todayMenuSections(_ card: TodayCard) -> [TranscriberActionSection] {
        if case .meeting(let id) = card.id,
           let meeting = scopedMeetings.first(where: { $0.id == id }) {
            return meetingSections(meeting, title: card.title)
        }
        if let event = card.event {
            var sections = eventSections(event)
            if !sections.isEmpty {
                sections[0] = TranscriberActionSection(id: sections[0].id, title: card.title, actions: sections[0].actions)
            }
            return sections
        }
        return []
    }

    private func startModelControl(_ size: MeetingModelControl.Size) -> MeetingStartModelControl {
        MeetingStartModelControl(next: controller.meetingModelMenu(for: .nextMeeting),
                                 standard: controller.defaultMeetingModelMenu, size: size)
    }

    private var isRecordingBusy: Bool {
        appState.isMeetingRecording || appState.isMeetingStarting
    }

    private func eventPrimary(_ event: UnifiedCalendarEvent) -> TodayEventPrimary {
        TodayEventPrimary.resolve(hasMeetingURL: event.meetingURL != nil,
                                  joinDefault: appState.config.meetingJoinDefaultAction,
                                  isRecordingBusy: isRecordingBusy)
    }

    /// The meeting the rows, the preview and the menu take for the recording session, also in the
    /// moment before a start has published its id.
    private var sessionMeetingID: Int64? {
        MeetingsRecordingOwnership.sessionMeetingID(
            published: appState.activeMeetingCaptureID, isStarting: appState.isMeetingStarting,
            isImporting: appState.activeAudioImportCount > 0, meetings: appState.meetingRows,
            now: fixedNow ?? Date())
    }

    /// The glyph of a meeting a preview or a table lists by name, in step with its row.
    private func meetingGlyph(_ id: Int64) -> TranscriberListIcon {
        guard let meeting = appState.meetingRows.first(where: { $0.id == id }) ?? controller.meetingToDraw(id: id) else {
            return .symbol("waveform")
        }
        return MeetingsListLogic.namedGlyph(
            for: meeting,
            recordingIsLive: MeetingsRecordingOwnership.isLive(meeting, liveMeetingID: sessionMeetingID),
            isStarting: appState.isMeetingStarting, isPaused: appState.isMeetingRecordingPaused)
    }

    private func ownsRecording(_ meeting: MeetingRecord) -> Bool {
        MeetingsRecordingOwnership.ownsRecording(meeting: meeting, recordingID: appState.recordingMeetingID)
    }

    private func meetingSections(_ meeting: MeetingRecord, title: String? = nil) -> [TranscriberActionSection] {
        let isLive = ownsRecording(meeting)
        let canDiscardProcessing = meeting.status == .processing
            && appState.discardableStopMeetingIDs.contains(meeting.id)
        let layout = MeetingsMeetingActionLayout.sections(isLive: isLive, hasCaptureMode: isLive && liveCaptureMode != nil,
                                                          canDiscardProcessing: canDiscardProcessing)
        let actions = meetingActions(meeting)
        var sections = layout.map { section in
            TranscriberActionSection(id: section.id,
                                title: section.id == "meeting" ? (title ?? meeting.title)
                                    : MeetingsMeetingActionLayout.title(of: section.id),
                                actions: section.actionIDs.compactMap { actions[$0] })
        }
        if MeetingsRecordingOwnership.isInterrupted(meeting: meeting, liveMeetingID: sessionMeetingID),
           let state = MeetingsStateLabel.of(meeting, liveMeetingID: sessionMeetingID) {
            var rows = [TranscriberAction(id: "interrupted", title: state.text, symbol: state.symbol, isEnabled: false,
                                          subtitle: "This recording stopped before it was finished.",
                                          stateTone: state.tone)]
            if let active = recordingMeeting {
                rows.append(TranscriberAction(id: "recording-open-owner", title: "Open \(active.title)",
                                              symbol: "arrow.up.right.square", subtitle: "This meeting is recording now. Open it to pause or stop.") {
                    controller.showMeetingDocument(id: active.id)
                })
            }
            sections.insert(TranscriberActionSection(id: "recording-interrupted", actions: rows), at: min(1, sections.count))
        }
        return sections
    }

    /// The meeting that really records, whichever row or card is marked.
    private var recordingMeeting: MeetingRecord? {
        appState.recordingMeetingID.flatMap { id in
            appState.meetingRows.first { $0.id == id } ?? controller.meeting(id: id)
        }
    }

    private func meetingActions(_ meeting: MeetingRecord) -> [String: TranscriberAction] {
        let isLive = ownsRecording(meeting)
        var actions: [TranscriberAction] = [
            TranscriberAction(id: "open", title: isLive ? "Open notes" : "Open meeting", symbol: "arrow.up.right.square",
                         shortcut: .returnKey) { controller.showMeetingDocument(id: meeting.id) },
            TranscriberAction(id: "copy-summary", title: MeetingsPreviewCopy.title(for: meeting), symbol: "doc.on.doc",
                         shortcut: MeetingsBottomEdge.copySummaryShortcut,
                         isEnabled: MeetingsPreviewCopy.hasText(meeting)) { _ = copySummary(meeting) },
        ]
        if isLive {
            let paused = appState.isMeetingRecordingPaused
            actions.append(TranscriberAction(id: "stop", title: "Stop recording", symbol: "stop.fill",
                                        shortcut: MeetingsBottomEdge.stopShortcut, isEnabled: appState.isMeetingRecording,
                                        shortcutIsMenuOwned: true) { controller.requestStopMeetingRecording() })
            actions.append(TranscriberAction(id: "pause", title: paused ? "Resume recording" : "Pause recording",
                                        symbol: paused ? "play.fill" : "pause.fill",
                                        isEnabled: appState.isMeetingRecording) { controller.toggleMeetingRecordingPause() })
            if let live = liveCaptureMode {
                actions.append(TranscriberAction(id: "capture-mode", title: MeetingCaptureModeControl.switchTitle(from: live.mode),
                                            symbol: MeetingCaptureModeControl.symbol(for: live.mode.toggled),
                                            shortcut: MeetingsBottomEdge.captureModeShortcut,
                                            isEnabled: appState.isMeetingRecording && !live.isSwitching) {
                    controller.setActiveMeetingCaptureMode(live.mode.toggled)
                })
            }
            actions.append(TranscriberAction(id: "discard", title: MeetingDiscardCopy.panelTitle, symbol: MeetingDiscardCopy.symbol,
                                        shortcut: MeetingsBottomEdge.discardShortcut, role: .destructive,
                                        isEnabled: appState.isMeetingRecording,
                                        shortcutIsMenuOwned: true) { controller.discardMeetingWithConfirmation() })
        }
        if meeting.status == .processing {
            actions.append(TranscriberAction(id: "discard-processing", title: MeetingDiscardCopy.processingPanelTitle,
                                        symbol: MeetingDiscardCopy.symbol, shortcut: MeetingsBottomEdge.discardShortcut,
                                        role: .destructive, shortcutIsMenuOwned: true) {
                controller.discardProcessingMeetingWithConfirmation(id: meeting.id)
            })
        }
        actions.append(TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil",
                                    shortcut: MeetingsBottomEdge.renameShortcut) {
            renameText = meeting.title
            renameTarget = meeting
        })
        actions.append(TranscriberAction(id: "move", title: "Move to folder", symbol: "folder",
                                    shortcut: MeetingsBottomEdge.moveShortcut,
                                    children: folderSections(selected: meeting.folderID) { folderID, _ in
            controller.moveMeeting(id: meeting.id, toFolder: folderID)
        } onCreate: {
            newFolderName = ""
            newFolderTarget = meeting
        }))
        actions.append(TranscriberAction(id: "edit-people", title: "Edit people…", symbol: "person.2",
                                    shortcut: MeetingDetailShortcuts.people) {
            chrome.peopleRequest = meeting.id
            controller.showMeetingDocument(id: meeting.id)
        })
        let canDelete = controller.canDeleteMeeting(meeting)
        var delete = TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash",
                                       shortcut: MeetingsBottomEdge.deleteShortcut, role: .destructive,
                                       isEnabled: canDelete) { deleteTarget = meeting }
        if !canDelete {
            delete.subtitle = isLive ? "Recording"
                : MeetingsRecordingOwnership.isInterrupted(meeting: meeting, liveMeetingID: sessionMeetingID)
                ? "Recording not finished" : "Still processing"
        }
        actions.append(delete)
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
    private func eventSections(_ event: UnifiedCalendarEvent) -> [TranscriberActionSection] {
        var joinActions: [TranscriberAction] = []
        let primary = eventPrimary(event)
        if let meetingURL = event.meetingURL {
            if case .join(let armed) = primary {
                joinActions.append(TranscriberAction(id: "join-armed", title: armed.buttonLabel, symbol: armed.symbolName,
                                                shortcut: .returnKey) { performJoinAction(armed, for: event, meetingURL: meetingURL) })
            }
            let alternatives = TodayEventPrimary.alternatives(hasMeetingURL: true,
                                                              joinDefault: appState.config.meetingJoinDefaultAction,
                                                              isRecordingBusy: isRecordingBusy)
            for alternative in alternatives {
                joinActions.append(TranscriberAction(id: "join-\(alternative.buttonLabel)", title: alternative.buttonLabel,
                                                symbol: alternative.symbolName) {
                    performJoinAction(alternative, for: event, meetingURL: meetingURL)
                })
            }
        }
        let mode = eventCaptureMode(event)
        joinActions.append(TranscriberAction(id: "capture-mode", title: MeetingCaptureModeControl.switchTitle(from: mode),
                                        symbol: MeetingCaptureModeControl.symbol(for: mode.toggled),
                                        shortcut: MeetingsBottomEdge.captureModeShortcut) {
            setCaptureMode(mode.toggled, for: event)
        })
        let models = controller.meetingModelMenu(for: .event(event))
        joinActions.append(TranscriberAction(id: "models", title: "Transcription models", symbol: "waveform",
                                        children: models.sections, valueText: models.final.label))
        var addActions: [TranscriberAction] = [
            TranscriberAction(id: "add", title: "Add to meetings", symbol: "plus.square",
                         shortcut: primary == .addToMeetings ? .returnKey : nil) {
                controller.createMeetingFromCalendarEvent(event, folderID: nil)
                showToast("Added \(event.title)")
            },
        ]
        if !appState.folders.isEmpty {
            addActions.append(TranscriberAction(id: "add-folder", title: "Add to folder", symbol: "folder.badge.plus",
                                           shortcut: MeetingsBottomEdge.moveShortcut,
                                           children: folderSections(selected: nil, includesUnfiled: false) { folderID, name in
                controller.createMeetingFromCalendarEvent(event, folderID: folderID)
                showToast("Added to \(name)")
            }))
        }
        let hideActions = [
            TranscriberAction(id: "hide", title: "Hide from Today", symbol: "eye.slash") {
                TranscriberMotion.perform(TranscriberMotion.reveal) { controller.hideCalendarEvent(event) }
            },
        ]
        return [
            TranscriberActionSection(id: "event", title: event.title, actions: joinActions),
            TranscriberActionSection(id: "event-add", actions: addActions),
            TranscriberActionSection(id: "event-hide", actions: hideActions),
        ]
    }

    private func screenActions() -> [TranscriberAction] {
        let busy = appState.isMeetingRecording || appState.isMeetingStarting
        var actions = [
            TranscriberAction(id: "new", title: TranscriberCreationActions.newMeetingTitle, symbol: "person.wave.2",
                         shortcut: MeetingsBottomEdge.newMeetingShortcut, isEnabled: !busy) {
                controller.startQuickNoteMeeting(folderID: appState.selectedFolderID)
            },
            MeetingsActivityActions.ask(scope: .meetings) { controller.showMeetingChatWindow() },
            TranscriberAction(id: "import-audio", title: "Import audio file…", symbol: "square.and.arrow.down",
                         isEnabled: !busy) { controller.importAudioFile(folderID: appState.selectedFolderID) },
            TranscriberAction(id: "import-granola", title: "Import from Granola…", symbol: "tray.and.arrow.down",
                         isEnabled: !busy) {
                NewFeatureDiscovery.shared.markUsed(.granolaImport)
                isGranolaImportPresented = true
            },
            TranscriberAction(id: "templates", title: "Meeting templates…", symbol: "square.and.pencil") {
                controller.showMeetingTemplatesManager()
            },
            MeetingsActivityActions.showActivity(current: .meetings) { appState.meetingsActivity = $0 },
            TranscriberAction(id: "people", title: "Show people", symbol: "person.2") { chrome.showsPeople = true },
            MeetingsActivityActions.openInsights { controller.openInsights(section: .meetings) },
            DashboardICloudSyncAction.make(appState: appState, controller: controller),
        ]
        if emptyStateHasFilters {
            actions.append(TranscriberAction(id: "clear", title: "Clear filters", symbol: "xmark.circle") { clearMeetingFilters() })
        }
        return actions
    }

    /// The folder page of a move: the shared folder list, Unfiled, the folder paths and New folder….
    private func folderSections(
        selected: Int64?,
        includesUnfiled: Bool = true,
        onPick: @escaping (Int64?, String) -> Void,
        onCreate: (() -> Void)? = nil
    ) -> [TranscriberActionSection] {
        TranscriberFolderSections.sections(idPrefix: "meeting-folder", folders: appState.folders, selected: selected,
                                      includesUnfiled: includesUnfiled, omittingCurrent: true, onPick: onPick, onNewFolder: onCreate)
    }

    // MARK: - 5. ACTION PANEL AND BAR

    private func run(_ action: TranscriberAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
        // The search field takes the caret back, unless the action opened a field of its own. A
        // folder name saves as soon as it loses the keyboard.
        if folderEdit == nil && !chrome.chatPanelOpen { titleQueryFocused = true }
    }

    /// The bar's Move opens the folder page afresh. The bar stays clickable over an open panel, so
    /// a second press would otherwise stack another copy of the page.
    private func runBarMove(in sections: [TranscriberActionSection]) {
        guard let action = TranscriberActionPanelLogic.action(for: MeetingsBottomEdge.moveShortcut, in: sections) else { return }
        panel.close()
        run(action)
    }

    private func toggleActionPanel() {
        if panel.isOpen { closeActionPanel() } else { openActionPanel() }
    }

    private func openActionPanel() {
        chrome.chatPanelOpen = false
        panel.open()
        if let openPanelQuery { panel.query = openPanelQuery }
    }

    fileprivate func openExportPage(_ meeting: MeetingRecord) {
        openActionPanel()
        panel.openPage(title: "Export", sections: exportSections(meeting))
    }

    private func closeActionPanel() {
        panel.close()
        titleQueryFocused = true
    }

    /// Opens the panel a picture asks for, on every width and layout the page draws.
    private func openPresetPanel() {
        switch openPanelOnAppear {
        case .actions: openActionPanel()
        case .chat: if !chrome.chatPanelOpen { toggleChatPanel() }
        case .none: break
        }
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

    /// What every layout of the page asks first: an open item menu keeps its own keys, then the
    /// folder name being typed and the Actions panel take theirs. Nil when none of them is up.
    /// The root comes as a closure built on demand, because a key most often reads none of it.
    private func handleOpenSurfaceKey(_ command: TranscriberListCommand, root: () -> [TranscriberActionSection]) -> Bool? {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        if let edit = folderEdit {
            if command == .escape {
                if edit.escape == .revert { folderEdit = edit.reverted() } else { folderEdit = nil }
                return true
            }
            if command == .activate { commitFolder(); return true }
            return false
        }
        return panel.isOpen ? handlePanelKey(command, root: root) : nil
    }

    /// Escape on a page with nothing open over it: the Ask panel closes, then the search clears.
    private func handlePageEscape() -> Bool {
        if chrome.chatPanelOpen { chrome.chatPanelOpen = false; titleQueryFocused = true; return true }
        if !titleQuery.isEmpty { titleQuery = ""; return true }
        return false
    }

    private func handlePanelKey(_ command: TranscriberListCommand, root: () -> [TranscriberActionSection]) -> Bool {
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root())
            return true
        case .activate:
            let root = root()
            let current = panel.selectedID(root: root)
            if let action = TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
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
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root())) else { return false }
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
            // A link opened hours before its meeting is not that meeting's call yet.
            controller.joinOnly(meetingURL: meetingURL,
                                endDate: CalendarMeetings.callEnd(of: event, at: now, lead: DoneMeeting.earlyJoin),
                                calendarOccurrence: event.resolvedCalendarOccurrence)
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

    private var emptyCause: MeetingsEmptyCause {
        MeetingsEmptyCause.resolve(query: titleQuery, location: effectiveFolderLocation,
                                   scope: folderLocationTitle(effectiveFolderLocation), hasFilters: hasListFilters,
                                   onlySource: selectedFilter == .all && personFilter == nil ? appState.meetingOriginFilter : nil,
                                   libraryIsEmpty: appState.totalMeetingCount == 0)
    }

    /// `showsModelControl` is false where the page already shows the default model above the block.
    private func emptyState(showsModelControl: Bool) -> some View {
        let cause = emptyCause
        return TranscriberEmptyState(symbol: cause.symbol, title: cause.title,
                                     detail: cause.detail(in: folderLocationTitle(effectiveFolderLocation))) {
            emptyStateActions(cause, showsModelControl: showsModelControl)
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
    }

    /// An empty library spans the unused panes with the one empty state of the page: Start meeting
    /// with its Command-N key cap and Import audio, with no competing Nothing selected pane.
    private func libraryEmptyState(showsModelControl: Bool) -> some View {
        emptyState(showsModelControl: showsModelControl).transcriberEmptyPlacement()
    }

    // Filters that hide every meeting make the empty state an undo, not a dead end.
    private var emptyStateHasFilters: Bool {
        !titleQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || hasListFilters
    }

    /// The source, the date range and the person, without the typed words.
    private var hasListFilters: Bool {
        appState.meetingOriginFilter != .all || selectedFilter != .all || personFilter != nil
    }

    @ViewBuilder
    private func emptyStateActions(_ cause: MeetingsEmptyCause, showsModelControl: Bool) -> some View {
        if cause.actions == [.create] {
            VStack(spacing: TranscriberTheme.spacing12) {
                TranscriberCreationActions(
                    isNewMeetingDisabled: isRecordingBusy,
                    onNewMeeting: { controller.startQuickNoteMeeting(folderID: appState.selectedFolderID) },
                    onImportAudio: { controller.importAudioFile(folderID: appState.selectedFolderID) }
                )
                if showsModelControl { startModelControl(.compact) }
            }
        } else if !cause.actions.isEmpty {
            // Side by side, or one under the other in a narrow column.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing8) { emptyStateButtons(cause) }
                VStack(spacing: TranscriberTheme.spacing8) { emptyStateButtons(cause) }
            }
        }
    }

    private func emptyStateButtons(_ cause: MeetingsEmptyCause) -> some View {
        ForEach(Array(cause.actions.enumerated()), id: \.offset) { _, action in
            switch action {
            case .clearSearch: emptyStateButton("Clear search") { titleQuery = "" }
            case .searchAll: emptyStateButton("Search all meetings") { folderNavigate(to: .all) }
            case .clearFilters: emptyStateButton(MeetingsEmptyLibraryLogic.clearFiltersTitle) { clearListFilters() }
            case .create: EmptyView()
            }
        }
    }

    private func emptyStateButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            titleQueryFocused = true
        } label: {
            TranscriberButtonLabel(title)
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
        .fixedSize()
    }

    /// Clears what narrows the list and keeps the typed words.
    private func clearListFilters() {
        selectedFilter = .all
        personFilter = nil
        controller.filterMeetings(origin: .all)
    }

    private func clearMeetingFilters() {
        titleQuery = ""
        clearListFilters()
    }

    // MARK: - 10. FOLDER BROWSER

    /// One render's worth of folder browser facts, computed once per body and handed to the
    /// drawing helpers and the keyboard handler.
    fileprivate struct FolderContext {
        /// The narrow page draws one list level without the outline and the columns of List.
        let isNarrow: Bool
        let now: Date
        let location: MeetingsFolderLocation
        let settings: FolderBrowserSettings
        let summaries: [FolderSummary]
        let entries: FolderBrowserEntries
        /// The list view's outline rows, empty in the other views.
        let listRows: [FolderBrowserLogic.ListRow]
        /// What the current view shows in order: the selection, arrows and type-to-select walk it.
        let visibleItems: [FolderBrowserItem]
        /// The row the person moved to, which alone wears the selection plate. Nil at rest.
        let chosen: FolderBrowserItem?
        /// What the preview, the page actions and Return act on: the chosen item, else the first
        /// one, which keeps both in place while no row is marked.
        var selection: FolderBrowserItem?
        let meetingsByID: [Int64: FolderMeetingRow]
        let locationTitle: String
        let rows: [FolderMeetingRow]
        let columns: [FolderBrowserColumn]
        var selectedMeeting: MeetingRecord?
        let selectedFolder: FolderSummary?
        /// Every meeting in the current filters as one summary, for the All meetings place.
        let allSummary: FolderSummary
        /// The Today band above the browser, nil in a place or search that shows none.
        let today: TodayState?
        /// Whether a preview pane beside the list shows what is selected.
        let showsPane: Bool
        /// The pane widths of the page in unzoomed points, for the view this render draws.
        let panes: MeetingsPaneWidths
        /// How the tiles of the icon view fill a row, one column where the folders draw as rows.
        let grid: FolderGridFit
        /// The icon view draws its folders as list rows, since not one row of tiles fits.
        let foldersAsRows: Bool
        var selectedEvent: UnifiedCalendarEvent? { today?.selectedEvent }
        /// The meetings on screen from the top down, with the folder, the search and the filters applied.
        var meetingOrder: [Int64] {
            visibleItems.compactMap { if case .meeting(let id) = $0 { id } else { nil } }
        }
        /// The view whose keys apply. The narrow list walks and opens its places as a column does.
        var keyView: FolderBrowserViewMode {
            isNarrow && settings.view == .list ? .columns : settings.view
        }
    }

    /// The Today band of one render: what it draws and the stops the keyboard walks in it.
    fileprivate struct TodayState {
        let now: Date
        let overview: TodayOverview
        let isCompact: Bool
        let isFolded: Bool
        let isFinishedExpanded: Bool
        /// Nil in a folder, whose band holds no events and so says nothing about the calendar.
        let calendarAccess: CalendarAccessSnapshot?
        let accessNotice: CalendarAccessNotice?
        /// Empty while the band is folded.
        let order: [MeetingsListItemID]
        let selection: MeetingsListItemID?

        var selectedCard: TodayCard? {
            selection?.todayCardID.flatMap { id in overview.cards.first { $0.id == id } }
        }
        var selectedEvent: UnifiedCalendarEvent? { selectedCard?.event }
        var nextUpcoming: TodayCard? { overview.cards.first { $0.kind == .upcoming } }
        /// Whether an empty library has anything to say about today.
        var hasContent: Bool { !overview.isEmpty || overview.nextLine != nil || accessNotice != nil }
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

    /// Copies the place's stored settings, so a place still on the width-driven view leaves the
    /// defaults width-driven too, while a picked view becomes the picked default.
    private func useFolderSettingsAsDefaults() {
        let location = effectiveFolderLocation
        folderBrowserStored = MeetingsFolderBrowserMemory.encode(
            MeetingsFolderBrowserMemory.usingAsDefaults(folderBrowserStore, location: location))
        showToast("View defaults saved")
    }

    private func folderLocationTitle(_ location: MeetingsFolderLocation) -> String {
        switch location {
        case .library: return "Meetings"
        case .all: return "All meetings"
        case .unfiled: return "Unfiled"
        case .folder(let id): return appState.folders.first { $0.id == id }?.name ?? "Folder"
        }
    }

    private var folderSearchPlaceholder: String {
        let location = effectiveFolderLocation
        let query = titleQuery.isEmpty
        switch location {
        case .library, .all: return query ? "Search meetings and folders…" : "Search meetings…"
        case .folder(let id): return query ? "Search \(appState.folders.first { $0.id == id }?.name ?? "folder")…" : "Search meetings…"
        case .unfiled: return query ? "Search Unfiled…" : "Search meetings…"
        }
    }

    private func folderGridID(_ item: FolderBrowserItem) -> String {
        switch item {
        case .all: return "all"
        case .folder(let id): return "folder-\(id)"
        case .unfiled: return "unfiled"
        case .meeting(let id): return "meeting-\(id)"
        }
    }

    /// Brings the highlighted row or tile into view. Icon view's folder tiles carry the grid's
    /// String id, while the pinned rows, the meeting rows and the rows of the other views carry
    /// the item itself.
    private func scrollToHighlight(_ item: FolderBrowserItem?, view: FolderBrowserViewMode,
                                   with reader: ScrollViewProxy) {
        guard let item else { return }
        if view == .icons, case .folder = item {
            reader.scrollTo(folderGridID(item))
        } else {
            reader.scrollTo(item)
        }
    }

    /// Everything of a place that no width changes. `placeMemory` keeps it and names what it reads.
    private func makePlace(location: MeetingsFolderLocation, sort: FolderSort,
                           now: Date) -> FolderBrowserLogic.PlaceMemory.Place {
        let filtered = FolderBrowserLogic.filtered(appState.folderBrowserMeetings, people: appState.browserPeople,
                                                   personID: personFilter?.personID)
        let threshold = MeetingBrowserLogic.threshold(for: selectedFilter, now: now, calendar: .current)
        let rows = filtered.filter { row in
            guard let threshold else { return true }
            return (MeetingBrowserLogic.parseDate(row.startTime) ?? .distantPast) >= threshold
        }
        let folders = appState.folders
        let (summaries, allSummary) = folderSummaries.summaries(meetings: rows, folders: folders,
                                                                participants: appState.meetingPeopleByMeeting, now: now)
        let columns = FolderBrowserLogic.columns(location: location, folders: folders, summaries: summaries,
                                                meetings: rows, query: titleQuery, sort: sort).map { column in
            var entries = column.entries
            entries.meetings = FolderBrowserLogic.sections(entries.meetings, weekly: column.id.hasPrefix("folder-"),
                                                          now: now, sort: sort).flatMap(\.rows)
            return FolderBrowserColumn(id: column.id, title: column.title, entries: entries)
        }
        return .init(rows: rows, summaries: summaries, allSummary: allSummary, columns: columns,
                     meetingsByID: Dictionary(appState.folderBrowserMeetings.map { ($0.id, $0) },
                                              uniquingKeysWith: { first, _ in first }))
    }

    /// `width` is the whole page, with the preview.
    private func makeFolderContext(width: CGFloat, height: CGFloat) -> FolderContext {
        let now = fixedNow ?? TodayOverviewMemory.minuteStart(Date())
        let today = todayState(now: now, height: height)
        let location = effectiveFolderLocation
        var settings = folderSettings(for: location)
        let pane = width / TranscriberTheme.zoom.factor
        var panes = MeetingsPaneWidths.resolve(pane: pane)
        let isNarrow = panes.isNarrow
        if settings.pickedView == nil {
            settings.view = FolderBrowserLogic.defaultView(width: width, zoom: TranscriberTheme.zoom.factor)
        }
        if settings.view == .columns { panes = panes.forColumns(pane: pane).fitted(pane: pane) }
        let folders = appState.folders
        let personID = personFilter?.personID
        let place = placeMemory.place(.init(
            meetings: appState.folderBrowserMeetings, people: personID == nil ? [:] : appState.browserPeople,
            personID: personID, filter: selectedFilter, folders: folders,
            participants: appState.meetingPeopleByMeeting, location: location, query: titleQuery,
            sort: settings.sort, clock: .init(now: now)
        )) { makePlace(location: location, sort: settings.sort, now: now) }
        let (summaries, allSummary, columns) = (place.summaries, place.allSummary, place.columns)
        let entries = columns.last?.entries ?? FolderBrowserEntries()
        if settings.view == .columns { panes = panes.forPath(pane: pane, columns: columns.count) }
        let listRows = settings.view == .list && !isNarrow
            ? FolderBrowserLogic.listRows(entries: entries, folders: folders, summaries: summaries,
                                          expanded: folderExpanded, sort: settings.sort,
                                          allSummary: allSummary)
            : []
        let items = FolderBrowserLogic.visibleItems(view: isNarrow ? .columns : settings.view, entries: entries, rows: listRows)
        let chosen = today?.selection != nil ? nil : FolderBrowserLogic.chosenItem(
            presets: [folderRenderState?.selection, renderSelection?.meetingID.map { FolderBrowserItem.meeting($0) }],
            stored: folderSelection, items: items,
            // A list narrowed to one person marks its first result as a search does, so the path keeps
            // the place as a part that a click opens whole again.
            query: personFilter?.displayName ?? titleQuery)
        let selection = today?.selection != nil ? nil : chosen ?? items.first
        var selectedMeeting: MeetingRecord?
        if case .meeting(let id)? = today?.selectedCard?.id {
            selectedMeeting = scopedMeetings.first { $0.id == id }
        } else if case .meeting(let id)? = selection {
            selectedMeeting = appState.meetingRows.first { $0.id == id } ?? controller.meetingToDraw(id: id)
        }
        let selectedFolder: FolderSummary? = selection == .all
            ? allSummary : selection.flatMap { FolderBrowserLogic.summary(for: $0, in: summaries) }
        // An empty list says why across the whole width, without a second empty pane beside it. On
        // the wide page a card chosen in the Today band still opens the preview.
        let showsPane = panes.preview > 0 && (!entries.isEmpty || (!isNarrow && today?.selectedCard != nil))
        let grid = FolderBrowserLogic.gridFit(width: FolderBrowserLogic.rowsColumn(
                                                  pane: rowsWidth(in: width - (showsPane ? rem(panes.preview) : 0))),
                                              iconSize: settings.iconSize)
        let foldersAsRows = settings.view == .icons
            && iconFoldersDrawAsRows(entries, grid: grid, iconSize: settings.iconSize)
        return FolderContext(
            isNarrow: isNarrow,
            now: now,
            location: location,
            settings: settings,
            summaries: summaries,
            entries: entries,
            listRows: listRows,
            visibleItems: items,
            chosen: chosen,
            selection: selection,
            meetingsByID: place.meetingsByID,
            locationTitle: folderLocationTitle(location),
            rows: place.rows, columns: columns,
            selectedMeeting: selectedMeeting,
            selectedFolder: selectedFolder,
            allSummary: allSummary,
            today: today,
            showsPane: showsPane,
            panes: panes,
            grid: foldersAsRows ? FolderGridFit(columns: 1, cellWidth: grid.cellWidth, inset: grid.inset) : grid,
            foldersAsRows: foldersAsRows
        )
    }

    /// Whether the folders of this level leave no room for one row of tiles under All meetings and
    /// Unfiled in the measured list.
    private func iconFoldersDrawAsRows(_ entries: FolderBrowserEntries, grid: FolderGridFit,
                                       iconSize: FolderIconSize) -> Bool {
        guard !entries.folders.isEmpty else { return false }
        let gap = MeetingsViewMetrics.iconGridSectionSpacing
        let placesRoom = entries.allCount == nil ? 0
            : 2 * rem(FolderBrowserColumnRow.height) + TranscriberListMetrics.actionPanelHairline + gap
        // A list with more below the first tile row gives the foot of its room to the cue.
        let cue = entries.folders.count > grid.columns || !entries.meetings.isEmpty ? TranscriberTheme.spacing24 : 0
        return FolderBrowserLogic.iconFoldersDrawAsRows(
            listHeight: iconListHeight > 0 ? iconListHeight - cue : 0,
            above: MeetingsViewMetrics.iconGridTopInset + placesRoom + MeetingsViewMetrics.sectionHeadingHeight,
            headerRoom: FolderBrowserLogic.folderHeaderRoom(
                tileHeight: rem(iconSize.width) * FolderTile.heightRatio,
                captionRoom: MeetingsViewMetrics.tileCaptionRoom, gap: gap))
    }

    /// True while the library holds nothing at all and no search or filter is active, so one
    /// merged pane replaces the results and the preview.
    private var isPristineLibrary: Bool {
        MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: appState.totalMeetingCount,
                                             hasPreset: folderRenderState != nil,
                                             query: titleQuery,
                                             hasOriginFilter: appState.meetingOriginFilter != .all,
                                             hasPersonFilter: personFilter != nil,
                                             filterIsAll: selectedFilter == .all)
    }

    /// A start on its way or one that failed. Every width of the page shows it.
    @ViewBuilder
    var meetingStartNotices: some View {
        if appState.isMeetingStarting {
            TranscriberNotice(
                style: .progress,
                presentation: .banner,
                title: MeetingStartCopy.startingTitle,
                message: appState.meetingStartStatus ?? "Meeting transcription will start shortly.",
                actionTitle: "Cancel",
                action: { controller.cancelMeetingPreparation() },
                dismissHelp: "Cancel meeting preparation"
            )
            .padding(.horizontal, TranscriberTheme.spacing16)
            .padding(.vertical, TranscriberTheme.spacing8)
        }
        if let failure = appState.meetingStartFailure {
            MeetingStartFailureNotice(failure: failure, controller: controller)
        }
    }

    private var folderBrowserPage: some View {
        let request = matchCountRequest
        return GeometryReader { proxy in
            if isPristineLibrary {
                pristineLibraryPage(size: proxy.size)
            } else {
                browserPage(size: proxy.size)
            }
        }
        // The composer closes with the browser, not with one of its layouts: a window dragged past
        // the compact width swaps the layout and keeps the question.
        .onDisappear { chrome.chatPanelOpen = false }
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
        .task(id: request.key) { await refreshMatchCounts(request) }
        .onChange(of: titleQuery) { _, value in
            if !value.isEmpty && effectiveFolderLocation == .library { folderNavigate(to: .all) }
        }
        // The library root lists every place, so words left over from a search would name a
        // narrowing the page does not show, and hide the Today band without a reason.
        .onChange(of: effectiveFolderLocation) { _, location in
            if location == .library { titleQuery = "" }
        }
        .alert("Delete folder?", isPresented: Binding(get: { folderToDelete != nil }, set: { if !$0 { folderToDelete = nil } }),
               presenting: folderToDelete) { folder in
            Button("Delete", role: .destructive) { controller.deleteFolder(id: folder.id) }
            Button("Cancel", role: .cancel) {}
        } message: { folder in
            Text("Delete \(folder.name)? Its meetings move to Unfiled. Subfolders are kept.")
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
        .alert(MeetingDeleteCopy.title, isPresented: Binding(get: { deleteTarget != nil }, set: { if !$0 { deleteTarget = nil } }),
               presenting: deleteTarget) { meeting in
            Button(MeetingDeleteCopy.button, role: .destructive) {
                controller.deleteMeeting(id: meeting.id)
                showToast("Deleted \(meeting.title)")
                deleteTarget = nil
            }
            Button("Cancel", role: .cancel) { deleteTarget = nil }
        } message: { meeting in
            Text(MeetingDeleteCopy.message(meetingTitle: meeting.title))
        }
        .alert("New folder", isPresented: Binding(get: { newFolderTarget != nil }, set: { if !$0 { newFolderTarget = nil } })) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") {
                let name = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                if let meeting = newFolderTarget, !name.isEmpty {
                    controller.createFolderAndMoveMeeting(name: name, meetingID: meeting.id)
                }
                newFolderTarget = nil
            }
            Button("Cancel", role: .cancel) { newFolderTarget = nil }
        } message: {
            Text("Create a new folder and move this meeting into it.")
        }
    }

    /// The one Meetings page. A wide one has the page actions and the panes of `MeetingsPaneWidths`. A
    /// narrow one drops the action row, so its bar keeps Move and Ask, and shows one list level with a
    /// small preview. Rows, notices, the Today band, the menus and every key are the same.
    private func browserPage(size: CGSize) -> some View {
        let width = size.width
        let context = makeFolderContext(width: width, height: size.height)
        let columns = context.columns
        let emptyLibrary = context.allSummary.count == 0 && appState.folders.isEmpty && !emptyStateHasFilters
        return TranscriberListScreen(search: {
            VStack(spacing: 0) {
                browserHeader(context, width: width)
                if !context.isNarrow { pageActionsRow(context) }
                searchRow(width: width, sort: context.settings.sort)
            }
            // A part that asks for more than the page would widen every part with it and push the
            // rows off their text line, so the header, the band and the panes each hold the width.
            .frame(width: width, alignment: .leading)
            // The explanation of Privacy lies over the list.
            .zIndex(1)
        }) {
            FilingNoticeBar(appState: appState)
            meetingStartNotices
            if let problem = appState.meetingHookProblem {
                TranscriberNotice(
                    style: .warning,
                    title: "Your post-meeting script needs attention",
                    message: problem + " Meetings are still saved, but the script does not handle them.",
                    actionTitle: "Open settings",
                    action: { controller.openMeetingHookSettings() }
                )
                .padding(.top, TranscriberTheme.spacing8)
                .padding(.horizontal, TranscriberTheme.spacing16)
            }
            GeometryReader { room in
                todayAndList(context, columns: columns, size: size, room: room.size.height,
                             emptyLibrary: emptyLibrary)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if panel.isOpen { folderActionPanelOverlay(context, paneWidth: width) }
        }
        .transcriberKeyMonitor(
            isActive: true,
            editorShortcuts: [MeetingsBottomEdge.askShortcut],
            fieldTakesSpace: todayTakesSpace(context),
            takesSideArrows: titleQuery.isEmpty && !panel.isOpen && !folderSliderFocused && !folderPathFocused,
            onTypeSelect: { characters in
                guard !folderSliderFocused, !folderPathFocused, !panel.isOpen,
                      folderTypeSelect(characters, context: context) else { return false }
                pageReveals += 1
                return true
            }
        ) { command, focus in
            let used = handleFolderKey(command, focus: focus, context: context, columns: columns)
            let moves: [TranscriberListCommand] = [.moveUp, .moveDown, .shortcut(.leftArrow), .shortcut(.rightArrow),
                                                   .shortcut(MeetingsBottomEdge.todayShortcut)]
            if used && moves.contains(command) { pageReveals += 1 }
            return used
        }
        .onChange(of: folderBarContent(context, width: width), initial: true) { _, content in
            chrome.bar = emptyLibrary ? nil : content
        }
        .onChange(of: chrome.primaryRequest) { _, _ in
            if let item = context.today?.selection { activateToday(item, context: context) }
            else if let card = restingReturnCard(context) { runTodayAction(todayRowAction(card).action, for: card) }
            else if let selection = context.selection { _ = folderOpen(selection, context: context) }
        }
        .onChange(of: chrome.actionsRequest) { _, _ in
            toggleActionPanel()
        }
        .onChange(of: chrome.secondaryRequest) { _, _ in
            guard context.selectedMeeting != nil else {
                showToast("Select a meeting to move it")
                return
            }
            runBarMove(in: folderActionSections(context: context))
        }
        .onChange(of: context.meetingOrder, initial: true) { _, order in chrome.meetingOrder = order }
        .onChange(of: context.visibleItems) { previous, current in
            if let next = FolderBrowserLogic.selectionAfterMove(appState.filingNotice?.movedMeetingID, stored: folderSelection,
                                                                from: previous, to: current) {
                folderSelection = next
            }
        }
        .onChange(of: folderFocus) { previous, current in
            if previous != nil && current == nil { endFolderEdit() }
        }
        .onAppear {
            MeetingsFolderBrowserMemory.migrate(.standard)
            if let preset = folderRenderState {
                if let location = preset.location, location != appState.folderBrowserLocation {
                    controller.openFolderBrowser(location)
                }
                if let query = preset.query { titleQuery = query }
                if let selection = preset.selection { folderSelection = selection }
                folderExpanded = preset.expanded ?? []
                if let folder = appState.folders.first(where: { $0.id == preset.renaming }) {
                    folderEdit = TranscriberInlineEdit(cell: folder.id, original: folder.name)
                }
            }
            // The page also appears when the first meeting arrives. An open composer keeps the caret then.
            titleQueryFocused = !chrome.chatPanelOpen
            if let presetSearch { titleQuery = presetSearch }
            openPresetPanel()
            // A picture of the Export page opens it by the page button's own route.
            if openPanelPage == .export, let meeting = context.selectedMeeting { openExportPage(meeting) }
            chrome.bar = emptyLibrary ? nil : folderBarContent(context, width: width)
        }
        .onChange(of: chrome.chatPanelOpen) { _, open in
            if !open && !panel.isOpen { titleQueryFocused = true }
        }
        .onChange(of: appState.folderBrowserLocation) { _, _ in
            folderExpanded = []
        }
    }

    /// The Today band over the list or the empty library. The band always stands at its own height.
    /// Where what is left under it is less than the list keeps, both scroll as one page, on which
    /// the list takes the whole room once the band has scrolled away.
    @ViewBuilder
    private func todayAndList(_ context: FolderContext, columns: [FolderBrowserColumn], size: CGSize,
                              room: CGFloat, emptyLibrary: Bool) -> some View {
        let listLeast = rem(TodayBandLayout.listLeastHeight)
        let band = todayBand(context, size: size, maximumHeight: room > 0 ? max(room - listLeast, 0) : nil)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: size.width, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { todayBandHeight = $0 }
        let list = browserList(context, columns: columns, width: size.width, emptyLibrary: emptyLibrary)
        if context.today != nil && MeetingsListLogic.pageScrollsAsOne(bandHeight: todayBandHeight, room: room,
                                                                      listLeast: listLeast) {
            ScrollViewReader { reader in
                // The page ends in the fade and "More below" as the lists do, since the list's own cue
                // lies below the window here. Its bar takes no width, so the page keeps its columns
                // when it starts to scroll.
                SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                                    cue: .words(leadingInset: rem(TranscriberPageGrid.listTextInset))) {
                    VStack(spacing: 0) {
                        band.id(MeetingsPagePart.today)
                        list.frame(height: max(room, listLeast)).id(MeetingsPagePart.list)
                    }
                }
                .onChange(of: pageReveals) {
                    reader.scrollTo(todaySelection == nil ? MeetingsPagePart.list : .today, anchor: .top)
                }
            }
        } else {
            VStack(spacing: 0) {
                band
                list
            }
        }
    }

    @ViewBuilder
    private func browserList(_ context: FolderContext, columns: [FolderBrowserColumn], width: CGFloat,
                             emptyLibrary: Bool) -> some View {
        let panes = context.panes
        let preview = context.showsPane ? rem(panes.preview) : 0
        let mainWidth = width - preview
        if emptyLibrary {
            // The page actions or the narrow path row already name the default model.
            libraryEmptyState(showsModelControl: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            let showsRootPlaces = context.settings.view == .list && !context.isNarrow
                && context.location != .library
                && mainWidth + rem(context.panes.preview) >= rem(MeetingsPaneWidths.listPlacesStart) - 0.5
            let contentWidth = showsRootPlaces ? mainWidth - rem(panes.places) : mainWidth
            let zoom = TranscriberTheme.zoom.factor
            let paneInputs = MeetingsPanesInputs(
                announcements: appState.libraryAnnouncements,
                records: MeetingsSharedArray(appState.meetingRows),
                settings: context.settings, isNarrow: context.isNarrow, location: context.location,
                showsPane: context.showsPane, showsRootPlaces: showsRootPlaces, places: panes.places,
                placeRevision: placeMemory.placesMade, folderExpanded: folderExpanded, folderEdit: folderEdit,
                titleQuery: titleQuery, matchCounts: matchCounts, personFilter: personFilter,
                selectedFilter: selectedFilter, chosen: context.chosen, selection: context.selection,
                gridColumns: context.settings.view == .icons ? context.grid.columns : 0,
                foldersAsRows: context.settings.view == .icons && context.foldersAsRows,
                now: context.now, fixedNow: fixedNow, zoomFactor: zoom)
            HStack(spacing: 0) {
                MeetingsPanesShell(inputs: paneInputs, counterScope: counterScope) { inputs in
                    folderBrowserMain(context: context, columns: columns, showsRootPlaces: showsRootPlaces,
                                      places: panes.places, inputs: inputs)
                }
                .equatable()
                .environment(\.meetingsBrowserMainWidth, contentWidth)
                .environment(\.meetingsBrowserGridFit, context.grid)
                .id(pathVisits)
                if context.showsPane {
                    let previewInputs = MeetingsPreviewInputs(
                        announcements: appState.libraryAnnouncements,
                        records: paneInputs.records,
                        selection: context.selection, selectedMeetingID: context.selectedMeeting?.id,
                        selectedEvent: context.selectedEvent, titleQuery: titleQuery,
                        placeRevision: placeMemory.placesMade, now: context.now, fixedNow: fixedNow,
                        zoomFactor: zoom)
                    MeetingsPreviewShell(inputs: previewInputs, counterScope: counterScope) { _ in
                        folderPreviewPane(context: context)
                    }
                    .equatable()
                    .frame(width: preview)
                    // The facts of a meeting are pinned. In a low window they are cut at
                    // the edge, and never make the row taller than what is left for the list.
                    .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
                    .clipped()
                    .overlay(alignment: .leading) {
                        Rectangle().fill(TranscriberTheme.listHairline).frame(width: TranscriberListMetrics.actionPanelHairline)
                    }
                }
            }
            .frame(width: width, alignment: .leading)
        }
    }

    /// A list that ends on whole rows under a fade and "More below", with the scroll bar as the
    /// system setting draws it. `leadingInset` puts those words on the text line of the rows.
    private func meetingsFadingList<Content: View>(leadingInset: CGFloat,
                                                   @ViewBuilder content: @escaping () -> Content) -> some View {
        SidebarFadingScroll(surface: TranscriberTheme.backgroundBase, cue: .words(leadingInset: leadingInset),
                            keepsSystemScroller: true, content: content)
    }

    /// The room of the rows in a scroll view, clear of an always-visible scroll bar whether or not the
    /// list is long enough to show one, so a search that shortens it moves nothing.
    private func rowsWidth(in scrollWidth: CGFloat) -> CGFloat {
        TranscriberInlineTableLayout.rowWidth(scrollWidth: scrollWidth, margins: 0)
    }

    @ViewBuilder
    private func folderBrowserMain(context: FolderContext, columns: [FolderBrowserColumn],
                                   showsRootPlaces: Bool, places: CGFloat,
                                   inputs: MeetingsPanesInputs) -> some View {
        switch context.settings.view {
        case .icons, .list:
            // A list inside a place keeps the folder column, so the other places stay one click away.
            let root = showsRootPlaces ? columns.first : nil
            HStack(spacing: 0) {
                if let root {
                    listPlacesColumn(root, context: context)
                        .frame(width: rem(places))
                        .overlay(alignment: .trailing) {
                            Rectangle().fill(TranscriberTheme.listHairline)
                                .frame(width: TranscriberListMetrics.actionPanelHairline)
                        }
                }
                ScrollViewReader { reader in
                    Group {
                        if context.settings.view == .icons { folderIconGrid(context: context, inputs: inputs) }
                        else if context.isNarrow { narrowListView(context: context, inputs: inputs) }
                        else { folderListView(context: context, inputs: inputs) }
                    }
                    // Also at the start, so Back from a meeting shows the chosen row.
                    .onChange(of: context.chosen, initial: true) { _, item in
                        guard let item else { return }
                        Task { @MainActor in scrollToHighlight(item, view: context.settings.view, with: reader) }
                    }
                    // A new folder comes last, so its name field can lie below the window, where a lazy
                    // list never builds it and the letters would go to the search field.
                    .onChange(of: folderEdit?.cell, initial: true) { _, id in
                        guard let id else { return }
                        Task { @MainActor in scrollToHighlight(.folder(id), view: context.settings.view, with: reader) }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .columns:
            browserColumns(columns, places: places, context: context, inputs: inputs)
        }
    }

    /// The library's places beside a list. Like every list of places it marks only the row a person
    /// moved to. The path already names the place the list stands in.
    private func listPlacesColumn(_ root: FolderBrowserColumn, context: FolderContext) -> some View {
        meetingsFadingList(leadingInset: rem(TranscriberPageGrid.listTextInset)) {
            LazyVStack(alignment: .leading, spacing: 0) {
                columnPlaces(root, all: context.allSummary, highlighted: context.chosen, now: context.now,
                             offersNewFolder: context.isNarrow, wholeOnly: true)
            }
            .padding(.horizontal, MeetingsViewMetrics.plateInset)
            .padding(.vertical, TranscriberTheme.spacing8)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private func folderPreviewPane(context: FolderContext) -> some View {
        if context.selectedMeeting != nil || context.selectedEvent != nil {
            MeetingsDetailPane(
                meeting: context.selectedMeeting,
                event: context.selectedEvent,
                folders: appState.folders,
                controller: controller,
                links: context.selectedMeeting.map { personLinks($0.id) } ?? [],
                searchTerms: TranscriberSearchHighlightLogic.terms(in: titleQuery),
                sessionMeetingID: sessionMeetingID,
                onCopySummary: { copySummary($0) }
            )
        } else if let folder = context.selectedFolder {
            FolderSummaryDetail(summary: folder.drawingNewest { meetingGlyph($0) }, now: context.now,
                                kindLabel: context.selection == .all ? "Library" : nil) { id in
                controller.showMeetingDocument(id: id)
            }
        } else {
            MeetingsNothingSelected()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase)
        }
    }

    // MARK: FOLDER ICON VIEW

    private func folderGridItems(_ context: FolderContext) -> [FolderGridItem] {
        var items: [FolderGridItem] = []
        for folder in context.entries.folders {
            let key: FolderBrowserItem = folder.id.map { .folder($0) } ?? .unfiled
            items.append(FolderGridItem(id: folderGridID(key), item: key, folder: folder, meeting: nil))
        }

        return items
    }

    @ViewBuilder
    private func folderIconGrid(context: FolderContext, inputs: MeetingsPanesInputs) -> some View {
        let folderWidth = context.settings.iconSize.width
        let folderItems = folderGridItems(context)

        if context.entries.isEmpty {
            folderEmptyState(context: context)
        } else {
            let headerRoom = FolderBrowserLogic.folderHeaderRoom(
                tileHeight: rem(folderWidth) * FolderTile.heightRatio, captionRoom: MeetingsViewMetrics.tileCaptionRoom,
                gap: MeetingsViewMetrics.iconGridSectionSpacing)
            MeetingsMainWidthContent { width in
                // Rows and tiles rest whole and "More below" stands in its own band under the list, the
                // rule of the sidebar, so the words never lie over content.
                let room = rowsWidth(in: width)
                let column = FolderBrowserLogic.rowsColumn(pane: room)
                // "More below" stands on the text line of the column, also where the column is centred.
                SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                                    cue: .words(leadingInset: rem(TranscriberPageGrid.listTextInset) + (room - column) / 2)) {
                    MeetingsStill(inputs: inputs) { _ in
                        VStack(alignment: .leading, spacing: MeetingsViewMetrics.iconGridSectionSpacing) {
                            // Rows keep the pitch they have in List and Columns, and the 14 point gap
                            // only parts the blocks of the icon view.
                            if context.entries.allCount != nil {
                                VStack(alignment: .leading, spacing: 0) {
                                    pinnedScopes(context.entries, all: context.allSummary, highlighted: context.chosen,
                                                 now: context.now, wholeOnly: true)
                                }
                                .padding(.horizontal, MeetingsViewMetrics.plateInset)
                            }
                            if context.foldersAsRows {
                                VStack(alignment: .leading, spacing: 0) {
                                    TranscriberListSectionHeader(title: "Folders", count: context.entries.folders.count)
                                        .meetingsWholeRow(true, room: rem(FolderBrowserColumnRow.height))
                                    ForEach(context.entries.folders) { folder in
                                        if let id = folder.id {
                                            folderListRow(folder, id: id, highlighted: context.chosen, now: context.now)
                                                .meetingsWholeRow(true)
                                                .id(folderGridID(.folder(id)))
                                        }
                                    }
                                }
                                .padding(.horizontal, MeetingsViewMetrics.plateInset)
                            } else if !folderItems.isEmpty {
                                if !context.entries.folders.isEmpty {
                                    TranscriberListSectionHeader(title: "Folders", count: context.entries.folders.count)
                                        .padding(.horizontal, MeetingsViewMetrics.plateInset)
                                        .meetingsWholeRow(true, room: headerRoom)
                                }
                                MeetingsGridFitContent { fit in
                                    TranscriberTileGrid(
                                        items: folderItems,
                                        selection: Binding(
                                            get: { context.chosen.map { folderGridID($0) } },
                                            set: { id in if let id, let item = folderItems.first(where: { $0.id == id }) { folderSelection = item.item } }
                                        ),
                                        columns: context.grid.columns,
                                        // The grid scales the cell itself, so it takes the width before the zoom.
                                        itemWidth: fit.cellWidth / TranscriberTheme.zoom.factor,
                                        spacing: TranscriberTheme.spacing4,
                                        rowSpacing: MeetingsViewMetrics.tileRowSpacing,
                                        accessibilityLabel: { item in
                                            item.folder.map { FolderBrowserLogic.tileAccessibilityLabel($0, now: context.now) } ?? ""
                                        },
                                        media: { item, state in
                                            if let folder = item.folder {
                                                managedFolder(item.item, menuCorner: FolderTile.radius(width: folderWidth)) {
                                                    FolderTile(summary: folder, width: folderWidth, state: state)
                                                }
                                                .meetingsWholeRow(true, room: MeetingsViewMetrics.tileCaptionRoom)
                                            }
                                        },
                                        label: { item, state in
                                            if let folder = item.folder {
                                                FolderTileLabel(text: folder.name, state: state)
                                                    .meetingsWholeRow(true)
                                            }
                                        },
                                        meta: { item, _ in
                                            if let folder = item.folder {
                                                FolderTileMeta(text: FolderBrowserLogic.tileInfoLabel(folder))
                                                    .meetingsWholeRow(true)
                                            }
                                        },
                                        onOpen: { item in _ = folderOpen(item.item, context: context) }
                                    )
                                    .padding(.horizontal, fit.inset)
                                }
                            }
                            // Lazy like the other views. A plain stack builds every meeting of the library, and
                            // builds each one again at every step of a window resize.
                            LazyVStack(alignment: .leading, spacing: 0) {
                                historyRows(context.entries, location: context.location, context: context,
                                            wholeOnly: true)
                            }
                            .padding(.horizontal, MeetingsViewMetrics.plateInset)
                        }
                        .padding(.top, MeetingsViewMetrics.iconGridTopInset)
                    }
                    .equatable()
                    .frame(width: column, alignment: .topLeading)
                    .frame(maxWidth: .infinity)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { iconListHeight = $0 }
            }
        }
    }

    /// The reason a level is empty, in the middle of its free room. It brings its own scroll view,
    /// so it never stands inside another one. An empty folder takes a meeting dropped anywhere in it.
    @ViewBuilder
    private func folderEmptyState(context: FolderContext) -> some View {
        // The page actions or the narrow path row already name the default model.
        let placed = emptyState(showsModelControl: false).transcriberEmptyPlacement()
        if emptyCause == .folder {
            placed
                .contentShape(Rectangle())
                .onDrop(of: [FolderDragSession.type], isTargeted: nil) { _ in
                    defer { appState.folderDrag.clear() }
                    guard let target = context.location.folderID,
                          case .meeting(let id, let from)? = appState.folderDrag.source, from != target else { return false }
                    controller.moveMeeting(id: id, toFolder: target)
                    return true
                }
        } else {
            placed
        }
    }

    // MARK: FOLDER LIST VIEW

    /// The row width arithmetic of the list at a pane width.
    private func listMetrics(forPaneWidth width: CGFloat) -> (room: CGFloat, column: CGFloat, listWidth: CGFloat) {
        let room = rowsWidth(in: width)
        let column = FolderBrowserLogic.rowsColumn(pane: room)
        let listWidth = max(column - 2 * MeetingsViewMetrics.plateInset, MeetingsViewMetrics.listMinimumWidth)
        return (room, column, listWidth)
    }

    /// The table columns of the list at its pane width, with the measured cell widths of one pass.
    private func listTableLayout(context: FolderContext, rows: [FolderBrowserLogic.ListRow],
                                 width: CGFloat) -> TranscriberTableColumnLayout<FolderListColumn> {
        let metrics = listMetrics(forPaneWidth: width)
        return TranscriberInlineTableLayout.layout(
            FolderBrowserLogic.visibleListColumns(width: FolderBrowserLogic.rowsColumn(pane: width),
                                                  scale: TranscriberTheme.zoom.factor),
            tableWidth: metrics.listWidth,
            scale: TranscriberTheme.zoom.factor,
            measuredWidths: listWidths.widths(rows: rows, hasFolders: !context.entries.folders.isEmpty,
                                              now: context.now))
    }

    @ViewBuilder
    private func folderListView(context: FolderContext, inputs: MeetingsPanesInputs) -> some View {
        let _ = PerformanceCounters.count(.meetingsListDrawing)
        let rows = context.listRows
        let activeColumn = FolderListColumn.allCases.first { $0.sortKey == context.settings.sort.key }
        let layoutCache = MeetingsListLayoutCache()
        VStack(spacing: 0) {
            if !context.entries.folders.isEmpty {
                MeetingsMainWidthContent { width in
                    let metrics = listMetrics(forPaneWidth: width)
                    let layout = layoutCache.layout(width: width) {
                        listTableLayout(context: context, rows: rows, width: width)
                    }
                    TranscriberTableHeader(
                        layout: layout,
                        activeKey: activeColumn,
                        ascending: context.settings.sort.ascending,
                        onSort: { column in
                            setFolderSort(FolderBrowserLogic.headerClick(column.sortKey, current: context.settings.sort))
                        }
                    )
                    // A centred table keeps its heads over its cells, clear of the scroll bar's room
                    // as the rows are.
                    .frame(maxWidth: metrics.column < metrics.room ? metrics.listWidth : .infinity)
                    .frame(maxWidth: .infinity)
                    .padding(.trailing, metrics.column < metrics.room ? TranscriberInlineTableLayout.scrollerRoom() : 0)
                }
            }
            if rows.isEmpty {
                folderEmptyState(context: context)
            } else {
                MeetingsMainWidthContent { width in
                    let metrics = listMetrics(forPaneWidth: width)
                    // The list stands inside the plate inset, so the words take only what is left of
                    // the text line.
                    meetingsFadingList(leadingInset: rem(TranscriberPageGrid.listTextInset) - MeetingsViewMetrics.plateInset
                                       + max(metrics.room - metrics.column, 0) / 2) {
                        MeetingsStill(inputs: inputs) { _ in
                            LazyVStack(alignment: .leading, spacing: MeetingsViewMetrics.historyRowSpacing) {
                                ForEach(rows.filter { $0.meeting == nil }) { row in
                                    managedFolder(row.item, renameHeight: FolderBrowserListRowView.rowHeight) {
                                        MeetingsMainWidthContent { width in
                                            let layout = layoutCache.layout(width: width) {
                                                listTableLayout(context: context, rows: rows, width: width)
                                            }
                                            FolderBrowserListRowView(
                                                row: row,
                                                layout: layout,
                                                now: context.now,
                                                isSelected: context.chosen == row.item,
                                                onSelect: { folderSelection = row.item },
                                                onOpen: { _ = folderOpen(row.item, context: context) },
                                                onToggleDisclosure: {
                                                    if let id = row.summary?.id { toggleFolderExpanded(id) }
                                                },
                                                meetingGlyph: row.meeting.map { meetingGlyph($0.id) } ?? .symbol("waveform")
                                            )
                                        }
                                    }
                                    .meetingsWholeRow(true)
                                    .id(row.item)
                                }
                                historyRows(context.entries, location: context.location, context: context, wholeOnly: true)
                            }
                            .padding(.vertical, TranscriberTheme.spacing4)
                        }
                        .equatable()
                        .frame(width: metrics.listWidth, alignment: .leading)
                        .frame(maxWidth: .infinity)
                        .keepsPlaceThroughZoom()
                    }
                }
            }
        }
        .padding(.horizontal, MeetingsViewMetrics.plateInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// One list level: the places it holds, then its meetings. An outline with columns has no room here.
    @ViewBuilder
    private func narrowListView(context: FolderContext, inputs: MeetingsPanesInputs) -> some View {
        if context.entries.isEmpty {
            folderEmptyState(context: context)
        } else {
            narrowRows(context: context, inputs: inputs)
        }
    }

    private func narrowRows(context: FolderContext, inputs: MeetingsPanesInputs) -> some View {
        MeetingsMainWidthContent { width in
            meetingsFadingList(leadingInset: rem(TranscriberPageGrid.listTextInset)) {
                MeetingsStill(inputs: inputs) { _ in
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if let level = context.columns.last, level.entries.allCount != nil || !level.entries.folders.isEmpty {
                            columnPlaces(level, all: context.allSummary, highlighted: context.chosen, now: context.now,
                                         offersNewFolder: context.isNarrow, wholeOnly: true)
                        }
                        historyRows(context.entries, location: context.location, context: context, wholeOnly: true)
                    }
                    .padding(.horizontal, MeetingsViewMetrics.plateInset)
                    .padding(.top, context.location == .library ? TranscriberTheme.spacing8 : 0)
                    .padding(.bottom, TranscriberTheme.spacing12)
                }
                .equatable()
                .frame(width: rowsWidth(in: width), alignment: .leading)
                .keepsPlaceThroughZoom()
            }
        }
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
        // A name field that never got the keyboard would hold the keys of the next page.
        endFolderEdit()
        folderSelection = nil
        folderExpanded = []
        folderTypePrefix = ""
        controller.openFolderBrowser(location)
    }

    /// Opens a part of the path as a fresh page. A search and a person belong to the list they
    /// narrowed, so both end here, while the date range and the source stay as the page's own
    /// settings. A meeting opened from People or an activity feed leaves that page too, since its
    /// path names the Meetings library.
    private func openPathPlace(_ location: MeetingsFolderLocation) {
        titleQuery = ""
        personFilter = nil
        chrome.showsPeople = false
        appState.meetingsActivity = .meetings
        pathVisits += 1
        folderNavigate(to: location)
    }

    private func folderStepBack() {
        endFolderEdit()
        folderSelection = nil
        folderExpanded = []
        controller.stepPage(forward: false)
    }

    private func folderStepForward() {
        endFolderEdit()
        folderSelection = nil
        folderExpanded = []
        controller.stepPage(forward: true)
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
        case .all:
            folderNavigate(to: .all)
            return true
        case .unfiled:
            folderNavigate(to: .unfiled)
            return true
        case .meeting(let id):
            controller.showMeetingDocument(id: id)
            return true
        }
    }

    private func folderCrumbSections(_ crumb: FolderBrowserCrumb, context: FolderContext) -> [TranscriberActionSection] {
        let choices = FolderBrowserLogic.menuChoices(
            for: crumb, location: context.location, folders: appState.folders, summaries: context.summaries)
        let destination: MeetingsFolderLocation
        switch crumb.kind {
        case .root: destination = .library
        case .folder(let id): destination = .folder(id)
        default: return []
        }
        let open = TranscriberAction(id: "open-place", title: "Open \(crumb.title)", symbol: crumb.kind == .root ? "person.wave.2" : "folder") {
            openPathPlace(destination)
        }
        let actions = [open] + choices.map { choice in
            let count: Int?
            switch choice.location {
            case .all, .library: count = context.rows.count
            case .unfiled: count = context.summaries.first { $0.id == nil }?.count
            case .folder(let id): count = context.summaries.first { $0.id == id }?.count
            }
            let title = count.map { "\(choice.title) (\($0))" } ?? choice.title
            return TranscriberAction(
                id: "crumb-\(folderGridID(folderItem(for: choice.location)))",
                title: title,
                symbol: choice.location == .all ? "calendar" : choice.location == .unfiled ? "tray" : "folder",
                isChosen: choice.isChosen
            ) {
                openPathPlace(choice.location)
            }
        }
        return [TranscriberActionSection(id: "crumb-\(crumb.id)-folders",
                                    title: crumb.kind == .root ? "Meetings" : crumb.title,
                                    actions: actions)]
    }

    private func folderItem(for location: MeetingsFolderLocation) -> FolderBrowserItem {
        switch location {
        case .all, .library: return .all
        case .folder(let id): return .folder(id)
        case .unfiled: return .unfiled
        }
    }

    private func folderViewSwitch(_ settings: FolderBrowserSettings,
                                  size: TranscriberControlSize = .regular) -> some View {
        return TranscriberSegmentedControl(
            options: FolderBrowserViewMode.allCases,
            selection: Binding(get: { settings.view }, set: { setFolderView($0) }),
            accessibilityLabel: "View",
            selectedKind: .tinted,
            size: .control(size),
            title: { _ in "" },
            symbol: { $0.symbol },
            accessibilityTitle: { $0.label }
        )
        .help("View: icons, list or columns (⌃⌘1, ⌃⌘2, ⌃⌘3)")
    }

    private func folderSortChip(compact: Bool, sort: FolderSort? = nil,
                                sections: [TranscriberActionSection]? = nil) -> some View {
        let resolved = sort ?? folderSettings(for: effectiveFolderLocation).sort
        return TranscriberSortChip(
            itemID: "folder-sort-chip",
            title: resolved.key.label,
            ascending: resolved.ascending,
            sections: sections ?? folderSortMenuSections(resolved),
            compact: compact
        )
    }

    private func folderSortMenuSections(_ sort: FolderSort) -> [TranscriberActionSection] {
        let keys = FolderSortKey.allCases.map { key in
            TranscriberAction(
                id: "folder-sort-\(key.rawValue)",
                title: key.label,
                symbol: key.symbol,
                isChosen: sort.key == key
            ) {
                setFolderSort(FolderSort(key: key, ascending: key == sort.key ? sort.ascending : key.defaultAscending))
            }
        }
        let directions = [true, false].map { ascending in
            TranscriberAction(
                id: "folder-order-\(ascending ? "asc" : "desc")",
                title: sort.key.directionLabel(ascending: ascending),
                symbol: ascending ? "arrow.up" : "arrow.down",
                isChosen: sort.ascending == ascending
            ) {
                setFolderSort(FolderSort(key: sort.key, ascending: ascending))
            }
        }
        return [
            TranscriberActionSection(id: "sort-by", title: "Sort by", actions: keys),
            TranscriberActionSection(id: "order", title: "Order", actions: directions),
        ]
    }

    // MARK: FOLDER ACTION PANEL AND BAR

    private func folderActionSections(context: FolderContext) -> [TranscriberActionSection] {
        let _ = PerformanceCounters.count(.meetingsActionTreeBuilds)
        // Every width and zoom builds this one list, whatever the page's action row also offers.
        var own: [TranscriberActionSection] = []
        var export: [TranscriberActionSection] = []
        if let meeting = context.selectedMeeting {
            own = meetingSections(meeting)
            export = [TranscriberActionSection(id: "export", actions: [
                TranscriberAction(id: "export", title: "Export", symbol: "square.and.arrow.up",
                                  children: exportSections(meeting)),
            ])]
        } else if let event = context.selectedEvent {
            own = eventSections(event)
        }
        var sections: [TranscriberActionSection] = []
        sections.append(TranscriberActionSection(id: "view", title: "View", actions: folderViewActions(context)))
        sections.append(TranscriberActionSection(id: "new", title: "New", actions: [
            TranscriberAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus") {
                createFolder(parent: context.location.folderID)
            },
        ]))
        sections.append(TranscriberActionSection(id: "sort-by", title: "Sort by",
                                            actions: folderSortMenuSections(context.settings.sort).first?.actions ?? []))
        sections.append(TranscriberActionSection(id: "order", title: "Order",
                                            actions: folderSortMenuSections(context.settings.sort).last?.actions ?? []))
        let sizes = FolderIconSize.allCases.map { size in
            TranscriberAction(
                id: "folder-size-\(size.rawValue)",
                title: size.label,
                symbol: "square",
                isChosen: context.settings.iconSize == size
            ) {
                setFolderIconSize(size)
            }
        }
        // Inside a folder the icon size only resizes the folder tiles, so the row names that scope.
        let sizeTitle = FolderBrowserLogic.iconSizeControlTitle(view: context.settings.view, location: context.location)
        sections.append(TranscriberActionSection(id: "icon-size", title: sizeTitle, actions: sizes))
        sections.append(TranscriberActionSection(id: "defaults", actions: [
            TranscriberAction(id: "folder-use-defaults", title: "Use as defaults", symbol: "pin") {
                useFolderSettingsAsDefaults()
            },
        ]))
        sections.append(TranscriberActionSection(id: "screen", title: "Meetings", actions: screenActions()))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return Self.panelOrder(meeting: own, export: export, page: sections)
    }

    /// The panel's one order: what acts on the marked item, Export, the page's sections from View
    /// on, and the meeting's destructive rows last.
    static func panelOrder(meeting: [TranscriberActionSection], export: [TranscriberActionSection],
                           page: [TranscriberActionSection]) -> [TranscriberActionSection] {
        meeting.filter { $0.id != "delete" } + export + page + meeting.filter { $0.id == "delete" }
    }

    private func folderViewActions(_ context: FolderContext) -> [TranscriberAction] {
        var actions = FolderBrowserViewMode.allCases.map { mode in
            TranscriberAction(
                id: "folder-view-\(mode.rawValue)",
                title: mode.label,
                symbol: mode.symbol,
                shortcut: mode.shortcut,
                isChosen: mode == context.settings.view
            ) {
                setFolderView(mode)
            }
        }
        actions.append(MeetingsActivityActions.dateRange(availableFilters, current: selectedFilter,
                                                        label: { $0.label }) { selectedFilter = $0 })
        if let today = context.today, !today.overview.isEmpty {
            actions.append(TranscriberAction(id: "today-fold", title: TodayFinishedGroupLogic.foldTitle(isFolded: today.isFolded),
                                             symbol: today.isFolded ? "chevron.down" : "chevron.up") { toggleTodayFold(today) })
        }
        return actions
    }

    /// The panel's header stays up while a filter or a page changes the rows, so the section that
    /// carries the same name drops it.
    static func namingTitleOnce(_ title: String, in sections: [TranscriberActionSection]) -> [TranscriberActionSection] {
        sections.map { section in
            var section = section
            if section.title == title { section.title = nil }
            return section
        }
    }

    private func folderActionPanelOverlay(_ context: FolderContext, paneWidth: CGFloat) -> some View {
        let root = folderActionSections(context: context)
        let title = context.selectedMeeting?.title ?? context.selectedEvent?.title ?? context.locationTitle
        return GeometryReader { surface in
            // The panel stays 16 u inside the visible width, so a narrow window cuts no word or
            // key cap at the edge.
            let width = TranscriberActionPanelLogic.cappedWidth(maximum: TranscriberListMetrics.actionPanelWidth,
                                                                visibleWidth: min(surface.size.width, paneWidth))
            ZStack(alignment: TranscriberActionBarPlacement.header.panelAlignment) {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { closeActionPanel() }
                    .accessibilityHidden(true)
                TranscriberActionPanel(
                    pageTitle: panel.pageTitle,
                    sections: Self.namingTitleOnce(title, in: panel.visibleSections(root: root)),
                    selectedID: panel.selectedID(root: root),
                    query: $panel.query,
                    width: width,
                    header: AnyView(TranscriberActionSectionHeader(title: title)),
                    listedSections: panel.currentSections(root: root),
                    onRun: { run($0) }
                )
                .transcriberActionPanelInset()
            }
        }
        .onChange(of: panel.query) { _, _ in panel.selection = nil }
    }

    /// What Return does for the marked stop of the band or the marked item of the browser.
    private func folderPrimaryTitle(_ context: FolderContext) -> String? {
        todayPrimaryTitle(context)
            ?? restingReturnCard(context)?.event.map { eventPrimary($0).label }
            ?? recordingRowTitle(context)
            ?? FolderBrowserLogic.primaryActionTitle(selection: context.selection)
    }

    /// The bar and Command-K name the same action for the meeting that records.
    private func recordingRowTitle(_ context: FolderContext) -> String? {
        guard let id = context.selectedMeeting?.id, id == appState.recordingMeetingID else { return nil }
        return "Open notes"
    }

    /// The bar: the place, the primary action and Actions. On a wide page Move and Ask stand in the page
    /// action row and leave the bar. A narrow page has no such row, so its bar keeps them and counts
    /// the list where the path row has no room to.
    private func folderBarContent(_ context: FolderContext, width: CGFloat) -> MeetingsActionBarContent {
        var content = MeetingsActionBarContent(title: context.locationTitle, detail: nil, toast: toast,
                                               primaryLabel: folderPrimaryTitle(context))
        content.asksInWindow = true
        // A search without a match keeps the main action in its place, dim, as Move is beside it.
        if content.primaryLabel == nil, context.entries.isEmpty,
           !titleQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            content.primaryLabel = "Open meeting"
            content.primaryEnabled = false
        }
        guard context.isNarrow else {
            content.showsAsk = false
            return content
        }
        // The root lists places alone, so its figures come from the whole library.
        let counted = context.location == .library ? context.rows : context.entries.meetings
        content.detail = MeetingsCompactRailLogic.footerDetail(
            count: counted.count, totalDuration: counted.reduce(0) { $0 + $1.durationSeconds }, availableWidth: width)
        // Move keeps its place with nothing selected, so the bar does not shift as the marker moves.
        // The bar draws the action row's own Move, so the two can never disagree on when it is on.
        let move = pageActions(context).first { $0.id == "move" }
        content.secondaryLabel = move?.title
        content.secondaryShortcut = MeetingsBottomEdge.moveShortcut
        content.secondaryEnabled = move?.isEnabled ?? false
        return content
    }

    // MARK: FOLDER KEYBOARD

    private func folderTypeSelect(_ characters: String, context: FolderContext) -> Bool {
        guard !characters.isEmpty,
              characters.allSatisfy({ $0.isLetter || $0.isNumber || $0 == " " }) else { return false }
        // Space opens or folds the marked stop of the Today band, as it does from the search field.
        if FolderBrowserLogic.spaceBelongsToToday(characters, selection: context.today?.selection) { return false }
        if Date().timeIntervalSince(folderTypeLastAt) > 1.0 { folderTypePrefix = "" }
        folderTypeLastAt = Date()
        folderTypePrefix += characters
        let items = context.visibleItems
        let titles = items.map { item -> String in
            switch item {
            case .folder(let id): return appState.folders.first { $0.id == id }?.name ?? ""
            case .all: return "All meetings"
            case .unfiled: return "Unfiled"
            case .meeting(let id): return context.meetingsByID[id]?.title ?? ""
            }
        }
        let current = context.chosen.flatMap { items.firstIndex(of: $0) }
        guard let index = FolderBrowserLogic.typeSelectIndex(titles: titles, prefix: folderTypePrefix, from: current) else {
            return true
        }
        folderSelection = items[index]
        return true
    }

    /// Whether Up has nothing left above it in the browser, so it goes on into the Today band.
    private func isAtTop(_ context: FolderContext) -> Bool {
        let items = context.visibleItems
        // Nothing stands above a row nobody chose, so Up at rest goes on into the band.
        guard let chosen = context.chosen else { return true }
        guard context.keyView == .icons, let current = items.firstIndex(of: chosen) else {
            return chosen == items.first
        }
        let next = FolderBrowserLogic.iconIndex(current, count: items.count, columns: context.grid.columns,
                                                fullRows: context.entries.fullRowCount,
                                                sectionStart: items.count - context.entries.meetings.count, direction: .up)
        return next == nil || next == current
    }

    private func folderMove(_ offset: Int, context: FolderContext) -> Bool {
        if offset < 0, let last = context.today?.order.last, isAtTop(context) {
            todaySelection = last
            return true
        }
        switch context.keyView {
        case .icons:
            return folderGridMove(offset < 0 ? .up : .down, context: context)
        case .list, .columns:
            let order = context.visibleItems
            guard !order.isEmpty else { return false }
            if let next = TranscriberListSelection.moved(context.chosen, in: order, by: offset) {
                folderSelection = next
            }
            return true
        }
    }

    /// One arrow move in icon view. All meetings and Unfiled are a full row each, and the meetings
    /// start their own row under the folders, so Down from the last folder row lands on the
    /// meeting below it rather than a tile further on.
    private func folderGridMove(_ direction: TranscriberTileGridDirection, context: FolderContext) -> Bool {
        let items = context.visibleItems
        guard !items.isEmpty else { return false }
        let current = context.chosen.flatMap { items.firstIndex(of: $0) }
        let sectionStart = items.count - context.entries.meetings.count
        if let next = FolderBrowserLogic.iconIndex(current, count: items.count, columns: context.grid.columns,
                                                   fullRows: context.entries.fullRowCount,
                                                   sectionStart: sectionStart, direction: direction) {
            folderSelection = items[next]
        }
        return true
    }

    private func folderLeftArrow(context: FolderContext) -> Bool {
        switch context.keyView {
        case .icons:
            return folderGridMove(.left, context: context)
        case .list:
            guard let selection = context.chosen, case .folder(let id) = selection else { return false }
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
        switch context.keyView {
        case .icons:
            return folderGridMove(.right, context: context)
        case .list:
            guard let selection = context.chosen, case .folder(let id) = selection else { return false }
            guard appState.folders.contains(where: { $0.parentID == id }) else { return false }
            if !folderExpanded.contains(id) {
                toggleFolderExpanded(id)
                return true
            }
            return false
        case .columns:
            guard let selection = context.chosen else { return false }
            switch selection {
            case .all, .folder, .unfiled: return folderOpen(selection, context: context)
            case .meeting: return false
            }
        }
    }

    private func handleFolderKey(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus,
                                 context: FolderContext, columns: [FolderBrowserColumn]) -> Bool {
        // The whole action tree of the panel costs more than a key that never reads it, so it is
        // built on demand and once per key, on the paths that read it: the open panel and a key
        // that may be an action's shortcut. A plain arrow builds none of it.
        var builtRoot: [TranscriberActionSection]?
        func root() -> [TranscriberActionSection] {
            if let builtRoot { return builtRoot }
            let sections = folderActionSections(context: context)
            builtRoot = sections
            return sections
        }
        if let used = handleOpenSurfaceKey(command, root: root) { return used }
        if folderPathFocused, FolderBrowserLogic.pathKeeps(command) { return false }
        // The icon-size slider steps with Up and Down too while it holds the keyboard, and
        // Return means nothing to it, so those keys go to the slider rather than the tiles.
        if folderSliderFocused {
            switch command {
            case .moveUp, .moveDown, .activate: return false
            default: break
            }
        }
        if let handled = handleTodayKey(command, focus: focus, context: context) { return handled }
        switch command {
        case .moveUp: return folderMove(-1, context: context)
        case .moveDown: return folderMove(1, context: context)
        case .activate:
            guard let selection = context.selection else { return false }
            return folderOpen(selection, context: context)
        case .escape:
            return handlePageEscape()
        case .itemMenu:
            guard let selection = context.selection else { return false }
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: folderGridID(selection))
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }
            if focus == .multiLineEditor { return false }
            if shortcut == MeetingsBottomEdge.actionsShortcut { toggleActionPanel(); return true }
            if shortcut == MeetingsBottomEdge.personShortcut, let id = context.selectedMeeting?.id {
                return TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == TranscriberAvatarStack.triggerID(meetingID: id, index: 0) }, in: NSApp.keyWindow)
            }
            if shortcut == FolderBrowserLogic.backShortcut { folderStepBack(); return true }
            if shortcut == FolderBrowserLogic.forwardShortcut { folderStepForward(); return true }
            if shortcut == FolderBrowserLogic.enclosingShortcut { return folderGoEnclosing(context: context) }
            if shortcut == FolderBrowserLogic.openShortcut {
                guard let selection = context.selection else { return false }
                return folderOpen(selection, context: context)
            }
            if shortcut == .leftArrow { return folderLeftArrow(context: context) }
            if shortcut == .rightArrow { return folderRightArrow(context: context) }
            if let action = TranscriberActionPanelLogic.action(for: shortcut, in: root()) {
                run(action)
                return true
            }
            return false
        }
    }

}


/// The meeting directory uses the same bounded indexed queries as global search.
private struct MeetingPeopleDirectory: View {
    let controller: TranscriberController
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
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            if let selected {
                Button { self.selected = nil; meetings = [] } label: {
                    Label { Text("People") } icon: { TranscriberIcon(.caretLeft, size: TranscriberTheme.glyphMedium) }
                }.buttonStyle(.transcriber(.quiet))
                Text(selected.displayName).font(TranscriberTheme.title2())
                if let email = selected.emailAddress { Text(email).foregroundStyle(TranscriberTheme.textSecondary) }
                if meetings.isEmpty { Text("No meetings found.").foregroundStyle(TranscriberTheme.textSecondary) }
                ForEach(meetings) { meeting in
                    Button {
                        if let id = Int64(meeting.sourceID) { controller.showMeetingDocument(id: id) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                Text(meeting.title).font(TranscriberTheme.headline())
                                Text(meeting.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                            }
                            Spacer()
                            TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall).foregroundStyle(TranscriberTheme.textSecondary)
                        }.padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: TranscriberTheme.controlHeight).contentShape(Rectangle())
                    }.buttonStyle(.transcriber(.quiet))
                }
                if moreMeetings {
                    Button("Show more meetings") { Task { await loadMeetings(selected, append: true) } }
                        .buttonStyle(.transcriber(.quiet)).disabled(busy)
                }
            } else {
                TranscriberSearchField("Search people…", text: $query, isFocused: $peopleQueryFocused,
                                  accessibilityLabel: "Search people")
                    .transcriberListSearchBar(dragsWindow: false)
                if !duplicates.isEmpty {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        Label { Text("Possible duplicates") } icon: { TranscriberIcon(.users, size: TranscriberTheme.glyphMedium, weight: .state) }
                            .font(TranscriberTheme.headline())
                            .foregroundStyle(TranscriberTheme.warningText)
                        if duplicates.count == 100 {
                            Text("Showing the first 100 pairs.").font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        ForEach(duplicates) { pair in
                            HStack {
                                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                    Text("\(pair.first.displayName) · \(pair.second.displayName)")
                                    Text(pair.evidence.hasPrefix("contact:") ? "Same contact" : "Same email: \(pair.evidence)")
                                        .font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.warningText)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                                Button { candidate = pair } label: {
                                    Text("Review")
                                        .font(TranscriberTheme.callout())
                                        .padding(.horizontal, TranscriberTheme.spacing12)
                                        .padding(.vertical, TranscriberTheme.spacing8)
                                }
                                .buttonStyle(.transcriber(.secondary))
                                .fixedSize()
                                .disabled(busy)
                            }
                            .padding(TranscriberTheme.spacing16)
                            .background {
                                RoundedRectangle(cornerRadius: MeetingsViewMetrics.duplicateCardCorner)
                                    .fill(TranscriberTheme.backgroundRaised)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: MeetingsViewMetrics.duplicateCardCorner)
                                            .fill(TranscriberTheme.warningText.opacity(TranscriberTheme.opacitySubtle))
                                    }
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: MeetingsViewMetrics.duplicateCardCorner)
                                    .strokeBorder(TranscriberTheme.warningText.opacity(TranscriberTheme.opacityMedium), lineWidth: 1)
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
                                Button { Task { await undo(merge) } } label: { TranscriberButtonLabel("Undo") }
                                    .buttonStyle(.transcriber(.secondary, size: .regular)).disabled(busy)
                            }.padding(.vertical, TranscriberTheme.spacing4)
                        }
                    }
                    .disclosureGroupStyle(TranscriberDisclosureStyle())
                }
                if people.isEmpty {
                    Text("No people found.").foregroundStyle(TranscriberTheme.textSecondary)
                } else {
                    if people.count == 100 {
                        Text("Showing the first 100 people. Search to narrow the list.").font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    LazyVStack(spacing: 0) {
                        ForEach(people, id: \.participantIdentifier) { person in
                            Button { selected = person } label: {
                                HStack {
                                    PeopleMonogram(name: person.displayName)
                                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                        Text(person.displayName).font(TranscriberTheme.headline())
                                        if let email = person.emailAddress {
                                            Text(email).font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                                        }
                                    }
                                    Spacer()
                                    TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall).foregroundStyle(TranscriberTheme.textSecondary)
                                }.padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: TranscriberTheme.controlHeight).contentShape(Rectangle())
                            }.buttonStyle(.transcriber(.quiet))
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

// MARK: - RESTING CHOICE
extension FolderBrowserLogic {
    /// The row that wears the selection plate: a picture's preset, else the one the person moved
    /// to, while it is listed. A search typed is a move too, so Return opens its first result.
    /// Otherwise no row is chosen.
    static func chosenItem(presets: [FolderBrowserItem?], stored: FolderBrowserItem?,
                           items: [FolderBrowserItem], query: String) -> FolderBrowserItem? {
        if let item = (presets + [stored]).compactMap({ $0 }).first(where: { items.contains($0) }) { return item }
        return query.trimmingCharacters(in: .whitespaces).isEmpty ? nil : items.first
    }

    /// Whether Return runs the next Today card: the card is drawn, it has an action, and neither
    /// the band nor the browser holds a choice.
    static func returnRunsNextCard(chosen: FolderBrowserItem?, todaySelection: MeetingsListItemID?,
                                   isFolded: Bool, action: TodayCardAction) -> Bool {
        chosen == nil && todaySelection == nil && !isFolded && action != .none
    }
}

// MARK: - 11. MERGED BROWSER
private extension MeetingsView {
    /// The one home of New folder, Move, Copy notes, Export and Ask on a wide page, at every place
    /// of the library, with the models of the next meeting at the trailing end.
    func pageActionsRow(_ context: FolderContext) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberPageActions(actions: pageActions(context), rowHeight: TranscriberPageGrid.actionsRowHeight,
                                   wordInset: TranscriberPageGrid.listTextInset)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityIdentifier("meetings.pageActions")
            Spacer(minLength: TranscriberTheme.spacing8)
            MeetingsModelControlShell(inputs: MeetingsModelControlInputs(
                announcements: appState.libraryAnnouncements,
                zoomFactor: TranscriberTheme.zoom.factor),
                                      counterScope: counterScope) { _ in
                startModelControl(.fitting)
            }.equatable()
        }
        .padding(.trailing, TranscriberTheme.spacing16)
        .frame(height: rem(TranscriberPageGrid.actionsRowHeight))
    }

    private func pageActions(_ context: FolderContext) -> [TranscriberPageAction] {
        let meeting = context.selectedMeeting
        return [
            TranscriberPageAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus",
                             help: context.location.folderID == nil ? "Create a folder"
                                 : "Create a folder in \(context.locationTitle)") {
                createFolder(parent: context.location.folderID)
            },
            TranscriberPageAction(id: "move", title: "Move", symbol: "folder", isEnabled: meeting != nil,
                             help: "Move the selected meeting, Shift-Command-M") {
                runBarMove(in: folderActionSections(context: context))
            },
            TranscriberPageAction(id: "copy-notes", title: "Copy notes", symbol: "doc.on.doc", isEnabled: meeting != nil,
                             help: "Copy the selected meeting's notes") {
                guard let meeting else { return }
                controller.copyToClipboard(MeetingDetailView.notesCopyContent(
                    for: meeting, speakerNames: controller.speakerDisplayNames(meetingID: meeting.id)))
                showToast("Copied the notes")
            },
            TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up", isEnabled: meeting != nil,
                             help: "Export the selected meeting") {
                guard let meeting else { return }
                openExportPage(meeting)
            },
            TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right",
                             help: "Ask about these meetings, Command-J") {
                // The chat its key and the row of Command-K open, with the same draft and scope.
                controller.showMeetingChatWindow()
            },
        ]
    }

    /// The shared Export page for the document the preview shows: the notes, or the transcript of a
    /// meeting that has none, then the full meeting.
    fileprivate func exportSections(_ meeting: MeetingRecord) -> [TranscriberActionSection] {
        let current: MeetingExportContent = MeetingsDetailPane.summaryTitle(meeting) == "Transcript" ? .transcript : .notes
        return MeetingExporter.exportSections(currentContent: current) { choice in
            MeetingExporter.export(meeting: meeting, content: choice.content, format: choice.format,
                                   notesOverride: choice.content == .notes
                                       ? MeetingDetailView.notesExportOverride(for: meeting) : nil,
                                   speakerNames: controller.speakerDisplayNames(meetingID: meeting.id))
        }
    }

    @ViewBuilder
    func browserHeader(_ context: FolderContext, width: CGFloat) -> some View {
        // The narrow path ends at the place, so the selected title never folds the places away.
        let crumbs = FolderBrowserLogic.crumbs(location: context.location, selection: context.isNarrow ? nil : context.chosen,
                                               folders: appState.folders, summaries: context.summaries,
                                               meetings: context.rows)
        let rows = context.location == .library ? context.rows : context.entries.meetings
        let duration = FolderBrowserLogic.recordedLabel(rows.reduce(0) { $0 + $1.durationSeconds }) ?? "0m"
        let meta = "\(FolderBrowserLogic.countLabel(rows.count)) · \(duration)"
        let tight = width < MeetingsViewMetrics.tightPathRow
        let zoom = TranscriberTheme.zoom.factor
        let inputs = MeetingsHeaderInputs(
            announcements: appState.libraryAnnouncements,
            crumbs: crumbs, meta: meta, isNarrow: context.isNarrow, tight: tight,
            view: context.settings.view, iconSize: context.settings.iconSize, location: context.location,
            zoomFactor: zoom, summaries: MeetingsSharedArray(context.summaries), rowsCount: context.rows.count)
        MeetingsHeaderShell(inputs: inputs, counterScope: counterScope) { inputs in
            TranscriberPathBar(crumbs: inputs.crumbs, meta: inputs.isNarrow ? "" : inputs.meta,
                               visits: appState.pageVisits,
                               onFocusChange: { folderPathFocused = $0 }, onOpen: openPathPlace,
                               onBack: folderStepBack, onForward: folderStepForward,
                               menuSections: { folderCrumbSections($0, context: context) }) {
                let controls = MeetingsHeaderControlInputs(
                    announcements: inputs.announcements,
                    isNarrow: inputs.isNarrow, tight: inputs.tight, view: inputs.view,
                    iconSize: inputs.iconSize, location: inputs.location, zoomFactor: inputs.zoomFactor)
                MeetingsHeaderControlShell(inputs: controls, counterScope: counterScope) { controls in
                    HStack(spacing: controls.tight ? TranscriberTheme.spacing4 : TranscriberTheme.spacing8) {
                        if controls.isNarrow {
                            startModelControl(.fitting)
                        } else if controls.view == .icons {
                            TranscriberSlider(values: FolderIconSize.allCases,
                                         selection: Binding(get: { context.settings.iconSize }, set: setFolderIconSize),
                                         label: FolderBrowserLogic.iconSizeControlTitle(view: controls.view,
                                                                                        location: controls.location),
                                         valueLabel: { $0.label },
                                         trackWidth: FolderIconSize.medium.width,
                                         onFocusChange: { folderSliderFocused = $0 })
                        }
                        folderViewSwitch(context.settings, size: controls.tight ? .compact : .regular)
                    }
                }.equatable()
            }
        }.equatable()
    }

    func personLinks(_ id: Int64) -> [TranscriberPersonLink] {
        (appState.browserPeople[id] ?? []).map { person in
            let show: @MainActor (Bool) -> Void = { rename in
                appState.peopleDestination = (person, rename)
                appState.selectedTab = .people
            }
            return TranscriberPersonLink(person: person, card: {
                let rows = FolderBrowserLogic.filtered(appState.folderBrowserMeetings, people: appState.browserPeople,
                                                       personID: person.personID)
                let last = rows.compactMap { MeetingBrowserLogic.parseDate($0.startTime) }.max()
                let counts = Dictionary(grouping: rows.compactMap(\.folderID), by: { $0 }).mapValues(\.count)
                let folders = counts.keys.sorted { (counts[$0] ?? 0, $0) > (counts[$1] ?? 0, $1) }
                    .compactMap { key -> String? in
                        guard let name = MeetingsListLogic.folderPath(key, folders: appState.folders) else { return nil }
                        return "\(name) · \(counts[key] ?? 0)"
                    }
                return TranscriberPersonCard(name: person.displayName, count: rows.count, last: last, folders: folders)
            }, open: { show(false) }, filter: { personFilter = person }, rename: { show(true) })
        }
    }

    @ViewBuilder
    func pinnedScopes(_ entries: FolderBrowserEntries, all: FolderSummary, highlighted: FolderBrowserItem?,
                      now: Date, wholeOnly: Bool = false) -> some View {
        if let total = entries.allCount {
            let newest = FolderBrowserLogic.latestParts(all, now: now)
            let unfiled = entries.unfiled.map { FolderBrowserLogic.latestParts($0, now: now) }
            FolderBrowserColumnRow(symbol: "calendar", title: "All meetings", trailing: "\(total)",
                                   latest: newest.title, latestDate: newest.date,
                                   latestShortDate: all.newestMeetings.first.map { FolderBrowserLogic.compactDate($0.date, now: now) },
                                   showsChevron: true, isSelected: highlighted == .all,
                                   onSelect: { folderNavigate(to: .all) }, onOpen: { folderNavigate(to: .all) })
                .equatable()
                .meetingsWholeRow(wholeOnly)
                .id(FolderBrowserItem.all)
            managedFolder(.unfiled) {
                FolderBrowserColumnRow(symbol: "tray", title: "Unfiled", trailing: "\(entries.unfiled?.count ?? 0)",
                                       latest: unfiled?.title ?? "No meetings", latestDate: unfiled?.date,
                                       latestShortDate: entries.unfiled?.newestMeetings.first.map {
                                           FolderBrowserLogic.compactDate($0.date, now: now)
                                       },
                                       showsChevron: true, isSelected: highlighted == .unfiled,
                                       onSelect: { folderNavigate(to: .unfiled) }, onOpen: { folderNavigate(to: .unfiled) })
                    .equatable()
            }
            .meetingsWholeRow(wholeOnly)
            .id(FolderBrowserItem.unfiled)
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
        }
    }

    /// The folder a column stands for, nil for the root, All meetings and Unfiled.
    func columnFolderID(_ column: FolderBrowserColumn) -> Int64? {
        column.id.hasPrefix("folder-") ? Int64(column.id.dropFirst("folder-".count)) : nil
    }

    /// The places a level holds, above its meetings: All meetings and Unfiled at the root, then the
    /// level's folders under a header. `offersNewFolder` is false where the page action row is on
    /// screen, so New folder stands once.
    @ViewBuilder
    func columnPlaces(_ column: FolderBrowserColumn, all: FolderSummary, highlighted: FolderBrowserItem?, now: Date,
                      offersNewFolder: Bool, wholeOnly: Bool = false) -> some View {
        let parent = columnFolderID(column)
        pinnedScopes(column.entries, all: all, highlighted: highlighted, now: now, wholeOnly: wholeOnly)
        let folders = column.entries.folders.count
        // A subfolder column is named by its heading. The root's "Folders" over no folder and no
        // plus would head nothing.
        if parent != nil || (column.id == "root" && (folders > 0 || offersNewFolder)) {
            folderLevelHeader(parent == nil ? "Folders" : column.title, count: parent == nil ? folders : nil,
                              spoken: "New folder in \(column.title)",
                              create: offersNewFolder ? { createFolder(parent: parent) } : nil)
                // The heading leaves with its first row, so it never ends a list on its own.
                .meetingsWholeRow(wholeOnly, room: folders > 0 ? rem(FolderBrowserColumnRow.height) : 0)
        }
        ForEach(column.entries.folders) { folder in
            if let id = folder.id {
                folderListRow(folder, id: id, highlighted: highlighted, now: now)
                    .meetingsWholeRow(wholeOnly)
                    .id(FolderBrowserItem.folder(id))
            }
        }
    }

    /// A folder as the row of a list, with its name field while it is renamed and its menu otherwise.
    @ViewBuilder
    func folderListRow(_ folder: FolderSummary, id: Int64, highlighted: FolderBrowserItem?, now: Date) -> some View {
        if folderEdit?.cell == id {
            folderPlaceRow(folder, id: id, highlighted: highlighted, now: now,
                           nameEditor: AnyView(folderNameField(id, height: FolderBrowserColumnRow.nameFieldHeight)))
        } else {
            managedFolder(.folder(id)) {
                folderPlaceRow(folder, id: id, highlighted: highlighted, now: now)
            }
        }
    }

    /// The line over the folders of a level, with the button that adds one where `create` is given.
    /// The plus stands on the line of the carets under it, in a target of 24 points.
    func folderLevelHeader(_ title: String, count: Int? = nil, spoken: String, create: (() -> Void)?) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing6) {
                Text(title)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let count {
                    Text("\(count)")
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textTertiary)
            .help(title)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(count.map { "\(title), \($0)" } ?? title)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let create {
                Button(action: create) {
                    TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(width: rem(TranscriberListMetrics.caretHitSize), height: rem(TranscriberListMetrics.caretHitSize))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .help(spoken)
                .accessibilityLabel(spoken)
            }
        }
        .padding(.leading, rem(TranscriberListMetrics.rowInset))
        .padding(.trailing, rem(TranscriberListMetrics.rowInset)
                 - (rem(TranscriberListMetrics.caretHitSize) - TranscriberTheme.glyphSmall) / 2)
        .frame(height: rem(TranscriberBrowserMetrics.place))
    }

    func browserColumns(_ columns: [FolderBrowserColumn], places: CGFloat, context: FolderContext,
                        inputs: MeetingsPanesInputs) -> some View {
        MeetingsMainWidthContent { width in
            let widths = FolderBrowserLogic.columnWidths(available: width, count: columns.count, places: places)
            TranscriberBrowserColumns(columns: columns, width: width, places: places) { column, last in
                let columnInputs = MeetingsColumnInputs(panes: inputs, columnID: column.id, isLast: last)
                MeetingsColumnShell(inputs: columnInputs, counterScope: counterScope) { _ in
                    browserColumn(column, last: last, context: context, inputs: inputs)
                }
                .equatable()
                .environment(\.meetingsBrowserColumnWidth, last ? widths.last ?? width : widths.first ?? width)
            }
        }
    }

    func browserColumn(_ column: FolderBrowserColumn, last: Bool, context: FolderContext,
                       inputs: MeetingsPanesInputs) -> some View {
        let index = context.columns.firstIndex { $0.id == column.id } ?? 0
        let next = last ? nil : context.columns[index + 1].id
        let highlighted = last ? context.chosen : column.entries.items.first { folderGridID($0) == next }
        let parent = columnFolderID(column)
        let location = parent.map(MeetingsFolderLocation.folder) ?? (last ? context.location : .library)
        return ScrollViewReader { reader in
            Group {
                if last && column.entries.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        VStack(alignment: .leading, spacing: 0) {
                            columnPlaces(column, all: context.allSummary, highlighted: highlighted, now: context.now,
                                         offersNewFolder: context.isNarrow)
                        }
                        .padding(.horizontal, MeetingsViewMetrics.plateInset)
                        .frame(maxWidth: rem(TranscriberPageGrid.wideColumn))
                        .frame(maxWidth: .infinity)
                        folderEmptyState(context: context)
                    }
                    .padding(.top, TranscriberTheme.spacing8)
                } else {
                    MeetingsColumnWidthContent { width in
                        let room = rowsWidth(in: width)
                        let rowsColumn = FolderBrowserLogic.rowsColumn(pane: room)
                        meetingsFadingList(leadingInset: rem(TranscriberPageGrid.listTextInset)
                                           + max(room - rowsColumn, 0) / 2) {
                            MeetingsStill(inputs: inputs) { _ in
                                LazyVStack(alignment: .leading, spacing: 0) {
                                    columnPlaces(column, all: context.allSummary, highlighted: highlighted, now: context.now,
                                                 offersNewFolder: context.isNarrow, wholeOnly: true)
                                    historyRows(column.entries, location: location, context: context,
                                                columnScoped: true, compact: !last, wholeOnly: true)
                                }
                                .padding(.horizontal, MeetingsViewMetrics.plateInset)
                                .padding(.vertical, TranscriberTheme.spacing8)
                            }
                            .equatable()
                            .frame(width: rowsColumn, alignment: .leading)
                            .frame(maxWidth: .infinity)
                            .keepsPlaceThroughZoom()
                        }
                    }
                }
            }
            .onChange(of: highlighted, initial: true) { _, item in
                if let item { reader.scrollTo(item) }
            }
        }
    }

    func folderPlaceRow(_ folder: FolderSummary, id: Int64, highlighted: FolderBrowserItem?, now: Date,
                        nameEditor: AnyView? = nil) -> some View {
        let newest = FolderBrowserLogic.latestParts(folder, now: now)
        return FolderBrowserColumnRow(symbol: "folder", title: folder.name, trailing: "\(folder.count)",
                               latest: newest.title, latestDate: newest.date,
                               latestShortDate: folder.newestMeetings.first.map { FolderBrowserLogic.compactDate($0.date, now: now) },
                               showsChevron: true, isSelected: highlighted == .folder(id),
                               accessibilityLabel: FolderBrowserLogic.tileAccessibilityLabel(folder, now: now),
                               onSelect: { folderNavigate(to: .folder(id)) },
                               onOpen: { folderNavigate(to: .folder(id)) },
                               nameEditor: nameEditor)
            .equatable()
    }

    @ViewBuilder
    func historyRows(_ entries: FolderBrowserEntries, location: MeetingsFolderLocation, context: FolderContext,
                     columnScoped: Bool = false, compact: Bool = false, wholeOnly: Bool = false) -> some View {
        let groups = placeMemory.sections(entries.meetings, weekly: location.folderID != nil,
                                          now: context.now, sort: context.settings.sort)
        ForEach(groups) { group in
            // A day head leaves with its first row, so none stands alone over "More below".
            TranscriberListSectionHeader(title: group.title)
                .meetingsWholeRow(wholeOnly, room: rem(TranscriberListMetrics.avatarRowHeight))
            ForEach(group.rows) { row in
                if let meeting = appState.meetingRows.first(where: { $0.id == row.id }) ?? controller.meetingToDraw(id: row.id) {
                    if columnScoped {
                        MeetingsColumnWidthContent { width in
                            browserMeeting(meeting, location: location, context: context,
                                           listWidth: FolderBrowserLogic.rowsColumn(pane: width), compact: compact)
                        }
                        .meetingsWholeRow(wholeOnly)
                        .id(FolderBrowserItem.meeting(row.id))
                    } else {
                        MeetingsMainWidthContent { width in
                            browserMeeting(meeting, location: location, context: context,
                                           listWidth: FolderBrowserLogic.rowsColumn(pane: width), compact: compact)
                        }
                        .meetingsWholeRow(wholeOnly)
                        .id(FolderBrowserItem.meeting(row.id))
                    }
                }
            }
        }
    }

    /// A meeting row of the browser. A compact row sits in a 220 point column that is not the last
    /// one, so it keeps the title and the date and leaves the people and length to the wider views.
    /// The full row is title-first: the title takes the first line and the folder and match count
    /// sit on the secondary line, while the state, the faces and the time stay trailing. In a list
    /// under 400 points only the time and one face or the count of the faces stay trailing.
    func browserMeeting(_ meeting: MeetingRecord, location: MeetingsFolderLocation, context: FolderContext,
                        listWidth: CGFloat, compact: Bool = false) -> some View {
        let item = FolderBrowserItem.meeting(meeting.id)
        // The narrow page has no folder column beside the row, so a meeting of a folder below or
        // beside the open one names its whole path. One of the open folder names that folder alone.
        let own = appState.folders.first { $0.id == meeting.folderID }
        var folderNames = own.map { [$0.name] } ?? []
        if context.isNarrow, let own, own.id != location.folderID {
            folderNames = FolderBrowserLogic.ancestorChain(of: own.id, in: appState.folders).map(\.name)
        }
        var folder = folderNames.isEmpty ? "Unfiled" : folderNames.joined(separator: " / ")
        let links = personLinks(meeting.id)
        let terms = TranscriberSearchHighlightLogic.terms(in: titleQuery)
        let recordingIsLive = MeetingsRecordingOwnership.isLive(meeting, liveMeetingID: sessionMeetingID)
        var shown = MeetingsListLogic.accessories(for: meeting, folderName: nil, recordingIsLive: recordingIsLive,
                                                  isStarting: appState.isMeetingStarting,
                                                  isPaused: appState.isMeetingRecordingPaused,
                                                  fixedColumns: true, now: context.now)
        if location.folderID != nil, let date = MeetingBrowserLogic.parseDate(meeting.startTime) {
            // A folder groups by week, so its rows name the day.
            let day = date.formatted(.dateTime.weekday(.abbreviated).day())
            shown = shown.map { if case .column(_, .time) = $0 { return .column(day, .time) } else { return $0 } }
        }
        var subtitle = MeetingsListLogic.rowSubtitle(folder: folder, matchCount: matchCounts[meeting.id])
        var badge: TranscriberRowBadge?
        let tight = !compact && MeetingsListLogic.isTightRow(listWidth: listWidth, factor: TranscriberTheme.zoom.factor)
        let faceLimit = TranscriberAvatarStack.listFaces(width: listWidth / TranscriberTheme.zoom.factor)
        // A wider list can still be too small for one row: a long title beside a state badge.
        // Only a row with a state badge is asked, since only the badge can move out of the title's way.
        let hasBadge = shown.contains { if case .tag = $0 { true } else { false } }
        let crowded = !compact && !tight && hasBadge
            && rowCrowdsTitle(meeting.title, accessories: shown, people: links.count,
                              faceLimit: faceLimit, listWidth: listWidth)
        if compact {
            shown = shown.filter { if case .column(_, .time) = $0 { return true } else { return false } }
        } else if tight || crowded {
            (shown, badge, subtitle) = MeetingsListLogic.tightRow(shown, subtitle: subtitle)
        }
        // With the badge gone and still no room, the faces give way before the columns do.
        var oneFace = tight || (crowded && rowCrowdsTitle(meeting.title, accessories: shown, people: links.count,
                                                          faceLimit: faceLimit, listWidth: listWidth,
                                                          badgeOnSecondLine: badge != nil))
        var showsFaces = true
        var faceAndCount = false
        // A path too wide for the line loses its front, never the folder the meeting stands in.
        if !compact, folderNames.count > 1 {
            let room = secondLineRoom(badge: badge?.text, accessories: shown, people: links.count,
                                      faceLimit: oneFace ? 1 : faceLimit, listWidth: listWidth).room
            let others = TranscriberListColumn.tabularWidth(subtitle) - TranscriberListColumn.tabularWidth(folder)
            let cut = MeetingsListLogic.frontCutPath(folderNames, room: room - others,
                                                     width: { TranscriberListColumn.tabularWidth($0) })
            subtitle = subtitle.replacingOccurrences(of: folder, with: cut)
            folder = cut
        }
        if let badge {
            (subtitle, showsFaces) = tightSecondLine(subtitle, folder: folder, badge: badge.text,
                                                     accessories: shown, people: links.count,
                                                     faceLimit: oneFace ? 1 : faceLimit, listWidth: listWidth)
        }
        // Last, a title that would be cut takes room from the faces, where the preview names the people.
        if showsFaces, !compact, !links.isEmpty {
            func cuts(beside limit: Int?, faceAndCount: Bool = false) -> Bool {
                rowCrowdsTitle(meeting.title, accessories: shown, people: links.count, faceLimit: limit,
                               listWidth: listWidth, badgeOnSecondLine: badge != nil, faceAndCount: faceAndCount)
            }
            // A face beside the count stands between the full stack and the lone circle. Tight and
            // crowded rows have already given up room and keep their own form.
            let offersFaceAndCount = links.count > 1 && !tight && !crowded && !oneFace
            switch MeetingsListLogic.rowFaces(titleIsCut: cuts(beside: oneFace ? 1 : faceLimit),
                                              cutBesideFaceAndCount: !offersFaceAndCount
                                                  || cuts(beside: faceLimit, faceAndCount: true),
                                              cutBesideOneFace: cuts(beside: 1),
                                              previewNamesPeople: context.showsPane) {
            case .full: break
            case .faceAndCount: faceAndCount = true
            case .one: oneFace = true
            case .none: showsFaces = false
            }
        }
        // The row keeps its drawing while what it draws holds, so a key that moves the highlight
        // rebuilds only the rows that changed. The shell compares every value the row draws and
        // leaves the actions out, because they read the compared values or live state.
        func select() {
            if location != context.location { folderNavigate(to: location) }
            folderSelection = item
        }
        return EquatableMeetingRowView(
            meeting: meeting, isSelected: context.chosen == item,
            icon: MeetingsListLogic.icon(for: meeting, recordingIsLive: recordingIsLive,
                                         isStarting: appState.isMeetingStarting,
                                         isPaused: appState.isMeetingRecordingPaused),
            subtitleLine: compact ? nil : subtitle, badge: badge, highlights: terms, accessories: shown,
            links: links, showsFaces: showsFaces, oneFace: oneFace,
            faceLimit: faceAndCount ? 1 : oneFace ? nil : faceLimit,
            compact: compact,
            location: location, contextLocation: context.location, menuItemID: folderGridID(item),
            onSelect: select, onActivate: { controller.showMeetingDocument(id: meeting.id) },
            menuSections: { meetingSections(meeting) }, onMenuClose: { titleQueryFocused = true },
            onDragBegin: { appState.folderDrag.begin(.meeting(meeting.id, from: meeting.folderID)) }
        )
        .equatable()
    }

    /// Measures a meeting row as it would draw in a list of `listWidth` points.
    func rowCrowdsTitle(_ title: String, accessories: [TranscriberListAccessory], people: Int,
                        faceLimit: Int?, listWidth: CGFloat, badgeOnSecondLine: Bool = false,
                        faceAndCount: Bool = false) -> Bool {
        MeetingsListLogic.cutsTitle(
            title, rowWidth: rowsWidth(in: listWidth) - 2 * MeetingsViewMetrics.plateInset,
            accessories: accessories, people: people, faceLimit: faceLimit, badgeOnSecondLine: badgeOnSecondLine,
            faceAndCount: faceAndCount)
    }

    /// Fits the words after a row's badge into what the title column has left.
    func tightSecondLine(_ subtitle: String, folder: String, badge: String,
                         accessories: [TranscriberListAccessory], people: Int, faceLimit: Int?,
                         listWidth: CGFloat) -> (subtitle: String, showsFaces: Bool) {
        let room = secondLineRoom(badge: badge, accessories: accessories, people: people,
                                  faceLimit: faceLimit, listWidth: listWidth)
        return MeetingsListLogic.secondLine(subtitle, folder: folder, room: room.room,
                                            roomWithoutFaces: room.roomWithoutFaces,
                                            width: { TranscriberListColumn.tabularWidth($0) })
    }

    /// The room a meeting row has for the words of its second line.
    func secondLineRoom(badge: String?, accessories: [TranscriberListAccessory], people: Int, faceLimit: Int?,
                        listWidth: CGFloat) -> (room: CGFloat, roomWithoutFaces: CGFloat) {
        MeetingsListLogic.meetingRowRoom(
            rowWidth: rowsWidth(in: listWidth) - 2 * MeetingsViewMetrics.plateInset,
            accessories: accessories, people: people, faceLimit: faceLimit, badgeOnSecondLine: badge != nil,
            // The badge pads its word on both sides and stands a gap before the words.
            beforeWords: badge.map { TranscriberListColumn.tabularWidth($0) + 3 * TranscriberTheme.spacing6 } ?? 0)
    }

    func createFolder(parent: Int64?) {
        let name = "New Folder"
        let id = parent.map { controller.createSubfolder(name: name, parentID: $0) } ?? controller.createFolder(name: name)
        guard let id else { return }
        folderNavigate(to: parent.map(MeetingsFolderLocation.folder) ?? .library)
        folderSelection = .folder(id)
        folderEdit = TranscriberInlineEdit(cell: id, original: name)
    }

    /// Return: saves the name. One a sibling already has keeps the field open and says why.
    func commitFolder() {
        guard let edit = folderEdit else { return }
        if let warning = FolderBrowserLogic.renameWarning(edit, in: appState.folders) {
            showToast(warning)
            return
        }
        endFolderEdit()
    }

    /// Leaves the field and saves the name. One a sibling already has is not saved, and the folder
    /// keeps its own.
    func endFolderEdit() {
        guard let edit = folderEdit else { return }
        folderEdit = nil
        if let warning = FolderBrowserLogic.renameWarning(edit, in: appState.folders) {
            showToast(warning)
        } else if case .save(let name) = edit.commit(allowsEmpty: false) {
            controller.renameFolder(id: edit.cell, name: name)
        }
    }

    func placeActions(_ folder: MeetingFolder) -> [TranscriberActionSection] {
        FolderMenu.sections(for: folder, in: appState.folders, commands: FolderMenu.Commands(
            open: { folderNavigate(to: .folder(folder.id)) },
            createBeside: { createFolder(parent: folder.parentID) },
            createInside: { createFolder(parent: folder.id) },
            rename: { folderEdit = TranscriberInlineEdit(cell: folder.id, original: folder.name) },
            move: { controller.moveFolder(id: folder.id, toParent: $0) },
            reorder: { controller.reorderFolders(ids: $0, moved: folder.id) },
            delete: { folderToDelete = folder }
        ))
    }

    @ViewBuilder
    func managedFolder(_ item: FolderBrowserItem, renameHeight: CGFloat? = nil, menuCorner: CGFloat? = nil,
                       @ViewBuilder content: () -> some View) -> some View {
        if case .folder(let id) = item, let folder = appState.folders.first(where: { $0.id == id }) {
            if folderEdit?.cell == id {
                folderNameField(id)
                    .frame(height: renameHeight.map { rem($0) })
            } else {
                content()
                    .transcriberItemContextMenu(itemID: folderGridID(item), title: folder.name,
                                                lazySections: { placeActions(folder) },
                                                cornerRadius: menuCorner)
                    .onDrag {
                        appState.folderDrag.begin(.folder(id))
                    } preview: {
                        FolderDragChip(title: folder.name)
                    }
                    .onDrop(of: [FolderDragSession.type], delegate: FolderDropDelegate(
                        folderID: id, appState: appState, controller: controller))
            }
        } else if item == .unfiled {
            content().onDrop(of: [FolderDragSession.type], delegate: FolderDropDelegate(
                folderID: nil, appState: appState, controller: controller))
        } else { content() }
    }

    func folderNameField(_ id: Int64, height: CGFloat = TranscriberInlineTableMetrics.cellHeight) -> some View {
        TranscriberInlineTextCell(placeholder: "Folder name",
                             text: Binding(get: { folderEdit?.text ?? "" }, set: { folderEdit?.text = $0 }),
                             focus: $folderFocus, focusValue: id, isEditing: true, height: height,
                             accessibilityLabel: "Folder name", onSubmit: commitFolder)
            .onAppear {
                // A row that a scroll builds is not in the window yet. The focus was refused there, which
                // counts as leaving the field and ended the edit before a letter was typed.
                Task { @MainActor in folderFocus = id }
            }
    }
}

// MARK: - 12. PRISTINE LIBRARY
private extension MeetingsView {
    // MARK: PRISTINE LIBRARY

    /// The empty library draws the folder column and one merged empty pane. Folder creation and
    /// All meetings stay available, the total appears once in the footer and no separate preview
    /// pane says Nothing selected.
    func pristineLibraryPage(size: CGSize) -> some View {
        let context = makeFolderContext(width: size.width, height: size.height)
        return VStack(spacing: 0) {
            pristinePathHeader
            meetingStartNotices
            FilingNoticeBar(appState: appState)
            if context.today?.hasContent == true {
                todayBand(context, size: size, maximumHeight: nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 0) {
                pristineFolderColumn
                emptyState(showsModelControl: true).transcriberEmptyPlacement()
            }
        }
        .background(TranscriberTheme.backgroundBase)
        .overlay(alignment: .bottomTrailing) {
            if panel.isOpen {
                TranscriberActionPanelState.overlay(root: pristineActionSections, panel: $panel)
            }
        }
        .transcriberKeyMonitor(isActive: true, editorShortcuts: [MeetingsBottomEdge.askShortcut],
                               fieldTakesSpace: todayTakesSpace(context)) { command, focus in
            if let used = handleOpenSurfaceKey(command, root: { pristineActionSections }) { return used }
            if folderPathFocused, FolderBrowserLogic.pathKeeps(command) { return false }
            return handleTodayKey(command, focus: focus, context: context) ?? handlePristineKey(command)
        }
        .onChange(of: pristineBarContent, initial: true) { _, content in
            chrome.bar = content
        }
        .onChange(of: folderFocus) { previous, current in
            if previous != nil && current == nil { endFolderEdit() }
        }
        .onChange(of: chrome.actionsRequest) { _, _ in toggleActionPanel() }
        .onChange(of: chrome.primaryRequest) { _, _ in
            controller.startQuickNoteMeeting(folderID: appState.selectedFolderID)
        }
        .onChange(of: chrome.secondaryRequest) { _, _ in
            controller.importAudioFile(folderID: appState.selectedFolderID)
        }
        .onAppear {
            chrome.bar = pristineBarContent
            openPresetPanel()
        }
    }

    /// The empty library has no row to walk, so its keys are the bar's, the panel's and the
    /// shortcuts the panel lists.
    func handlePristineKey(_ command: TranscriberListCommand) -> Bool {
        if let used = handleOpenSurfaceKey(command, root: { pristineActionSections }) { return used }
        switch command {
        case .escape: return handlePageEscape()
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.actionsShortcut { toggleActionPanel(); return true }
            if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: pristineActionSections) else { return false }
            run(action)
            return true
        case .moveUp, .moveDown, .activate, .itemMenu: return false
        }
    }

    var pristineBarContent: MeetingsActionBarContent {
        MeetingsActionBarContent(title: "Meetings",
                                 detail: MeetingsEmptyLibraryLogic.footerDetail(count: 0),
                                 toast: toast)
    }

    /// The place the empty library stands on, for its path and its marked row. New meeting and
    /// Import audio file into the selected folder, so a selected folder wins over the location.
    var pristineLocation: MeetingsFolderLocation {
        let location = appState.selectedFolderID.map { MeetingsFolderLocation.folder($0) } ?? appState.folderBrowserLocation
        // Without a meeting the library root and All meetings are one place.
        return location == .library ? .all : location
    }

    /// The row the empty library marks. The library root and All meetings mark none, since either
    /// is where the page rests and nobody chose a row there.
    var pristineMarkedLocation: MeetingsFolderLocation? {
        let location = appState.selectedFolderID.map { MeetingsFolderLocation.folder($0) }
            ?? appState.folderBrowserLocation
        return location == .all || location == .library ? nil : location
    }

    var pristineFolderColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            pristineFolderRow(title: "All meetings", symbol: "calendar", location: .all)
            pristineFolderRow(title: "Unfiled", symbol: "tray", location: .unfiled)
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
            folderLevelHeader("Folders", count: appState.folders.filter { $0.parentID == nil }.count,
                              spoken: "New folder", create: { createFolder(parent: nil) })
            // A new folder is named here. A name field that is never drawn would hold the keys.
            ForEach(appState.folders.filter { $0.parentID == nil }, id: \.id) { folder in
                if folderEdit?.cell == folder.id {
                    folderNameField(folder.id)
                        .padding(.horizontal, rem(TranscriberListMetrics.rowInset))
                        .frame(height: rem(FolderBrowserColumnRow.height))
                } else {
                    pristineFolderRow(title: folder.name, symbol: "folder", location: .folder(folder.id))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, TranscriberTheme.spacing8)
        .padding(.horizontal, MeetingsViewMetrics.plateInset)
        .frame(width: rem(MeetingsCompactRailLogic.folderColumnWidth), alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .trailing) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(width: TranscriberTheme.hairline)
        }
    }

    /// A place of the empty library, so it has no count and no newest meeting to name.
    func pristineFolderRow(title: String, symbol: String, location: MeetingsFolderLocation) -> some View {
        FolderBrowserColumnRow(symbol: symbol, title: title, trailing: "", latest: "No meetings",
                               showsChevron: true, isSelected: location == pristineMarkedLocation,
                               onSelect: { controller.openFolderBrowser(location) },
                               onOpen: { controller.openFolderBrowser(location) })
    }

    var pristineActionSections: [TranscriberActionSection] {
        let actions: [TranscriberAction] = [
            TranscriberAction(id: "new-meeting", title: TranscriberCreationActions.newMeetingTitle,
                         symbol: "plus", shortcut: MeetingsBottomEdge.newMeetingShortcut) {
                controller.startQuickNoteMeeting(folderID: appState.selectedFolderID)
            },
            TranscriberAction(id: "import-audio", title: TranscriberCreationActions.importAudioTitle,
                         symbol: "tray.and.arrow.down") {
                controller.importAudioFile(folderID: appState.selectedFolderID)
            },
            TranscriberAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus") {
                createFolder(parent: nil)
            },
        ]
        var sections = [TranscriberActionSection(id: "create", title: "Create", actions: actions)]
        sections.append(TranscriberActionSection(id: "screen", title: "Meetings", actions: screenActions()))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    /// The path of an empty library names the place its rows mark, in the row every other place has.
    var pristinePathHeader: some View {
        let crumbs = FolderBrowserLogic.crumbs(location: pristineLocation, selection: nil, folders: appState.folders,
                                               summaries: [], meetings: [])
            .map { FolderBrowserCrumb(kind: $0.kind, title: $0.title, symbol: $0.symbol, isLocation: $0.isLocation, hasMenu: false) }
        return TranscriberPathBar(crumbs: crumbs, meta: "", visits: appState.pageVisits,
                                  onFocusChange: { folderPathFocused = $0 }, onOpen: openPathPlace,
                                  onBack: folderStepBack, onForward: folderStepForward,
                                  menuSections: { _ in [] }) { EmptyView() }
    }
}

// MARK: - 13. TODAY BAND
private extension MeetingsView {
    func todayState(now rawNow: Date, height: CGFloat) -> TodayState? {
        let calendar = Calendar.current
        let now = fixedNow ?? TodayOverviewMemory.minuteStart(rawNow)
        let scope = MeetingsListLogic.todayBandScope(at: effectiveFolderLocation, query: titleQuery,
                                                     filtersPerson: personFilter != nil)
        guard scope != .hidden else { return nil }
        // Unfiled is a place of the browser and no filter of the loaded rows, so its band filters here.
        let meetings = effectiveFolderLocation == .unfiled ? todayOverviews.unfiled(scopedMeetings) : scopedMeetings
        let upcoming = scope.events(appState.todayBandEvents)
        let knownAs = appState.calendarMeetingNames
        let isStarting = appState.isMeetingStarting && !appState.isMeetingRecording
        let key = TodayOverviewMemory.Key(now: now, minute: TodayOverviewMemory.minute(now), meetings: meetings,
                                          upcoming: upcoming, knownAs: knownAs, isStarting: isStarting,
                                          calendar: calendar)
        let overview = todayOverviews.overview(for: key, scope: counterScope) {
            TodayOverviewLogic.overview(meetings: meetings, upcoming: upcoming, knownAs: knownAs, now: now,
                                        calendar: calendar, isStarting: isStarting)
        }
        guard scope.shows(overview) else { return nil }
        let isCompact = TodayBandLayout.isCompact(height: height, factor: TranscriberTheme.zoom.factor)
        let isFolded = appState.config.meetingsTodayFolded
        let isExpanded = finishedExpandedPreset ?? (finishedExpandedDay == overview.day)
        let order = isFolded ? [] : MeetingsListLogic.order(
            today: overview, groups: [], isFinishedExpanded: isExpanded,
            finishedRowLimit: TodayBandLayout.finishedRowLimit(isCompact: isCompact))
        let selection = [renderSelection, todaySelection].compactMap { $0 }.first { order.contains($0) }
        return TodayState(now: now, overview: overview, isCompact: isCompact, isFolded: isFolded,
                          isFinishedExpanded: isExpanded,
                          calendarAccess: scope == .library ? appState.calendarAccess : nil,
                          accessNotice: scope == .library ? appState.calendarAccessNotice : nil,
                          order: order, selection: selection)
    }

    /// The band redraws on its own minute schedule so the day line and the live minutes stay
    /// current without rebuilding the list below it.
    @ViewBuilder
    func todayBand(_ context: FolderContext, size: CGSize, maximumHeight: CGFloat?) -> some View {
        if context.today != nil {
            SwiftUI.TimelineView(.everyMinute) { timeline in
                if let today = todayState(now: fixedNow ?? timeline.date, height: size.height) {
                    let zoom = TranscriberTheme.zoom.factor
                    let inputs = MeetingsTodayBandInputs(
                        announcements: appState.libraryAnnouncements,
                        overview: today.overview,
                        now: today.now,
                        selection: today.selection?.todayCardID,
                        columns: TodayOverviewBand.columns(forWidth: size.width / zoom),
                        isCompact: today.isCompact,
                        holdsSecondRow: TodayBandLayout.holdsSecondRow(height: size.height, factor: zoom),
                        isFolded: today.isFolded,
                        isFinishedExpanded: today.isFinishedExpanded,
                        isFinishedDisclosureSelected: today.selection == .todayFinishedToggle,
                        calendarAccess: today.calendarAccess,
                        accessNotice: today.accessNotice,
                        maximumHeight: maximumHeight,
                        isNarrow: context.isNarrow,
                        showsPane: context.showsPane,
                        zoomFactor: zoom)
                    MeetingsTodayBandShell(inputs: inputs, counterScope: counterScope) { inputs in
                        TodayOverviewBand(
                            overview: inputs.overview,
                            now: inputs.now,
                            selection: inputs.selection,
                            recordingID: appState.recordingMeetingID,
                            isPaused: appState.isMeetingRecordingPaused,
                            recordedTime: appState.meetingRecordedTime,
                            columns: inputs.columns,
                            rowAction: { todayRowAction($0) },
                            joinsNext: todayJoinTarget(today) != nil,
                            onNextMeeting: { _ = jumpToNextMeeting(today) },
                            isFinishedExpanded: inputs.isFinishedExpanded,
                            isFinishedDisclosureSelected: inputs.isFinishedDisclosureSelected,
                            captureMode: { todayCaptureMode($0) },
                            onSetCaptureMode: { card, mode in setCaptureMode(mode, for: card) },
                            menuSections: { todayMenuSections($0) },
                            onMenuSelect: { todaySelection = .today($0.id) },
                            onMenuClose: { titleQueryFocused = true },
                            isCompact: inputs.isCompact,
                            holdsSecondRow: inputs.holdsSecondRow,
                            isFolded: inputs.isFolded,
                            onToggleFold: { toggleTodayFold(today) },
                            upNext: upNextLine(today),
                            calendarAccess: inputs.calendarAccess,
                            accessNotice: inputs.accessNotice,
                            onGrantAccess: { Task { await controller.grantCalendarAccess() } },
                            onDismissAccess: { controller.updateConfig { $0.showCalendarAccessRow = false } },
                            onSelect: { selectToday($0, context: context) },
                            onActivate: { activateToday(.today($0), context: context) },
                            onRunRowAction: { card, row in runTodayAction(row.action, for: card) },
                            onToggleFinished: { toggleFinished(today) },
                            maximumHeight: inputs.maximumHeight
                        )
                    }.equatable()
                }
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
            // Access given in System Settings shows as soon as the person comes back.
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                guard appState.calendarAccess?.readable == false else { return }
                Task { await controller.calendarAccessDidChange() }
            }
        }
    }

    /// The Up next line, which stands in the place of the band while it is folded.
    func upNextLine(_ today: TodayState) -> AnyView? {
        guard today.isFolded, let next = today.nextUpcoming, let event = next.event else { return nil }
        let recordingTitle = appState.isMeetingRecording ? recordingMeeting?.title ?? "A meeting" : nil
        return AnyView(
            FolderBrowserTodayLine(card: next, more: today.overview.upcomingCount - 1, action: eventPrimary(event).label,
                                   onJoinNext: { runTodayAction(todayRowAction(next).action, for: next) },
                                   explanation: recordingTitle.map {
                                       "\($0) is recording. Joining opens the call without transcription."
                                   },
                                   captureMode: eventCaptureMode(event),
                                   onSelectCaptureMode: { setCaptureMode($0, for: event) },
                                   models: controller.meetingModelMenu(for: .event(event)))
                .transcriberItemContextMenu(itemID: "next-\(event.id)", title: next.title, sections: todayMenuSections(next))
        )
    }

    func toggleTodayFold(_ today: TodayState) {
        todaySelection = nil
        controller.updateConfig { $0.meetingsTodayFolded = !today.isFolded }
    }

    /// Opens or closes the finished group and keeps its disclosure selected, so a collapse lands
    /// on the control that closed the rows.
    func toggleFinished(_ today: TodayState) {
        finishedExpandedDay = today.isFinishedExpanded ? nil : today.overview.day
        todaySelection = .todayFinishedToggle
    }

    // MARK: TODAY ACTIONS

    func todayRowAction(_ card: TodayCard) -> TodayCardRowAction {
        TodayCardActionLogic.resolve(kind: card.kind, hasMeetingURL: card.event?.meetingURL != nil,
                                     joinDefault: appState.config.meetingJoinDefaultAction, isRecordingBusy: isRecordingBusy)
    }

    /// Stop asks through the shared warning first. A join and Add to meetings are what Return does.
    func runTodayAction(_ action: TodayCardAction, for card: TodayCard) {
        switch action {
        case .stop:
            guard ownsRecording(card) else { return }
            controller.requestStopMeetingRecording()
        case .join(let join):
            guard let event = card.event, let url = event.meetingURL else { return }
            performJoinAction(join, for: event, meetingURL: url)
        case .addToMeetings:
            guard let event = card.event else { return }
            controller.createMeetingFromCalendarEvent(event, folderID: nil)
            showToast("Added \(event.title)")
        case .none:
            todaySelection = .today(card.id)
        }
    }

    /// A click on a card or a finished row. A narrow page without a preview has nothing to show a
    /// selected meeting in, so the click opens it. The wide page always has one to open. An event is only selected, since opening one
    /// would join or record.
    func selectToday(_ id: TodayCardID, context: FolderContext) {
        todaySelection = .today(id)
        if context.isNarrow, !context.showsPane, case .meeting(let meetingID) = id {
            controller.showMeetingDocument(id: meetingID)
        }
    }

    /// Return or a double click: a meeting opens, an event runs its primary action.
    func activateToday(_ item: MeetingsListItemID, context: FolderContext) {
        guard let today = context.today else { return }
        if item == .todayFinishedToggle { toggleFinished(today); return }
        guard let card = today.overview.cards.first(where: { $0.id == item.todayCardID }) else { return }
        if case .meeting(let id) = card.id {
            controller.showMeetingDocument(id: id)
        } else {
            runTodayAction(todayRowAction(card).action, for: card)
        }
    }

    func todayPrimaryTitle(_ context: FolderContext) -> String? {
        guard let today = context.today, let item = today.selection else { return nil }
        if item == .todayFinishedToggle { return today.isFinishedExpanded ? "Hide finished" : "Show finished" }
        if let event = today.selectedEvent { return eventPrimary(event).label }
        return today.selectedCard.map(ownsRecording) == true ? "Open notes" : "Open meeting"
    }

    /// Whether a live card is the meeting that records, and not a left-over recording status.
    func ownsRecording(_ card: TodayCard) -> Bool {
        appState.recordingMeetingID.map { card.id == .meeting($0) } ?? false
    }

    /// An event shows the mode its recording will start in, the live card the mode it records in.
    func todayCaptureMode(_ card: TodayCard) -> TodayCardCaptureMode? {
        switch card.kind {
        case .upcoming: return card.event.map { TodayCardCaptureMode(mode: eventCaptureMode($0)) }
        case .live: return ownsRecording(card) ? liveCaptureMode : nil
        case .recorded: return nil
        }
    }

    func setCaptureMode(_ mode: MeetingCaptureMode, for card: TodayCard) {
        if let event = card.event {
            setCaptureMode(mode, for: event)
        } else if ownsRecording(card) {
            controller.setActiveMeetingCaptureMode(mode)
        }
    }

    // MARK: TODAY KEYBOARD

    /// The search field keeps the keyboard, so Space reaches the finished disclosure only here.
    func todayTakesSpace(_ context: FolderContext) -> Bool {
        !panel.isOpen && MeetingsListLogic.takesSpaceFromSearch(selection: context.today?.selection, query: titleQuery)
    }

    /// The keys of the band, or nil when the browser below handles the command: Command-T from
    /// anywhere on the page, and with a stop of the band selected the arrows, Return, Space and
    /// the item menu. Down past the last stop lands on the first row below.
    func handleTodayKey(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus,
                        context: FolderContext) -> Bool? {
        if command == .shortcut(MeetingsBottomEdge.todayShortcut), focus != .multiLineEditor {
            if let today = context.today { return jumpToNextMeeting(today) }
            return joinNextBesideSearch(now: fixedNow ?? Date())
        }
        guard let today = context.today else { return nil }
        guard let selection = today.selection else {
            guard command == .activate, focus != .multiLineEditor,
                  let card = restingReturnCard(context) else { return nil }
            runTodayAction(todayRowAction(card).action, for: card)
            return true
        }
        switch command {
        case .moveUp, .shortcut(.leftArrow):
            return moveToday(-1, from: selection, today: today, context: context)
        case .moveDown, .shortcut(.rightArrow):
            return moveToday(1, from: selection, today: today, context: context)
        case .activate, .shortcut(TranscriberShortcut(" ")):
            switch MeetingsListLogic.activation(for: command, selection: selection) {
            case .toggleFinishedDisclosure: toggleFinished(today)
            case .activateSelection: activateToday(selection, context: context)
            case .none: return nil
            }
            return true
        case .itemMenu:
            guard let card = selection.todayCardID else { return false }
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: TodayOverviewBand.menuItemID(card))
        default:
            return nil
        }
    }

    func moveToday(_ offset: Int, from selection: MeetingsListItemID, today: TodayState, context: FolderContext) -> Bool {
        guard let index = today.order.firstIndex(of: selection) else { return false }
        let next = index + offset
        if today.order.indices.contains(next) {
            todaySelection = today.order[next]
        } else if offset > 0, let first = context.visibleItems.first {
            folderSelection = first
        }
        return true
    }

    /// The next card, which wears the Return key cap, while Return is still its own: nothing is
    /// chosen in the band or the browser.
    func restingReturnCard(_ context: FolderContext) -> TodayCard? {
        guard let today = context.today, let next = today.nextUpcoming,
              FolderBrowserLogic.returnRunsNextCard(chosen: context.chosen, todaySelection: today.selection,
                                                    isFolded: today.isFolded, action: todayRowAction(next).action)
        else { return nil }
        return next
    }

    /// The event Command-T joins, nil while a meeting records or when the next one has no call.
    func todayJoinTarget(_ today: TodayState) -> TodayCard? {
        TodayFinishedGroupLogic.joinTarget(next: today.nextUpcoming, rowAction: todayRowAction, isRecordingBusy: isRecordingBusy)
    }

    /// Command-T where a search or a person hides the band. The words narrow the list and not the
    /// calendar, so the next meeting is joined all the same. There is no card to select then.
    func joinNextBesideSearch(now: Date) -> Bool? {
        guard let next = TodayFinishedGroupLogic.joinTargetBesideSearch(
            at: effectiveFolderLocation, meetings: scopedMeetings, events: appState.todayBandEvents,
            knownAs: appState.calendarMeetingNames, now: now,
            rowAction: todayRowAction, isRecordingBusy: isRecordingBusy) else { return nil }
        runTodayAction(todayRowAction(next).action, for: next)
        return true
    }

    /// Command-T: one press joins the next meeting. While a meeting records, or when nothing can
    /// be joined, the open band selects the recording or next card, or opens the finished group
    /// on the last one, and the folded band runs the action its line names.
    func jumpToNextMeeting(_ today: TodayState) -> Bool {
        if let next = todayJoinTarget(today) ?? (today.isFolded ? today.nextUpcoming : nil) {
            runTodayAction(todayRowAction(next).action, for: next)
            return true
        }
        guard let target = TodayFinishedGroupLogic.commandTarget(
            overview: today.overview, now: fixedNow ?? Date(), recordingID: appState.recordingMeetingID) else { return false }
        if today.isFolded { controller.updateConfig { $0.meetingsTodayFolded = false } }
        if target.expandsFinished { finishedExpandedDay = today.overview.day }
        todaySelection = .today(target.cardID)
        return true
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Meetings with the folder browser", traits: .fixedLayout(width: 1225, height: 800)) {
    let library = SampleLibrary.preview { library in
        library.controller.showMeetingsHome(folderID: nil)
    }
    return MeetingsView(appState: library.controller.appState, controller: library.controller)
        .environment(\.meetingsTodayNow, SampleLibrary.base.addingTimeInterval(1_800))
        .environment(\.meetingsFolderBrowserRender, MeetingsFolderBrowserRenderState(view: .icons))
}
#endif

// MARK: - WHOLE ROWS
private extension View {
    /// Draws a row or tile only while it stands whole, in the lists that end over a
    /// "More below" band. `room` is what still has to fit under it, such as a tile's caption.
    @ViewBuilder
    func meetingsWholeRow(_ isOn: Bool, room: CGFloat = 0) -> some View {
        if isOn { modifier(SidebarWholeRow(room: room)) } else { self }
    }
}

// MARK: - PAGE PARTS
/// The two parts of a page that scrolls as one, so the keyboard can bring either in sight.
private enum MeetingsPagePart: Hashable {
    case today, list
}

// MARK: - MEETINGS VIEW METRICS
/// Local lengths for the folder preview pane, icon grid and people duplicate rows. The theme
/// applies the window zoom when it reads a length.
private enum MeetingsViewMetrics {
    /// The plates of the lists run this close to the pane, so the text in them, 10 points further
    /// in, stands on the text line of the page.
    static var plateInset: CGFloat { rem(TranscriberPageGrid.listPlateInset) }
    static var iconGridSectionSpacing: CGFloat { rem(14) }
    static var tileRowSpacing: CGFloat { rem(14) }
    /// The gaps and the two caption lines under a folder tile's artwork.
    static var tileCaptionRoom: CGFloat { rem(44) }
    /// The narrowest table of the list view.
    static var listMinimumWidth: CGFloat { rem(240) }
    static var iconGridTopInset: CGFloat { rem(14) }
    /// The line of a section heading's words.
    static var sectionHeadingLine: CGFloat { rem(14) }
    /// A section heading of the icon view: its top room, its one line of words and its foot.
    @MainActor static var sectionHeadingHeight: CGFloat {
        TranscriberListSectionHeader.topInset + sectionHeadingLine + TranscriberTheme.spacing3
    }
    static var historyRowSpacing: CGFloat { rem(1) }
    /// A page narrower than this draws its view buttons compact, so the path keeps room to name
    /// the place.
    static var tightPathRow: CGFloat { rem(320) }
    static var duplicateCardCorner: CGFloat { rem(10) }
}

extension MeetingsView {
    private func reconcileFolderStates(_ folders: [MeetingFolder]) {
        let remaining = Set(folders.map(\.id))
        if let id = folderEdit?.cell, !remaining.contains(id) {
            folderEdit = nil
            folderFocus = nil
        }
        if let folder = folderToDelete, !remaining.contains(folder.id) { folderToDelete = nil }
        if case .some(.folder(let id)) = browserSelection, !remaining.contains(id) { browserSelection = nil }
        if let id = folderFocus, !remaining.contains(id) { folderFocus = nil }
        folderExpanded.formIntersection(remaining)
    }
}
