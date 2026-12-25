---
title: "Discard a recording"
description: "Stop and discard ends a live meeting recording and processes nothing, and a meeting still processing after a plain Stop can be discarded before its notes are saved."
trigger_phrases:
  - "discard a recording"
  - "stop and discard"
  - "discard meeting recording"
  - "throw away meeting audio"
  - "discard and stop processing"
  - "delete a meeting draft"
version: 1.1.0.0
---

# Discard a recording

## 1. OVERVIEW

Stop and discard ends a live meeting recording and processes nothing: no final transcript, no summary, no notes export, no meeting hook and no full pass. A meeting still processing after a plain Stop can be discarded too, until its notes are saved.

The row is "Stop and discard…" with Option-Command-period in the Command-K panel of the Meetings list, the context menu of a meeting, and the Command-K panel of a live meeting page. In the native menus the Meeting menu reads "Stop and Discard Recording…" and shows the key, while the status bar menu reads "Stop and discard recording…" and shows none. The notch, the floating pill and the meeting page header button say "Stop and discard…" on hover. The Stop warning offers "Discard recording" as its third button, which discards at once.

On every surface the actions run in one order: go to the meeting, the recording with Stop first, organize, then the destructive rows last. Stop and discard leads the Delete group, a separator and at least two rows below Stop, and it is never an Option alternate of Stop. After a plain Stop, the same slot and key read "Discard and stop processing…" until the meeting is saved.

---

## 2. HOW IT WORKS

`discardMeetingWithConfirmation` opens one sheet built by `discardAlert(for:)` from a `MeetingDiscardSheet`. The live sheet is titled "Stop and discard?" with the meeting name at the head of its message. Only the after-Stop processing sheet is titled "Discard “<meeting>”?". It says nothing is processed and the audio and live transcript are deleted. The buttons are Cancel, which answers Return and Escape, "Stop and process instead", and "Stop and discard" last with Command-Delete. When the meeting holds written notes, a "Keep my written notes as a note-only meeting" box appears, off, so the default deletes the draft. `isPresentingDiscardWarning` keeps two quick presses from stacking sheets, and the discard never runs without a question before it. "Discard recording" in the Stop warning is answered there: no second sheet opens, and written notes are kept as a Note only meeting.

On "Stop and discard", `discardMeetingRecording` cancels a pending start, stops the capture and calls `discard` on the session, which deletes the chunk and temporary audio files without transcribing. It clears the live transcript and the audio warning, discards the screen clips and resolves the row: `keepManualNotesAfterDiscard` keeps the notes as a Note only meeting and `deleteManualNotesDraftAfterDiscard` removes the row. When the row cannot be removed it is marked failed, so it shows in Meetings where Delete meeting can take it. A resumed meeting returns to its completed state through `restoreResumedMeetingIfNeeded`. Detection stays quiet for the rest of the calendar event, two minutes at least, through `resumeAfterDiscard`, so "Record this meeting?" does not return. That event is the meeting's own occurrence, on whichever calendar it is listed, and it counts once it is on or starts within five minutes. After its end the two minutes apply, also when the next meeting of the series is already in the list. The end of the capture and a dictation that follow the discard do not shorten that time. The next recording that captures ends it.

A plain Stop registers a `MeetingStopInFlight` with a `MeetingStopPhase` per meeting. While the phase is processing, the meeting is in `discardableStopMeetingIDs` and its surfaces offer "Discard and stop processing…". `discardProcessingMeetingWithConfirmation` opens the processing sheet with Cancel and "Discard and stop processing". On confirm the phase becomes discard requested and the stop task is cancelled. `MeetingSession.stop` asks `shouldAbandonStop` at four gates: before the retained audio is saved, before diarization, before the title and before the summary, the step that sends meeting content to the backend. The persist gate, `passMeetingStopPersistGate`, runs in the same main-actor turn as the save, so a discard can never fall between the check and the save. A discarded stop records no incident and shows no error. `resolveProcessingMeetingAfterDiscard` deletes the saved recording with its recovery reference and waveform, then the screen clips and the row, and skips the completion notice and the full pass. When the recording cannot be deleted, the app says so and the meeting stays, so Delete meeting can take the file. A resumed meeting then keeps its earlier recording and lists the discarded one beside it. Once the meeting is saved, discard is refused and Delete meeting takes over.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/controller.swift` | Handler | line 11265: discardMeetingWithConfirmation opens the live discard sheet |
| `native/sources/native-app/controller.swift` | Handler | line 11348: discardProcessingMeetingWithConfirmation opens the sheet for a stop still processing |
| `native/sources/native-app/controller.swift` | Handler | line 11396: discardAlert builds the sheet with Cancel on Return and the destructive button last |
| `native/sources/native-app/controller.swift` | Handler | line 11382: passMeetingStopPersistGate throws for a discarded stop in the same turn as the save |
| `native/sources/native-app/controller.swift` | Handler | line 11497: discardMeetingRecording stops the capture and resolves the row |
| `native/sources/native-app/controller.swift` | Handler | line 11768: resolveProcessingMeetingAfterDiscard removes the saved recording, the clips and the row |
| `native/sources/native-app/meeting-discard.swift` | Shared | line 14: MeetingDiscardCopy holds the one name in each casing |
| `native/sources/native-app/meeting-discard.swift` | Shared | line 41: MeetingDiscardSheet holds the titles, buttons and answers |
| `native/sources/native-app/meeting-discard.swift` | Shared | line 116: MeetingStopPhase decides whether a processing stop can still be discarded |
| `native/sources/native-app/meeting-discard.swift` | Shared | line 154: MeetingsMeetingActionLayout orders the Meetings panel sections |
| `native/sources/native-app/meeting-session.swift` | Shared | line 1204: abandonStopIfRequested throws at each gate of a discarded stop |
| `native/sources/native-app/meeting-session.swift` | Shared | line 1225: discard removes the temporary microphone and system audio files |
| `native/sources/native-app/meetings-view.swift` | Handler | line 894: meetingSections lists a meeting's actions in the shared order |
| `native/sources/native-app/meeting-detail-chrome.swift` | Shared | line 254: dangerItems puts Stop and discard first in the meeting page's Delete group |
| `native/sources/native-app/status-bar-controller.swift` | Handler | line 524: StatusBarRecordingRow orders the status menu's recording rows |
| `native/sources/native-app/app-delegate.swift` | Handler | line 293: discardMeeting routes the Meeting menu item to a live or a processing discard |
| `native/sources/native-app/meeting-monitor.swift` | Shared | line 146: resumeAfterDiscard keeps the detection prompt quiet for the rest of the call |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 5179: restoreResumedMeetingIfNeeded restores a resumed meeting from its snapshot |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-discard-tests.swift` | Automated test | Checks the sheet's buttons, keys and answers, the stop phase, the order on every surface and the four session gates |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Checks how the keep notes box maps to discard resolutions |
| `native/tests/transcriber-tests/meetings-list-layout-tests.swift` | Automated test | Checks the Stop warning's buttons, including Discard recording |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/discard-recording.md`
- Origin: fork-changed (stop-and-discard)

Related references:
- [recording-save-policy.md](recording-save-policy.md) - Save the meeting recording
- [resume-meeting.md](resume-meeting.md) - Resume a finished meeting
