// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Inline Table Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The rules of an editable table, the list a page draws when every field of an item should show
// and change where it sits: the column widths and which columns give way in a narrow window,
// header sorting, the sort chip's words, one cell's edit from its first key to save or revert,
// the order Tab walks the cells and the container that places a row's views in every form. The
// views that draw the cells are in design-system/organisms/editable-table.swift.
// MARK: - 1. IMPORTS
import AppKit
import Foundation
import SwiftUI

// MARK: - 2. METRICS
/// The numbers of an editable table: the 36 point rows of every Raycast list, the 28 point
/// column header of the Shortcuts table, and a 28 point cell whose text keeps the same inset at
/// rest and in its focused well, so text never moves when a cell takes the keyboard.
enum TranscriberInlineTableMetrics {
    static let rowHeight: CGFloat = TranscriberListMetrics.rowHeight
    static let headerHeight: CGFloat = 28
    static let cellHeight: CGFloat = 28
    /// The row's text inset from the page edge: the list's 6 point margin and the row's 10,
    /// less the cell's own inset, so a cell's text lines up with the header label above it.
    static let horizontalInset: CGFloat = 8
    static let columnGap: CGFloat = 8
    static let cellInset: CGFloat = 8
    static let headerLabelSize: CGFloat = 11
    static let rowRadius: CGFloat = 8
}

// MARK: - 3. COLUMNS
/// How a column names its two sort directions.
enum TranscriberSortDirectionStyle: Equatable {
    case text, number, date

    func title(ascending: Bool) -> String {
        switch self {
        case .text: return ascending ? "A to Z" : "Z to A"
        case .number: return ascending ? "Low to high" : "High to low"
        case .date: return ascending ? "Oldest first" : "Newest first"
        }
    }
}

/// One column of an editable table. Its preferred width comes from the text it shows, not a
/// tuning fraction, and `dropOrder` names when the column gives way on a narrow window: the
/// lowest goes first, and a column without one always shows.
struct TranscriberTableColumn<Key: Hashable>: Identifiable, Equatable {
    let key: Key
    let title: String
    /// The narrowest the column draws, in points at 100 percent zoom, so a short value stays
    /// readable. The measured content width wins when it is larger.
    var minWidth: CGFloat = 64
    var dropOrder: Int? = nil
    /// Nil for a column that does not sort.
    var sortStyle: TranscriberSortDirectionStyle? = .text
    /// True for a count column, whose values and header label right-align so digits of the same
    /// place share one x down the column.
    var alignsTrailing = false
    /// Extra room before the header name, in points at 100 percent zoom, for a column whose
    /// values start after a disclosure arrow, so the name stands over the values.
    var headerInset: CGFloat = 0
    /// For a column whose value is useless when cut, such as an address, and that has a
    /// `dropOrder`: it shows only with room for its widest value or for this width, whichever
    /// is less, in points at 100 percent zoom. Nil lets the column truncate.
    var wholeWidth: CGFloat? = nil

    var id: Key { key }
    var isSortable: Bool { sortStyle != nil }

    /// The direction a first click picks: text from A, numbers and dates from the top, as Finder
    /// sorts names up and dates down.
    var defaultAscending: Bool { sortStyle == .text }
}

/// The columns a table shows at one width and how wide each is.
struct TranscriberTableColumnLayout<Key: Hashable>: Equatable {
    let columns: [TranscriberTableColumn<Key>]
    let widths: [Key: CGFloat]

    func width(_ key: Key) -> CGFloat? { widths[key] }
    func shows(_ key: Key) -> Bool { widths[key] != nil }
}

