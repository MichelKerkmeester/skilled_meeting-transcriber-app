#### Context rail

The right rail of a finished meeting page, holding People with talk time, Chapters in playback order, the meetings with the same people and the other meetings in the same folder. Tier 2, a Root view `TranscriberContextRail` with named slots and the pure `ContextRailModel`. Follows React Aria list and grid semantics and Untitled UI list rows.

**Anatomy.** Named slots for the section heading, the talk-time label, the person row with avatar, name, 68 by 4 point talk meter and right-aligned time, the chapter row with glyph, name and time, and the related meeting row as a 44 point `TranscriberListRow`. Every heading stands on one 24 point line, with its label, count or caret centred at the end. A list hairline separates the rail from the page, and one with 16 points above and below it separates People, Chapters and the other meetings. Headings, faces and glyphs share one left line and all times end on one right line, because the plate of a row hangs 8 points outside the column.

**Variants and sizes.** One rail on the meeting page, the width of a fluid side panel between 284 and 344 points. `ContextRailModel` derives every value read-only: `people(from:)` sorts by talk time descending, `talkFraction(for:)` scales the meter to the longest speaker and returns nil with no durations so the meter hides, `people(fromSpeakers:names:)` lists the speakers of a transcript without measured voices, `chapters(fromNotes:)` reads `mm:ss Title` source-time marker lines sorted by time, and `relatedGroups(limit:)` gives the meetings with the same people first and then the folder, without doubles. The rail shows five and Show more adds ten. A rail longer than the window scrolls through `SidebarFadingScroll`: it rests on whole rows over a 24 point fade with the line More below on the headings' left line, and a heading leaves with its first row. A rail that fits has neither. `activeChapterID(in:at:)` selects the chapter at the playback time.

**States.** Rest, hover, pressed, focused and active chapter. The active chapter uses the raised surface fill, primary ink and the wave glyph in place of the play glyph, so playing and playable look different. The related rows use the shared list row states. With `playsChapters` off, for a recording that is not there, a chapter row keeps its title and its way into the transcript and drops the play glyph and the time. Empty People, Chapters or related data hides its section. A rail that is known to be empty gives its room back to the text. Without speaker durations a person row has neither time nor meter.

**Keyboard and accessibility.** A named person opens the person card and an unnamed speaker opens the speaker picker, both from a quiet button. Chapter rows and related rows are native buttons in tab order, with Return and Space activation and the shared focus ring. VoiceOver reads each section heading, every person row with talk time, each chapter with its time where it can play and its selected state, and each related meeting as a button. Decorative glyphs and meters are hidden from VoiceOver.

**Usage.**

- Use `TranscriberContextRail` on the finished meeting page at 760 points and wider, in Notes and Transcript. Hide it below 760 points and on recording and processing.
- Nothing may stand only here, because a narrow page has no rail. The links line under the title carries the related meetings then.
- Feed it a `ContextRailModel` built from speaker durations, notes markers, shared people and folder siblings. Never store derived talk time or chapters.
- Route a chapter activation to the transcript source turn and a related row to that meeting.

Swift: `TranscriberContextRail` and `ContextRailModel` in `design-system/organisms/context-rail.swift`.

---

## Gallery

![Context rail gallery](../../../assets/screenshots/components/dark/context-rail.png)

## Source

- [`context-rail.swift`](../../../native/sources/native-app/design-system/organisms/context-rail.swift)
