#### Transcript turn

One speaker turn of a saved or live transcript. The saved gutter holds each time by its trailing edge so the digits end on one line whatever their length, and a time without a button keeps the pill's side room so its digits end under the rest, while the live layout puts the avatar, name and time above an indented streaming message. Tier 1, a single molecule built from the avatar, time link and shared search highlight. Follows Untitled UI's avatar and list patterns and the React Aria list semantics.

**Anatomy.** A time gutter with a `TranscriberTimeLink`, a fixed 118 point speaker column with a 24 point avatar and 12 point semibold name, and the 14 point message at a 22 point line height. Time, avatar, name and the first line of the message share the centre of a 24 point first line box, and later lines hang below it. The live layout stacks a 24 point avatar, 13 point semibold name, 12 point time and a 32 point indented 14 point message. A hairline separates saved rows.

**Variants and sizes.** One size. `layout` picks `gutter` for saved transcripts or `live` for recording and streaming turns. `compactGutter` draws a 72 point time column and a 104 point speaker column for a transcript column under 480 points, so the centre line holds on a narrow page. `stacked` puts the speaker above the message and is only for a column under 288 points. `time`, `timeVerb` and `timeAction` feed the time link when `timeLink` is nil. `timeLink` optionally supplies the complete time view and takes precedence over the `TranscriberTimeLink` built from `time`, `timeVerb` and `timeAction`. Trailing padding is still selected solely by `timeAction == nil`, even when `timeLink` supplies the view. `highlightTerms` draws shared search highlights in the message. `isPartial` draws a small coral wave in the head, a coral ellipsis behind the last word and primary ink on a live turn. `speakerTrigger` wraps the avatar and name in a control the page builds, such as the meeting page's people picker trigger on the shared action panel with search and a New person row, so the turn itself stays a molecule. `speakerHelp` explains a name that is only a guess. `onAddToNotes` adds a plus button at the end of the row on hover and keyboard focus.

**States.** Rest, active playing row, current match, cited row and partial live row. The match the find bar stands on uses the selected surface, apart from the playing row's raised plate. The playing row uses the raised surface fill and primary text. A cited row uses the selection fill and stays distinct from a search match. The search match uses only the shared highlight treatment. Live partial turns show primary ink with the coral ellipsis.

**Keyboard and accessibility.** The time link is a button with a `Play from` label when the turn can play, and plain time otherwise. Message text stays selectable. With a speaker menu the avatar and name are one button named "Who is" and the speaker, opened by click, Return, Space or Down. VoiceOver reads the time, speaker name and message in order, which means every turn carries its own time and speaker.

**Usage.**

- Use `TranscriberTranscriptTurn` for saved transcript gutters, live recording transcript panes and transcript galleries.
- Pass `highlightTerms` from the shared term extractor so matches use the shared highlight.
- Do not build a private transcript bubble or a private time link.

Swift: `TranscriberTranscriptTurn` in `design-system/molecules/transcript-turn.swift`.

---

## Gallery

![Transcript turn gallery](../../../assets/screenshots/components/dark/transcript-turn.png)

## Source

- [`transcript-turn.swift`](../../../native/sources/native-app/design-system/molecules/transcript-turn.swift)
