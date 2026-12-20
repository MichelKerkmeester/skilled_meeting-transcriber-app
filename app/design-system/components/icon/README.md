#### Icon

A Phosphor glyph drawn as a SwiftUI vector at one of the four design-system sizes. Tier 1, a single component. Follows Untitled UI's Button leading-icon slot for placement and Radix's Accessible Icon for the accessibility split.

**Anatomy.** Two slots in drawing order: the `glyph`, a filled Phosphor path on a 256 unit grid scaled into the square frame, and the optional `badge`, a small second Phosphor glyph at the lower trailing corner. With a badge the main glyph takes 84 percent of the frame and the badge 54 percent, with an 8 percent gap cut out of the main glyph around the badge.

**Variants and sizes.** Two axes. `weight` has `line` (Bold, the default), `state` (Fill, for play, pause, stop, record and check) and `display` (Regular, for 24 points and up). `badge` has `none` plus twelve composed badges: `plus`, `gear`, `warning`, `questionMark`, `arrowRight`, `microphone`, `magnifyingGlass`, `check`, `record`, `waveform`, `text` and `chat`. Four sizes: `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32, all `rem` roles.

**States.** No interaction states. The glyph takes the surrounding element's foreground role. A state glyph takes the state weight and a display glyph the display weight. The app never draws hover, pressed, focused or disabled variants of a glyph.

**Keyboard and accessibility.** None, decorative content, never focusable. The glyph is hidden from VoiceOver by default. An icon-only button carries its own accessibility label. A glyph that carries meaning with no text beside it passes `label`, and VoiceOver reads it once as an image with that label. A trailing accessibility label does not work and is rejected by a convention test. Meaning is never carried by the glyph alone without a label.

**Usage.**

- Use it for every new glyph in the app.
- Pass `label` only when the glyph is the only carrier of its meaning.
- Use `MuesliStoredIcon` for a symbol name that comes from stored data or a shared string table.
- Use a custom mark for brand shapes that stay custom.
- Never add `Image(systemName:)` or a native symbol image outside the allowlist.

Swift: `MuesliIcon(_:size:weight:badge:label:)` in `muesli-icon.swift`.

---

## Gallery

![Icon gallery](../../../assets/screenshots/components/dark/icon.png)

## Source

- [`muesli-icon.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-icon.swift)
