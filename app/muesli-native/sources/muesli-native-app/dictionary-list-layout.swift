// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The rules of the Dictionary as an editable table: its keys, its columns, the threshold presets,
// the filter chip label, click selection, the edit of one cell and what each key does.
// MARK: - 1. IMPORTS
import AppKit
import Foundation
import MuesliCore

// MARK: - 2. SHORTCUTS
enum DictionaryShortcuts {
    /// Return puts the caret in the selected word's first cell, and Return again saves the cell.
    static let primary = MuesliShortcut.returnKey
    static let add = MeetingsBottomEdge.newMeetingShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut
    static let threshold = MuesliShortcut("m", [.command, .shift])
    static let tags = MuesliShortcut("t", .command)
    static let duplicate = MuesliShortcut("d", .command)
    static let select = MuesliShortcut(key: .returnKey, [.command, .shift])
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let importFile = MuesliShortcut("i", [.command, .shift])
    /// Command-E, as Export is on a meeting page.
    static let exportFile = MuesliShortcut("e", .command)
    /// Select All in the Edit menu owns Command-A; the list takes it only while the search field
    /// is empty, where selecting its text means nothing.
    static let selectAll = MuesliShortcut("a", .command)

    /// Every key the Dictionary list answers itself. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [
        add, actions, threshold, tags, duplicate, select, delete, importFile, exportFile,
    ]
}

// MARK: - 3. THRESHOLD PRESETS
/// The three one-step thresholds the panel and the bulk bar offer. Any other value stays
/// reachable through the slider of the inline editor.
enum DictionaryThresholdPreset: String, CaseIterable, Identifiable {
    case strict, standard, loose

    var id: String { rawValue }

    var value: Double {
        switch self {
        case .strict: return 0.95
        case .standard: return Double(DictionaryBrowser.defaultThresholdPercent) / 100
        case .loose: return 0.75
        }
    }

    var name: String {
        switch self {
        case .strict: return "Strict"
        case .standard: return "Default"
        case .loose: return "Loose"
        }
    }

    var title: String { "\(name), \(Int((value * 100).rounded()))%" }

    /// The band a stored value falls in, read the same way the threshold filter reads it.
    static func band(for threshold: Double) -> DictionaryThresholdPreset {
        let percent = Int((threshold * 100).rounded())
        if percent > DictionaryBrowser.defaultThresholdPercent { return .strict }
        if percent < DictionaryBrowser.defaultThresholdPercent { return .loose }
        return .standard
    }

    static func matches(_ threshold: Double) -> DictionaryThresholdPreset? {
        allCases.first { Int(($0.value * 100).rounded()) == Int((threshold * 100).rounded()) }
    }
}

// MARK: - 4. LIST LOGIC
enum DictionaryListLogic {
    /// A row shows every tag up to this many, then a count of the rest.
    static let visibleTagLimit = 3
    static let suggestionPageSize = 10

    static func searchPlaceholder(total: Int) -> String {
        switch total {
        case 0: return "Search words…"
        case 1: return "Search 1 word…"
        default: return "Search \(total) words…"
        }
    }

    /// The one threshold term and its explanation, used by the column, the create row, the
    /// Match help and the Actions panel: Match sets how close the heard word must sound before
    /// Write as replaces it.
    static let matchTerm = "Match"
    static let matchTermExplanation = "Match is how close the heard word must sound before Write as replaces it."
    static let matchColumnHelp = matchTermExplanation
    static let createRowMatchHelp = matchTermExplanation

    /// How a row's Tags cell draws: chips when two or fewer, one count trigger when three or
    /// more so a clipped chip never replaces the full name panel.
    enum TagCell: Equatable {
        case chips([String])
        case countButton(String)
    }

    static func tagCell(tags: [String]) -> TagCell {
        if MuesliTagGroupLogic.collapsesToCountTrigger(count: tags.count) {
            return .countButton(MuesliTagGroupLogic.countTriggerLabel(tags.count))
        }
        return .chips(tags)
    }

