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
    static let detail = "Name speakers in a meeting to add them here."
    static let unnamedMeetingTitle = "Review unnamed speakers"
    static let voiceSampleNote = "Naming a speaker keeps a voice sample on this Mac to recognize them later."
    static let privacyDetail = "Voice samples stay on this Mac"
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
    @State private var model: PeopleViewModel
    @State private var presentationCatalog = SettingsPresentationCatalog()
    @State private var list = ActivityListModel()
    @State private var search = ""
    @State private var scope: PeopleScope = .everyone
    @State private var sort = PeopleSort.load()
    @FocusState private var searchFocused: Bool
    @FocusState private var cellFocus: PeopleCell?
    /// The name or email being edited, from its first key to Return, Escape or leaving the cell.
    @State private var edit: TranscriberInlineEdit<PeopleCell>?
    /// The correction shown under an email that is not shaped like one, keyed by the person.
    @State private var emailError: (personID: String, message: String)?
    /// How many meetings each folded person shows, raised by the show-more action.
    @State private var foldedLimits: [String: Int] = [:]
    @State private var hoveredRow: String?
    /// The people whose meetings are folded out under their row.
    @State private var expanded: Set<String> = []
    @State private var player = SpeakerSamplePlayer()
    @State private var sheets = PeopleSheetFlow()
    @State private var reviewPhase: SpeakerBackfillReviewModel.Phase = .idle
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
    private var activeCell: PeopleCell? { cellFocus ?? edit?.cell }

    var body: some View {
        let state = listState
        return dialogs(focusBehaviors(listBehaviors(content(state), state: state)))
            .environment(\.transcriberSettingDefinitions, presentationCatalog.definitions(for: controller))
            .task {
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
            .task { await model.followNameChanges() }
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
            if isEmptyCollection {
                emptyPeopleHeader
            } else {
                searchRow
                    .onGeometryChange(for: Bool.self) { $0.size.width < rem(DashboardWindowLayout.minimumContentWidth) }
                        action: { compactLayout = $0 }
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
                        onRun: { list.run($0) },
                        onDismiss: { list.panel.close() }
                    )
                }
            }
            .transcriberKeyMonitor(isActive: sheets.presented == nil, editorShortcuts: [PeopleShortcuts.ask],
                              fieldTakesSpace: bareKeys, takesSideArrows: bareKeys) { command, focus in
                if case .shortcut(let shortcut) = command, shortcut == PeopleShortcuts.ask { list.panel.close(); controller.showMeetingChatWindow(); return true }
                if !list.panel.isOpen && !chrome.chatPanelOpen && !TranscriberContextMenuCoordinator.isAnyOpen {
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
                return list.handle(command, focus: focus, order: state.order, root: state.root, chrome: chrome, query: $search) { _ in
                    runPrimary(state.item) }
            }
            .onChange(of: state.order) { previous, current in
                list.selection = TranscriberListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
            }
            .onChange(of: barContent(count: state.order.count, item: state.item), initial: true) { _, content in
                chrome.bar = content
            }
            .onChange(of: chrome.primaryRequest) { _, _ in
                if activeCell != nil { commitCell() } else { runPrimary(state.item) }
            }
            .onChange(of: chrome.hintRequest) { _, _ in play(state.item) }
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
                if let initialSelection { list.selection = initialSelection }
                applyInitialState()
                switch openPanelOnAppear {
                case .actions: list.togglePanel(chrome: chrome)
                case .chat: chrome.toggleChatPanel()
                case .none: break
                }
            }
            .onDisappear {
                if let edit { commit(edit) }
                chrome.chatPanelOpen = false
                list.panel.close()
                player.stop()
            }
    }

    /// The fold and the edit a screenshot of the page opens with, so the reference renders show
    /// both without a key press. The app itself opens with neither.
    private func applyInitialState() {
        if let initialExpanded {
            expanded = [initialExpanded]
            Task { await model.loadFoldedMeetings(personID: initialExpanded) }
        }
        if let initialEdit {
            edit = TranscriberInlineEdit(cell: PeopleCell(row: initialEdit.personID, column: initialEdit.column),
                                    original: initialEdit.original, text: initialEdit.text)
            if let error = initialEdit.error { emailError = (initialEdit.personID, error) }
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

    /// The page header an empty People collection carries in place of the search field and its
    /// scope and sort chips: nothing is filtered or sorted before a first person exists.
    private var emptyPeopleHeader: some View {
        TranscriberPaneHeader(title: "People",
                         fixedHeight: TranscriberPaneHeaderMetrics.pageHeight,
                         horizontalInset: TranscriberPaneHeaderMetrics.pageInset,
                         showsBottomHairline: true,
                         leading: {
                             TranscriberStoredIcon(symbol: DashboardTab.people.sidebarIcon, size: TranscriberTheme.glyphLarge)
                                 .foregroundStyle(TranscriberTheme.textPrimary)
                         },
                         accessory: { EmptyView() })
    }

    private var searchRow: some View {
        TranscriberSearchBar(compactLayout ? "Search" : "Search people or emails…", text: $search, isFocused: $searchFocused,
                        accessibilityLabel: "Search people", accessibilityIdentifier: "people.search") {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberMenuTrigger(itemID: "people.scope", title: "People scope",
                                  sections: [TranscriberActionSection(id: "people-scope", actions: PeopleScope.allCases.map { option in
                                      TranscriberAction(id: "people-scope-\(option.rawValue)", title: option.label, symbol: "person.2",
                                                   mark: scope == option ? .on : .off) { scope = option }
                                  }, kind: .radio)],
                                  keepsSectionTitles: true,
                                  help: "Show everyone, named voices or unnamed voices", variant: .list) {
                    TranscriberScopeChipLabel(title: scope.label)
                        .transcriberScopeChip()
                }
                TranscriberTableSortChip(columns: PeopleTable.columns, activeKey: sort.key,
                                    ascending: sort.ascending, compact: compactLayout) { key, ascending in
                    sort = PeopleSort(key: key, ascending: ascending)
                }
            }
        }
    }

    @ViewBuilder
    private func tableColumn(_ state: ListState) -> some View {
        // A read that failed has no people to show, so the column carries the failure instead of
        // an empty state that would read as a real answer.
        if !model.hasLoaded && model.loadFailed {
            PeopleErrorLine(message: model.errorMessage ?? "Voices could not be loaded.")
                .padding(TranscriberTheme.spacing16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else if !model.hasLoaded {
            ProgressView()
                .controlSize(TranscriberTheme.controlSize(.small))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if model.people.isEmpty && model.unnamedVoices.isEmpty {
            ScrollView { emptyVoices.padding(.horizontal, TranscriberTheme.spacing24) }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            table(state)
        }
    }

    private var noMatch: some View {
        VStack(spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphDisplay, weight: .display)
                .foregroundStyle(TranscriberTheme.textTertiary)
            Text("No matching people")
                .font(TranscriberTheme.title3())
                .foregroundStyle(TranscriberTheme.textSecondary)
            Text(scope == .everyone ? "Try another search" : "Try another search or show everyone")
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, PeopleViewMetrics.noMatchTopInset)
    }

    private func table(_ state: ListState) -> some View {
        GeometryReader { proxy in
            let rows = state.sections.flatMap(\.items)
            let layout = TranscriberInlineTableLayout.layout(
                PeopleTable.columns,
                tableWidth: PeopleTable.tableWidth(scrollWidth: proxy.size.width, margins: rem(12)),
                scale: rem(1),
                measuredWidths: PeopleTable.measuredWidths(for: rows))
            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        TranscriberTableHeader(layout: layout, activeKey: sort.key, ascending: sort.ascending) { key in
                            guard let column = PeopleTable.columns.first(where: { $0.key == key }) else { return }
                            let next = TranscriberInlineTableLayout.headerClick(column, activeKey: sort.key, ascending: sort.ascending)
                            sort = PeopleSort(key: next.key, ascending: next.ascending)
                        }
                        if state.sections.isEmpty {
                            noMatch
                        }
                        ForEach(state.sections) { section in
                            TranscriberTableGroupHeader(title: PeopleTable.groupTitle(section), count: section.items.count,
                                                   needsAction: section.id == "unnamed",
                                                   note: section.id == "unnamed" ? "Play a sample to identify the speaker" : nil)
                            ForEach(section.items) { item in
                                tableRow(item, selected: state.selection == item.id, layout: layout)
                                    .id(item.id)
                                if case .person(let person) = item, let error = emailError, error.personID == person.personID {
                                    emailErrorLine(error.message, layout: layout)
                                }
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
                    .padding(.top, TranscriberTheme.spacing4)
                    .padding(.bottom, TranscriberTheme.spacing12)
                }
                .onChange(of: list.scrollTarget) { _, target in
                    guard let target else { return }
                    scroller.scrollTo(target)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                    isEditing: edit?.cell == PeopleCell(row: person.personID, column: .name),
                    name: cellText(of: person, column: .name),
                    isEditingEmail: edit?.cell == PeopleCell(row: person.personID, column: .email),
                    email: cellText(of: person, column: .email),
                    searchTerms: TranscriberSearchHighlightLogic.terms(in: search),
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
            ProgressView()
                .controlSize(TranscriberTheme.controlSize(.small))
                .padding(.leading, PeopleTableRow.childIndent + rem(16))
                .frame(maxWidth: .infinity, minHeight: rem(TranscriberInlineTableMetrics.rowHeight), alignment: .leading)
                .accessibilityLabel("Loading meetings")
        }
    }

    /// Folds out the next meetings of a person in place, reading them from the store.
    private func showMoreMeetings(_ person: PersonWithVoice, current: Int) {
        let next = PeopleTable.nextFoldedLimit(current: current)
        foldedLimits[person.personID] = next
        Task { await model.loadFoldedMeetings(personID: person.personID, limit: next) }
    }

    /// The correction under an email that is not shaped like one, under the Email column with a
    /// warning glyph, so the state never rests on colour alone.
    private func emailErrorLine(_ message: String, layout: TranscriberTableColumnLayout<PeopleSortKey>) -> some View {
        let leading = layout.columns.prefix { $0.key != .email }
            .reduce(CGFloat(0)) { $0 + (layout.width($1.key) ?? 0) + rem(TranscriberInlineTableMetrics.columnGap) }
        return HStack(spacing: TranscriberTheme.spacing4) {
            TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state)
                .accessibilityHidden(true)
            Text(message)
                .font(TranscriberTheme.caption())
                .lineLimit(1)
        }
        .foregroundStyle(TranscriberTheme.destructiveText)
        .padding(.leading, rem(TranscriberInlineTableMetrics.horizontalInset + TranscriberInlineTableMetrics.cellInset) + leading)
        .padding(.bottom, TranscriberTheme.spacing6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Email error: \(message)")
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
                if let edit, edit.cell == cell { return edit.text }
                return storedText(of: person, column: column)
            },
            set: { value in
                if edit?.cell != cell {
                    if let open = edit { commit(open) }
                    edit = TranscriberInlineEdit(cell: cell, original: storedText(of: person, column: column))
                }
                if emailError?.personID == person.personID, column == .email { emailError = nil }
                edit?.text = value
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
        DispatchQueue.main.async { cellFocus = cell }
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

    /// Runs whenever the keyboard moves between names, or out of the table: the name it left
    /// saves and the name it entered opens an edit from its stored value.
    private func focusMoved(from previous: PeopleCell?, to current: PeopleCell?) {
        if let open = edit, open.cell != current, !commit(open) {
            // Leaving a malformed email keeps the stored address and says why it was not saved.
            edit = nil
            emailError = nil
            list.showToast("Email not saved. \(MeetingPersonEmail.formatMessage)")
        }
        if let current {
            list.selection = PeopleListLogic.personItemID(current.row)
            if edit?.cell != current, let person = model.people.first(where: { $0.personID == current.row }) {
                edit = TranscriberInlineEdit(cell: current, original: storedText(of: person, column: current.column))
            }
        }
    }

    /// Saves one cell through the store. A name refuses empty text, a name someone else has and a
    /// name Contacts owns. An email clears when emptied and refuses text not shaped like an
    /// address, leaving the correction under the cell. Each says why.
    @discardableResult
    private func commit(_ open: TranscriberInlineEdit<PeopleCell>) -> Bool {
        if open.cell.column == .email { return commitEmail(open) }
        edit = nil
        switch open.commit(allowsEmpty: false) {
        case .unchanged:
            break
        case .refuse:
            list.showToast("A name can't be empty")
        case .save(let value):
            Task {
                let failure = await model.rename(personID: open.cell.row, to: value)
                list.showToast(failure ?? "Renamed to \(value)")
            }
        }
        return true
    }

    /// Saves a typed email. A malformed address keeps its text and the keyboard, and the
    /// correction shows under the cell until the text changes. Returns false while it stays open.
    private func commitEmail(_ open: TranscriberInlineEdit<PeopleCell>) -> Bool {
        switch PeopleTable.emailCommit(text: open.text, original: open.original) {
        case .unchanged:
            edit = nil
            emailError = nil
            return true
        case .invalid(let message):
            emailError = (open.cell.row, message)
            AccessibilityNotification.Announcement(message).post()
            return false
        case .clear, .save:
            edit = nil
            emailError = nil
            let value = open.text.trimmingCharacters(in: .whitespacesAndNewlines)
            Task {
                let failure = await model.setEmail(personID: open.cell.row, to: value)
                list.showToast(failure ?? (value.isEmpty ? "Email cleared" : "Email set to \(value.lowercased())"))
            }
            return true
        }
    }

    /// Return in a name: it saves and the keyboard stays on the same person's row instead of
    /// dropping back to the search field.
    private func commitCell() {
        guard let cell = activeCell ?? edit?.cell else {
            cellFocus = nil
            return
        }
        if let open = edit, !commit(open) { return }
        list.selection = PeopleListLogic.personItemID(cell.row)
        cellFocus = nil
        searchFocused = false
    }

    /// Escape in a name: typed text goes back first, a second Escape leaves the name with the
    /// keyboard still on the same person.
    private func escapeCell() {
        guard let cell = activeCell else { return }
        if let open = edit, open.cell == cell, open.escape == .revert {
            edit = open.reverted()
            return
        }
        edit = nil
        if emailError?.personID == cell.row { emailError = nil }
        cellFocus = nil
        list.selection = PeopleListLogic.personItemID(cell.row)
        searchFocused = false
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
            cellFocus = next
            list.scrollTarget = PeopleListLogic.personItemID(next.row)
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
        case .missingRecording: return "The recording of this meeting is not kept, so this sample cannot play."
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

    /// Return: a person's name takes the caret, and an unnamed voice opens its meeting, where its
    /// speaker label is named.
    private func runPrimary(_ item: PeopleListItem?) {
        switch item {
        case .person(let person):
            beginRename(person)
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
                             subtitle: PeopleTable.renameSubtitle) {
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
                TranscriberAction(id: "merge", title: "Merge with…", symbol: "person.2", shortcut: PeopleShortcuts.merge,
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
            if !meetings.isEmpty {
                actions.append(TranscriberAction(id: "meetings", title: "Open a meeting…", symbol: "doc.text",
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
                                                             title: "\(sample.meetingTitle), \(PeopleListLogic.dayMonth(sample.createdAt))",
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
            return actions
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

    private func barContent(count: Int, item: PeopleListItem?) -> MeetingsActionBarContent {
        let editing = activeCell != nil
        let plays: Bool = switch item {
        case .person(let person): person.sampleCount > 0
        case .voice: true
        case nil: false
        }
        let hint = PeopleTable.playbackHint(available: plays, playing: isPlaying(item), query: search, editing: editing)
        if isEmptyCollection {
            return MeetingsActionBarContent(title: "People",
                                            detail: PeopleEmptyStateLogic.privacyDetail,
                                            toast: list.toast)
        }
        let editingName: String = {
            if let cell = activeCell, let person = model.people.first(where: { $0.personID == cell.row }) {
                return person.displayName
            }
            if let edit, let person = model.people.first(where: { $0.personID == edit.cell.row }) {
                return person.displayName
            }
            return ""
        }()
        let detail: String
        if editing, (activeCell ?? edit?.cell)?.column == .email {
            detail = PeopleListLogic.editingEmailContext(name: editingName.isEmpty ? nil : editingName)
        } else if editing {
            detail = PeopleListLogic.editingContext(name: editingName.isEmpty ? nil : editingName)
        } else {
            detail = PeopleListLogic.compactBarDetail(people: model.people.count, unnamed: model.unnamedVoices.count)
        }
        return MeetingsActionBarContent(title: "People",
                                        detail: detail,
                                        toast: list.toast,
                                        hintLabel: hint,
                                        hintShortcut: hint == nil ? nil : PeopleShortcuts.play,
                                        primaryLabel: editing ? "Save" : PeopleListLogic.primaryLabel(for: item),
                                        primaryEscapeHint: editing)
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

    private var emptyVoices: some View {
        let voiceMemory = appState.config.speakerVoiceMemoryEnabled
        return VStack(spacing: TranscriberTheme.spacing12) {
            Spacer(minLength: 0)
            TranscriberEmptyState(symbol: "person.wave.2",
                             title: PeopleEmptyStateLogic.emptyStateTitle(voiceMemoryEnabled: voiceMemory),
                             detail: PeopleEmptyStateLogic.emptyStateDetail(voiceMemoryEnabled: voiceMemory)) {
                VStack(spacing: TranscriberTheme.spacing12) {
                    TranscriberCreationActions(
                        isNewMeetingDisabled: appState.isMeetingRecording || appState.isMeetingStarting,
                        onNewMeeting: { controller.startQuickNoteMeeting(folderID: nil) },
                        onImportAudio: { controller.importAudioFile(folderID: nil) }
                    )
                    if let meetingID = PeopleEmptyStateLogic.unnamedSpeakerMeeting(
                        in: appState.meetingRows,
                        speakerNamesByMeeting: model.speakerNamesByMeeting
                    ) {
                        Button {
                            controller.showMeetingDocument(id: meetingID)
                        } label: {
                            Text(PeopleEmptyStateLogic.unnamedMeetingTitle)
                                .font(TranscriberTheme.caption().weight(.semibold))
                                .padding(.horizontal, TranscriberTheme.spacing12)
                                .frame(minHeight: TranscriberTheme.controlHeight)
                        }
                        .buttonStyle(.transcriber(.secondary))
                        .accessibilityHint("Opens a meeting whose speakers still need names")
                    }
                    if voiceMemory {
                        Text(PeopleEmptyStateLogic.voiceSampleNote)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .help(PeopleEmptyStateLogic.commandHelp)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                        .controlSize(TranscriberTheme.controlSize(.small))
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
        VStack(spacing: 0) {
            SpeakerBackfillReviewView(
                controller: controller,
                onCancel: { sheets.close() },
                onPhaseChange: { reviewPhase = $0 }
            )
            .frame(maxWidth: .infinity, alignment: .leading)
            // The idle state owns its own Cancel and Start review footer. The host adds Done only
            // once a finished report needs a clear way out.
            if SpeakerBackfillReviewCopy.showsHostDone(reviewPhase) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Spacer(minLength: 0)
                    Button { sheets.close() } label: { PeopleActionLabel("Done") }
                        .buttonStyle(.transcriber(.primary))
                        .keyboardShortcut(.defaultAction)
                }
                .padding(TranscriberTheme.spacing16)
            }
        }
        // The sheet grows with the zoom but stays inside the screen, so the top zoom steps
        // never push it past a laptop display. At 100% and below it keeps its base size.
        .frame(minWidth: reviewSheetMinimum.width, idealWidth: reviewSheetIdeal.width,
               minHeight: reviewSheetMinimum.height, idealHeight: reviewSheetIdeal.height)
        .background(TranscriberTheme.backgroundBase)
        .onAppear { reviewPhase = .idle }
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

    private var emptyVoicesNote: String {
        guard appState.config.speakerVoiceMemoryEnabled else {
            return "Turn on Remember voices in Settings, under Meetings, to keep voice samples. Press Command-K and choose Voice settings and calibration to go there."
        }
        return "Use Who is this on a speaker label in a meeting, and voice memory keeps a sample to recognize that person later."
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
            .frame(minWidth: Self.width, minHeight: rem(28))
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
/// The no-match top inset beside the shared theme spacing roles. The theme applies the window
/// zoom when it reads a length.
private enum PeopleViewMetrics {
    static var noMatchTopInset: CGFloat { rem(64) }
}
