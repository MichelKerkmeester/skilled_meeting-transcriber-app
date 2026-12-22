// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore
import UniformTypeIdentifiers

// MARK: - 2. DICTIONARY ROW METRICS
private enum DictionaryRowMetrics {
    /// Allow the count, key caps and all direct actions to fit before expanding each bar.
    static let compactBarWidth: CGFloat = 420
    static let fullBulkBarWidth: CGFloat = 620
    static var tagPlusSize: CGFloat { rem(18) }
    /// The Tags count panel offset below the search row and from the trailing edge.
    static var tagsPanelTopInset: CGFloat { rem(120) }
}

// MARK: - 2b. SUGGESTIONS AND EMPTY COPY
/// The Suggestions row explains near its label what turning suggestions on does, and hands
/// VoiceOver the label, the switch value and the hint together as one control.
enum DictionarySuggestionCopy {
    static let label = "Dictionary suggestions"
    static let description = "Fix words that dictation gets wrong as you type."
    static let hint = "Briefly reads focused app text after dictation to detect corrections."

    static func accessibilityValue(isOn: Bool) -> String {
        isOn ? "On" : "Off"
    }
}

/// The empty Dictionary page copy its controls draw.
enum DictionaryEmptyCopy {
    static let title = "No custom words yet"
    static let detail = "Add names, brands and terms that transcription gets wrong."
    static let addTitle = "Add word"
    static let importTitle = "Import dictionary…"
}