    /// One row of the keyboard-accessible tags panel: an existing tag with its check mark, or
    /// the trailing Add tag action.
    struct TagPanelRow: Equatable {
        let title: String
        let isOn: Bool
        let isAdd: Bool
    }

    static let tagsPanelAddTitle = "Add tag…"
    static let tagsActionTitle = "Tags"

    /// The panel's title names the word it edits: "Tags for Fen-Karu".
    static func tagsPanelTitle(for word: CustomWord) -> String {
        let name = word.replacement?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return "Tags for \(name.isEmpty ? word.word : name)"
    }

    /// Every full tag name with its check state, then Add tag. Existing tags keep their list
    /// order, with any carried tag the list has not seen yet appended, so no name is lost.
    static func tagsPanelRows(tags: [String], allTags: [String]) -> [TagPanelRow] {
        let carried = Set(tags.map { $0.lowercased() })
        var seen = Set<String>()
        var names: [String] = []
        for name in allTags + tags {
            let key = name.lowercased()
            if seen.insert(key).inserted { names.append(name) }
        }
        var rows = names.map { name in
            TagPanelRow(title: name, isOn: carried.contains(name.lowercased()), isAdd: false)
        }
        rows.append(TagPanelRow(title: tagsPanelAddTitle, isOn: false, isAdd: true))
        return rows
    }

    /// The editing bar names the word and the column being edited, show beside Save with its
    /// Escape cancel hint.
    static func editingBarDetail(word: String, column: DictionarySortKey) -> String {
        "Editing \(word) · \(column.title)"
    }

    /// The action labels of bulk threshold and tag commands name the affected count the way
    /// Delete does: "Set match for 3 words", "Add tag to 3 words", "Delete 3 words".
    static func bulkThresholdLabel(count: Int) -> String {
        "Set match for \(count) \(count == 1 ? "word" : "words")"
    }

    static func bulkTagLabel(count: Int) -> String {
        "Add tag to \(count) \(count == 1 ? "word" : "words")"
    }

    static func bulkDeleteLabel(count: Int) -> String {
        "Delete \(count) \(count == 1 ? "word" : "words")"
    }

    /// The bar's labels after it drops the secondary Add word action first when the width
    /// cannot hold a long or translated label beside the primary action and Actions.
    static func visibleBarLabels(compact: Bool, addWord: String = "Add word",
                                 primary: String = "Edit word", actions: String = "Actions") -> [String] {
        compact ? [primary, actions] : [addWord, primary, actions]
    }

    /// The arrow gutter that separates Write as from Heard as clears the focused field outline
    /// and its focus ring, so the arrow never touches the field well.
    static func arrowGutterClearsFocusOutline(gutterWidth: CGFloat) -> Bool {
        gutterWidth >= MuesliTheme.glyphSmall + MuesliTheme.focusRingWidth * 2 + MuesliTheme.focusRingGap
    }

    /// The count at the right of the Words header: the total, or how many of it a filter shows.
    static func headerCount(visible: Int, total: Int) -> String {
        visible == total ? "\(total)" : "\(visible) of \(total)"
    }

    static func percentLabel(_ threshold: Double) -> String {
        "\(Int((threshold * 100).rounded()))%"
    }

    /// The tags a row draws and how many more it holds.
    static func tagChips(_ tags: [String]) -> (shown: [String], overflow: Int) {
        (Array(tags.prefix(visibleTagLimit)), max(tags.count - visibleTagLimit, 0))
    }

    /// The threshold chip every row draws, as the approved mockup shows it: Strict, Default or Loose.
    static func bandChip(for threshold: Double) -> String {
        DictionaryThresholdPreset.band(for: threshold).name
    }

    /// The filter chip names the one filter that is on, or how many are on. The sort has its own
    /// chip, and search text is not a filter here because the field already shows it.
    static func scopeLabel(_ query: DictionaryQuery, tagCounts: [DictionaryTagCount]) -> String {
        filterLabel(query, tagCounts: tagCounts)
    }

