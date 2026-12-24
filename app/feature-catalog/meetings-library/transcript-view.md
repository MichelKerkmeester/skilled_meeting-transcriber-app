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

The user switches to it with the "Transcript" tab over the document in the meeting detail view. A meeting still being processed has no tabs. It shows how far the transcript and the summary are, with the notes under it, and the tabs come when both documents exist.

---

## 2. HOW IT WORKS

`MeetingDocumentMode` has `.notes` and `.transcript`. The "Notes" and "Transcript" tabs over the document set `documentMode`. The view starts a meeting in the mode returned by `defaultDocumentMode` unless a chat citation opens a specific mode.

Clicking a speaker's avatar or name on a transcript row opens the `TranscriptSpeakerPicker` people picker through `TranscriberMenuTrigger` on the shared action panel, with search over everyone in People and a **New person…** row. A new name that someone already has chooses that person. A pick names every line of the speaker through `MeetingSpeakerNamesModel.assign`, the same assignment path as the speaker chips, so the label locks and its voice teaches. **Just this line** moves the one stored line to a fresh numbered label with `TranscriptSpeakerPicker.relabel` and names that label. You and Others take per-line picks only and the picker says why, and a toast offers Undo. `TranscriptSpeakerPickWriter` answers whether the store took each step, so a name that was not saved says so and a split line gets its speaker back.

`TranscriptChatMessage` splits the transcript into lines. A "[timestamp]" prefix becomes the timestamp and a known speaker label before a colon becomes the speaker. `TranscriptTurns.turns` then reads those lines as spoken turns for display. The app's own writers stamp only generic labels ("You", "Others", "Speaker 2") and apply names at display time, but a transcript from an import, a hand edit or a model that wrote names into its text can carry a person's name as the label, or several "Name: text" turns run together in one line, which the line parser alone read as one unnamed block. On a timestamped line a name of up to four capitalized words (name particles such as "van" allowed between them) before ": " becomes the speaker; on an untimestamped line only a name that speaks elsewhere does. Inside a line, a name that opens a sentence starts a new turn when it is a known speaker, opens turns more than once in the transcript, or shares its line with a second such opening, so a lone "Note: …" in speech stays text. The stored text is never rewritten, no word is dropped or moved, and a split turn keeps its line's time and the ordinal of the line it came from, which is how a citation into the stored text finds its turn. The split runs once per transcript change, so a transcript of over a thousand turns stays smooth in the lazy stack.

`TranscriberTranscriptTurn` draws each saved turn in the speaker gutter with the same left starting edge: a time gutter holding a `TranscriberTimeLink` pill, a fixed 118 point speaker column holding a 24 point avatar and 12 point semibold name, and the 14 point message at a 22 point line height, with a list hairline between rows. `MeetingSpeakerChip.title` reads the applied name, the label itself when unassigned ("Speaker 1") or "Unknown speaker" for a line with no speaker. Above the turns the pane lists the suggested names waiting for review and the people a re-transcription could not match. An empty transcript shows "No transcript available".

The transcript tab uses the shared `TranscriberPageActions` row with Add to notes and Export, and the 38 point `TranscriberActionBar` in the page header with Transcript, Copy transcript, Ask and Actions. Copy and Ask live once in that header bar, so the tab row never repeats them. Add to notes adds the playing line, or the current match of the find bar, to the end of the open notes as a quote block with its seek link. Every row offers the same for its own line. The edit action reads "Edit transcript" in transcript mode, in the Command-K panel with Option-Command-E. It opens a `TextEditor` bound to the edited transcript. `saveTranscriptEdit` saves it a second after the last key and at Done, and only while the store still holds the text the edit knows. When a split, a new transcription or a sync changed the transcript, an editor without an unsaved correction takes the new text. With one the edit ends, and a notice offers to copy it. A session that was recorded meanwhile stays behind the correction. When the edit changes a transcript that had structured notes, the view asks "Re-summarize Notes?" and "Not Now" keeps the existing notes.

An open edit is a `TranscriptEdit`. It knows the stored text it began from, and the store takes the edit only while that text is still there. When the meeting records or processes again the page closes the editor and stores the edit first. `resumeFinishedMeeting` starts nothing while an edit waits for the store or a split runs. An edit the store refuses is kept and tried again. One that newer text overtook, or that is still refused when the app ends, is offered in an alert with **Copy my text** and waits in `meeting-unsaved-edits.json` beside the library until it is answered.

