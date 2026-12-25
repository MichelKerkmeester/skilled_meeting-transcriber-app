#### List section header

A section heading for a keyboard list in a quiet or prominent form, with an optional count and fold control. Tier 1, a single component with two forms. Follows Raycast's `List.Section` header.

**Anatomy.** One row with an optional disclosure chevron, the section title in one line truncated in the middle, and an optional count in tabular digits. The quiet form keeps the 11 point metadata ink and 10 point top inset. The prominent form uses 14 point semibold `headline` in `textPrimary`, 16 points above and 8 below. Its optional `listHairline` divider stands above the heading and travels with it.

**Variants and sizes.** The `style` axis has `quiet` and `prominent`. `showsDivider` adds the prominent form's hairline above every section but the first. `count` and `countLabel` add the trailing figure, and `isCollapsed` and `onToggle` turn the header into a disclosure button.

**States.** Rest and collapsed or expanded. A foldable header is a plain button that draws no hover, pressed or focus-ring chrome of its own. A plain header has no interaction state. The divider is decorative and hidden from VoiceOver.

**Keyboard and accessibility.** A foldable header reads its title and count as one heading button with the value Collapsed or Expanded and a hint that names what toggling does. A plain header reads its title and count as one header element. The count label can spell the unit for VoiceOver.

**Usage.**

- Use the quiet form for day groups, People sections, folder groups and other list sections.
- Use the prominent form for the category sections in Models and the area sections in Shortcuts, with a divider above every section but the first.
- Use `TranscriberPaneHeader` for a detail pane and `SettingsSectionHeading` inside Settings cards.
- Do not add another header style for one screen.

Swift: `TranscriberListSectionHeader(title:style:showsDivider:count:countLabel:isCollapsed:onToggle:)` in `design-system/molecules/section-header.swift`.

---

## Gallery

![List section header gallery](../../../assets/screenshots/components/dark/section-header.png)

## Source

- [`section-header.swift`](../../../native/sources/native-app/design-system/molecules/section-header.swift)
