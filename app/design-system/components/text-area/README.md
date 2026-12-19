#### Text area

The well of a multi-line field and of read-only text shown in its place, such as a template's instructions and output layout in the editor and in a starter's read-only detail. Tier 1, a view modifier.

**Anatomy.** No content slots of its own. It wraps the content in the base surface at `cornerMedium` with the boxed `MuesliFieldStyle` edge, the same edge as a one-line field: `borderStrong` at rest, the accent focus ring while focused and the `destructiveText` edge when invalid. The native text view stays mounted inside the well.

**Variants and sizes.** One size, filling the width its column offers. The three edge states are the rest edge, the focus ring and the invalid edge. The content decides the height, from a small preview box to a tall editor.

**States.** Rest, focused and invalid, each drawn only through the shared field edge. A read-only starter text keeps the editor's well and type so a duplicated draft reads as the same kind of box. The writer never mutates the wrapped content.

**Keyboard and accessibility.** The native editor owns typing, selection, undo, dictation and input method composition. The page labels the editor and its hint. A read-only text keeps its text in reading order for VoiceOver and relies on the section heading above it rather than replacing its text with a label.

**Usage.**

- Use it around a multi-line editor, its preview and read-only template copy.
- Use `muesliField(_:value:isFocused:...)` for a one-line field.
- Use `MuesliFormSectionHeader` for the label and help above the well.

Swift: `MuesliTextAreaChrome` applied with `.muesliTextArea(isFocused:isInvalid:)` in `muesli-form-parts.swift`.

---

## Gallery

![Text area gallery](../../../assets/screenshots/components/dark/editor.png)

## Source

- [`muesli-form-parts.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift)
