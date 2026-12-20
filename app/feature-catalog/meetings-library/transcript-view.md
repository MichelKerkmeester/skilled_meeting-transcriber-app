---
title: "Meeting transcript view"
description: "The meeting transcript view shows a meeting's transcript as speaker gutter turns with a find bar and following playback, a visible transcript action bar with page actions such as Add to notes, and allows transcript edits."
trigger_phrases:
  - "meeting transcript view"
  - "meeting transcript"
  - "edit transcript"
  - "speaker bubbles"
version: 1.0.0.0
---

# Meeting transcript view

## 1. OVERVIEW

The meeting transcript view shows a meeting's transcript as speaker gutter turns with a find bar and following playback, and allows transcript edits.

The user switches to it with the "Transcript" tab over the document in the meeting detail view. A meeting still being processed shows the same tab, which waits with "Transcribing…", a line that says the transcript appears when processing finishes and a small spinner, and fills in place once the transcript is saved. Processing exposes no stage or share of the work to the page, so the line claims none; a running re-transcription shows its own step and percent.

---

## 2. HOW IT WORKS

`MeetingDocumentMode` has `.notes` and `.transcript`. The "Notes" and "Transcript" tabs over the document set `documentMode`. The view starts a meeting in the mode returned by `defaultDocumentMode` unless a chat citation opens a specific mode.

`TranscriptChatMessage` splits the transcript into lines. A "[timestamp]" prefix becomes the timestamp and a known speaker label before a colon becomes the speaker. `TranscriptTurns.turns` then reads those lines as spoken turns for display. The app's own writers stamp only generic labels ("You", "Others", "Speaker 2") and apply names at display time, but a transcript from an import, a hand edit or a model that wrote names into its text can carry a person's name as the label, or several "Name: text" turns run together in one line, which the line parser alone read as one unnamed block. On a timestamped line a name of up to four capitalized words (name particles such as "van" allowed between them) before ": " becomes the speaker; on an untimestamped line only a name that speaks elsewhere does. Inside a line, a name that opens a sentence starts a new turn when it is a known speaker, opens turns more than once in the transcript, or shares its line with a second such opening, so a lone "Note: …" in speech stays text. The stored text is never rewritten, no word is dropped or moved, and a split turn keeps its line's time and the ordinal of the line it came from, which is how a citation into the stored text finds its turn. The split runs once per transcript change, so a transcript of over a thousand turns stays smooth in the lazy stack.

`MuesliTranscriptTurn` draws each saved turn in the speaker gutter with the same left starting edge: a time gutter holding a `MuesliTimeLink` pill, a fixed 118 point speaker column holding a 24 point avatar and 12 point semibold name, and the 14 point message at a 22 point line height, with a list hairline between rows. `MeetingSpeakerChip.title` reads the applied name, the label itself when unassigned ("Speaker 1") or "Unknown speaker" for a line with no speaker. Above the turns the pane lists the suggested names waiting for review and the people a re-transcription could not match. An empty transcript shows "No transcript available".

The transcript tab uses the shared `MuesliPageActions` row with Add to notes, Copy, Export and Ask and the 38 point `MuesliActionBar` footer with Transcript, Copy transcript, Ask and Actions. Add to notes inserts a transcript excerpt as a quote block with the same seek link into the always-editable notes block editor. The edit action reads "Edit transcript" in transcript mode, in the Command-K panel with Option-Command-E. It opens a `TextEditor` bound to the edited transcript and saves through `updateMeetingTranscript`. When the edit changes a transcript that had structured notes, the view asks "Re-summarize Notes?" and "Not Now" keeps the existing notes.

A find bar sits above the transcript on the 62 point row. `TranscriptFind.commandFTarget` sends Command F to it while the open meeting has a transcript to search, which `TranscriptFind.offersFind` decides. With no meeting open, with a meeting still recording or being processed or one that holds no transcript, or with Shift held, Command F opens the window-wide search instead, so the shortcut always lands in a search field. The bar holds a `MuesliSearchField` in search chrome at 260 by 28 points with the placeholder "Find in transcript", a counter in the shared `MuesliMatchCount.findPosition` wording that reads "2 of 4" while there are matches and "No matches" when there are none, 28 point previous and next buttons, a speaker filter chip that stands on "All speakers" and opens through the shared menu panel, and the trailing "Following playback" indicator. Return steps to the next match, Shift-Return to the previous one, Escape clears the field, and a speaker filter also narrows the turns the transcript shows and recounts. In the narrow page the find controls wrap onto a second row without clipping. Matching words draw through the one `MuesliSearchHighlight` component and `MuesliSearchHighlightLogic` rules, and the current match keeps its own selection outline. A meeting hit of the global search that lands in the transcript fills this bar with the matched words.