    private static func filterLabel(_ query: DictionaryQuery, tagCounts: [DictionaryTagCount]) -> String {
        var active: [String] = []
        switch query.replacement {
        case .all: break
        case .withReplacement, .plain: active.append(query.replacement.title)
        }
        switch query.threshold {
        case .all: break
        case .strict: active.append("Strict")
        case .standard: active.append("Default")
        case .loose: active.append("Loose")
        }
        switch DictionaryBrowser.displayedTagFilter(query.tag, tagCounts: tagCounts) {
        case .all: break
        case .untagged: active.append("Untagged")
        case .tag(let name): active.append(name)
        }
        switch active.count {
        case 0: return "All words"
        case 1: return active[0]
        default: return "\(active.count) filters"
        }
    }

    static func hasFilters(_ query: DictionaryQuery) -> Bool {
        query.replacement != .all || query.threshold != .all || query.tag != .all
    }

    /// The selection after a click. A plain click selects one word and clears the marked set;
    /// Command toggles the word in the marked set; Shift marks the run from the anchor.
    static func clicked(
        _ id: UUID,
        command: Bool,
        shift: Bool,
        marked: Set<UUID>,
        anchor: UUID?,
        order: [UUID]
    ) -> (marked: Set<UUID>, anchor: UUID?) {
        if shift, let anchor, let from = order.firstIndex(of: anchor), let to = order.firstIndex(of: id) {
            let run = Set(order[min(from, to)...max(from, to)])
            return (command ? marked.union(run) : run, anchor)
        }
        if command {
            var next = marked
            if next.isEmpty, let anchor, anchor != id, order.contains(anchor) { next.insert(anchor) }
            if next.contains(id) { next.remove(id) } else { next.insert(id) }
            return (next, id)
        }
        return ([], id)
    }

    /// Command-A marks every shown word only where it cannot mean selecting text: with no text
    /// field holding the keyboard, or in the empty search field.
    static func selectAllApplies(focus: MuesliKeyRouting.Focus, fieldIsEmpty: Bool, isEditing: Bool) -> Bool {
        guard !isEditing else { return false }
        switch focus {
        case .none: return true
        case .singleLineField: return fieldIsEmpty
        case .multiLineEditor: return false
        }
    }

    static func deleteLabel(count: Int) -> String {
        "Delete \(count)"
    }

    /// Whether a click on a word row lands on the check box that leads it while words are marked.
    /// The row reads every click itself, so the box toggles its word alone instead of also
    /// running the plain click that clears the other marks.
    static func clickHitsMark(x: CGFloat, showsMarks: Bool, inset: CGFloat, boxWidth: CGFloat, spacing: CGFloat) -> Bool {
        showsMarks && x >= 0 && x < inset + boxWidth + spacing / 2
    }

    enum Outcome: Equatable {
        case moveUp, moveDown, edit, commitCell, escapeCell, clearMarked, clearQuery, toggleActions, toggleMark, itemMenu
        case action(MuesliShortcut)
        case ignore
    }

