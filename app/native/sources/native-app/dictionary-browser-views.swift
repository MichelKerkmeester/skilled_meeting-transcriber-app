// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Browser Views
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. DICTIONARY BROWSER METRICS
/// The floating panel surface metrics of the Dictionary: the tag picker's arrow gutter and the
/// reserved narrow bar width.
enum DictionaryBrowserMetrics {
    static var selectionWidth: CGFloat { rem(22) }
    /// The gutter between Heard as and Write as: the arrow sits in it with room to spare so it
    /// never touches a focused field outline or its focus ring.
    static var arrowGutterWidth: CGFloat { rem(22) }
}

// MARK: - 3. DICTIONARY BROWSER STATE
@MainActor
final class DictionaryBrowserState: ObservableObject {
    static let shared = DictionaryBrowserState()
    @Published var query = DictionaryQuery()
    /// Read as the Dictionary appears; the app leaves it at none.
    @Published var openState: DictionaryOpenState = .none
}

// MARK: - 4. TRANSCRIBER CONTROLLER
@MainActor
extension TranscriberController {
    func removeCustomWords(ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        updateConfig { $0.customWords = DictionaryEdits.removing(ids: ids, from: $0.customWords) }
    }

    func addTag(_ tag: String, toCustomWords ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        updateConfig { $0.customWords = DictionaryEdits.adding(tag: tag, to: ids, in: $0.customWords) }
    }

    func removeTag(_ tag: String, fromCustomWords ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        updateConfig { $0.customWords = DictionaryEdits.removing(tag: tag, from: ids, in: $0.customWords) }
    }

    func setThreshold(_ threshold: Double, forCustomWords ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        updateConfig { $0.customWords = DictionaryEdits.setting(threshold: threshold, for: ids, in: $0.customWords) }
    }

    /// Copies one word right after itself and returns the copy's id.
    func duplicateCustomWord(id: UUID) -> UUID? {
        guard let result = DictionaryEdits.duplicating(id: id, in: config.customWords, now: Date()) else { return nil }
        updateConfig { $0.customWords = result.words }
        return result.copyID
    }
}

/// The reserved bulk-selection check gutter, the same width whether or not checks are drawn, so
/// entering bulk selection never shifts the first two columns.
extension DictionaryBrowser {
    /// Whether the word just added is revealed in the list, or why an active filter hides it.
    enum AddReveal: Equatable {
        case visible(UUID)
        case hidden(String)
    }

    static func revealAfterAdd(word: CustomWord, query: DictionaryQuery,
                               tagCounts: [DictionaryTagCount]) -> AddReveal {
        if DictionaryBrowser.matches(word, query: query) { return .visible(word.id) }
        let search = query.search.trimmingCharacters(in: .whitespacesAndNewlines)
        if !search.isEmpty {
            let filter = DictionaryListLogic.hasFilters(query)
                ? " and filter \(DictionaryListLogic.scopeLabel(query, tagCounts: tagCounts))" : ""
            return .hidden("Saved “\(word.word)”, hidden by the active search “\(search)”\(filter). Clear filters to see it.")
        }
        let filter = DictionaryListLogic.scopeLabel(query, tagCounts: tagCounts)
        return .hidden("Saved “\(word.word)”, hidden by the active filter: \(filter). Clear filters to see it.")
    }
}

// MARK: - 5. DICTIONARY SELECTION TOGGLE
struct DictionarySelectionToggle: View {
    let isOn: Bool
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            TranscriberIcon((isOn) ? .checkSquare : .square, size: TranscriberTheme.glyphMedium, weight: (isOn) ? .state : .line)
                .foregroundStyle(isOn ? TranscriberTheme.accentText : TranscriberTheme.textTertiary)
                .frame(width: DictionaryBrowserMetrics.selectionWidth, height: DictionaryBrowserMetrics.selectionWidth)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "Selected" : "Not selected")
    }
}

// MARK: - 6. DICTIONARY TAG EDITOR
struct DictionaryTagEditor: View {
    let tags: [String]
    let allTags: [String]
    let onAdd: (String) -> Void
    let onRemove: (String) -> Void

    @State private var draft = ""
    @FocusState private var draftFocused: Bool

    private var unusedTags: [String] {
        let carried = Set(tags.map { $0.lowercased() })
        return allTags.filter { !carried.contains($0.lowercased()) }
    }

