#### Time link

The one source-time control of the meeting page, a time pill with a play glyph that seeks a transcript turn or the saved recording. Tier 1, a single component. Follows the Untitled UI button reference named in the approved design notes, on the app's own neutral surface roles.

**Anatomy.** A `time` string, a leading play glyph and a pill surface. `MuesliTimeLinkLogic` builds the spoken label and tooltip, `Play from 08:24` or `Seek to 08:24`, so the reader hears what pressing the time does. A transcript time plays in place, while a decision, chapter or note time seeks its source turn.

**Variants and sizes.** One size. `verb` picks `play` or `seek` for the label. `showsGlyph` hides the glyph for a plain time. `isActive` marks the time of the turn being played. The pill takes the shared 12 point medium type, 6 by 3 point padding and the 6 point small corner.

**States.** Rest, hover, focused and active. A time without an action draws as plain time and keeps no focus stop. The active state lifts the text and glyph to primary ink while the rest state uses secondary ink. Focus draws the shared two point accent ring outside a two point gap.

**Keyboard and accessibility.** A Button with a spoken label that names the time and its verb. Return and Space activate it, and VoiceOver reads the label as a button. The glyph is decorative and hidden from VoiceOver.

**Usage.**

- Use `MuesliTimeLink` for every source time on the meeting page: transcript gutters, decisions, chapters and note time tokens.
- Pass `action` nil when a transcript line has no saved recording to play.
- Do not build a private time button or copy the pill.

Swift: `MuesliTimeLink` and `MuesliTimeLinkLogic` in `design-system/atoms/muesli-time-link.swift`.

---

## Gallery

![Time link gallery](../../../assets/screenshots/components/dark/time-link.png)

## Source

- [`muesli-time-link.swift`](../../../muesli-native/sources/muesli-native-app/design-system/atoms/muesli-time-link.swift)
