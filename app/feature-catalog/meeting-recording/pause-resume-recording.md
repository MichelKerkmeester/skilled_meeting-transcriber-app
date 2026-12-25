---
title: "Pause and resume a recording"
description: "The Pause control holds the meeting recording without ending it and the same control resumes capture."
trigger_phrases:
  - "pause and resume a recording"
  - "pause meeting recording"
  - "resume meeting recording"
  - "pause recording"
version: 1.0.0.0
---

# Pause and resume a recording

## 1. OVERVIEW

The Pause control holds the meeting recording without ending it and the same control resumes capture.

The control sits in the floating transcript panel and in the compact quick notes header while a meeting records, and a meeting page lists it as "Pause recording" or "Resume recording" in its Command-K panel, with the header tag turning amber and reading "Paused". A paused meeting keeps its row and its live transcript.

---

## 2. HOW IT WORKS

`RecordingPauseButton` shows "Pause" with `pause.fill` during a recording. While the meeting is paused it shows "Resume" with `play.fill` and the same bordered secondary button style as Pause. The control and the panel entry are disabled when no meeting records.

The button calls `toggleMeetingRecordingPause`. `pauseMeetingRecording` requires a session that records, is not paused and is not stopping. It calls `pause` on `activeMeetingSession`, sets the indicator to paused and reports "Meeting paused" in the status bar. Inside `MeetingSession`, `pause` sets `captureLifecycle` to paused with a boundary. At the boundary the session flushes the streaming microphone, rotates the microphone and system chunks, fills a source that is away or quiet at that moment up to the other one, marks a pause boundary in the retained recording, resets the AEC and suspends the streaming partial sessions. Resume restores the partial sessions, and from that moment both sources are due: a microphone or call audio that comes back later leaves a gap that is filled with silence, so its lines keep their time. The part before the pause was already cut, so a live model that also writes the final text writes the part after the pause as well.

A pause also calls `setMeetingPaused` on the meeting screen recording controller with true, which closes the current screen clip when a screen recording runs. Resume starts a new clip in that case.

The stored length of the meeting is the recorded time without its pauses. A transcript line shows the time on the clock: the start, the recorded time before it and the pauses before it. `clockDate` in `MeetingPauses` is the only place that adds them, for the live text and for the saved transcript, so the notes, the chat, the search, an export and the command line all read that one text. Words after a pause always start a line of their own.

The pauses are stored with the meeting in `meeting_pauses`, after every Resume and at Stop, one entry for each recording session that had one. Playback, Split and the review of voices use `recordedSeconds` to go back from a clock time to the place in the recording. A resumed meeting counts the pauses of each session for the lines of that session only. When its new part is discarded, it gets the pauses back that it had. A meeting recorded before the pauses were stored reads as it did. A pass over the recording writes clock times too and keeps the pauses, with `TranscriptTimeBase.onClock`. The session of a resumed meeting that a pass wrote, an import and the passes of earlier versions count from 00:00:00. `countsFromZero` recognises such text by the length of the recording, and playback, Split and the review of voices then take its times as they stand.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/recording-pause-button.swift` | Handler | line 9: RecordingPauseButton swaps the Pause and Resume labels |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 4006: recordingBar wires the Pause control of TranscriberRecordingBar to the controller |
| `native/sources/native-app/controller.swift` | Handler | line 9846: toggleMeetingRecordingPause picks pause or resume |
| `native/sources/native-app/meeting-session.swift` | Shared | line 1138: pause runs the capture boundary and suspends partials |
| `native/sources/transcriber-core/meeting-pauses.swift` | Shared | line 30: clockDate turns recorded time into clock time and recordedSeconds goes back |
| `native/sources/native-app/meeting-screen-recording-controller.swift` | Handler | line 340: setMeetingPaused closes or reopens the screen clip |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-pauses-tests.swift` | Automated test | Checks the line times for one and two pauses, a resumed and a split meeting, an older library and the way back into the recording |
| `native/tests/transcriber-tests/meeting-mode-switch-clock-tests.swift` | Automated test | Checks the place and the length of a pause after a mode switch |
| `native/tests/transcriber-tests/recording-ux-tests.swift` | Automated test | Checks that the Pause and Stop controls keep single-line labels under narrow widths |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/pause-resume-recording.md`
- Origin: upstream

Related references:
- [start-stop-meeting.md](start-stop-meeting.md) - Starts and stops the meeting capture
- [floating-transcript.md](floating-transcript.md) - Shows the transcript with a pause control beside the indicator
