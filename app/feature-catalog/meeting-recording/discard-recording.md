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

The row is "Stop and discard…" with Option-Command-period in the Command-K panel of the Meetings list, the context menu of a meeting, and the Command-K panel of a live meeting page. In the native menus it reads "Stop and Discard Recording…": the Meeting menu shows the key, the status bar menu shows none. The notch, the floating pill and the meeting page header button say "Stop and discard…" on hover. The Stop warning offers "Discard instead…" as its third button.

On every surface the actions run in one order: go to the meeting, the recording with Stop first, organize, then the destructive rows last. Stop and discard leads the Delete group, a separator and at least two rows below Stop, and it is never an Option alternate of Stop. After a plain Stop, the same slot and key read "Discard and stop processing…" until the meeting is saved.

---

## 2. HOW IT WORKS

`discardMeetingWithConfirmation` opens one sheet built by `discardAlert(for:)` from a `MeetingDiscardSheet`. It is titled "Stop and discard “<meeting>”?" and says nothing is processed and the audio and live transcript are deleted. The buttons are Cancel, which answers Return and Escape, "Stop and process instead", and "Stop and discard" last with Command-Delete. When the meeting holds written notes, a "Keep my written notes as a note-only meeting" box appears, off, so the default deletes the draft. `isPresentingDiscardWarning` keeps two quick presses from stacking sheets, and the discard never runs without its sheet.

On "Stop and discard", `discardMeetingRecording` cancels a pending start, stops the capture and calls `discard` on the session, which deletes the chunk and temporary audio files without transcribing. It clears the live transcript and the audio warning, discards the screen clips and resolves the row: `keepManualNotesAfterDiscard` keeps the notes as a Note only meeting and `deleteManualNotesDraftAfterDiscard` removes the row. When the row cannot be removed it is marked failed, so it shows in Meetings where Delete meeting can take it. A resumed meeting returns to its completed state through `restoreResumedMeetingIfNeeded`. Detection stays quiet for the rest of the calendar event, two minutes at least, through `resumeAfterDiscard`, so "Record this meeting?" does not return.

A plain Stop registers a `MeetingStopInFlight` with a `MeetingStopPhase` per meeting. While the phase is processing, the meeting is in `discardableStopMeetingIDs` and its surfaces offer "Discard and stop processing…". `discardProcessingMeetingWithConfirmation` opens the processing sheet with Cancel and "Discard and stop processing". On confirm the phase becomes discard requested and the stop task is cancelled. `MeetingSession.stop` asks `shouldAbandonStop` at four gates: before the retained audio is saved, before diarization, before the title and before the summary, the step that sends meeting content to the backend. The persist gate, `passMeetingStopPersistGate`, runs in the same main-actor turn as the save, so a discard can never fall between the check and the save. A discarded stop records no incident and shows no error. `resolveProcessingMeetingAfterDiscard` deletes the saved recording with its recovery reference and waveform, then the screen clips and the row, and skips the completion notice and the full pass. Once the meeting is saved, discard is refused and Delete meeting takes over.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 10133: discardMeetingWithConfirmation opens the live discard sheet |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 10167: discardProcessingMeetingWithConfirmation opens the sheet for a stop still processing |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 10215: discardAlert builds the sheet with Cancel on Return and the destructive button last |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 10201: passMeetingStopPersistGate throws for a discarded stop in the same turn as the save |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 10316: discardMeetingRecording stops the capture and resolves the row |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 10507: resolveProcessingMeetingAfterDiscard removes the saved recording, the clips and the row |
| `muesli-native/sources/muesli-native-app/meeting-discard.swift` | Shared | line 14: MeetingDiscardCopy holds the one name in each casing |
| `muesli-native/sources/muesli-native-app/meeting-discard.swift` | Shared | line 28: MeetingDiscardSheet holds the titles, buttons and answers |
| `muesli-native/sources/muesli-native-app/meeting-discard.swift` | Shared | line 99: MeetingStopPhase decides whether a processing stop can still be discarded |
| `muesli-native/sources/muesli-native-app/meeting-discard.swift` | Shared | line 137: MeetingsMeetingActionLayout orders the Meetings panel sections |
| `muesli-native/sources/muesli-native-app/meeting-session.swift` | Shared | line 854: abandonStopIfRequested throws at each gate of a discarded stop |
| `muesli-native/sources/muesli-native-app/meeting-session.swift` | Shared | line 867: discard removes the temporary microphone and system audio files |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1342: meetingSections lists a meeting's actions in the shared order |
| `muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift` | Shared | line 234: dangerItems puts Stop and discard first in the meeting page's Delete group |
| `muesli-native/sources/muesli-native-app/status-bar-controller.swift` | Handler | line 613: StatusBarRecordingRow orders the status menu's recording rows |
| `muesli-native/sources/muesli-native-app/app-delegate.swift` | Handler | line 246: discardMeeting routes the Meeting menu item to a live or a processing discard |
| `muesli-native/sources/muesli-native-app/meeting-monitor.swift` | Shared | line 125: resumeAfterDiscard keeps the detection prompt quiet for the rest of the call |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 4464: restoreResumedMeetingIfNeeded restores a resumed meeting from its snapshot |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-discard-tests.swift` | Automated test | Checks the sheet's buttons, keys and answers, the stop phase, the order on every surface and the four session gates |
| `muesli-native/tests/muesli-tests/meetings-navigation-tests.swift` | Automated test | Checks how the keep notes box maps to discard resolutions |
| `muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift` | Automated test | Checks the Stop warning's buttons, including Discard instead |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/discard-recording.md`
- Origin: fork-changed (stop-and-discard)

Related references:
- [recording-save-policy.md](recording-save-policy.md) - Save the meeting recording
- [resume-meeting.md](resume-meeting.md) - Resume a finished meeting
