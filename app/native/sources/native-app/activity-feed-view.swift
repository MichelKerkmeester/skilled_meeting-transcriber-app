// ───────────────────────────────────────────────────────────────
// MODULE: Activity Feed View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore
import AVFoundation

// MARK: - 2. ACTIVITY FEED VIEW
/// The Meetings page while its scope is an activity: meetings, dictations, Cotypist runs and Quill
/// conversations as one keyboard list, or one kind of them. The search field and the
/// Meetings scope chip on top, a gray line of figures and filters under it, one line per activity,
/// and the action bar.
struct ActivityFeedView: View {
    let appState: AppState
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    /// Shared with the dashboard, which draws the bottom edge of the list.
    var chrome = MeetingsListChrome()
    /// The Meetings search text, so a query survives a switch between meetings and activity.
    @Binding var search: String
    /// The Meetings scope chip, which also leads back to the meetings.
    let scopeChip: AnyView

    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @FocusState private var searchFocused: Bool
    @State private var searchRows: [TimelineEntry] = []
    /// How many times the search text occurs in each listed entry, from the search's own pass.
    @State private var searchMatchCounts: [String: Int] = [:]
    @State private var searchLimit = 50
    @State private var searchHasMore = false
    @State private var searchError: String?
    @State private var completedSearch: TimelineSearchRequest?
    @State private var settledSearch: TimelineSearchRequest?
    @State private var list = ActivityListModel()
    private var scope: MeetingsActivityScope { appState.meetingsActivity }
    private var searchPending: Bool { isSearching && settledSearch != searchRequest }
    private var keepsSearchRows: Bool { searchRequest.canDisplay(completedSearch) }
    private var isSearching: Bool { !search.isEmpty || scope.filtersFeed }
    private var searchScope: String {
        [search, scope.searchActivity, appState.timelineFromDate ?? "", appState.timelineToDate ?? "",
         String(describing: appState.timelineOriginFilter), String(describing: appState.timelineApplicationFilter),
         String(appState.timelineHistoryRevision)].joined(separator: "|")
    }
    private var searchRequest: TimelineSearchRequest { .init(scope: searchScope, limit: searchLimit) }

    /// The counts of the rows on screen, none while a new search is still running.
    private var visibleMatchCounts: [String: Int] {
        isSearching && keepsSearchRows ? searchMatchCounts : [:]
    }

    private var entries: [TimelineEntry] {
        isSearching ? (keepsSearchRows ? searchRows : []) : appState.timelineRows
    }

    /// Everything the keyboard, the action panel and the bar read from one render.
    private struct ListState {
        let entries: [TimelineEntry]
        let groups: [ActivityDayGroup]
        let rows: [String: ActivityRow]
        let order: [String]
        let selection: String?
        let root: [TranscriberActionSection]
    }

    private var listState: ListState {
        let entries = entries
        let groups = ActivityListLogic.dayGroups(entries)
        let counts = visibleMatchCounts
        let folders = appState.folders
        let rows = Dictionary(entries.map { ($0.id, ActivityListLogic.row(for: $0, matchCount: counts[$0.id], folders: folders,
                                                                         recordingIsLive: appState.isMeetingRecording)) },
                              uniquingKeysWith: { first, _ in first })
        let order = groups.flatMap { $0.entries.map(\.id) }
        let selection = ActivityListLogic.effectiveSelection(list.selection, order: order)
        let selected: (ActivityRow, TimelineEntry)? = selection.flatMap { id in
            guard let entry = entries.first(where: { $0.id == id }), let row = rows[id] else { return nil }
            return (row, entry)
        }
        return ListState(entries: entries, groups: groups, rows: rows, order: order, selection: selection,
                         root: actionSections(selected))
    }

    var body: some View {
        let state = listState
        return focusBehaviors(listBehaviors(content(state), state: state))
            .task(id: searchRequest) { await runSearch() }
    }

