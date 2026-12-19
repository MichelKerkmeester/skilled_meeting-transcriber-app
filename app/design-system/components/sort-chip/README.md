#### Sort chip

A compact chip that names the active sort and opens the shared Menu panel for sort key and direction. Tier 1, a single component. Follows Raycast's Dropdown chip.

**Anatomy.** Slots: icon, label, direction arrow and chevron. The label names the active key and the arrow shows ascending or descending.

**Variants and sizes.** No variant axis. `columns` supplies the sortable keys, `activeKey` and `ascending` pick the shown state and `onSort` receives a change. `MuesliSortChip.announcement(title:ascending:)` composes the button label as `Sort: <field>, ascending` or `Sort: <field>, descending` and `MuesliSortChip.help(title:ascending:)` composes the tooltip as `Sort by <field>, ascending` or `Sort by <field>, descending` from the same field and order parts. The compact form keeps the icon, direction arrow and chevron and drops the key words, so the announcement carries the field and order together on focus and hover.

**States.** Rest, hover, pressed, focused and open through the chip button and anchored panel.

**Keyboard and accessibility.** The chip is a button with the hint that it opens choices. Click, Return, Space or Down opens the Menu panel with the sort keys and order. VoiceOver reads the field and order together, such as "Sort: Last meeting, descending", even in the compact form.

**Usage.**

- Use it in the folder browser toolbar and other sortable list headers.
- Use `MuesliMenuButton` for a plain pull-down and `MuesliTableSortChip` inside an editable table header.

Swift: `MuesliSortChip(itemID:title:ascending:sections:width:compact:)` with `MuesliSortChip.announcement(title:ascending:)` and `MuesliSortChip.help(title:ascending:)` in `muesli-sort-chip.swift`.

---

## Gallery

![Sort chip gallery](../../../assets/screenshots/components/dark/sort-chip.png)

## Source

- [`muesli-sort-chip.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-sort-chip.swift)