    private func submitDraft() {
        let cleaned = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        draft = ""
        guard !cleaned.isEmpty else { return }
        onAdd(cleaned)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            if !tags.isEmpty {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    ForEach(tags, id: \.self) { tag in
                        HStack(spacing: TranscriberTheme.spacing4) {
                            Text(tag)
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                                .lineLimit(1)
                            Button {
                                onRemove(tag)
                            } label: {
                                TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                                    .foregroundStyle(TranscriberTheme.textTertiary)
                            }
                            .buttonStyle(.plain)
                            .help("Remove tag \(tag)")
                            .accessibilityLabel("Remove tag \(tag)")
                        }
                        .padding(.horizontal, TranscriberTheme.spacing8)
                        .padding(.vertical, TranscriberTheme.spacing4)
                        .background(TranscriberTheme.surfacePrimary)
                        .clipShape(Capsule())
                    }
                }
            }
            TextField("", text: $draft)
                .textFieldStyle(.plain)
                .focused($draftFocused)
                .transcriberField("New tag", value: draft, isFocused: draftFocused, chrome: .bare)
                .dictionaryFieldWell()
                .onSubmit(submitDraft)
            if !unusedTags.isEmpty {
                Text("Existing tags")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                ScrollView {
                    VStack(alignment: .leading, spacing: DictionaryBrowserViewsMetrics.tagListSpacing) {
                        ForEach(unusedTags, id: \.self) { tag in
                            Button {
                                onAdd(tag)
                            } label: {
                                Text(tag)
                                    .font(TranscriberTheme.caption())
                                    .foregroundStyle(TranscriberTheme.textPrimary)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, TranscriberTheme.spacing4)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Add tag \(tag)")
                        }
                    }
                }
                .frame(height: min(CGFloat(unusedTags.count) * rem(24), rem(168)))
            }
        }
        .padding(TranscriberTheme.spacing16)
        .frame(width: rem(240))
        // The field takes the keyboard on open, so Command-T, a tag name and Return add a tag.
        .onAppear { DispatchQueue.main.async { draftFocused = true } }
    }
}

// MARK: - 7. DICTIONARY FILTER EMPTY STATE
struct DictionaryFilterEmptyState: View {
    let onClear: () -> Void

    var body: some View {
        VStack(spacing: TranscriberTheme.spacing16) {
            TranscriberIcon(.funnelSimple, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: rem(40), height: rem(40))
                .background(TranscriberTheme.surfacePrimary)
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .accessibilityHidden(true)
            VStack(spacing: TranscriberTheme.spacing4) {
                Text("No words match")
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text("Change the search or clear the filters.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            Button(action: onClear) {
                Text("Clear filters")
                    .font(TranscriberTheme.captionMedium())
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .frame(height: rem(28))
            }
            .buttonStyle(.transcriber(.secondary))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, TranscriberTheme.spacing32)
        .padding(.vertical, TranscriberTheme.spacing32 + TranscriberTheme.spacing16)
    }
}

// MARK: - 8. TAG PICKER PANEL
/// The tag picker on the Menu panel surface: a list with its field, the tags already on the
/// word marked, the unused existing tags under it and Create tag “Name” as the last row.
struct DictionaryTagPickerPanel: View {
    let allTags: [String]
    let onAdd: (String) -> Void
    let onRemove: (String) -> Void
    @State private var localTags: [String]
    @State private var query = ""
    @FocusState private var fieldFocused: Bool

    init(tags: [String], allTags: [String], onAdd: @escaping (String) -> Void, onRemove: @escaping (String) -> Void) {
        self.allTags = allTags
        self.onAdd = onAdd
        self.onRemove = onRemove
        _localTags = State(initialValue: tags)
    }

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var currentTags: [String] {
        guard !trimmed.isEmpty else { return localTags }
        return localTags.filter { $0.localizedCaseInsensitiveContains(trimmed) }
    }
    private var unusedTags: [String] {
        let carried = Set(localTags.map { $0.lowercased() })
        return allTags.filter { tag in
            !carried.contains(tag.lowercased())
                && (trimmed.isEmpty || tag.localizedCaseInsensitiveContains(trimmed))
        }
    }
    private var canCreate: Bool {
        guard !trimmed.isEmpty else { return false }
        let lowered = trimmed.lowercased()
        return !allTags.contains { $0.lowercased() == lowered }
            && !localTags.contains { $0.lowercased() == lowered }
    }

    private func add(_ tag: String) {
        if !localTags.contains(where: { $0.lowercased() == tag.lowercased() }) { localTags.append(tag) }
        query = ""
        onAdd(tag)
    }