// MARK: - 3. DICTIONARY VIEW
/// The dictionary as an editable table, Finder's list view for words: the plain search bar with
/// a filter chip and a sort chip, a compact Suggestions section, column headers that sort, a new
/// word row pinned on top and one 36 point row per word whose every field shows and changes where
/// it sits. A click or Tab puts the caret in a cell, Return or leaving the cell saves it and
/// Escape reverts it. Command-K lists everything a word can do, and Command or Shift clicks mark
/// several words for the bulk bar.
struct DictionaryView: View {
    let appState: AppState
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?

    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.transcriberPresetSearch) private var presetSearch
    @ObservedObject private var browser = DictionaryBrowserState.shared
    @State private var selection: UUID?
    @State private var marked: Set<UUID> = []
    @State private var anchor: UUID?
    @State private var scrollTarget: UUID?
    @State private var panel = TranscriberActionPanelState()
    /// The text of the one stored cell being edited.
    @State private var edit: TranscriberInlineEdit<DictionaryCell>?
    /// The fields of the new word row.
    @State private var newDraft = DictionaryEditDraft()
    /// Shows the new word row on an empty dictionary, after Add word.
    @State private var isAdding = false
    @State private var hoveredRow: UUID?
    @State private var thresholdTarget: UUID?
    @State private var toast: String?
    @State private var toastGeneration = 0
    @State private var tagEditorTarget: UUID?
    @State private var isAddingTagToMarked = false
    @State private var bulkTagAnchor = TranscriberMenuAnchorModel()
    @State private var deleteTargets: Set<UUID> = []
    @State private var isShowingAccessibilityPrompt = false
    @State private var suggestionLimit = DictionaryListLogic.suggestionPageSize
    /// The copy a Duplicate just made and the word it copies. Leaving the copy unchanged removes
    /// it again, so a cancelled duplicate never leaves a twin behind.
    @State private var duplicateID: UUID?
    @State private var duplicateSourceID: UUID?
    /// The word whose keyboard-accessible tags panel is open, from its count trigger or Actions.
    @State private var tagsPanelWordID: UUID?
    /// Explains an active filter that hides the word just added, with a way to clear it.
    @State private var addFilterNotice: String?
    @FocusState private var cellFocus: DictionaryCell?
    @FocusState private var searchFocused: Bool
    /// The empty page's own control that takes focus back when a cancelled file panel returns.
    @FocusState private var emptyActionFocused: DictionaryEmptyAction?

    private enum DictionaryEmptyAction: Hashable {
        case add
        case importFile
    }

    /// Everything the keyboard, the panel, the rows and the bar read from one render.
    private struct ListState {
        let words: [CustomWord]
        let shown: [CustomWord]
        let order: [UUID]
        let selection: UUID?
        let item: CustomWord?
        let marked: Set<UUID>
        let tagCounts: [DictionaryTagCount]
        let root: [TranscriberActionSection]
    }

    private var listState: ListState {
        let words = appState.config.customWords
        let shown = DictionaryBrowser.visible(words, query: browser.query)
        let order = shown.map(\.id)
        let current = selection.flatMap { order.contains($0) ? $0 : nil } ?? order.first
        let item = current.flatMap { id in shown.first { $0.id == id } }
        let chosen = DictionaryBrowser.effectiveSelection(marked, visible: shown)
        return ListState(words: words, shown: shown, order: order, selection: current, item: item, marked: chosen,
                         tagCounts: DictionaryBrowser.tagCounts(in: words),
                         root: actionSections(item: item, marked: chosen, words: words, shown: order))
    }

    /// The cell holding the keyboard, or the one an edit was opened on before its field focused.
    private var activeCell: DictionaryCell? { cellFocus ?? edit?.cell }

    private var showsNewRow: Bool { !appState.config.customWords.isEmpty || isAdding }

    var body: some View {
        let state = listState
        return dialogs(behaviors(content(state), state: state), state: state)
    }

    private func content(_ state: ListState) -> some View {
        GeometryReader { proxy in
            page(state, width: proxy.size.width)
        }
    }

    private func page(_ state: ListState, width: CGFloat) -> some View {
        let compact = width < rem(DictionaryRowMetrics.compactBarWidth)
        let bar = VStack(spacing: 0) {
            // The action bar is the page's first row, joined to the search row under it.
            if !state.marked.isEmpty {
                bulkBar(state, compact: width < rem(DictionaryRowMetrics.fullBulkBarWidth))
            } else {
                TranscriberActionBar(
                    title: "Dictionary",
                    detail: barDetail(state),
                    toast: toast,
                    secondaryLabel: activeCell == nil ? "Add word" : nil,
                    secondaryShortcut: activeCell == nil ? DictionaryShortcuts.add : nil,
                    onSecondary: startAdding,
                    primaryLabel: activeCell != nil ? "Save" : (state.item == nil ? nil : "Edit word"),
                    onPrimary: {
                        if activeCell != nil {
                            commitCell(state)
                        } else if let item = state.item {
                            focusCell(DictionaryCell(row: item.id, column: .word))
                        }
                    },
                    primaryEscapeHint: activeCell != nil,
                    dropsSecondaryWhenTight: true,
                    onActions: togglePanel
                )
            }
            searchRow(state, compact: compact)
            listArea(state)
                .overlay(alignment: .bottomTrailing) {
                    if panel.isOpen { panelOverlay(state.root) }
                }
                .overlay(alignment: .topTrailing) {
                    if let id = tagsPanelWordID, let word = state.words.first(where: { $0.id == id }) {
                        DictionaryTagsPanelOverlay(
                            word: word,
                            allTags: state.tagCounts.map(\.tag),
                            onToggle: { tag in
                                if word.tags.contains(tag) {
                                    controller.removeTag(tag, fromCustomWords: [word.id])
                                } else {
                                    controller.addTag(tag, toCustomWords: [word.id])
                                }
                            },
                            onAddTag: {
                                tagsPanelWordID = nil
                                selection = word.id
                                tagEditorTarget = word.id
                            },
                            onDismiss: { tagsPanelWordID = nil }
                        )
                        .padding(.top, DictionaryRowMetrics.tagsPanelTopInset)
                        .padding(.trailing, TranscriberTheme.spacing24)
                    }
                }
        }
        .background(TranscriberTheme.backgroundBase)
        return bar
    }

    private func behaviors(_ view: some View, state: ListState) -> some View {
        view
            .transcriberKeyMonitor(isActive: deleteTargets.isEmpty && !isShowingAccessibilityPrompt
                              && tagEditorTarget == nil && !isAddingTagToMarked && thresholdTarget == nil) { command, _ in
                handle(command, state: state)
            }
            .background(
                DictionarySelectAllMonitor(isActive: deleteTargets.isEmpty && !isShowingAccessibilityPrompt
                                           && tagEditorTarget == nil && !isAddingTagToMarked) { focus, fieldIsEmpty in
                    // With the panel open its query field holds the keyboard, so an empty query
                    // lets Command-A mark the words as the panel's key cap says.
                    guard DictionaryListLogic.selectAllApplies(focus: focus, fieldIsEmpty: fieldIsEmpty,
                                                               isEditing: cellFocus != nil),
                          !state.order.isEmpty else { return false }
                    selectAllShown(state)
                    panel.close()
                    return true
                }
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
            )
            .onChange(of: state.order) { previous, current in
                selection = TranscriberListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
            }
            .onChange(of: browser.query.sort) { _, sort in
                AccessibilityNotification.Announcement("Sorted by \(sort.title)").post()
            }
            .onChange(of: browser.query.search) { _, _ in selection = nil }
            .onChange(of: cellFocus) { previous, current in focusMoved(from: previous, to: current) }
            .onChange(of: panel.isOpen) { _, open in
                if !open && cellFocus == nil { searchFocused = true }
            }
            .onChange(of: panel.query) { _, _ in panel.selection = nil }
            .onAppear {
                controller.reconcilePendingDictionaryCorrectionAccessibilityEnable()
                searchFocused = true
                if let presetSearch { browser.query.search = presetSearch }
                applyOpenState(state)
                if openPanelOnAppear == .actions { panel.open() }
            }
            .onDisappear {
                panel.close()
                if let edit { commit(edit) }
            }
    }

    private func applyOpenState(_ state: ListState) {
        switch browser.openState {
        case .none:
            break
        case .editing(let cell, let text):
            guard let word = state.words.first(where: { $0.id == cell.row }) else { return }
            let original = DictionaryTable.text(of: cell.column, in: word)
            edit = TranscriberInlineEdit(cell: cell, original: original, text: text)
            selection = cell.row
            focusCell(cell)
        case .marked(let ids):
            marked = ids
            selection = state.order.first { ids.contains($0) }
            anchor = selection
        case .tagsPanel(let id):
            selection = id
            tagsPanelWordID = id
        }
    }

    // MARK: - 4. SEARCH BAR

    private func searchRow(_ state: ListState, compact: Bool) -> some View {
        let scope = DictionaryListLogic.scopeLabel(browser.query, tagCounts: state.tagCounts)
        return TranscriberSearchBar(DictionaryListLogic.searchPlaceholder(total: state.words.count), text: $browser.query.search,
                        isFocused: $searchFocused, accessibilityLabel: "Search words and replacements",
                        accessibilityIdentifier: "dictionary.search") {
            TranscriberMenuTrigger(itemID: "dictionary.scope", title: "Filter words, \(scope)",
                              sections: scopedSections(state), keepsSectionTitles: true,
                              help: "Filter by replacement, threshold or tag", variant: .list) {
                ViewThatFits(in: .horizontal) {
                    if !compact { TranscriberScopeChipLabel(title: scope).transcriberScopeChip() }
                    TranscriberIcon(.funnelSimple, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .transcriberScopeChip()
                }
            }
            if DictionaryListLogic.hasFilters(browser.query) {
                // One click back to every word, as the chip's own menu needs two.
                Button {
                    browser.query.clearFilters()
                } label: {
                    TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(width: rem(22), height: rem(22))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .help("Clear filters")
                .accessibilityLabel("Clear filters")
            }
            // The full chip where the bar has room for it, the column and an arrow where it has not.
            ViewThatFits(in: .horizontal) {
                if !compact { sortChip(compact: false) }
                sortChip(compact: true)
            }
        }
    }

    private func sortChip(compact: Bool) -> TranscriberTableSortChip<DictionarySortKey> {
        TranscriberTableSortChip(columns: DictionaryTable.columns, activeKey: browser.query.sort.key,
                            ascending: browser.query.sort.ascending, compact: compact) { key, ascending in
            browser.query.sort = DictionarySort(key: key, ascending: ascending)
        }
    }

    /// The filter chip's sections: Show, Tag, Threshold, then Clear filters when a filter is on.
    private func scopedSections(_ state: ListState) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = [
            TranscriberActionSection(id: "dictionary-show", title: "Show", actions: DictionaryReplacementFilter.allCases.map { filter in
                TranscriberAction(id: "show-\(filter.rawValue)", title: filter.title, symbol: "line.3.horizontal.decrease",
                             mark: browser.query.replacement == filter ? .on : .off) {
                    browser.query.replacement = filter
                }
            }, kind: .radio),
        ]
        let shownTag = DictionaryBrowser.displayedTagFilter(browser.query.tag, tagCounts: state.tagCounts)
        var tagRows: [TranscriberAction] = [
            TranscriberAction(id: "tag-all", title: "All tags", symbol: "tag", mark: shownTag == .all ? .on : .off) {
                browser.query.tag = .all
            },
            TranscriberAction(id: "tag-untagged", title: "Untagged", symbol: "tag", mark: shownTag == .untagged ? .on : .off) {
                browser.query.tag = .untagged
            },
        ]
        for entry in state.tagCounts {
            tagRows.append(TranscriberAction(id: "tag-\(entry.tag)", title: "\(entry.tag) (\(entry.count))", symbol: "tag",
                                        mark: shownTag == .tag(entry.tag) ? .on : .off) {
                browser.query.tag = .tag(entry.tag)
            })
        }
        sections.append(TranscriberActionSection(id: "dictionary-tag", title: "Tag", actions: tagRows, kind: .radio))
        sections.append(TranscriberActionSection(id: "dictionary-threshold", title: "Threshold",
                                            actions: DictionaryThresholdFilter.allCases.map { filter in
            TranscriberAction(id: "threshold-\(filter.rawValue)", title: filter.title, symbol: "slider.horizontal.3",
                         mark: browser.query.threshold == filter ? .on : .off) {
                browser.query.threshold = filter
            }
        }, kind: .radio))
        if DictionaryListLogic.hasFilters(browser.query) {
            sections.append(TranscriberActionSection(id: "dictionary-clear", actions: [
                TranscriberAction(id: "clear-filters", title: "Clear filters", symbol: "x") {
                    browser.query.clearFilters()
                },
            ]))
        }
        return sections
    }

    // MARK: - 5. TABLE

    private func listArea(_ state: ListState) -> some View {
        GeometryReader { proxy in
            // The check gutter is reserved in every row and the header, so entering bulk
            // selection never shifts the first two columns.
            let marksWidth = DictionaryTable.selectionGutter
            let layout = TranscriberInlineTableLayout.layout(
                DictionaryTable.columns,
                tableWidth: max(proxy.size.width - rem(12) - marksWidth, 0),
                scale: rem(1),
                measuredWidths: DictionaryTable.measuredWidths(for: state.shown))
            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                        suggestionsSection
                        if let addFilterNotice {
                            HStack(spacing: TranscriberTheme.spacing8) {
                                Text(addFilterNotice)
                                    .font(TranscriberTheme.caption())
                                    .foregroundStyle(TranscriberTheme.textSecondary)
                                Button {
                                    browser.query.clearFilters()
                                    browser.query.search = ""
                                    self.addFilterNotice = nil
                                } label: {
                                    Text("Clear filters")
                                        .font(TranscriberTheme.captionMedium())
                                        .foregroundStyle(TranscriberTheme.accentText)
                                }
                                .buttonStyle(.transcriber(.quiet))
                            }
                            .padding(.horizontal, TranscriberTheme.spacing12)
                            .padding(.vertical, TranscriberTheme.spacing6)
                        }
                        if state.words.isEmpty && !isAdding {
                            emptyState(minHeight: max(proxy.size.height - rem(64), rem(220)))
                        } else {
                            Section {
                                if state.shown.isEmpty && !state.words.isEmpty {
                                    DictionaryFilterEmptyState { browser.query.clearFilters() }
                                }
                                ForEach(state.shown) { word in
                                    wordRow(word, state: state, layout: layout)
                                        .id(word.id)
                                }
                            } header: {
                                VStack(spacing: 0) {
                                    TranscriberTableHeader(layout: layout, leadingInset: marksWidth, activeKey: browser.query.sort.key,
                                                      ascending: browser.query.sort.ascending) { key in
                                        guard let column = DictionaryTable.columns.first(where: { $0.key == key }) else { return }
                                        let next = TranscriberInlineTableLayout.headerClick(column, activeKey: browser.query.sort.key,
                                                                                       ascending: browser.query.sort.ascending)
                                        browser.query.sort = DictionarySort(key: next.key, ascending: next.ascending)
                                    }
                                    if showsNewRow {
                                        newWordRow(layout: layout, marksWidth: marksWidth)
                                            .id(DictionaryTable.newRowID)
                                    }
                                }
                                .background(TranscriberTheme.backgroundBase)
                            }
                        }
                    }
                    .padding(.horizontal, TranscriberTheme.spacing6)
                    .padding(.top, TranscriberTheme.spacing4)
                    .padding(.bottom, TranscriberTheme.spacing12)
                }
                .onChange(of: scrollTarget) { _, target in
                    guard let target else { return }
                    scroller.scrollTo(target)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The empty group centers in the room left under the Suggestions row, so it reads as the
    /// page's answer instead of hanging just below the top controls. Add word is the primary
    /// control and Import is a bordered secondary button with the same focus ring as any button.
    private func emptyState(minHeight: CGFloat) -> some View {
        TranscriberEmptyState(symbol: "character.book.closed", title: DictionaryEmptyCopy.title,
                         detail: DictionaryEmptyCopy.detail) {
            VStack(spacing: TranscriberTheme.spacing12) {
                Button(action: startAdding) {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        Text(DictionaryEmptyCopy.addTitle)
                        TranscriberShortcutHint(shortcut: DictionaryShortcuts.add)
                    }
                    .font(TranscriberTheme.caption().weight(.semibold))
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .frame(height: rem(28))
                }
                .buttonStyle(.transcriber(.primary))
                .focused($emptyActionFocused, equals: .add)
                Button(action: importDictionary) {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        Text(DictionaryEmptyCopy.importTitle)
                        TranscriberShortcutHint(shortcut: DictionaryShortcuts.importFile)
                    }
                    .font(TranscriberTheme.caption())
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .frame(height: rem(28))
                }
                .buttonStyle(.transcriber(.secondary))
                .focused($emptyActionFocused, equals: .importFile)
                .disabled(appState.dictionaryFileOperation != nil)
            }
        }
        .frame(maxWidth: .infinity, minHeight: minHeight)
        .accessibilityIdentifier("dictionary.empty")
    }

    private func newWordRow(layout: TranscriberTableColumnLayout<DictionarySortKey>, marksWidth: CGFloat) -> some View {
        DictionaryNewWordRow(
            layout: layout,
            leadingInset: marksWidth,
            draft: $newDraft,
            focus: $cellFocus,
            onSubmit: addNewWord,
            onTab: { cell, backwards in moveFocus(from: cell, backwards: backwards) }
        )
    }

    @ViewBuilder
    private func wordRow(_ word: CustomWord, state: ListState, layout: TranscriberTableColumnLayout<DictionarySortKey>) -> some View {
        DictionaryTableRow(
            word: word,
            layout: layout,
            isSelected: state.selection == word.id,
            isMarked: state.marked.contains(word.id),
            showsMarks: !state.marked.isEmpty,
            isHovered: hoveredRow == word.id,
            searchTerms: TranscriberSearchHighlightLogic.terms(in: browser.query.search),
            focus: $cellFocus,
            editingCell: edit?.cell.row == word.id ? edit?.cell.column : nil,
            text: { column in cellText(column, of: word) },
            isTagEditorPresented: Binding(
                get: { tagEditorTarget == word.id },
                set: { if !$0 { tagEditorTarget = nil } }
            ),
            isThresholdPresented: Binding(
                get: { thresholdTarget == word.id },
                set: { if !$0 { thresholdTarget = nil } }
            ),
            allTags: state.tagCounts.map(\.tag),
            onHover: { hovering in
                if hovering { hoveredRow = word.id } else if hoveredRow == word.id { hoveredRow = nil }
            },
            onClick: { click(word.id, state: state) },
            onToggleMark: { toggleMark(word.id) },
            onSubmit: { commitCell(listState) },
            onTab: { cell, backwards in moveFocus(from: cell, backwards: backwards) },
            onStepThreshold: { points in
                setThreshold(DictionaryTable.stepped(word.matchingThreshold, by: points), for: word)
            },
            onSetThreshold: { setThreshold($0, for: word) },
            onOpenThreshold: { openThreshold(word.id) },
            onTags: {
                selection = word.id
                tagsPanelWordID = word.id
            },
            onMore: {
                selection = word.id
                if !panel.isOpen { togglePanel() }
            },
            onAddTag: { controller.addTag($0, toCustomWords: [word.id]) },
            onRemoveTag: { controller.removeTag($0, fromCustomWords: [word.id]) }
        )
        .transcriberItemContextMenu(
            itemID: word.id.uuidString,
            title: word.word,
            sections: [TranscriberActionSection(id: "word", title: word.word, actions: itemActions(word))],
            onSelect: { selection = word.id },
            onClose: { if cellFocus == nil { searchFocused = true } }
        )
    }

    /// The text binding of one stored cell: the edit's text while it is the cell being edited,
    /// the stored value otherwise. The first change opens an edit from the stored value.
    private func cellText(_ column: DictionarySortKey, of word: CustomWord) -> Binding<String> {
        let cell = DictionaryCell(row: word.id, column: column)
        return Binding(
            get: {
                if let edit, edit.cell == cell { return edit.text }
                return DictionaryTable.text(of: column, in: word)
            },
            set: { value in
                if edit?.cell != cell {
                    if let open = edit { commit(open) }
                    edit = TranscriberInlineEdit(cell: cell, original: DictionaryTable.text(of: column, in: word))
                }
                edit?.text = value
            }
        )
    }

    // MARK: - 6. SUGGESTIONS

    @ViewBuilder
    private var suggestionsSection: some View {
        let suggestions = appState.config.dictionarySuggestions
        // The section is one quiet line until Transcriber has a correction to offer.
        if !suggestions.isEmpty {
            TranscriberListSectionHeader(title: "Suggestions")
        }
        HStack(spacing: DictionaryViewMetrics.rowSpacing) {
            TranscriberIcon(.listChecks, size: TranscriberTheme.glyphSmall, badge: .check)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(15), height: rem(15))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                Text(DictionarySuggestionCopy.label)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
                Text(DictionarySuggestionCopy.description)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
            }
            .accessibilityHidden(true)
            Spacer(minLength: rem(8))
            Toggle(
                DictionarySuggestionCopy.label,
                isOn: Binding(
                    get: { appState.config.enableDictionaryCorrectionPrompts },
                    set: { handleDictionaryCorrectionPromptsToggle($0) }
                )
            )
            .toggleStyle(.transcriberSwitch)
            .labelsHidden()
            .controlSize(TranscriberTheme.controlSize(.mini))
            .accessibilityLabel(DictionarySuggestionCopy.label)
            .accessibilityValue(DictionarySuggestionCopy.accessibilityValue(
                isOn: appState.config.enableDictionaryCorrectionPrompts))
            .accessibilityHint(DictionarySuggestionCopy.hint)
            .help(DictionarySuggestionCopy.hint)
            .featureTourTarget(.dictionarySuggestions)
        }
        .padding(.horizontal, DictionaryViewMetrics.rowHorizontalInset)
        .frame(maxWidth: .infinity, minHeight: rem(TranscriberListMetrics.rowHeight), alignment: .leading)
        .help(DictionarySuggestionCopy.hint)
        ForEach(Array(suggestions.prefix(suggestionLimit)), id: \.id) { suggestion in
            DictionarySuggestionRow(suggestion: suggestion, controller: controller)
        }
        if suggestions.count > suggestionLimit {
            Button {
                suggestionLimit += DictionaryListLogic.suggestionPageSize
            } label: {
                Text("Show \(min(DictionaryListLogic.suggestionPageSize, suggestions.count - suggestionLimit)) more of \(suggestions.count)")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .padding(.horizontal, DictionaryViewMetrics.rowHorizontalInset)
                    .frame(minHeight: rem(28))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func handleDictionaryCorrectionPromptsToggle(_ enabled: Bool) {
        if controller.setDictionaryCorrectionPromptsFromToggle(enabled) == .needsAccessibilityPermission {
            isShowingAccessibilityPrompt = true
        }
    }

    // MARK: - 7. SELECTION AND EDITING

    private func click(_ id: UUID, state: ListState) {
        let flags = NSEvent.modifierFlags
        let next = DictionaryListLogic.clicked(id, command: flags.contains(.command), shift: flags.contains(.shift),
                                               marked: state.marked, anchor: anchor ?? state.selection, order: state.order)
        marked = next.marked
        anchor = next.anchor
        selection = id
        // A click on a field of this row hands it the keyboard before this runs, and a click on the
        // row's plain parts leaves another row's cell, which then saves as leaving any cell does.
        DispatchQueue.main.async {
            if let current = cellFocus, current.row != id {
                cellFocus = nil
                searchFocused = true
            }
        }
    }

    private func toggleMark(_ id: UUID) {
        if marked.contains(id) { marked.remove(id) } else { marked.insert(id) }
        anchor = id
        selection = id
    }

    private func selectAllShown(_ state: ListState) {
        marked = Set(state.order)
        anchor = state.selection
    }

    /// Puts the keyboard in one cell. The row may only be drawn on the next turn, as the new
    /// word row is after Add word, so focus waits one turn.
    private func focusCell(_ cell: DictionaryCell) {
        panel.close()
        marked = []
        if cell.row != DictionaryTable.newRowID { selection = cell.row }
        scrollTarget = cell.row
        DispatchQueue.main.async { cellFocus = cell }
    }

    /// Runs whenever the keyboard moves between cells, or out of the table: the cell it left
    /// saves, the cell it entered opens an edit from its stored value, and a Duplicate copy left
    /// unchanged goes again.
    private func focusMoved(from previous: DictionaryCell?, to current: DictionaryCell?) {
        if let open = edit, open.cell != current {
            commit(open)
        }
        if let current, current.row != DictionaryTable.newRowID {
            selection = current.row
            if edit?.cell != current, current.column != .threshold,
               let word = appState.config.customWords.first(where: { $0.id == current.row }) {
                edit = TranscriberInlineEdit(cell: current, original: DictionaryTable.text(of: current.column, in: word))
            }
        }
        if let copy = duplicateID, current?.row != copy {
            dropUnchangedDuplicate()
        }
    }

    /// Saves one cell's edit through the controller, or says why it cannot.
    private func commit(_ open: TranscriberInlineEdit<DictionaryCell>) {
        edit = nil
        guard let word = appState.config.customWords.first(where: { $0.id == open.cell.row }) else { return }
        switch open.commit(allowsEmpty: open.cell.column == .replacement) {
        case .unchanged:
            break
        case .refuse:
            showToast("A word can't be empty")
        case .save(let value):
            guard let updated = DictionaryTable.applying(value, to: open.cell.column, of: word) else { return }
            controller.updateCustomWord(updated)
            showToast("Saved \(updated.word)")
        }
    }

    /// Return in a cell: the new word row adds its word, a text cell saves and gives the keyboard
    /// back to the search field, and the Match cell opens its slider.
    private func commitCell(_ state: ListState) {
        guard let cell = activeCell else { return }
        if cell.row == DictionaryTable.newRowID {
            addNewWord()
            return
        }
        if cell.column == .threshold {
            openThreshold(cell.row)
            return
        }
        if let open = edit { commit(open) }
        cellFocus = nil
        searchFocused = true
    }

    /// Escape in a cell: typed text goes back first, a second Escape leaves the cell. On the new
    /// word row the first Escape clears what was typed.
    private func escapeCell() {
        guard let cell = activeCell else { return }
        if cell.row == DictionaryTable.newRowID {
            if !newDraft.word.isEmpty || !newDraft.replacement.isEmpty {
                newDraft = DictionaryEditDraft(threshold: newDraft.threshold)
                return
            }
            if appState.config.customWords.isEmpty { isAdding = false }
            leaveCell()
            return
        }
        if let open = edit, open.cell == cell, open.escape == .revert {
            edit = open.reverted()
            return
        }
        edit = nil
        leaveCell()
    }

    private func leaveCell() {
        cellFocus = nil
        searchFocused = true
        dropUnchangedDuplicate()
    }

    /// Tab and Shift-Tab: the next editable cell of the row, then the next row's first. The new
    /// word row has no Match cell to walk to.
    private func moveFocus(from cell: DictionaryCell, backwards: Bool) -> Bool {
        let rows = (showsNewRow ? [DictionaryTable.newRowID] : []) + listState.order
        var next = TranscriberInlineTableFocus.next(from: cell, rows: rows, columns: DictionaryTable.editableColumns,
                                               backwards: backwards)
        while let candidate = next, candidate.row == DictionaryTable.newRowID, candidate.column == .threshold {
            next = TranscriberInlineTableFocus.next(from: candidate, rows: rows, columns: DictionaryTable.editableColumns,
                                               backwards: backwards)
        }
        guard let next else { return false }
        cellFocus = next
        scrollTarget = next.row
        return true
    }

    private func startAdding() {
        isAdding = true
        focusCell(DictionaryCell(row: DictionaryTable.newRowID, column: .word))
    }

    /// Adds the new word row's word and keeps the row ready for the next one, as a vocabulary
    /// field in a dictation app does, so many spellings go in one after another.
    private func addNewWord() {
        guard newDraft.canSave else {
            showToast("Type a word first")
            return
        }
        guard let word = newDraft.committed(original: nil, now: Date()) else { return }
        controller.addCustomWord(word)
        switch DictionaryBrowser.revealAfterAdd(word: word, query: browser.query,
                                               tagCounts: DictionaryBrowser.tagCounts(in: appState.config.customWords)) {
        case .visible:
            addFilterNotice = nil
            selection = word.id
            scrollTarget = word.id
        case .hidden(let notice):
            addFilterNotice = notice
        }
        showToast("Added \(word.word)")
        newDraft = DictionaryEditDraft(threshold: newDraft.threshold)
        cellFocus = DictionaryCell(row: DictionaryTable.newRowID, column: .word)
    }

    private func openThreshold(_ id: UUID) {
        panel.close()
        selection = id
        thresholdTarget = id
    }

    private func setThreshold(_ value: Double, for word: CustomWord) {
        guard let updated = DictionaryTable.applying(threshold: value, to: word) else { return }
        controller.updateCustomWord(updated)
    }

    private func dropUnchangedDuplicate() {
        guard let copy = duplicateID else { return }
        let words = appState.config.customWords
        if let source = duplicateSourceID,
           let original = words.first(where: { $0.id == source }),
           let twin = words.first(where: { $0.id == copy }),
           twin.word == original.word, twin.replacement == original.replacement,
           twin.matchingThreshold == original.matchingThreshold, twin.tags == original.tags {
            // An unchanged copy is an exact twin of its source, which the dictionary would
            // refuse from the command line, so it goes as it came.
            controller.removeCustomWords(ids: [copy])
        }
        duplicateID = nil
        duplicateSourceID = nil
    }

    private func showToast(_ text: String) {
        toast = text
        toastGeneration &+= 1
        let generation = toastGeneration
        AccessibilityNotification.Announcement(text).post()
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if toastGeneration == generation { toast = nil }
        }
    }

    // MARK: - 8. KEYS AND PANEL

    private func handle(_ command: TranscriberListCommand, state: ListState) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen || TranscriberSearchFieldLogic.isComposing(in: NSApp.keyWindow) {
            return false
        }
        if panel.isOpen { return handlePanel(command, root: state.root) }
        let outcome = DictionaryListLogic.outcome(for: command, cellFocused: cellFocus != nil,
                                                  hasMarked: !state.marked.isEmpty,
                                                  hasQuery: !browser.query.search.isEmpty, hasRows: !state.order.isEmpty)
        switch outcome {
        case .moveUp, .moveDown:
            let next = TranscriberInlineTableFocus.row(after: state.selection, in: state.order, by: outcome == .moveUp ? -1 : 1)
            selection = next
            scrollTarget = next
            return true
        case .edit:
            guard let item = state.item else { return false }
            focusCell(DictionaryCell(row: item.id, column: .word))
            return true
        case .commitCell:
            commitCell(state)
            return true
        case .escapeCell:
            escapeCell()
            return true
        case .clearMarked:
            marked = []
            return true
        case .clearQuery:
            browser.query.search = ""
            return true
        case .toggleActions:
            togglePanel()
            return true
        case .toggleMark:
            guard let current = state.selection else { return false }
            toggleMark(current)
            return true
        case .itemMenu:
            guard let current = state.selection else { return false }
            selection = current
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: current.uuidString)
        case .action(let shortcut):
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: state.root) else { return false }
            run(action)
            return true
        case .ignore:
            return false
        }
    }

    private func handlePanel(_ command: TranscriberListCommand, root: [TranscriberActionSection]) -> Bool {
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
            return true
        case .itemMenu:
            return false
        case .shortcut(let shortcut):
            if shortcut == DictionaryShortcuts.actions {
                panel.close()
                return true
            }
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
            run(action)
            return true
        }
    }

    /// Opens or closes the panel. A cell being edited saves first, so the panel acts on the
    /// stored word.
    private func togglePanel() {
        if panel.isOpen {
            panel.close()
            return
        }
        if let open = edit { commit(open) }
        if cellFocus != nil { cellFocus = nil }
        panel.open()
    }

    private func run(_ action: TranscriberAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    private func panelOverlay(_ root: [TranscriberActionSection]) -> some View {
        ZStack(alignment: TranscriberActionBarPlacement.header.panelAlignment) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: run
            )
            .transcriberActionPanelInset()
        }
    }

    // MARK: - 9. ACTIONS

    private func actionSections(item: CustomWord?, marked: Set<UUID>, words: [CustomWord], shown: [UUID]) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if !marked.isEmpty {
            sections.append(TranscriberActionSection(id: "marked", title: "\(marked.count) selected",
                                                actions: markedActions(marked, cursor: item, shown: shown)))
        } else if let item {
            let actions = itemActions(item)
            sections.append(TranscriberActionSection(id: "word", title: item.word,
                                                actions: actions.filter { $0.role != .destructive }))
            let destructive = actions.filter { $0.role == .destructive }
            if !destructive.isEmpty {
                sections.append(TranscriberActionSection(id: "word-delete", actions: destructive))
            }
        }
        sections.append(contentsOf: screenSections(hasWords: !words.isEmpty, shown: shown, marked: marked))
        return sections
    }

    private func presetActions(current: Double?, apply: @escaping (Double) -> Void) -> [TranscriberActionSection] {
        let selected = current.flatMap(DictionaryThresholdPreset.matches)
        return [TranscriberActionSection(id: "threshold-presets", actions: DictionaryThresholdPreset.allCases.map { preset in
            TranscriberAction(id: "threshold-\(preset.id)", title: preset.title,
                         symbol: "gauge.with.dots.needle.50percent",
                         mark: preset == selected ? .on : .off) {
                apply(preset.value)
                showToast("Threshold set to \(preset.name), \(DictionaryListLogic.percentLabel(preset.value))")
            }
        }, kind: .radio)]
    }

    /// The panel actions of one word, offered again on a right click: one Tags submenu with
    /// checkable existing tags and New tag, and one Match submenu with the shared explanation.
    private func itemActions(_ word: CustomWord) -> [TranscriberAction] {
        var threshold = presetActions(current: word.matchingThreshold) { controller.setThreshold($0, forCustomWords: [word.id]) }
        threshold.append(TranscriberActionSection(id: "threshold-custom", actions: [
            TranscriberAction(id: "threshold-custom", title: "Custom match…", symbol: "slider.horizontal.3") { openThreshold(word.id) },
        ]))
        return [
            TranscriberAction(id: "edit", title: "Edit word", symbol: "pencil") {
                focusCell(DictionaryCell(row: word.id, column: .word))
            },
            TranscriberAction(id: "tags", title: DictionaryListLogic.tagsActionTitle, symbol: "tag",
                         shortcut: DictionaryShortcuts.tags,
                         children: tagPanelSections(for: word),
                         subtitle: DictionaryListLogic.tagsPanelTitle(for: word)) {},
            TranscriberAction(id: "threshold", title: DictionaryListLogic.matchTerm,
                         symbol: "gauge.with.dots.needle.50percent",
                         shortcut: DictionaryShortcuts.threshold, children: threshold,
                         subtitle: DictionaryListLogic.matchTermExplanation) {},
            TranscriberAction(id: "duplicate", title: "Duplicate", symbol: "plus.square.on.square", shortcut: DictionaryShortcuts.duplicate) {
                guard let copyID = controller.duplicateCustomWord(id: word.id) else { return }
                duplicateID = copyID
                duplicateSourceID = word.id
                focusCell(DictionaryCell(row: copyID, column: .word))
            },
            TranscriberAction(id: "select", title: "Select", symbol: "checkmark.circle", shortcut: DictionaryShortcuts.select) {
                toggleMark(word.id)
            },
            TranscriberAction(id: "delete", title: "Delete word…", symbol: "trash", shortcut: DictionaryShortcuts.delete,
                         role: .destructive) {
                deleteTargets = [word.id]
            },
        ]
    }

    /// The Tags submenu page: every existing tag with a check mark, then New tag / the tag
    /// editor, so one entry reaches every tag action.
    private func tagPanelSections(for word: CustomWord) -> [TranscriberActionSection] {
        let rows = DictionaryListLogic.tagsPanelRows(tags: word.tags, allTags: allTagNames())
        let actions = rows.map { row -> TranscriberAction in
            if row.isAdd {
                return TranscriberAction(id: "tags-panel-add", title: row.title, symbol: "plus") {
                    selection = word.id
                    tagEditorTarget = word.id
                }
            }
            return TranscriberAction(id: "tags-panel-\(row.title)", title: row.title, symbol: "tag",
                                mark: row.isOn ? .on : .off) {
                if row.isOn {
                    controller.removeTag(row.title, fromCustomWords: [word.id])
                } else {
                    controller.addTag(row.title, toCustomWords: [word.id])
                }
            }
        }
        return [TranscriberActionSection(id: "tags-panel", actions: actions)]
    }

    private func markedActions(_ ids: Set<UUID>, cursor: CustomWord?, shown: [UUID]) -> [TranscriberAction] {
        var actions: [TranscriberAction] = []
        // The cursor word stays one key from joining or leaving the marks, so the keyboard can
        // build a selection word by word.
        if let cursor {
            let isMarked = ids.contains(cursor.id)
            actions.append(TranscriberAction(id: "marked-toggle", title: isMarked ? "Deselect \(cursor.word)" : "Select \(cursor.word)",
                                        symbol: isMarked ? "circle" : "checkmark.circle", shortcut: DictionaryShortcuts.select) {
                toggleMark(cursor.id)
            })
        }
        if ids.count < shown.count {
            actions.append(selectAllAction(shown))
        }
        return actions + [
            TranscriberAction(id: "marked-threshold", title: DictionaryListLogic.bulkThresholdLabel(count: ids.count),
                         symbol: "gauge.with.dots.needle.50percent",
                         shortcut: DictionaryShortcuts.threshold,
                         children: presetActions(current: nil) { controller.setThreshold($0, forCustomWords: ids) },
                         subtitle: DictionaryListLogic.matchTermExplanation) {},
            TranscriberAction(id: "marked-tag", title: DictionaryListLogic.bulkTagLabel(count: ids.count), symbol: "tag",
                         shortcut: DictionaryShortcuts.tags,
                         children: addTagSections(existing: allTagNames(), excluding: []) { tag in
                             controller.addTag(tag, toCustomWords: ids)
                             showToast("Tagged \(ids.count == 1 ? "1 word" : "\(ids.count) words") \(tag)")
                         } onNew: { isAddingTagToMarked = true }),
            TranscriberAction(id: "marked-delete", title: DictionaryListLogic.bulkDeleteLabel(count: ids.count) + "…",
                         symbol: "trash", shortcut: DictionaryShortcuts.delete, role: .destructive) {
                deleteTargets = ids
            },
            TranscriberAction(id: "marked-clear", title: "Clear selection", symbol: "xmark.circle") { marked = [] },
        ]
    }

    private func allTagNames() -> [String] {
        DictionaryBrowser.tagCounts(in: appState.config.customWords).map(\.tag)
    }

    /// The tag pages of the panel: every existing tag a word does not carry, then a new one.
    private func addTagSections(existing: [String], excluding carried: [String], apply: @escaping (String) -> Void,
                                onNew: @escaping () -> Void) -> [TranscriberActionSection] {
        let taken = Set(carried.map { $0.lowercased() })
        let choices = existing.filter { !taken.contains($0.lowercased()) }.map { tag in
            TranscriberAction(id: DictionaryActionIDs.addTag(tag), title: tag, symbol: "tag") { apply(tag) }
        }
        return (choices.isEmpty ? [] : [TranscriberActionSection(id: "add-tag-existing", actions: choices)]) + [
            TranscriberActionSection(id: "add-tag-create-section", actions: [
                TranscriberAction(id: DictionaryActionIDs.newTag, title: "New tag…", symbol: "plus", perform: onNew),
            ]),
        ]
    }

    /// The scope chip's choices again, as panel pages, so filters and sort stay one key away:
    /// Show, Tag, Threshold, Sort, in that order.
    private func filterActions(tagCounts: [DictionaryTagCount]) -> [TranscriberAction] {
        func option(_ id: String, _ title: String, on: Bool, set: @escaping () -> Void) -> TranscriberAction {
            TranscriberAction(id: id, title: title, symbol: "circle", mark: on ? .on : .off, perform: set)
        }
        let shownTag = DictionaryBrowser.displayedTagFilter(browser.query.tag, tagCounts: tagCounts)
        var tags = [
            option(DictionaryActionIDs.tagFilterAll, "All tags", on: shownTag == .all) { browser.query.tag = .all },
            option(DictionaryActionIDs.tagFilterUntagged, "Untagged", on: shownTag == .untagged) { browser.query.tag = .untagged },
        ]
        tags += tagCounts.map { entry in
            option(DictionaryActionIDs.tagFilter(entry.tag), "\(entry.tag) (\(entry.count))", on: shownTag == .tag(entry.tag)) {
                browser.query.tag = .tag(entry.tag)
            }
        }
        return [
            TranscriberAction(id: "show", title: "Show", symbol: "line.3.horizontal.decrease", children: [
                TranscriberActionSection(id: "show-options", actions: DictionaryReplacementFilter.allCases.map { filter in
                    option("show-\(filter.id)", filter.title, on: browser.query.replacement == filter) { browser.query.replacement = filter }
                }, kind: .radio),
            ]),
            TranscriberAction(id: "filter-tag", title: "Tag", symbol: "tag", children: [
                TranscriberActionSection(id: "tag-options", actions: tags, kind: .radio),
            ]),
            TranscriberAction(id: "filter-threshold", title: "Threshold", symbol: "gauge.with.dots.needle.50percent", children: [
                TranscriberActionSection(id: "threshold-options", actions: DictionaryThresholdFilter.allCases.map { filter in
                    option("filter-threshold-\(filter.id)", filter.title, on: browser.query.threshold == filter) {
                        browser.query.threshold = filter
                    }
                }, kind: .radio),
            ]),
            TranscriberAction(id: "sort", title: "Sort", symbol: "arrow.up.arrow.down", children: sortChip(compact: false).sections),
        ]
    }

    /// Marks every word the search and filters show. Command-A is drawn but answered by the
    /// list's own monitor, because the Edit menu owns the key.
    private func selectAllAction(_ shown: [UUID]) -> TranscriberAction {
        TranscriberAction(id: "select-all", title: "Select all shown words", symbol: "checkmark.circle.fill",
                     shortcut: DictionaryShortcuts.selectAll, isEnabled: !shown.isEmpty, shortcutIsMenuOwned: true) {
            marked = Set(shown)
        }
    }

    private func screenSections(hasWords: Bool, shown: [UUID], marked: Set<UUID>) -> [TranscriberActionSection] {
        let busy = appState.dictionaryFileOperation != nil
        let suggestionsOn = appState.config.enableDictionaryCorrectionPrompts
        let tagCounts = DictionaryBrowser.tagCounts(in: appState.config.customWords)
        var main: [TranscriberAction] = [
            TranscriberAction(id: "add", title: "Add word", symbol: "plus", shortcut: DictionaryShortcuts.add, perform: startAdding),
        ]
        main.append(contentsOf: filterActions(tagCounts: tagCounts))
        if marked.isEmpty {
            main.append(selectAllAction(shown))
        }
        if DictionaryListLogic.hasFilters(browser.query) {
            main.append(clearFiltersAction)
        }
        let files: [TranscriberAction] = [
            TranscriberAction(id: "import", title: "Import dictionary…", symbol: "square.and.arrow.down",
                         shortcut: DictionaryShortcuts.importFile, isEnabled: !busy, perform: importDictionary),
            TranscriberAction(id: "export", title: "Export dictionary…", symbol: "square.and.arrow.up",
                         shortcut: DictionaryShortcuts.exportFile, isEnabled: !busy && hasWords, perform: exportDictionary),
            TranscriberAction(id: "suggestions", title: suggestionsOn ? "Turn suggestions off" : "Turn suggestions on",
                         symbol: "text.badge.checkmark") {
                handleDictionaryCorrectionPromptsToggle(!suggestionsOn)
            },
        ]
        return [
            TranscriberActionSection(id: "screen", title: "Dictionary", actions: main),
            TranscriberActionSection(id: "dictionary-files", actions: files),
        ] + DashboardSidebarCommand.panelSections(dashboardSidebar)
    }

    private var clearFiltersAction: TranscriberAction {
        TranscriberAction(id: "clear-filters", title: "Clear filters", symbol: "line.3.horizontal.decrease") {
            browser.query.clearFilters()
        }
    }

    // MARK: - 10. BARS

    private func barDetail(_ state: ListState) -> String {
        if let cell = activeCell {
            guard cell.row != DictionaryTable.newRowID else { return "New word" }
            let name = state.words.first { $0.id == cell.row }?.word ?? ""
            return DictionaryListLogic.editingBarDetail(word: name, column: cell.column)
        }
        switch appState.dictionaryFileOperation {
        case .importing: return "Importing…"
        case .exporting: return "Exporting…"
        case nil: return DictionaryBrowser.countLabel(visible: state.shown.count, total: state.words.count)
        }
    }

    /// The action bar while words are marked: what applies to all of them, as Raycast's bulk
    /// bar reads, with Escape to clear and Command-K for the rest.
    private func bulkBar(_ state: ListState, compact: Bool) -> some View {
        HStack(spacing: DictionaryViewMetrics.rowSpacing) {
            Text("\(state.marked.count) selected")
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            bulkButton("Clear", shortcut: .escape, ink: TranscriberTheme.textTertiary) { marked = [] }
            Spacer(minLength: rem(8))
            if !compact {
                // A bar action like its neighbours, which opens the preset choices below it.
                TranscriberMenuTrigger(itemID: "dictionary.bulk-threshold",
                                  title: DictionaryListLogic.bulkThresholdLabel(count: state.marked.count),
                                  sections: presetActions(current: nil) {
                                      controller.setThreshold($0, forCustomWords: state.marked)
                                  },
                                  keepsSectionTitles: true, help: DictionaryListLogic.matchTermExplanation,
                                  variant: .list) {
                    bulkLabel(DictionaryListLogic.bulkThresholdLabel(count: state.marked.count),
                              ink: TranscriberTheme.textPrimary)
                }
                .fixedSize()
                barDivider
                bulkButton(DictionaryListLogic.bulkTagLabel(count: state.marked.count), ink: TranscriberTheme.textPrimary) {
                    isAddingTagToMarked = true
                }
                barDivider
                bulkButton(DictionaryListLogic.bulkDeleteLabel(count: state.marked.count), ink: TranscriberTheme.destructiveText) {
                    deleteTargets = state.marked
                }
                barDivider
            }
            bulkButton("Actions", shortcut: DictionaryShortcuts.actions, ink: TranscriberTheme.textTertiary, action: togglePanel)
        }
        // On the bar rather than the Add tag button, so Command-K's Add tag opens it on a
        // narrow window too, where the button is hidden.
        .transcriberTagPicker(isPresented: $isAddingTagToMarked, anchor: bulkTagAnchor, tags: [],
                         allTags: state.tagCounts.map(\.tag),
                         onAdd: { tag in controller.addTag(tag, toCustomWords: state.marked) },
                         onRemove: { _ in })
        .padding(.leading, TranscriberTheme.spacing12)
        .padding(.trailing, TranscriberTheme.spacing6)
        .frame(height: rem(TranscriberActionBar.height))
        .frame(maxWidth: .infinity)
        .background(TranscriberTheme.surfacePrimary)
    }

    private var barDivider: some View {
        Rectangle()
            .fill(TranscriberTheme.listBorder)
            .frame(width: 1, height: rem(16))
            .accessibilityHidden(true)
    }

    private func bulkButton(_ label: String, shortcut: TranscriberShortcut? = nil, ink: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            bulkLabel(label, shortcut: shortcut, ink: ink)
        }
        .buttonStyle(.transcriber(.quiet))
        .fixedSize()
        .accessibilityLabel(shortcut.map { "\(label), \($0.label)" } ?? label)
    }

    private func bulkLabel(_ label: String, shortcut: TranscriberShortcut? = nil, ink: Color) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            Text(label)
                .font(TranscriberTheme.caption())
                .foregroundStyle(ink)
                .lineLimit(1)
            if let shortcut { TranscriberShortcutHint(shortcut: shortcut) }
        }
        .padding(.horizontal, TranscriberTheme.spacing4)
        .frame(minHeight: rem(28))
        .contentShape(Rectangle())
    }

    // MARK: - 11. DIALOGS AND FILES

    private func dialogs(_ view: some View, state: ListState) -> some View {
        view
            .alert("Enable Accessibility?", isPresented: $isShowingAccessibilityPrompt) {
                Button("Cancel", role: .cancel) {
                    controller.cancelDictionaryCorrectionAccessibilityEnableRequest()
                }
                Button("Enable") {
                    controller.requestDictionaryCorrectionAccessibilityEnable()
                }
            } message: {
                Text("Dictionary suggestions briefly read focused app text via Accessibility after dictation. Grant access, then relaunch \(AppIdentity.displayName) to turn suggestions on.")
            }
            .alert(
                "Dictionary",
                isPresented: Binding(
                    get: { appState.dictionaryFileMessage != nil },
                    set: { if !$0 { appState.dictionaryFileMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { appState.dictionaryFileMessage = nil }
            } message: {
                Text(appState.dictionaryFileMessage ?? "")
            }
            .confirmationDialog(
                DictionaryBrowser.deleteTitle(count: deleteTargets.count),
                isPresented: Binding(get: { !deleteTargets.isEmpty }, set: { if !$0 { deleteTargets = [] } })
            ) {
                Button("Delete", role: .destructive) {
                    let ids = deleteTargets
                    controller.removeCustomWords(ids: ids)
                    marked.subtract(ids)
                    deleteTargets = []
                    showToast(ids.count == 1 ? "Word deleted" : "\(ids.count) words deleted")
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(deleteTargets.count == 1
                     ? "This removes the word from the dictionary. Export the dictionary first to keep a copy."
                     : "This removes the selected words from the dictionary. Export the dictionary first to keep a copy.")
            }
    }

    private func importDictionary() {
        let panel = NSOpenPanel()
        panel.title = "Import \(AppIdentity.displayName) Dictionary"
        panel.message = "Choose a JSON dictionary file"
        panel.prompt = "Import"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false

        presentFilePanel(panel, onCancel: {
            if appState.config.customWords.isEmpty {
                emptyActionFocused = .importFile
            } else {
                searchFocused = true
            }
        }) { url in
            controller.importDictionary(from: url)
        }
    }

    private func exportDictionary() {
        let panel = NSSavePanel()
        panel.title = "Export \(AppIdentity.displayName) Dictionary"
        panel.prompt = "Export"
        panel.nameFieldStringValue = "transcriber-dictionary.json"
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true

        presentFilePanel(panel) { url in controller.exportDictionary(to: url) }
    }

    private func presentFilePanel(_ panel: NSSavePanel, onCancel: @escaping () -> Void = {},
                                  onPick: @escaping (URL) -> Void) {
        NSApp.activate()
        let finish: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else {
                onCancel()
                return
            }
            onPick(url)
        }
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            panel.begin(completionHandler: finish)
        }
    }
}

// MARK: - 12. DICTIONARY TABLE ROW
/// One word as one 36 point table row: Heard as and Write as as text cells that are fields at
/// every moment, the Match cell with its meter, exact percent and band, every tag up to three
/// with a plus for the tag editor, and the date it was added. The pointer on the row draws each
/// editable cell's hairline, and the cell holding the keyboard draws its field well.
struct DictionaryTableRow: View {
    let word: CustomWord
    let layout: TranscriberTableColumnLayout<DictionarySortKey>
    let isSelected: Bool
    let isMarked: Bool
    let showsMarks: Bool
    let isHovered: Bool
    /// The search text, tinted wherever it appears in the word and its replacement.
    var searchTerms: [String] = []
    let focus: FocusState<DictionaryCell?>.Binding
    /// The column being edited in this row, drawn with its well even before its field focuses.
    let editingCell: DictionarySortKey?
    let text: (DictionarySortKey) -> Binding<String>
    @Binding var isTagEditorPresented: Bool
    @Binding var isThresholdPresented: Bool
    let allTags: [String]
    let onHover: (Bool) -> Void
    let onClick: () -> Void
    let onToggleMark: () -> Void
    let onSubmit: () -> Void
    let onTab: (DictionaryCell, Bool) -> Bool
    let onStepThreshold: (Int) -> Void
    let onSetThreshold: (Double) -> Void
    let onOpenThreshold: () -> Void
    let onTags: () -> Void
    let onMore: () -> Void
    let onAddTag: (String) -> Void
    let onRemoveTag: (String) -> Void
    @State private var tagAnchor = TranscriberMenuAnchorModel()

    private func cell(_ column: DictionarySortKey) -> DictionaryCell {
        DictionaryCell(row: word.id, column: column)
    }

    var body: some View {
        HStack(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            if showsMarks {
                // The row's own click reads the box, see hitsMark, so the box draws only.
                DictionarySelectionToggle(isOn: isMarked, label: "Select \(word.word)", action: onToggleMark)
                    .allowsHitTesting(false)
            } else {
                // The reserved check gutter keeps every column still when bulk selection starts.
                Color.clear.frame(width: DictionaryBrowserMetrics.selectionWidth, height: 1)
            }
            ForEach(layout.columns) { column in
                cellView(column.key)
                    .frame(width: layout.width(column.key), alignment: .leading)
            }
        }
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.horizontalInset))
        .frame(maxWidth: .infinity, minHeight: rem(TranscriberInlineTableMetrics.rowHeight), alignment: .leading)
        // The cursor takes the selected plate; a marked word the lighter hover plate with its check
        // box, so the two read apart in bulk mode.
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovered || isMarked,
                                         radius: rem(TranscriberInlineTableMetrics.rowRadius)))
        .contentShape(Rectangle())
        .simultaneousGesture(SpatialTapGesture().onEnded { if hitsMark($0.location) { onToggleMark() } else { onClick() } })
        .onHover(perform: onHover)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(DictionaryTable.accessibilityLabel(word))
        .accessibilityValue(isMarked ? "Marked" : (isSelected ? "Focused" : ""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: "Edit tags", onTags)
        .accessibilityAction(named: showsMarks && isMarked ? "Deselect" : "Select", onToggleMark)
        .accessibilityAction(named: "More actions", onMore)
    }

    /// A check box that were its own button would also fire the row's simultaneous click, a plain
    /// click that clears every other mark, so the row decides from where the click landed.
    private func hitsMark(_ location: CGPoint) -> Bool {
        DictionaryListLogic.clickHitsMark(x: location.x, showsMarks: showsMarks,
                                          inset: rem(TranscriberInlineTableMetrics.horizontalInset),
                                          boxWidth: DictionaryBrowserMetrics.selectionWidth,
                                          spacing: rem(TranscriberInlineTableMetrics.columnGap))
    }

    @ViewBuilder
    private func cellView(_ column: DictionarySortKey) -> some View {
        switch column {
        case .word:
            TranscriberInlineTextCell(
                placeholder: "Word",
                text: text(.word),
                focus: focus,
                focusValue: cell(.word),
                isEditing: editingCell == .word,
                isRowHovered: isHovered,
                font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium),
                restingText: TranscriberSearchHighlightLogic.attributed(word.word, terms: searchTerms),
                accessibilityLabel: "Heard as",
                onSubmit: onSubmit,
                onTab: { onTab(cell(.word), $0) }
            )
        case .replacement:
            HStack(spacing: 0) {
                TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: DictionaryBrowserMetrics.arrowGutterWidth, alignment: .leading)
                    .accessibilityHidden(true)
                TranscriberInlineTextCell(
                    placeholder: "Same as heard",
                    text: text(.replacement),
                    focus: focus,
                    focusValue: cell(.replacement),
                    isEditing: editingCell == .replacement,
                    isRowHovered: isHovered,
                    restingText: replacementText,
                    accessibilityLabel: "Write as",
                    onSubmit: onSubmit,
                    onTab: { onTab(cell(.replacement), $0) }
                )
            }
        case .threshold:
            DictionaryMatchCell(
                showsMeter: (layout.width(.threshold) ?? 0) >= rem(DictionaryTable.matchWidth),
                threshold: word.matchingThreshold,
                focus: focus,
                focusValue: cell(.threshold),
                isRowHovered: isHovered,
                isPresented: $isThresholdPresented,
                onStep: onStepThreshold,
                onSet: onSetThreshold,
                onOpen: onOpenThreshold,
                onTab: { onTab(cell(.threshold), $0) }
            )
        case .tags:
            DictionaryTagsCell(tags: word.tags, showsAdd: isHovered || isSelected, onOpen: onTags,
                               onRemove: onRemoveTag)
                .transcriberTagPicker(isPresented: $isTagEditorPresented, anchor: tagAnchor, tags: word.tags,
                                 allTags: allTags, onAdd: onAddTag, onRemove: onRemoveTag)
        case .addedAt:
            Text(DictionaryTable.addedLabel(word.addedAt))
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .monospacedDigit()
                .lineLimit(1)
                .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
                .accessibilityLabel(word.addedAt == nil ? "Date added unknown" : "Added \(DictionaryTable.addedLabel(word.addedAt))")
        }
    }

    /// The replacement at rest, in the secondary ink with any search match tinted.
    private var replacementText: AttributedString {
        var attributed = TranscriberSearchHighlightLogic.attributed(word.replacement ?? "", terms: searchTerms)
        let plain = attributed.runs.compactMap { $0.backgroundColor == nil ? $0.range : nil }
        for range in plain {
            attributed[range].foregroundColor = TranscriberTheme.textSecondary
        }
        return attributed
    }
}