    /// What a key does while the action panel is closed. A cell holding the keyboard keeps every
    /// key but Return, which saves the cell, Escape, which reverts it and then leaves it, and
    /// Command-K, which saves and opens the panel. The arrows stay with its caret.
    /// Escape on the table clears the marked words first, then the search. With words marked,
    /// Return opens the actions for them instead of editing one and dropping the marks.
    /// Shift-Command-Return marks or unmarks the cursor word whether or not others are marked.
    static func outcome(
        for command: MuesliListCommand,
        cellFocused: Bool,
        hasMarked: Bool,
        hasQuery: Bool,
        hasRows: Bool
    ) -> Outcome {
        if cellFocused {
            switch command {
            case .activate: return .commitCell
            case .shortcut(let shortcut) where shortcut == DictionaryShortcuts.add: return .action(shortcut)
            case .escape: return .escapeCell
            case .shortcut(let shortcut) where shortcut == DictionaryShortcuts.actions: return .toggleActions
            default: return .ignore
            }
        }
        switch command {
        case .moveUp: return hasRows ? .moveUp : .ignore
        case .moveDown: return hasRows ? .moveDown : .ignore
        case .activate:
            guard hasRows else { return .ignore }
            return hasMarked ? .toggleActions : .edit
        case .escape:
            if hasMarked { return .clearMarked }
            return hasQuery ? .clearQuery : .ignore
        case .itemMenu:
            return hasRows ? .itemMenu : .ignore
        case .shortcut(let shortcut):
            if shortcut == DictionaryShortcuts.actions { return .toggleActions }
            if shortcut == DictionaryShortcuts.select { return hasRows ? .toggleMark : .ignore }
            return .action(shortcut)
        }
    }
}

// MARK: - 4b. TABLE
/// One cell of the Dictionary table: a word's id, or `newRowID` for the pinned new word row,
/// and the column.
typealias DictionaryCell = MuesliTableCell<UUID, DictionarySortKey>

/// The Dictionary as a table: Heard as, Write as, Match, Tags and Added, under headers that sort.
/// Tags and then Added give way in a narrow window, so the three cells that edit always show.
enum DictionaryTable {
    static let matchWidth: CGFloat = 128
    /// The leading check gutter every body row and header reserves, independent of whether
    /// checks are drawn, so bulk selection keeps every column still.
    static func selectionGutter(showsMarks: Bool) -> CGFloat {
        _ = showsMarks
        return DictionaryBrowserMetrics.selectionWidth + rem(MuesliInlineTableMetrics.columnGap)
    }
    static let columns: [MuesliTableColumn<DictionarySortKey>] = [
        MuesliTableColumn(key: .word, title: DictionarySortKey.word.title, minWidth: 96),
        MuesliTableColumn(key: .replacement, title: DictionarySortKey.replacement.title, minWidth: 96),
        MuesliTableColumn(key: .threshold, title: DictionarySortKey.threshold.title, minWidth: matchWidth,
                          sortStyle: .number),
        MuesliTableColumn(key: .tags, title: DictionarySortKey.tags.title, minWidth: 96, dropOrder: 2),
        MuesliTableColumn(key: .addedAt, title: DictionarySortKey.addedAt.title, minWidth: 84,
                          dropOrder: 1, sortStyle: .date),
    ]

    /// The cells Tab walks, in order. Tags open their editor from the row's plus or Command-T.
    static let editableColumns: [DictionarySortKey] = [.word, .replacement, .threshold]

    /// The preferred width of each column in points at the current zoom, measured from the
    /// header and every word in the current list, not only the rows a lazy stack has drawn.
    static func measuredWidths(for words: [CustomWord]) -> [DictionarySortKey: CGFloat] {
        let sortable: (DictionarySortKey) -> Bool = { key in
            columns.first { $0.key == key }?.isSortable ?? false
        }
        return [
            .word: MuesliTableMeasurement.preferredWidth(
                header: DictionarySortKey.word.title, values: words.map(\.word),
                cellSize: MuesliListMetrics.titleSize, cellWeight: .medium, sortable: sortable(.word)),
            .replacement: MuesliTableMeasurement.preferredWidth(
                header: DictionarySortKey.replacement.title, values: words.map { $0.replacement ?? "" },
                cellSize: MuesliListMetrics.titleSize, sortable: sortable(.replacement), extra: 12),
            .threshold: MuesliTableMeasurement.preferredWidth(
                header: DictionarySortKey.threshold.title,
                values: words.map { "\(DictionaryListLogic.percentLabel($0.matchingThreshold)) \(DictionaryListLogic.bandChip(for: $0.matchingThreshold))" },
                cellSize: 12, cellWeight: .medium, sortable: sortable(.threshold), extra: 48),
            .tags: MuesliTableMeasurement.preferredWidth(
                header: DictionarySortKey.tags.title,
                values: words.map { DictionaryListLogic.tagChips($0.tags).shown.joined(separator: " ") },
                cellSize: 11, cellWeight: .medium, sortable: sortable(.tags), extra: 42),
            .addedAt: MuesliTableMeasurement.preferredWidth(
                header: DictionarySortKey.addedAt.title, values: words.map { addedLabel($0.addedAt) },
                cellSize: 11, cellWeight: .medium, sortable: sortable(.addedAt)),
        ]
    }

