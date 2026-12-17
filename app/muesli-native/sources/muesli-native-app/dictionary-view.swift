// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import MuesliCore
import UniformTypeIdentifiers

// MARK: - 2. DICTIONARY ROW METRICS
private enum DictionaryRowMetrics {
    static var thresholdWidth: CGFloat { rem(76) }
    static var hoverButtonSize: CGFloat { rem(22) }
    static var fieldMaxWidth: CGFloat { rem(200) }
    static var inset: CGFloat { rem(10) }
    static var spacing: CGFloat { rem(10) }
}

enum DictionaryFocus: Hashable {
    case word, replacement
}

// MARK: - 3. DICTIONARY VIEW
/// The dictionary as a Raycast list: the plain search bar with one scope chip for the filters and
/// the sort, a compact Suggestions section, one 36 point line per word and the action bar. Return
/// edits a word in place, Command-K lists everything a word can do, and Command or Shift clicks
/// mark several words for the bulk bar.
struct DictionaryView: View {
    let appState: AppState
    let controller: MuesliController

    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.muesliPresetSearch) private var presetSearch
    @ObservedObject private var browser = DictionaryBrowserState.shared
    @State private var selection: UUID?
    @State private var marked: Set<UUID> = []
    @State private var anchor: UUID?
    @State private var scrollTarget: UUID?
    @State private var panel = MuesliActionPanelState()
    @State private var draft: DictionaryEditDraft?
    @State private var toast: String?
    @State private var toastGeneration = 0
    @State private var tagEditorTarget: UUID?
    @State private var isAddingTagToMarked = false
    @State private var deleteTargets: Set<UUID> = []
    @State private var isShowingAccessibilityPrompt = false
    @State private var suggestionLimit = DictionaryListLogic.suggestionPageSize
    /// The copy a Duplicate just made; Escape on its editor removes it again, so a cancelled
    /// duplicate never leaves a twin behind.
    @State private var duplicateID: UUID?
    @FocusState private var focus: DictionaryFocus?
    @FocusState private var searchFocused: Bool

    /// The row id of a word that is not stored yet.
    private static let newRowID = UUID(uuidString: "00000000-0000-0000-0000-00000000FFFF")!

    /// Everything the keyboard, the panel, the rows and the bar read from one render.
    private struct ListState {
        let words: [CustomWord]
        let shown: [CustomWord]
        let order: [UUID]
        let selection: UUID?
        let item: CustomWord?
        let marked: Set<UUID>
        let tagCounts: [DictionaryTagCount]
        let root: [MuesliActionSection]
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

    var body: some View {
        let state = listState
        return dialogs(behaviors(content(state), state: state), state: state)
    }

    private func content(_ state: ListState) -> some View {
        VStack(spacing: 0) {
            searchRow(state)
            listArea(state)
                .overlay(alignment: .bottomTrailing) {
                    if panel.isOpen { panelOverlay(state.root) }
                }
            if !state.marked.isEmpty {
                bulkBar(state)
            } else {
                MuesliActionBar(
                    title: "Dictionary",
                    detail: barDetail(state),
                    toast: toast,
                    secondaryLabel: draft == nil ? "Add word" : nil,
                    secondaryShortcut: draft == nil ? DictionaryShortcuts.add : nil,
                    onSecondary: startAdding,
                    primaryLabel: draft != nil ? "Save" : (state.item == nil ? nil : "Edit word"),
                    onPrimary: {
                        if draft != nil { saveDraft(state) } else if let item = state.item { beginEditing(item) }
                    },
                    onActions: togglePanel
                )
            }
        }
        .background(MuesliTheme.backgroundBase)
    }

    private func behaviors(_ view: some View, state: ListState) -> some View {
        view
            .muesliKeyMonitor(isActive: deleteTargets.isEmpty && !isShowingAccessibilityPrompt
                              && tagEditorTarget == nil && !isAddingTagToMarked) { command, _ in
                handle(command, state: state)
            }
            .background(
                DictionarySelectAllMonitor(isActive: deleteTargets.isEmpty && !isShowingAccessibilityPrompt
                                           && tagEditorTarget == nil && !isAddingTagToMarked) { focus, fieldIsEmpty in
                    // With the panel open its query field holds the keyboard, so an empty query
                    // lets Command-A mark the words as the panel's key cap says.
                    guard DictionaryListLogic.selectAllApplies(focus: focus, fieldIsEmpty: fieldIsEmpty, isEditing: draft != nil),
                          !state.order.isEmpty else { return false }
                    selectAllShown(state)
                    panel.close()
                    return true
                }
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
            )
            .onChange(of: state.order) { previous, current in
                selection = MuesliListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
            }
            .onChange(of: browser.query.search) { _, _ in selection = nil }
            .onChange(of: panel.isOpen) { _, open in
                if !open && draft == nil { searchFocused = true }
            }
            .onChange(of: panel.query) { _, _ in panel.selection = nil }
            .onAppear {
                controller.reconcilePendingDictionaryCorrectionAccessibilityEnable()
                searchFocused = true
                if let presetSearch { browser.query.search = presetSearch }
                applyOpenState(state)
                if openPanelOnAppear == .actions { panel.open() }
            }
            .onDisappear { panel.close() }
    }

    private func applyOpenState(_ state: ListState) {
        switch browser.openState {
        case .none:
            break
        case .editing(let id):
            if let word = state.words.first(where: { $0.id == id }) { beginEditing(word) }
        case .marked(let ids):
            marked = ids
            selection = state.order.first { ids.contains($0) }
            anchor = selection
        }
    }

    // MARK: - 4. SEARCH BAR

    private func searchRow(_ state: ListState) -> some View {
        MuesliSearchBar(DictionaryListLogic.searchPlaceholder(total: state.words.count), text: $browser.query.search,
                        isFocused: $searchFocused, accessibilityLabel: "Search words and replacements",
                        accessibilityIdentifier: "dictionary.search") {
            Menu {
                scopeMenu(state)
            } label: {
                MuesliScopeChipLabel(title: DictionaryListLogic.scopeLabel(browser.query, tagCounts: state.tagCounts))
            }
            .muesliScopeChip()
            .help("Filter by replacement, threshold or tag, and sort. Sorted \(browser.query.sort.title.lowercased()).")
            if DictionaryListLogic.hasFilters(browser.query) {
                // One click back to every word, as the chip's own menu needs two.
                Button {
                    browser.query.clearFilters()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: rem(9), weight: .bold))
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .frame(width: rem(22), height: rem(22))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.muesli(.quiet))
                .help("Clear filters")
                .accessibilityLabel("Clear filters")
            }
        }
    }

    @ViewBuilder
    private func scopeMenu(_ state: ListState) -> some View {
        Section("Show") {
            ForEach(DictionaryReplacementFilter.allCases) { filter in
                choice(filter.title, on: browser.query.replacement == filter) { browser.query.replacement = filter }
            }
        }
        Section("Threshold") {
            ForEach(DictionaryThresholdFilter.allCases) { filter in
                choice(filter.title, on: browser.query.threshold == filter) { browser.query.threshold = filter }
            }
        }
        Section("Tag") {
            let shownTag = DictionaryBrowser.displayedTagFilter(browser.query.tag, tagCounts: state.tagCounts)
            choice("All tags", on: shownTag == .all) { browser.query.tag = .all }
            choice("Untagged", on: shownTag == .untagged) { browser.query.tag = .untagged }
            ForEach(state.tagCounts, id: \.tag) { entry in
                choice("\(entry.tag) (\(entry.count))", on: shownTag == .tag(entry.tag)) { browser.query.tag = .tag(entry.tag) }
            }
        }
        Section("Sort") {
            ForEach(DictionarySort.allCases) { sort in
                choice(sort.title, on: browser.query.sort == sort) { browser.query.sort = sort }
            }
        }
        if DictionaryListLogic.hasFilters(browser.query) {
            Divider()
            Button("Clear filters") { browser.query.clearFilters() }
        }
    }

    private func choice(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if on {
                Label(title, systemImage: "checkmark")
            } else {
                Text(title)
            }
        }
    }

    // MARK: - 5. LIST

    private func listArea(_ state: ListState) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    suggestionsSection
                    if state.words.isEmpty && draft?.isNew != true {
                        MuesliEmptyState(symbol: "character.book.closed", title: "No custom words yet",
                                         detail: "Add names, brands and terms that transcription gets wrong.") {
                            Button(action: startAdding) {
                                HStack(spacing: rem(6)) {
                                    Text("Add word")
                                    MuesliShortcutHint(shortcut: DictionaryShortcuts.add)
                                }
                                .font(MuesliTheme.font(size: 12, weight: .medium))
                                .padding(.horizontal, MuesliTheme.spacing12)
                                .frame(height: rem(28))
                            }
                            .buttonStyle(.muesli(.secondary))
                            Button(action: importDictionary) {
                                HStack(spacing: rem(6)) {
                                    Text("Import dictionary…")
                                    MuesliShortcutHint(shortcut: DictionaryShortcuts.importFile)
                                }
                                .font(MuesliTheme.font(size: 12))
                                .foregroundStyle(MuesliTheme.textSecondary)
                                .padding(.horizontal, MuesliTheme.spacing12)
                                .frame(height: rem(28))
                            }
                            .buttonStyle(.muesli(.quiet))
                            .disabled(appState.dictionaryFileOperation != nil)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, rem(64))
                    } else {
                        wordsHeader(state)
                        if let draft, draft.isNew {
                            editRow(draft)
                                .id(Self.newRowID)
                        }
                        if state.shown.isEmpty && !state.words.isEmpty {
                            DictionaryFilterEmptyState { browser.query.clearFilters() }
                        }
                        ForEach(state.shown) { word in
                            wordRow(word, state: state)
                                .id(word.id)
                        }
                    }
                }
                .padding(.horizontal, rem(6))
                .padding(.top, rem(4))
                .padding(.bottom, rem(12))
            }
            .onChange(of: scrollTarget) { _, target in
                guard let target else { return }
                proxy.scrollTo(target)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func wordsHeader(_ state: ListState) -> some View {
        HStack {
            Text("Words")
            Spacer(minLength: rem(8))
            Text(DictionaryListLogic.headerCount(visible: state.shown.count, total: state.words.count))
                .monospacedDigit()
        }
        .font(MuesliTheme.metadata())
        .foregroundStyle(MuesliTheme.listAsh)
        .padding(.horizontal, rem(10))
        .padding(.top, rem(10))
        .padding(.bottom, rem(3))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func wordRow(_ word: CustomWord, state: ListState) -> some View {
        if let draft, draft.id == word.id {
            editRow(draft)
        } else {
            DictionaryWordRow(
                word: word,
                isSelected: state.selection == word.id,
                isMarked: state.marked.contains(word.id),
                showsMarks: !state.marked.isEmpty,
                highlight: DictionaryListLogic.highlightTerms(browser.query.search),
                isTagEditorPresented: Binding(
                    get: { tagEditorTarget == word.id },
                    set: { if !$0 { tagEditorTarget = nil } }
                ),
                allTags: state.tagCounts.map(\.tag),
                onClick: { click(word.id, state: state) },
                onToggleMark: { toggleMark(word.id) },
                onEdit: { beginEditing(word) },
                onTags: {
                    selection = word.id
                    tagEditorTarget = word.id
                },
                onMore: {
                    selection = word.id
                    if !panel.isOpen { togglePanel() }
                },
                onAddTag: { controller.addTag($0, toCustomWords: [word.id]) },
                onRemoveTag: { controller.removeTag($0, fromCustomWords: [word.id]) }
            )
            .muesliItemContextMenu(
                itemID: word.id.uuidString,
                title: word.word,
                sections: [MuesliActionSection(id: "word", title: word.word, actions: itemActions(word))],
                onSelect: { selection = word.id },
                onClose: { if draft == nil { searchFocused = true } }
            )
        }
    }

    private func editRow(_ current: DictionaryEditDraft) -> some View {
        DictionaryEditRow(
            draft: Binding(get: { draft ?? current }, set: { draft = $0 }),
            focus: $focus,
            onSave: { saveDraft(listState) },
            onCancel: cancelDraft
        )
    }

    // MARK: - 6. SUGGESTIONS

    @ViewBuilder
    private var suggestionsSection: some View {
        let suggestions = appState.config.dictionarySuggestions
        // The section is one quiet line until muesli has a correction to offer.
        if !suggestions.isEmpty {
            MuesliListSectionHeader(title: "Suggestions")
        }
        HStack(spacing: rem(10)) {
            Image(systemName: "text.badge.checkmark")
                .font(.system(size: rem(12), weight: .medium))
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(15), height: rem(15))
                .accessibilityHidden(true)
            // Gray and without its explanation, so the switch stays findable without outweighing
            // the words; the explanation lives in the help text and the VoiceOver hint.
            Text("Dictionary suggestions")
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
                .accessibilityHidden(true)
            Spacer(minLength: rem(8))
            Toggle(
                "Dictionary suggestions",
                isOn: Binding(
                    get: { appState.config.enableDictionaryCorrectionPrompts },
                    set: { handleDictionaryCorrectionPromptsToggle($0) }
                )
            )
            .toggleStyle(.muesliSwitch)
            .labelsHidden()
            .controlSize(MuesliTheme.controlSize(.mini))
            .accessibilityHint("Briefly reads focused app text after dictation to detect corrections.")
            .featureTourTarget(.dictionarySuggestions)
        }
        .padding(.horizontal, rem(10))
        .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.rowHeight), alignment: .leading)
        .help("Briefly reads focused app text after dictation to detect corrections")
        ForEach(Array(suggestions.prefix(suggestionLimit)), id: \.id) { suggestion in
            DictionarySuggestionRow(suggestion: suggestion, controller: controller)
        }
        if suggestions.count > suggestionLimit {
            Button {
                suggestionLimit += DictionaryListLogic.suggestionPageSize
            } label: {
                Text("Show \(min(DictionaryListLogic.suggestionPageSize, suggestions.count - suggestionLimit)) more of \(suggestions.count)")
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .padding(.horizontal, rem(10))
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
        if let draft, draft.id != id { saveDraft(state) }
        let next = DictionaryListLogic.clicked(id, command: flags.contains(.command), shift: flags.contains(.shift),
                                               marked: state.marked, anchor: anchor ?? state.selection, order: state.order)
        marked = next.marked
        anchor = next.anchor
        selection = id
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

    private func beginEditing(_ word: CustomWord) {
        panel.close()
        switch DictionaryListLogic.editorHandoff(from: draft, opening: word.id) {
        case .keep: return
        case .save: saveDraft(listState)
        case .discard: cancelDraft()
        case .none: break
        }
        marked = []
        selection = word.id
        scrollTarget = word.id
        draft = DictionaryEditDraft(editing: word)
    }

    private func startAdding() {
        panel.close()
        marked = []
        draft = DictionaryEditDraft()
        scrollTarget = Self.newRowID
    }

    private func saveDraft(_ state: ListState) {
        guard let current = draft else { return }
        guard current.canSave else {
            showToast("Type a word first")
            return
        }
        let original = current.id.flatMap { id in state.words.first { $0.id == id } }
        if let word = current.committed(original: original, now: Date()) {
            if current.isNew {
                controller.addCustomWord(word)
                browser.query.clearFilters()
                showToast("Added \(word.word)")
            } else {
                controller.updateCustomWord(word)
                showToast("Saved \(word.word)")
            }
            selection = word.id
            scrollTarget = word.id
        } else if let copy = duplicateID, current.id == copy {
            // An unchanged copy is an exact twin of its source, which the dictionary would
            // refuse from the command line, so it goes as it would on Escape.
            controller.removeCustomWords(ids: [copy])
        }
        duplicateID = nil
        draft = nil
        searchFocused = true
    }

    private func cancelDraft() {
        if let copy = duplicateID, draft?.id == copy {
            controller.removeCustomWords(ids: [copy])
        }
        duplicateID = nil
        draft = nil
        searchFocused = true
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

    private func handle(_ command: MuesliListCommand, state: ListState) -> Bool {
        if MuesliContextMenuCoordinator.isAnyOpen { return false }
        if panel.isOpen { return handlePanel(command, root: state.root) }
        let outcome = DictionaryListLogic.outcome(for: command, isEditing: draft != nil, hasMarked: !state.marked.isEmpty,
                                                  hasQuery: !browser.query.search.isEmpty, hasRows: !state.order.isEmpty)
        switch outcome {
        case .moveUp, .moveDown:
            let next = MuesliListSelection.moved(state.selection, in: state.order, by: outcome == .moveUp ? -1 : 1)
            selection = next
            scrollTarget = next
            return true
        case .edit:
            guard let item = state.item else { return false }
            beginEditing(item)
            return true
        case .save:
            saveDraft(state)
            return true
        case .cancelEdit:
            cancelDraft()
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
            return MuesliSecondaryClickRegistry.shared.trigger(itemID: current.uuidString)
        case .action(let shortcut):
            guard let action = MuesliActionPanelLogic.action(for: shortcut, in: state.root) else { return false }
            run(action)
            return true
        case .ignore:
            return false
        }
    }

    private func handlePanel(_ command: MuesliListCommand, root: [MuesliActionSection]) -> Bool {
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return true
        case .activate:
            let current = panel.selectedID(root: root)
            if let action = MuesliActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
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
            guard let action = MuesliActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
            run(action)
            return true
        }
    }

    /// Opens or closes the panel. An open editor saves first, so the panel acts on the stored word;
    /// a word left empty stays open with its toast instead.
    private func togglePanel() {
        if panel.isOpen {
            panel.close()
            return
        }
        if let current = draft {
            guard current.canSave else {
                showToast("Type a word first")
                return
            }
            saveDraft(listState)
        }
        panel.open()
    }

    private func run(_ action: MuesliAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    private func panelOverlay(_ root: [MuesliActionSection]) -> some View {
        ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            MuesliActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: run
            )
            .padding(.trailing, rem(8))
            .padding(.bottom, rem(6))
        }
    }

    // MARK: - 9. ACTIONS

    private func actionSections(item: CustomWord?, marked: Set<UUID>, words: [CustomWord], shown: [UUID]) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if !marked.isEmpty {
            sections.append(MuesliActionSection(id: "marked", title: "\(marked.count) selected",
                                                actions: markedActions(marked, cursor: item, shown: shown)))
        } else if let item {
            sections.append(MuesliActionSection(id: "word", title: item.word, actions: itemActions(item)))
        }
        sections.append(MuesliActionSection(id: "screen", title: "Dictionary",
                                            actions: screenActions(hasWords: !words.isEmpty, shown: shown, marked: marked)))
        return sections
    }

    private func presetActions(current: Double?, apply: @escaping (Double) -> Void) -> [MuesliActionSection] {
        let selected = current.flatMap(DictionaryThresholdPreset.matches)
        return [MuesliActionSection(id: "threshold-presets", actions: DictionaryThresholdPreset.allCases.map { preset in
            MuesliAction(id: "threshold-\(preset.id)", title: preset.title,
                         symbol: preset == selected ? "checkmark" : "gauge.with.dots.needle.50percent") {
                apply(preset.value)
                showToast("Threshold set to \(preset.name), \(DictionaryListLogic.percentLabel(preset.value))")
            }
        })]
    }

    /// The panel actions of one word, offered again on a right click.
    private func itemActions(_ word: CustomWord) -> [MuesliAction] {
        var threshold = presetActions(current: word.matchingThreshold) { controller.setThreshold($0, forCustomWords: [word.id]) }
        threshold.append(MuesliActionSection(id: "threshold-custom", actions: [
            MuesliAction(id: "threshold-custom", title: "Custom threshold…", symbol: "slider.horizontal.3") { beginEditing(word) },
        ]))
        return [
            MuesliAction(id: "edit", title: "Edit word", symbol: "pencil") { beginEditing(word) },
            MuesliAction(id: "threshold", title: "Set threshold…", symbol: "gauge.with.dots.needle.50percent",
                         shortcut: DictionaryShortcuts.threshold, children: threshold),
            MuesliAction(id: "tags", title: "Edit tags…", symbol: "tag", shortcut: DictionaryShortcuts.tags) {
                selection = word.id
                tagEditorTarget = word.id
            },
        ] + tagActions(for: word) + [
            MuesliAction(id: "duplicate", title: "Duplicate", symbol: "plus.square.on.square", shortcut: DictionaryShortcuts.duplicate) {
                guard let copyID = controller.duplicateCustomWord(id: word.id),
                      let copy = appState.config.customWords.first(where: { $0.id == copyID }) else { return }
                beginEditing(copy)
                duplicateID = copyID
            },
            MuesliAction(id: "select", title: "Select", symbol: "checkmark.circle", shortcut: DictionaryShortcuts.select) {
                toggleMark(word.id)
            },
            MuesliAction(id: "delete", title: "Delete word…", symbol: "trash", shortcut: DictionaryShortcuts.delete,
                         role: .destructive) {
                deleteTargets = [word.id]
            },
        ]
    }

    private func markedActions(_ ids: Set<UUID>, cursor: CustomWord?, shown: [UUID]) -> [MuesliAction] {
        var actions: [MuesliAction] = []
        // The cursor word stays one key from joining or leaving the marks, so the keyboard can
        // build a selection word by word.
        if let cursor {
            let isMarked = ids.contains(cursor.id)
            actions.append(MuesliAction(id: "marked-toggle", title: isMarked ? "Deselect \(cursor.word)" : "Select \(cursor.word)",
                                        symbol: isMarked ? "circle" : "checkmark.circle", shortcut: DictionaryShortcuts.select) {
                toggleMark(cursor.id)
            })
        }
        if ids.count < shown.count {
            actions.append(selectAllAction(shown))
        }
        return actions + [
            MuesliAction(id: "marked-threshold", title: "Set threshold…", symbol: "gauge.with.dots.needle.50percent",
                         shortcut: DictionaryShortcuts.threshold,
                         children: presetActions(current: nil) { controller.setThreshold($0, forCustomWords: ids) }),
            MuesliAction(id: "marked-tag", title: "Add tag", symbol: "tag", shortcut: DictionaryShortcuts.tags,
                         children: addTagSections(existing: allTagNames(), excluding: []) { tag in
                             controller.addTag(tag, toCustomWords: ids)
                             showToast("Tagged \(ids.count == 1 ? "1 word" : "\(ids.count) words") \(tag)")
                         } onNew: { isAddingTagToMarked = true }),
            MuesliAction(id: "marked-delete", title: "Delete \(ids.count == 1 ? "1 word" : "\(ids.count) words")…",
                         symbol: "trash", shortcut: DictionaryShortcuts.delete, role: .destructive) {
                deleteTargets = ids
            },
            MuesliAction(id: "marked-clear", title: "Clear selection", symbol: "xmark.circle") { marked = [] },
        ]
    }

    private func allTagNames() -> [String] {
        DictionaryBrowser.tagCounts(in: appState.config.customWords).map(\.tag)
    }

    /// The tag pages of the panel: every existing tag a word does not carry, then a new one.
    private func addTagSections(existing: [String], excluding carried: [String], apply: @escaping (String) -> Void,
                                onNew: @escaping () -> Void) -> [MuesliActionSection] {
        let taken = Set(carried.map { $0.lowercased() })
        let choices = existing.filter { !taken.contains($0.lowercased()) }.map { tag in
            MuesliAction(id: DictionaryActionIDs.addTag(tag), title: tag, symbol: "tag") { apply(tag) }
        }
        return (choices.isEmpty ? [] : [MuesliActionSection(id: "add-tag-existing", actions: choices)]) + [
            MuesliActionSection(id: "add-tag-create-section", actions: [
                MuesliAction(id: DictionaryActionIDs.newTag, title: "New tag…", symbol: "plus", perform: onNew),
            ]),
        ]
    }

    /// Add and remove one tag of a word from the keyboard, the panel's way to the tag editor's
    /// buttons.
    private func tagActions(for word: CustomWord) -> [MuesliAction] {
        var actions = [
            MuesliAction(id: "add-tag", title: "Add tag", symbol: "plus.circle",
                         children: addTagSections(existing: allTagNames(), excluding: word.tags) { tag in
                             controller.addTag(tag, toCustomWords: [word.id])
                             showToast("Tagged \(word.word) \(tag)")
                         } onNew: {
                             selection = word.id
                             tagEditorTarget = word.id
                         }),
        ]
        if !word.tags.isEmpty {
            actions.append(MuesliAction(id: "remove-tag", title: "Remove tag", symbol: "minus.circle", children: [
                MuesliActionSection(id: "remove-tag-options", actions: word.tags.map { tag in
                    MuesliAction(id: DictionaryActionIDs.removeTag(tag), title: tag, symbol: "xmark") {
                        controller.removeTag(tag, fromCustomWords: [word.id])
                        showToast("Removed \(tag) from \(word.word)")
                    }
                }),
            ]))
        }
        return actions
    }

    /// The scope chip's choices again, as panel pages, so filters and sort stay one key away.
    private func filterActions(tagCounts: [DictionaryTagCount]) -> [MuesliAction] {
        func option(_ id: String, _ title: String, on: Bool, set: @escaping () -> Void) -> MuesliAction {
            MuesliAction(id: id, title: title, symbol: on ? "checkmark" : "circle", perform: set)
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
            MuesliAction(id: "show", title: "Show", symbol: "line.3.horizontal.decrease", children: [
                MuesliActionSection(id: "show-options", actions: DictionaryReplacementFilter.allCases.map { filter in
                    option("show-\(filter.id)", filter.title, on: browser.query.replacement == filter) { browser.query.replacement = filter }
                }),
            ]),
            MuesliAction(id: "filter-threshold", title: "Threshold", symbol: "gauge.with.dots.needle.50percent", children: [
                MuesliActionSection(id: "threshold-options", actions: DictionaryThresholdFilter.allCases.map { filter in
                    option("filter-threshold-\(filter.id)", filter.title, on: browser.query.threshold == filter) {
                        browser.query.threshold = filter
                    }
                }),
            ]),
            MuesliAction(id: "filter-tag", title: "Tag", symbol: "tag", children: [
                MuesliActionSection(id: "tag-options", actions: tags),
            ]),
            MuesliAction(id: "sort", title: "Sort", symbol: "arrow.up.arrow.down", children: [
                MuesliActionSection(id: "sort-options", actions: DictionarySort.allCases.map { sort in
                    option("sort-\(sort.id)", sort.title, on: browser.query.sort == sort) { browser.query.sort = sort }
                }),
            ]),
        ]
    }

    /// Marks every word the search and filters show. Command-A is drawn but answered by the
    /// list's own monitor, because the Edit menu owns the key.
    private func selectAllAction(_ shown: [UUID]) -> MuesliAction {
        MuesliAction(id: "select-all", title: "Select all shown words", symbol: "checkmark.circle.fill",
                     shortcut: DictionaryShortcuts.selectAll, isEnabled: !shown.isEmpty, shortcutIsMenuOwned: true) {
            marked = Set(shown)
        }
    }

    private func screenActions(hasWords: Bool, shown: [UUID], marked: Set<UUID>) -> [MuesliAction] {
        let busy = appState.dictionaryFileOperation != nil
        let suggestionsOn = appState.config.enableDictionaryCorrectionPrompts
        var actions = [
            MuesliAction(id: "add", title: "Add word", symbol: "plus", shortcut: DictionaryShortcuts.add, perform: startAdding),
            MuesliAction(id: "import", title: "Import dictionary…", symbol: "square.and.arrow.down",
                         shortcut: DictionaryShortcuts.importFile, isEnabled: !busy, perform: importDictionary),
            MuesliAction(id: "export", title: "Export dictionary…", symbol: "square.and.arrow.up",
                         shortcut: DictionaryShortcuts.exportFile, isEnabled: !busy && hasWords, perform: exportDictionary),
            MuesliAction(id: "suggestions", title: suggestionsOn ? "Turn suggestions off" : "Turn suggestions on",
                         symbol: "text.badge.checkmark") {
                handleDictionaryCorrectionPromptsToggle(!suggestionsOn)
            },
        ] + filterActions(tagCounts: DictionaryBrowser.tagCounts(in: appState.config.customWords))
        if marked.isEmpty {
            actions.insert(selectAllAction(shown), at: 1)
        }
        if DictionaryListLogic.hasFilters(browser.query) {
            actions.append(MuesliAction(id: "clear-filters", title: "Clear filters", symbol: "line.3.horizontal.decrease") {
                browser.query.clearFilters()
            })
        }
        return actions
    }

    // MARK: - 10. BARS

    private func barDetail(_ state: ListState) -> String {
        if let draft {
            return draft.isNew ? "New word" : "Editing \(state.words.first { $0.id == draft.id }?.word ?? draft.word)"
        }
        switch appState.dictionaryFileOperation {
        case .importing: return "Importing…"
        case .exporting: return "Exporting…"
        case nil: return DictionaryBrowser.countLabel(visible: state.shown.count, total: state.words.count)
        }
    }

    /// The action bar while words are marked: what applies to all of them, as Raycast's bulk
    /// bar reads, with Escape to clear and Command-K for the rest.
    private func bulkBar(_ state: ListState) -> some View {
        HStack(spacing: rem(10)) {
            Text("\(state.marked.count) selected")
                .font(MuesliTheme.font(size: 12, weight: .medium))
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
            bulkButton("Clear", shortcut: .escape, ink: MuesliTheme.textTertiary) { marked = [] }
            Spacer(minLength: rem(8))
            Menu {
                ForEach(DictionaryThresholdPreset.allCases) { preset in
                    Button(preset.title) {
                        controller.setThreshold(preset.value, forCustomWords: state.marked)
                        showToast("Threshold set to \(preset.name), \(DictionaryListLogic.percentLabel(preset.value))")
                    }
                }
            } label: {
                Text("Set threshold")
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.textPrimary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .padding(.horizontal, rem(4))
            barDivider
            bulkButton("Add tag", ink: MuesliTheme.textPrimary) { isAddingTagToMarked = true }
                .popover(isPresented: $isAddingTagToMarked, arrowEdge: .top) {
                    DictionaryTagEditor(
                        tags: [],
                        allTags: state.tagCounts.map(\.tag),
                        onAdd: { tag in
                            controller.addTag(tag, toCustomWords: state.marked)
                            isAddingTagToMarked = false
                        },
                        onRemove: { _ in }
                    )
                }
            barDivider
            bulkButton(DictionaryListLogic.deleteLabel(count: state.marked.count), ink: MuesliTheme.destructiveText) {
                deleteTargets = state.marked
            }
            barDivider
            bulkButton("Actions", shortcut: DictionaryShortcuts.actions, ink: MuesliTheme.textTertiary, action: togglePanel)
        }
        .padding(.leading, rem(12))
        .padding(.trailing, rem(6))
        .frame(height: rem(MuesliActionBar.height))
        .frame(maxWidth: .infinity)
        .background(MuesliTheme.surfacePrimary)
        .overlay(alignment: .top) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var barDivider: some View {
        Rectangle()
            .fill(MuesliTheme.listBorder)
            .frame(width: 1, height: rem(16))
            .accessibilityHidden(true)
    }

    private func bulkButton(_ label: String, shortcut: MuesliShortcut? = nil, ink: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: rem(6)) {
                Text(label)
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                if let shortcut { MuesliShortcutHint(shortcut: shortcut) }
            }
            .padding(.horizontal, rem(4))
            .frame(minHeight: rem(28))
            .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .fixedSize()
        .accessibilityLabel(shortcut.map { "\(label), \($0.label)" } ?? label)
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

        presentFilePanel(panel) { url in controller.importDictionary(from: url) }
    }

    private func exportDictionary() {
        let panel = NSSavePanel()
        panel.title = "Export \(AppIdentity.displayName) Dictionary"
        panel.prompt = "Export"
        panel.nameFieldStringValue = "muesli-dictionary.json"
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true

        presentFilePanel(panel) { url in controller.exportDictionary(to: url) }
    }

    private func presentFilePanel(_ panel: NSSavePanel, onPick: @escaping (URL) -> Void) {
        NSApp.activate()
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        } else {
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        }
    }
}

