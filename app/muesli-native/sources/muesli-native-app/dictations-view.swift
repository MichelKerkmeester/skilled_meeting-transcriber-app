// ───────────────────────────────────────────────────────────────
// MODULE: Dictations View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. DICTATIONS VIEW
/// Every dictation as a keyboard list: the search field on top, a gray line of figures and
/// filters under it, one line per dictation, and the action bar with Return to copy.
struct DictationsView: View {
    let appState: AppState
    let controller: MuesliController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    /// Shared with the dashboard, which draws the bottom edge of the list.
    var chrome = MeetingsListChrome()
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.muesliPresetSearch) private var presetSearch
    @State private var selectedFilter: HistoryDateFilter = .all
    @State private var search = ""
    @FocusState private var searchFocused: Bool
    @State private var searchRows: [DictationRecord] = []
    /// How many times the search text occurs in each listed dictation, from the search's own pass.
    @State private var searchMatchCounts: [String: Int] = [:]
    @State private var settledSearchKey: String?
    @State private var searchError: String?
    @State private var list = ActivityListModel()

    private var isSearching: Bool { !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// Everything a search answers to, so a filter change or a deletion searches again.
    private var searchKey: String {
        [search, appState.dictationFromDate ?? "", appState.dictationToDate ?? "",
         String(describing: appState.dictationOriginFilter), String(describing: appState.dictationApplicationFilter),
         String(appState.dictationRows.count)].joined(separator: "|")
    }

    /// The counts of the rows on screen, none while a new search is still running.
    private var visibleMatchCounts: [String: Int] {
        isSearching && settledSearchKey == searchKey ? searchMatchCounts : [:]
    }

    private var entries: [TimelineEntry] {
        let records = isSearching ? (settledSearchKey == searchKey ? searchRows : []) : appState.dictationRows
        return records.map(TimelineEntry.dictation)
    }

    private var searchTerms: [String] {
        isSearching ? MuesliSearchHighlightLogic.terms(in: search) : []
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
        let rows = Dictionary(entries.map { ($0.id, ActivityListLogic.row(for: $0, showsKind: false, matchCount: counts[$0.id],
                                                                        searchTerms: searchTerms)) },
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
            .task { await controller.refreshFailedDictations() }
            .task(id: searchKey) { await runSearch() }
    }

    private func content(_ state: ListState) -> some View {
        MuesliListScreen(search: { searchRow }) {
            headerLine
            if !appState.failedDictations.isEmpty {
                FailedDictationsView(appState: appState, controller: controller)
                    .padding(.horizontal, MuesliTheme.spacing16)
                    .padding(.vertical, MuesliTheme.spacing12)
            }
            if state.entries.isEmpty {
                emptyState
            } else {
                listScroll(groups: state.groups, rows: state.rows, selection: state.selection)
            }
        }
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
            .onChange(of: barContent(count: state.entries.count, total: appState.dictationRows.count,
                                      row: state.selection.flatMap { state.rows[$0] }),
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
                list.selection = nil
            }
            .onAppear {
                searchFocused = true
                if let presetSearch { search = presetSearch }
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
        guard isSearching else { searchRows = []; searchMatchCounts = [:]; searchError = nil; settledSearchKey = nil; return }
        let key = searchKey
        do {
            try await Task.sleep(for: .milliseconds(150))
            let found = try await controller.searchDictations(text: search, limit: 200)
            try Task.checkCancellation()
            guard key == searchKey else { return }
            searchRows = found.records
            searchMatchCounts = found.matchCounts
            searchError = nil
            settledSearchKey = key
        } catch is CancellationError {
        } catch {
            guard !Task.isCancelled, key == searchKey else { return }
            searchRows = []
            searchError = "Search unavailable. Try again."
            settledSearchKey = key
        }
    }

    // MARK: - 3. HEADER

    private var searchRow: some View {
        let counts = visibleMatchCounts
        let shownCount = entries.count
        let searching = isSearching
        return MuesliSearchBar(
            "Search dictations…", text: $search, isFocused: $searchFocused,
            count: searching ? ActivityListLogic.searchCountLabel(matches: counts.values.reduce(0, +), records: shownCount) : nil,
            accessibilityIdentifier: "dictations.search"
        ) {
            if !appState.dictationTargetApplications.isEmpty || appState.dictationApplicationFilter != nil {
                TargetApplicationFilterMenu(
                    applications: appState.dictationTargetApplications,
                    selection: appState.dictationApplicationFilter,
                    onSelect: { controller.filterDictations(application: $0) },
                    asScopeChip: true
                )
            }
            dateFilterButton
        }
    }

    /// The period's figures: how many dictations, words dictated and average pace, in the
    /// period-led strip so the strip is never undated.
    private var dictationHeaderStats: [ActivityStat] {
        let stats = appState.filteredDictationStats
        let count = ActivityStat(value: "\(stats.totalSessions)",
                                 label: stats.totalSessions == 1 ? "dictation" : "dictations",
                                 section: .words, help: "Open word activity insights")
        return [count] + Array(ActivityStatsLogic.stats(dictation: stats, meetings: appState.meetingStats,
                                                  showsMeetings: false).dropFirst())
    }

    /// The date filter is a labelled chip beside the app filter, so the range it sets is named
    /// and the figures below show the same period.
    private var headerLine: some View {
        HStack(spacing: MuesliTheme.spacing12) {
            ActivityStatsLine(
                stats: dictationHeaderStats,
                leadingPeriod: selectedFilter.label,
                onSelect: { controller.openInsights(section: $0) }
            )
            Spacer(minLength: rem(8))
            Button {
                controller.openInsights(section: .words)
            } label: {
                HStack(spacing: MuesliTheme.spacing4) {
                    MuesliStoredIcon(symbol: "chart.bar", size: MuesliTheme.glyphSmall)
                        .accessibilityHidden(true)
                    Text("Open insights")
                        .font(MuesliTheme.captionMedium())
                }
                .foregroundStyle(MuesliTheme.textSecondary)
            }
            .buttonStyle(.muesli(.quiet))
            .help("Open insights")
            if appState.showsDeviceOriginFilter {
                RecordOriginPicker(selection: Binding(
                    get: { appState.dictationOriginFilter },
                    set: { controller.filterDictations(origin: $0) }
                ))
            }
            if appState.config.resolvedOnboardingUseCase.includesVoiceNotes {
                voiceNoteButton
            }
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .padding(.vertical, MuesliTheme.spacing8)
        .frame(minHeight: rem(34))
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var voiceNoteButton: some View {
        let isRecording = appState.isVoiceNoteRecording
        return Button {
            controller.toggleVoiceNoteRecording()
        } label: {
            HStack(spacing: MuesliTheme.spacing6) {
                MuesliIcon((isRecording) ? .stop : .microphone, size: MuesliTheme.glyphSmall, weight: .state)
                Text(isRecording ? "Stop Voice Note" : "Record Voice Note")
                    .font(MuesliTheme.captionSemibold())
            }
            .padding(.horizontal, DictationsViewMetrics.voiceNoteHorizontalInset)
            .frame(height: rem(26))
        }
        .buttonStyle(.muesli(isRecording ? .recording : .primary))
        .disabled(appState.dictationState == .transcribing)
    }

    @ViewBuilder
    private var dateFilterButton: some View {
        MuesliMenuTrigger(itemID: "dictations.date-filter", title: "Date range",
                          sections: [MuesliActionSection(id: "date-range", actions: availableFilters.map { filter in
                              MuesliAction(id: "date-\(String(describing: filter))", title: filter.label, symbol: "calendar",
                                           mark: selectedFilter == filter ? .on : .off) { applyFilter(filter) }
                          }, kind: .radio)],
                          keepsSectionTitles: true, help: "Date range", variant: .list) {
            HStack(spacing: MuesliTheme.spacing4) {
                if selectedFilter != .all {
                    MuesliTheme.menuLabelSymbol("line.3.horizontal.decrease",
                                                ink: selectedFilter != .all ? MuesliTheme.accentText : MuesliTheme.textSecondary)
                }
                dateFilterChipLabel
            }
        }
        .fixedSize()
    }

    private var dateFilterChipLabel: some View {
        Text(selectedFilter.label)
            .muesliMenuLabel(variant: .chip)
    }

    // MARK: - 4. LIST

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
                                                              onOpen: {}),
                                    onSelect: { list.selection = entry.id },
                                    onActivate: {
                                        list.selection = entry.id
                                        list.runPrimary(row, entry: entry, controller: controller, onOpen: {})
                                    },
                                    onMenuClose: { searchFocused = true }
                                )
                                .id(entry.id)
                            }
                        }
                    }
                    if !isSearching && appState.hasMoreDictations {
                        Color.clear
                            .frame(height: 1)
                            .onAppear { controller.loadMoreDictations() }
                    }
                }
                .padding(.horizontal, MuesliTheme.spacing8)
                .padding(.bottom, MuesliTheme.spacing12)
            }
            .onChange(of: list.scrollTarget) { _, target in
                guard let target else { return }
                proxy.scrollTo(target)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: MuesliTheme.spacing12) {
            Spacer()
            MuesliIcon(isSearching ? .magnifyingGlass : .microphone, size: MuesliTheme.glyphDisplay, weight: .display, badge: isSearching ? .none : .plus)
                .foregroundStyle(MuesliTheme.textTertiary)
            Text(isSearching ? "No matching dictations" : emptyStateTitle)
                .font(MuesliTheme.title3())
                .foregroundStyle(MuesliTheme.textSecondary)
            Text(isSearching ? (searchError ?? "Try another search") : emptyStateInstruction)
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textTertiary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var emptyStateInstruction: String {
        if appState.dictationOriginFilter != .all
            || selectedFilter != .all
            || appState.dictationApplicationFilter != nil {
            return "Try another source, app, or time range"
        }
        let useCase = appState.config.resolvedOnboardingUseCase
        if appState.config.enablePushToTalk
            && (useCase.includesDictation || !useCase.includesVoiceNotes) {
            return appState.config.dictationStartPrompt
        }
        if useCase.includesVoiceNotes {
            return "Click Record Voice Note to capture your first note"
        }
        return "No dictations yet"
    }

    private var emptyStateTitle: String {
        if let application = appState.dictationApplicationFilter {
            return "No dictations for \(application.name)"
        }
        switch appState.dictationOriginFilter {
        case .all: return "No dictations yet"
        case .thisMac: return "No dictations from this Mac"
        case .fromIPhone: return "No dictations from iPhone"
        }
    }

    // MARK: - 5. ACTIONS AND BAR

    private func runPrimary(_ id: String, state: ListState) {
        guard let row = state.rows[id], let entry = state.entries.first(where: { $0.id == id }) else { return }
        list.runPrimary(row, entry: entry, controller: controller, onOpen: {})
    }

    private func actionSections(_ selected: (ActivityRow, TimelineEntry)?) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if let selected {
            let (row, entry) = selected
            let header = ActivityPanelLogic.selectionHeader(row: row, entry: entry) ?? row.title
            sections.append(MuesliActionSection(id: "dictation", title: header,
                                                actions: list.actions(for: row, entry: entry, controller: controller, onOpen: {})))
        }
        sections.append(MuesliActionSection(id: "screen", title: "Dictations",
                                            actions: screenActions(selectedFilter: selectedFilter)))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    /// The screen-level Dictations commands, with setup grouped one level down under Setup so
    /// App formatting and sync stay reachable without crowding the top-level actions.
    func screenActions(selectedFilter: HistoryDateFilter) -> [MuesliAction] {
        var actions: [MuesliAction] = []
        if appState.config.resolvedOnboardingUseCase.includesVoiceNotes {
            let isRecording = appState.isVoiceNoteRecording
            actions.append(MuesliAction(id: "voice-note", title: isRecording ? "Stop voice note" : "Record voice note",
                                        symbol: isRecording ? "stop.fill" : "mic.fill",
                                        isEnabled: appState.dictationState != .transcribing) {
                controller.toggleVoiceNoteRecording()
            })
        }
        actions.append(MuesliAction(id: "ask", title: "Ask about dictations", symbol: "bubble.left.and.text.bubble.right",
                                    shortcut: ActivityShortcuts.ask) {
            list.panel.close()
            controller.showMeetingChatWindow()
        })
        actions.append(MuesliAction(id: "range", title: "Date range", symbol: "line.3.horizontal.decrease", children: [
            MuesliActionSection(id: "range-options", actions: availableFilters.map { filter in
                MuesliAction(id: "range-\(filter.label)", title: filter.label,
                             symbol: "calendar", mark: selectedFilter == filter ? .on : .off) { applyFilter(filter) }
            }, kind: .radio),
        ]))
        actions.append(MuesliAction(id: "insights", title: "Open insights", symbol: "chart.bar") {
            controller.openInsights(section: .words)
        })
        let formatting = MuesliAction(id: "formatting", title: DictationScreenLogic.formattingTitle, symbol: "textformat") {
            controller.openDictationFormattingSettings()
        }
        let sync = DashboardICloudSyncAction.make(appState: appState, controller: controller)
        actions.append(MuesliAction(id: "setup", title: DictationScreenLogic.setupTitle, symbol: "gearshape", children: [
            MuesliActionSection(id: "setup-commands", actions: [formatting, sync]),
        ]))
        return actions
    }

    private func barContent(count: Int, total: Int, row: ActivityRow?) -> MeetingsActionBarContent {
        var parts = [ActivityListLogic.barCountLabel(shown: count, total: total, searching: isSearching)]
        if selectedFilter != .all { parts.append(selectedFilter.label) }
        if appState.dictationOriginFilter != .all { parts.append(appState.dictationOriginFilter.label) }
        if let application = appState.dictationApplicationFilter { parts.append(application.name) }
        let pastes = !(row?.text ?? "").isEmpty
        return MeetingsActionBarContent(title: "Dictations", detail: parts.joined(separator: " · "),
                                        toast: list.toast,
                                        secondaryLabel: pastes ? PasteDestinationLogic.actionTitle(
                                            destinationName: PasteDestinationLogic.currentDestinationName()) : nil,
                                        secondaryShortcut: pastes ? ActivityShortcuts.paste : nil,
                                        primaryLabel: row?.primary.label,
                                        dropsSecondaryWhenTight: true)
    }

    /// Build filter options dynamically based on the date range of actual data.
    private var availableFilters: [HistoryDateFilter] {
        var filters: [HistoryDateFilter] = [.all]
        let calendar = Calendar.current
        let now = Date()

        // Check oldest dictation to determine which filters make sense
        let oldestDate: Date? = appState.dictationRows.last.flatMap { MeetingBrowserLogic.parseDate($0.timestamp) }
            ?? appState.dictationRows.first.flatMap { MeetingBrowserLogic.parseDate($0.timestamp) }

        guard let oldest = oldestDate else { return filters }
        let daysSinceOldest = calendar.dateComponents([.day], from: oldest, to: now).day ?? 0

        // Always show "Last 2 days" if data spans more than today
        if daysSinceOldest >= 1 { filters.append(.last2Days) }
        if daysSinceOldest >= 3 { filters.append(.lastWeek) }
        if daysSinceOldest >= 8 { filters.append(.last2Weeks) }
        if daysSinceOldest >= 15 { filters.append(.lastMonth) }
        if daysSinceOldest >= 31 { filters.append(.last3Months) }

        return filters
    }

    private func applyFilter(_ filter: HistoryDateFilter) {
        selectedFilter = filter
        if filter == .all {
            controller.clearDictationFilter()
        } else {
            controller.filterDictations(from: filter.fromDate(), to: nil)
        }
    }
}

// MARK: - 6. DICTATIONS VIEW METRICS
/// The voice note button's horizontal inset beside the shared theme spacing roles. The theme
/// applies the window zoom when it reads a length.
private enum DictationsViewMetrics {
    static var voiceNoteHorizontalInset: CGFloat { rem(10) }
}
