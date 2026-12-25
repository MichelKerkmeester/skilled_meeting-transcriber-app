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
    /// Narrower than this, the filter chip shows its glyph alone.
    static let compactBarWidth: CGFloat = 420
    /// A chip that holds only a glyph and its caret.
    static let iconChipWidth: CGFloat = 52
    static var tagPlusSize: CGFloat { rem(18) }
    static var panelMargins: CGFloat { rem(12) }
    static var iconBoxSize: CGFloat { rem(15) }
    static var percentColumnWidth: CGFloat { rem(48) }
    static let percentTextSize: CGFloat = 12
}

extension DictionaryListLogic {
    /// The placeholder that fits `room` points whole: the sentence, else its first word, else none.
    static func fittingPlaceholder(_ full: String, room: CGFloat) -> String {
        let size = TranscriberTextFont.body.size
        if TranscriberTableMeasurement.textWidth(full, size: size) <= room { return full }
        let word = "Search"
        return TranscriberTableMeasurement.textWidth(word, size: size) <= room ? word : ""
    }
}

// MARK: - 2b. SUGGESTIONS AND EMPTY COPY
/// The Suggestions row explains near its label what turning suggestions on does, and hands
/// VoiceOver the label, the switch value and the hint together as one control.
enum DictionarySuggestionCopy {
    static let label = "Dictionary suggestions"
    static let description = "Suggest corrections for words that dictation gets wrong."
    static let hint = "Briefly reads focused app text after dictation to detect corrections."

    static func accessibilityValue(isOn: Bool) -> String {
        isOn ? "On" : "Off"
    }
}

/// The empty Dictionary page copy its controls draw.
enum DictionaryEmptyCopy {
    static let title = "No custom words yet"
    static let detail = "Add a name or phrase to improve local transcription."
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
    @State private var searchRowWidth: CGFloat = 0
    @State private var scrollTarget: UUID?
    /// The measured cells of the table, kept between the steps of a window resize.
    @State private var tableWidthMemory = DictionaryTableWidthMemory()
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
    /// The height of the Suggestions part, so a page without rows centres its group in the rest.
    @State private var suggestionsHeight: CGFloat = 0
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
    @FocusState private var emptyImportFocused: Bool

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