The clock time beside each bubble plays the saved recording. A click on the time moves the player to that moment and starts the sound when it was stopped. `MuesliTranscriptTurn` draws the playing row on the raised surface fill with primary text and a highlighted time pill, which a reader follows by ear and eye at once. `TranscriptFollowingState` suspends following on a manual scroll, offers "Resume following", resumes on activation and jumps without animation under Reduce Motion. A line whose time falls past the end of the recording keeps a plain time, because a click could only jump to that end. A decision, chapter or note time calls the page seek, which switches to Transcript, scrolls the source turn into view and seeks the player.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 14: MeetingDocumentMode declares the notes and transcript modes |
| `muesli-native/sources/muesli-native-app/transcript-turns.swift` | Shared | `TranscriptTurns` reads written names as speakers and splits a line of several turns, for display only |
| `muesli-native/sources/muesli-native-app/transcript-bubble.swift` | Shared | The bubble surface, colors and hover copy button the live and the finished transcript share |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 3147: MeetingTranscriptView draws the speaker gutter, find bar and following playback |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-transcript-turn.swift` | Shared | line 14: MuesliTranscriptTurn draws one saved gutter turn or live turn with its time link and highlight slot |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-highlight.swift` | Shared | line 215: MuesliSearchHighlight and MuesliSearchHighlightLogic draw every transcript find match |
| `muesli-native/sources/muesli-native-app/design-system/atoms/muesli-time-link.swift` | Shared | line 39: MuesliTimeLink draws the transcript time pill and seeks in place |
| `muesli-native/sources/muesli-native-app/meeting-speaker-assignment-view.swift` | Handler | `MeetingSpeakerChip` draws the speaker chip and opens the person picker for a numbered label |
| `muesli-native/sources/muesli-native-app/transcript-pending-view.swift` | Handler | The tabs policy and the waiting state of a processing meeting's Transcript tab |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `updateMeetingTranscript` stores transcript edits |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | `updateMeetingTranscript` writes the raw transcript column |
| `muesli-native/sources/muesli-native-app/meeting-playback-model.swift` | Shared | `MeetingPlaybackModel` is the one player the header and the transcript lines share, so a line's time moves the header player |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/transcript-chat-message-tests.swift` | Automated test | Checks timestamp, speaker and plain line parsing |
| `muesli-native/tests/muesli-tests/meeting-exporter-tests.swift` | Automated test | Checks the default document mode for meetings without structured notes |
| `muesli-native/tests/muesli-tests/transcript-speaker-row-tests.swift` | Automated test | Checks when a line opens a speaker turn and when it continues the one before |
| `muesli-native/tests/muesli-tests/transcript-turns-tests.swift` | Automated test | Checks the turn split (no prefix, several prefixes, a colon in speech, names with spaces, word order, citations, a long transcript), the processing tabs and waiting state, and the speaker chip |
| `muesli-native/tests/muesli-tests/transcript-find-tests.swift` | Automated test | Checks the match ids, the speaker filter, the counter, the stepping, the Command F target and when an open meeting offers find |
| `muesli-native/tests/muesli-tests/transcript-play-from-line-tests.swift` | Automated test | Checks the offset a line gives the player and the line the clock marks as speaking |
| `muesli-native/tests/muesli-tests/meeting-page-tests.swift` | Automated test | Checks the speaker gutter, find bar, shared highlight, time seek and following playback |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/transcript-view.md`
- Origin: fork-changed (speaker-identification)

Related references:
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
- [meeting-notes.md](meeting-notes.md) - Edits the notes stored with a meeting
- [name-a-speaker.md](name-a-speaker.md) - Names a numbered speaker from the transcript menu