// MARK: - 12. DICTIONARY WORD ROW
/// One word as one 36 point line: a letter tile, the word, an arrow and the replacement in gray
/// (a faint dash when there is none), then the threshold band and the tags as small chips. Hover
/// swaps the chips for edit, tags and more; marked words show a check box.
struct DictionaryWordRow: View {
    let word: CustomWord
    let isSelected: Bool
    let isMarked: Bool
    let showsMarks: Bool
    /// The search text, tinted wherever it appears in the word and its replacement.
    var highlight: [String] = []
    @Binding var isTagEditorPresented: Bool
    let allTags: [String]
    let onClick: () -> Void
    let onToggleMark: () -> Void
    let onEdit: () -> Void
    let onTags: () -> Void
    let onMore: () -> Void
    let onAddTag: (String) -> Void
    let onRemoveTag: (String) -> Void
    @State private var isHovering = false

    private var replacement: String? {
        guard let value = word.replacement, !value.isEmpty else { return nil }
        return value
    }

    var body: some View {
        HStack(spacing: DictionaryRowMetrics.spacing) {
            if showsMarks {
                // The row's own click reads the box, see hitsMark, so the box draws only.
                DictionarySelectionToggle(isOn: isMarked, label: "Select \(word.word)", action: onToggleMark)
                    .allowsHitTesting(false)
            }
            DictionaryWordTile()
            Text(SearchExcerptHighlight.attributed(word.word, terms: highlight))
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
            Image(systemName: "arrow.right")
                .font(.system(size: rem(10), weight: .semibold))
                .foregroundStyle(MuesliTheme.textTertiary)
                .opacity(replacement == nil ? 0.5 : 1)
            if let replacement {
                Text(SearchExcerptHighlight.attributed(replacement, terms: highlight))
                    .font(MuesliTheme.font(size: MuesliListMetrics.titleSize))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Text("-")
                    .font(MuesliTheme.font(size: MuesliListMetrics.titleSize))
                    .foregroundStyle(MuesliTheme.listIron)
            }
            Spacer(minLength: rem(8))
            trailing
                .popover(isPresented: $isTagEditorPresented, arrowEdge: .bottom) {
                    DictionaryTagEditor(tags: word.tags, allTags: allTags, onAdd: onAddTag, onRemove: onRemoveTag)
                }
        }
        .padding(.horizontal, DictionaryRowMetrics.inset)
        .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.rowHeight), alignment: .leading)
        // The cursor takes the selected plate; a marked word the lighter hover plate with its check
        // box, so the two read apart in bulk mode.
        .background(MuesliSelectionPlate(isSelected: isSelected, isHovering: isHovering || isMarked, radius: rem(7)))
        .contentShape(Rectangle())
        .gesture(SpatialTapGesture(count: 2).onEnded { if !hitsMark($0.location) { onEdit() } })
        .simultaneousGesture(SpatialTapGesture().onEnded { if hitsMark($0.location) { onToggleMark() } else { onClick() } })
        .onHover { isHovering = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected || isMarked ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint("Edit")
        .accessibilityAction(.default, onEdit)
        .accessibilityAction(named: "Edit tags", onTags)
        .accessibilityAction(named: showsMarks && isMarked ? "Deselect" : "Select", onToggleMark)
        .accessibilityAction(named: "More actions", onMore)
    }

    /// A check box that were its own button would also fire the row's simultaneous click, a plain
    /// click that clears every other mark, so the row decides from where the click landed.
    private func hitsMark(_ location: CGPoint) -> Bool {
        DictionaryListLogic.clickHitsMark(x: location.x, showsMarks: showsMarks, inset: DictionaryRowMetrics.inset,
                                          boxWidth: DictionaryBrowserMetrics.selectionWidth, spacing: DictionaryRowMetrics.spacing)
    }

    @ViewBuilder
    private var trailing: some View {
        if isHovering && !showsMarks {
            HStack(spacing: rem(4)) {
                hoverButton("pencil", label: "Edit word", action: onEdit)
                hoverButton("tag", label: "Edit tags", action: onTags)
                hoverButton("ellipsis", label: "More actions", action: onMore)
            }
        } else {
            DictionaryWordChips(threshold: word.matchingThreshold, tags: word.tags)
        }
    }

    private func hoverButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: rem(11), weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: DictionaryRowMetrics.hoverButtonSize, height: DictionaryRowMetrics.hoverButtonSize)
                .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(5)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    private var accessibilityText: String {
        var parts = [word.word]
        parts.append(replacement.map { "replaced by \($0)" } ?? "no replacement")
        let band = DictionaryThresholdPreset.band(for: word.matchingThreshold)
        parts.append("threshold \(band.name), \(DictionaryListLogic.percentLabel(word.matchingThreshold))")
        if !word.tags.isEmpty { parts.append("tags \(word.tags.joined(separator: ", "))") }
        return parts.joined(separator: ", ")
    }
}

