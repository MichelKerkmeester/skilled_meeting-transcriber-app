// ───────────────────────────────────────────────────────────────
// MODULE: Activity Feed View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore
import AIElementsSwift
import AVFoundation

// MARK: - 2. ACTIVITY FEED VIEW
/// The Meetings page while its scope is an activity: meetings, dictations, Cotypist runs, Quill
/// conversations and Vidshots as one keyboard list, or one kind of them. The search field and the
/// Meetings scope chip on top, a gray line of figures and filters under it, one line per activity,
/// and the action bar.
struct ActivityFeedView: View {
    let appState: AppState
    let controller: MuesliController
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
        let root: [MuesliActionSection]
    }

    private var listState: ListState {
        let entries = entries
        let groups = ActivityListLogic.dayGroups(entries)
        let counts = visibleMatchCounts
        let folders = appState.folders
        let rows = Dictionary(entries.map { ($0.id, ActivityListLogic.row(for: $0, matchCount: counts[$0.id], folders: folders)) },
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
                ProgressView("Searching…").font(MuesliTheme.body()).padding()
                Spacer()
            } else if state.groups.isEmpty {
                if let searchError {
                    Text(searchError).foregroundStyle(MuesliTheme.textSecondary).padding()
                    Spacer()
                } else {
                    emptyState
                }
            } else {
                listScroll(groups: state.groups, rows: state.rows, selection: state.selection)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MuesliTheme.backgroundBase)
    }

    private func listBehaviors(_ view: some View, state: ListState) -> some View {
        view
            .overlay(alignment: .bottomTrailing) {
                if list.panel.isOpen {
                    MuesliActionPanelOverlay(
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
            .muesliKeyMonitor(isActive: true, editorShortcuts: [ActivityShortcuts.ask]) { command, focus in
                if case .shortcut(let shortcut) = command, shortcut == ActivityShortcuts.ask { list.panel.close(); controller.showMeetingChatWindow(); return true }
                return list.handle(command, focus: focus, order: state.order, root: state.root, chrome: chrome, query: $search) { id in
                    runPrimary(id, state: state) }
            }
            .onChange(of: state.order) { previous, current in
                list.selection = MuesliListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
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
                if let action = MuesliActionPanelLogic.action(for: ActivityShortcuts.paste, in: state.root) {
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
        MuesliSearchBar("Search activity…", text: $search, isFocused: $searchFocused,
                        count: MuesliMatchCount.total(visibleMatchCounts.values),
                        accessibilityIdentifier: "meetings.activitySearch") {
            scopeChip
        }
    }

    /// The figures on the left as gray accessories; the source, app, privacy and date controls on
    /// the right; the privacy note under them while privacy is on.
    private var headerLine: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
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
                originControls
                PrivacyStatlineControl(appState: appState, controller: controller)
                StatlineDateMenu(filters: HistoryDateFilter.allCases, current: appState.timelineDateFilter,
                                 all: .all, label: { $0.label }) { controller.filterTimeline(dateFilter: $0) }
            }
            .frame(minHeight: rem(18))
            if appState.privateMode {
                PrivacyStatlineNote()
            }
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .padding(.vertical, MuesliTheme.spacing8)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var originControls: some View {
        HStack(spacing: MuesliTheme.spacing12) {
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
        VStack(spacing: MuesliTheme.spacing12) {
            Spacer()
            MuesliEmptyState(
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
                        MuesliListSectionHeader(title: group.header)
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
                                    onMenuClose: { searchFocused = true }
                                )
                                .id(entry.id)
                            }
                        }
                    }
                    if isSearching && keepsSearchRows && searchHasMore {
                        Button(searchPending ? "Loading more…" : "Load more results") { searchLimit += 50 }
                            .disabled(searchPending)
                            .padding(ActivityFeedMetrics.loadMoreInset)
                    } else if !isSearching && appState.hasMoreTimelineEntries {
                        Color.clear
                            .frame(height: 1)
                            .onAppear { controller.loadMoreTimelineEntries() }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, MuesliTheme.spacing8)
                .padding(.bottom, MuesliTheme.spacing12)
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
    /// and every meeting action; on a Vidshot it opens the Vidshot; every other row copies.
    private func open(_ entry: TimelineEntry) {
        switch entry {
        case .meeting(let record):
            controller.showMeetingDocument(id: record.id)
        case .vidshot(let record):
            appState.vidshotDetailReturnsToMeetings = true
            appState.selectedVidshotID = record.id
            appState.selectedTab = .vidshots
        case .dictation, .cotypist, .quill:
            break
        }
    }

    private func runPrimary(_ id: String, state: ListState) {
        guard let row = state.rows[id], let entry = state.entries.first(where: { $0.id == id }) else { return }
        list.runPrimary(row, entry: entry, controller: controller, onOpen: { open(entry) })
    }

    private func actionSections(_ selected: (ActivityRow, TimelineEntry)?) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if let selected {
            let (row, entry) = selected
            sections.append(MuesliActionSection(id: "activity", title: row.title,
                                                actions: list.actions(for: row, entry: entry, controller: controller,
                                                                      onOpen: { open(entry) })))
        }
        sections.append(MuesliActionSection(id: "screen", title: "Activity", actions: screenActions()))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    static func sectionTitle(_ kind: ActivityKind) -> String {
        switch kind {
        case .dictation: return "Dictation"
        case .meeting: return "Meeting"
        case .cotypist: return "Cotypist"
        case .quill: return "Quill"
        case .vidshot: return "Vidshot"
        }
    }

    private func screenActions() -> [MuesliAction] {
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

// MARK: - 6. VIDSHOTS PAGE
struct VidshotsPage: View {
    let appState: AppState
    let controller: MuesliController
    @State private var playingID: String?

    var body: some View {
        let records = controller.feedbackCapture.records
        if let id = appState.selectedVidshotID {
            FeedbackCaptureView(controller: controller.feedbackCapture, selectedID: id,
                onBack: {
                    appState.selectedVidshotID = nil
                    if appState.vidshotDetailReturnsToMeetings {
                        appState.vidshotDetailReturnsToMeetings = false
                        controller.showMeetingsHome(folderID: appState.selectedFolderID)
                    }
                }, backLabel: appState.vidshotDetailReturnsToMeetings ? "Meetings" : "Vidshots")
                .id(id)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: MuesliTheme.spacing16) {
                            vidshotsTitle
                            Spacer(minLength: MuesliTheme.spacing16)
                            recordingButton
                        }
                        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                            vidshotsTitle
                            recordingButton
                        }
                    }
                    .padding(.horizontal, MuesliTheme.pageInset)
                    if records.isEmpty {
                        MuesliEmptyState(
                            symbol: "video",
                            title: "No Vidshots yet",
                            detail: "Record a window or screen region to create a Vidshot."
                        )
                        .frame(maxWidth: .infinity, minHeight: rem(250))
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                                if index == 0 || !Calendar.current.isDate(
                                    Date(timeIntervalSince1970: record.createdAt),
                                    inSameDayAs: Date(timeIntervalSince1970: records[index - 1].createdAt)) {
                                    Text(Date(timeIntervalSince1970: record.createdAt).formatted(date: .abbreviated, time: .omitted))
                                        .font(MuesliTheme.captionSemibold())
                                        .foregroundStyle(MuesliTheme.textSecondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, MuesliTheme.pageInset)
                                        .padding(.top, MuesliTheme.spacing16)
                                }
                                TimelineVidshotRow(record: record, store: controller.feedbackCapture.store,
                                    revision: appState.timelineHistoryRevision, playingID: $playingID,
                                    onSelect: {
                                        appState.vidshotDetailReturnsToMeetings = false
                                        appState.selectedVidshotID = record.id
                                    },
                                    onCopy: { await controller.feedbackCapture.copy(id: record.id) },
                                    onDelete: { try await controller.feedbackCapture.delete(id: record.id) })
                            }
                        }
                    }
                }
                // The shared page top, so the title sits where every other page title sits.
                .padding(.top, MuesliTheme.pageTop)
            }
            .task { await controller.feedbackCapture.reload() }
        }
    }

    private var vidshotsTitle: some View {
        PageTitle("Vidshots")
            .fixedSize()
    }

    private var recordingButton: some View {
        let isRecording = controller.feedbackCapture.ownsMicrophone
        return Button {
            controller.toggleFeedbackCapture()
        } label: {
            HStack(spacing: MuesliTheme.spacing6) {
                MuesliIcon((isRecording) ? .stop : .plus, size: MuesliTheme.glyphSmall, weight: (isRecording) ? .state : .line)
                Text(isRecording ? "Finish Vidshot" : "Start Vidshot")
                    .font(MuesliTheme.captionSemibold())
                    .lineLimit(1)
            }
            .padding(.horizontal, MuesliTheme.spacing12)
            .padding(.vertical, MuesliTheme.spacing8)
        }
        .buttonStyle(.muesli(.primary))
        .disabled(!controller.config.enableFeedbackCapture && !isRecording)
        .help(!controller.config.enableFeedbackCapture && !isRecording
            ? "Enable Vidshot in Settings to start recording"
            : (isRecording ? "Finish recording" : "Start a Vidshot"))
        .accessibilityIdentifier("vidshots.record")
        .fixedSize()
    }
}

