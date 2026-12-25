---
title: "Start and stop a meeting recording"
description: "Skilled Transcriber records a meeting from the microphone and the system audio and stops capture when the recording ends."
trigger_phrases:
  - "start and stop a meeting recording"
  - "start meeting recording"
  - "stop meeting recording"
  - "record a meeting"
version: 1.0.0.0
---

# Start and stop a meeting recording

## 1. OVERVIEW

Skilled Transcriber records a meeting from the microphone and the system audio and stops capture when the recording ends.

A user starts a recording from the "Start meeting recording" status bar menu item or from a hotkey. The page says "Starting" until sound is recorded and names what the start waits for. The meeting header shows "Stop" while capture runs. The status bar menu offers "Stop meeting recording".

---

## 2. HOW IT WORKS

### Start

`startMeetingRecording` creates a live meeting row and installs a `MeetingSession`. It then schedules the start. `startMeetingCapture` asks for the microphone when nobody answered that question yet, preloads the selected transcription backend and then starts the session. The microphone question is put before capture starts and has no time limit.

The session `start` prepares the realtime audio pipeline and the retained recording writer, then starts capture through `MeetingCaptureLifecycle`. The lifecycle prepares the microphone and starts the system audio recorder, which gets a head start of one second. It then starts the microphone, whatever the system audio does. `MeetingCapturePhase` moves from `preparing` to `capturing` when the microphone records.

A slow system audio start goes on beside the recording and joins it when it is ready. One that fails while a macOS question is open is tried again after the answer. System audio counts as joined when `access` says that macOS allows it, or at its first sound. A refused one leaves the recording with the microphone. One that runs without a sound for 10 seconds, while macOS does not say whether it may hear, gets a note of its own. The page says which of these holds and offers "Try again" after a refusal and on a silent source. "Open permissions" stands beside it unless macOS allows system audio, because then the device failed. While the meeting is paused the note does not say that the microphone is recording. The first late sample is placed on the clock of the microphone in the transcript, the kept recording and the system track, so both sources stay aligned.

The microphone has 20 seconds to start. `MeetingPermissionQuestion` finds an open macOS question by its window, and the time in which one is open is not counted. After the limit the start stops with the `StartError` case `timedOut`, whose message reads "The microphone did not start in time."

### Failed start

A failed start shows a notice with the cause in one sentence, "Try again" and "Record with the microphone only". It stands on the meeting when that meeting holds notes and is kept as failed. When nothing was kept, an open page of another meeting closes and the notice stands on the Meetings page, also over All activity and People. The buttons wait until the failed capture has let go of the audio device. A system audio start that never answers does not hold them back, because it closes by itself later.

A failed start leaves no meeting with the status recording. `settleDeletedLiveMeetings` also ends that status at launch on deleted rows an earlier version left behind, and only when they hold no audio and no text.

### Stop

Stopping sets the phase to `stopping`. The microphone and the system audio driver stop independently. `MeetingCaptureShutdown` applies a 12 second deadline through `stop`. When both drivers return, `onQuiesced` sets the phase to `stopped`. The stop continues when the drivers have returned or the deadline has passed, and the controller then transcribes the captured audio and persists the meeting.

When the live system chunks leave speech uncovered, the stop compares them with the speech the detector finds in the whole system file and transcribes each uncovered region once more. The repair reads every region from its own range of the recording file and lets go of the whole-file read before any region transcribes, so a long meeting does not hold the whole recording in memory at its end. A region the file cannot give falls back to the whole-file read, so a failure never changes the text.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-capture-lifecycle.swift` | Shared | line 26: MeetingCaptureLifecycle owns the capture lifetime and orders the two drivers |
| `native/sources/native-app/meeting-session.swift` | Shared | line 641: start prepares the audio pipeline and calls the lifecycle |
| `native/sources/native-app/controller.swift` | Handler | line 9962: startMeetingRecording creates the live meeting and installs capture |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 4006: recordingBar sends the "Stop" control of TranscriberRecordingBar to the controller |
| `native/sources/native-app/meeting-capture-status.swift` | Shared | line 42: MeetingPermissionQuestion finds an open macOS question, in the file that also holds the texts of a start |
| `native/sources/native-app/meeting-start-notices.swift` | Component | line 8: MeetingStartFailureNotice offers the two ways on after a failed start |
| `native/sources/native-app/design-system/molecules/starting-bar.swift` | Component | line 10: TranscriberStartingBar stands where the recording bar comes until sound is recorded |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 1849: settleDeletedLiveMeetings ends the recording status of empty deleted rows |
| `native/sources/native-app/meeting-capture-shutdown.swift` | Shared | line 10: MeetingCaptureShutdown runs both driver stops under one deadline |
| `native/sources/native-app/meeting-session.swift` | Shared | line 2536: repairSystemSegmentsIfNeeded repairs uncovered system speech from the ranges of the recording |
| `native/sources/native-app/system-repair-range-reader.swift` | Shared | line 19: SystemRepairRangeReader reads one range of a finished recording |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-capture-lifecycle-tests.swift` | Automated test | Exercises start, pause and stop on `MeetingCaptureLifecycle` |
| `native/tests/transcriber-tests/meeting-start-source-tests.swift` | Automated test | Starts, stops and starts again with a slow, a refused, a hanging and a failing source |
| `native/tests/transcriber-tests/meeting-start-tests.swift` | Automated test | Checks the open question, the alignment of late system audio, the page texts and what a failed start leaves behind |
| `native/tests/transcriber-tests/meeting-capture-shutdown-tests.swift` | Automated test | Checks that each driver stops independently under `MeetingCaptureShutdown` |
| `native/tests/transcriber-tests/system-repair-range-reader-tests.swift` | Automated test | Checks that a range read gives the same samples as the whole-file read and that a failure falls back |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/start-stop-meeting.md`
- Origin: upstream

Related references:
- [pause-resume-recording.md](pause-resume-recording.md) - Pauses and resumes capture without ending the meeting
- [meeting-microphone.md](meeting-microphone.md) - Records the microphone input for the meeting
