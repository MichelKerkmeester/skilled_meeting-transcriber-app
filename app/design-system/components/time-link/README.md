#### Time link

The one source-time control of the meeting page, a time pill with an optional play or waveform glyph that seeks a transcript turn or the saved recording. Tier 1, a single component. Follows the Untitled UI button reference named in the approved design notes, on the app's own neutral surface roles.

**Anatomy.** A `time` string, an optional leading glyph and a pill surface. `TranscriberTimeLinkLogic` builds the spoken label and tooltip, `Play from 08:24` or `Seek from 08:24`, so the reader hears what pressing the time does. A transcript time plays in place, while a decision, chapter or note time seeks its source turn.

**Variants and sizes.** The pill has one size. `isChip` draws the compact notes chip instead: 22 points high per `NotesEditorMetrics.chipHeight`, with the small state glyph and 12 point time of the NotesEditorMetrics timestamp sizes, as the note time tokens and the action-item row use. `verb` picks `play` or `seek` for the label. `showsGlyph` hides the glyph for a plain time. `isActive` marks the time of the turn being played. When `showsGlyph` is true and `action` is non-nil, `isActive` selects the waveform glyph. Otherwise that glyph is play. With `showsGlyph` false or `action` nil, no glyph is drawn. Active text and glyph use `textPrimary`. The pill takes the shared 12 point medium type, 6 by 3 point padding and the 6 point small corner.

**States.** Rest, hover, focused and active. A time without an action draws as plain time and keeps no focus stop. The active state lifts the text and glyph to primary ink while the rest state uses secondary ink. Keyboard navigation draws the shared `transcriberFocusRing`, and a mouse click leaves none.

**Keyboard and accessibility.** A Button with a spoken label that names the time and its verb. Return and Space activate it, and VoiceOver reads the label as a button. The glyph is decorative and hidden from VoiceOver.

**Usage.**

- Use `TranscriberTimeLink` for every source time on the meeting page: transcript gutters, decisions, chapters and note time tokens.
- Pass `action` nil when a transcript line has no saved recording to play.
- Do not build a private time button or copy the pill.

Swift: `TranscriberTimeLink` and `TranscriberTimeLinkLogic` in `design-system/atoms/time-link.swift`.

---

## Gallery

![Time link gallery](../../../assets/screenshots/components/dark/time-link.png)

## Source

- [`time-link.swift`](../../../native/sources/native-app/design-system/atoms/time-link.swift)
