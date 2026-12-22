#### Editable table

The inline editable table of the Dictionary and People pages: a sortable header, sort chips, rows with inline fields, a value meter, group headers and disclosure rows. Tier 2, a behaviour model plus data-driven Root parts. Follows Untitled UI's Tables and the WAI-ARIA grid pattern.

**Anatomy.** Parts: header, sort chip, row, text cell, meter, group header, disclosure triangle and child row. `TranscriberTableHeader` lays out the columns and active sort arrow, `TranscriberTableSortChip` picks the sort key and direction, and cells switch between resting text, hover and an inline field.

**Variants and sizes.** One axis, `cellState`, with `rest`, `hover` and `focus`. `TranscriberInlineTableLayout` computes column widths and insets from the table width. The check gutter is reserved in every row and header whether or not checks are drawn, so bulk selection never shifts columns. A child row can take `detailLeading` and the `value` detail style so a folded date starts at its column's edge in that column's type, or `detailWidth` and `detailTrailingInset` for a trailing value. `guideOffset` draws an indent guide down a folded group, and the `childRowStyle` axis has `item` and `showMore`, the visible Show N more button. A column with `alignsTrailing` right-aligns its header and cells. One row height per table.

**States.** Rest, hover, focused, editing, selected and disabled. A focused cell shows the edit field with its edge, hover shows the row fill and a selected row uses the selection plate. Invalid values show the destructive edge.

**Keyboard and accessibility.** Grid semantics with arrow navigation between cells, Return or Space to edit, Tab to commit and move, Escape to leave the cell, Command-A, and type-ahead. VoiceOver reads the column, value and sort state. A row with a drag or context menu keeps the shared keyboard path.

**Usage.**

- Use it for the Dictionary table and the People table.
- Use `TranscriberListRow` for a one-line keyboard list and `TranscriberTableChildRow` for nested items.

Swift: `TranscriberTableHeader`, `TranscriberTableSortChip`, `TranscriberInlineEdit`, `TranscriberInlineTableLayout` and `TranscriberTableGroupHeader` in `editable-table.swift` and `inline-table-layout.swift`.

---

## Gallery

![Editable table gallery](../../../assets/screenshots/components/dark/inline-table-parts.png)

## Source

- [`editable-table.swift`](../../../native/sources/native-app/design-system/organisms/editable-table.swift)
