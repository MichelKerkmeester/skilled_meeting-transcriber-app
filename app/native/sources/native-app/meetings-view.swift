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
    @Environment(\.meetingsTodayNow) private var fixedNow
    @Environment(\.meetingsTodayFinishedExpanded) private var finishedExpandedPreset
    @Environment(\.meetingsListRenderSelection) private var renderSelection
    @Environment(\.meetingsListCollapsedSections) private var collapsedPreset
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.meetingsListOpenPanelQuery) private var openPanelQuery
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
    @State private var listSelection: MeetingsListItemID?
    /// The day whose finished group is open in the Today band. The local day keys the state,
    /// so a new day starts collapsed and a new launch or view starts collapsed again.
    @State private var finishedExpandedDay: Date?
    @State private var scrollTarget: MeetingsListItemID?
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
    @State private var draggingFolderID: Int64?
    @State private var dragOrderedFolders: [MeetingFolder]?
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

    /// Everything the keyboard, the action panel and the bottom bar read from one render.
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
                MeetingDetailView(
                    meeting: meeting,
                    controller: controller,
                    appState: appState,
                    onBack: onBack,
                    backLabel: appState.meetingChatDocumentTarget != nil ? "Back to Chat" : "Back to Meetings",
                    chrome: chrome,
                    onFilterPerson: { person in
                        personFilter = person
                        controller.showMeetingsHome()
                    }
                )
                .id(meeting.id)
            } else {
                browserView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TranscriberTheme.backgroundBase)
        .sheet(isPresented: $isGranolaImportPresented) {
            GranolaImportView(controller: controller)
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

    private func searchRow(compact: Bool) -> some View {
        TranscriberSearchBar(folderSearchPlaceholder, text: $titleQuery, isFocused: $titleQueryFocused,
                        count: TranscriberMatchCount.total(matchCounts.values),
                        accessibilityIdentifier: "meetings.titleFilter") {
            if let personFilter {
                Button { self.personFilter = nil } label: {
                    HStack(spacing: TranscriberTheme.spacing4) {
                        Text(personFilter.displayName).lineLimit(1)
                        TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                    }.transcriberScopeChip()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove filter for \(personFilter.displayName)")
            }
            folderSortChip(compact: compact)
            scopeMenu
        }
    }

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
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            HStack(spacing: TranscriberTheme.spacing12) {
                TranscriberStatsLine(
                    stats: ActivityStatsLogic.stats(dictation: appState.dictationStats,
                                                    meetings: appState.meetingStats,
                                                    showsMeetings: MeetingsListLogic.showsMeetingsFigure(
                                                        on: appState.meetingsActivity)),
                    onSelect: { controller.openInsights(section: $0) }
                )
                .featureTourTarget(.insightsEntry)
                Spacer(minLength: rem(8))
                TranscriberPrivacyControl(appState: appState, controller: controller)
                StatlineDateMenu(filters: availableFilters, current: selectedFilter, all: .all,
                                 label: { $0.label }) { selectedFilter = $0 }
            }
            .frame(minHeight: rem(18))
            if appState.privateMode {
                TranscriberPrivacyNote()
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing8)
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var searchPlaceholder: String {
        appState.selectedFolderID == nil ? "Search meetings…" : "Search \(currentScopeName)…"
    }

    /// The scope chip: the whole library or a folder, a source, an activity feed, or People.
    private var scopeMenu: some View {
        let showsMeetings = !appState.meetingsActivity.showsFeed
        let title = showsMeetings
            ? folderLocationTitle(effectiveFolderLocation)
            : appState.meetingsActivity.label
        return TranscriberMenuTrigger(itemID: "meetings.scope", title: "Meetings scope",
                                 sections: scopeSections(showsMeetings: showsMeetings),
                                 keepsSectionTitles: true,
                                 help: "Choose which meetings or activity to show",
                                 variant: .list) {
            TranscriberScopeChipLabel(title: title)
                .transcriberScopeChip()
        }
        .accessibilityLabel("Meetings scope")
    }

    /// The scope chip's sections: All meetings, Unfiled and the folders, Activity, Sources when
    /// shown, then People.
    private func scopeSections(showsMeetings: Bool) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        var meetingRows: [TranscriberAction] = [
            TranscriberAction(id: "scope-all", title: "All meetings", symbol: "tray",
                         mark: (showsMeetings && effectiveFolderLocation == .all) ? .on : .off) {
                appState.meetingsActivity = .meetings
                controller.showMeetingsHome(folderID: nil)
            },
        ]
        meetingRows.append(TranscriberAction(id: "scope-unfiled", title: "Unfiled", symbol: "tray",
                                        mark: showsMeetings && effectiveFolderLocation == .unfiled ? .on : .off) {
            appState.meetingsActivity = .meetings
            folderNavigate(to: .unfiled)
        })
        for folder in appState.folders {
            let title = MeetingsListLogic.folderPath(folder.id, folders: appState.folders) ?? folder.name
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

    private var isRecordingBusy: Bool {
        appState.isMeetingRecording || appState.isMeetingStarting
    }

    private func eventPrimary(_ event: UnifiedCalendarEvent) -> TodayEventPrimary {
        TodayEventPrimary.resolve(hasMeetingURL: event.meetingURL != nil,
                                  joinDefault: appState.config.meetingJoinDefaultAction,
                                  isRecordingBusy: isRecordingBusy)
    }

    private func meetingSections(_ meeting: MeetingRecord, title: String? = nil) -> [TranscriberActionSection] {
        let isLive = MeetingsRecordingOwnership.ownsRecording(meeting: meeting, isMeetingRecording: appState.isMeetingRecording)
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
        if MeetingsRecordingOwnership.explainsUnavailableRecordControls(meeting: meeting,
                                                                        isMeetingRecording: appState.isMeetingRecording) {
            let active = appState.meetingRows.first { $0.status == .recording && $0.id != meeting.id }
            var rows = [TranscriberAction(id: "recording-elsewhere",
                                     title: "Recording on \(active?.title ?? "another meeting")",
                                     symbol: "record.circle",
                                     isEnabled: false,
                                     subtitle: MeetingsRecordingOwnership.explanation(activeTitle: active?.title))]
            if let active {
                rows.append(TranscriberAction(id: "recording-open-owner", title: "Open \(active.title)",
                                         symbol: "arrow.up.right.square") {
                    controller.showMeetingDocument(id: active.id)
                })
            }
            sections.insert(TranscriberActionSection(id: "recording-elsewhere", actions: rows), at: min(1, sections.count))
        }
        return sections
    }

    private func meetingActions(_ meeting: MeetingRecord) -> [String: TranscriberAction] {
        let isLive = MeetingsRecordingOwnership.ownsRecording(meeting: meeting, isMeetingRecording: appState.isMeetingRecording)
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
                                    children: folderSections(selected: meeting.folderID) { folderID, name in
            controller.moveMeeting(id: meeting.id, toFolder: folderID)
            showToast(folderID == nil ? "Moved to Unfiled" : "Moved to \(name)")
        } onCreate: {
            newFolderName = ""
            newFolderTarget = meeting
        }))
        actions.append(TranscriberAction(id: "edit-people", title: "Edit people…", symbol: "person.2",
                                    shortcut: MeetingDetailShortcuts.people) {
            controller.showMeetingDocument(id: meeting.id)
        })
        actions.append(TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash",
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
                TranscriberMotion.perform(.easeOut(duration: 0.2)) { controller.hideCalendarEvent(event) }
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
            TranscriberAction(id: "new", title: "New meeting", symbol: "person.wave.2",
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
                                      includesUnfiled: includesUnfiled, onPick: onPick, onNewFolder: onCreate)
    }

    // MARK: - 5. ACTION PANEL AND BAR

    private func run(_ action: TranscriberAction) {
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

    private func handlePanelKey(_ command: TranscriberListCommand, root: [TranscriberActionSection]) -> Bool {
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return true
        case .activate:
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
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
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
        TranscriberEmptyState(
            symbol: appState.selectedFolderID == nil ? "person.2.wave.2" : "folder",
            title: emptyStateTitle,
            detail: emptyStateInstruction
        ) {
            emptyStateActions
        }
        .padding(.vertical, TranscriberTheme.spacing32)
        .frame(maxWidth: .infinity)
    }

    /// An empty library spans the unused panes with one empty state: New meeting is the primary
    /// action with its Command-N key cap and Import audio stays beside it, with no competing
    /// Nothing selected pane or blank action bar.
    private var libraryEmptyState: some View {
        TranscriberEmptyState(
            symbol: "person.2.wave.2",
            title: emptyStateTitle,
            detail: emptyStateInstruction
        ) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Button {
                    controller.startQuickNoteMeeting(folderID: appState.selectedFolderID)
                } label: {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        Text("New meeting")
                            .font(TranscriberTheme.captionMedium())
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.newMeetingShortcut)
                    }
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .frame(minHeight: TranscriberTheme.controlHeight)
                }
                .buttonStyle(.transcriber(.primary))
                .disabled(isRecordingBusy)
                .help("New meeting (\(MeetingsBottomEdge.newMeetingShortcut.label))")

                Button {
                    controller.importAudioFile(folderID: appState.selectedFolderID)
                } label: {
                    Text("Import audio")
                        .font(TranscriberTheme.captionMedium())
                        .padding(.horizontal, TranscriberTheme.spacing12)
                        .frame(minHeight: TranscriberTheme.controlHeight)
                }
                .buttonStyle(.transcriber(.secondary))
                .disabled(isRecordingBusy)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // Filters that hide every meeting make the empty state an undo, not a dead end.
    private var emptyStateHasFilters: Bool {
        !titleQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || appState.meetingOriginFilter != .all
            || selectedFilter != .all || personFilter != nil
    }

    private var emptyStateActions: some View {
        Group {
            if MeetingBrowserLogic.emptyStateActions(hasFilters: emptyStateHasFilters).contains(.clearFilters) {
                Button { clearMeetingFilters() } label: {
                    emptyStateActionLabel(MeetingsEmptyLibraryLogic.clearFiltersTitle)
                }
                .buttonStyle(.transcriber(.secondary))
            } else {
                TranscriberCreationActions(
                    isNewMeetingDisabled: appState.isMeetingRecording || appState.isMeetingStarting,
                    onNewMeeting: { controller.startQuickNoteMeeting(folderID: appState.selectedFolderID) },
                    onImportAudio: { controller.importAudioFile(folderID: appState.selectedFolderID) }
                )
            }
        }
    }

    private func emptyStateActionLabel(_ title: String) -> some View {
        Text(title)
            .font(TranscriberTheme.captionSemibold())
            .padding(.horizontal, TranscriberTheme.spacing12)
            .frame(minHeight: rem(28))
    }

    private func clearMeetingFilters() {
        selectedFilter = .all
        personFilter = nil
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
            return appState.selectedFolderID == nil ? MeetingsEmptyLibraryLogic.title : "No meetings in this folder"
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
            ? "Record a meeting or use an audio file."
            : "Choose another folder or move a meeting here with Move to folder in Actions."
    }

    // MARK: - 10. FOLDER BROWSER

    /// One render's worth of folder browser facts, computed once per body and handed to the
    /// drawing helpers and the keyboard handler.
    fileprivate struct FolderContext {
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
        let rows: [FolderMeetingRow]
        let columns: [FolderBrowserColumn]
        let selectedMeeting: MeetingRecord?
        let selectedFolder: FolderSummary?
        /// Every meeting in the current filters as one summary, for the All meetings place.
        let allSummary: FolderSummary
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

    private func makeFolderContext(width: CGFloat, showsPane: Bool) -> FolderContext {
        let now = fixedNow ?? Date()
        let location = effectiveFolderLocation
        var settings = folderSettings(for: location)
        if settings.pickedView == nil {
            // With the preview dropped out the window keeps the one meeting list, and Columns is
            // never restored by itself when the preview disappears at a smaller width.
            settings.view = FolderBrowserLogic.resolvedView(picked: nil, width: width,
                                                            zoom: TranscriberTheme.zoom.factor, showsPane: showsPane)
        }
        let filtered = FolderBrowserLogic.filtered(appState.folderBrowserMeetings, people: appState.browserPeople,
                                                   personID: personFilter?.personID)
        let threshold = MeetingBrowserLogic.threshold(for: selectedFilter, now: now, calendar: .current)
        let rows = filtered.filter { row in
            guard let threshold else { return true }
            return (MeetingBrowserLogic.parseDate(row.startTime) ?? .distantPast) >= threshold
        }
        let folders = dragOrderedFolders ?? appState.folders
        let summaries = FolderSummaryLogic.summaries(meetings: rows, folders: folders,
                                                     participants: appState.meetingPeopleByMeeting, now: now)
        let columns = FolderBrowserLogic.columns(location: location, folders: folders, summaries: summaries,
                                                meetings: rows, query: titleQuery, sort: settings.sort).map { column in
            var entries = column.entries
            entries.meetings = FolderBrowserLogic.sections(entries.meetings, weekly: column.id.hasPrefix("folder-"),
                                                          now: now, sort: settings.sort).flatMap(\.rows)
            return FolderBrowserColumn(id: column.id, title: column.title, entries: entries)
        }
        let entries = columns.last?.entries ?? FolderBrowserEntries()
        let allSummary = FolderSummaryLogic.librarySummary(meetings: rows, participants: appState.meetingPeopleByMeeting,
                                                           now: now)
        let listRows = settings.view == .list
            ? FolderBrowserLogic.listRows(entries: entries, folders: folders, summaries: summaries,
                                          expanded: folderExpanded, sort: settings.sort,
                                          allSummary: allSummary)
            : []
        let items = FolderBrowserLogic.visibleItems(view: settings.view, entries: entries, rows: listRows)
        let selection: FolderBrowserItem?
        if let preset = folderRenderState?.selection, items.contains(preset) {
            selection = preset
        } else if let id = renderSelection?.meetingID, items.contains(.meeting(id)) {
            selection = .meeting(id)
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
        let selectedFolder: FolderSummary? = selection == .all
            ? allSummary : selection.flatMap { FolderBrowserLogic.summary(for: $0, in: summaries) }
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
            rows: rows, columns: columns,
            selectedMeeting: selectedMeeting,
            selectedFolder: selectedFolder,
            allSummary: allSummary
        )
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

    private var folderBrowserPage: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            if isPristineLibrary {
                pristineLibraryPage
            } else if MeetingsCompactRailLogic.isCompactWidth(detailWidth: width) {
                compactRailPage(width: width)
            } else {
            let preview = width >= rem(MeetingsListLogic.detailPaneMinimumWidth)
                ? rem(TranscriberBrowserMetrics.preview) : rem(TranscriberBrowserMetrics.compactPreview)
            // The compact rail leaves one meeting list at the 740 point board: the preview drops
            // out there and never returns by itself while the sidebar stays a compact rail.
            let compactRail = dashboardSidebar?.mode == .compact
            let showsPane = MeetingsListLogic.browserPreviewEligible(detailWidth: width, zoom: TranscriberTheme.zoom.factor,
                                                                    compactRail: compactRail)
            let mainWidth = width - (showsPane ? preview : 0)
            let context = makeFolderContext(width: mainWidth, showsPane: showsPane)
            let columns = context.columns
            let emptyLibrary = context.allSummary.count == 0 && appState.folders.isEmpty
            TranscriberListScreen(search: {
                VStack(spacing: 0) {
                    browserHeader(context)
                    allMeetingsPageActions(context)
                    searchRow(compact: width < rem(940))
                }
            }) {
                // The figures line carries the Privacy switch and the date menu, so the merged
                // browser keeps it under the search row as the date list did.
                if MeetingsListLogic.showsStatsLine(meetings: appState.meetingStats, dictation: appState.dictationStats) {
                    statsLine
                }
                if appState.isMeetingStarting {
                    TranscriberNotice(
                        style: .progress,
                        presentation: .banner,
                        title: "Preparing transcription",
                        message: appState.meetingStartStatus ?? "Meeting transcription will start shortly.",
                        actionTitle: "Cancel",
                        action: { controller.cancelMeetingPreparation() },
                        dismissHelp: "Cancel meeting preparation"
                    )
                    .padding(.top, TranscriberTheme.spacing8)
                }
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
                if emptyLibrary {
                    libraryEmptyState
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    HStack(spacing: 0) {
                        folderBrowserMain(context: context, columns: columns, mainWidth: mainWidth, showsPane: showsPane)
                        if showsPane {
                            folderPreviewPane(context: context)
                                .frame(width: preview)
                                .overlay(alignment: .leading) {
                                    Rectangle().fill(TranscriberTheme.listHairline).frame(width: TranscriberListMetrics.actionPanelHairline)
                                }
                        }
                    }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if panel.isOpen { folderActionPanelOverlay(context) }
            }
            .transcriberKeyMonitor(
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
                chrome.bar = emptyLibrary ? nil : content
            }
            .onChange(of: chrome.primaryRequest) { _, _ in
                if let selection = context.selection { _ = folderOpen(selection, context: context) }
            }
            .onChange(of: chrome.actionsRequest) { _, _ in
                toggleActionPanel()
            }
            .onChange(of: chrome.secondaryRequest) { _, _ in
                if let action = TranscriberActionPanelLogic.action(for: MeetingsBottomEdge.moveShortcut,
                                                              in: folderActionSections(context: context)) { run(action) }
            }
            .onChange(of: folderFocus) { previous, current in
                if previous != nil && current == nil { commitFolder() }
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
                MeetingsFolderBrowserMemory.migrate(.standard)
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
                chrome.bar = emptyLibrary ? nil : folderBarContent(context)
            }
            .onDisappear {
                chrome.chatPanelOpen = false
            }
            .onChange(of: chrome.chatPanelOpen) { _, open in
                if !open && !panel.isOpen { titleQueryFocused = true }
            }
            .onChange(of: appState.folderBrowserLocation) { _, _ in
                folderExpanded = []
            }
            }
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
        .task(id: matchCountKey) { await refreshMatchCounts() }
        .onChange(of: titleQuery) { _, value in
            if !value.isEmpty && effectiveFolderLocation == .library { folderNavigate(to: .all) }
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
        case .icons, .list:
            ScrollViewReader { reader in
                Group {
                    if context.settings.view == .icons { folderIconGrid(context: context) }
                    else { folderListView(context: context, mainWidth: mainWidth) }
                }
                .onChange(of: context.selection) { _, item in
                    if let item { reader.scrollTo(item) }
                }
            }
        case .columns:
            TranscriberBrowserColumns(columns: columns, width: mainWidth) { column, last in
                browserColumn(column, last: last, context: context)
            }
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
                links: personLinks(meeting.id),
                searchTerms: TranscriberSearchHighlightLogic.terms(in: titleQuery),
                onCopySummary: { copySummary($0) }
            )
        } else if let folder = context.selectedFolder {
            FolderSummaryDetail(summary: folder, now: context.now,
                                kindLabel: context.selection == .all ? "Library" : nil) { id in
                controller.showMeetingDocument(id: id)
            }
        } else {
            Text("Nothing selected")
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .padding(.horizontal, MeetingsViewMetrics.previewPaneHorizontalInset)
                .padding(.vertical, TranscriberTheme.spacing16)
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
    private func folderIconGrid(context: FolderContext) -> some View {
        let folderWidth = context.settings.iconSize.width
        let cellWidth = context.settings.iconSize.cellWidth
        let folderItems = folderGridItems(context)

        ScrollView {
            VStack(alignment: .leading, spacing: MeetingsViewMetrics.iconGridSectionSpacing) {
                // Rows keep the 44 point pitch they have in List and Columns, and the 14 point gap
                // only parts the blocks of the icon view.
                if context.entries.allCount != nil {
                    VStack(alignment: .leading, spacing: 0) {
                        pinnedScopes(context.entries, highlighted: context.selection, now: context.now)
                    }
                }
                if context.entries.isEmpty {
                    folderEmptyState(context: context)
                } else {
                    if !folderItems.isEmpty {
                        if !context.entries.folders.isEmpty {
                            folderSectionLabel("Folders", count: context.entries.folders.count, note: nil)
                        }
                        TranscriberTileGrid(
                            items: folderItems,
                            selection: Binding(
                                get: { context.selection.map { folderGridID($0) } },
                                set: { id in if let id, let item = folderItems.first(where: { $0.id == id }) { folderSelection = item.item } }
                            ),
                            columns: folderGridColumns,
                            itemWidth: cellWidth,
                            spacing: TranscriberTheme.spacing4,
                            rowSpacing: rem(14),
                            accessibilityLabel: { item in
                                item.folder.map { FolderBrowserLogic.tileAccessibilityLabel($0, now: context.now) } ?? ""
                            },
                            media: { item, state in
                                if let folder = item.folder {
                                    managedFolder(item.item) {
                                        FolderTile(summary: folder, width: folderWidth, state: state)
                                    }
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
                    VStack(alignment: .leading, spacing: 0) {
                        historyRows(context.entries, location: context.location, context: context)
                    }
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing16)
            .padding(.top, MeetingsViewMetrics.iconGridTopInset)
            .padding(.bottom, TranscriberTheme.spacing24)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    private func folderSectionLabel(_ title: String, count: Int, note: String?) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            Text(title.uppercased())
                .font(TranscriberTheme.sectionHeading())
                .tracking(0.6)
                .foregroundStyle(TranscriberTheme.textTertiary)
            Text("\(count)")
                .font(TranscriberTheme.metadata())
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textTertiary)
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: 1)
            if let note {
                Text(note)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
            }
        }
        .frame(height: rem(20))
    }

    @ViewBuilder
    private func folderEmptyState(context: FolderContext) -> some View {
        if context.location == .all || emptyStateHasFilters {
            emptyState
        } else {
        TranscriberEmptyState(
            symbol: "folder", title: "Empty folder", detail: "Nothing is filed here yet."
        ) { EmptyView() }
        .padding(.vertical, TranscriberTheme.spacing32)
        .frame(maxWidth: .infinity)
        }
    }

    // MARK: FOLDER LIST VIEW

    @ViewBuilder
    private func folderListView(context: FolderContext, mainWidth: CGFloat) -> some View {
        let rows = context.listRows
        let layout = TranscriberInlineTableLayout.layout(
            FolderBrowserLogic.visibleListColumns(width: mainWidth, scale: TranscriberTheme.zoom.factor),
            tableWidth: max(mainWidth - rem(16), rem(240)),
            scale: TranscriberTheme.zoom.factor,
            measuredWidths: FolderBrowserLogic.measuredListWidths(rows: rows, now: context.now))
        let activeColumn = FolderListColumn.allCases.first { $0.sortKey == context.settings.sort.key }
        VStack(spacing: 0) {
            if !context.entries.folders.isEmpty {
                TranscriberTableHeader(
                layout: layout,
                activeKey: activeColumn,
                ascending: context.settings.sort.ascending,
                onSort: { column in
                    setFolderSort(FolderBrowserLogic.headerClick(column.sortKey, current: context.settings.sort))
                }
            )
            }
            if rows.isEmpty {
                ScrollView { folderEmptyState(context: context) }
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: MeetingsViewMetrics.historyRowSpacing) {
                        ForEach(rows.filter { $0.meeting == nil }) { row in
                            managedFolder(row.item) {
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
                            }.id(row.item)
                        }
                        historyRows(context.entries, location: context.location, context: context)
                    }
                    .padding(.vertical, TranscriberTheme.spacing4)
                }
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing8)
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
        let openTitle = FolderBrowserLogic.crumbOpenTitle(isRoot: crumb.kind == .root, title: crumb.title)
        let open = TranscriberAction(id: "open-place", title: openTitle, symbol: crumb.kind == .root ? "house" : "folder") {
            folderNavigate(to: destination)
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
                symbol: choice.location == .unfiled ? "tray" : "folder",
                isChosen: choice.isChosen
            ) {
                folderNavigate(to: choice.location)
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

    private func folderViewSwitch(_ settings: FolderBrowserSettings) -> some View {
        return TranscriberSegmentedControl(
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
        return TranscriberSortChip(
            itemID: "folder-sort-chip",
            title: settings.sort.key.label,
            ascending: settings.sort.ascending,
            sections: folderSortMenuSections(settings.sort),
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
        var sections: [TranscriberActionSection] = []
        if let meeting = context.selectedMeeting {
            sections.append(contentsOf: meetingSections(meeting))
        }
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
        return sections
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
        return actions
    }

    private func folderActionPanelOverlay(_ context: FolderContext) -> some View {
        let root = folderActionSections(context: context)
        return ZStack(alignment: TranscriberActionBarPlacement.header.panelAlignment) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { closeActionPanel() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                header: AnyView(TranscriberActionSectionHeader(title: context.selectedMeeting?.title ?? context.locationTitle)),
                onRun: { run($0) }
            )
            .transcriberActionPanelInset()
        }
        .onChange(of: panel.query) { _, _ in panel.selection = nil }
    }

    private func folderBarContent(_ context: FolderContext) -> MeetingsActionBarContent {
        var hasNextRows = !context.entries.meetings.isEmpty
        if context.selection == .all,
           let index = context.columns.firstIndex(where: { $0.entries.items.contains(.all) }) {
            let next = index + 1
            hasNextRows = next < context.columns.count && !context.columns[next].entries.items.isEmpty
        }
        let primary = FolderBrowserLogic.primaryActionTitle(selection: context.selection, hasNextRows: hasNextRows)
        return MeetingsActionBarContent(
            title: context.locationTitle,
            detail: nil,
            toast: toast,
            secondaryLabel: context.selectedMeeting == nil ? nil : "Move",
            secondaryShortcut: context.selectedMeeting == nil ? nil : MeetingsBottomEdge.moveShortcut,
            primaryLabel: primary
        )
    }

    // MARK: FOLDER TODAY LINE

    private func upcoming(_ now: Date) -> [TodayCard] {
        TodayOverviewLogic.overview(meetings: scopedMeetings, upcoming: appState.visibleUpcomingCalendarEvents,
                                    now: now, calendar: .current).cards.filter { $0.kind == .upcoming }
    }

    private func folderJoinNext(context: FolderContext) -> Bool {
        guard context.location == .all, let card = upcoming(fixedNow ?? Date()).first else { return false }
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
            case .all: return "All meetings"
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
            if let next = TranscriberListSelection.moved(context.selection, in: order, by: offset) {
                folderSelection = next
            }
            return true
        }
    }

    /// One arrow move in icon view. The meetings start their own row under the folders, so Down
    /// from the last folder row lands on the meeting below it rather than a tile further on.
    private func folderGridMove(_ direction: TranscriberTileGridDirection, context: FolderContext) -> Bool {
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
            case .all, .folder, .unfiled: return folderOpen(selection, context: context)
            case .meeting: return false
            }
        }
    }

    private func handleFolderKey(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus,
                                 context: FolderContext, columns: [FolderBrowserColumn]) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        if let edit = folderEdit {
            if command == .escape {
                if edit.escape == .revert { folderEdit = edit.reverted() } else { folderEdit = nil }
                return true
            }
            if command == .activate { commitFolder(); return true }
            return false
        }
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
            guard let selection = context.selection else { return false }
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: folderGridID(selection))
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }
            if focus == .multiLineEditor { return false }
            if shortcut == MeetingsBottomEdge.actionsShortcut { toggleActionPanel(); return true }
            if shortcut == MeetingsBottomEdge.todayShortcut { return folderJoinNext(context: context) }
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
            if let action = TranscriberActionPanelLogic.action(for: shortcut, in: root) {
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
                        }.padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: rem(28)).contentShape(Rectangle())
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
                                Button("Undo") { Task { await undo(merge) } }.disabled(busy)
                            }.padding(.vertical, TranscriberTheme.spacing4)
                        }
                    }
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
                                }.padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: rem(28)).contentShape(Rectangle())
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

