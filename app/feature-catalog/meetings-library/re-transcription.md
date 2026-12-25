---
title: "Re-transcribe a recording"
description: "Re-transcription runs the chosen transcription model over the saved recording again and replaces the transcript and the notes."
trigger_phrases:
  - "re-transcribe a recording"
  - "re-transcribe"
  - "run transcription again"
  - "re-transcribe saved recording"
version: 1.0.0.0
---

# Re-transcribe a recording

## 1. OVERVIEW

Re-transcription runs the chosen transcription model over the saved recording again and replaces the transcript and the notes.

A user meets it from the "Re-transcribe" menu on a finished meeting that holds a saved recording path. The run checks that the file exists when it starts. In this fork a re-transcription gives the dictionary terms to the model as hints and applies the dictionary to the new transcript.

---

## 2. HOW IT WORKS

The "Re-transcribe" menu lists every meeting transcription model, with the one that made the current transcript marked. A model that is not downloaded offers "Download", and Mistral offers "Connect" until a key is set up. Choosing a hosted model says in the dialog that the whole recording is sent to Mistral. Choosing a model opens the dialog "Re-transcribe saved recording?" with a "Re-transcribe" button and a "Cancel" button. When the recording is at least 30 seconds shorter than the meeting, the dialog first names both lengths and says that text from the part without a recording will be lost unless the difference is paused time. A recording that broke off and a resumed meeting both show it. An older meeting whose length still counts its pauses shows it too, although its recording is complete. The menu stays disabled while another summary or edit runs. `canRetranscribeMeeting` allows the run only for a completed or a failed meeting.

The confirmed run moves the meeting to processing and transcribes the recording in bounded windows. Speaker identification follows, then the notes are generated again and the transcript and the notes are saved together. The new labels are matched against the stored voices again before the summary runs, so the notes read the named transcript. A confirmed name follows its voice where it still leads and becomes a suggestion where it only matches loosely. A confirmed person the pass cannot place is listed under "Not matched after re-transcription". In a resumed meeting the recording holds one session, so the new text replaces that session only. `DictationStore.recordedSession` knows which session that is, and a recording without text in the transcript gets a session of its own. In a meeting resumed in an earlier version `MeetingResumePolicy.sessionIndex` replaces the session whose words clearly match and adds the text when none does. `SpeakerResumeLabels.replacingSession` moves the new labels past the numbers the other sessions show, and the text, names and voice samples of those sessions stay. The notes that go are kept for **Restore previous notes** until the app quits. A status strip shows the phase message, a progress bar and the start of the new text. Its "Cancel" button stops the run and marks it cancelled.

In a resumed meeting the run replaces only the text of the session its recording holds. A recording without text in the transcript gets a session of its own. When the app cannot tell which session a recording holds, it adds the text, replaces nothing and says so in the status strip. The other sessions keep their text and names. See [resume-meeting.md](../meeting-recording/resume-meeting.md).

When the app ends during a run, the next launch puts the meeting back to completed with the transcript, the notes and the word count it had. `restoreFinishedMeetings` does this for a row with a transcript and neither a resume snapshot nor live checkpoints, also for a row an earlier version left as failed.

A missing recording, a model that is not downloaded and a transcript without speech each end the run with their own message. A second request while a job runs reports that the app is busy. When the notes cannot be regenerated the new transcript is still saved and the strip carries a warning.

A two-channel recording takes the fork's per-channel pass of `two-channel-recording`. `StereoRecordingFullPass` transcribes channel 0 and channel 1 apart, diarizes the system channel, and also diarizes the microphone channel when "Identify in-room speakers" is on. It merges the sides with `TranscriptReconciler` and `TranscriptFormatter` as the live meeting does, so the microphone lines read "You", or "Local speaker N" when the room held several voices, and the system lines read "Speaker N". A one-channel recording takes the mixed path above. `SpeakerRetranscriptionNaming.prepare` gets one route for each diarized channel, so each side's names are planned against the labels its own transcript shows.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-recording-transcriber.swift` | Shared | line 293: MeetingRecordingTranscriber reads bounded windows and joins their overlapping words |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | The "Re-transcribe" menu, the confirmation dialog and the status strip |
| `native/sources/native-app/controller.swift` | Handler | Runs the job, gates it with `canRetranscribeMeeting` and publishes `MeetingRetranscriptionProgress` |
| `native/sources/native-app/controller.swift` | Handler | line 8222: StereoRecordingFullPass runs when the saved recording has two channels |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 1871: restoreFinishedMeetings puts a finished meeting back after a run that was cut off |
| `native/sources/native-app/stereo-recording-full-pass.swift` | Shared | line 15: StereoRecordingFullPass transcribes each channel apart and merges the sides |
| `native/sources/native-app/transcript-reconciler.swift` | Shared | line 26: TranscriptReconciler keeps the microphone turns and the system segments apart |
| `native/sources/native-app/transcript-formatter.swift` | Shared | line 11: TranscriptFormatter labels the microphone lines "You" or "Local speaker N" and the system lines "Speaker N" |
| `native/sources/native-app/speaker-retranscription-naming.swift` | Handler | line 37: prepare plans one route for each diarized channel |
| `native/sources/native-app/controller.swift` | Handler | line 8385: SpeakerRetranscriptionNaming.prepare re-matches the new speaker labels by voice before the summary |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-recording-transcriber-tests.swift` | Automated test | Checks the window overlap join and the running phases of `MeetingRetranscriptionProgress` |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Checks the failure status, the busy rejection, the cancellation of `retranscribe` and the launch after a run that was cut off |
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Checks which rows go back to completed at launch and that their words are counted right |
| `native/tests/transcriber-tests/stereo-recording-full-pass-tests.swift` | Automated test | Checks the "You" and "Speaker N" labels, the microphone diarization, the warning and the cancellation of the stereo pass |
| `native/tests/transcriber-tests/speaker-retranscription-routes-tests.swift` | Automated test | Checks that one route per diarized channel plans its own labels |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/re-transcription.md`
- Origin: fork-changed (meeting-custom-words)

Related references:
- [../meeting-recording/meeting-model-choice.md](../meeting-recording/meeting-model-choice.md) - The list of models and what each row offers
- [transcript-view.md](transcript-view.md) - Shows the transcript that a re-transcription replaces
- [recording-player.md](recording-player.md) - Plays the saved audio that a re-transcription reads
- [re-transcription-speaker-names.md](re-transcription-speaker-names.md) - Keeps the speaker names across a re-transcription
- [../meeting-recording/recording-format.md](../meeting-recording/recording-format.md) - Saves a two-channel recording that this pass reads
