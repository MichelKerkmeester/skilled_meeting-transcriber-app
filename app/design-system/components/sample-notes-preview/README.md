#### Sample notes preview

The reading-type sample notes card of the Templates Preview: a raised card that names an invented sample meeting, its date, attendee avatars and names, then Summary, numbered Decisions and checkbox Action items with owners and dates. Tier 1, a single component. Follows the Untitled UI card and list patterns on the app's own tokens.

**Anatomy.** Slots in drawing order: the `title` in `title2`, the optional `date` with its calendar glyph, the `attendees` avatar stack drawn by the shared `MuesliDecorativeAvatarStack` reading part with the attendee names line, a hairline rule, the `summary` paragraph, the numbered `decisions`, and the `action items` rows with a check box, title, owner and due date. It sits on `backgroundRaised` at `cornerLarge` with a `surfaceBorder` edge.

**Variants and sizes.** No variant axis. Content comes from `SampleNotesContent`: the title, optional date, attendee list, summary, decision list and action items with optional owner and due date and a checked flag. One card width fills its column; type follows the app reading scale.

**States.** Rest only. Action item check boxes show checked and unchecked states, and the card never edits. There is no hover, selected or disabled state on the card itself.

**Keyboard and accessibility.** None, static content. The card is one combined accessibility element labelled "Sample notes: title", the decorative avatars and glyphs are hidden, and the reading order is title, date, attendees, Summary, Decisions and Action items.

**Usage.**

- Use `MuesliSampleNotesPreview` in the Templates Preview mode to show sample notes in reading type.
- Use `MuesliCard` for plain card chrome and `MuesliListRow` for one-line lists.
- Never show real meeting content in a sample card.

Swift: `MuesliSampleNotesPreview(content:)` and `SampleNotesContent` in `design-system/molecules/muesli-sample-notes-preview.swift`.

---

## Gallery

![Sample notes preview gallery](../../../assets/screenshots/components/dark/sample-notes-preview.png)

## Source

- [`muesli-sample-notes-preview.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-sample-notes-preview.swift)