// MARK: - 4. MEASUREMENT
/// Measures the text a table shows at the current zoom. The layout itself stays a pure value:
/// the view measures the header and every row it draws, then passes the widths in, so the rules
/// can be tested without a window. The cell font is the Inter face the rows draw with, at the
/// zoomed point size, so a measurement matches what appears on screen.
enum TranscriberTableMeasurement {
    /// The width of one run of text in points at the current zoom, for a size in unzoomed points
    /// on the Raycast scale.
    static func textWidth(_ text: String, size: CGFloat, weight: NSFont.Weight = .regular) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let font = AppFonts.font(size: TranscriberTheme.textSize(size), weight: weight)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    /// A column's preferred width in points at the current zoom: the wider of its header label
    /// and its widest cell, each with the cell inset on both sides, plus any fixed chrome the
    /// cell draws, such as a disclosure triangle, an icon or a play button. `extra` and the
    /// depth step are in unzoomed points and follow the zoom. A sortable column leaves room for
    /// its direction arrow beside the header label.
    static func preferredWidth(
        header: String,
        values: [String],
        cellSize: CGFloat = TranscriberListMetrics.titleSize,
        cellWeight: NSFont.Weight = .regular,
        sortable: Bool = false,
        extra: CGFloat = 0,
        maxDepth: Int = 0,
        depthStep: CGFloat = 0
    ) -> CGFloat {
        let zoom = TranscriberTheme.zoom.factor
        let inset = 2 * TranscriberInlineTableMetrics.cellInset * zoom
        let arrow = sortable ? (rem(TranscriberInlineTableMetrics.columnGap / 2) + TranscriberTheme.glyphSmall) : 0
        let headerWidth = textWidth(header, size: TranscriberInlineTableMetrics.headerLabelSize, weight: .medium)
            + inset + arrow
        let widest = values.map { textWidth($0, size: cellSize, weight: cellWeight) }.max() ?? 0
        let cellWidth = widest + inset + extra * zoom + CGFloat(maxDepth) * depthStep * zoom
        return ceil(max(headerWidth, cellWidth))
    }
}