A find bar sits above the transcript on the 62 point row. `TranscriptFind.commandFTarget` sends Command F to it while the open meeting has a transcript to search, which `TranscriptFind.offersFind` decides. With no meeting open, with a meeting still recording or being processed or one that holds no transcript, or with Shift held, Command F opens the window-wide search instead, so the shortcut always lands in a search field. The bar holds a `TranscriberSearchField` in search chrome at 260 by 28 points with the placeholder "Find in transcript", a counter in the shared `TranscriberMatchCount.findPosition` wording that reads "2 of 4" while there are matches and "No matches" when there are none, 28 point previous and next buttons, a speaker filter chip that stands on "All speakers" and opens through the shared menu panel, and the trailing "Following playback" indicator. Return steps to the next match, Shift-Return to the previous one, Escape clears the field, and a speaker filter also narrows the turns the transcript shows and recounts. In the narrow page the find controls wrap onto a second row without clipping. Matching words draw through the one `TranscriberSearchHighlight` component and `TranscriberSearchHighlightLogic` rules, and the current match keeps its own selection outline. A meeting hit of the global search that lands in the transcript fills this bar with the matched words.

The clock time beside each bubble plays the saved recording. A click on the time moves the player to that moment and starts the sound when it was stopped. `TranscriberTranscriptTurn` draws the playing row on the raised surface fill with primary text and a highlighted time pill, which a reader follows by ear and eye at once. `TranscriptFollowingState` suspends following on a manual scroll, offers "Resume following", resumes on activation and jumps without animation under Reduce Motion. A line whose time falls past the end of the recording keeps a plain time, because a click could only jump to that end. A decision, chapter or note time calls the page seek, which switches to Transcript, scrolls the source turn into view and seeks the player.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 18: MeetingDocumentMode declares the notes and transcript modes |
| `native/sources/native-app/meeting-edits.swift` | Handler | The open edit, its three outcomes, the file of unsaved edits and the alert that offers them |
| `native/sources/native-app/transcript-speaker-picker.swift` | Handler | line 59: TranscriptSpeakerPicker builds the row speaker people picker and the one-line split |
| `native/sources/native-app/transcript-turns.swift` | Shared | `TranscriptTurns` reads written names as speakers and splits a line of several turns, for display only |
| `native/sources/native-app/transcript-bubble.swift` | Shared | The bubble surface, colors and hover copy button the live and the finished transcript share |
| `native/sources/native-app/meeting-transcript-view.swift` | Handler | line 287: MeetingTranscriptView draws the speaker gutter, find bar and following playback |
| `native/sources/native-app/design-system/molecules/transcript-turn.swift` | Shared | line 16: TranscriberTranscriptTurn draws one saved gutter turn or live turn with its time link and highlight slot |
| `native/sources/native-app/design-system/molecules/search-highlight.swift` | Shared | line 222: TranscriberSearchHighlight and TranscriberSearchHighlightLogic draw every transcript find match |
| `native/sources/native-app/design-system/atoms/time-link.swift` | Shared | line 40: TranscriberTimeLink draws the transcript time pill and seeks in place |
| `native/sources/native-app/meeting-speaker-assignment-view.swift` | Handler | `MeetingSpeakerChip` draws the speaker chip and opens the person picker for a numbered label |
| `native/sources/native-app/meeting-page-models.swift` | Handler | line 217: MeetingDocumentTabsPolicy gives the tabs to a finished meeting only |
| `native/sources/native-app/controller.swift` | Handler | `saveTranscriptEdit` stores transcript edits |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | `updateRawTranscript` writes the raw transcript column while it still holds the text the edit knows |
| `native/sources/native-app/meeting-playback-model.swift` | Shared | `MeetingPlaybackModel` is the one player the header and the transcript lines share, so a line's time moves the header player |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/transcript-chat-message-tests.swift` | Automated test | Checks timestamp, speaker and plain line parsing |
| `native/tests/transcriber-tests/meeting-edit-guard-tests.swift` | Automated test | Checks that an open edit never writes over a resumed part, that a refused edit is kept, and that an offer comes back at the next start |
| `native/tests/transcriber-tests/meeting-exporter-tests.swift` | Automated test | Checks the default document mode for meetings without structured notes |
| `native/tests/transcriber-tests/transcript-speaker-row-tests.swift` | Automated test | Checks when a line opens a speaker turn and when it continues the one before |
| `native/tests/transcriber-tests/transcript-turns-tests.swift` | Automated test | Checks the turn split (no prefix, several prefixes, a colon in speech, names with spaces, word order, citations, a long transcript), the processing tabs and waiting state, and the speaker chip |
| `native/tests/transcriber-tests/transcript-find-tests.swift` | Automated test | Checks the match ids, the speaker filter, the counter, the stepping, the Command F target and when an open meeting offers find |
| `native/tests/transcriber-tests/transcript-play-from-line-tests.swift` | Automated test | Checks the offset a line gives the player and the line the clock marks as speaking |
| `native/tests/transcriber-tests/meeting-page-tests.swift` | Automated test | Checks the speaker gutter, find bar, shared highlight, time seek and following playback |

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
