#### Callout

An informational or suggestion callout inside a guided form, with optional actions. Tier 1, a single component. Follows Untitled UI's Alert boxes.

**Anatomy.** Three slots: a leading info or suggestion glyph, the message text and optional actions. Both tones draw the raised surface with a surface border. The suggestion tone carries a lightbulb glyph instead of the info glyph.

**Variants and sizes.** One axis, `tone`, with `info` and `suggestion`. The message takes plain text or an attributed lead line. Actions are any trailing view. One size from the body and callout roles.

**States.** Rest only. Buttons inside draw their own states.

**Keyboard and accessibility.** No widget pattern. The message is read as text and actions as buttons. The leading glyph is hidden. Meaning is carried by the words, not the tint.

**Usage.**

- Use it for guidance inside a form or editor.
- Use `TranscriberNotice` for a page-level status, warning or progress notice.

Swift: `TranscriberCallout(_:tone:actions:)` in `form-parts.swift`.

---

## Gallery

![Callout gallery](../../../assets/screenshots/components/dark/callout.png)

## Source

- [`form-parts.swift`](../../../native/sources/native-app/design-system/molecules/form-parts.swift)