// MARK: - 5. LAYOUT
enum TranscriberInlineTableLayout {
    /// The columns that fit `tableWidth` and their widths, laid out from the widths their text
    /// needs rather than a fixed fraction.
    ///
    /// `scale` is the zoom factor, `rem(1)`, so a column gives way at the same unzoomed width at
    /// every zoom. `measuredWidths` holds each column's preferred content width in points at the
    /// current zoom, measured from the header and the widest row in the current list. A column
    /// without a measurement falls back to its minimum.
    ///
    /// Columns drop in their `dropOrder` until the rest fit their minimums. Number and date
    /// columns take their measured width, because a shortened number or date is useless, and the
    /// rest of the room is shared among the text columns in proportion to their measured need.
    /// When the total need exceeds the room, width is taken first from the column with the most
    /// excess over its equal fair share, never below its minimum, so only then does text truncate.
    static func layout<Key: Hashable>(
        _ columns: [TranscriberTableColumn<Key>],
        tableWidth: CGFloat,
        scale: CGFloat = 1,
        measuredWidths: [Key: CGFloat] = [:]
    ) -> TranscriberTableColumnLayout<Key> {
        var shown = columns
        let droppable = columns.filter { $0.dropOrder != nil }.sorted { ($0.dropOrder ?? 0) < ($1.dropOrder ?? 0) }
        for column in droppable where required(shown, scale: scale) > tableWidth {
            shown.removeAll { $0.key == column.key }
        }
        let inner = max(tableWidth - fixedWidth(shown, scale: scale), 0)
        guard !shown.isEmpty else { return TranscriberTableColumnLayout(columns: [], widths: [:]) }

        var floors: [Key: CGFloat] = [:]
        var preferred: [Key: CGFloat] = [:]
        for column in shown {
            let floor = column.minWidth * scale
            floors[column.key] = floor
            preferred[column.key] = max(measuredWidths[column.key] ?? 0, floor)
        }
        let totalPreferred = preferred.values.reduce(0, +)
        var widths: [Key: CGFloat] = [:]

        if totalPreferred <= inner {
            // Everything fits. Number and date columns take their measured width, and the room left
            // is shared among the text columns in proportion to the width their text needs.
            let fixedColumns = shown.filter { isFixedWidth($0) }
            let textColumns = shown.filter { !isFixedWidth($0) }
            for column in fixedColumns {
                widths[column.key] = preferred[column.key] ?? 0
            }
            let rest = max(inner - fixedColumns.reduce(0) { $0 + (preferred[$1.key] ?? 0) }, 0)
            let textNeed = textColumns.reduce(0) { $0 + (preferred[$1.key] ?? 0) }
            if textColumns.isEmpty {
                // Only number and date columns: they keep their measured width and leave the spare.
            } else if textNeed <= 0 {
                for column in textColumns {
                    widths[column.key] = rest / CGFloat(textColumns.count)
                }
            } else {
                for column in textColumns {
                    widths[column.key] = rest * (preferred[column.key] ?? 0) / textNeed
                }
            }
        } else {
            // The need exceeds the room. Take width from the column with the most excess over its
            // equal fair share first, then from the other columns above their floor, so the
            // greediest column is the one that truncates.
            widths = preferred
            var deficit = totalPreferred - inner
            let fairShare = inner / CGFloat(shown.count)
            while deficit > 0.0001 {
                var pick: Key?
                var pickExcess: CGFloat = 0
                for column in shown {
                    let target = max(fairShare, floors[column.key] ?? 0)
                    let excess = (widths[column.key] ?? 0) - target
                    if excess > pickExcess + 0.0001 {
                        pickExcess = excess
                        pick = column.key
                    }
                }
                guard let key = pick else { break }
                let take = min(deficit, pickExcess)
                widths[key] = (widths[key] ?? 0) - take
                deficit -= take
            }
            while deficit > 0.0001 {
                var pick: Key?
                var pickSlack: CGFloat = 0
                for column in shown {
                    let slack = (widths[column.key] ?? 0) - (floors[column.key] ?? 0)
                    if slack > pickSlack + 0.0001 {
                        pickSlack = slack
                        pick = column.key
                    }
                }
                guard let key = pick else { break }
                let take = min(deficit, pickSlack)
                widths[key] = (widths[key] ?? 0) - take
                deficit -= take
            }
            if deficit > 0.0001 {
                // The minimums alone exceed the room: every column shrinks in proportion, so the
                // row stays inside the table instead of running off the page.
                let total = widths.values.reduce(0, +)
                if total > 0 {
                    let squeeze = inner / total
                    for column in shown {
                        widths[column.key] = (widths[column.key] ?? 0) * squeeze
                    }
                }
            }
        }

        var rounded: [Key: CGFloat] = [:]
        for column in shown {
            rounded[column.key] = max((widths[column.key] ?? 0).rounded(.down), 0)
        }
        let cut = shown.filter { column in
            guard let whole = column.wholeWidth, column.dropOrder != nil else { return false }
            return (rounded[column.key] ?? 0) < min(preferred[column.key] ?? 0, whole * scale).rounded(.down)
        }.min { ($0.dropOrder ?? 0) < ($1.dropOrder ?? 0) }
        if let cut {
            return layout(shown.filter { $0.key != cut.key }, tableWidth: tableWidth,
                          scale: scale, measuredWidths: measuredWidths)
        }
        return TranscriberTableColumnLayout(columns: shown, widths: rounded)
    }

