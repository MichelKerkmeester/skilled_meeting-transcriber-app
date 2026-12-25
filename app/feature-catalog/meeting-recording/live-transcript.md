---
title: "Live transcript"
description: "The live transcript pane of a recording meeting shows committed captions and provisional streaming tails while speech is transcribed."
trigger_phrases:
  - "live transcript"
  - "live captions"
  - "meeting live transcript"
  - "captions while recording"
version: 1.0.0.0
---

# Live transcript

## 1. OVERVIEW

The live transcript pane of a recording meeting shows committed captions and provisional streaming tails while speech is transcribed.

A user opens the active meeting and chooses Transcript in the path bar's layout control (or the transcript glyph on a wide page) to open the live transcript pane. The view shows the speaker, the time and the text of each caption while the meeting continues.

---

## 2. HOW IT WORKS

### Turns and names

While a meeting records, the controller appends each transcribed chunk to `liveMeetingTranscript` and each streaming tail to `liveMeetingPartialYou` or `liveMeetingPartialOthers`. In this fork the dictionary is applied to each committed line before it is appended. `LiveRecordingTranscriptPane` combines the saved transcript prefix with the incoming live text and uses `LiveTranscriptRows` to draw committed turns in chronological order. It then draws `partialOthers` and `partialYou` in rows below the committed turns.

A remote caption whose voice matches a known person can show that name followed by "(provisional)" in place of "Others", while voice memory and the "Show live speaker names" setting are on. `LiveTranscriptRows` reads the display-only guess from `LiveProvisionalSpeakerNames`. Copy, checkpoints and the saved meeting keep "Others".

The live meeting page offers the people picker of the transcript tab only on lines with a numbered speaker, which are the earlier lines of a resumed meeting. Such a pick names the whole speaker, because the live text is still being written. New live lines carry You or Others, which stand for several voices, so their name is plain text there. Name them on the transcript tab once the meeting has ended.

### Copy, layout and following

The "Copy" button copies the committed transcript plus both partial tails and shows "Copied" for a moment. It is disabled when no committed or partial text exists. The "Live transcript model" row in the Meetings settings pane selects the streaming caption model. "Off" leaves only the committed captions. The model control in the date line under the meeting title changes the model of the running meeting from that moment.

While a meeting records, the path bar layout chooser selects My notes only, the live transcript only or both side by side. A page too narrow for two panes shows one at a time and the chooser reads Notes and Transcript. The pane follows the newest words and its header reads "Following live". A scroll up stops that and the header offers "Resume following", which jumps back to the newest line. While the meeting is paused the header reads Paused.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/live-recording-transcript-pane.swift` | Handler | line 27: LiveRecordingTranscriptPane renders committed turns followed by `partialOthers` and `partialYou`, with copy and following state |
| `native/sources/native-app/live-transcript-view.swift` | Shared | `LiveTranscriptRows` builds the turns used by the pane, `LiveProvisionalSpeakerNames` supplies their display-only guesses and `LiveTranscriptCopyContent` builds the copy text |
| `native/sources/native-app/controller.swift` | Handler | Appends transcribed chunks and streaming tails to the app state |
| `native/sources/native-app/app-state.swift` | Shared | `liveMeetingTranscript`, `liveMeetingPartialYou` and `liveMeetingPartialOthers` hold the current text |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "Live transcript model" row in the Meetings settings pane |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/live-transcript-growth-tests.swift` | Automated test | Checks full and incremental `LiveTranscriptRows` parsing, growing lines and pause offsets |
| `native/tests/transcriber-tests/live-provisional-speaker-names-tests.swift` | Automated test | Checks the display-only guesses read through `LiveTranscriptRows` |
| `native/tests/transcriber-tests/meeting-page-tests.swift` | Automated test | Checks the following state and its "Resume following" label |
| `native/tests/transcriber-tests/qol-tests.swift` | Automated test | Checks that copy text includes committed lines and both partial tails |
| `native/tests/transcriber-tests/recording-side-by-side-tests.swift` | Automated test | Checks the content width that splits the recording pane, the width below it and the zoom that moves the threshold |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/live-transcript.md`
- Origin: fork-changed (meeting-custom-words)

Related references:
- [meeting-model-choice.md](meeting-model-choice.md) - Changes the live model during the meeting
- [floating-transcript.md](floating-transcript.md) - Shows the transcript beside the recording indicator
- [speaker-labels.md](speaker-labels.md) - Labels each caption with its speaker
- [live-speaker-names.md](live-speaker-names.md) - Guess a live speaker name from the voice