// MARK: - 12b. MATCH CELL
/// The Match cell: a meter, the exact percent and the band at rest. A click or Return opens the
/// slider with its presets. While the cell holds the keyboard the left and right arrows step the
/// threshold by one point.
struct DictionaryMatchCell: View {
    let showsMeter: Bool
    let threshold: Double
    let focus: FocusState<DictionaryCell?>.Binding
    let focusValue: DictionaryCell
    let isRowHovered: Bool
    @Binding var isPresented: Bool
    let onStep: (Int) -> Void
    let onSet: (Double) -> Void
    let onOpen: () -> Void
    let onTab: (Bool) -> Bool

    private var isFocused: Bool { focus.wrappedValue == focusValue }

    var body: some View {
        let spec = DictionaryTable.matchSpec(threshold: threshold, showsMeter: showsMeter)
        HStack(spacing: TranscriberTheme.spacing6) {
            if spec.showsMeter {
                TranscriberInlineMeter(progress: DictionaryTable.meterProgress(threshold))
            }
            Text(spec.percent)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .monospacedDigit()
            Text(spec.band)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .transcriberInlineCell(TranscriberInlineCellState(isFocused: isFocused, isRowHovered: isRowHovered))
        .focusable()
        .focusEffectDisabled()
        .focused(focus, equals: focusValue)
        .onTapGesture { onOpen() }
        .onKeyPress(.leftArrow) {
            onStep(-1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            onStep(1)
            return .handled
        }
        .onKeyPress(keys: [.tab, KeyEquivalent("\u{19}")]) { press in
            let backwards = press.key == KeyEquivalent("\u{19}") || press.modifiers.contains(.shift)
            return onTab(backwards) ? .handled : .ignored
        }
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            DictionaryThresholdPopover(initial: threshold, onCommit: onSet)
        }
        .help(DictionaryListLogic.matchTermExplanation)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Match")
        .accessibilityValue("\(spec.percent), \(spec.band)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onStep(1)
            case .decrement: onStep(-1)
            @unknown default: break
            }
        }
        .accessibilityAction(.default, onOpen)
    }
}

