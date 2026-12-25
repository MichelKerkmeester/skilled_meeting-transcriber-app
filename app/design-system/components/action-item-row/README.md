#### Action item row

One action item in the meeting notes reading surface, with a checkbox, fixed owner and due columns and completed styling. Tier 1, a single molecule. Follows Untitled UI's checkbox and tag patterns.

**Anatomy.** A checkbox button on the row's left edge, drawn by the notes editor's tick (`NotesTickFace`), the task text starting 28 points in, a fixed 120 point owner column holding an 18 point avatar chip and an 11 point medium name, and a fixed 90 point due column. A list hairline closes the row. `TranscriberActionItemRowLogic` resolves the due label and ink, so a completed reading row drops its due label and only its tick is green. The editable block keeps its due label in the `textTertiary` grey ink.

**Variants and sizes.** Two layouts at a 40 point minimum height. `.columns` is the default. `.stacked` serves a narrow column: the text takes the full width beside the checkbox, which stands between the lines when the text takes exactly two and on the first line otherwise, and owner and date sit on a second line at 4 points, drawn only when they have a value. A finished stacked row shows no `Done` word and keeps it in the accessibility label. The editable block ignores the layout. `isDone` picks the checked success glyph, secondary struck text and the `Done` label. `owner` and `due` are optional, so an item without metadata keeps its text aligned in the same columns. When no task in the list carries an owner or a date, the reading row passes `keepsEmptyColumns: false` and the text takes the full row width instead. `highlightTerms` draws shared search highlight runs in the task text.

**Task chips.** The editable block draws `TranscriberTaskChips`: owner, due date and time in fixed columns. A task without a time keeps the column, and an empty owner or date has no plate. `ownerHugsName` drops the owner chip's least width, for a row that keeps no date column, as the sample result draws an owner without a date. `TranscriberActionItemRowLogic.chipsGoBelow(wordsRoom:)` answers true under 200 points of words.

**States.** Rest, hover and pressed on the checkbox, focused on the checkbox and completed. A completed row keeps its chips grey and only its tick is green, with secondary struck text. Without an `onToggle` action the checkbox is static.

**Keyboard and accessibility.** The checkbox is a Button labelled `Mark as done` or `Mark as not done`, activated by Return and Space. VoiceOver reads the label, then the task text and its owner and due values. The avatar is hidden from VoiceOver. The strikethrough is never the only mark because the label names the state.

**Usage.**

- Use `TranscriberActionItemRow` for every checkbox item under the Action items heading of the meeting notes reading surface.
- Route `onToggle` to the existing notes checkbox path so toggling persists in stored notes.
- Do not build a private task row or place owner and due values in free text.

Swift: `TranscriberActionItemRow` and `TranscriberActionItemRowLogic` in `design-system/molecules/action-item-row.swift`.

---

## Gallery

![Action item row gallery](../../../assets/screenshots/components/dark/action-item-row.png)

## Source

- [`action-item-row.swift`](../../../native/sources/native-app/design-system/molecules/action-item-row.swift)