/// The trailing chips of a word: its threshold band, then up to two tags and a count of the rest.
struct DictionaryWordChips: View {
    let threshold: Double
    let tags: [String]

    var body: some View {
        let chips = DictionaryListLogic.tagChips(tags)
        HStack(spacing: rem(6)) {
            MuesliBadge(text: DictionaryListLogic.bandChip(for: threshold), tone: .neutral, neutralInk: MuesliTheme.textSecondary)
                .help("Matching threshold \(DictionaryListLogic.percentLabel(threshold))")
            ForEach(chips.shown, id: \.self) { tag in
                MuesliBadge(text: tag, tone: .neutral, neutralInk: MuesliTheme.textSecondary)
            }
            if chips.overflow > 0 {
                Text("+\(chips.overflow)")
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.listAsh)
            }
        }
        .fixedSize()
    }
}

/// The 15 point tile in front of a word: a "W" for a word, or a plus for one being added, on the
/// chip surface, as the list icons of the other screens sit in front of their titles.
struct DictionaryWordTile: View {
    var text = "W"
    /// A glyph inside a 15 point icon, sized as the list avatar's initials are, not reading text.
    var glyphSize: CGFloat = 9

    var body: some View {
        Text(text)
            .font(MuesliTheme.font(size: glyphSize, weight: .semibold))
            .foregroundStyle(MuesliTheme.textSecondary)
            .frame(width: rem(15), height: rem(15))
            .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(4)))
            .accessibilityHidden(true)
    }
}

