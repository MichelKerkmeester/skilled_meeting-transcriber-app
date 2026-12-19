#### Pane header

The top of a detail pane or onboarding view: an optional leading glyph, the title over an optional subtitle and an optional accessory. Tier 1, a single component with two styles. Follows Untitled UI's Page headers for the slot order and keeps the app's `paneTitle` role for panes.

**Anatomy.** Three slots in drawing order: leading glyph, title block and accessory. In the `pane` style the title is `paneTitle` at 15 point semibold with the header trait and a compact line box, and the subtitle is 12 point regular under it. In the `setup` style the title is 24 point semibold at 30 point line height with -0.6 point tracking and the subtitle is 14 point regular at 20 point line height in `textSecondary`, 8 points below the title. The leading gap and pane title bottom padding remain parameters.

**Variants and sizes.** Axis `style` has `pane` and `setup`. `titleInk` picks `textPrimary` or `textTertiary` for an unavailable item, `subtitleInk` picks the subtitle ink, `spacing` sets the leading gap and `titleBottomPadding` sets the pane gap above the subtitle.

**States.** Rest only. A pane header is static, its leading view or accessory may draw its own state, and an unavailable item dims its title through `titleInk`.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait so VoiceOver can jump to it. The leading glyph is hidden unless its own view exposes a label. The subtitle is read after the title.

**Usage.**

- Use the `pane` style at the top of a detail pane, Models category pane or People detail pane.
- Use the `setup` style at the top of an onboarding view: 24 over 14 heading with a 32 point gap to the content.
- Use `MuesliListSectionHeader` inside a list and `PageHeader` at the top of a whole page.
- Pass the item's status through `titleInk` instead of a local styled Text.

Swift: `MuesliPaneHeader(title:subtitle:titleInk:subtitleInk:spacing:titleBottomPadding:style:leading:accessory:)` in `design-system/molecules/muesli-pane-header.swift`.

---

## Gallery

![Pane header gallery](../../../assets/screenshots/components/dark/pane-header.png)

## Source

- [`muesli-pane-header.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift)
