---
title: "Automatic full pass after a meeting"
description: "After a meeting ends with a saved recording, the automatic full pass transcribes the recording again in full and replaces the live transcript, unless you edit it meanwhile."
trigger_phrases:
  - "automatic full pass"
  - "re-transcribe after each meeting"
  - "full pass after a meeting"
  - "transcript replaced after a meeting"
version: 1.0.0.0
---

# Automatic full pass after a meeting

## 1. OVERVIEW

The automatic full pass runs a whole transcription over the saved recording of a meeting that has just ended, without a click on "Re-transcribe". In this fork the pass replaces the live transcript with the full pass a moment after the meeting stops.

A user meets it after Stop, when the meeting shows "Re-transcribing" and then the transcript changes. The setting "Re-transcribe after each meeting" sits under "Recording format" in the Meetings pane of Settings and starts on.

---

## 2. HOW IT WORKS

`autoRetranscribeAfterMeeting` stores the setting in `auto_retranscribe_after_meeting` and starts as true. The setting definition `auto_full_pass` adds the toggle "Re-transcribe the recording after each meeting", and the Settings row reads "Re-transcribe after each meeting" under the recording format row. The row appears only when "Save meeting recording" is not "Never".

After a meeting stops and keeps its recording, `startFinalPass` asks `MeetingFullPassPolicy.shouldStart`. The policy agrees only when the setting is on, the meeting is completed, no keep-or-delete decision is pending and the saved recording path is not empty. The controller also requires `canRetranscribeMeeting`, a selected meeting model that supports meeting transcription and is downloaded. A meeting without these is skipped and one stderr line says so.

A recording that lost a part gets no pass. When the recording file could not take more audio, on a full disk for example, `recordingIsIncomplete` keeps the transcript from the meeting, which went on, and the strip says "The recording is incomplete" with the name of the model that did not run. This holds for a saved recording and for one kept only for the pass, and the strip offers no "Retry".

A meeting whose final model is hosted, or was chosen for that meeting and did not write its text, gets the pass whatever this setting says. When recordings are not saved, its audio is kept only until that pass is done. That also holds when "Don't Keep Audio" is answered later, after a recording that the sleep of the Mac stopped. An answer during the pass is carried out within a few seconds of its end. The pass keeps to the recording it was made for, so in a resumed meeting it never reads the one of an earlier session. A pass that finds the models busy waits and starts once they are free, and a failed one offers "Retry".

The pass calls `retranscribe` with `MeetingFullPassGuard(transcript: meeting.rawTranscript, formattedNotes: meeting.formattedNotes)`. Before it saves, `allowsReplacing` compares the transcript and notes read from the library with the values the meeting held when the pass started, and the write itself carries the same condition. A change on either keeps the user's version and ends the pass. The automatic pass ends without a message then. A pass for a model that was picked for the meeting, and a Retry, show "You edited this meeting before its final transcript was ready, so your version was kept." on the strip. The transcript editor does not open while a re-transcription runs, and a pass for a meeting whose transcript editor is open waits until it closes (`editedTranscriptID`). An editor in a window that was closed does not hold the pass back. Done still leaves the editor then, a draft without a correction takes the new transcript and `TranscriptEdit` keeps Done from writing an older text over it. The notes stay editable during the automatic pass, so the guard covers a note edit, a save that was still pending when the pass began and a write from another process.

The meeting stays completed while the pass runs, so its summary and transcript stay on the page and the strip shows the progress. When the pass is done the open page takes the new text, except what is being typed. A re-transcription that a person starts still shows the processing page. Delete, resume, split and another re-transcription wait for the running pass.

After a resumed recording the pass replaces the text of the new session only, as a manual re-transcription does. When the live model heard nothing in the resumed part, the pass adds its text below the earlier transcript. AI notes a person edited, which a resumed recording can leave in place, are kept for **Restore previous notes** right before the pass replaces them. A summary nobody touched is not offered back. Manual notes are kept as in a manual re-transcription. A pass with a guard sends no second completion notification, because it replaces a transcript that is already visible. The pass still transcribes the recording, identifies the speakers and regenerates the notes before it saves the transcript and the notes together. A two-channel recording takes the per-channel path of `two-channel-recording`, and a one-channel recording takes the mixed path.

`automaticFullPassMeetingIDs` counts the running automatic passes. `releaseAutomaticFullPasses` cancels them, and starting a new meeting calls it before the new recording opens.

A dictation key also takes the models from an automatic pass on this Mac. `makeRoomForDictation` keeps the pass for later and cancels it, and the indicator says "Making room for dictation". The dictation starts once the pass has let go, if the key is still held, and otherwise the indicator says "Ready to record" and the pass waits 20 seconds for the next press. The pass runs again from the start when nothing else needs the models. A hosted pass, a re-transcription that a person started and a meeting that is still being transcribed are not stopped. The indicator says "Dictation waits for the transcript" or "Dictation waits for the recording" then. While a next meeting already records, its pill shows the same words as a notice for 3 seconds and stays the pill of that meeting.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-full-pass-policy.swift` | Shared | line 11: MeetingFullPassGuard stores the transcript and notes the pass may replace |
| `native/sources/native-app/meeting-full-pass-policy.swift` | Shared | line 22: MeetingFullPassPolicy decides when a finished meeting gets a full pass |
| `native/sources/native-app/meeting-full-pass-policy.swift` | Shared | line 23: shouldStart requires the setting, a completed meeting, no pending decision and a saved recording |
| `native/sources/native-app/meeting-model-controller.swift` | Handler | line 347: startFinalPass starts the pass after a stop |
| `native/sources/native-app/controller.swift` | Handler | line 8093: releaseAutomaticFullPasses cancels the running automatic passes |
| `native/sources/native-app/controller.swift` | Handler | line 8119: retranscribe takes the edit guard and runs the full pass |
| `native/sources/native-app/controller.swift` | Handler | line 319: editedDuringPass carries the message the strip shows |
| `native/sources/native-app/controller.swift` | Handler | line 13642: enqueueOrShowMeetingCompletionNotification is skipped for a pass with a guard |
| `native/sources/native-app/models.swift` | Shared | line 2197: autoRetranscribeAfterMeeting stores the setting and defaults to on |
| `native/sources/native-app/settings-definitions.swift` | Handler | line 36: toggle exposes the auto_full_pass setting |
| `native/sources/native-app/settings-view.swift` | Handler | line 3679: settingsCompactRow draws "Re-transcribe after each meeting" under the recording format |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-full-pass-policy-tests.swift` | Automated test | Checks the guard, the policy, the on default and the edit message |
| `native/tests/transcriber-tests/meeting-model-controller-tests.swift` | Automated test | Checks the stored status during a pass, the quiet end after an edit and a dictation that takes the models |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/automatic-full-pass.md`
- Origin: fork-added (automatic-full-pass)

Related references:
- [re-transcription.md](re-transcription.md) - Runs the recording through transcription again
- [transcript-view.md](transcript-view.md) - Shows the transcript that a full pass replaces
- [../meeting-recording/recording-format.md](../meeting-recording/recording-format.md) - Saves the recording that a full pass reads