// MARK: - 13. DICTIONARY EDIT ROW
/// A word open for editing in its own line: the word and its replacement as two fields, Tab
/// between them, the threshold beside them, Return to save and Escape to cancel.
private struct DictionaryEditRow: View {
    @Binding var draft: DictionaryEditDraft
    var focus: FocusState<DictionaryFocus?>.Binding
    let onSave: () -> Void
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: rem(10)) {
            DictionaryWordTile(text: draft.isNew ? "+" : "W")
            TextField("", text: $draft.word)
                .textFieldStyle(.plain)
                .focused(focus, equals: .word)
                .muesliField("Word", value: draft.word, isFocused: focus.wrappedValue == .word,
                             font: MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: .medium), chrome: .bare)
                .dictionaryFieldWell()
                .frame(maxWidth: DictionaryRowMetrics.fieldMaxWidth)
                .onSubmit(onSave)
            Image(systemName: "arrow.right")
                .font(.system(size: rem(10), weight: .semibold))
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
            TextField("", text: $draft.replacement)
                .textFieldStyle(.plain)
                .focused(focus, equals: .replacement)
                .muesliField("Replace with", value: draft.replacement, isFocused: focus.wrappedValue == .replacement,
                             font: MuesliTheme.font(size: MuesliListMetrics.titleSize), chrome: .bare)
                .dictionaryFieldWell()
                .frame(maxWidth: DictionaryRowMetrics.fieldMaxWidth)
                .onSubmit(onSave)
            Spacer(minLength: rem(8))
            ThresholdEditor(value: $draft.threshold)
            HStack(spacing: rem(6)) {
                Text("Save")
                MuesliShortcutHint(shortcut: .returnKey)
                Text("Cancel")
                    .padding(.leading, rem(4))
                MuesliShortcutHint(shortcut: .escape)
            }
            .font(MuesliTheme.font(size: 12))
            .foregroundStyle(MuesliTheme.textTertiary)
            .fixedSize()
            .accessibilityHidden(true)
        }
        .padding(.horizontal, rem(10))
        .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.rowHeight), alignment: .leading)
        .background(MuesliSelectionPlate(isSelected: true, radius: rem(7)))
        .onExitCommand(perform: onCancel)
        .onAppear {
            // The field exists only after this row is inserted, so focus waits one turn.
            DispatchQueue.main.async { focus.wrappedValue = .word }
        }
    }
}

