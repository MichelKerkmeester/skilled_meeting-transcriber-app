// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Editable Table
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The parts of an editable table, as Finder's list view and the Mac's Text Replacements table
// draw one: a 28 point header whose names sort the table, a sort chip for the keyboard, and
// cells that are plain text at rest, show a hairline when the pointer is on their row and a
// field well while they hold the keyboard. The rules behind them are in
// muesli-inline-table-layout.swift.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. CELL CHROME
/// What a cell draws around its content.
enum MuesliInlineCellState: Equatable {
    /// Plain text on the row, nothing around it.
    case rest
    /// The pointer is on the row: a Slate hairline says the cell can be edited.
    case hover
    /// The cell holds the keyboard: the raised field well with the strong field edge.
    case focus

    init(isFocused: Bool, isRowHovered: Bool) {
        self = isFocused ? .focus : (isRowHovered ? .hover : .rest)
    }

    /// The fill behind the cell, or nil for none.
    var fill: Color? { self == .focus ? MuesliTheme.backgroundRaised : nil }

    /// The edge of the cell, or nil for none.
    var edge: Color? {
        switch self {
        case .rest: return nil
        case .hover: return MuesliTheme.listBorder
        case .focus: return MuesliTheme.borderStrong
        }
    }
}

extension View {
    /// The box of one table cell: the cell inset on both sides, the 28 point height, and the
    /// fill and edge of its state. The inset is the same in every state, so text never moves.
    func muesliInlineCell(_ state: MuesliInlineCellState) -> some View {
        padding(.horizontal, rem(MuesliInlineTableMetrics.cellInset))
            .frame(minHeight: rem(MuesliInlineTableMetrics.cellHeight))
            .background {
                if let fill = state.fill {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium).fill(fill)
                }
            }
            .overlay {
                if let edge = state.edge {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                        .strokeBorder(edge, lineWidth: 1)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
    }
}

// MARK: - 3. TEXT CELL
/// One text cell: a native field at every moment, so a single click puts the caret in it and
/// dictation, paste, input methods and undo work as in any field. The page owns the text, so it
/// decides what Return, Escape and leaving the cell do.
struct MuesliInlineTextCell<Focus: Hashable>: View {
    let placeholder: String
    @Binding var text: String
    let focus: FocusState<Focus?>.Binding
    let focusValue: Focus
    /// True while this cell is the one being edited, which draws the well even before the field
    /// has taken the keyboard, as a screenshot of an edit shows it.
    var isEditing = false
    var isRowHovered = false
    var font: Font = MuesliTheme.font(size: MuesliListMetrics.titleSize)
    /// The resting value as it should look, such as a search match built with the shared
    /// `MuesliSearchHighlightLogic.attributed` or a softer ink. Nil draws it plain in the primary ink.
    var restingText: AttributedString? = nil
    var accessibilityLabel: String
    var onSubmit: () -> Void = {}
    /// Tab and Shift-Tab, the latter with `true`. Answer false to let the window move focus.
    var onTab: (Bool) -> Bool = { _ in false }

    private var isFocused: Bool { focus.wrappedValue == focusValue }

    var body: some View {
        TextField("", text: $text)
            .textFieldStyle(.plain)
            .focused(focus, equals: focusValue)
            .muesliField(placeholder, value: text, isFocused: isFocused,
                         font: font, accessibilityLabel: accessibilityLabel, chrome: .bare,
                         restingText: restingText)
            .muesliInlineCell(MuesliInlineCellState(isFocused: isFocused || isEditing, isRowHovered: isRowHovered))
            .onSubmit(onSubmit)
            .onKeyPress(keys: [.tab, KeyEquivalent("\u{19}")]) { press in
                guard !MuesliSearchFieldLogic.isComposing(in: NSApp.keyWindow) else { return .ignored }
                let backwards = press.key == KeyEquivalent("\u{19}") || press.modifiers.contains(.shift)
                return onTab(backwards) ? .handled : .ignored
            }
    }
}

// MARK: - 3b. ROOT
/// The data-driven Root of an editable table: the shared sortable header over the rows a page
/// supplies, in the order the page gives. The named slots are the header with its sort target
/// and direction arrow, each row, and the cells the row builder draws from the shared cell
/// parts (`MuesliInlineTextCell`, `MuesliInlineMeter`, `MuesliTableDisclosure` and
/// `MuesliTableChildRow`). It sits over the behaviour models in `muesli-inline-table-layout.swift`
/// and the same column layout every page measures through `MuesliInlineTableLayout.layout`.
struct MuesliEditableTable<Key: Hashable, Row: Identifiable, RowContent: View>: View {
    let columns: [MuesliTableColumn<Key>]
    let layout: MuesliTableColumnLayout<Key>
    let rows: [Row]
    /// Room before the first column, such as for the check boxes of marked rows.
    var leadingInset: CGFloat = 0
    let activeKey: Key?
    var ascending: Bool = true
    var onSort: (Key) -> Void = { _ in }
    @ViewBuilder let row: (Row) -> RowContent

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MuesliTableHeader(layout: layout, leadingInset: leadingInset, activeKey: activeKey,
                              ascending: ascending, onSort: onSort)
            ForEach(rows) { item in
                row(item)
            }
        }
    }
}

