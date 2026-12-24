#### Source passage

A passage within a source group, with the original citation number, readable metadata, a preview and the action that opens the source. Tier 1, a single molecule.

**Anatomy.** A `number` slot in a monospaced 11 point plate of at least 22 points on the theme surface with a 4 point corner radius, a `metadata` slot in muted 11 point medium, a `preview` slot in 12 point ink limited to three lines, and a trailing 12 point open glyph.

**Variants and sizes.** One size. The caller supplies the original citation number, so numbering stays stable across groups.

**States.** Rest, hover and pressed from the quiet button style, whose plate reaches 8 points past the text, and focused with the shared focus ring.

**Keyboard and accessibility.** One combined button announces the number, metadata and preview with the hint Open source passage. The trailing glyph is hidden.

**Usage.**

- Use `TranscriberSourcePassage` for every passage in a chat citations group.
- Pass the action that opens the source. The component never builds a URL itself.

Swift: `TranscriberSourcePassage(number:metadata:preview:action:)` in `design-system/molecules/source-passage.swift`.

---

## Gallery

![Source passage gallery](../../../assets/screenshots/components/dark/source-passage.png)

## Source

- [`source-passage.swift`](../../../native/sources/native-app/design-system/molecules/source-passage.swift)
