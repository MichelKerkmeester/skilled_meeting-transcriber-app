#### Callout

An informational or suggestion callout inside a guided form, with optional actions. Tier 1, a single component. Follows Untitled UI's Alert boxes.

**Anatomy.** Three slots: a leading info or suggestion glyph, the message text and optional actions. The info tone draws a raised surface with a surface border. The suggestion tone draws the accent-subtle fill and border.

**Variants and sizes.** One axis, `tone`, with `info` and `suggestion`. The message takes plain text or an attributed lead line. Actions are any trailing view. One size from the body and callout roles.

**States.** Rest only. Buttons inside draw their own states.

**Keyboard and accessibility.** No widget pattern. The message is read as text and actions as buttons. The leading glyph is hidden. Meaning is carried by the words, not the tint.

**Usage.**

- Use it for guidance inside a form or editor.
- Use `MuesliNotice` for a page-level status, warning or progress notice.

Swift: `MuesliCallout(_:tone:actions:)` in `muesli-form-parts.swift`.

---

## Gallery

![Callout gallery](../../../assets/screenshots/components/dark/callout.png)

## Source

- [`muesli-form-parts.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift)
