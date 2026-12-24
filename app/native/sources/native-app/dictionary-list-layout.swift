// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The rules of the Dictionary as an editable table: its keys, its columns, the threshold presets,
// the filter chip label, click selection, the edit of one cell and what each key does.
// MARK: - 1. IMPORTS
import AppKit
import Foundation
import TranscriberCore

// MARK: - 2. SHORTCUTS
enum DictionaryShortcuts {
    /// Return puts the caret in the selected word's first cell, and Return again saves the cell.
    static let primary = TranscriberShortcut.returnKey
    static let add = TranscriberShortcut("n", [.command, .shift])
    static let actions = MeetingsBottomEdge.actionsShortcut
    static let threshold = TranscriberShortcut("m", [.command, .shift])
    static let tags = TranscriberShortcut("t", .command)
    static let duplicate = TranscriberShortcut("d", .command)
    static let select = TranscriberShortcut(key: .returnKey, [.command, .shift])
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let importFile = TranscriberShortcut("i", [.command, .shift])
    /// Command-E, as Export is on a meeting page.
    static let exportFile = TranscriberShortcut("e", .command)
    /// Select All in the Edit menu owns Command-A; the list takes it only while the search field
    /// is empty, where selecting its text means nothing.
    static let selectAll = TranscriberShortcut("a", .command)