    private func content(_ state: ListState) -> some View {
        VStack(spacing: 0) {
            searchRow
            headerLine
            if searchPending && !keepsSearchRows {
                ProgressView("Searching…").font(TranscriberTheme.body()).padding()
                Spacer()
            } else if state.groups.isEmpty {
                if let searchError {
                    Text(searchError).foregroundStyle(TranscriberTheme.textSecondary).padding()
                    Spacer()
                } else {
                    emptyState
                }
            } else {
                listScroll(groups: state.groups, rows: state.rows, selection: state.selection)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TranscriberTheme.backgroundBase)
    }

    private func listBehaviors(_ view: some View, state: ListState) -> some View {
        view
            .overlay(alignment: .bottomTrailing) {
                if list.panel.isOpen {
                    TranscriberActionPanelOverlay(
                        pageTitle: list.panel.pageTitle,
                        sections: list.panel.visibleSections(root: state.root),
                        selectedID: list.panel.selectedID(root: state.root),
                        query: Binding(get: { list.panel.query }, set: { list.panel.query = $0 }),
                        onQueryChanged: { list.panel.selection = nil },
                        onRun: { list.run($0) },
                        onDismiss: { list.panel.close() }
                    )
                }
            }
            .transcriberKeyMonitor(isActive: true, editorShortcuts: [ActivityShortcuts.ask]) { command, focus in
                if case .shortcut(let shortcut) = command, shortcut == ActivityShortcuts.ask { list.panel.close(); controller.showMeetingChatWindow(); return true }
                return list.handle(command, focus: focus, order: state.order, root: state.root, chrome: chrome, query: $search) { id in
                    runPrimary(id, state: state) }
            }
            .onChange(of: state.order) { previous, current in
                list.selection = TranscriberListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
            }
            .onChange(of: barContent(count: state.entries.count, row: state.selection.flatMap { state.rows[$0] }),
                      initial: true) { _, content in
                chrome.bar = content
            }
            .onChange(of: chrome.primaryRequest) { _, _ in
                if let selection = state.selection { runPrimary(selection, state: state) }
            }
            .onChange(of: chrome.actionsRequest) { _, _ in
                list.togglePanel(chrome: chrome)
            }
            .onChange(of: chrome.secondaryRequest) { _, _ in
                if let action = TranscriberActionPanelLogic.action(for: ActivityShortcuts.paste, in: state.root) {
                    list.run(action)
                }
            }
    }

    private func focusBehaviors(_ view: some View) -> some View {
        view
            .onChange(of: list.panel.isOpen) { _, open in
                if !open { searchFocused = true }
            }
            .onChange(of: chrome.chatPanelOpen) { _, open in
                if !open && !list.panel.isOpen { searchFocused = true }
            }
            .onChange(of: search) { _, _ in
                searchLimit = 50
                list.selection = nil
            }
            .onChange(of: appState.meetingsActivity) { _, _ in
                searchLimit = 50
                list.selection = nil
            }
            .onAppear {
                searchFocused = true
                switch openPanelOnAppear {
                case .actions: list.togglePanel(chrome: chrome)
                case .chat: chrome.toggleChatPanel()
                case .none: break
                }
            }
            .onDisappear {
                chrome.chatPanelOpen = false
                list.panel.close()
            }
            .activityDeleteConfirmation(model: list, controller: controller)
    }

    private func runSearch() async {
        guard isSearching else {
            searchRows = []; searchMatchCounts = [:]; searchError = nil; completedSearch = nil; settledSearch = nil; return
        }
        let query = search, activity = scope.searchActivity, limit = searchLimit
        let revision = appState.timelineHistoryRevision
        let request = searchRequest
        searchError = nil
        do {
            try await Task.sleep(for: .milliseconds(150))
            let page = try await controller.searchTimeline(text: query, activity: activity, limit: limit + 1)
            let rows = page.entries
            try Task.checkCancellation()
            guard revision == appState.timelineHistoryRevision, request == searchRequest else { return }
            completedSearch = request
            settledSearch = request
            searchRows = Array(rows.prefix(limit)); searchHasMore = rows.count > limit; searchError = nil
            searchMatchCounts = page.matchCounts.filter { id, _ in searchRows.contains { $0.id == id } }
        } catch is CancellationError { }
        catch {
            guard !Task.isCancelled, request == searchRequest else { return }
            settledSearch = request
            searchError = "Search unavailable. Try again."
        }
    }

    // MARK: - 3. HEADER

    private var searchRow: some View {
        TranscriberSearchBar("Search activity…", text: $search, isFocused: $searchFocused,
                        count: TranscriberMatchCount.total(visibleMatchCounts.values),
                        accessibilityIdentifier: "meetings.activitySearch") {
            scopeChip
        }
    }

    /// The figures on the left as gray accessories; the source, app, privacy and date controls on
    /// the right; the privacy note under them while privacy is on.
    private var headerLine: some View {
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
                originControls
                TranscriberPrivacyControl(appState: appState, controller: controller)
                StatlineDateMenu(filters: HistoryDateFilter.allCases, current: appState.timelineDateFilter,
                                 all: .all, label: { $0.label }) { controller.filterTimeline(dateFilter: $0) }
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

    private var originControls: some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            if appState.showsDeviceOriginFilter {
                RecordOriginPicker(selection: Binding(
                    get: { appState.timelineOriginFilter },
                    set: { controller.filterTimeline(origin: $0) }
                ))
            }
            if !appState.timelineTargetApplications.isEmpty || appState.timelineApplicationFilter != nil {
                TargetApplicationFilterMenu(
                    applications: appState.timelineTargetApplications,
                    selection: appState.timelineApplicationFilter,
                    onSelect: { controller.filterTimeline(application: $0) }
                )
            }
        }
    }