    private func remove(_ tag: String) {
        localTags.removeAll { $0 == tag }
        onRemove(tag)
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("", text: $query)
                .textFieldStyle(.plain)
                .focused($fieldFocused)
                .transcriberField("Search or create a tag", value: query, isFocused: fieldFocused,
                             font: TranscriberTheme.callout(), accessibilityLabel: "Tag", chrome: .bare)
                .padding(.horizontal, DictionaryBrowserViewsMetrics.pickerFieldInset)
                .frame(height: rem(TranscriberListMetrics.actionPanelSearchHeight))
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if !currentTags.isEmpty {
                        TranscriberActionSectionHeader(title: "On this word")
                        ForEach(currentTags, id: \.self) { tag in
                            TranscriberActionRow(action: TranscriberAction(id: "tag-on-\(tag)", title: tag, symbol: "tag",
                                                                 mark: .on, valueText: "Remove") { remove(tag) },
                                            isSelected: false, showsMarkColumn: true) {}
                        }
                    }
                    if !unusedTags.isEmpty {
                        TranscriberActionSectionHeader(title: "Existing tags")
                        ForEach(unusedTags, id: \.self) { tag in
                            TranscriberActionRow(action: TranscriberAction(id: "tag-add-\(tag)", title: tag, symbol: "tag",
                                                                 mark: .off) { add(tag) },
                                            isSelected: false, showsMarkColumn: true) {}
                        }
                    }
                    if canCreate {
                        TranscriberActionRow(action: TranscriberAction(id: "tag-create", title: "Create tag “\(trimmed)”",
                                                             symbol: "plus") { add(trimmed) },
                                        isSelected: false, showsMarkColumn: false) {}
                    }
                }
                .padding(rem(TranscriberListMetrics.actionPanelPadding))
            }
            .frame(maxHeight: rem(TranscriberListMetrics.actionPanelScrollCap))
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: rem(260))
        .onAppear { fieldFocused = true }
    }
}

// MARK: - 8b. TAGS COUNT PANEL
/// The keyboard-accessible tags panel opened from a word's count trigger or its Actions Tags
/// submenu: the word's full tag names with check marks, then Add tag. It draws the shared
/// Action panel on the Menu panel surface.
struct DictionaryTagsPanelOverlay: View {
    let word: CustomWord
    let allTags: [String]
    let onToggle: (String) -> Void
    let onAddTag: () -> Void
    let onDismiss: () -> Void
    @State private var panel = TranscriberActionPanelState()
    @FocusState private var isFocused: Bool

    private var rows: [DictionaryListLogic.TagPanelRow] {
        DictionaryListLogic.tagsPanelRows(tags: word.tags, allTags: allTags)
    }

    private var actions: [TranscriberAction] {
        rows.map { row in
            if row.isAdd {
                return TranscriberAction(id: "tags-add", title: row.title, symbol: "plus", perform: onAddTag)
            }
            return TranscriberAction(id: "tags-\(row.title)", title: row.title, symbol: "tag",
                                mark: row.isOn ? .on : .off) {
                onToggle(row.title)
            }
        }
    }

    var body: some View {
        let panelSections = [TranscriberActionSection(id: "tags-panel", actions: actions)]
        let selected = panel.selectedID(root: panelSections)
        TranscriberActionPanel(
            sections: panel.visibleSections(root: panelSections),
            selectedID: selected,
            query: .constant(""),
            header: AnyView(
                Text(DictionaryListLogic.tagsPanelTitle(for: word))
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .padding(.vertical, TranscriberTheme.spacing8)
            ),
            showsFilterField: false,
            onRun: { action in action.perform() }
        )
        .focusable()
        .focused($isFocused)
        .onAppear {
            panel.open()
            panel.selection = panel.selectedID(root: panelSections)
            isFocused = true
        }
        .onExitCommand(perform: onDismiss)
        .onKeyPress(.upArrow) {
            panel.move(by: -1, root: panelSections)
            return .handled
        }
        .onKeyPress(.downArrow) {
            panel.move(by: 1, root: panelSections)
            return .handled
        }
        .onKeyPress(.return) {
            if let action = TranscriberActionPanelLogic.flattened(panelSections).first(where: { $0.id == selected }) {
                action.perform()
            }
            return .handled
        }
        .accessibilityLabel(DictionaryListLogic.tagsPanelTitle(for: word))
    }
}

extension View {
    /// Opens the tag picker on the floating Menu panel surface below the view, bound to a flag.
    func transcriberTagPicker(isPresented: Binding<Bool>, anchor: TranscriberMenuAnchorModel, tags: [String],
                         allTags: [String], onAdd: @escaping (String) -> Void,
                         onRemove: @escaping (String) -> Void) -> some View {
        self
            .transcriberMenuAnchor(anchor)
            .onChange(of: isPresented.wrappedValue) { _, show in
                if show {
                    TranscriberCustomPanelHost.shared.present(width: 260, anchor: .list(trigger: anchor.screenFrame),
                                                         parent: anchor.window,
                                                         onDismiss: { isPresented.wrappedValue = false }) {
                        DictionaryTagPickerPanel(tags: tags, allTags: allTags, onAdd: onAdd, onRemove: onRemove)
                    }
                } else {
                    TranscriberCustomPanelHost.shared.close(notify: false)
                }
            }
    }
}

// MARK: - 9. DICTIONARY BROWSER VIEW METRICS
/// Local lengths for the tag picker panel. The theme applies the window zoom when it reads a
/// length.
private enum DictionaryBrowserViewsMetrics {
    static var tagListSpacing: CGFloat { rem(2) }
    static var pickerFieldInset: CGFloat { rem(10) }
}
