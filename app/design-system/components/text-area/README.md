#### Text area

The well of a multi-line field and of read-only text shown in its place, such as a template's instructions in the editor and in a starter's read-only detail, and the text sent to the model. Tier 1, a view modifier.

**Anatomy.** No content slots of its own. It wraps the content in the raised surface at `cornerMedium`, which `fill` overrides for a well on a surface that already draws raised, with the boxed `TranscriberFieldStyle` edge, the same edge as a one-line field: `borderStrong` at rest, the `destructiveText` edge when invalid and the shared focus ring, `outside`, after keyboard navigation only. The native text view stays mounted inside the well.

**Variants and sizes.** One size, filling the width its column offers. The three edge states are the rest edge, the focus ring and the invalid edge. The content decides the height, from a small preview box to a tall editor.

**States.** Rest, focused and invalid, drawn through the shared field edge and the shared focus ring. A disabled well draws no ring. A read-only starter text keeps the editor's well and type so a duplicated draft reads as the same kind of box. The writer never mutates the wrapped content.

**Keyboard and accessibility.** The native editor owns typing, selection, undo, dictation and input method composition. The page labels the editor and its hint. A read-only text keeps its text in reading order for VoiceOver and relies on the section heading above it rather than replacing its text with a label.

**Usage.**

- Use it around a multi-line editor, its preview and read-only template copy.
- Use `transcriberField(_:value:isFocused:...)` for a one-line field.
- Use `TranscriberFormSectionHeader` for the label and help above the well.

Swift: `TranscriberTextAreaChrome` applied with `.transcriberTextArea(isFocused:isInvalid:fill:)` in `form-parts.swift`.

---

## Gallery

![Text area gallery](../../../assets/screenshots/components/dark/editor.png)

## Source

- [`form-parts.swift`](../../../native/sources/native-app/design-system/molecules/form-parts.swift)