// MARK: - 11. MERGED BROWSER
private extension MeetingsView {
    /// The always-visible All meetings actions from the board 9 card pattern, shared with the
    /// integrator for the Meetings area. Other locations keep their path bar actions.
    @ViewBuilder
    func allMeetingsPageActions(_ context: FolderContext) -> some View {
        if context.location == .all {
            TranscriberPageActions(actions: [
                TranscriberPageAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus",
                                 help: "Create a folder") {
                    createFolder(parent: nil)
                },
                TranscriberPageAction(id: "move", title: "Move", symbol: "folder",
                                 isEnabled: context.selectedMeeting != nil, help: "Move the selected meeting") {
                    guard let meeting = context.selectedMeeting else { return }
                    let sections = meetingSections(meeting)
                    panel.open()
                    panel.openPage(title: "Move", sections: sections)
                },
                TranscriberPageAction(id: "copy-notes", title: "Copy notes", symbol: "doc.on.doc",
                                 isEnabled: context.selectedMeeting != nil, help: "Copy the selected meeting's notes") {
                    guard let meeting = context.selectedMeeting else { return }
                    let notes = MeetingDetailView.notesCopyContent(for: meeting,
                                                                   speakerNames: controller.speakerDisplayNames(meetingID: meeting.id))
                    controller.copyToClipboard(notes)
                    toast = "Copied the notes"
                    toastGeneration += 1
                },
                TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up",
                                 isEnabled: context.selectedMeeting != nil, help: "Export the selected meeting") {
                    guard let meeting = context.selectedMeeting else { return }
                    panel.open()
                    panel.openPage(title: "Export", sections: meetingSections(meeting))
                },
                TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right",
                                 emphasis: .tinted, help: "Ask about these meetings") {
                    toggleChatPanel()
                },
            ])
            .accessibilityIdentifier("meetings.allMeetingsActions")
        }
    }

    func browserHeader(_ context: FolderContext) -> some View {
        let crumbs = FolderBrowserLogic.crumbs(location: context.location, selection: context.selection,
                                               folders: appState.folders, summaries: context.summaries,
                                               meetings: context.rows)
        let rows = context.location == .library ? context.rows : context.entries.meetings
        let duration = FolderBrowserLogic.recordedLabel(rows.reduce(0) { $0 + $1.durationSeconds }) ?? "0m"
        let meta = "\(FolderBrowserLogic.countLabel(rows.count)) · \(duration)"
        return TranscriberPathBar(crumbs: crumbs, meta: meta, history: appState.folderBrowserHistory,
                             onBack: folderStepBack, onForward: folderStepForward,
                             menuSections: { folderCrumbSections($0, context: context) }) {
            if context.settings.view == .icons {
                TranscriberSlider(values: FolderIconSize.allCases,
                             selection: Binding(get: { context.settings.iconSize }, set: setFolderIconSize),
                             label: FolderBrowserLogic.iconSizeControlTitle(view: context.settings.view,
                                                                            location: context.location),
                             valueLabel: { $0.label },
                             trackWidth: FolderIconSize.medium.width,
                             onFocusChange: { folderSliderFocused = $0 })
            }
            folderViewSwitch(context.settings)
        }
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
    func pinnedScopes(_ entries: FolderBrowserEntries, highlighted: FolderBrowserItem?, now: Date) -> some View {
        if let total = entries.allCount {
            FolderBrowserColumnRow(symbol: "calendar", title: "All meetings", trailing: "\(total)",
                                   showsChevron: true, isSelected: highlighted == .all,
                                   onSelect: { folderNavigate(to: .all) }, onOpen: { folderNavigate(to: .all) })
            managedFolder(.unfiled) {
                FolderBrowserColumnRow(symbol: "tray", title: "Unfiled", trailing: "\(entries.unfiled?.count ?? 0)",
                                       latest: entries.unfiled.map { FolderBrowserLogic.latestLabel($0, now: now) },
                                       showsChevron: true, isSelected: highlighted == .unfiled,
                                       onSelect: { folderNavigate(to: .unfiled) }, onOpen: { folderNavigate(to: .unfiled) })
            }
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
        }
    }

    func browserColumn(_ column: FolderBrowserColumn, last: Bool, context: FolderContext) -> some View {
        let index = context.columns.firstIndex { $0.id == column.id } ?? 0
        let next = last ? nil : context.columns[index + 1].id
        let highlighted = last ? context.selection : column.entries.items.first { folderGridID($0) == next }
        let parent = column.id.hasPrefix("folder-") ? Int64(column.id.dropFirst("folder-".count)) : nil
        let location = parent.map(MeetingsFolderLocation.folder) ?? (last ? context.location : .library)
        return ScrollViewReader { reader in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    pinnedScopes(column.entries, highlighted: highlighted, now: context.now)
                    if column.id == "root" || parent != nil {
                        HStack {
                            Text(parent == nil ? "Folders" : column.title)
                                .font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textTertiary)
                            Spacer()
                            Button { createFolder(parent: parent) } label: {
                                TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
                            }.buttonStyle(.transcriber(.quiet)).accessibilityLabel("New folder in \(column.title)")
                        }
                        .padding(.horizontal, TranscriberTheme.spacing8)
                        .frame(height: rem(TranscriberBrowserMetrics.place))
                    }
                    ForEach(column.entries.folders) { folder in
                        if let id = folder.id {
                            managedFolder(.folder(id)) {
                                FolderBrowserColumnRow(symbol: "folder", title: folder.name, trailing: "\(folder.count)",
                                                       latest: FolderBrowserLogic.latestLabel(folder, now: context.now),
                                                       showsChevron: true, isSelected: highlighted == .folder(id),
                                                       accessibilityLabel: FolderBrowserLogic.tileAccessibilityLabel(folder, now: context.now),
                                                       onSelect: { folderNavigate(to: .folder(id)) },
                                                       onOpen: { folderNavigate(to: .folder(id)) })
                            }.id(FolderBrowserItem.folder(id))
                        }
                    }
                    if last && column.entries.isEmpty { folderEmptyState(context: context) }
                    historyRows(column.entries, location: location, context: context, compact: !last)
                }.padding(TranscriberTheme.spacing8)
            }
            .onChange(of: highlighted, initial: true) { _, item in
                if let item { reader.scrollTo(item) }
            }
        }
    }

    @ViewBuilder
    func historyRows(_ entries: FolderBrowserEntries, location: MeetingsFolderLocation, context: FolderContext,
                     compact: Bool = false) -> some View {
        if location == .all && titleQuery.isEmpty && personFilter == nil {
            SwiftUI.TimelineView(.everyMinute) { timeline in
                let events = upcoming(fixedNow ?? timeline.date)
                if let next = events.first, let event = next.event {
                    let recordingTitle = appState.isMeetingRecording
                        ? (appState.meetingRows.first { $0.status == .recording }?.title ?? "A meeting") : nil
                    let explanation = recordingTitle.map {
                        "\($0) is recording. Joining opens the call without transcription."
                    }
                    FolderBrowserTodayLine(card: next, more: events.count - 1, action: eventPrimary(event).label,
                                           onJoinNext: { _ = folderJoinNext(context: context) },
                                           explanation: explanation,
                                           captureMode: eventCaptureMode(event),
                                           onSelectCaptureMode: { setCaptureMode($0, for: event) })
                        .transcriberItemContextMenu(itemID: "next-\(event.id)", title: next.title, sections: todayMenuSections(next))
                }
            }
        }
        let groups = FolderBrowserLogic.sections(entries.meetings, weekly: location.folderID != nil,
                                                 now: context.now, sort: context.settings.sort)
        ForEach(groups) { group in
            TranscriberListSectionHeader(title: group.title)
            ForEach(group.rows) { row in
                if let meeting = appState.meetingRows.first(where: { $0.id == row.id }) ?? controller.meeting(id: row.id) {
                    browserMeeting(meeting, location: location, context: context, compact: compact)
                        .id(FolderBrowserItem.meeting(row.id))
                }
            }
        }
    }

    /// A meeting row of the browser. A compact row sits in a 220 point column that is not the last
    /// one, so it keeps the title and the date and leaves the people and length to the wider views.
    /// The full row is title-first: the title takes the first line and the folder and match count
    /// sit on the secondary line, while the faces and the time stay trailing.
    func browserMeeting(_ meeting: MeetingRecord, location: MeetingsFolderLocation, context: FolderContext,
                        compact: Bool = false) -> some View {
        let item = FolderBrowserItem.meeting(meeting.id)
        let folder = appState.folders.first { $0.id == meeting.folderID }?.name ?? "Unfiled"
        let links = personLinks(meeting.id)
        let terms = TranscriberSearchHighlightLogic.terms(in: titleQuery)
        var shown = MeetingsListLogic.accessories(for: meeting, folderName: nil,
                                                  matchCount: nil,
                                                  recordingIsLive: appState.isMeetingRecording,
                                                  now: context.now)
        let end = meeting.source != .granolaImport && MeetingsListFormatting.shortDuration(meeting.durationSeconds) != nil ? 1 : 0
        if location.folderID != nil, let date = MeetingBrowserLogic.parseDate(meeting.startTime), shown.count > end {
            shown[shown.count - end - 1] = .text(date.formatted(.dateTime.weekday(.abbreviated).day()))
        }
        if compact, shown.count > end {
            shown = [shown[shown.count - end - 1]]
        }
        func select() {
            if location != context.location { folderNavigate(to: location) }
            folderSelection = item
        }
        return TranscriberListRow(icon: MeetingsListLogic.icon(for: meeting), title: meeting.title,
                             subtitleLine: compact ? nil : MeetingsListLogic.rowSubtitle(folder: folder, matchCount: matchCounts[meeting.id]),
                             subtitleLineHighlights: terms,
                             titleHighlights: terms,
                             accessories: shown,
                             avatars: compact ? nil : AnyView(TranscriberAvatarStack(links: links, meetingID: meeting.id)),
                             isSelected: context.selection == item, accessibilityHint: "Open meeting",
                             onSelect: select, onActivate: { controller.showMeetingDocument(id: meeting.id) })
            .transcriberItemContextMenu(itemID: folderGridID(item), title: meeting.title, sections: meetingSections(meeting),
                                   onSelect: select, onClose: { titleQueryFocused = true })
            .draggable("meeting-\(meeting.id)")
    }

    func createFolder(parent: Int64?) {
        let name = "New Folder"
        let id = parent.map { controller.createSubfolder(name: name, parentID: $0) } ?? controller.createFolder(name: name)
        guard let id else { return }
        folderNavigate(to: parent.map(MeetingsFolderLocation.folder) ?? .library)
        folderSelection = .folder(id)
        folderEdit = TranscriberInlineEdit(cell: id, original: name)
    }

    func commitFolder() {
        guard let edit = folderEdit else { return }
        folderEdit = nil
        if case .save(let name) = edit.commit(allowsEmpty: false) {
            controller.renameFolder(id: edit.cell, name: name)
        }
    }

    func placeActions(_ folder: MeetingFolder) -> [TranscriberActionSection] {
        var actions = [
            TranscriberAction(id: "open-place", title: "Open folder", symbol: "folder") { folderNavigate(to: .folder(folder.id)) },
            TranscriberAction(id: "subfolder", title: "New subfolder", symbol: "folder.badge.plus") { createFolder(parent: folder.id) },
            TranscriberAction(id: "rename-folder", title: "Rename", symbol: "pencil") {
                folderEdit = TranscriberInlineEdit(cell: folder.id, original: folder.name)
            }
        ]
        if folder.parentID != nil {
            actions.append(TranscriberAction(id: "top", title: "Move to top level", symbol: "arrow.up.to.line") {
                controller.moveFolder(id: folder.id, toParent: nil)
            })
        }
        actions.append(TranscriberAction(id: "delete-folder", title: "Delete folder…", symbol: "trash", role: .destructive) {
            folderToDelete = folder
        })
        return [TranscriberActionSection(id: "place", title: folder.name, actions: actions)]
    }

    @ViewBuilder
    func managedFolder(_ item: FolderBrowserItem, @ViewBuilder content: () -> some View) -> some View {
        if case .folder(let id) = item, let folder = appState.folders.first(where: { $0.id == id }) {
            if folderEdit?.cell == id {
                TranscriberInlineTextCell(placeholder: "Folder name",
                                     text: Binding(get: { folderEdit?.text ?? "" }, set: { folderEdit?.text = $0 }),
                                     focus: $folderFocus, focusValue: id, isEditing: true,
                                     accessibilityLabel: "Folder name", onSubmit: commitFolder)
                    .onAppear { folderFocus = id }
            } else {
                content()
                    .transcriberItemContextMenu(itemID: folderGridID(item), title: folder.name, sections: placeActions(folder))
                    .onDrag {
                        draggingFolderID = id
                        dragOrderedFolders = appState.folders
                        return NSItemProvider(object: "\(id)" as NSString)
                    }
                    .onDrop(of: [.text], delegate: FolderDropDelegate(folderID: id, dragOrderedFolders: $dragOrderedFolders,
                                                                      draggingFolderID: $draggingFolderID,
                                                                      commitOrder: { controller.reorderFolders(ids: $0) }))
                    .dropDestination(for: String.self) { values, _ in moveDropped(values, to: id) }
            }
        } else if item == .unfiled {
            content().dropDestination(for: String.self) { values, _ in moveDropped(values, to: nil) }
        } else { content() }
    }

    func moveDropped(_ values: [String], to folder: Int64?) -> Bool {
        guard let value = values.first, value.hasPrefix("meeting-"),
              let id = Int64(value.dropFirst("meeting-".count)),
              appState.folderBrowserMeetings.contains(where: { $0.id == id }) else { return false }
        controller.moveMeeting(id: id, toFolder: folder)
        return true
    }
}