    /// The labels one Match cell draws: the exact percent and the band, shown after the meter
    /// when the column is wide enough. The create row and every word row share this spec, so
    /// the create row's percent starts where the word rows' percentages start.
    struct MatchSpec: Equatable {
        let percent: String
        let band: String
        let showsMeter: Bool
    }

    static func matchSpec(threshold: Double, showsMeter: Bool) -> MatchSpec {
        MatchSpec(percent: DictionaryListLogic.percentLabel(threshold),
                  band: DictionaryListLogic.bandChip(for: threshold),
                  showsMeter: showsMeter)
    }

    static func matchSpec(threshold: Double, columnWidth: CGFloat?) -> MatchSpec {
        matchSpec(threshold: threshold, showsMeter: (columnWidth ?? 0) >= rem(matchWidth))
    }

    /// The row id of the new word row pinned above the first word.
    static let newRowID = UUID(uuidString: "00000000-0000-0000-0000-00000000FFFF")!

    /// The text a cell edits: the word, or its replacement, empty when it has none.
    static func text(of column: DictionarySortKey, in word: CustomWord) -> String {
        switch column {
        case .word: return word.word
        case .replacement: return word.replacement ?? ""
        case .threshold: return DictionaryListLogic.percentLabel(word.matchingThreshold)
        case .tags: return word.tags.joined(separator: ", ")
        case .addedAt: return ""
        }
    }

    /// The word after one cell's edit is saved, or nil when nothing would change or the word
    /// would be left empty. An edit keeps the word's id, date and tags.
    static func applying(_ value: String, to column: DictionarySortKey, of word: CustomWord) -> CustomWord? {
        var draft = DictionaryEditDraft(editing: word)
        switch column {
        case .word: draft.word = value
        case .replacement: draft.replacement = value
        case .threshold, .tags, .addedAt: return nil
        }
        return draft.committed(original: word, now: word.addedAt ?? Date())
    }

    /// The word with a new threshold, or nil when the value would not change.
    static func applying(threshold: Double, to word: CustomWord) -> CustomWord? {
        var draft = DictionaryEditDraft(editing: word)
        draft.threshold = min(max(threshold, CustomWord.thresholdRange.lowerBound), CustomWord.thresholdRange.upperBound)
        return draft.committed(original: word, now: word.addedAt ?? Date())
    }

    /// A threshold moved by whole percentage points, as the left and right arrows step it on a
    /// focused Match cell, held inside the range a word may carry.
    static func stepped(_ threshold: Double, by points: Int) -> Double {
        let percent = Int((threshold * 100).rounded()) + points
        let lower = Int((CustomWord.thresholdRange.lowerBound * 100).rounded())
        let upper = Int((CustomWord.thresholdRange.upperBound * 100).rounded())
        return Double(min(max(percent, lower), upper)) / 100
    }

    /// Where a threshold sits on the meter, from the loosest a word may be to the strictest.
    static func meterProgress(_ threshold: Double) -> Double {
        let range = CustomWord.thresholdRange
        return (threshold - range.lowerBound) / (range.upperBound - range.lowerBound)
    }

    /// The date a word was added, as "2 Dec 2026" in an English region, or nothing for a word
    /// imported without one.
    static func addedLabel(_ date: Date?, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        guard let date else { return "" }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("dMMMyyyy")
        return formatter.string(from: date)
    }