    // MARK: - 4. LIST

    private var emptyState: some View {
        VStack(spacing: TranscriberTheme.spacing12) {
            Spacer()
            TranscriberEmptyState(
                symbol: "clock.badge.questionmark",
                title: emptyStateTitle,
                detail: "Try another search, source, app, or time range"
            )
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: rem(200))
    }

    private var emptyStateTitle: String {
        if let application = appState.timelineApplicationFilter {
            return "No activity for \(application.name)"
        }
        switch appState.timelineOriginFilter {
        case .all: return "No activity yet"
        case .thisMac: return "No activity from this Mac"
        case .fromIPhone: return "No activity from iPhone"
        }
    }

    private func listScroll(groups: [ActivityDayGroup], rows: [String: ActivityRow], selection: String?) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(groups) { group in
                        TranscriberListSectionHeader(title: group.header)
                        ForEach(group.entries) { entry in
                            if let row = rows[entry.id] {
                                ActivityRowView(
                                    row: row,
                                    entry: entry,
                                    isSelected: selection == entry.id,
                                    isExpanded: list.expanded.contains(entry.id),
                                    controller: controller,
                                    menuActions: list.actions(for: row, entry: entry, controller: controller,
                                                              onOpen: { open(entry) }),
                                    onSelect: { list.selection = entry.id },
                                    onActivate: {
                                        list.selection = entry.id
                                        list.runPrimary(row, entry: entry, controller: controller, onOpen: { open(entry) })
                                    },
                                    onMenuClose: { searchFocused = true },
                                    highlightTerms: isSearching ? TranscriberSearchHighlightLogic.terms(in: search) : []
                                )
                                .id(entry.id)
                            }
                        }
                    }
                    if isSearching && keepsSearchRows && searchHasMore {
                        Button(searchPending ? "Loading more…" : "Load more results") { searchLimit += 50 }
                            .disabled(searchPending)
                            .padding(TranscriberTheme.spacing8 + TranscriberTheme.spacing2)
                    } else if !isSearching && appState.hasMoreTimelineEntries {
                        Color.clear
                            .frame(height: 1)
                            .onAppear { controller.loadMoreTimelineEntries() }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, TranscriberTheme.spacing8)
                .padding(.bottom, TranscriberTheme.spacing12)
            }
            .scrollPosition(id: Binding(
                get: { appState.timelineScrollAnchor },
                set: { appState.timelineScrollAnchor = $0 }
            ), anchor: .top)
            .onChange(of: list.scrollTarget) { _, target in
                guard let target else { return }
                proxy.scrollTo(target)
            }
        }
    }

    // MARK: - 5. ACTIONS AND BAR

    /// Return on a meeting opens its page in Meetings, with the meetings column, the folder crumb
    /// and every meeting action; every other row copies.
    private func open(_ entry: TimelineEntry) {
        switch entry {
        case .meeting(let record):
            controller.showMeetingDocument(id: record.id)
        case .dictation, .cotypist, .quill:
            break
        }
    }

    private func runPrimary(_ id: String, state: ListState) {
        guard let row = state.rows[id], let entry = state.entries.first(where: { $0.id == id }) else { return }
        list.runPrimary(row, entry: entry, controller: controller, onOpen: { open(entry) })
    }

    private func actionSections(_ selected: (ActivityRow, TimelineEntry)?) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if let selected {
            let (row, entry) = selected
            sections.append(TranscriberActionSection(id: "activity", title: row.title,
                                                actions: list.actions(for: row, entry: entry, controller: controller,
                                                                      onOpen: { open(entry) })))
        }
        sections.append(TranscriberActionSection(id: "screen", title: "Activity", actions: screenActions()))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    static func sectionTitle(_ kind: ActivityKind) -> String {
        switch kind {
        case .dictation: return "Dictation"
        case .meeting: return "Meeting"
        case .cotypist: return "Cotypist"
        case .quill: return "Quill"
        }
    }

    private func screenActions() -> [TranscriberAction] {
        [
            MeetingsActivityActions.ask(scope: scope) {
                list.panel.close()
                controller.showMeetingChatWindow()
            },
            MeetingsActivityActions.showActivity(current: scope) { appState.meetingsActivity = $0 },
            MeetingsActivityActions.dateRange(HistoryDateFilter.allCases, current: appState.timelineDateFilter,
                                              label: { $0.label }) { controller.filterTimeline(dateFilter: $0) },
            MeetingsActivityActions.openInsights { controller.openInsights(section: .words) },
            DashboardICloudSyncAction.make(appState: appState, controller: controller),
        ]
    }

    private func barContent(count: Int, row: ActivityRow?) -> MeetingsActionBarContent {
        var parts = ["\(count) \(count == 1 ? "item" : "items")"]
        if appState.timelineDateFilter != .all { parts.append(appState.timelineDateFilter.label) }
        if appState.timelineOriginFilter != .all { parts.append(appState.timelineOriginFilter.label) }
        if let application = appState.timelineApplicationFilter { parts.append(application.name) }
        let pastes = !(row?.text ?? "").isEmpty
        return MeetingsActionBarContent(title: scope.label, detail: parts.joined(separator: " · "),
                                        toast: list.toast,
                                        secondaryLabel: pastes ? "Paste to front app" : nil,
                                        secondaryShortcut: pastes ? ActivityShortcuts.paste : nil,
                                        primaryLabel: row?.primary.label)
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "hh:mm a"
        return formatter
    }()

    fileprivate static func formatTime(_ raw: String) -> String {
        guard let date = MeetingBrowserLogic.parseDate(raw) else {
            return MeetingBrowserLogic.formatStartTime(raw)
        }
        return timeFormatter.string(from: date)
    }
}

// MARK: - 6. QUILL TIMELINE LOAD KEY
/// One durable conversation; expansion reveals every exchange, not the bounded model context.
/// Reload expanded history after new turns or late question transcription.
struct QuillTimelineLoadKey: Equatable {
    let expanded: Bool
    let turnCount: Int
    let preview: [QuillHistoryTurn]
}

// MARK: - 7. TIMELINE SEARCH REQUEST
/// Pagination may reuse visible rows only while their filters and source revision match.
struct TimelineSearchRequest: Equatable {
    let scope: String
    let limit: Int

    func canDisplay(_ completed: Self?) -> Bool {
        guard let completed else { return false }
        return scope == completed.scope && limit >= completed.limit
    }
}
