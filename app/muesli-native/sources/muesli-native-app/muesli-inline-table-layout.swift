// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Inline Table Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The rules of an editable table, the list a page draws when every field of an item should show
// and change where it sits: the column widths and which columns give way in a narrow window,
// header sorting, the sort chip's words, one cell's edit from its first key to save or revert,
// and the order Tab walks the cells. The views that draw them are in muesli-inline-table.swift.
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. METRICS
/// The numbers of an editable table: the 36 point rows of every Raycast list, the 28 point
/// column header of the Shortcuts table, and a 28 point cell whose text keeps the same inset at
/// rest and in its focused well, so text never moves when a cell takes the keyboard.
enum MuesliInlineTableMetrics {
    static let rowHeight: CGFloat = MuesliListMetrics.rowHeight
    static let headerHeight: CGFloat = 28
    static let cellHeight: CGFloat = 28
    /// The row's text inset from the page edge: the list's 6 point margin and the row's 10,
    /// less the cell's own inset, so a cell's text lines up with the header label above it.
    static let horizontalInset: CGFloat = 8
    static let columnGap: CGFloat = 8
    static let cellInset: CGFloat = 8
    static let headerLabelSize: CGFloat = 11
    static let rowRadius: CGFloat = 7
}

// MARK: - 3. COLUMNS
/// How a column names its two sort directions.
enum MuesliSortDirectionStyle: Equatable {
    case text, number, date

    func title(ascending: Bool) -> String {
        switch self {
        case .text: return ascending ? "A to Z" : "Z to A"
        case .number: return ascending ? "Low to high" : "High to low"
        case .date: return ascending ? "Oldest first" : "Newest first"
        }
    }
}

/// One column of an editable table. `fraction` shares out the width the minimums leave, and
/// `dropOrder` names when the column gives way on a narrow window: the lowest goes first, and a
/// column without one always shows.
struct MuesliTableColumn<Key: Hashable>: Identifiable, Equatable {
    let key: Key
    let title: String
    var fraction: CGFloat = 1
    /// The narrowest the column draws, in points at 100 percent zoom.
    var minWidth: CGFloat = 64
    var dropOrder: Int? = nil
    /// Nil for a column that does not sort.
    var sortStyle: MuesliSortDirectionStyle? = .text

    var id: Key { key }
    var isSortable: Bool { sortStyle != nil }

    /// The direction a first click picks: text from A, numbers and dates from the top, as Finder
    /// sorts names up and dates down.
    var defaultAscending: Bool { sortStyle == .text }
}

/// The columns a table shows at one width and how wide each is.
struct MuesliTableColumnLayout<Key: Hashable>: Equatable {
    let columns: [MuesliTableColumn<Key>]
    let widths: [Key: CGFloat]

    func width(_ key: Key) -> CGFloat? { widths[key] }
    func shows(_ key: Key) -> Bool { widths[key] != nil }
}

// MARK: - 4. LAYOUT
enum MuesliInlineTableLayout {
    /// The columns that fit `tableWidth` and their widths. `scale` is the zoom factor, `rem(1)`,
    /// so a column gives way at the same unzoomed width at every zoom. Columns drop in their
    /// `dropOrder` until the rest fit their minimums, and the width left over is shared by fraction.
    static func layout<Key: Hashable>(
        _ columns: [MuesliTableColumn<Key>],
        tableWidth: CGFloat,
        scale: CGFloat = 1
    ) -> MuesliTableColumnLayout<Key> {
        var shown = columns
        let droppable = columns.filter { $0.dropOrder != nil }.sorted { ($0.dropOrder ?? 0) < ($1.dropOrder ?? 0) }
        for column in droppable where required(shown, scale: scale) > tableWidth {
            shown.removeAll { $0.key == column.key }
        }
        let inner = max(tableWidth - fixedWidth(shown, scale: scale), 0)
        let minimums = shown.reduce(0) { $0 + $1.minWidth * scale }
        let spare = max(inner - minimums, 0)
        let totalFraction = shown.reduce(0) { $0 + $1.fraction }
        // Below the narrowest width every column keeps its share of the minimums, so the row
        // shrinks evenly instead of running off the page.
        let squeeze = minimums > 0 ? min(inner / minimums, 1) : 1
        var widths: [Key: CGFloat] = [:]
        for column in shown {
            let share = totalFraction > 0 ? spare * column.fraction / totalFraction : 0
            widths[column.key] = (column.minWidth * scale * squeeze + share).rounded(.down)
        }
        return MuesliTableColumnLayout(columns: shown, widths: widths)
    }

    /// The width the insets and the gaps take from a row of `columns`.
    private static func fixedWidth<Key: Hashable>(_ columns: [MuesliTableColumn<Key>], scale: CGFloat) -> CGFloat {
        2 * MuesliInlineTableMetrics.horizontalInset * scale
            + CGFloat(max(columns.count - 1, 0)) * MuesliInlineTableMetrics.columnGap * scale
    }

    private static func required<Key: Hashable>(_ columns: [MuesliTableColumn<Key>], scale: CGFloat) -> CGFloat {
        fixedWidth(columns, scale: scale) + columns.reduce(0) { $0 + $1.minWidth * scale }
    }

    /// The sort after a click on a header: the same column reverses, another column starts in
    /// its own first direction, and a column that does not sort changes nothing.
    static func headerClick<Key: Hashable>(
        _ column: MuesliTableColumn<Key>,
        activeKey: Key,
        ascending: Bool
    ) -> (key: Key, ascending: Bool) {
        guard column.isSortable else { return (activeKey, ascending) }
        return column.key == activeKey ? (activeKey, !ascending) : (column.key, column.defaultAscending)
    }