// MARK: - 12c. TAGS CELL
/// A word's Tags cell: one count trigger when three or more tags would clip, opening the full
/// names in the keyboard-accessible panel, otherwise removable chips with a trailing add.
struct DictionaryTagsCell: View {
    let tags: [String]
    let showsAdd: Bool
    let onOpen: () -> Void
    var onRemove: (String) -> Void = { _ in }

    var body: some View {
        Group {
            switch DictionaryListLogic.tagCell(tags: tags) {
            case .countButton:
                TranscriberTagGroup(tags: tags.map { TranscriberTagGroup.Tag(id: $0, label: $0) }, onOpen: onOpen)
            case .chips(let shown):
                TranscriberTagGroup(
                    title: tags.isEmpty ? "No tags" : "Tags \(tags.joined(separator: ", "))",
                    tags: shown.map { TranscriberTagGroup.Tag(id: $0, label: $0) },
                    style: .removable,
                    onRemove: { onRemove($0.label) },
                    onAdd: showsAdd ? onOpen : nil,
                    showsAdd: showsAdd,
                    visibleLimit: DictionaryListLogic.visibleTagLimit
                )
            }
        }
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipped()
    }
}

// MARK: - 13. NEW WORD ROW
/// The row pinned above the first word: an always-ready field for the next word and its
/// replacement. Return adds the word and keeps the row ready, Command-N focuses it.
struct DictionaryNewWordRow: View {
    let layout: TranscriberTableColumnLayout<DictionarySortKey>
    let leadingInset: CGFloat
    @Binding var draft: DictionaryEditDraft
    let focus: FocusState<DictionaryCell?>.Binding
    let onSubmit: () -> Void
    let onTab: (DictionaryCell, Bool) -> Bool

