#### Key cap

A key cap that shows one keyboard shortcut glyph string such as Command Shift M. Tier 1, a single component. Follows Raycast's key cap and Untitled UI's keyboard shortcut convention.

**Anatomy.** One slot, the glyph string, set in Inter 11 medium in `textPrimary`. The cap has a `surfacePrimary` fill, the inset top highlight, a `listBorder` edge, a 4 point radius and a minimum 18 by 17 point frame.

**Variants and sizes.** One axis, `size`, with `inline` and `prompt`. `inline` is the metadata cap that keeps the same height on every surface beside a shortcut hint. `prompt` is the taller raised cap with a two point lip, a `cornerSmall` radius and `callout` text, which sets a configured binding such as Right Option inside the hold-and-speak gesture sentence. `MuesliShortcutHint` wraps the inline cap for a `MuesliShortcut` model and reads the shortcut's text to VoiceOver.

**States.** Rest only. A key cap is not a control. Its enclosing button owns hover, pressed and focus.

**Keyboard and accessibility.** No widget pattern, static content. `MuesliKeyCap` lets its glyph be read as text. `MuesliShortcutHint` hides the glyph children and reads the full shortcut label once. The cap never handles the key it names, the panel or monitor does.

**Usage.**

- Use `MuesliShortcutHint` when the shortcut is a `MuesliShortcut`.
- Use `MuesliKeyCap` for a raw glyph string such as a modifier symbol.
- Use a text hint without a cap for an inline sentence, not a fake cap.

Swift: `MuesliKeyCap(glyph:size:)` with `size` `.inline` by default or `.prompt`, and `MuesliShortcutHint(shortcut:)` in `design-system/atoms/muesli-key-cap.swift`.

---

## Gallery

![Key cap gallery](../../../assets/screenshots/components/dark/key-cap.png)

## Source

- [`muesli-key-cap.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-key-cap.swift)
