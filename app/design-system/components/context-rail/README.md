#### Context rail

The right rail of a finished meeting page, holding People with talk time, Chapters in playback order and the other meetings in the same folder. Tier 2, a Root view `MuesliContextRail` with named slots and the pure `ContextRailModel`. Follows React Aria list and grid semantics and Untitled UI list rows.

**Anatomy.** Named slots for the section heading, the talk-time label, the person row with avatar, name, 68 by 4 point talk meter and right-aligned time, the chapter row with glyph, name and time, and the related meeting row as a 44 point `MuesliListRow`. A one point list hairline separates the rail from the page and 16 point gaps separate its sections.

**Variants and sizes.** One 344 point rail on the meeting page. `ContextRailModel` derives every value read-only: `people(from:)` sorts by talk time descending, `talkFraction(for:)` scales the meter to the longest speaker and returns nil with no durations so the meter hides, `chapters(fromNotes:)` reads `mm:ss Title` source-time marker lines sorted by time, and `relatedRows(from:)` keeps at most two folder siblings or shared-person fallbacks. `activeChapterID(in:at:)` selects the chapter at the playback time.

**States.** Rest, hover, pressed, focused and active chapter. The active chapter uses the raised surface fill and primary ink. The related rows use the shared list row states. Empty People, Chapters or related data hides its section. Talk time hides the meter when the meeting has no speaker durations.

**Keyboard and accessibility.** Chapter rows and related rows are native buttons in tab order, with Return and Space activation and the shared focus ring. VoiceOver reads each section heading, every person row with talk time, each chapter with its time and selected state, and each related meeting as a button. Decorative glyphs and meters are hidden from VoiceOver.

**Usage.**

- Use `MuesliContextRail` on the finished meeting page at 760 points and wider, in Notes and Transcript. Hide it below 760 points and on recording and processing.
- Feed it a `ContextRailModel` built from speaker durations, notes markers and folder siblings. Never store derived talk time or chapters.
- Route a chapter activation to the transcript source turn and a related row to that meeting.

Swift: `MuesliContextRail` and `ContextRailModel` in `design-system/organisms/muesli-context-rail.swift`.

---

## Gallery

![Context rail gallery](../../../assets/screenshots/components/dark/context-rail.png)

## Source

- [`muesli-context-rail.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-context-rail.swift)
