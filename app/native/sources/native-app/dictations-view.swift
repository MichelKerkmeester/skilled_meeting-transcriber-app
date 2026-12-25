// ───────────────────────────────────────────────────────────────
// MODULE: Dictations View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import SwiftUI
import TranscriberCore

// MARK: - 1b. EMPTY DICTATIONS STATE
/// The pure state decisions of an empty Dictations page: which cause shows, the exact copy and
/// the gesture instruction built from the configured binding, so the key cap and the spoken
/// sentence always name the same key.
enum DictationsEmptyStateLogic {
    enum State: Equatable {
        case firstTime
        case filteredMiss
        case searching
        case missingMicrophonePermission
        case missingShortcut
    }

    struct Copy: Equatable {
        let title: String
        let detail: String
        let actionTitle: String?
    }

    static let pageTitle = "Dictations"
    static let footerDetail = "No dictations yet"
    static let changeShortcutTitle = "Change shortcut"
    static let clearSearchTitle = "Clear search"
    static let clearFiltersTitle = "Clear filters"

    static func bindingLabel(for hotkey: HotkeyConfig) -> String {
        guard !hotkey.isCombination, let symbol = HotkeyConfig.symbolLabel(for: hotkey.keyCode) else {
            return hotkey.displayLabel
        }
        let parts = symbol.split(separator: " ", maxSplits: 1)
        guard parts.count == 2 else { return hotkey.displayLabel }
        return "\(parts[1]) \(hotkey.label)"
    }

    static func gesturePrefix(isToggle: Bool) -> String { isToggle ? "Press" : "Hold" }
    static func gestureSuffix(isToggle: Bool) -> String {
        isToggle ? "and press again to stop." : "and speak. Release to insert."
    }

    static func gestureInstruction(bindingLabel: String, isToggle: Bool) -> String {
        "\(gesturePrefix(isToggle: isToggle)) \(bindingLabel) \(gestureSuffix(isToggle: isToggle))"
    }

    static func state(hasDictations: Bool, isSearching: Bool, hasFilter: Bool,
                      hasMicrophonePermission: Bool, hasShortcut: Bool) -> State? {
        guard !hasDictations else { return nil }
        if isSearching { return .searching }
        if hasFilter { return .filteredMiss }
        if !hasMicrophonePermission { return .missingMicrophonePermission }
        if !hasShortcut { return .missingShortcut }
        return .firstTime
    }

    /// `query` and `total` word a search that found nothing. A list still paging passes no total.
    static func copy(for state: State, query: String = "", total: Int? = nil) -> Copy {
        switch state {
        case .firstTime:
            return Copy(title: "Dictate into any text field",
                        detail: "Place your cursor where you want the text.",
                        actionTitle: changeShortcutTitle)
        case .filteredMiss:
            return Copy(title: "No dictations match these filters",
                        detail: "Clear the filters to see every dictation.",
                        actionTitle: clearFiltersTitle)
        case .searching:
            let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
            let all = total.map { $0 == 1 ? "the one dictation" : "all \($0) dictations" } ?? "every dictation"
            return Copy(title: term.isEmpty ? "No matching dictations" : "No dictations match \u{201C}\(term)\u{201D}",
                        detail: "Clear the search to see \(all).",
                        actionTitle: clearSearchTitle)
        case .missingMicrophonePermission:
            return Copy(title: "Microphone access is off",
                        detail: "Allow Microphone access in System Settings to dictate into any text field.",
                        actionTitle: "Open Microphone settings")
        case .missingShortcut:
            return Copy(title: "No dictation shortcut",
                        detail: "Set a dictation shortcut in Shortcuts to start dictating from any app.",
                        actionTitle: "Open Shortcuts")
        }
    }
}