// MARK: - 14. DICTIONARY SUGGESTION ROW
/// A correction muesli noticed, as one line: what was heard, the arrow and the correction, how
/// often and where, then Add and Dismiss.
private struct DictionarySuggestionRow: View {
    let suggestion: DictionarySuggestion
    let controller: MuesliController

    var body: some View {
        HStack(spacing: rem(10)) {
            Image(systemName: "wand.and.stars")
                .font(.system(size: rem(12), weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(15), height: rem(15))
                .accessibilityHidden(true)
            HStack(spacing: rem(10)) {
                Text(suggestion.observed)
                    .font(MuesliTheme.font(size: MuesliListMetrics.titleSize))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                Image(systemName: "arrow.right")
                    .font(.system(size: rem(10), weight: .semibold))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityLabel("becomes")
                Text(suggestion.replacement)
                    .font(MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
                Text(detailText)
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.listAsh)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: rem(8))
            Button {
                controller.acceptDictionarySuggestion(id: suggestion.id)
            } label: {
                actionLabel("Add")
            }
            .buttonStyle(.muesli(.tinted))
            .help("Add correction")
            .accessibilityLabel("Add correction")
            Button {
                controller.dismissDictionarySuggestion(id: suggestion.id)
            } label: {
                actionLabel("Dismiss")
            }
            .buttonStyle(.muesli(.quiet))
            .help("Dismiss correction")
            .accessibilityLabel("Dismiss correction")
        }
        .padding(.horizontal, rem(10))
        .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.rowHeight), alignment: .leading)
    }

    private func actionLabel(_ title: String) -> some View {
        Text(title)
            .font(MuesliTheme.font(size: 12, weight: .medium))
            .padding(.horizontal, rem(8))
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

// MARK: - 15. THRESHOLD EDITOR
private struct ThresholdEditor: View {
    @Binding var value: Double

    @State private var isPresented = false
    @State private var draftPercent = ""
    @FocusState private var percentFocused: Bool

    private static let bounds = CustomWord.thresholdRange
    private static let sliderTint = Color.white

    var body: some View {
        Button {
            draftPercent = Self.percentString(for: value)
            isPresented = true
        } label: {
            HStack(spacing: rem(4)) {
                Text(Self.label(for: value))
                Image(systemName: "chevron.down")
                    .font(.system(size: rem(8), weight: .semibold))
            }
                .font(.system(size: rem(11), weight: .medium, design: .monospaced))
                .foregroundStyle(MuesliTheme.textSecondary)
                .padding(.horizontal, rem(8))
                .frame(minHeight: rem(28))
        }
        .buttonStyle(.muesli(.secondary))
        .frame(width: DictionaryRowMetrics.thresholdWidth, alignment: .leading)
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            thresholdPopover
        }
        .help("Matching threshold")
        .accessibilityLabel("Matching threshold")
        .accessibilityValue(Self.label(for: value))
    }

    private static func label(for value: Double) -> String {
        "\(Int(round(value * 100)))%"
    }

    private static func percentString(for value: Double) -> String {
        "\(Int(round(clamp(value) * 100)))"
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, bounds.lowerBound), bounds.upperBound)
    }

    private var thresholdPopover: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            HStack {
                Text("Threshold")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
                Spacer()
                HStack(spacing: rem(4)) {
                    TextField("", text: $draftPercent)
                        .textFieldStyle(.plain)
                        .focused($percentFocused)
                        .muesliField("85", value: draftPercent, isFocused: percentFocused,
                                      font: .system(size: rem(12), weight: .medium, design: .monospaced),
                                      accessibilityLabel: "Threshold percent", chrome: .bare)
                        .dictionaryFieldWell()
                        .frame(width: rem(48))
                        .onSubmit(commitDraftPercent)
                    Text("%")
                        .font(MuesliTheme.font(size: 12, weight: .medium))
                        .foregroundStyle(MuesliTheme.textSecondary)
                }
            }

            ThresholdSlider(
                value: Binding(
                    get: { Self.clamp(value) },
                    set: { newValue in
                        value = Self.clamp(newValue)
                        draftPercent = Self.percentString(for: value)
                    }
                ),
                bounds: Self.bounds,
                tint: Self.sliderTint
            )

            HStack {
                Text("70%")
                Spacer()
                Text("\(Int(round(CustomWord.thresholdRange.upperBound * 100)))%")
            }
            .font(.system(size: rem(11), weight: .medium, design: .monospaced))
            .foregroundStyle(MuesliTheme.textTertiary)
        }
        .padding(MuesliTheme.spacing16)
        .frame(width: rem(240))
        .onAppear {
            draftPercent = Self.percentString(for: value)
        }
        .onChange(of: value) { _, newValue in
            draftPercent = Self.percentString(for: newValue)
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

// MARK: - 16. THRESHOLD SLIDER
private struct ThresholdSlider: View {
    @Binding var value: Double

    let bounds: ClosedRange<Double>
    let tint: Color

    private var trackHeight: CGFloat { rem(6) }
    private var thumbSize: CGFloat { rem(18) }

    var body: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let progress = progress(for: value)
            let thumbX = progress * width

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(MuesliTheme.surfacePrimary)
                    .frame(height: trackHeight)

                Capsule()
                    .fill(tint)
                    .frame(width: max(thumbX, thumbSize / 2), height: trackHeight)

                Circle()
                    .fill(tint)
                    .frame(width: thumbSize, height: thumbSize)
                    .offset(x: min(max(thumbX - thumbSize / 2, 0), width - thumbSize))
                    .shadow(color: .black.opacity(MuesliTheme.opacityLight), radius: rem(2), x: 0, y: rem(1))
            }
            .frame(height: thumbSize)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        updateValue(locationX: gesture.location.x, width: width)
                    }
            )
        }
        .frame(height: thumbSize)
        .accessibilityElement()
        .accessibilityLabel("Matching threshold")
        .accessibilityValue("\(Int(round(value * 100)))%")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                value = clamped(value + 0.01)
            case .decrement:
                value = clamped(value - 0.01)
            @unknown default:
                break
            }
        }
    }

    private func progress(for value: Double) -> CGFloat {
        CGFloat((clamped(value) - bounds.lowerBound) / (bounds.upperBound - bounds.lowerBound))
    }

    private func updateValue(locationX: CGFloat, width: CGFloat) {
        let progress = min(max(Double(locationX / width), 0), 1)
        let rawValue = bounds.lowerBound + progress * (bounds.upperBound - bounds.lowerBound)
        value = clamped((rawValue * 100).rounded() / 100)
    }

    private func clamped(_ value: Double) -> Double {
        min(max(value, bounds.lowerBound), bounds.upperBound)
    }
}

// MARK: - 17. FIELD WELL
extension View {
    /// The resting box of a text field in the Dictionary: the raised fill and the strong field
    /// edge, drawn the same whether the field is focused or not. Raycast marks focus with the
    /// caret alone, so a bare field gets this box instead of the boxed chrome's focus ring.
    func dictionaryFieldWell() -> some View {
        padding(.horizontal, MuesliTheme.spacing8)
            .frame(minHeight: rem(28))
            .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                    .strokeBorder(MuesliTheme.borderStrong, lineWidth: 1)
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
    var handler: (MuesliKeyRouting.Focus, Bool) -> Bool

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
        var configuration: (isActive: Bool, handler: (MuesliKeyRouting.Focus, Bool) -> Bool)?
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
                  let shortcut = MuesliShortcut(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers,
                                                flags: event.modifierFlags),
                  shortcut == DictionaryShortcuts.selectAll else { return false }
            let responder = window.firstResponder
            let fieldIsEmpty = (responder as? NSTextView)?.string.isEmpty ?? true
            return configuration.handler(MuesliKeyRouting.focus(of: responder), fieldIsEmpty)
        }
    }
}

