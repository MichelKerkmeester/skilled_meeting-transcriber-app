#### Editable table

The inline editable table of the Dictionary and People pages: a sortable header, sort chips, rows with inline fields, a value meter, group headers and disclosure rows. Tier 2, a behaviour model plus data-driven Root parts. Follows Untitled UI's Tables and the WAI-ARIA grid pattern.

**Anatomy.** Parts: header, sort chip, row, text cell, meter, group header, disclosure triangle and child row. `TranscriberTableHeader` lays out the columns and active sort arrow, `TranscriberTableSortChip` picks the sort key and direction, and cells switch between resting text, hover and an inline field.

**Variants and sizes.** Two axes. The cell state (`TranscriberInlineCellState`) has `rest`, `hover`, `focus` and `open`. The child row style (`TranscriberTableChildRow.Style`, passed as `style:`) has `item` and `showMore`, the visible Show N more button. `TranscriberInlineTableLayout` computes column widths and insets from the table width. The check gutter is reserved in every row and header whether or not checks are drawn, so bulk selection never shifts columns. A child row can take `detailLeading` and the `value` detail style so a folded date starts at its column's edge in that column's type, or `detailWidth` and `detailTrailingInset` for a trailing value. `guideOffset` draws an indent guide down a folded group. A column with `alignsTrailing` right-aligns its header and cells, and `headerInset` moves a name over values that start after a disclosure arrow. `TranscriberInlineTableLayout.rowWidth` ends rows before an always-visible scroll bar, also while a short list shows none. One row height per table. A column with a `wholeWidth` and a `dropOrder` leaves before it is cut under that width. People keeps its header above the scroll view and Dictionary pins it, so the headings never leave. In Dictionary the Match meter leaves first, then the band word, Added and Tags, and `DictionaryTable.layout` checks that no value is cut. A Match value carries a caret and opens its panel on the shared floating surface. A reason a value was refused stands inside the row's own plate. A group header has no rule, and one after the first takes 12 points above it. The disclosure triangle has a 24 point hit area with hover and the focus ring.

**States.** Rest, hover, focused, open, editing, selected and disabled. A cell whose panel is open, such as the Dictionary's Match value, wears the pressed fill with a `borderStrong` edge. A focused cell shows the edit field with the shared focus ring inside it, hover shows the cell hairline and a selected row uses the selection plate. An invalid cell shows the destructive edge, inside the ring while it is focused. Text never moves between these states.

**Keyboard and accessibility.** Up and Down move the selected row when no cell holds the keyboard. Arrows stay with the caret in an open cell. Return edits a row where supported and commits an open cell. On People it opens an unnamed voice's meeting. Marked Dictionary words open Set match instead. Tab and Shift-Tab commit and move through editable cells. Escape reverts changed text first and leaves on the next press. On People, Space plays or stops the selected voice only when the query is empty and no cell is editing. Left and Right fold rows under the same condition. Command-A marks shown words only in Dictionary, when not editing and either no text field has focus or the field is empty. VoiceOver reads the column, value and sort state. A row with a drag or context menu keeps the shared keyboard path.

**Usage.**

- Use it for the Dictionary table and the People table.
- Use `TranscriberListRow` for a one-line keyboard list and `TranscriberTableChildRow` for nested items.

Swift: `TranscriberEditableTable` with `TranscriberTableHeader`, `TranscriberTableSortChip`, `TranscriberTableGroupHeader` and `TranscriberTableChildRow` in `design-system/organisms/editable-table.swift`, and `TranscriberInlineEdit` and `TranscriberInlineTableLayout` in `inline-table-layout.swift`.

---

## Gallery

![Editable table gallery](../../../assets/screenshots/components/dark/inline-table-parts.png)

## Source

- [`editable-table.swift`](../../../native/sources/native-app/design-system/organisms/editable-table.swift)
- [`inline-table-layout.swift`](../../../native/sources/native-app/inline-table-layout.swift)
