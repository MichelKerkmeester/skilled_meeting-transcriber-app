#### Text button

A text-only secondary action with a 28 point minimum height. Tier 1, a single component. Follows Untitled UI's link style button and the app's quiet button.

**Anatomy.** One slot, the title text, with a foreground colour and font role passed by the caller. Inline padding and a minimum height of 28 points keep the clickable area larger than the glyphs.

**Variants and sizes.** No variant axis. The caller passes `font` from the type ramp and `color` from a semantic text role. The default is `captionMedium()` in `textSecondary`. The minimum height is the 28 point regular control height. A larger caller-supplied font can increase the button height beyond that minimum. `fixedSize` and `lineLimit(1)` keep a long title on one line and let the control widen.

**States.** Rest, hover, pressed, focused and disabled through the underlying quiet button style. Hover and press add a neutral fill. Keyboard navigation draws the shared `transcriberFocusRing`, and a mouse click leaves none.

**Keyboard and accessibility.** Native `Button` semantics with Space and Return activation. VoiceOver reads the title as a button label. The control stays on one line and widens for a long title.

**Usage.**

- Use it for a small text action beside a message, such as Check again, Retry or Sign Out.
- Use `TranscriberButtonStyle(kind: .secondary)` for a bordered action and `TranscriberButtonStyle(kind: .primary)` for the main action.
- Keep the title to a short verb phrase.

Swift: `TranscriberTextButton(_:font:color:action:)` in `design-system/atoms/text-button.swift`.

---

## Gallery

![Text button gallery](../../../assets/screenshots/components/dark/text-button.png)

## Source

- [`text-button.swift`](../../../native/sources/native-app/design-system/atoms/text-button.swift)
