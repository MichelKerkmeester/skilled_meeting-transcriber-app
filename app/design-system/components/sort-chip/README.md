#### Sort chip

A compact chip that names the active sort and opens the shared Menu panel for sort key and direction. Tier 1, a single component. Follows Raycast's Dropdown chip.

**Anatomy.** Slots: icon, label, direction arrow and chevron. The label names the active key and the arrow shows ascending or descending.

**Variants and sizes.** No variant axis. `columns` supplies the sortable keys, `activeKey` and `ascending` pick the shown state and `onSort` receives a change.

**States.** Rest, hover, pressed, focused and open through the chip button and anchored panel.

**Keyboard and accessibility.** The chip is a button with the hint that it opens choices. Click, Return, Space or Down opens the Menu panel with the sort keys and order. VoiceOver reads the active sort and direction.

**Usage.**

- Use it in the folder browser toolbar and other sortable list headers.
- Use `MuesliMenuButton` for a plain pull-down and `MuesliTableSortChip` inside an editable table header.

Swift: `MuesliSortChip(columns:activeKey:ascending:onSort:)` in `muesli-sort-chip.swift`.

---

## Gallery

![Sort chip gallery](../../../assets/screenshots/components/dark/sort-chip.png)

## Source

- [`muesli-sort-chip.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-sort-chip.swift)
