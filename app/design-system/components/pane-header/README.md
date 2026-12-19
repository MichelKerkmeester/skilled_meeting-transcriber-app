#### Pane header

The top of a detail pane or a main-window page: an icon glyph, the pane title, an optional subtitle and an optional accessory, or the shared breadcrumb bar with back and forward history, the crumb trail and trailing accessories. Tier 1, a single component. Follows Untitled UI's Page headers and breadcrumbs for the slot order and keeps the app's `paneTitle` role.

**Anatomy.** Title form: three slots in drawing order, the leading icon, the title block and the accessory. Breadcrumb form: back and forward history buttons, the crumb trail with a glyph and label per crumb, a separator between crumbs and the trailing accessory on one 55 point bar above a `listHairline` rule. The leading icon sits beside the title at the pane's optical size, such as the Models glyph at 28 points. The title is `paneTitle` at 15 point semibold with the header trait and a compact line box. The subtitle is 12 point regular under it, one line in the tertiary ink by default. The optional accessory sits beside the title, such as a Recommended badge. The trailing horizontal gap and the title bottom padding are parameters so two panes keep their approved spacing.

**Variants and sizes.** No variant axis. The title form reads `titleInk`, `subtitleInk`, `spacing` and `titleBottomPadding` with the `paneTitle` role. The breadcrumb form takes `crumbs` of `MuesliPaneCrumb`, `canGoBack`, `canGoForward`, `onBack` and `onForward`, with 12 point ember crumbs, a 13 point semibold current crumb and a 12 point accessory row.

**States.** Rest only. A pane header is static; its leading view or accessory may draw its own state, and an unavailable item dims its title through `titleInk`.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait so VoiceOver can jump to it. In the breadcrumb form the history buttons are labelled Back and Forward, are disabled when no history exists and keep the shared focus ring, and every trailing accessory keeps its own label. The leading glyph is hidden unless its own view exposes a label.

**Usage.**

- Use it at the top of a detail pane, Models category pane or People detail pane.
- Use `MuesliListSectionHeader` inside a list and `PageHeader` at the top of a whole page.
- Pass the item's status through `titleInk` instead of a local styled Text.

Swift: `MuesliPaneHeader(title:subtitle:titleInk:subtitleInk:spacing:titleBottomPadding:leading:accessory:)` and `MuesliPaneHeader(crumbs:canGoBack:canGoForward:onBack:onForward:accessory:)` in `design-system/molecules/muesli-pane-header.swift`.

---

## Gallery

![Pane header gallery](../../../assets/screenshots/components/dark/pane-header.png)

## Source

- [`muesli-pane-header.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift)
