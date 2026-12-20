#### Action item row

One action item in the meeting notes reading surface, with a checkbox, fixed owner and due columns and completed styling. Tier 1, a single molecule. Follows Untitled UI's checkbox and tag patterns.

**Anatomy.** A checkbox button, the task text, a fixed 110 point owner column holding an 18 point avatar chip and an 11 point semibold name, and a fixed 68 point due column. A list hairline closes the row. `MuesliActionItemRowLogic` resolves the due label and ink, so a completed item reads `Done` in the success ink.

**Variants and sizes.** One size at a 42 point minimum height. `isDone` picks the checked success glyph, secondary struck text and the `Done` label. `owner` and `due` are optional, so an item without metadata keeps its text aligned in the same columns. `highlightTerms` draws shared search highlight runs in the task text.

**States.** Rest, hover and pressed on the checkbox, focused on the checkbox and completed. A completed row reads success green on the box and due label, with secondary struck text. Without an `onToggle` action the checkbox is static.

**Keyboard and accessibility.** The checkbox is a Button labelled `Mark as done` or `Mark as not done`, activated by Return and Space. VoiceOver reads the label, then the task text and its owner and due values. The avatar is hidden from VoiceOver. The strikethrough is never the only mark because the label names the state.

**Usage.**

- Use `MuesliActionItemRow` for every checkbox item under the Action items heading of the meeting notes reading surface.
- Route `onToggle` to the existing notes checkbox path so toggling persists in stored notes.
- Do not build a private task row or place owner and due values in free text.

Swift: `MuesliActionItemRow` and `MuesliActionItemRowLogic` in `design-system/molecules/muesli-action-item-row.swift`.

---

## Gallery

![Action item row gallery](../../../assets/screenshots/components/dark/action-item-row.png)

## Source

- [`muesli-action-item-row.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-action-item-row.swift)
