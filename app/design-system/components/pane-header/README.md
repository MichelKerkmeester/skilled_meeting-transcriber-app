#### Pane header

The top of a detail pane, a main-window page or an onboarding view: an icon glyph, the pane or setup title, an optional subtitle and an optional accessory, or the shared breadcrumb bar with back and forward history, the crumb trail and trailing accessories. Tier 1, a single component with two styles. Follows Untitled UI's Page headers and breadcrumbs for the slot order and keeps the app's `paneTitle` role for panes.

**Anatomy.** Title form: three slots in drawing order, the leading icon, the title block and the accessory. In the `pane` style the title is `paneTitle` at 15 point semibold with the header trait and a compact line box, and the subtitle is 12 point regular under it, one line in the tertiary ink by default. In the `setup` style the title is 24 point semibold at 30 point line height with -0.6 point tracking and the subtitle is 14 point regular at 20 point line height in `textSecondary`, 8 points below the title. The optional accessory sits beside the title, such as a Recommended badge. The leading icon sits beside the title at the pane's optical size, such as the Models glyph at 28 points. The trailing horizontal gap and the title bottom padding are parameters so two panes keep their approved spacing. Breadcrumb form: back and forward history buttons, the crumb trail with a glyph and label per crumb, a separator between crumbs and the trailing accessory on one 55 point bar above a `listHairline` rule.

**Variants and sizes.** Axis `style` has `pane` and `setup`. The title form reads `titleInk`, `subtitleInk`, `spacing` and `titleBottomPadding` with the `paneTitle` role, and `titleInk` picks `textPrimary` or `textTertiary` for an unavailable item. The breadcrumb form takes `crumbs` of `MuesliPaneCrumb`, `canGoBack`, `canGoForward`, `onBack` and `onForward`, with 12 point ember crumbs, a 13 point semibold current crumb and a 12 point accessory row.

**States.** Rest only. A pane header is static, its leading view or accessory may draw its own state, and an unavailable item dims its title through `titleInk`.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait so VoiceOver can jump to it. The leading glyph is hidden unless its own view exposes a label. The subtitle is read after the title. In the breadcrumb form the history buttons are labelled Back and Forward, are disabled when no history exists and keep the shared focus ring, and every trailing accessory keeps its own label.

**Usage.**

- Use the `pane` style at the top of a detail pane, Models category pane or People detail pane.
- Use the `setup` style at the top of an onboarding view: 24 over 14 heading with a 32 point gap to the content.
- Use the breadcrumb form for a main-window page that names its origin list and open page.
- Use `MuesliListSectionHeader` inside a list and `PageHeader` at the top of a whole page.
- Pass the item's status through `titleInk` instead of a local styled Text.

Swift: `MuesliPaneHeader(title:subtitle:titleInk:subtitleInk:spacing:titleBottomPadding:style:leading:accessory:)` and `MuesliPaneHeader(crumbs:canGoBack:canGoForward:onBack:onForward:accessory:)` in `design-system/molecules/muesli-pane-header.swift`.

---

## Gallery

![Pane header gallery](../../../assets/screenshots/components/dark/pane-header.png)

## Source

- [`muesli-pane-header.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift)
