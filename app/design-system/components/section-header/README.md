#### List section header

A small gray section heading for a keyboard list, with an optional count and fold control. Tier 1, a single component. Follows Raycast's `List.Section` header.

**Anatomy.** One row with an optional disclosure chevron, the section title in one line truncated in the middle, and an optional count in tabular digits. The header takes a 10 point top inset and stays aligned with the pane beside it through `topInset`.

**Variants and sizes.** No variant axis. `count` and `countLabel` add the trailing figure, `isCollapsed` and `onToggle` turn the header into a disclosure button. One size from the metadata role.

**States.** Rest and collapsed or expanded. A foldable header is a button with hover and pressed fills and the shared two point focus ring. A plain header has no interaction state.

**Keyboard and accessibility.** A foldable header reads its title and count as one heading button with the value Collapsed or Expanded and a hint that names what toggling does. A plain header reads its title and count as one header element. The count label can spell the unit for VoiceOver.

**Usage.**

- Use it for day groups, People sections, folder groups and settings sections in a list.
- Use `MuesliPaneHeader` for a detail pane and `SettingsSectionHeading` inside Settings cards.
- Do not add a fourth header style for one screen.

Swift: `MuesliListSectionHeader(title:count:countLabel:isCollapsed:onToggle:)` in `design-system/molecules/muesli-section-header.swift`.

---

## Gallery

![List section header gallery](../../../assets/screenshots/components/dark/section-header.png)

## Source

- [`muesli-section-header.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-section-header.swift)