    private func cell(_ column: DictionarySortKey) -> DictionaryCell {
        DictionaryCell(row: DictionaryTable.newRowID, column: column)
    }

    var body: some View {
        HStack(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            if leadingInset > 0 {
                Color.clear.frame(width: max(leadingInset - rem(TranscriberInlineTableMetrics.columnGap), 0), height: 1)
            }
            ForEach(layout.columns) { column in
                cellView(column.key)
                    .frame(width: layout.width(column.key), alignment: .leading)
            }
        }
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.horizontalInset))
        .frame(maxWidth: .infinity, minHeight: rem(TranscriberInlineTableMetrics.rowHeight), alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("New word")
    }

    @ViewBuilder
    private func cellView(_ column: DictionarySortKey) -> some View {
        switch column {
        case .word:
            // The empty row keeps its hairline at rest, so it reads as a field to type into.
            TranscriberInlineTextCell(placeholder: "New word", text: $draft.word, focus: focus, focusValue: cell(.word),
                                 isRowHovered: true,
                                 font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium),
                                 accessibilityLabel: "New word, heard as",
                                 onSubmit: onSubmit, onTab: { onTab(cell(.word), $0) })
        case .replacement:
            HStack(spacing: 0) {
                TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: DictionaryBrowserMetrics.arrowGutterWidth, alignment: .leading)
                    .accessibilityHidden(true)
                TranscriberInlineTextCell(placeholder: "Write as", text: $draft.replacement, focus: focus,
                                     focusValue: cell(.replacement), isRowHovered: true,
                                     accessibilityLabel: "New word, write as",
                                     onSubmit: onSubmit, onTab: { onTab(cell(.replacement), $0) })
            }
        case .threshold:
            let spec = DictionaryTable.matchSpec(threshold: draft.threshold, columnWidth: layout.width(.threshold))
            HStack(spacing: TranscriberTheme.spacing6) {
                if spec.showsMeter {
                    TranscriberInlineMeter(progress: DictionaryTable.meterProgress(draft.threshold))
                }
                Text(spec.percent)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .monospacedDigit()
                Text(spec.band)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
            }
            .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
            .help(DictionaryListLogic.createRowMatchHelp)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Match \(spec.percent), \(spec.band)")
        case .tags:
            Color.clear.frame(height: 1)
        case .addedAt:
            TranscriberShortcutHint(shortcut: DictionaryShortcuts.add)
                .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
                .accessibilityHidden(true)
        }
    }
}

