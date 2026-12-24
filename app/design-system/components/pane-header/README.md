#### Pane header

The top of a detail pane, a main-window page, a full-width library page or an onboarding view: an icon glyph, the pane or setup title, an optional subtitle and an optional accessory or trailing control, or the shared breadcrumb bar with back and forward history, the crumb trail and trailing accessories. Tier 1, a single component with two styles and a full-width page header form. Follows Untitled UI's Page headers and breadcrumbs for the slot order and keeps the app's `paneTitle` role for panes.

**Anatomy.** Title form: four slots in drawing order, the leading icon, the title block, the accessory and an optional trailing view. In the `pane` style the title is `paneTitle` at 15 point semibold with the header trait and a compact line box, and the subtitle is 12 point regular under it, one line in the tertiary ink by default. In the `setup` style the title is 24 point semibold at 30 point line height with -0.6 point tracking and the subtitle is 14 point regular at 20 point line height in `textSecondary`, 8 points below the title. The optional accessory sits beside the title, such as a Recommended badge, and the optional trailing view sits at the far end of a full-width page header, such as a status chip or a primary button, separated from the title by an 8 point minimum gap. The leading icon sits beside the title at the pane's optical size, such as the Models glyph at 28 points or the 20 point page icon. The trailing horizontal gap and the title bottom padding are parameters so two panes keep their approved spacing. Breadcrumb form: back and forward history buttons, the crumb trail with a glyph and label per crumb, a separator between crumbs and the trailing accessory on one 55 point bar above a `listHairline` rule.

**Variants and sizes.** Axis `style` has `pane` and `setup`. The title form reads `titleInk`, `subtitleInk`, `spacing` and `titleBottomPadding` with the `paneTitle` role, and `titleInk` picks `textPrimary` or `textTertiary` for an unavailable item. A pane header uses its natural height for a detail pane. The full-width page header takes `fixedHeight`, `horizontalInset` and `showsBottomHairline` true for the hairline along the bottom edge. No screen passes `TranscriberPaneHeaderMetrics.pageHeight` at 55 points or `TranscriberPageGrid.gutter` at 24 points: the live transcript pane and the meeting notes pane draw the fixed-height form with `MeetingPageMetrics.paneHeaderHeight` or `paneHeaderNarrowHeight` and their own inset, both with the bottom hairline. The breadcrumb form takes `crumbs` of `TranscriberPaneCrumb`, each crumb before the current page carrying an `open` action that draws it as a link, `canGoBack`, `canGoForward`, `onBack` and `onForward`, with 12 point medium `textSecondary` crumbs, a 13 point semibold `textPrimary` current crumb and a 12 point accessory row.

**States.** Rest only. A pane header is static. Its leading view, accessory or trailing slot may draw its own state, such as a disabled trailing button, and an unavailable item dims its title through `titleInk`.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait so VoiceOver can jump to it. The leading glyph is hidden unless its own view exposes a label. The subtitle is read after the title. In the breadcrumb form the history buttons are labelled Back and Forward, are disabled when no history exists and keep the shared focus ring, and every trailing accessory keeps its own label. A full-width page header combines its children into one header element by default, and `combinesAccessibility: false` keeps a trailing button separately focusable while the header row keeps the header trait.

**Usage.**

- Use the `pane` style at the top of a detail pane or Models category pane.
- Use the `setup` style at the top of an onboarding view: 24 over 14 heading with a 32 point gap to the content.
- Use `TranscriberPathBar`, which has its own component page, for a main-window page that names its origin list and open page. No screen draws the breadcrumb form.
- Use the full-width page header form for a library page's empty state, with its leading icon and optional trailing chip or control.
- Use `TranscriberListSectionHeader` inside a list and `PageHeader` at the top of a whole page.
- Pass the item's status through `titleInk` instead of a local styled Text.

Swift: `TranscriberPaneHeader(title:subtitle:titleInk:subtitleInk:spacing:titleBottomPadding:style:fixedHeight:horizontalInset:showsBottomHairline:combinesAccessibility:trailing:leading:accessory:)` and `TranscriberPaneHeader(crumbs:canGoBack:canGoForward:onBack:onForward:accessory:)` in `design-system/molecules/pane-header.swift`.

---

## Gallery

![Pane header gallery](../../../assets/screenshots/components/dark/pane-header.png)

## Source

- [`pane-header.swift`](../../../native/sources/native-app/design-system/molecules/pane-header.swift)
