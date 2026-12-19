#### Pane header

The top of a detail pane: an icon glyph, the pane title, an optional subtitle and an optional accessory. Tier 1, a single component. Follows Untitled UI's Page headers for the slot order and keeps the app's `paneTitle` role.

**Anatomy.** Three slots in drawing order: leading icon, title block and accessory. The leading icon sits beside the title at the pane's optical size, such as the Models glyph at 28 points. The title is `paneTitle` at 15 point semibold with the header trait and a compact line box. The subtitle is 12 point regular under it, one line in the tertiary ink by default. The optional accessory sits beside the title, such as a Recommended badge. The trailing horizontal gap and the title bottom padding are parameters so two panes keep their approved spacing.

**Variants and sizes.** No variant axis. `titleInk` picks `textPrimary` or `textTertiary` for a disabled or unavailable item, `subtitleInk` picks the subtitle's text role, `spacing` sets the leading gap and `titleBottomPadding` sets the gap above the subtitle. There is one title size from `MuesliTheme.paneTitle()`.

**States.** Rest only. A pane header is static; its leading view or accessory may draw its own state, and an unavailable item dims its title through `titleInk`.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait so VoiceOver can jump to it. The leading glyph is hidden unless its own view exposes a label. The subtitle is read after the title.

**Usage.**

- Use it at the top of a detail pane, Models category pane or People detail pane.
- Use `MuesliListSectionHeader` inside a list and `PageHeader` at the top of a whole page.
- Pass the item's status through `titleInk` instead of a local styled Text.

Swift: `MuesliPaneHeader(title:subtitle:titleInk:subtitleInk:spacing:titleBottomPadding:leading:accessory:)` in `design-system/molecules/muesli-pane-header.swift`.

---

## Gallery

![Pane header gallery](../../../assets/screenshots/components/dark/pane-header.png)

## Source

- [`muesli-pane-header.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift)
