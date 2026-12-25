#### Phosphor icon

A Phosphor glyph drawn directly as a SwiftUI vector at a final frame size, with an optional composed badge. Tier 1, a single atom. The artwork comes from the pinned Phosphor Icons 2.1.1 subset, generated into `phosphor-icon.swift` by `app/design-system/scripts/generate_icons.py`, and the file carries the Phosphor MIT notice.

**Anatomy.** Two slots in drawing order: the `glyph`, a filled Phosphor path on a 256 unit grid scaled into the square `size` frame, and the optional `badge`, a small second glyph at the lower trailing corner. With a badge the main glyph takes 84 percent of the frame at the top leading corner and the badge 54 percent at the bottom trailing corner, and a gap of 8 percent of the frame is cut out of the main glyph around the badge's convex outline, so the two strokes never run together. `size` is the final frame in points, already at the design system's 1.2 times optical scale.

**Variants and sizes.** Two axes. `weight` has `bold`, `fill` and `regular`, the three Phosphor weights, with `bold` the default. `badge` has the twelve composed badges: `plus`, `gear`, `warning`, `questionMark`, `arrowRight`, `microphone`, `magnifyingGlass`, `check`, `record`, `waveform`, `text` and `chat`, or none. One frame size per call, 16 points by default.

**States.** No interaction states. The glyph takes the surrounding foreground style, and the enclosing control supplies any hover, pressed, focused or disabled change of ink.

**Keyboard and accessibility.** Decorative by default: `isDecorative` true hides the glyph from VoiceOver, and the enclosing control carries the accessible label. Pass `isDecorative` false only inside a control that announces the glyph itself.

**Usage.**

- Use `TranscriberPhosphorIcon` for a Phosphor glyph drawn in SwiftUI at an arbitrary frame size.
- Use `TranscriberIcon` for the five design-system glyph sizes and weight roles: `glyphMicro` 10, `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32. Use `TranscriberStoredIcon` for a symbol name from stored data.
- Do not hand-draw a path or substitute an SF Symbol where a Phosphor name exists.

Swift: `TranscriberPhosphorIcon(_:size:weight:badge:isDecorative:)` in `design-system/atoms/phosphor-icon.swift`.

---

## Gallery

![Phosphor icon gallery](../../../assets/screenshots/components/dark/phosphor-icon.png)

## Source

- [`phosphor-icon.swift`](../../../native/sources/native-app/design-system/atoms/phosphor-icon.swift)