    /// The room an always-visible scroll bar takes inside its scroll view. An overlay bar floats
    /// over the rows and takes none.
    static func scrollerRoom(scrollerStyle: NSScroller.Style = NSScroller.preferredScrollerStyle) -> CGFloat {
        scrollerStyle == .legacy ? NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy) : 0
    }

    /// The width a table's or a list's rows lay out in: the scroll view less its margins and the
    /// room of an always-visible scroll bar. The room is kept while the list is short and shows
    /// no bar, so rows end on one x and nothing shifts while a search shortens the list.
    static func rowWidth(scrollWidth: CGFloat, margins: CGFloat,
                         scrollerStyle: NSScroller.Style = NSScroller.preferredScrollerStyle) -> CGFloat {
        max(scrollWidth - margins - scrollerRoom(scrollerStyle: scrollerStyle), 0)
    }

    /// Number and date columns keep their measured width, while text columns share the remaining room.
    static func isFixedWidth<Key: Hashable>(_ column: TranscriberTableColumn<Key>) -> Bool {
        column.sortStyle == .number || column.sortStyle == .date
    }

    /// The width the insets and the gaps take from a row of `columns`.
    static func fixedWidth<Key: Hashable>(_ columns: [TranscriberTableColumn<Key>], scale: CGFloat) -> CGFloat {
        2 * TranscriberInlineTableMetrics.horizontalInset * scale
            + CGFloat(max(columns.count - 1, 0)) * TranscriberInlineTableMetrics.columnGap * scale
    }

    private static func required<Key: Hashable>(_ columns: [TranscriberTableColumn<Key>], scale: CGFloat) -> CGFloat {
        fixedWidth(columns, scale: scale) + columns.reduce(0) { $0 + $1.minWidth * scale }
    }

    /// The sort after a click on a header: the same column reverses, another column starts in
    /// its own first direction, and a column that does not sort changes nothing.
    static func headerClick<Key: Hashable>(
        _ column: TranscriberTableColumn<Key>,
        activeKey: Key,
        ascending: Bool
    ) -> (key: Key, ascending: Bool) {
        guard column.isSortable else { return (activeKey, ascending) }
        return column.key == activeKey ? (activeKey, !ascending) : (column.key, column.defaultAscending)
    }

    /// The chip that names the sort beside the search field, as Finder's View Options and a
    /// Notion sort name the field and the direction: "Sort: Heard as, A to Z".
    static func sortChipLabel(columnTitle: String, style: TranscriberSortDirectionStyle, ascending: Bool) -> String {
        "Sort: \(columnTitle), \(style.title(ascending: ascending))"
    }

    /// The sort chip on a narrow page: the column and an arrow, "Added ↓".
    static func compactSortChipLabel(columnTitle: String, ascending: Bool) -> String {
        "\(columnTitle) \(ascending ? "↑" : "↓")"
    }

    /// What VoiceOver reads for a header: its name, then the direction when the table sorts by it.
    static func headerAccessibilityValue(isActive: Bool, style: TranscriberSortDirectionStyle?, ascending: Bool) -> String {
        guard isActive, let style else { return "" }
        return "Sorted \(style.title(ascending: ascending))"
    }
}

// MARK: - 5. CELL FOCUS ORDER
/// One cell of a table: a row and the column it sits in.
struct TranscriberTableCell<Row: Hashable, Column: Hashable>: Hashable {
    let row: Row
    let column: Column
}

enum TranscriberInlineTableFocus {
    /// The cell Tab moves to, or Shift-Tab when `backwards`: the next editable column of the row,
    /// then the first editable column of the next row, as Airtable and Numbers walk a grid. Nil
    /// past either end, where the keyboard leaves the table.
    static func next<Row: Hashable, Column: Hashable>(
        from cell: TranscriberTableCell<Row, Column>,
        rows: [Row],
        columns: [Column],
        backwards: Bool = false
    ) -> TranscriberTableCell<Row, Column>? {
        guard let rowIndex = rows.firstIndex(of: cell.row),
              let columnIndex = columns.firstIndex(of: cell.column),
              !columns.isEmpty else { return nil }
        let flat = rowIndex * columns.count + columnIndex + (backwards ? -1 : 1)
        guard flat >= 0, flat < rows.count * columns.count else { return nil }
        return TranscriberTableCell(row: rows[flat / columns.count], column: columns[flat % columns.count])
    }

    /// The row the arrow keys move to when no cell holds the keyboard, clamped at both ends.
    static func row<Row: Hashable>(after current: Row?, in rows: [Row], by offset: Int) -> Row? {
        TranscriberListSelection.moved(current, in: rows, by: offset)
    }
}

// MARK: - 6. CELL EDIT
/// The text of the one cell being edited. A cell is plain text at rest. The first key or click
/// starts an edit from the stored value, Return or leaving the cell saves it and Escape puts the
/// stored value back.
struct TranscriberInlineEdit<Cell: Hashable>: Equatable {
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

    func reverted() -> TranscriberInlineEdit {
        TranscriberInlineEdit(cell: cell, original: original)
    }
}

// MARK: - 7. SORT MEMORY
/// The sort a table was left in, kept per page in the user defaults as the zoom level is, so a
/// page opens sorted the way it was last read. A stored column the page lacks falls back.
struct TranscriberTableSortMemory {
    let page: String
    var defaults: UserDefaults = .standard