    /// Every key the Dictionary list answers itself. None may belong to a menu item.
    static let listShortcuts: [TranscriberShortcut] = [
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

    /// The page bar already counts the words, so the field never repeats the total.
    static let searchPlaceholder = "Search words…"

    /// The one threshold term and its explanation, used by the column, the create row, the
    /// Match help and the Actions panel: Match sets how close the heard word must sound before
    /// Write as replaces it.
    static let matchTerm = "Match"
    static let matchTermExplanation = "Match is how close the heard word must sound before Write as replaces it."
    static let matchColumnHelp = matchTermExplanation
    static let createRowMatchHelp = matchTermExplanation
    /// The line under the Match rows of a menu, short enough to show whole.
    static let matchMenuSubtitle = "How close the heard word must sound."

    /// How a row's Tags cell draws: chips while they all stand whole in the column beside the add
    /// button, else the shared count trigger, so a clipped chip never replaces the full names. Three
    /// or more always count. The width is the column's, so hover and selection change nothing.
    enum TagCell: Equatable {
        case chips([String])
        case countButton
    }

    static func tagCell(tags: [String], columnWidth: CGFloat? = nil) -> TagCell {
        if tags.isEmpty { return .chips(tags) }
        if let columnWidth {
            return DictionaryTable.chipsWidth(tags) <= columnWidth ? .chips(tags) : .countButton
        }
        if TranscriberTagGroupLogic.collapsesToCountTrigger(count: tags.count) { return .countButton }
        return .chips(tags)
    }

    /// What the page says when a search, a filter or both leave no word, and the button that
    /// brings every word back.
    struct NothingFound: Equatable {
        let title: String
        let detail: String
        let action: String
    }

    static func nothingFound(query: DictionaryQuery, total: Int) -> NothingFound {
        let words = query.search.trimmingCharacters(in: .whitespacesAndNewlines)
        let all = total == 1 ? "the one word" : "all \(spelledOut(total)) words"
        if words.isEmpty {
            return NothingFound(title: "No words match the filters", detail: "Clear the filters to see \(all).",
                                action: "Clear filters")
        }
        if hasFilters(query) {
            return NothingFound(title: "No words match “\(words)”", detail: "Clear the search and the filters to see \(all).",
                                action: "Show all words")
        }
        return NothingFound(title: "No words match “\(words)”", detail: "Clear the search to see \(all).",
                            action: "Clear search")
    }

    /// A small count as a word, as a sentence writes it. The app speaks English in every region.
    private static func spelledOut(_ count: Int) -> String {
        let names = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
        return names.indices.contains(count) ? names[count] : "\(count)"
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

    /// The tags panel's rows as switches, for the overlay and the Tags page of a word's actions.
    static func tagsPanelSections(for word: CustomWord, allTags: [String], id: String,
                                  onToggle: @escaping (TagPanelRow) -> Void,
                                  onAdd: @escaping () -> Void) -> [TranscriberActionSection] {
        let rows = tagsPanelRows(tags: word.tags, allTags: allTags)
        let switches = rows.filter { !$0.isAdd }.map { row in
            TranscriberAction(id: "\(id)-\(row.title)", title: row.title, symbol: "",
                              mark: row.isOn ? .on : .off) { onToggle(row) }
        }
        let add = rows.filter(\.isAdd).map { row in
            TranscriberAction(id: "\(id)-add", title: row.title, symbol: "plus", symbolInMarkColumn: true, perform: onAdd)
        }
        // Switches keep the panel open. Add tag stands apart, since it closes it for the editor.
        return [
            TranscriberActionSection(id: "tags-panel", actions: switches, kind: .checkbox, staysOpen: true),
            TranscriberActionSection(id: "tags-panel-add", actions: add),
        ].filter { !$0.actions.isEmpty }
    }

    /// The edit session's context names the word and the column Save will write.
    static func editingBarDetail(word: String, column: DictionarySortKey) -> String {
        "\(word) · \(column.title)"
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

    /// The arrow gutter that separates Write as from Heard as clears the focused field outline
    /// and its focus ring, so the arrow never touches the field well.
    static func arrowGutterClearsFocusOutline(gutterWidth: CGFloat) -> Bool {
        gutterWidth >= TranscriberTheme.glyphSmall + TranscriberTheme.focusRingWidth * 2 + TranscriberTheme.focusRingGap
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
    static func selectAllApplies(focus: TranscriberKeyRouting.Focus, fieldIsEmpty: Bool, isEditing: Bool) -> Bool {
        guard !isEditing else { return false }
        switch focus {
        case .none: return true
        case .singleLineField: return fieldIsEmpty
        case .multiLineEditor: return false
        }
    }

    /// The stored word that already is `text`, compared without case or outer spaces. A word
    /// passes its own id, so it keeps its name while its capitals change.
    static func duplicate(of text: String, in words: [CustomWord], excluding id: UUID? = nil) -> CustomWord? {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        return words.first { word in
            word.id != id
                && word.word.trimmingCharacters(in: .whitespacesAndNewlines).compare(name, options: .caseInsensitive) == .orderedSame
        }
    }

    static func duplicateMessage(for word: String) -> String {
        "\(word) already exists. Enter a different spelling or open the existing word."
    }

    static let openWordTitle = "Open word"

    /// The new word row's own words.
    static let newRowBadge = "New"
    static let blankReplacementHint = "Leave Write as blank to keep the spoken spelling."
    static let addTagTitle = "Add tag"
    static let setMatchTitle = "Set match"
    /// The bar item Return opens while words are marked.
    static let bulkThresholdItemID = "dictionary.bulk-threshold"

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
        case moveUp, moveDown, edit, commitCell, escapeCell, clearMarked, clearQuery, toggleActions, openMatch, toggleMark, itemMenu
        case action(TranscriberShortcut)
        case ignore
    }

    /// What a key does while the action panel is closed. A cell holding the keyboard keeps every
    /// key but Return, which saves the cell, Escape, which reverts it and then leaves it, and
    /// Command-K, which saves and opens the panel. The arrows stay with its caret.
    /// Escape on the table clears the marked words first, then the search. With words marked,
    /// Return opens the Set match choices for them, as the key cap on that button says, instead of
    /// editing one and dropping the marks.
    /// Shift-Command-Return marks or unmarks the cursor word whether or not others are marked.
    static func outcome(
        for command: TranscriberListCommand,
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
            return hasMarked ? .openMatch : .edit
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
typealias DictionaryCell = TranscriberTableCell<UUID, DictionarySortKey>

/// The Dictionary as a table: Heard as, Write as, Match, Tags and Added, under headers that sort.
/// Tags and then Added give way in a narrow window, so the three cells that edit always show.
enum DictionaryTable {
    /// The caret after a match value, which says that it opens, with the gap before it.
    static let matchCaretRoom: CGFloat = 18
    static let matchWidth: CGFloat = 132 + matchCaretRoom
    /// The Match column without its meter, and with the percent alone.
    static let bandMatchWidth: CGFloat = 96 + matchCaretRoom
    static let percentMatchWidth: CGFloat = 56 + matchCaretRoom
    /// The widest chips a Tags column makes room for. Longer ones show their count instead.
    static let widestChips: CGFloat = 220
    /// The room a long word keeps before the date and then the tags give way to it.
    static let wordRoom: CGFloat = 120
    /// The room of the arrow that leads Write as, in points at 100 percent zoom.
    static let arrowGutter: CGFloat = 22
    /// What Write as says for a word that is written as heard.
    static let sameAsHeard = "Same as heard"

    /// How much of a match the column draws. A narrow page gives up the meter first and then the
    /// band's word, which the help and VoiceOver keep, before "Same as heard" is cut.
    enum MatchForm: CaseIterable, Equatable {
        case meter, band, percent

        var minWidth: CGFloat {
            switch self {
            case .meter: return DictionaryTable.matchWidth
            case .band: return DictionaryTable.bandMatchWidth
            case .percent: return DictionaryTable.percentMatchWidth
            }
        }
    }
    /// The leading check gutter every body row and header reserves, independent of whether
    /// checks are drawn, so bulk selection keeps every column still.
    static var selectionGutter: CGFloat {
        DictionaryBrowserMetrics.selectionWidth + rem(TranscriberInlineTableMetrics.columnGap)
    }
    static let columns: [TranscriberTableColumn<DictionarySortKey>] = [
        TranscriberTableColumn(key: .word, title: DictionarySortKey.word.title, minWidth: 96),
        // The header name stands over the words, which start after the arrow.
        TranscriberTableColumn(key: .replacement, title: DictionarySortKey.replacement.title, minWidth: 96,
                          headerInset: arrowGutter),
        TranscriberTableColumn(key: .threshold, title: DictionarySortKey.threshold.title, minWidth: matchWidth,
                          sortStyle: .number),
        TranscriberTableColumn(key: .tags, title: DictionarySortKey.tags.title, minWidth: 96, dropOrder: 2),
        TranscriberTableColumn(key: .addedAt, title: DictionarySortKey.addedAt.title, minWidth: 84,
                          dropOrder: 1, sortStyle: .date),
    ]

    /// The cells Tab walks, in order. Tags open their editor from the row's plus or Command-T.
    static let editableColumns: [DictionarySortKey] = [.word, .replacement, .threshold]

    /// The preferred width of each column in points at the current zoom, measured from the
    /// header and every word in the current list, not only the rows a lazy stack has drawn.
    static func measuredWidths(for words: [CustomWord], match: MatchForm = .meter) -> [DictionarySortKey: CGFloat] {
        let sortable: (DictionarySortKey) -> Bool = { key in
            columns.first { $0.key == key }?.isSortable ?? false
        }
        return [
            .word: TranscriberTableMeasurement.preferredWidth(
                header: DictionarySortKey.word.title, values: words.map(\.word),
                cellSize: TranscriberListMetrics.titleSize, cellWeight: .medium, sortable: sortable(.word)),
            .replacement: TranscriberTableMeasurement.preferredWidth(
                header: DictionarySortKey.replacement.title,
                values: words.map { $0.replacement.flatMap { $0.isEmpty ? nil : $0 } ?? sameAsHeard },
                cellSize: TranscriberListMetrics.titleSize, sortable: sortable(.replacement), extra: arrowGutter),
            .threshold: matchColumnWidth(for: words, match: match),
            .tags: max(TranscriberTableMeasurement.preferredWidth(
                header: DictionarySortKey.tags.title, values: [], sortable: sortable(.tags)),
                       words.map { tagsWidth($0.tags) }.max() ?? 0),
            .addedAt: TranscriberTableMeasurement.preferredWidth(
                header: DictionarySortKey.addedAt.title, values: words.map { addedLabel($0.addedAt) },
                cellSize: 11, cellWeight: .medium, sortable: sortable(.addedAt)),
        ]
    }

    /// Room for every band name beside each percent, whichever bands the words are in now, so a
    /// threshold stepped into a longer one still has its word whole.
    private static func matchColumnWidth(for words: [CustomWord], match: MatchForm) -> CGFloat {
        let percents = Set(words.map { DictionaryListLogic.percentLabel($0.matchingThreshold) })
        let values = percents.flatMap { percent in
            match == .percent ? [percent] : DictionaryThresholdPreset.allCases.map { "\(percent) \($0.name)" }
        }
        return TranscriberTableMeasurement.preferredWidth(
            header: DictionarySortKey.threshold.title, values: values, cellSize: 12, cellWeight: .medium,
            sortable: true, extra: (match == .meter ? 48 : 6) + matchCaretRoom)
    }

    /// The width a Tags cell needs for these tags as chips, with the add button a lit row shows
    /// after them, at the current zoom.
    static func chipsWidth(_ tags: [String]) -> CGFloat {
        let chips = tags.reduce(CGFloat(0)) { width, tag in
            width + TranscriberTableMeasurement.textWidth(tag, size: 11, weight: .medium)
                + 2 * TranscriberTheme.spacing6 + TranscriberTheme.spacing4
        }
        return chips + rem(tagAddSide) + 2 * rem(TranscriberInlineTableMetrics.cellInset)
    }

    /// The width of the "2 tags" button in its cell, at the current zoom.
    static func countButtonWidth(_ count: Int) -> CGFloat {
        TranscriberTableMeasurement.textWidth(TranscriberTagGroupLogic.countTriggerLabel(count), size: 12, weight: .medium)
            + TranscriberTheme.spacing4 + TranscriberTheme.glyphSmall + 2 * TranscriberTheme.spacing6
            + 2 * rem(TranscriberInlineTableMetrics.cellInset)
    }

    private static let tagAddSide: CGFloat = 18

    private static func tagsWidth(_ tags: [String]) -> CGFloat {
        guard !tags.isEmpty else { return 0 }
        let chips = chipsWidth(tags)
        return chips <= rem(widestChips) ? chips : countButtonWidth(tags.count)
    }

    /// Whether every column has given way and the rows still cannot hold their three editable
    /// fields, so the page stacks each row on two lines instead of cutting any value.
    static func stacksRows(tableWidth: CGFloat, scale: CGFloat) -> Bool {
        let columns = self.columns.filter { [.word, .replacement, .threshold].contains($0.key) }.map { column in
            var column = column
            if column.key == .threshold { column.minWidth = MatchForm.percent.minWidth }
            return column
        }
        let required = TranscriberInlineTableLayout.fixedWidth(columns, scale: scale)
            + columns.reduce(0) { $0 + $1.minWidth * scale }
        return tableWidth < required
    }

    /// The measured cells of one word set: every column's preferred width, the match column at
    /// each form it can take, and the needs the layout checks against. Measuring sets every word
    /// in type, so these are kept between the steps of a resize and measured again only when the
    /// words, the zoom or the font change.
    struct Measurements: Equatable {
        let widths: [DictionarySortKey: CGFloat]
        let bandMatchWidth: CGFloat
        let percentMatchWidth: CGFloat
        let replacementNeed: CGFloat
        let tagsNeed: CGFloat
    }

    /// The cells these words need, measured once.
    static func measure(for words: [CustomWord], scale: CGFloat) -> Measurements {
        Measurements(widths: measuredWidths(for: words),
                     bandMatchWidth: matchColumnWidth(for: words, match: .band),
                     percentMatchWidth: matchColumnWidth(for: words, match: .percent),
                     replacementNeed: replacementNeed(scale: scale),
                     tagsNeed: words.map { $0.tags.isEmpty ? 0 : countButtonWidth($0.tags.count) }.max() ?? 0)
    }

    /// The columns at `tableWidth` from cells measured earlier. What has no room gives way in one
    /// order, so no value is cut: the meter, the band's word, Added and then Tags. A column with
    /// room to spare lends it first to one that is short. A word or replacement longer than
    /// `wordRoom` is cut in its cell instead and takes no column with it.
    /// Sharing the width out is plain arithmetic, so a resize step re-runs only this and never
    /// sets a word in type again.
    static func layout(measurements: Measurements, tableWidth: CGFloat, scale: CGFloat)
        -> TranscriberTableColumnLayout<DictionarySortKey> {
        var measured = measurements.widths
        let needs: [DictionarySortKey: CGFloat] = [
            .word: min(measured[.word] ?? 0, wordRoom * scale),
            // As much room for the words as Heard as gets, after the arrow that leads them.
            .replacement: min(measured[.replacement] ?? 0,
                              max(measurements.replacementNeed, (wordRoom + arrowGutter) * scale)),
            .tags: measurements.tagsNeed,
            .addedAt: measured[.addedAt] ?? 0,
        ]
        // The meter leaves first, then the band word, and only then Added and Tags, so a narrow
        // page reads "85% ⌄" before it loses a whole column.
        let attempts: [(Set<DictionarySortKey>, MatchForm, CGFloat)] = [
            ([], .meter, measured[.threshold] ?? 0),
            ([], .band, measurements.bandMatchWidth),
            ([], .percent, measurements.percentMatchWidth),
            ([.addedAt], .percent, measurements.percentMatchWidth),
            ([.addedAt, .tags], .percent, measurements.percentMatchWidth),
        ]
        var result = TranscriberTableColumnLayout<DictionarySortKey>(columns: [], widths: [:])
        for (dropped, form, matchWidth) in attempts {
            let kept = self.columns.filter { !dropped.contains($0.key) }
            let columns = kept.map { column in
                var column = column
                if column.key == .threshold { column.minWidth = form.minWidth }
                return column
            }
            measured[.threshold] = matchWidth
            result = TranscriberInlineTableLayout.layout(columns, tableWidth: tableWidth, scale: scale,
                                                    measuredWidths: measured)
            result = lendingSpareRoom(result, needs: needs, scale: scale)
            let holds = result.columns.count == kept.count && kept.allSatisfy { column in
                (result.width(column.key) ?? 0) >= (needs[column.key] ?? 0).rounded(.down)
            }
            if holds { return result }
        }
        return result
    }

    /// The same columns with every text column at its need, taken from those that have more than
    /// theirs. The shared layout leaves one long word the room a shorter column is missing. A table
    /// too narrow for all the needs is returned as it is.
    private static func lendingSpareRoom(_ layout: TranscriberTableColumnLayout<DictionarySortKey>,
                                         needs: [DictionarySortKey: CGFloat], scale: CGFloat)
        -> TranscriberTableColumnLayout<DictionarySortKey> {
        var widths = layout.widths
        let text = layout.columns.filter { [.word, .replacement, .tags].contains($0.key) }
        var shortfall: CGFloat = 0
        var spare: [DictionarySortKey: CGFloat] = [:]
        for column in text {
            let width = widths[column.key] ?? 0
            let need = (needs[column.key] ?? 0).rounded(.down)
            shortfall += max(need - width, 0)
            spare[column.key] = max(width - max(need, (column.minWidth * scale).rounded(.down)), 0)
        }
        guard shortfall > 0, spare.values.reduce(0, +) >= shortfall else { return layout }
        for column in text {
            widths[column.key] = max(widths[column.key] ?? 0, (needs[column.key] ?? 0).rounded(.down))
        }
        for column in text.sorted(by: { (spare[$0.key] ?? 0) > (spare[$1.key] ?? 0) }) {
            let take = min(shortfall, spare[column.key] ?? 0)
            widths[column.key] = (widths[column.key] ?? 0) - take
            shortfall -= take
        }
        return TranscriberTableColumnLayout(columns: layout.columns, widths: widths)
    }

    /// The columns at `tableWidth`, measured from these words.
    static func layout(for words: [CustomWord], tableWidth: CGFloat, scale: CGFloat)
        -> TranscriberTableColumnLayout<DictionarySortKey> {
        layout(measurements: measure(for: words, scale: scale), tableWidth: tableWidth, scale: scale)
    }

    /// The width "Same as heard" takes after its arrow, at the current zoom.
    static func replacementNeed(scale: CGFloat) -> CGFloat {
        TranscriberTableMeasurement.textWidth(sameAsHeard, size: TranscriberListMetrics.titleSize)
            + (arrowGutter + 2 * TranscriberInlineTableMetrics.cellInset) * scale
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
        matchSpec(threshold: threshold, showsMeter: fits(.meter, columnWidth: columnWidth))
    }

    /// Whether a Match column of this width holds `form`. The layout rounds widths down, so a
    /// column at its floor is up to a point short of the zoomed floor, as 105 is of 105.6 at 110
    /// percent, and the floor is rounded the same way here.
    static func fits(_ form: MatchForm, columnWidth: CGFloat?, scale: CGFloat = rem(1)) -> Bool {
        (columnWidth ?? 0) >= (form.minWidth * scale).rounded(.down)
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

/// The measured cells of the Dictionary table, kept until the words, the zoom or the font change.
/// A window resize changes none of them, so each step shares the new table width out over the
/// cells already measured instead of setting every word in type again.
@MainActor
final class DictionaryTableWidthMemory {
    private struct Key: Equatable {
        let words: [CustomWord]
        let factor: CGFloat
        let font: String
    }

    private var key: Key?
    private var kept: DictionaryTable.Measurements?
    /// How often the cells were measured. A resize that changes no word measures nothing new.
    private(set) var measurementsMade = 0

    func layout(for words: [CustomWord], tableWidth: CGFloat, scale: CGFloat,
                factor: CGFloat = TranscriberTheme.zoom.factor) -> TranscriberTableColumnLayout<DictionarySortKey> {
        let next = Key(words: words, factor: factor, font: AppFonts.family)
        let measurements: DictionaryTable.Measurements
        if next == key, let existing = kept {
            measurements = existing
        } else {
            measurements = DictionaryTable.measure(for: words, scale: scale)
            key = next
            kept = measurements
            measurementsMade += 1
        }
        return DictionaryTable.layout(measurements: measurements, tableWidth: tableWidth, scale: scale)
    }
}

// MARK: - 5. EDIT DRAFT
/// The fields of one word as an edit changes them, or a new one when `id` is nil.
struct DictionaryEditDraft: Equatable {
    var id: UUID?
    var word: String
    var replacement: String
    var threshold: Double
    /// Tags set on the new word row, stored as the word is added.
    var tags: [String] = []

    init(id: UUID? = nil, word: String = "", replacement: String = "",
         threshold: Double = Double(DictionaryBrowser.defaultThresholdPercent) / 100, tags: [String] = []) {
        self.id = id
        self.word = word
        self.replacement = replacement
        self.threshold = threshold
        self.tags = tags
    }

    init(editing word: CustomWord) {
        self.init(id: word.id, word: word.word, replacement: word.replacement ?? "", threshold: word.matchingThreshold,
                  tags: word.tags)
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
        return CustomWord(word: trimmedWord, replacement: trimmedReplacement, matchingThreshold: threshold, addedAt: now,
                          tags: tags)
    }
}

// MARK: - 6. OPEN STATE
/// A state the Dictionary opens in. The app always opens with none; the screenshot reference
/// sets one to draw a cell being edited, with the text typed into it, and the marked words.
enum DictionaryOpenState: Equatable {
    case none
    case editing(DictionaryCell, text: String?)
    /// The insertion row open after Add word, holding the typed spellings.
    case adding(word: String, replacement: String)
    case marked(Set<UUID>)
    case tagsPanel(UUID)
    /// The match panel open under a word's Match cell.
    case matchPanel(UUID)
    /// The pointer resting on a word's row.
    case hovered(UUID)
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
