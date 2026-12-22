#### Icon button

A square icon-only control with a shared hit target and the shared button chrome. Tier 1, a single component. Follows Untitled UI's icon-only button rule, a glyph with its own accessible label, and React Aria's Button for keyboard activation.

**Anatomy.** One slot, the icon label, drawn inside the square target. The target is 22, 28 or 36 points depending on size. The optional `TranscriberIconLabelStyle` pairs a glyph with a title in one horizontal label and sizes the glyph frame from the same control size.

**Variants and sizes.** One axis, `size`, with `compact` (22 point target, `glyphSmall` 14), `regular` (28, `glyphMedium` 16) and `large` (36, `glyphLarge` 20). `tone` picks `quiet`, `raised`, `secondary` or `primary` chrome. `shape` is rounded, capsule or circle. `TranscriberIconLabelStyle` takes the same size, optional spacing and `showsTitle`.

**States.** Rest, hover, pressed, focused and disabled through the shared button chrome. Quiet adds a neutral fill on hover and press. Raised and secondary carry edge depth. Primary keeps lifted depth. Focus draws the two point `accentText` ring. Disabled dims the ink.

**Keyboard and accessibility.** Native `Button` semantics. The glyph is hidden from VoiceOver, so the button must pass an accessibility label and help text. Return and Space activate it. The square target never shrinks below the named size.

**Usage.**

- Use it for a single glyph action in a toolbar, header, field or row.
- Pass an accessibility label that names the action, never the glyph.
- Use `TranscriberButtonStyle` for a text action and `TranscriberSwitchStyle` for an on and off setting.
- Use `TranscriberPlayerButtonStyle` for a circular media play control over a waveform.

Swift: `TranscriberIconButtonStyle(size:tone:shape:)` and `.transcriberIcon(size:tone:shape:)` in `design-system/atoms/icon-button.swift`.

---

## Gallery

![Icon button gallery](../../../assets/screenshots/components/dark/icon-button.png)

## Source

- [`icon-button.swift`](../../../native/sources/native-app/design-system/atoms/icon-button.swift)