// MARK: - 7. TIMELINE VIDSHOT ROW
struct TimelineVidshotRow: View {
    let record: FeedbackCaptureRecord
    let store: FeedbackCaptureStore?
    let revision: UInt64
    @Binding var playingID: String?
    let onSelect: () -> Void
    let onCopy: () async -> FeedbackCaptureDelivery.Result
    let onDelete: () async throws -> Void
    private enum RowAction: Hashable { case copy, delete }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focusedAction: RowAction?
    @State private var isHovered = false
    @State private var copyConfirmation: UUID?
    @State private var copyError = false
    @State private var transcript = ""
    @State private var appName = ""
    @State private var preview: NSImage?
    @State private var videoURL: URL?
    @State private var player: AVPlayer?
    @State private var confirmDelete = false
    @State private var deleting = false
    @State private var deleteError: String?

    /// The poster is drawn at a rem size, so the decode follows the window zoom and matches it.
    private var posterPixelSize: CGSize {
        let factor = MuesliTheme.zoom.factor
        return CGSize(width: MuesliZoomWindowSizing.zoomedPixelBudget(480, factor: factor),
                      height: MuesliZoomWindowSizing.zoomedPixelBudget(270, factor: factor))
    }

    var body: some View {
        HStack(alignment: .top, spacing: MuesliTheme.spacing20) {
            Button(action: onSelect) {
                Text(ActivityFeedView.formatTime(Date(timeIntervalSince1970: record.createdAt).ISO8601Format()))
                    .font(MuesliTheme.font(size: ActivityFeedMetrics.timeColumnFontSize, weight: .medium, design: .monospaced))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .frame(width: rem(80), alignment: .leading).padding(.top, ActivityFeedMetrics.timeColumnTopInset)
            }.buttonStyle(.plain)
                .accessibilityLabel("Open Vidshot recorded \(Date(timeIntervalSince1970: record.createdAt).formatted())")
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                HStack(spacing: MuesliTheme.spacing8) {
                    Button(action: onSelect) {
                        HStack(spacing: MuesliTheme.spacing8) {
                            VidshotIcon().frame(width: rem(14), height: rem(14)).foregroundStyle(MuesliTheme.accentText)
                            Text("Vidshot").font(MuesliTheme.headline()).foregroundStyle(MuesliTheme.textPrimary)
                            if !appName.isEmpty {
                                Text(appName).font(MuesliTheme.callout()).foregroundStyle(MuesliTheme.textSecondary).lineLimit(1)
                            }
                            Text(String(format: "%d:%02d", record.durationMs / 60_000, (record.durationMs / 1000) % 60))
                                .font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textTertiary)
                        }
                    }.buttonStyle(.plain).accessibilityHint("Open Vidshot")
                    Spacer(minLength: 0)
                    HStack(spacing: ActivityFeedMetrics.actionSpacing) {
                        if copyConfirmation != nil {
                            Text("Copied").font(MuesliTheme.captionMedium())
                                .foregroundStyle(MuesliTheme.successText).padding(.trailing, MuesliTheme.spacing4)
                        }
                        TimelineRowActionButton(
                            symbol: copyConfirmation == nil ? "doc.on.doc" : "checkmark",
                            label: "Copy Vidshot summary and transcript",
                            help: copyConfirmation == nil ? "Copy summary and transcript; image may paste in supported apps" : "Vidshot summary copied",
                            color: copyConfirmation == nil ? MuesliTheme.textTertiary : MuesliTheme.successText
                        ) {
                            Task {
                                switch await onCopy() {
                                case .copied:
                                    copyConfirmation = UUID()
                                    AccessibilityNotification.Announcement("Copied").post()
                                case .failed: copyError = true
                                case .skipped: break
                                }
                            }
                        }
                        .disabled(record.state == .recording || record.state == .processing)
                        .focused($focusedAction, equals: .copy)
                        TimelineRowActionButton(symbol: "trash", label: "Delete Vidshot", help: "Delete Vidshot",
                                                color: MuesliTheme.destructiveText) { confirmDelete = true }
                            .disabled(deleting || record.state == .recording || record.state == .processing)
                            .focused($focusedAction, equals: .delete)
                    }
                    .opacity(isHovered || focusedAction != nil || copyConfirmation != nil ? 1 : 0)
                }
                if let player {
                    MeetingVideoPlayerView(player: player)
                        .frame(maxWidth: rem(480))
                        .frame(height: rem(220))
                        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                }
                HStack(alignment: .top, spacing: MuesliTheme.spacing12) {
                    if player == nil {
                        ZStack {
                            Button(action: onSelect) {
                                Group {
                                    if let preview { Image(nsImage: preview).resizable().scaledToFill() }
                                    else { MuesliIcon(.videoCamera, size: MuesliTheme.glyphLarge).foregroundStyle(MuesliTheme.textTertiary) }
                                }
                                .frame(width: rem(120), height: rem(68)).background(MuesliTheme.backgroundRaised)
                                .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Open Vidshot")
                            if let videoURL {
                                Button {
                                    playingID = record.id
                                    let newPlayer = AVPlayer(url: videoURL)
                                    player = newPlayer
                                    newPlayer.play()
                                } label: {
                                    MuesliIcon(.playCircle, size: MuesliTheme.glyphDisplay, weight: .display)
                                        .foregroundStyle(.white).shadow(radius: rem(3))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Play Vidshot inline")
                                .help("Play inline")
                                .zIndex(1)
                            }
                        }
                    }
                    Button(action: onSelect) {
                        Text(transcript.isEmpty ? (record.state == .recording || record.state == .processing ? "Processing…" : "No transcript available") : transcript)
                            .font(MuesliTheme.callout()).foregroundStyle(MuesliTheme.textSecondary)
                            .lineLimit(4).frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityHint("Open Vidshot")
                }
            }
        }
        .padding(.horizontal, MuesliTheme.spacing20).padding(.vertical, MuesliTheme.spacing16)
        .background(isHovered ? MuesliTheme.backgroundHover : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.surfaceBorder).frame(height: 1)
                .padding(.horizontal, MuesliTheme.spacing20)
                .allowsHitTesting(false)
        }
        .background {
            Button(action: onSelect) {
                Rectangle().fill(MuesliTheme.shadow.opacity(ActivityFeedMetrics.invisibleHitAreaOpacity)).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
        }
        .onHover { hovering in
            withAnimation(MuesliMotion.animation(.easeInOut(duration: 0.15), reduceMotion: reduceMotion)) { isHovered = hovering }
        }
        .task(id: copyConfirmation) {
            guard copyConfirmation != nil else { return }
            do { try await Task.sleep(for: .seconds(1.6)) } catch { return }
            copyConfirmation = nil
        }
        .alert("Couldn’t copy Vidshot", isPresented: $copyError) {
            Button("OK", role: .cancel) {}
        } message: { Text("The Vidshot context could not be copied.") }
        .confirmationDialog("Delete this Vidshot and all its files?", isPresented: $confirmDelete) {
            Button("Delete Vidshot", role: .destructive) {
                player?.pause(); player = nil
                if playingID == record.id { playingID = nil }
                deleting = true
                Task {
                    do { try await onDelete() }
                    catch { deleteError = error.localizedDescription }
                    deleting = false
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { Text("The video, narration, transcript, frames, and capture data will be deleted.") }
        .alert("Couldn’t delete Vidshot", isPresented: Binding(get: { deleteError != nil }, set: { if !$0 { deleteError = nil } })) {
            Button("OK", role: .cancel) { deleteError = nil }
        } message: { Text(deleteError ?? "") }
        .onChange(of: playingID) { _, id in
            if id != record.id { player?.pause(); player = nil }
        }
        .onDisappear {
            player?.pause(); player = nil
            if playingID == record.id { playingID = nil }
        }
        .task(id: "\(record.id):\(revision):\(posterPixelSize.width)") {
            guard let store else { return }
            let id = record.id
            let posterSize = posterPixelSize
            let result = await Task.detached(priority: .utility) { () -> (String, String, URL?, Data?) in
                guard let manifest = try? store.manifest(id: id) else { return ("", "", nil, nil) }
                let name = manifest.target.appName.trimmingCharacters(in: .whitespacesAndNewlines)
                let nameLabel = ["screen region", "screen capture", "screen"].contains(name.lowercased()) ? "" : name
                let text = manifest.transcript?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let video = manifest.video.flatMap { path -> URL? in
                    guard let url = try? store.mediaURL(id: id, path: path),
                          FileManager.default.fileExists(atPath: url.path) else { return nil }
                    return url
                }
                if let video {
                    let generator = AVAssetImageGenerator(asset: AVURLAsset(url: video))
                    generator.appliesPreferredTrackTransform = true
                    // The poster is drawn at a rem size, so it needs the pixels of the size it is
                    // drawn rather than the pixels of the actual size layout.
                    generator.maximumSize = posterSize
                    if let image = try? generator.copyCGImage(at: .zero, actualTime: nil),
                       let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) {
                        return (text, nameLabel, video, data)
                    }
                }
                if let frame = manifest.keyframes.first?.file, let url = try? store.mediaURL(id: id, path: frame),
                   let data = try? Data(contentsOf: url) { return (text, nameLabel, video, data) }
                return (text, nameLabel, video, nil)
            }.value
            guard !Task.isCancelled else { return }
            transcript = result.0; appName = result.1; videoURL = result.2; preview = result.3.flatMap(NSImage.init(data:))
        }
    }
}

// MARK: - 8. QUILL TIMELINE LOAD KEY
/// One durable conversation; expansion reveals every exchange, not the bounded model context.
/// Reload expanded history after new turns or late question transcription.
struct QuillTimelineLoadKey: Equatable {
    let expanded: Bool
    let turnCount: Int
    let preview: [QuillHistoryTurn]
}

// MARK: - 9. TIMELINE SEARCH REQUEST
/// Pagination may reuse visible rows only while their filters and source revision match.
struct TimelineSearchRequest: Equatable {
    let scope: String
    let limit: Int

    func canDisplay(_ completed: Self?) -> Bool {
        guard let completed else { return false }
        return scope == completed.scope && limit >= completed.limit
    }
}

// MARK: - 10. ACTIVITY FEED METRICS
/// Sizes for the activity feed's load-more inset, vidshot row time column and action spacing,
/// plus the near-transparent hit area. The theme applies the window zoom when it reads a
/// length or builds a font.
private enum ActivityFeedMetrics {
    static let timeColumnFontSize: CGFloat = 13
    static let invisibleHitAreaOpacity: Double = 0.001

    static var loadMoreInset: CGFloat { rem(10) }
    static var timeColumnTopInset: CGFloat { rem(2) }
    static var actionSpacing: CGFloat { rem(2) }
}
