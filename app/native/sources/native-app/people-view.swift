// ───────────────────────────────────────────────────────────────
// MODULE: People View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 1b. EMPTY PEOPLE STATE
/// The pure decisions of the empty People page: when the collection is truly empty, the two
/// starting points that can produce a transcript, and the optional route to a meeting whose
/// speakers are still unnamed.
enum PeopleEmptyStateLogic {
    static let title = "No people yet"
    static let detail = "Name a speaker in a meeting to keep a voice sample on this Mac."
    static let unnamedMeetingTitle = "Review unnamed speakers"
    static let commandHelp = "An agent can name speakers too, with transcriber-cli speakers assign."

    static func isPristine(people: Int, unnamed: Int, loaded: Bool) -> Bool {
        loaded && people == 0 && unnamed == 0
    }

    /// The first meeting whose transcript still holds a generic speaker label that no applied
    /// speaker name resolves, so the empty page only routes where names still need review.
    static func unnamedSpeakerMeeting(in meetings: [MeetingRecord],
                                      speakerNamesByMeeting: [Int64: [String: String]] = [:]) -> Int64? {
        meetings.first { meeting in
            let names = speakerNamesByMeeting[meeting.id] ?? [:]
            return SpeakerNameLayer.transcriptLabels(in: meeting.rawTranscript).contains { label in
                SpeakerNameLayer.isGenericSpeakerLabel(label)
                    && SpeakerNameLayer.displayName(for: label, names: names) == label
            }
        }?.id
    }

    static func emptyStateTitle(voiceMemoryEnabled: Bool) -> String {
        voiceMemoryEnabled ? title : "Voice memory is off"
    }

    static func emptyStateDetail(voiceMemoryEnabled: Bool) -> String {
        voiceMemoryEnabled ? detail : "Turn on Remember voices in Settings, under Meetings, to keep voice samples."
    }
}