// MARK: - 12. PRISTINE LIBRARY AND COMPACT RAIL
/// The compact rail and pristine library spacing, kept in one place so the board sizes do not
/// scatter through the view code.
private enum CompactRailMetrics {
    static let rowGap: CGFloat = 10
    static let rowInset: CGFloat = 10
    static let listInset: CGFloat = 8
    static let foldersHeaderTopPadding: CGFloat = 14
}

private extension MeetingsView {
    // MARK: PRISTINE LIBRARY

    /// The empty library draws the folder column and one merged empty pane. Folder creation and
    /// All meetings stay available, the total appears once in the footer and no separate preview
    /// pane says Nothing selected.
    var pristineLibraryPage: some View {
        VStack(spacing: 0) {
            compactPathHeader(parts: MeetingsEmptyLibraryLogic.pathParts, showsViewSwitch: false, settings: nil)
            HStack(spacing: 0) {
                pristineFolderColumn
                emptyState
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(TranscriberTheme.backgroundBase)
        .overlay(alignment: .bottomTrailing) {
            if panel.isOpen {
                TranscriberActionPanelState.overlay(root: pristineActionSections, panel: $panel)
            }
        }
        .onChange(of: pristineBarContent, initial: true) { _, content in
            chrome.bar = content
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
            if openPanelOnAppear == .actions { panel.open() }
        }
    }

    var pristineBarContent: MeetingsActionBarContent {
        MeetingsActionBarContent(title: "Meetings",
                                 detail: MeetingsEmptyLibraryLogic.footerDetail(count: 0),
                                 toast: toast)
    }

    var pristineFolderColumn: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
            pristineFolderRow(title: "All meetings", symbol: "calendar", selected: true) {
                controller.openFolderBrowser(.all)
            }
            pristineFolderRow(title: "Unfiled", symbol: "tray", selected: false) {
                controller.openFolderBrowser(.unfiled)
            }
            HStack(spacing: TranscriberTheme.spacing6) {
                Text("Folders")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Spacer(minLength: 0)
                Button { createFolder(parent: nil) } label: {
                    TranscriberIcon(.plus, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(width: rem(24), height: rem(24))
                }
                .buttonStyle(.transcriber(.quiet))
                .accessibilityLabel("New folder")
            }
            .padding(.horizontal, rem(CompactRailMetrics.rowInset))
            .padding(.top, rem(CompactRailMetrics.foldersHeaderTopPadding))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(TranscriberTheme.listHairline)
                    .frame(height: TranscriberTheme.hairline)
                    .padding(.horizontal, rem(CompactRailMetrics.rowInset))
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, TranscriberTheme.spacing12)
        .padding(.horizontal, TranscriberTheme.spacing8)
        .frame(width: rem(MeetingsCompactRailLogic.folderColumnWidth), alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .trailing) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(width: TranscriberTheme.hairline)
        }
    }