    /// The insertion row shows only after Add word, so an idle list holds no empty input wells.
    private var showsNewRow: Bool { isAdding }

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
                bulkBar(state)
            } else {
                TranscriberActionBar(
                    title: "Dictionary",
                    context: barDetail(state),
                    titleSymbol: DashboardTab.dictionary.barSymbol,
                    toast: toast,
                    // Add word is the page's main action and Edit word its second, so a narrow
                    // bar gives up Edit word first and never the way in.
                    secondaryLabel: activeCell == nil && state.item != nil ? "Edit word" : nil,
                    secondaryShortcut: activeCell == nil && state.item != nil ? DictionaryShortcuts.primary : nil,
                    onSecondary: {
                        if let item = state.item {
                            focusCell(DictionaryCell(row: item.id, column: .word))
                        }
                    },
                    primaryLabel: primaryLabel,
                    onPrimary: {
                        if activeCell != nil {
                            commitCell(state)
                        } else {
                            startAdding()
                        }
                    },
                    primaryShortcut: activeCell == nil ? DictionaryShortcuts.add : .returnKey,
                    primaryEscapeHint: activeCell != nil,
                    onAsk: { controller.showMeetingChatWindow() },
                    onActions: togglePanel,
                    editSession: editSession(state),
                    onSave: { commitCell(state) },
                    onCancel: cancelCell,
                    onShowError: { if let cell = activeCell { cellFocus = cell } }
                )
            }
            // The panel covers the search row and the list, so it hangs under the Actions button.
            VStack(spacing: 0) {
                searchRow(state, compact: compact)
                    .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
                listArea(state)
            }
            .overlay(alignment: .bottomTrailing) {
                if panel.isOpen { panelOverlay(state.root) }
            }
        }
        .background(TranscriberTheme.backgroundBase)
        return bar
    }

    /// The header's lead action: Save in an open cell and Add word otherwise, the page's main
    /// way in. Edit word on the selected word is the second action beside it.
    private var primaryLabel: String? {
        activeCell != nil ? "Save" : DictionaryEmptyCopy.addTitle
    }

    private func behaviors(_ view: some View, state: ListState) -> some View {
        view
            .transcriberKeyMonitor(isActive: deleteTargets.isEmpty && !isShowingAccessibilityPrompt
                              && tagEditorTarget == nil && !isAddingTagToMarked && thresholdTarget == nil
                              && tagsPanelWordID == nil,
                              editorShortcuts: [TranscriberEditSession.saveShortcut, MeetingsBottomEdge.askShortcut]) { command, _ in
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
        case .adding(let word, let replacement):
            newDraft.word = word
            newDraft.replacement = replacement
            startAdding()
        case .marked(let ids):
            marked = ids
            selection = state.order.first { ids.contains($0) }
            anchor = selection
        case .tagsPanel(let id):
            selection = id
            tagsPanelWordID = id
        case .matchPanel(let id):
            selection = id
            thresholdTarget = id
        case .hovered(let id):
            hoveredRow = id
        }
    }

    // MARK: - 4. SEARCH BAR

    private func searchRow(_ state: ListState, compact: Bool) -> some View {
        let scope = DictionaryListLogic.scopeLabel(browser.query, tagCounts: state.tagCounts)
        return TranscriberSearchBar(searchPlaceholder(compact: compact), text: $browser.query.search,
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
                        .frame(width: TranscriberTheme.compactControlHeight, height: TranscriberTheme.compactControlHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .help("Clear filters")
                .accessibilityLabel("Clear filters")
            }
            // The words where the bar has room for them, else the direction arrow alone, so the
            // field keeps its own words.
            if compact {
                TranscriberMenuTrigger(itemID: "dictionary.sort", title: "Sort words",
                                  sections: sortChip(compact: true).sections, keepsSectionTitles: true,
                                  help: "Sort the table", variant: .list) {
                    TranscriberIcon(browser.query.sort.ascending ? .arrowUp : .arrowDown, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .transcriberScopeChip()
                }
            } else {
                sortChip(compact: false)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { searchRowWidth = $0 }
    }

    /// The full placeholder where the row has room for it, one whole word where only that fits and
    /// none below that, so the field never cuts a word in half.
    private func searchPlaceholder(compact: Bool) -> String {
        let full = DictionaryListLogic.searchPlaceholder
        guard compact, searchRowWidth > 0 else { return full }
        // Beside the field stand the glyph, the two icon chips and, with a filter on, its clear button.
        let taken = 2 * TranscriberTheme.spacing16 + 3 * TranscriberTheme.spacing10 + TranscriberTheme.glyphMedium
            + 2 * rem(DictionaryRowMetrics.iconChipWidth)
            + (DictionaryListLogic.hasFilters(browser.query) ? rem(DictionaryRowMetrics.iconChipWidth) : 0)
        return DictionaryListLogic.fittingPlaceholder(full, room: searchRowWidth - taken)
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
            // Rows stop before an always visible scroll bar and at the page column.
            let margins = DictionaryRowMetrics.panelMargins
            let rows = min(TranscriberInlineTableLayout.rowWidth(scrollWidth: proxy.size.width, margins: margins),
                           TranscriberTheme.pageWideMaxWidth - margins)
            let tableWidth = max(rows - marksWidth, 0)
            // Widths come from the full word set, never the filtered result, so typing a search
            // never shifts a column.
            let layout = tableWidthMemory.layout(for: state.words, tableWidth: tableWidth, scale: rem(1))
            let isStacked = DictionaryTable.stacksRows(tableWidth: tableWidth, scale: rem(1))
            let isNarrow = TranscriberPageGrid.isBelow(TranscriberPageGrid.narrowBreakpoint, width: proxy.size.width)
            let free = proxy.size.height - suggestionsHeight - TranscriberTheme.spacing4 - TranscriberTheme.spacing12
            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                        VStack(alignment: .leading, spacing: 0) { suggestionsSection }
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { suggestionsHeight = $0 }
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
                                    TranscriberButtonLabel("Clear filters", size: .compact)
                                        .foregroundStyle(TranscriberTheme.accentText)
                                }
                                .buttonStyle(.transcriber(.quiet, size: .compact))
                            }
                            .padding(.horizontal, TranscriberTheme.spacing12)
                            .padding(.vertical, TranscriberTheme.spacing6)
                        }
                        if state.words.isEmpty && !isAdding {
                            emptyState
                                .dictionaryEmptyPlacement(free: free)
                        } else if state.shown.isEmpty && !isAdding {
                            nothingFound(state)
                                .dictionaryEmptyPlacement(free: free)
                        } else {
                            Section {
                                ForEach(state.shown) { word in
                                    wordRow(word, state: state, layout: layout, isStacked: isStacked)
                                        .id(word.id)
                                        .background(alignment: .bottom) { scrollAnchor(for: word.id) }
                                }
                            } header: {
                                VStack(spacing: 0) {
                                    if !isStacked {
                                        TranscriberTableHeader(layout: layout, leadingInset: marksWidth, activeKey: browser.query.sort.key,
                                                          ascending: browser.query.sort.ascending) { key in
                                            guard let column = DictionaryTable.columns.first(where: { $0.key == key }) else { return }
                                            let next = TranscriberInlineTableLayout.headerClick(column, activeKey: browser.query.sort.key,
                                                                                           ascending: browser.query.sort.ascending)
                                            browser.query.sort = DictionarySort(key: next.key, ascending: next.ascending)
                                        }
                                    }
                                    if showsNewRow {
                                        newWordBlock(layout: layout, marksWidth: marksWidth, isStacked: isNarrow, state: state)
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
                    .transcriberPageColumn()
                    .keepsPlaceThroughZoom()
                }
                .onChange(of: scrollTarget) { _, target in
                    guard let target else { return }
                    scroller.scrollTo(target)
                    // A row above the view stops behind the pinned headings, so its taller anchor
                    // comes into view after it.
                    DispatchQueue.main.async { scroller.scrollTo(DictionaryScrollAnchor(row: target)) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// A row's place with the height of the pinned headings above it.
    private func scrollAnchor(for id: UUID) -> some View {
        Color.clear
            .frame(height: rem(TranscriberInlineTableMetrics.rowHeight + TranscriberInlineTableMetrics.headerHeight))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .id(DictionaryScrollAnchor(row: id))
    }

    /// A search or filter with no hits, with the one button that brings every word back.
    private func nothingFound(_ state: ListState) -> some View {
        let copy = DictionaryListLogic.nothingFound(query: browser.query, total: state.words.count)
        let isSearch = !browser.query.search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return TranscriberEmptyState(symbol: isSearch ? "magnifyingglass" : "line.3.horizontal.decrease",
                                     title: copy.title, detail: copy.detail) {
            Button {
                browser.query.clearFilters()
                browser.query.search = ""
                searchFocused = true
            } label: { TranscriberButtonLabel(copy.action) }
                .buttonStyle(.transcriber(.secondary))
        }
    }

    /// The empty group stands in the room left under the Suggestions row, so it reads as the
    /// page's answer instead of hanging just below the top controls. Add word leads in the
    /// header, so the group offers only the other route, a bordered Import.
    private var emptyState: some View {
        TranscriberEmptyState(symbol: "character.book.closed", title: DictionaryEmptyCopy.title,
                         detail: DictionaryEmptyCopy.detail) {
            Button(action: importDictionary) {
                HStack(spacing: 0) {
                    TranscriberButtonLabel(DictionaryEmptyCopy.importTitle)
                    TranscriberShortcutHint(shortcut: DictionaryShortcuts.importFile)
                        .padding(.trailing, TranscriberTheme.spacing6)
                }
            }
            .buttonStyle(.transcriber(.secondary))
            .focused($emptyImportFocused)
            .disabled(appState.dictionaryFileOperation != nil)
        }
        .accessibilityIdentifier("dictionary.empty")
    }

    /// The new word's fields, what a blank Write as means and why a taken name cannot be saved.
    /// One lit plate holds all of it, so no word row is lit while it shows.
    private func newWordBlock(layout: TranscriberTableColumnLayout<DictionarySortKey>, marksWidth: CGFloat,
                              isStacked: Bool, state: ListState) -> some View {
        let taken = takenNewWord(in: state.words)
        // Stacked fields start at the plate's own text line, a row's fields after the check boxes.
        let leading = isStacked ? 0 : marksWidth
        return VStack(spacing: 0) {
            DictionaryNewWordRow(
                layout: layout,
                leadingInset: marksWidth,
                draft: $newDraft,
                focus: $cellFocus,
                onSubmit: addNewWord,
                onTab: { cell, backwards in moveFocus(from: cell, backwards: backwards) },
                isWordInvalid: taken != nil,
                allTags: state.tagCounts.map(\.tag),
                isStacked: isStacked
            )
            Text(DictionaryListLogic.blankReplacementHint)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, leading + rem(TranscriberInlineTableMetrics.horizontalInset)
                    + rem(TranscriberInlineTableMetrics.cellInset))
                .padding(.top, TranscriberTheme.spacing4)
                .padding(.trailing, rem(TranscriberInlineTableMetrics.horizontalInset))
                .padding(.bottom, TranscriberTheme.spacing8)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let taken {
                DictionaryDuplicateLine(word: taken.word, leadingInset: leading) {
                    openStoredWord(taken, closingNewRow: true)
                }
            }
        }
        .background(TranscriberSelectionPlate(isSelected: true, radius: rem(TranscriberInlineTableMetrics.rowRadius)))
    }

    @ViewBuilder
    private func wordRow(_ word: CustomWord, state: ListState, layout: TranscriberTableColumnLayout<DictionarySortKey>,
                         isStacked: Bool) -> some View {
        let taken = takenRename(of: word.id, in: state.words)
        DictionaryTableRow(
            word: word,
            layout: layout,
            isStacked: isStacked,
            isSelected: state.selection == word.id && !showsNewRow,
            isMarked: state.marked.contains(word.id),
            isHovered: hoveredRow == word.id,
            searchTerms: TranscriberSearchHighlightLogic.terms(in: browser.query.search),
            focus: $cellFocus,
            editingCell: edit?.cell.row == word.id ? edit?.cell.column : nil,
            takenWord: taken?.word,
            onOpenTaken: { if let taken { openStoredWord(taken, closingNewRow: false) } },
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
            showsTagsPanel: tagsPanelWordID == word.id,
            tagsPanelSections: { tagPanelSections(for: word) },
            onTagsPanelClose: { if tagsPanelWordID == word.id { tagsPanelWordID = nil } },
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
        HStack(spacing: DictionaryViewMetrics.rowSpacing) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text(DictionarySuggestionCopy.label)
                    .font(TranscriberTheme.calloutSemibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                // A narrow or zoomed page wraps the sentence, which would otherwise stop mid word.
                Text(DictionarySuggestionCopy.description)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityHidden(true)
            Spacer(minLength: TranscriberTheme.spacing8)
            Toggle(
                DictionarySuggestionCopy.label,
                isOn: Binding(
                    get: { appState.config.enableDictionaryCorrectionPrompts },
                    set: { handleDictionaryCorrectionPromptsToggle($0) }
                )
            )
            .toggleStyle(.transcriberSwitch)
            .labelsHidden()
            .accessibilityLabel(DictionarySuggestionCopy.label)
            .accessibilityValue(DictionarySuggestionCopy.accessibilityValue(
                isOn: appState.config.enableDictionaryCorrectionPrompts))
            .accessibilityHint(DictionarySuggestionCopy.hint)
            .help(DictionarySuggestionCopy.hint)
            .featureTourTarget(.dictionarySuggestions)
        }
        .padding(.horizontal, DictionaryViewMetrics.rowHorizontalInset)
        .padding(.vertical, TranscriberTheme.spacing12)
        .frame(maxWidth: .infinity, minHeight: rem(TranscriberListMetrics.rowHeight), alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
                .accessibilityHidden(true)
        }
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
                    .frame(minHeight: TranscriberTheme.controlHeight)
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

    // MARK: Duplicates

    /// The stored word the new word row would repeat.
    private func takenNewWord(in words: [CustomWord]) -> CustomWord? {
        showsNewRow ? DictionaryListLogic.duplicate(of: newDraft.word, in: words) : nil
    }

    /// The stored word an open rename of this word would repeat. Text left as it was is no rename.
    private func takenRename(of id: UUID, in words: [CustomWord]) -> CustomWord? {
        guard let edit, edit.cell == DictionaryCell(row: id, column: .word), edit.text != edit.original else { return nil }
        return DictionaryListLogic.duplicate(of: edit.text, in: words, excluding: id)
    }

    /// Closes the row that repeated a word and takes the selection to the stored one.
    private func openStoredWord(_ word: CustomWord, closingNewRow: Bool) {
        if closingNewRow {
            newDraft = DictionaryEditDraft(threshold: newDraft.threshold)
            isAdding = false
        }
        edit = nil
        cellFocus = nil
        searchFocused = true
        if !DictionaryBrowser.matches(word, query: browser.query) {
            browser.query.clearFilters()
            browser.query.search = ""
        }
        // A turn later, after a cleared search has reset the selection.
        DispatchQueue.main.async {
            selection = word.id
            scrollTarget = word.id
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
            // The keyboard has left the cell, so the typed name goes back and the bar says why.
            if open.cell.column == .word,
               let taken = DictionaryListLogic.duplicate(of: value, in: appState.config.customWords, excluding: word.id) {
                showToast("\(taken.word) already exists")
                return
            }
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
        // A repeated name keeps its cell, with the reason under the row.
        if takenRename(of: cell.row, in: state.words) != nil { return }
        // An emptied word keeps its cell too, so Return never throws the edit away.
        if let open = edit, open.commit(allowsEmpty: cell.column == .replacement) == .refuse {
            showToast("A word can't be empty")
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
            if !newDraft.word.isEmpty || !newDraft.replacement.isEmpty || !newDraft.tags.isEmpty {
                newDraft = DictionaryEditDraft(threshold: newDraft.threshold)
                return
            }
            isAdding = false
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

    /// The bar's Cancel: the open cell gets its saved text back and the keyboard returns to the
    /// search field in one step. The insertion row clears and closes.
    private func cancelCell() {
        guard let cell = activeCell else { return }
        if cell.row == DictionaryTable.newRowID {
            newDraft = DictionaryEditDraft(threshold: newDraft.threshold)
            isAdding = false
        }
        edit = nil
        leaveCell()
    }

    /// The header's draft while a text cell or the insertion row holds the keyboard. The Match
    /// cell opens its own slider and has no draft here.
    private func editSession(_ state: ListState) -> TranscriberEditSession? {
        guard let cell = activeCell, cell.column != .threshold else { return nil }
        if cell.row == DictionaryTable.newRowID {
            // An open dictionary edit always carries the amber Unsaved mark, while Save stays dim until
            // the draft holds a word that is not a duplicate.
            let duplicate = takenNewWord(in: state.words) != nil
            return .draft(context: "New word", isDirty: true,
                          errorCount: duplicate ? 1 : 0, isValid: newDraft.canSave && !duplicate)
        }
        let name = state.words.first { $0.id == cell.row }?.word ?? ""
        let open = edit.flatMap { $0.cell == cell ? $0 : nil }
        let isBlankWord = cell.column == .word
            && open?.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true
        let duplicate = takenRename(of: cell.row, in: state.words) != nil
        let canSave = (open?.isChanged ?? false) && !isBlankWord && !duplicate
        return .draft(context: DictionaryListLogic.editingBarDetail(word: name, column: cell.column),
                      isDirty: true,
                      errorCount: duplicate ? 1 : 0, isValid: canSave)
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
        if let taken = DictionaryListLogic.duplicate(of: newDraft.word, in: appState.config.customWords) {
            AccessibilityNotification.Announcement(DictionaryListLogic.duplicateMessage(for: taken.word)).post()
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
        // An open match panel holds the word it was opened with, so the stored one decides.
        let stored = appState.config.customWords.first { $0.id == word.id } ?? word
        guard let updated = DictionaryTable.applying(threshold: value, to: stored) else { return }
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
        if case .shortcut(let shortcut) = command, shortcut == TranscriberEditSession.saveShortcut {
            guard activeCell != nil else { return false }
            commitCell(state)
            return true
        }
        if case .shortcut(let shortcut) = command, shortcut == MeetingsBottomEdge.askShortcut {
            controller.showMeetingChatWindow()
            return true
        }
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
        case .openMatch:
            // The bar's Set match button opens its own choices. A bar that is not drawn leaves the
            // key to the actions, which hold the same choices.
            let itemID = "action-bar.\(DictionaryListLogic.bulkThresholdItemID)"
            if !TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == itemID }, in: NSApp.keyWindow) {
                togglePanel()
            }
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
                listedSections: panel.currentSections(root: root),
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
                         children: tagPanelSections(for: word)) {},
            TranscriberAction(id: "threshold", title: DictionaryListLogic.matchTerm,
                         symbol: "gauge.with.dots.needle.50percent",
                         shortcut: DictionaryShortcuts.threshold, children: threshold,
                         subtitle: DictionaryListLogic.matchMenuSubtitle) {},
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
        DictionaryListLogic.tagsPanelSections(for: word, allTags: allTagNames(), id: "tags-panel", onToggle: { row in
            // A panel that stays open is switched more than once, so the stored word answers.
            let tags = appState.config.customWords.first { $0.id == word.id }?.tags ?? []
            if tags.contains(where: { $0.lowercased() == row.title.lowercased() }) {
                controller.removeTag(row.title, fromCustomWords: [word.id])
            } else {
                controller.addTag(row.title, toCustomWords: [word.id])
            }
        }, onAdd: {
            selection = word.id
            tagEditorTarget = word.id
        })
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
                         subtitle: DictionaryListLogic.matchMenuSubtitle) {},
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
            MeetingsActivityActions.ask(scope: .meetings) { controller.showMeetingChatWindow() },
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
        if let cell = activeCell, cell.column == .threshold {
            let name = state.words.first { $0.id == cell.row }?.word ?? ""
            return DictionaryListLogic.editingBarDetail(word: name, column: cell.column)
        }
        switch appState.dictionaryFileOperation {
        case .importing: return "Importing…"
        case .exporting: return "Exporting…"
        case nil: return DictionaryBrowser.countLabel(visible: state.shown.count, total: state.words.count)
        }
    }

    /// The page's bar while words are marked: the same glyph and name, how many are marked, then what
    /// applies to all of them. A narrow window gives the actions a line of their own.
    private func bulkBar(_ state: ListState) -> some View {
        let count = state.marked.count
        return TranscriberActionBar(
            title: "Dictionary",
            context: "\(count) selected",
            titleSymbol: DashboardTab.dictionary.barSymbol,
            itemActions: [
                TranscriberActionBarItem(id: "dictionary.clear", label: "Clear", kind: .quiet, shortcut: .escape) {
                    marked = []
                },
                TranscriberActionBarItem(id: "dictionary.delete", label: "Delete…", kind: .destructive,
                                         spoken: DictionaryListLogic.bulkDeleteLabel(count: count)) {
                    deleteTargets = state.marked
                },
                TranscriberActionBarItem(id: "dictionary.tag", label: DictionaryListLogic.addTagTitle,
                                         spoken: DictionaryListLogic.bulkTagLabel(count: count)) {
                    isAddingTagToMarked = true
                },
                TranscriberActionBarItem(id: DictionaryListLogic.bulkThresholdItemID, label: DictionaryListLogic.setMatchTitle,
                                         shortcut: .returnKey,
                                         spoken: DictionaryListLogic.bulkThresholdLabel(count: count),
                                         help: DictionaryListLogic.matchTermExplanation,
                                         choices: presetActions(current: nil) {
                                             controller.setThreshold($0, forCustomWords: state.marked)
                                         }),
            ],
            onAsk: { controller.showMeetingChatWindow() },
            onActions: togglePanel,
            actionsShortcut: DictionaryShortcuts.actions
        )
        // On the bar rather than the Add tag button, so Command-K's Add tag opens it too.
        .transcriberTagPicker(isPresented: $isAddingTagToMarked, anchor: bulkTagAnchor, alignsTrailing: true, tags: [],
                         allTags: state.tagCounts.map(\.tag),
                         onAdd: { tag in controller.addTag(tag, toCustomWords: state.marked) },
                         onRemove: { _ in })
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
                emptyImportFocused = true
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
    /// True when the table cannot hold its three editable columns even with Match at its percent
    /// alone, so the row stacks Heard as above Write as and the whole Match percent.
    var isStacked = false
    let isSelected: Bool
    let isMarked: Bool
    let isHovered: Bool
    /// The search text, tinted wherever it appears in the word and its replacement.
    var searchTerms: [String] = []
    let focus: FocusState<DictionaryCell?>.Binding
    /// The column being edited in this row, drawn with its well even before its field focuses.
    let editingCell: DictionarySortKey?
    /// The stored word a rename would repeat, said inside this row's own plate.
    var takenWord: String? = nil
    var onOpenTaken: () -> Void = {}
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
    var showsTagsPanel = false
    var tagsPanelSections: () -> [TranscriberActionSection] = { [] }
    var onTagsPanelClose: () -> Void = {}
    let onTags: () -> Void
    let onMore: () -> Void
    let onAddTag: (String) -> Void
    let onRemoveTag: (String) -> Void
    @State private var tagAnchor = TranscriberMenuAnchorModel()
    /// The panel's anchor while a narrow window draws no Tags column.
    @State private var rowAnchor = TranscriberMenuAnchorModel()

    private func cell(_ column: DictionarySortKey) -> DictionaryCell {
        DictionaryCell(row: word.id, column: column)
    }

    /// Where the row's tag panels open: the Tags cell, or the row while no Tags column is drawn.
    private var tagsAnchor: TranscriberMenuAnchorModel {
        layout.shows(.tags) ? tagAnchor : rowAnchor
    }

    /// The word's tags on the shared Menu panel, under the trigger that asked for them, with the
    /// word's name at the left. The host gives the keyboard back as it closes.
    private func presentTagsPanel() {
        var sections = tagsPanelSections()
        if !sections.isEmpty { sections[0].title = DictionaryListLogic.tagsPanelTitle(for: word) }
        let anchor = tagsAnchor
        TranscriberMenuPanelHost.shared.present(
            TranscriberMenuPanelRequest(title: DictionaryListLogic.tagsPanelTitle(for: word), sections: sections,
                                        variant: .list, onClose: onTagsPanelClose),
            anchor: .list(trigger: anchor.screenFrame), parent: anchor.window)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            fields
            if let takenWord {
                DictionaryDuplicateLine(word: takenWord, leadingInset: isStacked ? 0 : DictionaryTable.selectionGutter, onOpen: onOpenTaken)
            }
        }
        // The cursor takes the selected plate; a marked word the lighter hover plate with its check
        // box, so the two read apart in bulk mode.
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovered || isMarked,
                                         radius: rem(TranscriberInlineTableMetrics.rowRadius)))
        .contentShape(Rectangle())
        .simultaneousGesture(SpatialTapGesture().onEnded { if hitsMark($0.location) { onToggleMark() } else { onClick() } })
        .onHover(perform: onHover)
        .transcriberMenuAnchor(rowAnchor)
        // On the row, not the Tags cell: a narrow window draws no cell, and an Add tag nothing
        // answers would leave the page's keys off.
        .transcriberTagPicker(isPresented: $isTagEditorPresented, anchor: tagsAnchor, attachesAnchor: false,
                         tags: word.tags, allTags: allTags, onAdd: onAddTag, onRemove: onRemoveTag)
        // A turn later the anchors have their frames, also for a page that opens on the panel.
        .onChange(of: showsTagsPanel, initial: true) { _, shows in
            if shows { DispatchQueue.main.async { presentTagsPanel() } }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(DictionaryTable.accessibilityLabel(word))
        .accessibilityValue(isMarked ? "Marked" : (isSelected ? "Focused" : ""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: "Edit tags", onTags)
        .accessibilityAction(named: isMarked ? "Deselect" : "Select", onToggleMark)
        .accessibilityAction(named: "More actions", onMore)
    }

    /// The box and the cells of both forms in one container, so a zoom or a narrower window moves
    /// each field instead of building it anew. Stacked, Heard as takes the first line, then Write
    /// as and the whole Match percent, so nothing is cut in squeezed columns.
    private var fields: some View {
        let columns: [DictionarySortKey] = isStacked ? [.word, .replacement, .threshold] : layout.columns.map(\.key)
        return TranscriberTableRowLayout(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            // Every row shows its box at rest, so marking needs no modifier key. The row's own
            // click reads it, see hitsMark, so the box draws only.
            DictionarySelectionToggle(isOn: isMarked, label: "Select \(word.word)", action: onToggleMark)
                .allowsHitTesting(false)
            ForEach(columns, id: \.self) { column in
                let place = rowPlace(of: column)
                cellView(column)
                    .frame(width: cellWidth(column), alignment: .leading)
                    .frame(maxWidth: place.fills ? .infinity : nil, alignment: .leading)
                    .transcriberTableRowPlace(place)
            }
        }
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.horizontalInset))
        .padding(.vertical, isStacked ? TranscriberTheme.spacing8 : 0)
        .frame(maxWidth: .infinity, minHeight: isStacked ? nil : rem(TranscriberInlineTableMetrics.rowHeight),
               alignment: .leading)
    }

    private func cellWidth(_ column: DictionarySortKey) -> CGFloat? {
        guard isStacked else { return layout.width(column) }
        return column == .threshold ? rem(DictionaryTable.percentMatchWidth) : nil
    }

    private func rowPlace(of column: DictionarySortKey) -> TranscriberTableRowPlace {
        guard isStacked else { return TranscriberTableRowPlace() }
        switch column {
        case .word:
            return TranscriberTableRowPlace(fills: true)
        case .replacement:
            // Write as starts under Heard as, past the check box.
            return TranscriberTableRowPlace(
                line: 1,
                leading: DictionaryBrowserMetrics.selectionWidth + rem(TranscriberInlineTableMetrics.columnGap),
                fills: true,
                above: TranscriberTheme.spacing8)
        case .threshold, .tags, .addedAt:
            return TranscriberTableRowPlace(line: 1)
        }
    }

    /// A check box that were its own button would also fire the row's simultaneous click, a plain
    /// click that clears every other mark, so the row decides from where the click landed.
    private func hitsMark(_ location: CGPoint) -> Bool {
        DictionaryListLogic.clickHitsMark(x: location.x, showsMarks: true,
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
                isInvalid: takenWord != nil,
                font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium),
                restingText: TranscriberSearchHighlightLogic.attributed(word.word, terms: searchTerms),
                accessibilityLabel: "Heard as",
                onSubmit: onSubmit,
                onTab: { onTab(cell(.word), $0) }
            )
            .help(word.word)
        case .replacement:
            HStack(spacing: 0) {
                TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: DictionaryBrowserMetrics.arrowGutterWidth, alignment: .leading)
                    .accessibilityHidden(true)
                TranscriberInlineTextCell(
                    placeholder: DictionaryTable.sameAsHeard,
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
                .help(word.replacement.flatMap { $0.isEmpty ? nil : $0 } ?? DictionaryTable.sameAsHeard)
            }
        case .threshold:
            DictionaryMatchCell(
                showsMeter: !isStacked && DictionaryTable.fits(.meter, columnWidth: layout.width(.threshold)),
                showsBand: !isStacked && DictionaryTable.fits(.band, columnWidth: layout.width(.threshold)),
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
            DictionaryTagsCell(tags: word.tags, columnWidth: layout.width(.tags), showsAdd: isHovered || isSelected,
                               isOpen: showsTagsPanel, onOpen: onTags, onRemove: onRemoveTag)
                .transcriberMenuAnchor(tagAnchor)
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
    var showsBand = true
    let threshold: Double
    let focus: FocusState<DictionaryCell?>.Binding
    let focusValue: DictionaryCell
    let isRowHovered: Bool
    @Binding var isPresented: Bool
    let onStep: (Int) -> Void
    let onSet: (Double) -> Void
    let onOpen: () -> Void
    let onTab: (Bool) -> Bool
    @State private var focusModality = TranscriberFocusModality.shared

    private var isFocused: Bool { focus.wrappedValue == focusValue }
    private var showsKeyboardFocus: Bool {
        TranscriberFocusModalityLogic.showsFocusRing(
            isFocused: isFocused,
            keyboardNavigation: focusModality.lastInput == .keyboard
        )
    }

    var body: some View {
        let spec = DictionaryTable.matchSpec(threshold: threshold, showsMeter: showsMeter)
        HStack(spacing: TranscriberTheme.spacing6) {
            if spec.showsMeter {
                TranscriberInlineMeter(progress: DictionaryTable.meterProgress(threshold))
            }
            Text(spec.percent)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
            HStack(spacing: TranscriberTheme.spacing4) {
                if showsBand {
                    // Never cut: the column drops the meter and then the word before it runs short.
                    // Left to share the line, a short word gets half of it and ends in dots.
                    Text(spec.band)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                        .fixedSize()
                }
                // The value opens its panel, and the caret says so at rest.
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .transcriberInlineCell(isPresented
            ? .open : TranscriberInlineCellState(isFocused: showsKeyboardFocus, isRowHovered: isRowHovered))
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
        .modifier(DictionaryMatchPanelHost(isPresented: $isPresented, threshold: threshold, onCommit: onSet))
        // A narrow column draws the percent alone, so the help names the band with it.
        .help(showsBand ? DictionaryListLogic.matchTermExplanation
              : "\(spec.percent), \(spec.band). \(DictionaryListLogic.matchTermExplanation)")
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
/// A word's Tags cell: removable chips with a trailing add while they stand whole in the column,
/// otherwise one count trigger that opens the full names in the keyboard-accessible panel.
struct DictionaryTagsCell: View {
    let tags: [String]
    /// The room of the column, or nil for a cell that is not in a table.
    var columnWidth: CGFloat? = nil
    let showsAdd: Bool
    /// True while the panel the count trigger opens shows.
    var isOpen = false
    let onOpen: () -> Void
    var onRemove: (String) -> Void = { _ in }

    var body: some View {
        Group {
            switch DictionaryListLogic.tagCell(tags: tags, columnWidth: columnWidth) {
            case .countButton:
                TranscriberTagGroup(tags: tags.map { TranscriberTagGroup.Tag(id: $0, label: $0) }, isOpen: isOpen,
                                    onOpen: onOpen)
                    .help(tags.joined(separator: ", "))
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
/// replacement. Return adds the word and keeps the row ready, Shift-Command-N focuses it.
struct DictionaryNewWordRow: View {
    let layout: TranscriberTableColumnLayout<DictionarySortKey>
    let leadingInset: CGFloat
    @Binding var draft: DictionaryEditDraft
    let focus: FocusState<DictionaryCell?>.Binding
    let onSubmit: () -> Void
    let onTab: (DictionaryCell, Bool) -> Bool
    var isWordInvalid = false
    var allTags: [String] = []
    /// True on a narrow page, where each field takes the full width under its own label.
    var isStacked = false
    @State private var isMatchPresented = false

    private func cell(_ column: DictionarySortKey) -> DictionaryCell {
        DictionaryCell(row: DictionaryTable.newRowID, column: column)
    }

    var body: some View {
        fields
            .accessibilityElement(children: .contain)
            .accessibilityLabel("New word")
    }

    /// The fields of both forms in one container, so a zoom or a narrower window moves each field
    /// instead of building it anew. Only the stacked form names its fields, only a row's columns
    /// hold the date badge.
    private var fields: some View {
        let gap = rem(TranscriberInlineTableMetrics.columnGap)
        let columns: [DictionarySortKey] = isStacked ? [.word, .replacement, .threshold, .tags]
            : layout.columns.map(\.key)
        // Stacked fields start at the plate's own text line.
        let inset = isStacked ? TranscriberInlineTableMetrics.horizontalInset + TranscriberInlineTableMetrics.cellInset
            : TranscriberInlineTableMetrics.horizontalInset
        return TranscriberTableRowLayout(spacing: gap) {
            if !isStacked && leadingInset > 0 {
                Color.clear.frame(width: max(leadingInset - gap, 0), height: 1)
            }
            ForEach(columns, id: \.self) { column in
                if isStacked, column == .word || column == .replacement {
                    stackedLabel(column.title)
                        .transcriberTableRowPlace(labelPlace(of: column))
                }
                let place = rowPlace(of: column)
                cellView(column)
                    .frame(width: isStacked ? nil : layout.width(column), alignment: .leading)
                    .frame(maxWidth: place.fills ? .infinity : nil, alignment: .leading)
                    .transcriberTableRowPlace(place)
            }
        }
        .padding(.horizontal, rem(inset))
        .padding(.top, isStacked ? TranscriberTheme.spacing12 : 0)
        .padding(.bottom, isStacked ? TranscriberTheme.spacing4 : 0)
        .frame(maxWidth: .infinity, minHeight: isStacked ? nil : rem(TranscriberInlineTableMetrics.rowHeight),
               alignment: .leading)
    }

    private func labelPlace(of column: DictionarySortKey) -> TranscriberTableRowPlace {
        column == .word ? TranscriberTableRowPlace(line: 0)
            : TranscriberTableRowPlace(line: 2, above: TranscriberTheme.spacing8)
    }

    /// Stacked, each text field takes a whole line under its label, and Match and Tags share the last.
    private func rowPlace(of column: DictionarySortKey) -> TranscriberTableRowPlace {
        guard isStacked else { return TranscriberTableRowPlace() }
        switch column {
        case .word:
            return TranscriberTableRowPlace(line: 1, fills: true, above: TranscriberTheme.spacing4)
        case .replacement:
            return TranscriberTableRowPlace(line: 3, fills: true, above: TranscriberTheme.spacing4)
        case .threshold:
            return TranscriberTableRowPlace(line: 4, above: TranscriberTheme.spacing8)
        case .tags, .addedAt:
            return TranscriberTableRowPlace(line: 4, fills: true)
        }
    }

    private func stackedLabel(_ title: String) -> some View {
        Text(title)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .accessibilityHidden(true)
    }

    // The empty row keeps its fields' hairline and dark well at rest, so it reads as fields to type
    // into on the lit plate.
    private var wordField: some View {
        TranscriberInlineTextCell(placeholder: "New word", text: $draft.word, focus: focus, focusValue: cell(.word),
                             isRowHovered: true, isInvalid: isWordInvalid,
                             font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium),
                             accessibilityLabel: "New word, heard as",
                             onSubmit: onSubmit, onTab: { onTab(cell(.word), $0) })
            .background(TranscriberTheme.backgroundBase, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }

    private var replacementField: some View {
        TranscriberInlineTextCell(placeholder: "Write as", text: $draft.replacement, focus: focus,
                             focusValue: cell(.replacement), isRowHovered: true,
                             accessibilityLabel: "New word, write as",
                             onSubmit: onSubmit, onTab: { onTab(cell(.replacement), $0) })
            .background(TranscriberTheme.backgroundBase, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }

    /// The new word's match, with the same panel as the words below it.
    private func matchButton(showsBand: Bool) -> some View {
        let spec = DictionaryTable.matchSpec(threshold: draft.threshold, showsMeter: false)
        return Button { isMatchPresented = true } label: {
            TranscriberButtonLabel(showsBand ? "\(spec.percent) \(spec.band)" : spec.percent, size: .compact,
                                   trailing: .caretDown)
        }
        .buttonStyle(.transcriber(.secondary, size: .compact))
        .fixedSize()
        .modifier(DictionaryMatchPanelHost(isPresented: $isMatchPresented, threshold: draft.threshold,
                                           onCommit: { draft.threshold = $0 }))
        .help(DictionaryListLogic.createRowMatchHelp)
        .accessibilityLabel("Match \(spec.percent), \(spec.band)")
    }

    @ViewBuilder
    private func cellView(_ column: DictionarySortKey) -> some View {
        switch column {
        case .word:
            wordField
        case .replacement:
            HStack(spacing: 0) {
                if !isStacked {
                    TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .frame(width: DictionaryBrowserMetrics.arrowGutterWidth, alignment: .leading)
                        .accessibilityHidden(true)
                }
                replacementField
            }
        case .threshold:
            matchButton(showsBand: isStacked || DictionaryTable.fits(.band, columnWidth: layout.width(.threshold)))
        case .tags:
            DictionaryDraftTagsCell(tags: $draft.tags, allTags: allTags)
        case .addedAt:
            TranscriberBadge(text: DictionaryListLogic.newRowBadge)
                .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
        }
    }
}

/// The new word's tags, held in the draft until the word is added.
private struct DictionaryDraftTagsCell: View {
    @Binding var tags: [String]
    let allTags: [String]
    @State private var isAdding = false
    @State private var anchor = TranscriberMenuAnchorModel()

    var body: some View {
        Group {
            if tags.isEmpty {
                Button {
                    isAdding = true
                } label: {
                    HStack(spacing: TranscriberTheme.spacing4) {
                        TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
                            .accessibilityHidden(true)
                        Text(DictionaryListLogic.addTagTitle)
                    }
                    .font(TranscriberTheme.captionMedium())
                    .padding(.horizontal, TranscriberTheme.spacing8)
                }
                .buttonStyle(.transcriber(.quiet, size: .compact))
                .fixedSize()
            } else {
                DictionaryTagsCell(tags: tags, showsAdd: true, onOpen: { isAdding = true },
                                   onRemove: { tag in tags.removeAll { $0 == tag } })
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .transcriberTagPicker(isPresented: $isAdding, anchor: anchor, tags: tags, allTags: allTags,
                         onAdd: { tag in
                             if !tags.contains(where: { $0.lowercased() == tag.lowercased() }) { tags.append(tag) }
                         },
                         onRemove: { tag in tags.removeAll { $0 == tag } })
    }
}

// MARK: - 13b. DUPLICATE LINE
/// Why a new or renamed word cannot be saved, under its row, with the way to the stored one.
private struct DictionaryDuplicateLine: View {
    let word: String
    let leadingInset: CGFloat
    let onOpen: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.destructiveText)
                .accessibilityHidden(true)
            Text(DictionaryListLogic.duplicateMessage(for: word))
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.destructiveText)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onOpen) {
                TranscriberButtonLabel(DictionaryListLogic.openWordTitle, size: .compact)
            }
            .buttonStyle(.transcriber(.secondary, size: .compact))
            .fixedSize()
        }
        .padding(.leading, leadingInset + rem(TranscriberInlineTableMetrics.horizontalInset)
            + rem(TranscriberInlineTableMetrics.cellInset))
        .padding(.trailing, rem(TranscriberInlineTableMetrics.horizontalInset))
        .padding(.bottom, TranscriberTheme.spacing6)
        .frame(maxWidth: .infinity, alignment: .leading)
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
                .frame(width: DictionaryRowMetrics.iconBoxSize, height: DictionaryRowMetrics.iconBoxSize)
                .accessibilityHidden(true)
            HStack(spacing: DictionaryViewMetrics.rowSpacing) {
                // The pair reads as a table row does: what was heard leads, what gets written follows.
                Text(suggestion.observed)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall, label: "becomes")
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Text(suggestion.replacement)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                Text(detailText)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.listAsh)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: TranscriberTheme.spacing8)
            Button {
                controller.acceptDictionarySuggestion(id: suggestion.id)
            } label: {
                TranscriberButtonLabel("Add", size: .compact)
            }
            .buttonStyle(.transcriber(.secondary, size: .compact))
            .help("Add correction")
            .accessibilityLabel("Add correction")
            Button {
                controller.dismissDictionarySuggestion(id: suggestion.id)
            } label: {
                TranscriberButtonLabel("Dismiss", size: .compact)
            }
            .buttonStyle(.transcriber(.quiet, size: .compact))
            .help("Dismiss correction")
            .accessibilityLabel("Dismiss correction")
        }
        .padding(.horizontal, DictionaryViewMetrics.rowHorizontalInset)
        .frame(maxWidth: .infinity, minHeight: rem(TranscriberListMetrics.rowHeight), alignment: .leading)
    }

    private var detailText: String {
        var parts = ["Seen \(suggestion.occurrenceCount)x"]
        if !suggestion.appDisplayName.isEmpty {
            parts.append(suggestion.appDisplayName)
        }
        return parts.joined(separator: " · ")
    }
}

// MARK: - 15. MATCH PANEL
/// The value a match panel holds while it is open. It is saved once as the panel closes, or at once
/// on a preset, so a drag is one change to the dictionary instead of one per step.
@MainActor
@Observable
final class DictionaryMatchDraft {
    private(set) var value: Double
    var percentText: String

    init(_ value: Double) {
        let clamped = Self.clamp(value)
        self.value = clamped
        percentText = Self.percentString(for: clamped)
    }

    func set(_ value: Double) {
        self.value = Self.clamp(value)
        percentText = Self.percentString(for: self.value)
    }

    /// Reads a percent typed but not yet submitted. Text that is no number goes back to the value.
    @discardableResult
    func settle() -> Double {
        let typed = percentText
            .replacingOccurrences(of: "%", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        set(Double(typed).map { $0 / 100 } ?? value)
        return value
    }

    static func clamp(_ value: Double) -> Double {
        min(max(value, CustomWord.thresholdRange.lowerBound), CustomWord.thresholdRange.upperBound)
    }

    private static func percentString(for value: Double) -> String {
        "\(Int((value * 100).rounded()))"
    }
}

/// Opens the match panel on the app's floating panel surface under the view it is attached to.
private struct DictionaryMatchPanelHost: ViewModifier {
    @Binding var isPresented: Bool
    let threshold: Double
    let onCommit: (Double) -> Void
    @State private var anchor = TranscriberMenuAnchorModel()
    @State private var draft: DictionaryMatchDraft?

    func body(content: Content) -> some View {
        content
            .transcriberMenuAnchor(anchor)
            .onChange(of: isPresented, initial: true) { _, show in
                if show {
                    // A turn later the anchor has its frame, also for a row that was just scrolled in.
                    DispatchQueue.main.async { present() }
                } else if let draft {
                    self.draft = nil
                    onCommit(draft.settle())
                    TranscriberCustomPanelHost.shared.close(notify: false)
                }
            }
    }

    private func present() {
        guard isPresented, draft == nil else { return }
        let draft = DictionaryMatchDraft(threshold)
        self.draft = draft
        TranscriberCustomPanelHost.shared.present(width: DictionaryMatchPanel.width,
                                                  anchor: .list(trigger: anchor.screenFrame), parent: anchor.window,
                                                  onDismiss: {
            // Saved here as well, for a row that scrolled out of the list under its open panel.
            self.draft = nil
            onCommit(draft.settle())
            isPresented = false
        }) {
            DictionaryMatchPanel(draft: draft, onCommit: onCommit)
        }
    }
}

/// The match panel: the exact percent as a field, the slider and the three presets.
private struct DictionaryMatchPanel: View {
    /// In points at 100 percent. The panel surface applies the zoom.
    static let width: CGFloat = 260

    @Bindable var draft: DictionaryMatchDraft
    let onCommit: (Double) -> Void
    @FocusState private var percentFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            HStack {
                Text(DictionaryListLogic.matchTerm + " threshold")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Spacer()
                HStack(spacing: TranscriberTheme.spacing4) {
                    TextField("", text: $draft.percentText)
                        .textFieldStyle(.plain)
                        .focused($percentFocused)
                        .transcriberField("85", value: draft.percentText, isFocused: percentFocused,
                                     font: .system(size: TranscriberTheme.textSize(DictionaryRowMetrics.percentTextSize), weight: .medium, design: .monospaced),
                                     accessibilityLabel: "Threshold percent", chrome: .bare)
                        .dictionaryFieldWell()
                        .frame(width: DictionaryRowMetrics.percentColumnWidth)
                        .onSubmit { onCommit(draft.settle()) }
                    Text("%")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }

            TranscriberSlider(
                value: Binding(
                    get: { draft.value },
                    set: { draft.set($0) }
                ),
                in: CustomWord.thresholdRange,
                marks: DictionaryThresholdPreset.allCases.map { TranscriberSliderMark(value: $0.value, title: $0.name) },
                label: "Matching threshold",
                valueLabel: { "\(DictionaryListLogic.percentLabel($0)), \(DictionaryListLogic.bandChip(for: $0))" },
                step: 0.01,
                trackWidth: 200
            )

            HStack(spacing: TranscriberTheme.spacing6) {
                ForEach(DictionaryThresholdPreset.allCases.reversed()) { preset in
                    let isOn = DictionaryThresholdPreset.matches(draft.value) == preset
                    Button {
                        draft.set(preset.value)
                        onCommit(draft.value)
                    } label: {
                        TranscriberButtonLabel("\(preset.name) \(Int((preset.value * 100).rounded()))", size: .compact)
                    }
                    .buttonStyle(.transcriber(isOn ? .primary : .secondary, size: .compact))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }

            Text(DictionaryListLogic.matchTermExplanation + " The arrow keys step by one on the Match cell.")
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(TranscriberTheme.spacing16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 16. PLACE OF A PAGE WITHOUT ROWS
/// What the list scrolls to so that a row clears the pinned headings.
private struct DictionaryScrollAnchor: Hashable {
    let row: UUID
}

private extension View {
    /// The place `transcriberEmptyPlacement` gives a block, for one that shares its scroll view with
    /// the Suggestions part above it: the middle at 45 percent of the `free` height under that part
    /// and at least 48 points above it. A lower window scrolls.
    func dictionaryEmptyPlacement(free: CGFloat) -> some View {
        let height = max(free, 0).rounded(.down)
        let share = 2 * TranscriberEmptyPlacementLogic.centre
        return padding(.horizontal, TranscriberTheme.spacing24)
            .padding(.vertical, rem(TranscriberEmptyPlacementLogic.minimumTop))
            .frame(maxWidth: .infinity, minHeight: height * share)
            .padding(.bottom, height * (1 - share))
    }
}

// MARK: - 17. FIELD WELL
extension View {
    /// The resting box of a text field in the Dictionary: the raised fill and the strong field
    /// edge, drawn the same whether the field is focused or not. Raycast marks focus with the
    /// caret alone, so a bare field gets this box instead of the boxed chrome's focus ring.
    func dictionaryFieldWell() -> some View {
        padding(.horizontal, TranscriberTheme.spacing8)
            .frame(minHeight: TranscriberTheme.controlHeight)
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
/// Unzoomed lengths for the dictionary page's row rhythm. The theme applies the
/// window zoom when it reads a length.
private enum DictionaryViewMetrics {
    static var rowSpacing: CGFloat { rem(10) }
    static var rowHorizontalInset: CGFloat { rem(10) }
}
