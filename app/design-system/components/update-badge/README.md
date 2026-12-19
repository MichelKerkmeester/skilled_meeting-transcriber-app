#### Update badge

The one update capsule of the app: a compact text badge that sits beside the Settings row and at the head of About. Tier 1, a single component. Follows the sidebar footer's proposed badge, which drops the glyph so the Settings label keeps one line and pressing the badge opens About directly.

**Anatomy.** One `label` slot, a single word in `MuesliTheme.onAccent` at 11 point bold inside a capsule filled with `MuesliTheme.accent`, padded 8 points horizontally and 4 points vertically. The capsule carries no glyph.

**Variants and sizes.** One axis, `state`, with `available` reading `Update` and `ready` reading `Ready`. One size, fixed to its content so the badge never wraps or truncates.

**States.** Rest, hover, pressed and focused through the shared plain button style when an action is set. A badge without an action draws the same capsule as static content. It never shows a disabled state, because an update badge exists only while the update does.

**Keyboard and accessibility.** With an action, the badge is a button named `View available update` for the `available` state and `View ready update` for the `ready` state, and Return or Space opens About. It carries a help line naming the destination. Without an action, the capsule is a single labelled element.

**Usage.**

- Use `MuesliUpdateBadge` beside the sidebar Settings label and anywhere else the app reports an update in one compact word.
- Route its action to About, where the version block opens the updater.
- Never add a glyph to the compact badge and never draw a second update capsule in a screen.

Swift: `MuesliUpdateBadge(state:action:)` in `design-system/atoms/muesli-update-badge.swift`.

---

## Gallery

![Update badge gallery](../../../assets/screenshots/components/dark/update-badge.png)

## Source

- [`muesli-update-badge.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-update-badge.swift)
