#### Sample notes preview

The reading-type sample notes card of the Templates sample result: a raised card that names an invented sample meeting, its date, attendee avatars and names, then the template's sections in its own order: paragraphs, numbered Decisions and checkbox Action items with owners and dates. Tier 1, a single component. Follows the Untitled UI card and list patterns on the app's own tokens.

**Anatomy.** Slots in drawing order: the `caption` "Sample meeting" in `textSecondary`, so the invented meeting never reads as a real one, the optional `sample switch` beside it (a tinted `TranscriberSegmentedControl` at the 28 point control height, under the caption when the two do not fit side by side, and as one button per sample under each other when the card is narrower than the switch), the `title` in `title2`, the optional `date` with its calendar glyph, the `attendees` avatar stack drawn by the shared `TranscriberDecorativeAvatarStack` reading part with the attendee names line, both under the date in a narrow card, a hairline rule, the optional `note` in `textSecondary`, then each `section` with its heading in `headline`, 8 to its blocks and 20 to the next section. A block is a paragraph, the numbered `decisions`, or the `action items` rows with the square check box, the task and the shared `TranscriberTaskChips` for owner and due date. A long task wraps. The box and the chips stand on its first line, or halfway between its lines when it takes exactly two. The chips stand at the right, under it when fewer than 200 points are left for the words, and owner over date where the two do not fit beside each other. A section may be a heading alone. It sits on `backgroundRaised` at `cornerLarge` with a `surfaceBorder` edge.

**Variants and sizes.** No variant axis. Content comes from `SampleNotesContent`: the title, optional date, attendee list, the ordered sections and an optional note. The Templates page fills it from the open template's layout, lists the instructions' headings when there is no layout and says "Fix the layout to see its preview." while the layout is invalid. One card width fills its column; type follows the app reading scale.

**States.** The card rests; the sample switch shows the chosen sample. Action item check boxes show checked and unchecked states, and the card never edits. There is no hover, selected or disabled state on the card itself.

**Keyboard and accessibility.** The sample switch takes the Segmented control's radio group keys and stays outside the notes, which are one combined accessibility element labelled "Sample notes: title" with the optional `notesHint` as its hint. The decorative avatars and glyphs are hidden, and the reading order is caption, sample switch, title, date, attendees, the note and the sections in order.

**Usage.**

- Use `TranscriberSampleNotesPreview` for the Templates sample result to show sample notes in reading type.
- Use `TranscriberCard` for plain card chrome and `TranscriberListRow` for one-line lists.
- Never show real meeting content in a sample card.

Swift: `TranscriberSampleNotesPreview(content:choice:notesHint:)`, `SampleNotesChoice`, `SampleNotesContent`, `SampleNotesSection` and `SampleNotesBlock` in `design-system/molecules/sample-notes-preview.swift`.

---

## Gallery

![Sample notes preview gallery](../../../assets/screenshots/components/dark/sample-notes-preview.png)

## Source

- [`sample-notes-preview.swift`](../../../native/sources/native-app/design-system/molecules/sample-notes-preview.swift)