// MARK: - 2. DICTATIONS VIEW
/// Every dictation as a keyboard list: the search field on top, a gray line of figures and
/// filters under it, one line per dictation, and the action bar with Return to copy.
struct DictationsView: View {
    let appState: AppState
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    /// Shared with the dashboard, which draws the bottom edge of the list.
    var chrome = MeetingsListChrome()
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.transcriberPresetSearch) private var presetSearch
    @Environment(\.dictationsInitialExpanded) private var initialExpanded
    @State private var selectedFilter: HistoryDateFilter = .all
    @State private var search = ""
    @FocusState private var searchFocused: Bool
    @State private var searchRows: [DictationRecord] = []
    /// How many times the search text occurs in each listed dictation, from the search's own pass.
    @State private var searchMatchCounts: [String: Int] = [:]
    @State private var settledSearchKey: String?
    @State private var searchError: String?
    /// Bumped by Try again, so the failed search runs once more.
    @State private var searchAttempt = 0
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

    private var searchPending: Bool { isSearching && settledSearchKey != searchKey }

    private var searchTerms: [String] {
        isSearching ? TranscriberSearchHighlightLogic.terms(in: search) : []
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
            .task(id: "\(searchKey)|\(searchAttempt)") { await runSearch() }
    }

    private func content(_ state: ListState) -> some View {
        TranscriberListScreen(search: {
            // An empty page is named by its bar alone: there is nothing to search yet.
            if hasAnyDictations || isSearching {
                searchRow
                    .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
            }
        }) {
            if hasAnyDictations || isSearching {
                headerLine
                    .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
            }
            if !appState.failedDictations.isEmpty {
                FailedDictationsView(appState: appState, controller: controller)
                    .padding(.horizontal, TranscriberTheme.spacing16)
                    .padding(.vertical, TranscriberTheme.spacing12)
                    .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
            }
            if searchPending && state.entries.isEmpty {
                ActivityLoadingView(label: "Searching dictations")
            } else if isSearching, let searchError {
                TranscriberNotice(style: .failure, title: "Dictations could not be searched", message: searchError,
                                  actionTitle: "Try again", action: retrySearch)
                    .padding(TranscriberTheme.spacing16)
                    .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
                Spacer(minLength: 0)
            } else if state.entries.isEmpty {
                emptyState
            } else {
                listScroll(groups: state.groups, rows: state.rows,
                           selection: ActivityListLogic.chosenRow(list.selection, order: state.order, query: search))
            }
        }
    }

    /// Whether the library holds any dictation at all: metrics, filters and formatting tips stay
    /// out of an empty page until a first session exists.
    private var hasAnyDictations: Bool {
        !appState.dictationRows.isEmpty || appState.dictationStats.totalSessions > 0
    }

    private var hasActiveFilter: Bool {
        selectedFilter != .all || appState.dictationOriginFilter != .all || appState.dictationApplicationFilter != nil
    }

    /// The microphone permission the empty states read. An unloaded snapshot keeps the first-time
    /// state, and a known denial shows the Microphone settings recovery.
    private var microphoneAuthorized: Bool {
        guard let snapshot = appState.interactionPermissionSnapshot else { return true }
        return snapshot.microphone
    }

    private var hasDictationShortcut: Bool {
        let config = appState.config
        return config.dictationHotkey.isValidDictationShortcut
            && (config.enablePushToTalk || config.isDictationCombinationToggle || config.dictationHotkey.isCombination)
    }

    private var emptyStateKind: DictationsEmptyStateLogic.State {
        // Asked only while the list is empty, so a search or a filter that found nothing says so.
        DictationsEmptyStateLogic.state(hasDictations: false, isSearching: isSearching,
                                        hasFilter: hasActiveFilter, hasMicrophonePermission: microphoneAuthorized,
                                        hasShortcut: hasDictationShortcut) ?? .firstTime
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
                        onDismiss: { list.panel.close() },
                        listedSections: list.panel.currentSections(root: state.root)
                    )
                }
            }
            .transcriberKeyMonitor(isActive: true, editorShortcuts: [ActivityShortcuts.ask]) { command, focus in
                if case .shortcut(let shortcut) = command, shortcut == ActivityShortcuts.ask { list.panel.close(); controller.showMeetingChatWindow(); return true }
                return list.handle(command, focus: focus, order: state.order, root: state.root, chrome: chrome, query: $search, restsUnmarked: true) { id in
                    runPrimary(id, state: state) }
            }
            .onChange(of: state.order) { previous, current in
                // A refresh keeps the chosen row and never chooses one.
                list.selection = list.selection.flatMap {
                    TranscriberListSelection.reconciled($0, previousOrder: previous, newOrder: current)
                }
            }
            .onChange(of: barContent(count: state.entries.count, total: appState.filteredDictationStats.totalSessions,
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
            .onChange(of: chrome.hintRequest) { _, _ in
                if let selection = state.selection { list.toggleDetails(selection) }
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
                list.selection = nil
            }
            // The first dictation brings the search field, which takes the keyboard as it would
            // on opening the page.
            .onChange(of: hasAnyDictations) { _, has in
                if has { searchFocused = true }
            }
            .onAppear {
                searchFocused = true
                if let presetSearch { search = presetSearch }
                if let initialExpanded { list.expanded.insert(initialExpanded) }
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
            searchError = "Your dictations are still saved. Try the search again."
            settledSearchKey = key
        }
    }

    private func retrySearch() {
        searchError = nil
        settledSearchKey = nil
        searchAttempt += 1
    }

    private func clearFilters() {
        if selectedFilter != .all { applyFilter(.all) }
        if appState.dictationOriginFilter != .all { controller.filterDictations(origin: .all) }
        if appState.dictationApplicationFilter != nil { controller.filterDictations(application: nil) }
    }

    // MARK: - 3. HEADER

    private var searchRow: some View {
        let counts = visibleMatchCounts
        let shownCount = entries.count
        let searching = isSearching
        return TranscriberSearchBar(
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
    /// One row where it fits, else the figures above their controls, as a zoomed window needs.
    private var headerLine: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: TranscriberTheme.spacing12) {
                headerFigures
                Spacer(minLength: TranscriberTheme.spacing8)
                headerControls
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                headerFigures
                HStack(spacing: TranscriberTheme.spacing12) {
                    Spacer(minLength: 0)
                    headerControls
                }
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing8)
        .frame(minHeight: rem(TranscriberRowHeight.list.height))
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline).allowsHitTesting(false)
        }
    }

    private var headerFigures: some View {
        TranscriberStatsLine(
            stats: dictationHeaderStats,
            leadingPeriod: selectedFilter.label,
            onSelect: { controller.openInsights(section: $0) }
        )
    }

    @ViewBuilder
    private var headerControls: some View {
        Button {
            controller.openInsights(section: .words)
        } label: {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberStoredIcon(symbol: "chart.bar", size: TranscriberTheme.glyphSmall)
                    .accessibilityHidden(true)
                Text("Open insights")
                    .font(TranscriberTheme.captionMedium())
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            // The words are never cut: a line without room for them takes its second row.
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.transcriber(.quiet))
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

    private var voiceNoteButton: some View {
        let isRecording = appState.isVoiceNoteRecording
        return Button {
            controller.toggleVoiceNoteRecording()
        } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon((isRecording) ? .stop : .microphone, size: TranscriberTheme.glyphSmall, weight: .state)
                    // Filled red belongs to the recording bar; here the glyph alone carries the hue.
                    .foregroundStyle(isRecording ? TranscriberTheme.recordingFill : TranscriberTheme.onAccent)
                Text(isRecording ? "Stop voice note" : "Record voice note")
                    .font(TranscriberTheme.captionSemibold())
            }
            .padding(.horizontal, rem(TranscriberControlSize.regular.sidePadding))
        }
        .buttonStyle(.transcriber(isRecording ? .secondary : .primary, size: .regular))
        .disabled(appState.dictationState == .transcribing)
    }

    @ViewBuilder
    private var dateFilterButton: some View {
        TranscriberMenuTrigger(itemID: "dictations.date-filter", title: "Date range",
                          sections: [TranscriberActionSection(id: "date-range", actions: availableFilters.map { filter in
                              TranscriberAction(id: "date-\(String(describing: filter))", title: filter.label, symbol: "calendar",
                                           mark: selectedFilter == filter ? .on : .off) { applyFilter(filter) }
                          }, kind: .radio)],
                          keepsSectionTitles: true, help: "Date range", variant: .list) {
            // The chip of "All apps" beside it, so the two scopes of one search read alike.
            TranscriberScopeChipLabel(title: selectedFilter.label)
                .transcriberScopeChip()
        }
        .fixedSize()
        .accessibilityLabel("Date range")
        .accessibilityValue(selectedFilter.label)
    }

    // MARK: - 4. LIST

    private func listScroll(groups: [ActivityDayGroup], rows: [String: ActivityRow], selection: String?) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(groups) { group in
                        TranscriberListSectionHeader(title: group.header)
                            // A heading leaves with its first row, so none stands alone over "More below".
                            .modifier(SidebarWholeRow(room: rem(TranscriberListMetrics.avatarRowHeight)))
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
                                    onMenuClose: { searchFocused = true },
                                    showsCaret: true,
                                    onToggleDetails: { list.toggleDetails(entry.id) }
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
                .padding(.horizontal, rem(TranscriberPageGrid.listPlateInset))
                .padding(.bottom, TranscriberTheme.spacing12)
                .transcriberPageColumn()
            }
            .onChange(of: list.scrollTarget) { _, target in
                guard let target else { return }
                proxy.scrollTo(target)
            }
        }
    }

    private var emptyState: some View {
        let kind = emptyStateKind
        let copy = DictationsEmptyStateLogic.copy(
            for: kind, query: search, total: appState.hasMoreDictations ? nil : appState.dictationRows.count)
        return TranscriberEmptyState(symbol: kind == .searching || kind == .filteredMiss ? "magnifyingglass" : "mic",
                                     title: copy.title, detail: copy.detail) {
            if kind == .firstTime {
                VStack(spacing: TranscriberTheme.spacing12) {
                    gestureRow
                    changeShortcutButton
                }
                .padding(.top, TranscriberTheme.spacing4)
            } else {
                recoveryAction(kind: kind, title: copy.actionTitle)
            }
        }
        .transcriberEmptyPlacement()
    }

    /// The binding the key cap draws, read from the current dictation shortcut settings.
    private var bindingLabel: String {
        DictationsEmptyStateLogic.bindingLabel(for: appState.config.dictationHotkey)
    }

    private var gestureRow: some View {
        let isToggle = appState.config.isDictationCombinationToggle
        return HStack(spacing: TranscriberTheme.spacing8) {
            Text(DictationsEmptyStateLogic.gesturePrefix(isToggle: isToggle))
            TranscriberKeyCap(glyph: bindingLabel, size: .prompt)
            Text(DictationsEmptyStateLogic.gestureSuffix(isToggle: isToggle))
        }
        .font(TranscriberTheme.body())
        .foregroundStyle(TranscriberTheme.textSecondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(DictationsEmptyStateLogic.gestureInstruction(bindingLabel: bindingLabel, isToggle: isToggle))
        .accessibilityIdentifier("dictations.gesture")
    }

    private var changeShortcutButton: some View {
        Button {
            controller.openSettings(.shortcuts, source: "Dictations")
        } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon(.keyboard, size: TranscriberTheme.glyphMedium)
                Text(DictationsEmptyStateLogic.changeShortcutTitle)
                    .font(TranscriberTheme.caption().weight(.semibold))
            }
            .padding(.horizontal, TranscriberTheme.spacing12)
            .frame(minHeight: TranscriberTheme.controlHeight)
        }
        .buttonStyle(.transcriber(.secondary))
        .accessibilityIdentifier("dictations.changeShortcut")
        .accessibilityHint("Opens the dictation shortcut in Shortcuts")
    }

    @ViewBuilder
    private func recoveryAction(kind: DictationsEmptyStateLogic.State, title: String?) -> some View {
        if let title {
            Button {
                switch kind {
                case .missingMicrophonePermission: FeaturePermission.microphone.openSettings()
                case .missingShortcut: controller.openSettings(.shortcuts, source: "Dictations")
                case .searching:
                    search = ""
                    searchFocused = true
                case .filteredMiss:
                    clearFilters()
                    searchFocused = true
                case .firstTime: break
                }
            } label: {
                TranscriberButtonLabel(title)
            }
            .buttonStyle(.transcriber(.secondary, size: .regular))
        }
    }

    // MARK: - 5. ACTIONS AND BAR

    private func runPrimary(_ id: String, state: ListState) {
        guard let row = state.rows[id], let entry = state.entries.first(where: { $0.id == id }) else { return }
        list.runPrimary(row, entry: entry, controller: controller, onOpen: {})
    }

    private func actionSections(_ selected: (ActivityRow, TimelineEntry)?) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if let selected {
            let (row, entry) = selected
            let header = ActivityPanelLogic.selectionHeader(row: row, entry: entry) ?? row.title
            sections.append(TranscriberActionSection(id: "dictation", title: header,
                                                actions: list.actions(for: row, entry: entry, controller: controller, onOpen: {})))
        }
        sections.append(TranscriberActionSection(id: "screen", title: "Dictations",
                                            actions: screenActions(selectedFilter: selectedFilter)))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    /// The screen-level Dictations commands, with setup grouped one level down under Setup so
    /// App formatting and sync stay reachable without crowding the top-level actions.
    func screenActions(selectedFilter: HistoryDateFilter) -> [TranscriberAction] {
        var actions: [TranscriberAction] = []
        if appState.config.resolvedOnboardingUseCase.includesVoiceNotes {
            let isRecording = appState.isVoiceNoteRecording
            actions.append(TranscriberAction(id: "voice-note", title: isRecording ? "Stop voice note" : "Record voice note",
                                        symbol: isRecording ? "stop.fill" : "mic.fill",
                                        isEnabled: appState.dictationState != .transcribing) {
                controller.toggleVoiceNoteRecording()
            })
        }
        actions.append(TranscriberAction(id: "ask", title: "Ask about dictations", symbol: "bubble.left.and.text.bubble.right",
                                    shortcut: ActivityShortcuts.ask) {
            list.panel.close()
            controller.showMeetingChatWindow()
        })
        actions.append(TranscriberAction(id: "range", title: "Date range", symbol: "line.3.horizontal.decrease", children: [
            TranscriberActionSection(id: "range-options", actions: availableFilters.map { filter in
                TranscriberAction(id: "range-\(filter.label)", title: filter.label,
                             symbol: "calendar", mark: selectedFilter == filter ? .on : .off) { applyFilter(filter) }
            }, kind: .radio),
        ]))
        actions.append(TranscriberAction(id: "insights", title: "Open insights", symbol: "chart.bar") {
            controller.openInsights(section: .words)
        })
        let formatting = TranscriberAction(id: "formatting", title: DictationScreenLogic.formattingTitle, symbol: "textformat") {
            controller.openDictationFormattingSettings()
        }
        let sync = DashboardICloudSyncAction.make(appState: appState, controller: controller)
        actions.append(TranscriberAction(id: "setup", title: DictationScreenLogic.setupTitle, symbol: "gearshape", children: [
            TranscriberActionSection(id: "setup-commands", actions: [formatting, sync]),
        ]))
        return actions
    }

    private func barContent(count: Int, total: Int, row: ActivityRow?) -> MeetingsActionBarContent {
        if !hasAnyDictations && !isSearching {
            return MeetingsActionBarContent(title: DictationsEmptyStateLogic.pageTitle,
                                            detail: nil,
                                            toast: list.toast,
                                            context: DictationsEmptyStateLogic.footerDetail)
        }
        var parts = [ActivityListLogic.barCountLabel(shown: count, total: total, searching: isSearching)]
        if selectedFilter != .all { parts.append(selectedFilter.label) }
        if appState.dictationOriginFilter != .all { parts.append(appState.dictationOriginFilter.label) }
        if let application = appState.dictationApplicationFilter { parts.append(application.name) }
        let pastes = !(row?.text ?? "").isEmpty
        let details = ActivityActionLogic.detailsHint(for: row, expanded: list.expanded)
        return MeetingsActionBarContent(title: DictationsEmptyStateLogic.pageTitle,
                                        detail: nil,
                                        toast: list.toast,
                                        hintLabel: details,
                                        hintShortcut: details == nil ? nil : ActivityShortcuts.details,
                                        secondaryLabel: pastes ? PasteDestinationLogic.actionTitle(
                                            destinationName: controller.pasteDestinationName()) : nil,
                                        secondaryShortcut: pastes ? ActivityShortcuts.paste : nil,
                                        primaryLabel: row?.primary.label,
                                        context: parts.joined(separator: " · "))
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

/// The activity row the screenshot reference opens folded out, without a press.
private struct DictationsInitialExpandedKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var dictationsInitialExpanded: String? {
        get { self[DictationsInitialExpandedKey.self] }
        set { self[DictationsInitialExpandedKey.self] = newValue }
    }
}