    /// The chip that names the sort beside the search field, as Finder's View Options and a
    /// Notion sort name the field and the direction: "Sort: Heard as, A to Z".
    static func sortChipLabel(columnTitle: String, style: MuesliSortDirectionStyle, ascending: Bool) -> String {
        "Sort: \(columnTitle), \(style.title(ascending: ascending))"
    }

    /// The sort chip on a narrow page: the column and an arrow, "Added ↓".
    static func compactSortChipLabel(columnTitle: String, ascending: Bool) -> String {
        "\(columnTitle) \(ascending ? "↑" : "↓")"
    }

    /// What VoiceOver reads for a header: its name, then the direction when the table sorts by it.
    static func headerAccessibilityValue(isActive: Bool, style: MuesliSortDirectionStyle?, ascending: Bool) -> String {
        guard isActive, let style else { return "" }
        return "Sorted \(style.title(ascending: ascending))"
    }
}

// MARK: - 5. CELL FOCUS ORDER
/// One cell of a table: a row and the column it sits in.
struct MuesliTableCell<Row: Hashable, Column: Hashable>: Hashable {
    let row: Row
    let column: Column
}

enum MuesliInlineTableFocus {
    /// The cell Tab moves to, or Shift-Tab when `backwards`: the next editable column of the row,
    /// then the first editable column of the next row, as Airtable and Numbers walk a grid. Nil
    /// past either end, where the keyboard leaves the table.
    static func next<Row: Hashable, Column: Hashable>(
        from cell: MuesliTableCell<Row, Column>,
        rows: [Row],
        columns: [Column],
        backwards: Bool = false
    ) -> MuesliTableCell<Row, Column>? {
        guard let rowIndex = rows.firstIndex(of: cell.row),
              let columnIndex = columns.firstIndex(of: cell.column),
              !columns.isEmpty else { return nil }
        let flat = rowIndex * columns.count + columnIndex + (backwards ? -1 : 1)
        guard flat >= 0, flat < rows.count * columns.count else { return nil }
        return MuesliTableCell(row: rows[flat / columns.count], column: columns[flat % columns.count])
    }

    /// The row the arrow keys move to when no cell holds the keyboard, clamped at both ends.
    static func row<Row: Hashable>(after current: Row?, in rows: [Row], by offset: Int) -> Row? {
        MuesliListSelection.moved(current, in: rows, by: offset)
    }
}

// MARK: - 6. CELL EDIT
/// The text of the one cell being edited. A cell is plain text at rest. The first key or click
/// starts an edit from the stored value, Return or leaving the cell saves it and Escape puts the
/// stored value back.
struct MuesliInlineEdit<Cell: Hashable>: Equatable {
    let cell: Cell
    let original: String
    var text: String

    init(cell: Cell, original: String, text: String? = nil) {
        self.cell = cell
        self.original = original
        self.text = text ?? original
    }

    enum Commit: Equatable {
        /// Nothing changed, so nothing is stored.
        case unchanged
        /// The trimmed text to store.
        case save(String)
        /// The cell may not be empty, so the stored value stays.
        case refuse
    }

    enum Escape: Equatable {
        /// Typed text goes back to the stored value and the cell keeps the keyboard.
        case revert
        /// The cell already shows the stored value, so the keyboard leaves it.
        case leave
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isChanged: Bool { Self.trimmed(text) != Self.trimmed(original) }

    /// What saving the cell does. A cell that `allowsEmpty`, such as an optional replacement,
    /// stores an empty value as cleared.
    func commit(allowsEmpty: Bool) -> Commit {
        let value = Self.trimmed(text)
        if value.isEmpty && !allowsEmpty { return .refuse }
        return isChanged ? .save(value) : .unchanged
    }

    /// Escape reverts typed text first and leaves the cell on a second press, so one stray key
    /// never throws away an edit and the keyboard never sticks in a cell.
    var escape: Escape { text == original ? .leave : .revert }

    func reverted() -> MuesliInlineEdit {
        MuesliInlineEdit(cell: cell, original: original)
    }
}

// MARK: - 7. SORT MEMORY
/// The sort a table was left in, kept per page in the user defaults as the zoom level is, so a
/// page opens sorted the way it was last read. A stored column the page lacks falls back.
struct MuesliTableSortMemory {
    let page: String
    var defaults: UserDefaults = .standard

    private var keyName: String { "muesli.tableSort.\(page).key" }
    private var ascendingName: String { "muesli.tableSort.\(page).ascending" }

    func load<Key: RawRepresentable>(fallback: Key, fallbackAscending: Bool) -> (key: Key, ascending: Bool)
    where Key.RawValue == String {
        guard let raw = defaults.string(forKey: keyName), let key = Key(rawValue: raw) else {
            return (fallback, fallbackAscending)
        }
        let ascending = defaults.object(forKey: ascendingName) as? Bool ?? fallbackAscending
        return (key, ascending)
    }

    func save<Key: RawRepresentable>(_ key: Key, ascending: Bool) where Key.RawValue == String {
        defaults.set(key.rawValue, forKey: keyName)
        defaults.set(ascending, forKey: ascendingName)
    }
}

// MARK: - 8. PINNED GROUP
enum MuesliTablePinnedGroup {
    /// The header line of a group that stays above the sorted rows: its title and how many rows
    /// it holds, "Needs a name, 2".
    static func title(_ title: String, count: Int) -> String {
        "\(title), \(count)"
    }
}