extension MuesliTableColumn {
    /// The alignment of the column's header label and values.
    var alignment: Alignment { alignsTrailing ? .trailing : .leading }
}

// MARK: - 4. HEADER
/// The column names over a table, 28 points tall on the page surface with the list hairline under
/// it. A sortable name is a button: a click sorts by it, a second click reverses, and the active
/// column shows its direction as a small arrow.
struct MuesliTableHeader<Key: Hashable>: View {
    let layout: MuesliTableColumnLayout<Key>
    /// Room before the first column, such as for the check boxes of marked rows.
    var leadingInset: CGFloat = 0
    let activeKey: Key?
    let ascending: Bool
    let onSort: (Key) -> Void

    var body: some View {
        HStack(spacing: rem(MuesliInlineTableMetrics.columnGap)) {
            if leadingInset > 0 {
                Color.clear.frame(width: max(leadingInset - rem(MuesliInlineTableMetrics.columnGap), 0), height: 1)
            }
            ForEach(layout.columns) { column in
                label(column)
                    .frame(width: layout.width(column.key), alignment: column.alignment)
            }
        }
        .padding(.horizontal, rem(MuesliInlineTableMetrics.horizontalInset))
        .frame(height: rem(MuesliInlineTableMetrics.headerHeight))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MuesliTheme.backgroundBase)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func label(_ column: MuesliTableColumn<Key>) -> some View {
        let isActive = column.key == activeKey
        let text = HStack(spacing: MuesliTheme.spacing4) {
            Text(column.title)
                .lineLimit(1)
            if isActive && column.isSortable {
                MuesliIcon((ascending) ? .arrowUp : .arrowDown, size: MuesliTheme.glyphSmall)
                    .accessibilityHidden(true)
            }
        }
        .font(MuesliTheme.font(size: MuesliInlineTableMetrics.headerLabelSize, weight: .medium))
        .foregroundStyle(isActive ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
        .padding(.horizontal, rem(MuesliInlineTableMetrics.cellInset))
        .frame(maxWidth: .infinity, minHeight: rem(MuesliInlineTableMetrics.headerHeight), alignment: column.alignment)
        .contentShape(Rectangle())

        if column.isSortable {
            Button { onSort(column.key) } label: { text }
                .buttonStyle(.plain)
                .help("Sort by \(column.title.lowercased())")
                .accessibilityLabel("Sort by \(column.title)")
                .accessibilityValue(MuesliInlineTableLayout.headerAccessibilityValue(
                    isActive: isActive, style: column.sortStyle, ascending: ascending))
                .accessibilityAddTraits(isActive ? [.isHeader, .isSelected] : .isHeader)
        } else {
            text.accessibilityAddTraits(.isHeader)
        }
    }
}

// MARK: - 5. SORT CHIP
/// The sort as a chip on the right of the search bar, for the keyboard and for anyone who does
/// not see the header arrow: the sortable columns, then the two directions of the active one.
struct MuesliTableSortChip<Key: Hashable>: View {
    let columns: [MuesliTableColumn<Key>]
    let activeKey: Key
    let ascending: Bool
    /// A narrow page shows only the column and an arrow, so the search field keeps its room.
    var compact = false
    let onSelect: (Key, Bool) -> Void

    private var active: MuesliTableColumn<Key>? { columns.first { $0.key == activeKey } }

    /// The chip and the Command-K Sort page share these choices, including the current direction.
    var sections: [MuesliActionSection] {
        var sections: [MuesliActionSection] = [MuesliActionSection(id: "sort-key", title: "Sort by", actions: columns.filter(\.isSortable).map { column in
            MuesliAction(id: "sort-\(column.key)", title: column.title, symbol: "arrow.up.arrow.down",
                         mark: column.key == activeKey ? .on : .off) {
                // A new column starts in its own first direction, as a header click does.
                onSelect(column.key, column.key == activeKey ? ascending : column.defaultAscending)
            }
        }, kind: .radio)]
        if let active, let style = active.sortStyle {
            sections.append(MuesliActionSection(id: "sort-order", title: "Order", actions: [
                MuesliAction(id: "sort-ascending", title: style.title(ascending: true), symbol: "arrow.up",
                             mark: ascending ? .on : .off) { onSelect(activeKey, true) },
                MuesliAction(id: "sort-descending", title: style.title(ascending: false), symbol: "arrow.down",
                             mark: !ascending ? .on : .off) { onSelect(activeKey, false) },
            ], kind: .radio))
        }
        return sections
    }