    /// The line VoiceOver reads for a word's row.
    static func accessibilityLabel(_ word: CustomWord) -> String {
        var parts = [word.word]
        let replacement = word.replacement.flatMap { $0.isEmpty ? nil : $0 }
        parts.append(replacement.map { "written as \($0)" } ?? "written the same as heard")
        let band = DictionaryThresholdPreset.band(for: word.matchingThreshold)
        parts.append("match \(DictionaryListLogic.percentLabel(word.matchingThreshold)), \(band.name)")
        if !word.tags.isEmpty { parts.append("tags \(word.tags.joined(separator: ", "))") }
        let added = addedLabel(word.addedAt)
        if !added.isEmpty { parts.append("added \(added)") }
        return parts.joined(separator: ", ")
    }
}

// MARK: - 5. EDIT DRAFT
/// The fields of one word as an edit changes them, or a new one when `id` is nil.
struct DictionaryEditDraft: Equatable {
    var id: UUID?
    var word: String
    var replacement: String
    var threshold: Double

    init(id: UUID? = nil, word: String = "", replacement: String = "",
         threshold: Double = Double(DictionaryBrowser.defaultThresholdPercent) / 100) {
        self.id = id
        self.word = word
        self.replacement = replacement
        self.threshold = threshold
    }

    init(editing word: CustomWord) {
        self.init(id: word.id, word: word.word, replacement: word.replacement ?? "", threshold: word.matchingThreshold)
    }

    var isNew: Bool { id == nil }

    private var trimmedWord: String { word.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedReplacement: String? {
        let value = replacement.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    var canSave: Bool { !trimmedWord.isEmpty }

    /// The entry to store, or nil when the word is empty or nothing changed. An edit keeps the
    /// original's id, date and tags.
    func committed(original: CustomWord?, now: Date) -> CustomWord? {
        guard canSave else { return nil }
        if let original {
            let unchanged = trimmedWord == original.word && trimmedReplacement == original.replacement
                && abs(threshold - original.matchingThreshold) < 0.001
            if unchanged { return nil }
            return CustomWord(id: original.id, word: trimmedWord, replacement: trimmedReplacement,
                              matchingThreshold: threshold, addedAt: original.addedAt, tags: original.tags)
        }
        return CustomWord(word: trimmedWord, replacement: trimmedReplacement, matchingThreshold: threshold, addedAt: now)
    }
}

// MARK: - 6. OPEN STATE
/// A state the Dictionary opens in. The app always opens with none; the screenshot reference
/// sets one to draw a cell being edited, with the text typed into it, and the marked words.
enum DictionaryOpenState: Equatable {
    case none
    case editing(DictionaryCell, text: String?)
    case marked(Set<UUID>)
    case tagsPanel(UUID)
}

// MARK: - 7. ACTION IDS
/// The ids of the panel's tag pages. The panel finds its cursor and runs Return by id, so a
/// fixed choice and a tag's choice must never share one: every fixed id and every tag prefix
/// below differ, which no tag name can bridge.
enum DictionaryActionIDs {
    static let tagFilterAll = "filter-tag-any"
    static let tagFilterUntagged = "filter-tag-untagged"
    static let newTag = "add-tag-create"

    static func tagFilter(_ tag: String) -> String { "filter-tag-named-\(tag)" }
    static func addTag(_ tag: String) -> String { "add-tag-named-\(tag)" }
    static func removeTag(_ tag: String) -> String { "remove-tag-named-\(tag)" }

    /// The ids of the Tag filter page, in the order it draws them.
    static func tagFilterPage(tags: [String]) -> [String] {
        [tagFilterAll, tagFilterUntagged] + tags.map(tagFilter)
    }

    /// The ids of an Add tag page, in the order it draws them.
    static func addTagPage(tags: [String]) -> [String] {
        tags.map(addTag) + [newTag]
    }
}
