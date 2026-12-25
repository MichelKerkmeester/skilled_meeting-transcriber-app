#### Update badge

The one update badge of the app: a compact text tag that sits beside the sidebar Settings row. Tier 1, a single component. Follows the sidebar footer's proposed badge, which drops the glyph so the Settings label keeps one line and pressing the badge opens the destination its update lives in.

**Anatomy.** One `label` slot, a single word in `TranscriberTheme.onAccent` at 11 point medium inside a 6 point rounded tag (`cornerSmall`) filled with `TranscriberTheme.accent`, padded 8 points horizontally and 4 points vertically. The tag carries no glyph.

**Variants and sizes.** Three axes: `size` with `label` and `indicator`, `state` with `available` reading `Update` and `ready` reading `Ready`, and `destination` with `about` for an app update and `models` for a cleanup model update. The indicator size trims the horizontal padding from `spacing8` to `spacing6` so the row can give the badge less room before its label truncates. The modern `init(state:destination:action:)` takes no size argument. Its size is `legacySize ?? environmentSize`, so current callers set `.environment(\.transcriberUpdateBadgeSize, .label)` or `.environment(\.transcriberUpdateBadgeSize, .indicator)` as the Settings row does. Only the compatibility `init(label:symbol:size:accessibilityLabel:accessibilityValue:)` takes a size argument. The badge stays fixed to its content so it never wraps or truncates. `TranscriberUpdateBadge.Status` derives the state, destination, label, accessible name, help and Settings route once from the sparkle update status and the cleanup model update count, so the sidebar badge, its tooltip, the collapsed dot and the Settings page all read one decision.

**States.** Rest, hover, pressed and focused through the shared quiet button style when an action is set. A badge without an action draws the same 6 point rounded tag as static content. It never shows a disabled state, because an update badge exists only while the update does.

**Keyboard and accessibility.** With an action, the badge is a button named `View available update` or `View ready update` for the About destination and `View available model update` or `View ready model update` for the Models destination, and Return or Space opens that destination. Its help line names the same destination. Without an action, the tag is a single labelled element.

**Usage.**

- Use `TranscriberUpdateBadge` beside the sidebar Settings label.
- Set `destination` to `about` for an app update and `models` for a cleanup model update, and route its action to the same page.
- Never add a glyph to the compact badge and never draw a second update badge in a screen.

Swift: `TranscriberUpdateBadge(state:destination:action:)` in `design-system/atoms/update-badge.swift`.

---

## Gallery

![Update badge gallery](../../../assets/screenshots/components/dark/update-badge.png)

## Source

- [`update-badge.swift`](../../../native/sources/native-app/design-system/atoms/update-badge.swift)
