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

While a meeting records, the controller appends each transcribed chunk to `liveMeetingTranscript` and each streaming tail to `liveMeetingPartialYou` or `liveMeetingPartialOthers`. In this fork the dictionary is applied to each committed line before it is appended. `LiveTranscriptView` turns the committed lines into bubbles with the speaker and the time. It shows the partial tails in dashed bubbles above them. A remote caption whose voice matches a known person shows that name followed by "(provisional)" in place of "Others", while voice memory and the "Show live speaker names" setting are on. The name is display only, so copy, checkpoints and the saved meeting keep "Others".

The live meeting page offers the people picker of the transcript tab only on lines with a numbered speaker, which are the earlier lines of a resumed meeting. Such a pick names the whole speaker, because the live text is still being written. New live lines carry You or Others, which stand for several voices, so their name is plain text there. Name them on the transcript tab once the meeting has ended.

The list runs newest first and stays at the newest caption while the user remains near the top. When the user scrolls away to read history, new captions wait and a "New messages" button appears at the top of the view.

The "Copy" button copies the committed transcript plus both partial tails and shows "Copied" for a moment. An empty view reads "Waiting for speech…". The "Live transcript model" row in the Meetings settings pane selects the streaming caption model. "Off" leaves only the committed captions. The model control in the date line under the meeting title changes the model of the running meeting from that moment.

While a meeting records, the path bar layout chooser selects My notes only, the live transcript only, or both side by side. A page too narrow for two panes shows one at a time and the chooser reads Notes and Transcript. The live transcript pane combines the saved transcript prefix with the incoming live text and shows the streaming partial lines below it. It follows the newest words. A scroll up stops that and the header offers Resume following, which jumps back to the newest line. While the meeting is paused the header reads Paused.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/live-transcript-view.swift` | Handler | line 477: LiveTranscriptView renders the live caption list and its copy control |
| `native/sources/native-app/live-transcript-view.swift` | Handler | line 177: LiveTranscriptPresentationModel appends new captions to the message rows |
| `native/sources/native-app/live-transcript-view.swift` | Handler | line 687: LiveProvisionalSpeakerNames keeps a display-only name for each remote line a voice match recognized |
| `native/sources/native-app/live-recording-transcript-pane.swift` | Handler | line 27: LiveRecordingTranscriptPane passes the saved transcript prefix and the live text to the view |
| `native/sources/native-app/controller.swift` | Handler | Appends transcribed chunks and streaming tails to the app state |
| `native/sources/native-app/app-state.swift` | Shared | line 314: liveMeetingTranscript holds the committed live text |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "Live transcript model" row in the Meetings settings pane |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/recording-ux-tests.swift` | Automated test | Checks that the Live view holds its viewport while updates wait |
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
