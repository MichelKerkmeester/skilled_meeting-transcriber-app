#### Pane header

The top of a detail pane or a full-width library page: an icon glyph, the pane title, optional supporting slots and a shared header frame. Tier 1, a single component. Follows Untitled UI's Page headers for the slot order and keeps the app's `paneTitle` role.

**Anatomy.** Four slots in drawing order: leading icon, title block, accessory and trailing. The leading icon sits beside the title at the pane's optical size, such as the Models glyph at 28 points or the 20 point page icon. The title is `paneTitle` at 15 point semibold with the header trait and a compact line box. The subtitle is 12 point regular under it, one line in the tertiary ink by default. The optional accessory sits beside the title, such as a Recommended badge. The optional trailing view sits at the far end of a full-width page header, such as a status chip or a primary button, separated from the title by an 8 point minimum gap. The leading gap and the title bottom padding are parameters so two panes keep their approved spacing.

**Variants and sizes.** No variant axis. A pane header uses its natural height for a detail pane. The full-width page header sets `fixedHeight` to `MuesliPaneHeaderMetrics.pageHeight` at 55 points, `horizontalInset` to `MuesliPaneHeaderMetrics.pageInset` at 24 points and `showsBottomHairline` true for the hairline along the bottom edge, as the empty Dictations, People, Vidshots and Time Turner pages draw it. `titleInk` picks `textPrimary` or `textTertiary` for a disabled or unavailable item, `subtitleInk` picks the subtitle's text role, `spacing` sets the leading gap and `titleBottomPadding` sets the gap above the subtitle. There is one title size from `MuesliTheme.paneTitle()`.

**States.** Rest only. A pane header is static. Its leading view, accessory or trailing slot may draw its own state, such as a disabled trailing button, and an unavailable item dims its title through `titleInk`.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait so VoiceOver can jump to it. The leading glyph is hidden unless its own view exposes a label. The subtitle is read after the title. A full-width page header combines its children into one header element by default, and `combinesAccessibility: false` keeps a trailing button separately focusable while the header row keeps the header trait.

**Usage.**

- Use it at the top of a detail pane, Models category pane or People detail pane.
- Use the full-width page header form for a library page's empty state, with its leading icon and optional trailing chip or control.
- Use `MuesliListSectionHeader` inside a list and `PageHeader` at the top of a whole page.
- Pass the item's status through `titleInk` instead of a local styled Text.

Swift: `MuesliPaneHeader(title:subtitle:titleInk:subtitleInk:spacing:titleBottomPadding:fixedHeight:horizontalInset:showsBottomHairline:combinesAccessibility:trailing:leading:accessory:)` in `design-system/molecules/muesli-pane-header.swift`.

---

## Gallery

![Pane header gallery](../../../assets/screenshots/components/dark/pane-header.png)

## Source

- [`muesli-pane-header.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift)