// MARK: - 14. DICTIONARY SUGGESTION ROW
/// A correction Transcriber noticed, as one line: what was heard, the arrow and the correction, how
/// often and where, then Add and Dismiss.
private struct DictionarySuggestionRow: View {
    let suggestion: DictionarySuggestion
    let controller: TranscriberController

    var body: some View {
        HStack(spacing: DictionaryViewMetrics.rowSpacing) {
            TranscriberIcon(.magicWand, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: rem(15), height: rem(15))
                .accessibilityHidden(true)
            HStack(spacing: DictionaryViewMetrics.rowSpacing) {
                Text(suggestion.observed)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall, label: "becomes")
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text(suggestion.replacement)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                Text(detailText)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.listAsh)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: rem(8))
            Button {
                controller.acceptDictionarySuggestion(id: suggestion.id)
            } label: {
                actionLabel("Add")
            }
            .buttonStyle(.transcriber(.tinted))
            .help("Add correction")
            .accessibilityLabel("Add correction")
            Button {
                controller.dismissDictionarySuggestion(id: suggestion.id)
            } label: {
                actionLabel("Dismiss")
            }
            .buttonStyle(.transcriber(.quiet))
            .help("Dismiss correction")
            .accessibilityLabel("Dismiss correction")
        }
        .padding(.horizontal, DictionaryViewMetrics.rowHorizontalInset)
        .frame(maxWidth: .infinity, minHeight: rem(TranscriberListMetrics.rowHeight), alignment: .leading)
    }

    private func actionLabel(_ title: String) -> some View {
        Text(title)
            .font(TranscriberTheme.captionMedium())
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: rem(22))
    }

    private var detailText: String {
        var parts = ["Seen \(suggestion.occurrenceCount)x"]
        if !suggestion.appDisplayName.isEmpty {
            parts.append(suggestion.appDisplayName)
        }
        return parts.joined(separator: " · ")
    }
}