    var body: some View {
        MuesliMenuTrigger(itemID: "table-sort-" + label, title: label, sections: sections,
                          keepsSectionTitles: true, help: "Sort the table. \(label)", variant: .list) {
            MuesliScopeChipLabel(title: compact ? compactLabel : label)
                .muesliScopeChip()
        }
        .accessibilityLabel(label)
    }

    private var compactLabel: String {
        guard let active, active.isSortable else { return "Sort" }
        return MuesliInlineTableLayout.compactSortChipLabel(columnTitle: active.title, ascending: ascending)
    }

    private var label: String {
        guard let active, let style = active.sortStyle else { return "Sort" }
        return MuesliInlineTableLayout.sortChipLabel(columnTitle: active.title, style: style, ascending: ascending)
    }

}

// MARK: - 6. METER
/// A small horizontal bar for a value in a cell, such as a match threshold: a chip-surface track
/// and a secondary-ink fill. It carries no hue, because a plain value is not a state.
struct MuesliInlineMeter: View {
    /// From 0 to 1.
    let progress: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(MuesliTheme.surfacePrimary)
                Capsule()
                    .fill(MuesliTheme.textSecondary)
                    .frame(width: max(proxy.size.width * min(max(progress, 0), 1), rem(3)))
            }
        }
        .frame(width: rem(36), height: rem(4))
        .accessibilityHidden(true)
    }
}

// MARK: - 7. GROUP HEADER
/// The line over a group of rows: the small gray title of a list section and the count. A group
/// that waits on the reader, such as voices nobody has named, is pinned above the sort and takes
/// the needs-input amber with a dot, so the state never rests on the hue alone.
struct MuesliTableGroupHeader: View {
    let title: String
    let count: Int
    var needsAction = false
    /// A short line after the count, such as "Name voices in meetings".
    var note: String? = nil