    func pristineFolderRow(title: String, symbol: String, selected: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: CompactRailMetrics.rowGap) {
                TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(title)
                    .font(TranscriberTheme.callout().weight(.semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                TranscriberStoredIcon(symbol: "chevron.right", size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .padding(.horizontal, rem(CompactRailMetrics.rowInset))
            .frame(height: rem(36))
            .background(selected ? TranscriberTheme.surfaceSelected : Color.clear,
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .accessibilityAddTraits(selected ? .isSelected : [])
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

    // MARK: COMPACT RAIL

    func compactPathHeader(parts: [String], showsViewSwitch: Bool,
                           settings: FolderBrowserSettings?) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.users, size: TranscriberTheme.glyphMedium)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                if index > 0 {
                    TranscriberStoredIcon(symbol: "chevron.right", size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .accessibilityHidden(true)
                }
                if index == parts.count - 1, parts.count > 1 {
                    TranscriberStoredIcon(symbol: "calendar", size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .accessibilityHidden(true)
                }
                Text(part)
                    .font(index == parts.count - 1 ? TranscriberTheme.body().weight(.medium) : TranscriberTheme.body())
                    .foregroundStyle(index == parts.count - 1 ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            if showsViewSwitch, let settings {
                compactViewSwitch(settings)
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing12)
        .frame(height: rem(MeetingsCompactRailLogic.headerHeight))
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    func compactViewSwitch(_ settings: FolderBrowserSettings) -> some View {
        TranscriberSegmentedControl(
            options: FolderBrowserViewMode.allCases,
            selection: Binding(get: { MeetingsCompactRailLogic.resolvedView(picked: settings.pickedView) },
                               set: { setFolderView($0) }),
            accessibilityLabel: "View",
            selectedKind: .tinted,
            size: .compact,
            title: { _ in "" },
            symbol: { $0.symbol },
            accessibilityTitle: { $0.label }
        )
        .help("View: icons, list or columns (⌃⌘1, ⌃⌘2, ⌃⌘3)")
    }

    func compactRailPage(width: CGFloat) -> some View {
        let showsPreview = MeetingsCompactRailLogic.showsPreview(detailWidth: width)
        let context = makeFolderContext(width: width, showsPane: showsPreview)
        // The context resolves an unpicked view for wide layouts. Read the raw settings first so
        // the compact rail defaults to one List level and still honors an explicit view pick.
        let settings = folderSettings(for: context.location)
        let resolved = MeetingsCompactRailLogic.resolvedView(picked: settings.pickedView)
        let meetings = MeetingsCompactRailLogic.listRows(location: context.location,
                                                        entries: context.entries, rows: context.rows)
            .compactMap { row in
                appState.meetingRows.first { $0.id == row.id } ?? controller.meeting(id: row.id)
            }
        let groups = MeetingBrowserLogic.dayGroups(meetings, now: context.now, calendar: .current)
        let selectedID: Int64? = {
            if let stored = folderSelection, case .meeting(let id) = stored,
               meetings.contains(where: { $0.id == id }) { return id }
            if let preset = folderRenderState?.selection, case .meeting(let id) = preset,
               meetings.contains(where: { $0.id == id }) { return id }
            if let preset = renderSelection?.meetingID, meetings.contains(where: { $0.id == preset }) { return preset }
            return meetings.first?.id
        }()
        let selectedMeeting = selectedID.flatMap { id in meetings.first { $0.id == id } }
        let preview = showsPreview ? rem(MeetingsCompactRailLogic.previewWidth) : 0
        let listWidth = width - preview
        let parts = MeetingsCompactRailLogic.pathParts(location: context.location, folders: appState.folders,
                                                       locationTitle: context.locationTitle)
        return VStack(spacing: 0) {
            compactPathHeader(parts: parts, showsViewSwitch: true, settings: settings)
            searchRow(compact: width < rem(600))
            HStack(spacing: 0) {
                compactListArea(view: resolved, groups: groups, selectedID: selectedID,
                                context: context, listWidth: listWidth)
                if showsPreview {
                    compactPreview(selectedMeeting: selectedMeeting,
                                   searchTerms: TranscriberSearchHighlightLogic.terms(in: titleQuery))
                        .frame(width: preview)
                        .overlay(alignment: .leading) {
                            Rectangle().fill(TranscriberTheme.listHairline).frame(width: TranscriberTheme.hairline)
                        }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(TranscriberTheme.backgroundBase)
        .overlay(alignment: .bottomTrailing) {
            if panel.isOpen { folderActionPanelOverlay(context) }
        }
        .transcriberKeyMonitor(isActive: true, editorShortcuts: [MeetingsBottomEdge.askShortcut]) { command, _ in
            handleCompactRailKey(command, context: context, meetings: meetings, selectedID: selectedID)
        }
        .onChange(of: compactBarContent(context: context, meetings: meetings,
                                        selectedMeeting: selectedMeeting, width: width), initial: true) { _, content in
            chrome.bar = content
        }
        .onChange(of: chrome.primaryRequest) { _, _ in
            if let selectedID { controller.showMeetingDocument(id: selectedID) }
        }
        .onChange(of: chrome.actionsRequest) { _, _ in toggleActionPanel() }
        .onChange(of: chrome.secondaryRequest) { _, _ in
            guard let selectedMeeting else { return }
            if let action = TranscriberActionPanelLogic.action(for: MeetingsBottomEdge.moveShortcut,
                                                          in: meetingSections(selectedMeeting)) { run(action) }
        }
        .onAppear {
            chrome.bar = compactBarContent(context: context, meetings: meetings,
                                           selectedMeeting: selectedMeeting, width: width)
            if let preset = folderRenderState?.selection { folderSelection = preset }
            if openPanelOnAppear == .actions { openActionPanel() }
        }
    }

    @ViewBuilder
    func compactListArea(view: FolderBrowserViewMode, groups: [MeetingDayGroup], selectedID: Int64?,
                         context: FolderContext, listWidth: CGFloat) -> some View {
        switch view {
        case .list:
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(groups) { group in
                        TranscriberListSectionHeader(title: group.header)
                        ForEach(group.meetings, id: \.id) { meeting in
                            compactMeetingRow(meeting: meeting, selected: meeting.id == selectedID,
                                              context: context,
                                              searchTerms: TranscriberSearchHighlightLogic.terms(in: titleQuery))
                        }
                    }
                }
                .padding(.horizontal, rem(CompactRailMetrics.listInset))
                .padding(.bottom, TranscriberTheme.spacing12)
            }
        case .columns:
            TranscriberBrowserColumns(columns: context.columns, width: max(listWidth, rem(TranscriberBrowserMetrics.column))) { column, last in
                browserColumn(column, last: last, context: context)
            }
        case .icons:
            ScrollView { folderIconGrid(context: context) }
        }
    }

    func compactMeetingRow(meeting: MeetingRecord, selected: Bool, context: FolderContext,
                           searchTerms: [String]) -> some View {
        let model = MeetingsCompactRailLogic.row(for: meeting, folders: appState.folders, now: context.now)
        let symbol = meeting.status == .recording ? "record.circle"
            : (meeting.status == .processing ? "hourglass" : "waveform")
        let tone: TranscriberBadgeTone = meeting.status == .processing ? .warning : .destructive
        return Button {
            folderSelection = .meeting(meeting.id)
        } label: {
            HStack(alignment: .top, spacing: CompactRailMetrics.rowGap) {
                TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(selected ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    .frame(width: rem(18), height: rem(18))
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    Text(TranscriberSearchHighlightLogic.attributed(
                        model.title, terms: searchTerms,
                        font: TranscriberTheme.body().weight(.semibold)))
                        .font(TranscriberTheme.body().weight(.semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                    HStack(spacing: TranscriberTheme.spacing6) {
                        if let status = model.status {
                            TranscriberBadge(text: status, tone: tone)
                        }
                        Text(model.folder)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .lineLimit(1)
                        Spacer(minLength: TranscriberTheme.spacing6)
                        if let time = model.time {
                            Text(time)
                                .font(TranscriberTheme.caption())
                                .monospacedDigit()
                                .foregroundStyle(TranscriberTheme.textTertiary)
                        }
                        if let duration = model.duration {
                            Text(duration)
                                .font(TranscriberTheme.caption())
                                .monospacedDigit()
                                .foregroundStyle(TranscriberTheme.textTertiary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, rem(CompactRailMetrics.rowInset))
            .padding(.vertical, TranscriberTheme.spacing8)
            .background(TranscriberSelectionPlate(isSelected: selected, radius: TranscriberTheme.cornerSmall))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .transcriberItemContextMenu(itemID: "compact-row-\(meeting.id)", title: meeting.title,
                               sections: meetingSections(meeting),
                               onSelect: { folderSelection = .meeting(meeting.id) })
        .accessibilityLabel("\(model.title), \(model.metaLine)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    func compactPreview(selectedMeeting: MeetingRecord?, searchTerms: [String]) -> some View {
        if let meeting = selectedMeeting {
            MeetingsDetailPane(meeting: meeting, event: nil, folders: appState.folders,
                               controller: controller, links: personLinks(meeting.id),
                               searchTerms: searchTerms,
                               onCopySummary: { copySummary($0) })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            Text("No meeting selected")
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    func compactBarContent(context: FolderContext, meetings: [MeetingRecord],
                           selectedMeeting: MeetingRecord?, width: CGFloat) -> MeetingsActionBarContent {
        let detail = MeetingsCompactRailLogic.footerDetail(
            count: meetings.count,
            totalDuration: MeetingsCompactRailLogic.totalDuration(of: meetings),
            availableWidth: width)
        return MeetingsActionBarContent(title: context.locationTitle,
                                        detail: detail,
                                        toast: toast,
                                        secondaryLabel: selectedMeeting == nil ? nil : "Move",
                                        secondaryShortcut: selectedMeeting == nil ? nil : MeetingsBottomEdge.moveShortcut,
                                        primaryLabel: meetings.isEmpty ? nil : MeetingsCompactRailLogic.footerCommands[0])
    }

    func handleCompactRailKey(_ command: TranscriberListCommand, context: FolderContext,
                              meetings: [MeetingRecord], selectedID: Int64?) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        switch command {
        case .activate:
            guard let selectedID else { return false }
            controller.showMeetingDocument(id: selectedID)
            return true
        case .escape:
            if panel.isOpen {
                panel.close()
                return true
            }
            return false
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.actionsShortcut { toggleActionPanel(); return true }
            if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }
            if shortcut == MeetingsBottomEdge.newMeetingShortcut {
                controller.startQuickNoteMeeting(folderID: appState.selectedFolderID)
                return true
            }
            return false
        default:
            return false
        }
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

// MARK: - MEETINGS VIEW METRICS
/// Local lengths for the folder preview pane, icon grid and people duplicate rows. The theme
/// applies the window zoom when it reads a length.
private enum MeetingsViewMetrics {
    static var previewPaneHorizontalInset: CGFloat { rem(18) }
    static var iconGridSectionSpacing: CGFloat { rem(14) }
    static var iconGridTopInset: CGFloat { rem(14) }
    static var historyRowSpacing: CGFloat { rem(1) }
    static var duplicateCardCorner: CGFloat { rem(10) }
}