// MARK: - 15. THRESHOLD POPOVER
/// The Match cell's popover: the exact percent as a field, the slider and the three presets. It
/// holds its own value while open and saves once as it closes, or at once on a preset, so a drag
/// is one change to the dictionary instead of one per step.
private struct DictionaryThresholdPopover: View {
    let initial: Double
    let onCommit: (Double) -> Void

    @State private var value: Double
    @State private var draftPercent = ""
    @FocusState private var percentFocused: Bool

    private static let bounds = CustomWord.thresholdRange

    init(initial: Double, onCommit: @escaping (Double) -> Void) {
        self.initial = initial
        self.onCommit = onCommit
        _value = State(initialValue: Self.clamp(initial))
    }

    private static func percentString(for value: Double) -> String {
        "\(Int(round(clamp(value) * 100)))"
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, bounds.lowerBound), bounds.upperBound)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            HStack {
                Text(DictionaryListLogic.matchTerm + " threshold")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Spacer()
                HStack(spacing: TranscriberTheme.spacing4) {
                    TextField("", text: $draftPercent)
                        .textFieldStyle(.plain)
                        .focused($percentFocused)
                        .transcriberField("85", value: draftPercent, isFocused: percentFocused,
                                     font: .system(size: rem(12), weight: .medium, design: .monospaced),
                                     accessibilityLabel: "Threshold percent", chrome: .bare)
                        .dictionaryFieldWell()
                        .frame(width: rem(48))
                        .onSubmit(commitDraftPercent)
                    Text("%")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }

            TranscriberSlider(
                value: Binding(
                    get: { Self.clamp(value) },
                    set: { newValue in
                        value = Self.clamp(newValue)
                        draftPercent = Self.percentString(for: value)
                    }
                ),
                in: Self.bounds,
                marks: DictionaryThresholdPreset.allCases.map { TranscriberSliderMark(value: $0.value, title: $0.name) },
                label: "Matching threshold",
                valueLabel: { "\(DictionaryListLogic.percentLabel($0)), \(DictionaryListLogic.bandChip(for: $0))" },
                step: 0.01,
                trackWidth: 200
            )

            HStack(spacing: TranscriberTheme.spacing6) {
                ForEach(DictionaryThresholdPreset.allCases.reversed()) { preset in
                    let isOn = DictionaryThresholdPreset.matches(value) == preset
                    Button {
                        value = preset.value
                        draftPercent = Self.percentString(for: value)
                        onCommit(value)
                    } label: {
                        Text("\(preset.name) \(Int((preset.value * 100).rounded()))")
                            .font(TranscriberTheme.metadata())
                            .padding(.horizontal, TranscriberTheme.spacing8)
                            .frame(height: rem(22))
                    }
                    .buttonStyle(.transcriber(isOn ? .primary : .secondary))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }

            Text(DictionaryListLogic.matchTermExplanation + " The arrow keys step by one on the Match cell.")
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(TranscriberTheme.spacing16)
        .frame(width: rem(260))
        .onAppear {
            draftPercent = Self.percentString(for: value)
        }
        .onDisappear {
            commitDraftPercent()
            onCommit(value)
        }
    }

    private func commitDraftPercent() {
        let normalized = draftPercent.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "%", with: "")
        guard let percent = Double(normalized) else {
            draftPercent = Self.percentString(for: value)
            return
        }
        value = Self.clamp(percent / 100)
        draftPercent = Self.percentString(for: value)
    }
}

