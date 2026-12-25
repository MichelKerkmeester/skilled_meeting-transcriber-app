#### Sort chip

A compact chip that names the active sort and opens the shared Menu panel for sort key and direction. Tier 1, a single component. Follows Raycast's Dropdown chip.

**Anatomy.** The `chip` face of `transcriberTriggerChrome` at the 28 point regular height, holding the label, the direction arrow and the chevron, such as "Name ↑". The sort icon takes the label's place in the compact form. The label names the active key and the arrow shows ascending or descending.

**Variants and sizes.** No variant axis. `sections` supplies the sortable keys and the two directions. `title` and `ascending` pick the shown state. A change arrives through the actions of those sections. `TranscriberSortChip.announcement(title:ascending:)` composes the button label as `Sort: <field>, ascending` or `Sort: <field>, descending` and `TranscriberSortChip.help(title:ascending:)` composes the tooltip as `Sort by <field>, ascending` or `Sort by <field>, descending` with the field name lowercased, from the same field and order parts. The compact form shows one sort glyph and drops the key words, the direction arrow and the chevron, so the announcement carries the field and order together on focus and hover.

**States.** Rest, hover, pressed, focused and open come from the chip face. Disabled draws the key name in `textTertiary`.

**Keyboard and accessibility.** The chip is a button with the hint that it opens choices. Click, Return, Space or Down opens the Menu panel with the sort keys and order. VoiceOver reads the field and order together, such as "Sort: Last meeting, descending", even in the compact form.

**Usage.**

- Use it in the folder browser toolbar and other sortable list headers.
- Use `TranscriberMenuButton` for a plain pull-down and `TranscriberTableSortChip` for an editable table, which draws this chip with its own `spoken` sentence, `tooltip` and `variant`.

Swift: `TranscriberSortChip(itemID:title:ascending:sections:width:compact:variant:spoken:tooltip:)` with `TranscriberSortChip.announcement(title:ascending:)` and `TranscriberSortChip.help(title:ascending:)` in `sort-chip.swift`.

---

## Gallery

![Sort chip gallery](../../../assets/screenshots/components/dark/sort-chip.png)

## Source

- [`sort-chip.swift`](../../../native/sources/native-app/design-system/organisms/sort-chip.swift)
