#### Update badge

The one update capsule of the app: a Mist fill with a down-arrow glyph and a short word in Iron ink, drawn in the sidebar's Settings row while an app or model update waits. Tier 1, a single atom following Untitled UI's Badge and Raycast's status pill. The capsule reads as a quiet status mark rather than a second button, because the row that carries it already opens the update destination.

**Anatomy.** A `MuesliStoredIcon` arrow glyph and the short label in `metadata()` bold, 4 point apart, with `onAccent` ink on an `accent` Mist capsule (`Capsule`), 8 by 4 padding at the label size. Both sizes ignore decorative glyphs to VoiceOver and read the accessibility label and value handed to them.

**Variants and sizes.** One axis, `size`, with `label` and `indicator`. The label size draws the arrow and the word with `spacing8` horizontal padding. The indicator size keeps the arrow alone at `spacing6` horizontal padding, so the Settings row can drop the word before its label truncates. Both sizes carry the same accessibility label and value.

**States.** Rest only. The badge is content inside a row, never a control. The Settings row owns hover, press and keyboard focus, and the shared sidebar focus ring draws around the row.

**Keyboard and accessibility.** No widget pattern. `MuesliUpdateBadge` combines its children into one element with the accessibility label and value the row passes: availability is announced on the Settings row in either size. The tooltip travels on the same row.

**Usage.**

- Use `MuesliUpdateBadge` in a row whose action opens the update destination, as the Settings row does.
- Let the row drop the badge to `indicator` before its own label would wrap or truncate.
- Never draw a private capsule or a coloured dot for an update.

Swift: `MuesliUpdateBadge(label:symbol:size:accessibilityLabel:accessibilityValue:)` in `design-system/atoms/muesli-update-badge.swift`.

---

## Gallery

![Update badge gallery](../../../assets/screenshots/components/dark/update-badge.png)

## Source

- [`muesli-update-badge.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-update-badge.swift)