    private var keyName: String { "transcriber.tableSort.\(page).key" }
    private var ascendingName: String { "transcriber.tableSort.\(page).ascending" }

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
enum TranscriberTablePinnedGroup {
    /// The header line of a group that stays above the sorted rows: its title and how many rows
    /// it holds, "Needs a name, 2".
    static func title(_ title: String, count: Int) -> String {
        "\(title), \(count)"
    }
}

// MARK: - 9. ROW PLACEMENT
/// Where one view of a table row stands: on which line, how far in and how much of the line it
/// takes. Lines draw in the order of their numbers, and the views of one line in the order the
/// row lists them.
struct TranscriberTableRowPlace: Equatable {
    var line = 0
    /// Where the line starts, said by its first view.
    var leading: CGFloat = 0
    /// True for a view that takes the room the others of its line leave. Any other takes its own width.
    var fills = false
    /// The room over and under the line, said by its first view.
    var above: CGFloat = 0
    var below: CGFloat = 0
    /// The least height of the line, said by its first view. A lower view stands in its middle.
    var minHeight: CGFloat = 0
}

private struct TranscriberTableRowPlaceKey: LayoutValueKey {
    static let defaultValue = TranscriberTableRowPlace()
}

extension View {
    /// Places this view in a `TranscriberTableRowLayout`. It goes last, since a modifier around it
    /// would hide the place from the row.
    func transcriberTableRowPlace(_ place: TranscriberTableRowPlace) -> some View {
        layoutValue(key: TranscriberTableRowPlaceKey.self, value: place)
    }
}

/// The one container of an editing row in every form. A row that draws each form in its own branch
/// builds its fields anew when a zoom or a narrower window switches them, which takes the keyboard
/// from somebody typing and saves a half typed value. Here the views stay and only move, so a row
/// gives each of them one identity and one order in every form.
struct TranscriberTableRowLayout: Layout {
    /// The gap between two views of a line.
    let spacing: CGFloat

    private struct Slot {
        let index: Int
        let leading: CGFloat
        let middle: CGFloat
        let width: CGFloat
    }

    private func arrange(width: CGFloat?, subviews: Subviews) -> (size: CGSize, slots: [Slot]) {
        let places = subviews.map { $0[TranscriberTableRowPlaceKey.self] }
        let room = width.flatMap { $0.isFinite ? $0 : nil }
        var slots: [Slot] = []
        var top: CGFloat = 0
        var widest: CGFloat = 0
        for number in Set(places.map(\.line)).sorted() {
            let line = places.indices.filter { places[$0].line == number }
            let first = places[line[0]]
            var sizes = line.map { places[$0].fills ? CGSize.zero : subviews[$0].sizeThatFits(.unspecified) }
            let taken = first.leading + sizes.reduce(0) { $0 + $1.width } + spacing * CGFloat(line.count - 1)
            let filling = line.filter { places[$0].fills }.count
            for (position, index) in line.enumerated() where places[index].fills {
                let share = room.map { max($0 - taken, 0) / CGFloat(filling) }
                let fitted = subviews[index].sizeThatFits(ProposedViewSize(width: share, height: nil))
                sizes[position] = CGSize(width: share ?? fitted.width, height: fitted.height)
            }
            let height = max(first.minHeight, sizes.map(\.height).max() ?? 0)
            top += first.above
            var leading = first.leading
            for (index, size) in zip(line, sizes) {
                slots.append(Slot(index: index, leading: leading, middle: top + height / 2, width: size.width))
                leading += size.width + spacing
            }
            widest = max(widest, leading - spacing)
            top += height + first.below
        }
        let fillsRoom = places.contains { $0.fills }
        return (CGSize(width: max(widest, fillsRoom ? (room ?? 0) : 0), height: top), slots)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for slot in arrange(width: bounds.width, subviews: subviews).slots {
            subviews[slot.index].place(at: CGPoint(x: bounds.minX + slot.leading, y: bounds.minY + slot.middle),
                                       anchor: .leading,
                                       proposal: ProposedViewSize(width: slot.width, height: nil))
        }
    }
}