    var body: some View {
        HStack(spacing: MuesliTheme.spacing6) {
            if needsAction {
                Circle().fill(MuesliTheme.warningText)
                    .frame(width: rem(6), height: rem(6))
                    .accessibilityHidden(true)
            }
            Text(title.uppercased())
                .font(MuesliTheme.font(size: MuesliInlineTableMetrics.headerLabelSize, weight: .semibold))
                .tracking(0.6)
            Text("\(count)")
                .font(MuesliTheme.font(size: MuesliInlineTableMetrics.headerLabelSize, weight: .medium))
                .monospacedDigit()
            if let note {
                Text(note)
                    .font(MuesliTheme.font(size: MuesliInlineTableMetrics.headerLabelSize))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(needsAction ? MuesliTheme.warningText : MuesliTheme.textTertiary)
        .padding(.horizontal, rem(MuesliInlineTableMetrics.horizontalInset + MuesliInlineTableMetrics.cellInset))
        .frame(height: rem(MuesliInlineTableMetrics.headerHeight))
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MuesliTablePinnedGroup.title(title, count: count))
        .accessibilityHint(note ?? "")
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - 8. DISCLOSURE
/// The triangle before a row whose children fold out under it, as Finder's list view draws one
/// for a folder: right while folded, down while open. The row's own keys fold it too.
struct MuesliTableDisclosure: View {
    let isExpanded: Bool
    let label: String
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .rotationEffect(.degrees(isExpanded ? 90 : 0))
                .frame(width: MuesliTableDisclosure.width, height: rem(MuesliInlineTableMetrics.cellHeight))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(isExpanded ? "Hide \(label)" : "Show \(label)")
        .accessibilityLabel(label)
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
    }

    static var width: CGFloat { rem(16) }
}

// MARK: - 9. CHILD ROW
/// One line folded out under a row: indented past the parent's disclosure, the secondary ink and
/// the same 36 point height, with a trailing value and a hint of what a click does.
///
/// A parent with columns passes `detailLeading` and `detailWidth`, so the value starts at the same
/// x as the parent's column and reads in the parent's value style, and `guideOffset`, so a quiet
/// vertical rule ties every child line to its parent. The `showMore` style turns the line into a
/// visible action that folds out more lines instead of reading like one more item.
struct MuesliTableChildRow: View {
    enum Style: Equatable {
        /// An item under the parent, opened by a click.
        case item
        /// The action that folds out more items: a caret, the label in the primary ink and the
        /// remaining count in the value column.
        case showMore
    }

    enum DetailStyle: Equatable {
        /// The small tertiary trailing note.
        case metadata
        /// The parent row's own value style, so a child value matches the column above it.
        case value
    }

    let title: String
    var detail: String? = nil
    var hint: String? = nil
    /// Room before the title, so it lines up under the parent's first text.
    var indent: CGFloat = 0
    /// Gives the trailing detail a column width of its own, so a folded date can line up under
    /// a table column instead of hugging the row's trailing edge.
    var detailWidth: CGFloat? = nil
    var detailTrailingInset: CGFloat = 0
    /// Where the detail column starts, measured from the row's first column like the parent's
    /// cells. Nil keeps the detail at the trailing edge.
    var detailLeading: CGFloat? = nil
    var detailStyle: DetailStyle = .metadata
    /// The x of the indent guide from the row's first column, usually under the parent's
    /// disclosure. Nil draws no guide.
    var guideOffset: CGFloat? = nil
    var style: Style = .item
    let onOpen: () -> Void

    @State private var isHovered = false

    private var rowInset: CGFloat { rem(MuesliInlineTableMetrics.horizontalInset) }
    private var cellInset: CGFloat { rem(MuesliInlineTableMetrics.cellInset) }
    private var gap: CGFloat { rem(MuesliInlineTableMetrics.columnGap) }

    var body: some View {
        Button(action: onOpen) {
            Group {
                if let detailLeading {
                    columnLine(detailLeading: detailLeading)
                } else {
                    trailingLine
                }
            }
            .frame(maxWidth: .infinity, minHeight: rem(MuesliInlineTableMetrics.rowHeight), alignment: .leading)
            .overlay(alignment: .leading) {
                if let guideOffset {
                    Rectangle()
                        .fill(MuesliTheme.listBorder)
                        .frame(width: MuesliTheme.hairline)
                        .padding(.leading, rowInset + guideOffset)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .background(MuesliSelectionPlate(isSelected: false, isHovering: isHovered,
                                             radius: rem(MuesliInlineTableMetrics.rowRadius)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(detail.map { "\(title), \($0)" } ?? title)
        .accessibilityHint(hint ?? "")
        .accessibilityAddTraits(style == .showMore ? .isButton : [])
    }

    /// The title with the detail held at the parent's column x.
    private func columnLine(detailLeading: CGFloat) -> some View {
        HStack(spacing: gap) {
            titleLabel
                .padding(.leading, indent + cellInset)
                .frame(width: max(detailLeading - gap, 0), alignment: .leading)
            if let detail {
                detailLabel(detail)
                    .frame(width: detailWidth, alignment: .leading)
            }
            if let hint, isHovered {
                hintLabel(hint)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, rowInset)
    }

    private var trailingLine: some View {
        HStack(spacing: gap) {
            titleLabel
            Spacer(minLength: rem(8))
            if let detail {
                detailLabel(detail)
                    .frame(width: detailWidth, alignment: detailWidth == nil ? .trailing : .leading)
                if detailTrailingInset > 0 {
                    Color.clear.frame(width: detailTrailingInset, height: 1)
                }
            }
            if let hint, isHovered {
                hintLabel(hint)
            }
        }
        .padding(.leading, indent + rowInset + cellInset)
        .padding(.trailing, rowInset + cellInset)
    }

    @ViewBuilder
    private var titleLabel: some View {
        switch style {
        case .item:
            Text(title)
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
        case .showMore:
            HStack(spacing: MuesliTheme.spacing6) {
                MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(MuesliTheme.calloutMedium())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(minHeight: rem(MuesliInlineTableMetrics.cellHeight))
            .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: MuesliTheme.hairline)
            }
        }
    }

    @ViewBuilder
    private func detailLabel(_ detail: String) -> some View {
        switch detailStyle {
        case .metadata:
            Text(detail)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textTertiary)
                .monospacedDigit()
                .lineLimit(1)
        case .value:
            Text(detail)
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize))
                .foregroundStyle(style == .showMore ? MuesliTheme.textTertiary : MuesliTheme.textSecondary)
                .monospacedDigit()
                .lineLimit(1)
                .padding(.horizontal, cellInset)
        }
    }

    private func hintLabel(_ hint: String) -> some View {
        Text(hint)
            .font(MuesliTheme.metadata())
            .foregroundStyle(MuesliTheme.textTertiary)
            .lineLimit(1)
    }
}