// MARK: - 17. FIELD WELL
extension View {
    /// The resting box of a text field in the Dictionary: the raised fill and the strong field
    /// edge, drawn the same whether the field is focused or not. Raycast marks focus with the
    /// caret alone, so a bare field gets this box instead of the boxed chrome's focus ring.
    func dictionaryFieldWell() -> some View {
        padding(.horizontal, TranscriberTheme.spacing8)
            .frame(minHeight: rem(28))
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(TranscriberTheme.borderStrong, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - 18. SELECT ALL MONITOR
/// Answers Command-A for the list before the Edit menu does. The shared key monitor leaves every
/// menu-owned key alone, so this one runs only on this screen and only where Select All could
/// not select any text: the handler decides from what holds the keyboard and whether the focused
/// one-line field is empty, and an unused press goes on to the menu unchanged.
struct DictionarySelectAllMonitor: NSViewRepresentable {
    var isActive: Bool
    var handler: (TranscriberKeyRouting.Focus, Bool) -> Bool

    func makeNSView(context: Context) -> MonitorView {
        let view = MonitorView()
        view.configuration = (isActive, handler)
        return view
    }

    func updateNSView(_ view: MonitorView, context: Context) {
        view.configuration = (isActive, handler)
    }

    static func dismantleNSView(_ view: MonitorView, coordinator: ()) {
        view.removeMonitor()
    }

    final class MonitorView: NSView {
        var configuration: (isActive: Bool, handler: (TranscriberKeyRouting.Focus, Bool) -> Bool)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeMonitor()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                return MainActor.assumeIsolated { self.handle(event) ? nil : event }
            }
        }

        func removeMonitor() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        @MainActor
        private func handle(_ event: NSEvent) -> Bool {
            guard let configuration, configuration.isActive,
                  let window, event.window === window, window.attachedSheet == nil,
                  let shortcut = TranscriberShortcut(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers,
                                                flags: event.modifierFlags),
                  shortcut == DictionaryShortcuts.selectAll else { return false }
            let responder = window.firstResponder
            let fieldIsEmpty = (responder as? NSTextView)?.string.isEmpty ?? true
            return configuration.handler(TranscriberKeyRouting.focus(of: responder), fieldIsEmpty)
        }
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Dictionary", traits: .fixedLayout(width: 1225, height: 800)) {
    let library = SampleLibrary.preview { _ in
        DictionaryBrowserState.shared.query = DictionaryQuery()
        DictionaryBrowserState.shared.openState = .none
    }
    return DictionaryView(appState: library.controller.appState, controller: library.controller)
}
#endif

// MARK: - DICTIONARY VIEW METRICS
/// Unzoomed lengths for the dictionary page's empty state and row rhythm. The theme applies the
/// window zoom when it reads a length.
private enum DictionaryViewMetrics {
    static var emptyStateTopInset: CGFloat { rem(64) }
    static var rowSpacing: CGFloat { rem(10) }
    static var rowHorizontalInset: CGFloat { rem(10) }
}
