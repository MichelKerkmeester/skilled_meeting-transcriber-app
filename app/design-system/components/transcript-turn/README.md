#### Transcript turn

One speaker turn of a saved or live transcript. The saved gutter gives every turn the same left edge, while the live layout puts the avatar, name and time above an indented streaming message. Tier 1, a single molecule built from the avatar, time link and shared search highlight. Follows Untitled UI's avatar and list patterns and the React Aria list semantics.

**Anatomy.** A time gutter with a `MuesliTimeLink`, a fixed 118 point speaker column with a 24 point avatar and 12 point semibold name, and the 14 point message at a 22 point line height. The live layout stacks a 24 point avatar, 13 point semibold name, 12 point time and a 32 point indented 14 point message that can end in a recording coral ellipsis. A hairline separates saved rows.

**Variants and sizes.** One size. `layout` picks `gutter` for saved transcripts or `live` for recording and streaming turns. `time`, `timeVerb` and `timeAction` feed the time link. `highlightTerms` draws shared search highlights in the message. `isPartial` draws the coral ellipsis and primary ink on a live turn.

**States.** Rest, active playing row, cited row and partial live row. The playing row uses the raised surface fill and primary text. A cited row uses the selection fill and stays distinct from a search match. The search match uses only the shared highlight treatment. Live partial turns show primary ink with the coral ellipsis.

**Keyboard and accessibility.** The time link is a button with a `Play from` label when the turn can play, and plain time otherwise. Message text stays selectable. VoiceOver reads the time, speaker name and message in order, which means every turn carries its own time and speaker.

**Usage.**

- Use `MuesliTranscriptTurn` for saved transcript gutters, live recording transcript panes and transcript galleries.
- Pass `highlightTerms` from the shared term extractor so matches use the shared highlight.
- Do not build a private transcript bubble or a private time link.

Swift: `MuesliTranscriptTurn` in `design-system/molecules/muesli-transcript-turn.swift`.

---

## Gallery

![Transcript turn gallery](../../../assets/screenshots/components/dark/transcript-turn.png)

## Source

- [`muesli-transcript-turn.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-transcript-turn.swift)
