#### Stored icon

A Phosphor glyph for an SF Symbol name that comes from stored data, an imported template, a chat skill or a shared string table. Tier 1, a single component. Follows the same references as Icon.

**Anatomy.** One slot, the `glyph`, drawn by `TranscriberPhosphorIcon` at the given size and the translated weight and badge. A name with no Phosphor counterpart draws the system symbol at the same optical size without changing the stored value.

**Variants and sizes.** One axis-less component in the five theme glyph sizes: `glyphMicro` 10, `glyphSmall` 14, `glyphMedium` 16, `glyphLarge` 20 and `glyphDisplay` 32. An optional `weight` override lets an empty state draw its display glyph with the Regular display weight. The translation table holds the stored names and composes a badge for the weak matches.

**States.** No interaction states. The enclosing control supplies ink and state. The translation runs on read every time and is never written back to stored data.

**Keyboard and accessibility.** None, decorative content, never focusable. The glyph is hidden from VoiceOver unless a `label` is passed, in which case it is read once as an image. Icon-only controls carry their own accessibility label.

**Usage.**

- Use it when a glyph name is stored in a template, config, skill or database row.
- Use `TranscriberIcon` for a static glyph named in code.
- Never call `Image(systemName:)` from a screen for a stored name.

Swift: `TranscriberStoredIcon(symbol:size:weight:label:)` in `icon.swift`.

---

## Gallery

![Stored icon gallery](../../../assets/screenshots/components/dark/stored-icon.png)

## Source

- [`icon.swift`](../../../native/sources/native-app/design-system/atoms/icon.swift)