// MARK: - 2. PEOPLE VIEW
/// Everyone with a stored voice as a Finder list: the search bar with its scope and sort chips on
/// top, a table whose headers sort it, the voices nobody named pinned above the people, and the
/// action bar. Every field shows on its row, the name edits in place, Space plays the voice and
/// the right arrow folds out the person's meetings. Everything else is in the Command-K panel.
struct PeopleView: View {
    let appState: AppState
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    /// Shared with the dashboard, which draws the bottom edge of the list.
    let chrome: MeetingsListChrome
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.peopleInitialSelection) private var initialSelection
    @Environment(\.peopleInitialEdit) private var initialEdit
    @Environment(\.peopleInitialExpanded) private var initialExpanded
    @Environment(\.peopleInitialHover) private var initialHover
    @Environment(\.peopleInitialFocus) private var initialFocus
    @Environment(\.peopleRenderContent) private var renderContent
    @Environment(\.transcriberPresetSearch) private var presetSearch
    @State private var model: PeopleViewModel
    @State private var presentationCatalog = SettingsPresentationCatalog()
    @State private var list = ActivityListModel()
    @State private var search = ""
    @State private var scope: PeopleScope = .everyone
    @State private var sort = PeopleSort.load()
    @FocusState private var searchFocused: Bool
    @FocusState private var cellFocus: PeopleCell?
    /// The name or email being edited, from its first key until the store has it or Escape.
    @State private var flow = PeopleEditFlow()
    /// True while the table is too narrow for its Email column, so an address edit has to be
    /// opened before its field, which only then exists, can take the keyboard.
    @State private var hidesEmailColumn = false
    /// The measured cells of the table, kept between the steps of a window resize.
    @State private var tableWidthMemory = PeopleTableWidthMemory()
    /// How many meetings each folded person shows, raised by the show-more action.
    @State private var foldedLimits: [String: Int] = [:]
    @State private var hoveredRow: String?
    /// The people whose meetings are folded out under their row.
    @State private var expanded: Set<String> = []
    @State private var player = SpeakerSamplePlayer()
    @State private var sheets = PeopleSheetFlow()
    @State private var undoFailedBatchID: String?
    @State private var contactNameTarget: PersonWithVoice?
    @State private var forgetTarget: PersonWithVoice?
    @State private var sampleToDelete: PersonVoiceSample?
    @State private var mergeChoice: DuplicateMeetingPeople?
    @State private var confirmForgetAll = false

    @MainActor
    init(appState: AppState, controller: TranscriberController, chrome: MeetingsListChrome? = nil) {
        self.appState = appState
        self.controller = controller
        self.chrome = chrome ?? MeetingsListChrome()
        _model = State(initialValue: PeopleViewModel(controller: controller))
    }

    /// Everything the keyboard, the panel, the table and the bar read from one render.
    private struct ListState {
        let sections: [PeopleListSection]
        let order: [String]
        let selection: String?
        let item: PeopleListItem?
        let root: [TranscriberActionSection]
    }

    private var listState: ListState {
        let filtered = PeopleListLogic.sections(people: model.people, unnamed: model.unnamedVoices, query: search, scope: scope)
        let sections = PeopleTable.sections(filtered, sort: sort)
        let order = PeopleListLogic.order(sections)
        let selection = PeopleListLogic.effectiveSelection(list.selection, order: order)
        let item = PeopleListLogic.item(selection, in: sections)
        return ListState(sections: sections, order: order, selection: selection, item: item, root: actionSections(item))
    }

    /// The name holding the keyboard, or the one an edit was opened on before its field focused.
    private var activeCell: PeopleCell? { cellFocus ?? flow.edit?.cell }

    var body: some View {
        let state = listState
        return dialogs(focusBehaviors(listBehaviors(content(state), state: state)))
            .environment(\.transcriberSettingDefinitions, presentationCatalog.definitions(for: controller))
            .task {
                if let renderContent {
                    model.show(renderContent)
                    await Task.yield()
                    list.scrollTarget = initialSelection
                    return
                }
                let destination = appState.peopleDestination
                appState.peopleDestination = nil
                model.linkedParticipant = destination?.person
                await model.reload()
                guard let destination, !Task.isCancelled,
                      let person = model.people.first(where: { $0.personID == destination.person.personID }) else { return }
                await Task.yield()
                list.selection = PeopleListLogic.personItemID(person.personID)
                list.scrollTarget = list.selection
                searchFocused = false
                cellFocus = PeopleCell(row: person.personID, column: .name)
                if destination.rename { beginRename(person) }
                else { fold(.person(person), open: true) }
            }
            .task { if renderContent == nil { await model.followNameChanges() } }
            .task(id: state.selection) { await follow(state.item) }
            .onChange(of: model.people) { _, people in
                Task { await model.loadCalibration(margin: appState.config.speakerMatchMargin) }
                // A rename or a merge can change a folded person's meetings, so open rows read again.
                let live = Set(people.map(\.personID))
                expanded = expanded.intersection(live)
                for personID in expanded {
                    let limit = foldedLimits[personID] ?? PeopleTable.foldedMeetingLimit
                    Task { await model.loadFoldedMeetings(personID: personID, limit: limit) }
                }
            }
            .onChange(of: sort) { _, sort in
                sort.save()
                AccessibilityNotification.Announcement(sort.announcement).post()
            }
            .onChange(of: model.errorMessage) { _, message in
                if let message { AccessibilityNotification.Announcement(message).post() }
            }
            .sheet(item: $sheets.presented, onDismiss: {
                Task { await model.reload() }
                sheets.didDismiss()
            }) { sheet in
                switch sheet {
                case .settings: settingsSheet
                case .review: reviewSheet
                }
            }
    }

    /// The collection is truly empty when nothing has loaded a person or an unnamed voice.
    private var isEmptyCollection: Bool {
        PeopleEmptyStateLogic.isPristine(people: model.people.count, unnamed: model.unnamedVoices.count,
                                         loaded: model.hasLoaded)
    }

    private func content(_ state: ListState) -> some View {
        TranscriberListScreen(search: {
            // Nothing is filtered or sorted before a first person exists, and the page is
            // already named by its bar.
            if !isEmptyCollection {
                searchRow
                    .onGeometryChange(for: Bool.self) { $0.size.width < rem(DashboardWindowLayout.minimumContentWidth) }
                        action: { compactLayout = $0 }
                    .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
            }
        }, content: {
            tableColumn(state)
        })
        // A long list puts the end of the page out of sight, so an error stays pinned in view.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let message = pinnedErrorMessage {
                TranscriberNotice(style: .failure, message: message)
                    .padding(.horizontal, TranscriberTheme.spacing16)
                    .padding(.vertical, TranscriberTheme.spacing8)
                    .background(TranscriberTheme.backgroundBase)
            }
        }
    }

    private func listBehaviors(_ view: some View, state: ListState) -> some View {
        let bareKeys = PeopleTable.takesBareKeys(query: search, cellFocused: cellFocus != nil)
        return view
            .overlay(alignment: .bottomTrailing) {
                if list.panel.isOpen {
                    TranscriberActionPanelOverlay(
                        pageTitle: list.panel.pageTitle,
                        sections: list.panel.visibleSections(root: state.root),
                        selectedID: list.panel.selectedID(root: state.root),
                        query: Binding(get: { list.panel.query }, set: { list.panel.query = $0 }),
                        onQueryChanged: { list.panel.selection = nil },
                        onRun: { runPanelAction($0) },
                        onDismiss: { list.panel.close() },
                        listedSections: list.panel.currentSections(root: state.root)
                    )
                }
            }
            .transcriberKeyMonitor(isActive: sheets.presented == nil, editorShortcuts: [PeopleShortcuts.ask, TranscriberEditSession.saveShortcut],
                              fieldTakesSpace: bareKeys, takesSideArrows: bareKeys) { command, focus in
                if case .shortcut(let shortcut) = command, shortcut == PeopleShortcuts.ask { list.panel.close(); controller.showMeetingChatWindow(); return true }
                // Return on a sample row plays it and leaves the page open, as a click does.
                if case .activate = command, list.panel.isOpen {
                    let current = list.panel.selectedID(root: state.root)
                    let rows = TranscriberActionPanelLogic.flattened(list.panel.visibleSections(root: state.root))
                    if let row = rows.first(where: { $0.id == current }), row.id.hasPrefix(PeopleListLogic.sampleRowPrefix) {
                        runPanelAction(row)
                        return true
                    }
                }
                if case .shortcut(let shortcut) = command, shortcut == TranscriberEditSession.saveShortcut {
                    guard activeCell != nil else { return false }
                    commitCell()
                    return true
                }
                if !list.panel.isOpen && !chrome.chatPanelOpen && !TranscriberContextMenuCoordinator.isAnyOpen {
                    // A refused value stays open after the keyboard left it, and Escape still drops it.
                    if case .escape = command, cellFocus == nil, flow.edit != nil {
                        cancelCell()
                        return true
                    }
                    let outcome = PeopleTable.outcome(for: command, cellFocused: cellFocus != nil,
                                                      selected: Self.selectedRow(state.item), hasQuery: !search.isEmpty,
                                                      hasRows: !state.order.isEmpty)
                    switch outcome {
                    case .commitCell: commitCell(); return true
                    case .escapeCell: escapeCell(); return true
                    case .play: play(state.item); return true
                    case .fold(let open): fold(state.item, open: open); return true
                    case .ignore where cellFocus != nil: return false
                    default: break
                    }
                }
                return list.handle(command, focus: focus, order: state.order, root: state.root, chrome: chrome, query: $search, restsUnmarked: true) { _ in
                    runPrimary(state.item) }
            }
            .onChange(of: player.playingSampleID) { _, _ in redrawSamplePage(root: state.root) }
            .onChange(of: state.order) { previous, current in
                // A refresh keeps the chosen row and never chooses one.
                list.selection = list.selection.flatMap {
                    TranscriberListSelection.reconciled($0, previousOrder: previous, newOrder: current)
                }
            }
            .onChange(of: barContent(state), initial: true) { _, content in
                chrome.bar = content
            }
            .onChange(of: chrome.primaryRequest) { _, _ in
                if activeCell != nil {
                    commitCell()
                } else if isEmptyCollection {
                    if canStartMeeting { startMeeting() }
                } else {
                    runPrimary(state.item)
                }
            }
            .onChange(of: chrome.hintRequest) { _, _ in play(state.item) }
            .onChange(of: chrome.secondaryRequest) { _, _ in
                if case .person(let person) = state.item { beginEditEmail(person) }
            }
            .onChange(of: chrome.cancelRequest) { _, _ in cancelCell() }
            .onChange(of: chrome.showErrorRequest) { _, _ in
                if let refusal = flow.refusal { cellFocus = refusal.edit.cell }
            }
            .onChange(of: chrome.actionsRequest) { _, _ in list.togglePanel(chrome: chrome) }
            .onChange(of: cellFocus) { previous, current in focusMoved(from: previous, to: current) }
    }

    private func focusBehaviors(_ view: some View) -> some View {
        view
            .onChange(of: list.panel.isOpen) { _, open in
                if !open && cellFocus == nil { searchFocused = true }
            }
            .onChange(of: chrome.chatPanelOpen) { _, open in
                if !open && !list.panel.isOpen && cellFocus == nil { searchFocused = true }
            }
            .onChange(of: search) { _, _ in list.selection = nil }
            .onChange(of: scope) { _, _ in list.selection = nil }
            .onAppear {
                searchFocused = true
                if let presetSearch { search = presetSearch }
                if let initialSelection { list.selection = initialSelection }
                applyInitialState()
                switch openPanelOnAppear {
                case .actions: list.togglePanel(chrome: chrome)
                case .chat: chrome.toggleChatPanel()
                case .none: break
                }
            }
            .onDisappear {
                // A reference picture's edit is a drawing and never reaches the store.
                if initialEdit == nil { submitEdit() }
                chrome.chatPanelOpen = false
                list.panel.close()
                player.stop()
            }
    }

    /// The fold and the edit a screenshot of the page opens with, so the reference renders show
    /// both without a key press. The app itself opens with neither.
    private func applyInitialState() {
        hoveredRow = initialHover
        if let initialExpanded {
            expanded = [initialExpanded]
            Task { await model.loadFoldedMeetings(personID: initialExpanded) }
        }
        if let initialEdit {
            flow = .rendered(TranscriberInlineEdit(cell: PeopleCell(row: initialEdit.personID, column: initialEdit.column),
                                                   original: initialEdit.original, text: initialEdit.text),
                             error: initialEdit.error)
        }
    }

    /// The Actions panel follows the table: a person's samples, meetings and merge candidates load
    /// when the person is selected.
    private func follow(_ item: PeopleListItem?) async {
        let personID: String? = if case .person(let person) = item { person.personID } else { nil }
        guard personID != model.selectedPersonID else { return }
        await model.select(personID: personID)
    }

    static func selectedRow(_ item: PeopleListItem?) -> PeopleTable.SelectedRow {
        switch item {
        case .person: return .person
        case .voice: return .voice
        case nil: return .none
        }
    }

    // MARK: - 3. TABLE

    @State private var compactLayout = false
    @State private var searchRowWidth: CGFloat = 0
    @State private var searchAccessoryWidth: CGFloat = 0

    /// The full placeholder where the search row has room for it, the one whole word where that
    /// still fits, and no placeholder at all below that, keeping the search glyph in every form.
    private var searchPlaceholder: String {
        let full = "Search people or emails…"
        guard compactLayout else { return full }
        let short = "Search"
        let shortWidth = TranscriberTableMeasurement.textWidth(short, size: TranscriberTextFont.body.size)
        let available = searchRowWidth - searchAccessoryWidth
            - 2 * TranscriberTheme.spacing16 - TranscriberTheme.spacing10 - PeopleViewMetrics.searchGlyphRoom
        return available >= shortWidth ? short : ""
    }

    /// Under this row width the two chips would squeeze the field out, so one icon chip holds the
    /// choices of both.
    private var foldsSearchChips: Bool {
        searchRowWidth > 0 && searchRowWidth < rem(PeopleViewMetrics.searchChipsMinimumWidth)
    }

    private var scopeSections: [TranscriberActionSection] {
        [TranscriberActionSection(id: "people-scope", actions: PeopleScope.allCases.map { option in
            TranscriberAction(id: "people-scope-\(option.rawValue)", title: option.label, symbol: "person.2",
                         mark: scope == option ? .on : .off) { scope = option }
        }, kind: .radio)]
    }

    private var sortChip: TranscriberTableSortChip<PeopleSortKey> {
        TranscriberTableSortChip(columns: PeopleTable.columns, activeKey: sort.key,
                            ascending: sort.ascending, compact: compactLayout) { key, ascending in
            sort = PeopleSort(key: key, ascending: ascending)
        }
    }

    private var searchRow: some View {
        TranscriberSearchBar(searchPlaceholder, text: $search, isFocused: $searchFocused,
                        accessibilityLabel: "Search people", accessibilityIdentifier: "people.search") {
            HStack(spacing: TranscriberTheme.spacing6) {
                if foldsSearchChips {
                    TranscriberMenuTrigger(itemID: "people.scope", title: "People scope and sort, \(scope.label)",
                                      sections: scopeSections + sortChip.sections, keepsSectionTitles: true,
                                      help: "Choose who shows and how they sort", variant: .list) {
                        TranscriberIcon(.funnelSimple, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .transcriberScopeChip()
                    }
                } else {
                    TranscriberMenuTrigger(itemID: "people.scope", title: "People scope",
                                      sections: scopeSections, keepsSectionTitles: true,
                                      help: "Show everyone, named voices or unnamed voices", variant: .list) {
                        TranscriberScopeChipLabel(title: scope.label)
                            .transcriberScopeChip()
                    }
                    sortChip
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { searchAccessoryWidth = $0 }
            .transcriberPictureState(initialFocus == nil ? nil : .focused)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { searchRowWidth = $0 }
    }

    @ViewBuilder
    private func tableColumn(_ state: ListState) -> some View {
        // A read that failed has no people to show, so the page says so and offers the read again
        // instead of an empty state that would read as a real answer.
        if !model.hasLoaded && model.loadFailed {
            TranscriberEmptyState(symbol: "exclamationmark.triangle", title: "Voices could not be loaded",
                                  detail: "They are still on this Mac, and nothing was changed.") {
                Button { Task { await model.reload() } } label: { TranscriberButtonLabel("Try again") }
                    .buttonStyle(.transcriber(.secondary))
            }
            .padding(.horizontal, TranscriberTheme.spacing24)
            .transcriberEmptyPlacement()
        } else if !model.hasLoaded {
            PeopleLoadingSpinner(label: "Loading people")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if isEmptyCollection {
            emptyVoices
                .transcriberEmptyPlacement(centre: PeopleViewMetrics.emptyCentre)
        } else if state.sections.isEmpty {
            nothingFound
                .transcriberEmptyPlacement()
        } else {
            table(state)
        }
    }

    /// A search or a scope that leaves no row, with the one button that brings everyone back.
    private var nothingFound: some View {
        let copy = PeopleListLogic.nothingFound(query: search, scope: scope)
        return TranscriberEmptyState(symbol: "magnifyingglass", title: copy.title, detail: copy.detail) {
            Button {
                search = ""
                scope = .everyone
                searchFocused = true
            } label: { TranscriberButtonLabel(copy.action) }
                .buttonStyle(.transcriber(.secondary))
        }
        .padding(.horizontal, TranscriberTheme.spacing24)
    }

    private func table(_ state: ListState) -> some View {
        GeometryReader { proxy in
            let rows = state.sections.flatMap(\.items)
            let margins = PeopleViewMetrics.panelMargins
            let editingEmail: (personID: String, text: String)? = flow.edit.flatMap { edit in
                guard edit.cell.column == .email else { return nil }
                return (edit.cell.row, edit.text)
            }
            let layout = tableWidthMemory.layout(
                for: rows,
                tableWidth: min(TranscriberInlineTableLayout.rowWidth(scrollWidth: proxy.size.width, margins: margins),
                                TranscriberTheme.pageWideMaxWidth - margins),
                scale: rem(1),
                editingEmail: editingEmail)
            let unnamedCount = state.sections.first { $0.id == "unnamed" }?.items.count ?? 0
            let showsGroupHint = PeopleTable.groupHintFits(
                note: "Play a sample to identify the speaker", title: "Needs a name",
                count: unnamedCount, width: proxy.size.width)
            VStack(spacing: 0) {
                // The headings stand above the scroll view, so they never leave and no row shows
                // through them or stops behind them.
                TranscriberTableHeader(layout: layout, activeKey: sort.key, ascending: sort.ascending) { key in
                    guard let column = PeopleTable.columns.first(where: { $0.key == key }) else { return }
                    let next = TranscriberInlineTableLayout.headerClick(column, activeKey: sort.key, ascending: sort.ascending)
                    sort = PeopleSort(key: next.key, ascending: next.ascending)
                }
                .padding(.horizontal, TranscriberTheme.spacing6)
                .padding(.top, TranscriberTheme.spacing4)
                .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
                tableRows(state, layout: layout, showsGroupHint: showsGroupHint)
            }
            .onChange(of: layout.shows(.email), initial: true) { _, shows in hidesEmailColumn = !shows }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func tableRows(_ state: ListState, layout: TranscriberTableColumnLayout<PeopleSortKey>,
                           showsGroupHint: Bool) -> some View {
        let chosen = ActivityListLogic.chosenRow(list.selection, order: state.order, query: search)
        return ScrollViewReader { scroller in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(state.sections) { section in
                        TranscriberTableGroupHeader(title: PeopleTable.groupTitle(section), count: section.items.count,
                                               needsAction: section.id == "unnamed",
                                               note: section.id == "unnamed" && showsGroupHint
                                                ? "Play a sample to identify the speaker" : nil,
                                               isFirst: section.id == state.sections.first?.id)
                        ForEach(section.items) { item in
                            tableRow(item, selected: chosen == item.id, layout: layout)
                                .id(item.id)
                            if case .person(let person) = item, expanded.contains(person.personID) {
                                foldedMeetings(person, layout: layout)
                            }
                        }
                        if section.id == "unnamed" && model.unnamedTruncated {
                            Text("Showing the \(PeopleViewModel.unnamedVoiceLimit) most recent unnamed voices.")
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .padding(.horizontal, TranscriberTheme.spacing16)
                                .padding(.vertical, TranscriberTheme.spacing8)
                        }
                    }
                }
                .padding(.horizontal, TranscriberTheme.spacing6)
                .padding(.bottom, TranscriberTheme.spacing12)
                .transcriberPageColumn()
            }
            .onChange(of: list.scrollTarget) { _, target in
                guard let target else { return }
                scroller.scrollTo(target)
            }
        }
    }

    @ViewBuilder
    private func tableRow(_ item: PeopleListItem, selected: Bool, layout: TranscriberTableColumnLayout<PeopleSortKey>) -> some View {
        let actions = itemActions(item)
        let title: String = switch item {
        case .person(let person): person.displayName
        case .voice(let voice): voice.speakerLabel
        }
        Group {
            switch item {
            case .person(let person):
                PeopleTableRow(
                    person: person,
                    layout: layout,
                    isSelected: selected,
                    isHovered: hoveredRow == item.id,
                    isExpanded: expanded.contains(person.personID),
                    isPlaying: isPlaying(item),
                    focus: $cellFocus,
                    isEditing: flow.edit?.cell == PeopleCell(row: person.personID, column: .name),
                    name: cellText(of: person, column: .name),
                    nameError: flow.message(for: PeopleCell(row: person.personID, column: .name)),
                    isEditingEmail: flow.edit?.cell == PeopleCell(row: person.personID, column: .email),
                    email: cellText(of: person, column: .email),
                    emailError: flow.message(for: PeopleCell(row: person.personID, column: .email)),
                    searchTerms: TranscriberSearchHighlightLogic.terms(in: search),
                    searchQuery: search,
                    isKeyboardFocused: initialFocus == item.id,
                    onHover: { hovering in hover(item.id, hovering) },
                    onClick: { click(item.id) },
                    onToggleFold: { toggleFold(person) },
                    onPlay: { list.selection = item.id; play(item) },
                    onLockedName: { list.selection = item.id; contactNameTarget = person },
                    onSubmit: commitCell,
                    onTab: { moveFocus(from: $0, backwards: $1) }
                )
            case .voice(let voice):
                PeopleVoiceTableRow(
                    voice: voice,
                    layout: layout,
                    isSelected: selected,
                    isHovered: hoveredRow == item.id,
                    isPlaying: isPlaying(item),
                    isKeyboardFocused: initialFocus == item.id,
                    onHover: { hovering in hover(item.id, hovering) },
                    onClick: { click(item.id) },
                    onOpenMeeting: { controller.showMeetingDocument(id: voice.meetingID) },
                    onPlay: { list.selection = item.id; play(item) }
                )
            }
        }
        .transcriberItemContextMenu(
            itemID: item.id,
            title: title,
            sections: actions.isEmpty ? [] : [TranscriberActionSection(id: "person", title: title, actions: actions)],
            isEnabled: !actions.isEmpty,
            onSelect: { list.selection = item.id },
            onClose: { if cellFocus == nil { searchFocused = true } }
        )
    }

    /// The meetings folded out under a person: each date at the person's Last met x in the same
    /// type, a quiet guide under the disclosure tying the lines to their person, and a show-more
    /// action that folds out the next meetings in place.
    @ViewBuilder
    private func foldedMeetings(_ person: PersonWithVoice, layout: TranscriberTableColumnLayout<PeopleSortKey>) -> some View {
        // The Last met column is measured from the people rows, so a folded date takes its own
        // width from the column's start rather than truncating in a column sized for other dates.
        let dateLeading = PeopleTable.foldedMeetingDateLeading(layout: layout)
        let guide = TranscriberTableDisclosure.width / 2
        if let meetings = model.foldedMeetings[person.personID] {
            let limit = foldedLimits[person.personID] ?? PeopleTable.foldedMeetingLimit
            let folded = PeopleTable.foldedMeetings(meetings, total: person.meetingCount, limit: limit)
            if folded.shown.isEmpty {
                TranscriberTableChildRow(title: "No meetings yet", indent: PeopleTableRow.childIndent, guideOffset: guide) {}
                    .disabled(true)
            }
            ForEach(folded.shown) { meeting in
                TranscriberTableChildRow(title: meeting.title,
                                    detail: meeting.date.map { PeopleTable.lastMetLabel($0) },
                                    hint: "Open",
                                    indent: PeopleTableRow.childIndent,
                                    detailLeading: dateLeading,
                                    detailStyle: .value,
                                    guideOffset: guide) {
                    controller.showMeetingDocument(id: meeting.id)
                }
            }
            if folded.more > 0 {
                // The button names the next step and the tooltip names how many remain, so the
                // date column under it stays empty instead of repeating the count.
                TranscriberTableChildRow(title: PeopleTable.showMoreLabel(remaining: folded.more),
                                    indent: PeopleTableRow.childIndent,
                                    detailLeading: dateLeading,
                                    guideOffset: guide,
                                    style: .showMore) {
                    showMoreMeetings(person, current: limit)
                }
                .help("\(PeopleTable.moreMeetingsLabel(folded.more)) of \(person.displayName)")
            }
        } else {
            PeopleLoadingSpinner(label: "Loading meetings")
                .padding(.leading, PeopleTableRow.childIndent + TranscriberTheme.spacing16)
                .frame(maxWidth: .infinity, minHeight: rem(TranscriberInlineTableMetrics.rowHeight), alignment: .leading)
        }
    }

    /// Folds out the next meetings of a person in place, reading them from the store.
    private func showMoreMeetings(_ person: PersonWithVoice, current: Int) {
        let next = PeopleTable.nextFoldedLimit(current: current)
        foldedLimits[person.personID] = next
        Task { await model.loadFoldedMeetings(personID: person.personID, limit: next) }
    }

    private func hover(_ id: String, _ hovering: Bool) {
        if hovering { hoveredRow = id } else if hoveredRow == id { hoveredRow = nil }
    }

    /// A click selects the row. A click on another row's plain parts leaves the name being
    /// edited, which then saves as leaving any cell does.
    private func click(_ id: String) {
        list.selection = id
        DispatchQueue.main.async {
            if let current = cellFocus, PeopleListLogic.personItemID(current.row) != id {
                cellFocus = nil
                searchFocused = true
            }
        }
    }

    // MARK: - 4. EDITING

    /// The stored value of one editable cell: the name, or the email the row shows.
    private func storedText(of person: PersonWithVoice, column: PeopleSortKey) -> String {
        column == .email ? (person.email ?? "") : person.displayName
    }

    /// The binding of one editable cell: the edit's text while it is the cell being edited, the
    /// stored value otherwise. The first change opens an edit from the stored value.
    private func cellText(of person: PersonWithVoice, column: PeopleSortKey) -> Binding<String> {
        let cell = PeopleCell(row: person.personID, column: column)
        return Binding(
            get: {
                if let edit = flow.edit, edit.cell == cell { return edit.text }
                return storedText(of: person, column: column)
            },
            set: { value in
                if flow.edit?.cell != cell {
                    // A value that cannot be saved keeps its field rather than give way to this one.
                    if case .refused = submitEdit() { return }
                    flow.begin(cell, original: storedText(of: person, column: column))
                }
                flow.type(value)
            }
        )
    }

    /// Edit email, from the Actions panel or a right click: the email takes the caret, the same
    /// way Return puts it in the name.
    private func beginEditEmail(_ person: PersonWithVoice) {
        let cell = PeopleCell(row: person.personID, column: .email)
        list.panel.close()
        list.selection = PeopleListLogic.personItemID(person.personID)
        list.scrollTarget = list.selection
        guard openHiddenEmail(person) else { return }
        DispatchQueue.main.async { cellFocus = cell }
    }

    /// Without an Email column the field only stands in the row while its edit is open, so the
    /// edit opens first. False while another cell holds an address that cannot be saved.
    private func openHiddenEmail(_ person: PersonWithVoice) -> Bool {
        let cell = PeopleCell(row: person.personID, column: .email)
        guard hidesEmailColumn, flow.edit?.cell != cell else { return true }
        if case .refused = submitEdit() { return false }
        flow.begin(cell, original: storedText(of: person, column: .email))
        return true
    }

    /// Return or Command-R: the name takes the caret, as Finder renames on Return. A name
    /// Contacts owns shows where to change it instead.
    private func beginRename(_ person: PersonWithVoice) {
        if person.namedByContacts {
            contactNameTarget = person
            return
        }
        let cell = PeopleCell(row: person.personID, column: .name)
        list.panel.close()
        list.selection = PeopleListLogic.personItemID(person.personID)
        list.scrollTarget = list.selection
        DispatchQueue.main.async { cellFocus = cell }
    }

    /// Runs whenever the keyboard moves between names, or out of the table: the value it left saves
    /// and the one it entered opens an edit from its stored value. A value that cannot be saved
    /// stays open with the reason, and takes the keyboard back from another field.
    private func focusMoved(from previous: PeopleCell?, to current: PeopleCell?) {
        if let open = flow.edit, open.cell != current, case .refused = submitEdit(), current != nil {
            DispatchQueue.main.async { cellFocus = open.cell }
            return
        }
        guard let current else { return }
        list.selection = PeopleListLogic.personItemID(current.row)
        if let person = model.people.first(where: { $0.personID == current.row }) {
            flow.begin(current, original: storedText(of: person, column: current.column))
        }
    }

    /// Sends the open value to the store, or says under its field why it cannot be saved. The field
    /// stays until the store has the value.
    @discardableResult
    private func submitEdit() -> PeopleEditFlow.Step {
        guard let open = flow.edit else { return .closed }
        let step = flow.submit()
        switch step {
        case .closed, .saving: break
        case .refused(let message): AccessibilityNotification.Announcement(message).post()
        case .save(let value): store(open, value: value)
        }
        return step
    }

    private func store(_ open: PeopleEditFlow.Edit, value: String) {
        let personID = open.cell.row
        let isEmail = open.cell.column == .email
        Task {
            let failure = isEmail ? await model.setEmail(personID: personID, to: value)
                : await model.rename(personID: personID, to: value)
            if let failure {
                if flow.failed(open, message: failure) {
                    AccessibilityNotification.Announcement(failure).post()
                    if let focused = cellFocus, focused != open.cell { cellFocus = open.cell }
                } else {
                    list.showToast(failure)
                }
                return
            }
            if flow.stored(open, value: value), cellFocus == open.cell {
                leaveCell(open.cell)
            }
            list.showToast(isEmail ? (value.isEmpty ? "Email cleared" : "Email set to \(value)") : "Renamed to \(value)")
        }
    }

    /// The keyboard leaves the field and stays on the same person's row, instead of dropping back
    /// to the search field.
    private func leaveCell(_ cell: PeopleCell) {
        list.selection = PeopleListLogic.personItemID(cell.row)
        cellFocus = nil
        searchFocused = false
    }

    /// Return or Save: the field closes once the store has the value.
    private func commitCell() {
        guard let cell = activeCell else { return }
        switch submitEdit() {
        case .closed: leaveCell(cell)
        case .refused: cellFocus = cell
        case .saving, .save: break
        }
    }

    /// Escape in a name: typed text goes back first, a second Escape leaves the name with the
    /// keyboard still on the same person.
    private func escapeCell() {
        guard let cell = activeCell else { return }
        if let open = flow.edit, open.cell == cell, open.escape == .revert {
            flow.revert()
            return
        }
        flow.close()
        leaveCell(cell)
    }

    /// The bar's Cancel: the saved value comes back and the keyboard returns to the same person in
    /// one step, as a second Escape would leave it.
    private func cancelCell() {
        guard let cell = activeCell else { return }
        flow.close()
        leaveCell(cell)
    }

    /// Tab and Shift-Tab: the next name or email the table can edit, skipping names Contacts owns.
    private func moveFocus(from cell: PeopleCell, backwards: Bool) -> Bool {
        let people = listState.sections.flatMap(\.items).compactMap { item -> PersonWithVoice? in
            if case .person(let person) = item { return person }
            return nil
        }
        let locked = Set(people.filter(\.namedByContacts).map(\.personID))
        var from = cell
        while let next = TranscriberInlineTableFocus.next(from: from, rows: people.map(\.personID),
                                                     columns: PeopleTable.editableColumns, backwards: backwards) {
            if next.column == .name, locked.contains(next.row) {
                from = next
                continue
            }
            list.scrollTarget = PeopleListLogic.personItemID(next.row)
            if next.column == .email, hidesEmailColumn, let person = people.first(where: { $0.personID == next.row }) {
                if openHiddenEmail(person) { DispatchQueue.main.async { cellFocus = next } }
            } else {
                cellFocus = next
            }
            return true
        }
        return false
    }

    // MARK: - 5. PLAYBACK AND FOLDING

    /// The sample each person's row last started, so only that row shows Stop.
    @State private var playingSample: [String: Int64] = [:]

    /// Space or the play button: the row's voice plays, or stops when it is already playing. A
    /// person plays the newest sample, an unnamed voice its own.
    private func play(_ item: PeopleListItem?) {
        switch item {
        case .person(let person):
            if let id = playingSample[person.personID], player.playingSampleID == id {
                player.stop()
                return
            }
            Task { @MainActor in
                guard let sample = await model.firstSample(personID: person.personID) else {
                    list.showToast("No voice sample to play")
                    return
                }
                playingSample[person.personID] = sample.id
                start(sampleID: sample.id, recordingURL: sample.recordingURL, start: sample.sampleStart, end: sample.sampleEnd)
            }
        case .voice(let voice):
            if player.playingSampleID == voice.id {
                player.stop()
                return
            }
            start(sampleID: voice.id, recordingURL: voice.recordingURL, start: voice.sampleStart, end: voice.sampleEnd)
        case nil:
            break
        }
    }

    private func samplePage(of personID: String, samples: [PersonVoiceSample]) -> [TranscriberActionSection] {
        let rows = PeopleListLogic.sampleRows(samples, playingID: player.playingSampleID)
        return [TranscriberActionSection(id: "play-sample-options", actions: rows.map { row in
            TranscriberAction(id: row.id, title: row.title, symbol: row.isPlaying ? "stop.fill" : "play.fill",
                         isEnabled: row.note == nil, subtitle: row.note) {
                play(row.sample, personID: personID)
            }
        }, staysOpen: true)]
    }

    /// A sample row leaves its page open, so samples can be compared. Every other row runs as
    /// the panel runs it.
    private func runPanelAction(_ action: TranscriberAction) {
        guard action.id.hasPrefix(PeopleListLogic.sampleRowPrefix) else {
            list.run(action)
            return
        }
        if action.isEnabled { action.perform() }
    }

    /// The open sample page is drawn again as playback starts or ends, with its cursor kept, in
    /// the menu of a right click and in the Actions panel.
    private func redrawSamplePage(root: [TranscriberActionSection]) {
        let menu = TranscriberMenuPanelHost.shared
        if menu.currentPageTitle == PeopleListLogic.playSamplePageTitle, let personID = model.selectedPersonID {
            menu.showPage(title: PeopleListLogic.playSamplePageTitle,
                          sections: samplePage(of: personID, samples: model.samples))
        }
        guard list.panel.isOpen, list.panel.pageTitle == PeopleListLogic.playSamplePageTitle,
              let personID = model.selectedPersonID else { return }
        let cursor = list.panel.selectedID(root: root)
        list.panel.back()
        list.panel.openPage(title: PeopleListLogic.playSamplePageTitle,
                            sections: samplePage(of: personID, samples: model.samples))
        list.panel.selection = cursor
    }

    /// One chosen sample of a person plays, or stops when it is the one already playing.
    private func play(_ sample: PersonVoiceSample, personID: String) {
        if player.playingSampleID == sample.id {
            player.stop()
            return
        }
        playingSample[personID] = sample.id
        start(sampleID: sample.id, recordingURL: sample.recordingURL, start: sample.sampleStart, end: sample.sampleEnd)
    }

    private func start(sampleID: Int64, recordingURL: URL?, start: Double?, end: Double?) {
        Task { @MainActor in
            let result = await player.play(sampleID: sampleID, recordingURL: recordingURL, start: start, end: end)
            // The player only says what the kept file allowed, so the bar explains a refusal.
            if let note = Self.playbackNote(result) { list.showToast(note) }
        }
    }

    static func playbackNote(_ result: SpeakerSamplePlayback) -> String? {
        switch result {
        case .ready, .superseded: return nil
        case .missingRecording: return "No kept recording is known to hold this sample, so it cannot play."
        case .unreadableRecording: return "The recording of this meeting could not be read."
        case .emptyRange: return "This sample has no playable range in the recording."
        case .couldNotStart: return "The sound output could not start, so this sample cannot play."
        }
    }

    /// The right arrow folds a person's meetings out under the row, the left arrow folds them in.
    private func fold(_ item: PeopleListItem?, open: Bool) {
        guard case .person(let person) = item else { return }
        guard expanded.contains(person.personID) != open else { return }
        toggleFold(person)
    }

    private func toggleFold(_ person: PersonWithVoice) {
        if expanded.contains(person.personID) {
            expanded.remove(person.personID)
            foldedLimits[person.personID] = nil
            model.dropFoldedMeetings(personID: person.personID)
        } else {
            expanded.insert(person.personID)
            Task { await model.loadFoldedMeetings(personID: person.personID) }
        }
    }

    // MARK: - 6. ACTIONS AND BAR

    /// Return: a person's name takes the caret, or the address of one whose name Contacts owns,
    /// and an unnamed voice opens its meeting, where its speaker label is named.
    private func runPrimary(_ item: PeopleListItem?) {
        switch item {
        case .person(let person):
            if person.namedByContacts { beginEditEmail(person) } else { beginRename(person) }
        case .voice(let voice):
            controller.showMeetingDocument(id: voice.meetingID)
        case nil:
            break
        }
    }

    private func actionSections(_ item: PeopleListItem?) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        func appendRowSection(id: String, title: String, actions: [TranscriberAction]) {
            let normal = actions.filter { $0.role != .destructive }
            let destructive = actions.filter { $0.role == .destructive }
            if !normal.isEmpty { sections.append(TranscriberActionSection(id: id, title: title, actions: normal)) }
            if !destructive.isEmpty { sections.append(TranscriberActionSection(id: id + "-delete", actions: destructive)) }
        }
        switch item {
        case .person(let person):
            appendRowSection(id: "person", title: person.displayName, actions: itemActions(.person(person)))
        case .voice(let voice):
            appendRowSection(id: "voice", title: voice.speakerLabel, actions: itemActions(.voice(voice)))
        case nil:
            break
        }
        let screen = screenActions()
        let normalScreen = screen.filter { $0.role != .destructive }
        let destructiveScreen = screen.filter { $0.role == .destructive }
        sections.append(TranscriberActionSection(id: "screen", title: "People", actions: normalScreen))
        if !destructiveScreen.isEmpty {
            sections.append(TranscriberActionSection(id: "people-delete", actions: destructiveScreen))
        }
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    /// The panel actions of one row, offered again on a right click.
    private func itemActions(_ item: PeopleListItem) -> [TranscriberAction] {
        switch item {
        case .voice(let voice):
            return [
                TranscriberAction(id: "name-voice", title: "Name voice", symbol: "person.crop.circle.badge.questionmark",
                             shortcut: PeopleShortcuts.primary) {
                    controller.showMeetingDocument(id: voice.meetingID)
                },
                TranscriberAction(id: "play", title: isPlaying(item) ? "Stop sample" : "Play sample",
                             symbol: "play.fill", shortcut: PeopleShortcuts.play) {
                    play(item)
                },
            ]
        case .person(let person):
            let isSelected = model.selectedPersonID == person.personID
            let samples = isSelected ? model.samples : []
            let meetings = isSelected ? model.meetings : []
            let candidates = isSelected ? model.mergeCandidates : []
            let isPlaying = isPlaying(item)
            var actions = [
                TranscriberAction(id: "rename", title: "Rename",
                             symbol: "pencil", shortcut: PeopleShortcuts.rename,
                             subtitle: PeopleTable.renameSubtitle(for: person)) {
                    beginRename(person)
                },
                TranscriberAction(id: "edit-email", title: PeopleTable.editEmailTitle,
                             symbol: "envelope", subtitle: PeopleTable.editEmailSubtitle) {
                    beginEditEmail(person)
                },
                TranscriberAction(id: "play", title: isPlaying ? "Stop sample" : "Play sample",
                             symbol: "play.fill", shortcut: PeopleShortcuts.play, isEnabled: person.sampleCount > 0) {
                    play(item)
                },
                TranscriberAction(id: "fold", title: expanded.contains(person.personID) ? "Hide meetings" : "Show meetings",
                             symbol: "list.bullet.indent",
                             shortcut: expanded.contains(person.personID) ? .leftArrow : .rightArrow) {
                    toggleFold(person)
                },
                TranscriberAction(id: "merge", title: "Merge with", symbol: "person.2", shortcut: PeopleShortcuts.merge,
                             isEnabled: !candidates.isEmpty,
                             children: [TranscriberActionSection(id: "merge-options", actions: candidates.map { pair in
                                 let other = pair.first.personID == person.personID ? pair.second : pair.first
                                 return TranscriberAction(id: "merge-\(pair.id)", title: other.displayName, symbol: "person.crop.circle") {
                                     mergeChoice = pair
                                 }
                             })],
                             subtitle: PeopleTable.mergeDisabledReason(candidateCount: candidates.count)) {
                },
            ]
            // Every kept sample can be heard before one is deleted, not only the newest. The row
            // stands directly under "Play sample".
            if samples.count > 1, let index = actions.firstIndex(where: { $0.id == "play" }) {
                actions.insert(TranscriberAction(id: "play-samples", title: PeopleListLogic.playSampleTitle,
                                            symbol: "waveform",
                                            children: samplePage(of: person.personID, samples: samples)),
                               at: index + 1)
            }
            if !meetings.isEmpty {
                actions.append(TranscriberAction(id: "meetings", title: "Open a meeting", symbol: "doc.text",
                                            children: [TranscriberActionSection(id: "meeting-options", actions: meetings.map { meeting in
                                                TranscriberAction(id: "meeting-\(meeting.id)", title: meeting.title, symbol: "doc.text") {
                                                    controller.showMeetingDocument(id: meeting.id)
                                                }
                                            })]))
            }
            if !samples.isEmpty {
                actions.append(TranscriberAction(id: "delete-sample", title: PeopleTable.deleteSampleTitle,
                                            symbol: "trash", role: .destructive,
                                            children: [TranscriberActionSection(id: "sample-options", actions: samples.map { sample in
                                                TranscriberAction(id: "sample-\(sample.id)",
                                                             title: PeopleListLogic.sampleTitle(sample),
                                                             symbol: "waveform", role: .destructive) {
                                                    sampleToDelete = sample
                                                }
                                            })]))
            }
            actions.append(TranscriberAction(id: "forget", title: PeopleTable.forgetVoiceTitle,
                                        symbol: "trash", shortcut: PeopleShortcuts.forget,
                                        role: .destructive) {
                forgetTarget = person
            })
            return PeopleTable.primaryFirst(actions, for: person)
        }
    }

    private func screenActions() -> [TranscriberAction] {
        var actions = [
            TranscriberAction(id: "ask", title: "Ask about meetings", symbol: "bubble.left.and.text.bubble.right",
                         shortcut: PeopleShortcuts.ask) {
                list.panel.close()
                controller.showMeetingChatWindow()
            },
            TranscriberAction(id: "review", title: "Review older meetings…", symbol: "waveform.badge.magnifyingglass") {
                sheets.open(.review)
            },
            TranscriberAction(id: "settings", title: "Voice settings and calibration…", symbol: "slider.horizontal.3") {
                sheets.open(.settings)
            },
        ]
        actions.append(TranscriberAction(id: "forget-all", title: "Forget all voices…", symbol: "trash", role: .destructive,
                                    isEnabled: !ForgetAllVoicesButton.isDisabled(loadFailed: model.loadFailed,
                                                                                 peopleEmpty: model.people.isEmpty,
                                                                                 unnamedEmpty: model.unnamedVoices.isEmpty)) {
            confirmForgetAll = true
        })
        return actions
    }

    private func isPlaying(_ item: PeopleListItem?) -> Bool {
        guard let id = player.playingSampleID else { return false }
        switch item {
        case .voice(let voice): return id == voice.id
        case .person(let person): return id == playingSample[person.personID]
        case nil: return false
        }
    }

    private func barContent(_ state: ListState) -> MeetingsActionBarContent {
        let item = state.item
        let editing = activeCell != nil
        let plays: Bool = switch item {
        case .person(let person): person.sampleCount > 0
        case .voice: true
        case nil: false
        }
        let hint = PeopleTable.playbackHint(available: plays, playing: isPlaying(item), query: search, editing: editing)
        if isEmptyCollection {
            return MeetingsActionBarContent(title: "People",
                                            detail: nil,
                                            toast: list.toast,
                                            primaryLabel: canStartMeeting ? TranscriberCreationActions.newMeetingTitle : nil,
                                            // The window's Command-N starts it, so bare Return records nothing.
                                            primaryShortcut: TranscriberCreationActions.newMeetingShortcut)
        }
        let editingName: String = {
            if let cell = activeCell, let person = model.people.first(where: { $0.personID == cell.row }) {
                return person.displayName
            }
            return ""
        }()
        let totals = barTotals(state)
        if editing {
            let cell = activeCell
            let open = flow.edit.flatMap { $0.cell == cell ? $0 : nil }
            let failed = cell.map { flow.message(for: $0) != nil } == true && flow.refusal?.canRetry == false
            let isBlankName = cell?.column == .name
                && open?.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true
            return MeetingsActionBarContent(title: "People",
                                            detail: nil,
                                            toast: list.toast,
                                            primaryLabel: nil,
                                            editSession: .draft(
                                                context: PeopleListLogic.editingContext(
                                                    name: editingName.isEmpty ? nil : editingName,
                                                    email: cell?.column == .email),
                                                isDirty: open?.isChanged ?? false,
                                                isSaving: open != nil && flow.isSaving,
                                                errorCount: failed ? 1 : 0,
                                                isValid: !isBlankName))
        }
        // A second action takes the key hint's room.
        let second = PeopleListLogic.secondaryLabel(for: item)
        return MeetingsActionBarContent(title: "People",
                                        detail: nil,
                                        toast: list.toast,
                                        hintLabel: second == nil ? hint : nil,
                                        hintShortcut: second != nil || hint == nil ? nil : PeopleShortcuts.play,
                                        secondaryLabel: second,
                                        primaryLabel: PeopleListLogic.primaryLabel(for: item),
                                        context: totals)
    }

    /// The totals after the page name, or how many of them a search or a scope leaves. Nothing
    /// until the first read, which would count nobody.
    private func barTotals(_ state: ListState) -> String? {
        guard model.hasLoaded else { return nil }
        guard !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || scope != .everyone else {
            return PeopleListLogic.compactBarDetail(people: model.people.count, unnamed: model.unnamedVoices.count)
        }
        func shown(_ id: String) -> Int { state.sections.first { $0.id == id }?.items.count ?? 0 }
        return PeopleListLogic.filteredBarDetail(shownPeople: shown("voices"), people: model.people.count,
                                                 shownUnnamed: shown("unnamed"))
    }

    // MARK: - 7. DIALOGS

    private func dialogs(_ view: some View) -> some View {
        view
            .alert("\(contactNameTarget?.displayName ?? "This name") comes from Contacts", isPresented: Binding(
                get: { contactNameTarget != nil }, set: { if !$0 { contactNameTarget = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Change the name in Contacts. \(AppIdentity.displayName) takes it the next time this person is added to a meeting.")
            }
            .confirmationDialog("Forget the voice of \(forgetTarget?.displayName ?? "this person")?", isPresented: Binding(
                get: { forgetTarget != nil }, set: { if !$0 { forgetTarget = nil } }
            ), presenting: forgetTarget) { person in
                Button("Forget voice", role: .destructive) {
                    player.stop()
                    Task {
                        if await model.forgetVoices(personID: person.personID) { list.showToast("Voice forgotten") }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text(PeopleConfirmations.forgetVoiceMessage)
            }
            .confirmationDialog("Delete this voice sample?", isPresented: Binding(
                get: { sampleToDelete != nil }, set: { if !$0 { sampleToDelete = nil } }
            ), presenting: sampleToDelete) { sample in
                Button("Delete sample", role: .destructive) {
                    if player.playingSampleID == sample.id { player.stop() }
                    Task { await model.deleteSample(id: sample.id) }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text(PeopleConfirmations.deleteSampleMessage)
            }
            .confirmationDialog("Merge these people?", isPresented: Binding(
                get: { mergeChoice != nil }, set: { if !$0 { mergeChoice = nil } }
            ), titleVisibility: .visible, presenting: mergeChoice) { pair in
                ForEach([pair.first, pair.second], id: \.participantIdentifier) { keep in
                    Button("Merge as \(keep.displayName)") {
                        guard let target = keep.personID,
                              let source = (pair.first.personID == target ? pair.second : pair.first).personID else { return }
                        Task {
                            let failure = await model.merge(targetID: target, sourceID: source)
                            if failure == nil { list.selection = PeopleListLogic.personItemID(target) }
                            list.showToast(failure ?? "Merged")
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { pair in
                Text(pair.evidence.hasPrefix("contact:") ? "Both come from the same contact. Their meetings, voices and email addresses are combined, and you can undo the merge from People in Meetings."
                     : "Both use \(pair.evidence). Their meetings, voices and email addresses are combined, and you can undo the merge from People in Meetings.")
            }
            .confirmationDialog("Forget all voices?", isPresented: $confirmForgetAll) {
                Button("Forget all voices", role: .destructive) {
                    player.stop()
                    Task { await model.forgetAllVoices() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(PeopleConfirmations.forgetAllMessage)
            }
    }

    // MARK: - 8. VOICE SETTINGS SHEET

    /// The switches, the review of older meetings, the calibration and the stored voice data, as the
    /// page drew them below the list before it became a list.
    private var settingsSheet: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            ScrollView {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing24) {
                    speakerNamesSection
                    reviewSection
                    calibrationSection
                    voiceDataSection
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Spacer()
                Button { sheets.close() } label: { PeopleActionLabel("Done") }
                    .buttonStyle(.transcriber(.primary))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(minWidth: reviewSheetMinimum.width, idealWidth: reviewSheetIdeal.width,
               minHeight: reviewSheetMinimum.height, idealHeight: reviewSheetIdeal.height)
        .background(TranscriberTheme.backgroundBase)
        .environment(\.transcriberSettingDefinitions, presentationCatalog.definitions(for: controller))
    }

    // MARK: - 9. SECTIONS

    /// The speaker name switches live in Settings only, so this row names them and opens that page.
    private var speakerNamesSection: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            SettingsSectionHeading(title: "Speaker names")
            PeopleCard {
                SettingsRow(
                    label: PeopleViewModel.switches.map(\.label).joined(separator: ", "),
                    description: "These switches are in Settings, under Meetings.",
                    controlWidth: nil
                ) {
                    Button {
                        sheets.close()
                        controller.openSettings(.pane(.meetings), source: "People")
                    } label: { PeopleActionLabel("Open Settings") }
                        .buttonStyle(.transcriber(.secondary))
                }
            }
        }
    }

    private var canStartMeeting: Bool { !appState.isMeetingRecording && !appState.isMeetingStarting }

    private func startMeeting() {
        controller.startQuickNoteMeeting(folderID: nil)
    }

    private var emptyVoices: some View {
        let voiceMemory = appState.config.speakerVoiceMemoryEnabled
        return TranscriberEmptyState(symbol: DashboardTab.people.sidebarIcon,
                                     title: PeopleEmptyStateLogic.emptyStateTitle(voiceMemoryEnabled: voiceMemory),
                                     detail: PeopleEmptyStateLogic.emptyStateDetail(voiceMemoryEnabled: voiceMemory)) {
            // Starting a meeting is the bar's action, so the group offers the other way in.
            Button {
                controller.importAudioFile(folderID: nil)
            } label: {
                TranscriberButtonLabel(TranscriberCreationActions.importAudioTitle)
            }
            .buttonStyle(.transcriber(.secondary))
            .accessibilityHint("Imports an audio file as a meeting transcript")
            if let meetingID = PeopleEmptyStateLogic.unnamedSpeakerMeeting(
                in: appState.meetingRows,
                speakerNamesByMeeting: model.speakerNamesByMeeting
            ) {
                Button {
                    controller.showMeetingDocument(id: meetingID)
                } label: {
                    TranscriberButtonLabel(PeopleEmptyStateLogic.unnamedMeetingTitle)
                }
                .buttonStyle(.transcriber(.secondary))
                .accessibilityHint("Opens a meeting whose speakers still need names")
            }
        }
        .help(PeopleEmptyStateLogic.commandHelp)
        .padding(.horizontal, TranscriberTheme.spacing24)
    }

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            SettingsSectionHeading(title: "Older meetings")
            PeopleCard {
                SettingsRow(
                    label: "Review older meetings",
                    description: SpeakerBackfillReviewCopy.detail,
                    controlWidth: nil
                ) {
                    Button { sheets.open(.review) } label: { PeopleActionLabel("Review…") }
                        .buttonStyle(.transcriber(.secondary))
                }
                if lastReview != nil {
                    Divider().background(TranscriberTheme.surfaceBorder)
                    lastReviewRow
                }
            }
        }
    }

    /// A failed undo speaks for its own review only, so a later review's row starts without it.
    static func showsUndoFailure(failedBatchID: String?, shownBatchID: String?) -> Bool {
        guard let failedBatchID else { return false }
        return failedBatchID == shownBatchID
    }

    /// A review outlives its sheet, so the page offers its undo where the review started.
    @ViewBuilder
    private var lastReviewRow: some View {
        SettingsRow(
            label: "Undo last review",
            description: "Removes the names the last review wrote, including the ones you accepted, and drops the rejections it recorded.",
            controlWidth: nil
        ) {
            Button {
                undoFailedBatchID = nil
                let batchID = lastReview?.report.batchID
                Task {
                    let undone = await SpeakerBackfillLastReviews.shared.undo(
                        for: lastReviewDatabaseURL,
                        config: controller.config
                    )
                    if undone {
                        await model.reload()
                    } else {
                        undoFailedBatchID = batchID
                    }
                }
            } label: {
                PeopleActionLabel("Undo")
            }
            .buttonStyle(.transcriber(.destructiveTinted))
        }
        if Self.showsUndoFailure(failedBatchID: undoFailedBatchID, shownBatchID: lastReview?.report.batchID) {
            PeopleErrorLine(message: "The review could not be undone.")
                .padding(.bottom, TranscriberTheme.spacing4)
        }
    }

    private var calibrationSection: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            SettingsSectionHeading(title: "Calibration")
            PeopleCard {
                switch model.calibrationCard {
                case .table(let summary):
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                        SettingsNote("From \(summary.sampleCount) confirmed samples in \(summary.meetingCount) meetings. Each meeting is held out once and named from the others, so the rates show how each threshold would name a new meeting.")
                        calibrationGrid(summary.rows)
                        SettingsNote("The row marked Current is the automatic naming threshold. Rates count samples, never names.")
                    }
                case .loading:
                    ProgressView()
                        .transcriberSpinner()
                case .failed:
                    SettingsNote(PeopleViewModel.emptyCalibrationNote(failed: true))
                case .tooFew:
                    SettingsNote(PeopleViewModel.emptyCalibrationNote(failed: false))
                }
            }
        }
    }

    /// The destructive action closes the page in its own card, with what it deletes in view.
    private var voiceDataSection: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            SettingsSectionHeading(title: "Voice data")
            PeopleCard {
                SettingsRow(
                    label: "Stored voices",
                    description: "Every voice sample, automatic speaker name and rejection on this Mac. Names you confirmed, meetings and transcripts stay when you forget them.",
                    controlWidth: nil
                ) {
                    ForgetAllVoicesButton(model: model)
                }
            }
        }
    }

    /// The review sheet's minimum and ideal sizes, capped to the window that presents it and to the
    /// screen. The bases are in unzoomed points.
    private var reviewSheetMinimum: CGSize {
        TranscriberZoomWindowSizing.sheetContentSize(base: CGSize(width: 480, height: 420),
                                                factor: TranscriberTheme.zoom.factor,
                                                screen: NSScreen.main?.visibleFrame.size,
                                                presenting: presentingContentSize)
    }

    private var reviewSheetIdeal: CGSize {
        TranscriberZoomWindowSizing.sheetContentSize(base: CGSize(width: 560, height: 520),
                                                factor: TranscriberTheme.zoom.factor,
                                                screen: NSScreen.main?.visibleFrame.size,
                                                presenting: presentingContentSize)
    }

    private var reviewSheet: some View {
        // Every phase of the review ends in its own footer, so the sheet adds no button.
        // It is as high as its content, so one meeting leaves no empty room and a long list stops
        // at the ideal height with its header and footer in view.
        let largest = PeopleReviewSheetLayout.largest(ideal: reviewSheetIdeal, presenting: presentingContentSize)
        return PeopleReviewSheetLayout(width: largest.width,
                                       minimumHeight: rem(PeopleReviewSheetLayout.minimumHeight),
                                       maximumHeight: largest.height) {
            SpeakerBackfillReviewView(controller: controller, onCancel: { sheets.close() })
        }
        .background(TranscriberTheme.backgroundBase)
    }

    // MARK: - 10. HELPERS

    // The undo a page offers belongs to the last review filed for this database, because a
    // newer finished review replaces the entry the earlier one left.
    private var lastReview: SpeakerBackfillLastReviews.Entry? {
        SpeakerBackfillLastReviews.shared.entry(for: lastReviewDatabaseURL)
    }

    private var lastReviewDatabaseURL: URL {
        controller.speakerIdentityStore.resolvedDatabaseURL
    }

    /// A failed first read already speaks inside the Voices card, so the pinned notice skips it.
    private var pinnedErrorMessage: String? {
        guard let message = model.errorMessage else { return nil }
        if model.selectedPerson == nil && !model.hasLoaded && model.loadFailed { return nil }
        return message
    }

    private func calibrationGrid(_ rows: [SpeakerThresholdCalibration.Row]) -> some View {
        Grid(alignment: .trailing, horizontalSpacing: TranscriberTheme.spacing24, verticalSpacing: TranscriberTheme.spacing4) {
            GridRow {
                headerCell("Threshold")
                    .gridColumnAlignment(.leading)
                headerCell("Right")
                headerCell("Wrong")
                headerCell("No name")
                Color.clear
                    .frame(width: 1, height: 1)
                    .gridColumnAlignment(.leading)
            }
            ForEach(rows, id: \.threshold) { row in
                calibrationRow(row)
            }
        }
    }

    private func calibrationRow(_ row: SpeakerThresholdCalibration.Row) -> some View {
        let current = abs(row.threshold - Float(appState.config.speakerAutoNameSimilarity)) <= 0.001
        return GridRow {
            calibrationCell(String(format: "%.2f", row.threshold), current: current)
            calibrationCell(percent(row.rightRate), current: current)
            calibrationCell(percent(row.wrongRate), current: current)
            calibrationCell(percent(row.unnamedRate), current: current)
            // A current row also carries a word, so the state does not rely on hue alone.
            Text(current ? "Current" : "")
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.accentText)
                .accessibilityHidden(!current)
        }
    }

    private func headerCell(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textSecondary)
    }

    private func calibrationCell(_ text: String, current: Bool) -> some View {
        Text(text)
            .font(TranscriberTheme.callout())
            .foregroundStyle(current ? TranscriberTheme.accentText : TranscriberTheme.textPrimary)
            .monospacedDigit()
    }

    private func percent(_ rate: Double) -> String {
        "\(Int((rate * 100).rounded())) %"
    }
}

// MARK: - 11. PAGE PIECES

/// The two sheets the People panel opens.
enum PeopleSheet: String, Identifiable {
    case settings, review
    var id: String { rawValue }
}

/// Presents one People sheet at a time. Asking for another sheet while one is up closes the
/// first and presents the second only after the dismissal finished, because swapping the item
/// of a presented sheet in place is not reliable.
struct PeopleSheetFlow: Equatable {
    var presented: PeopleSheet?
    private(set) var pending: PeopleSheet?

    mutating func open(_ sheet: PeopleSheet) {
        guard presented != sheet else { return }
        if presented == nil {
            presented = sheet
        } else {
            pending = sheet
            presented = nil
        }
    }

    mutating func close() {
        pending = nil
        presented = nil
    }

    /// Called once the sheet has gone; presents the one that was waiting.
    mutating func didDismiss() {
        guard presented == nil, let next = pending else { return }
        pending = nil
        presented = next
    }
}

/// The review sheet: as high as its content between a least and a largest height. A list inside it
/// that is longer scrolls, because it is offered the largest height and no more.
struct PeopleReviewSheetLayout: Layout {
    /// The height of the approved Review board, in points at 100 percent.
    static let minimumHeight: CGFloat = 156
    /// What a window smaller than the sheet still gives it, in points.
    static let leastRoom = CGSize(width: 480, height: 420)

    let width: CGFloat
    let minimumHeight: CGFloat
    let maximumHeight: CGFloat

    /// The ideal size, less where the window that presents the sheet is smaller.
    static func largest(ideal: CGSize, presenting: CGSize?) -> CGSize {
        guard let presenting else { return ideal }
        return CGSize(width: min(ideal.width, max(presenting.width, leastRoom.width)),
                      height: min(ideal.height, max(presenting.height, leastRoom.height)))
    }

    static func height(content: CGFloat, minimum: CGFloat, maximum: CGFloat) -> CGFloat {
        max(min(content, maximum), min(minimum, maximum))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let content = subviews.first?.sizeThatFits(ProposedViewSize(width: width, height: nil)).height ?? 0
        return CGSize(width: width, height: Self.height(content: content, minimum: minimumHeight, maximum: maximumHeight))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading,
                              proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

/// The app's spinner after a short wait, so a quick read shows none and nothing blinks.
private struct PeopleLoadingSpinner: View {
    let label: String
    @State private var isShown = false

    var body: some View {
        ProgressView()
            .transcriberSpinner()
            .accessibilityLabel(label)
            .opacity(isShown ? 1 : 0)
            .task {
                try? await Task.sleep(for: .milliseconds(300))
                isShown = true
            }
    }
}

/// The card every People section sits in, the same recipe as a Settings card.
struct PeopleCard<Content: View>: View {
    var inset: CGFloat = TranscriberTheme.spacing16
    @ViewBuilder let content: Content

    var body: some View {
        TranscriberCard(style: .inset, inset: inset) {
            VStack(alignment: .leading, spacing: 0) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// A compact page action. The fixed width lines the actions of a card up on one edge.
struct PeopleActionLabel: View {
    static var width: CGFloat { rem(128) }
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(TranscriberTheme.captionMedium())
            .lineLimit(1)
            .padding(.horizontal, TranscriberTheme.spacing12)
            .frame(minWidth: Self.width, minHeight: TranscriberTheme.controlHeight)
    }
}

/// Initials in a neutral circle, so a long list has a shape to scan by.
struct PeopleMonogram: View {
    static var size: CGFloat { rem(32) }
    /// The person page header pairs the circle with a section title, so it uses the larger size.
    static var headerSize: CGFloat { rem(48) }
    let name: String
    var size: CGFloat = Self.size

    var body: some View {
        Text(initials)
            .font(size > Self.size ? TranscriberTheme.headline() : TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textSecondary)
            // Two wide letters shrink a little rather than end in dots.
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: size, height: size)
            .background(TranscriberTheme.surfacePrimary, in: Circle())
            .overlay { Circle().strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1) }
            .accessibilityHidden(true)
    }

    /// The first letter of the first two words; a name that is only an address or a number
    /// gives its first letter or digit.
    private var initials: String {
        let words = name.split(whereSeparator: { $0.isWhitespace })
        let letters = words.prefix(2).compactMap { word in word.first(where: { $0.isLetter || $0.isNumber }) }
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }
}

/// An error line with an icon, so the state does not rest on its color.
struct PeopleErrorLine: View {
    let message: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state)
                .accessibilityHidden(true)
            Text(message)
                .font(TranscriberTheme.captionMedium())
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(TranscriberTheme.destructiveText)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("People", traits: .fixedLayout(width: 1225, height: 800)) {
    let library = SampleLibrary.preview()
    return PeopleView(appState: library.controller.appState, controller: library.controller)
}
#endif

// MARK: - PEOPLE VIEW METRICS
/// Where the approved People board stands its empty group, as a share of the free height.
private enum PeopleViewMetrics {
    /// The room the search glyph takes before its field.
    static var searchGlyphRoom: CGFloat { rem(26) }
    static var panelMargins: CGFloat { rem(12) }
    /// The narrowest search row that holds both chips with their words and a field of 120.
    static let searchChipsMinimumWidth: CGFloat = 400
    static let emptyCentre: CGFloat = 0.34
}
