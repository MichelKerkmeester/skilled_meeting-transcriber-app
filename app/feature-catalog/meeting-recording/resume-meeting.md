---
title: "Resume a finished meeting"
description: "A completed meeting can be reopened for more recording, and the new transcript is appended to the earlier one on the same meeting."
trigger_phrases:
  - "resume a finished meeting"
  - "resume recording"
  - "continue recording a meeting"
  - "append to a meeting transcript"
version: 1.0.1.0
---

# Resume a finished meeting

## 1. OVERVIEW

A completed meeting can be reopened for more recording, and the new transcript is appended to the earlier one on the same meeting.

A person uses it to add a second part to a meeting that already ended. The recording stays on the same meeting row in the list.

---

## 2. HOW IT WORKS

### Core behavior

A completed meeting lists "Resume recording" (Option-Command-R) in its Command-K panel when no other recording or editing workflow is active. Return never resumes. It copies what the page shows. `canResumeFinishedMeeting` combines `MeetingResumePolicy` and an empty retranscription queue. The policy allows only the completed status, so a meeting that is recording, processing, note only or failed shows no resume control.

`resumeFinishedMeeting` first stores the edits of the page that still wait. It requires a transcription model. It calls `prepareMeetingForResume`, which saves a resume snapshot, deletes the live transcript checkpoints and sets the row back to recording. Skilled Transcriber reuses the existing row and does not create a new meeting.

At stop, `mergedResumeResult` joins the earlier transcript and the new one with `resumeSeparator`, adds the new duration to the stored duration and merges the visual context. `SpeakerResumeLabels.setApart` renumbers the new session's labels before the join, so a new `Speaker 1` takes a number the earlier transcript does not use. A fresh label keeps an earlier label only when its voice print matches that label's stored print, and without voice memory no voices are compared. When `hasNewTranscriptContent` is true, Skilled Transcriber regenerates the summary from the combined transcript and the present AI notes. When nothing new was captured, the earlier notes stay unchanged.

The new summary replaces the AI notes, and **Restore previous notes** brings the earlier ones back until the app quits. When the summary fails, `notesAfterFailedRegeneration` keeps the earlier notes and the status strip on the page says why. The automatic full pass that can follow keeps them for **Restore previous notes** as well. Discarding or losing a resumed recording keeps notes that were written after the click.

The recording of a session holds that session only. A later full pass therefore replaces the text of one session and keeps the others, as [re-transcription](../meetings-library/re-transcription.md) describes. A resumed meeting cannot be split, and the review of older meetings skips it.

### Edge cases

`combinedResumeVisualContext` joins the earlier and the new context and keeps the newest `combinedVisualContextLimit` characters of the joined text. With only one of the two it returns that one uncut. Discarding a resumed recording calls `restoreResumedMeetingIfNeeded`, which returns the meeting to its completed state instead of deleting it.

Each session keeps its own audio. The resume snapshot holds the path of the earlier recording. A session that saves its audio becomes the recording of the meeting and the earlier one moves to `meeting_session_recordings`. A session that saves none leaves the earlier recording in place, and no automatic pass runs over it, because that would write the first part twice. A discarded resume deletes only its own audio. When that file cannot be deleted, the app says so and lists it with the meeting. A failed resume lists its audio beside the earlier recording, and "Delete meeting" removes the files of every session. With more than one recording on disk, the meeting page shows a "Recording part" menu above the player.

A second pass reads one recording, so `SpeakerResumeLabels.replacingSession` puts its text in the place of the session that recording holds. The store writes that place in `meeting_recording_text` when a session is saved, and `recordedSession` reads it for every second pass, repair, split and review. The other sessions keep their text, names and pauses, and the question before "Re-transcribe" says so. A voice that matches a stored print of those sessions keeps its label, and a rejected name does not come back for it.

A part can have a recording and no text, because the live model wrote nothing or because its processing was cut off. The page then says "A resumed part has no text yet" and "Its audio was kept." The "Transcribe this part" button reads that recording and adds its text behind the other sessions. Re-transcribe does the same when the meeting itself names that recording.

A meeting recorded in an earlier version gets the place of its recording when it is resumed. Nothing was written down for a meeting that was already resumed in an earlier version. Its recording is told by the words, and only a clear match is replaced. Without one the new text is added, so a session can stand in the transcript twice, but none is lost. The status strip then says that the app cannot tell which part the recording holds, and the command-line repair prints the same as a warning. An edit that adds or removes a session has the same effect. While the meeting records or processes, its transcript cannot be edited.

An earlier version could also leave one session of text beside the recording of a silent resumed part. The times show it: the duration lacks the pause between the parts, or the file is named after a later stop than the meeting has. Such a meeting is treated the same way.

When a crash interrupts the resumed part and the audio is kept, the next launch keeps that part beside the earlier recording, as a stop does. Each file keeps its own session, and a part without live text gets the "Transcribe this part" button. The button goes when you answer "Don't Keep Audio" for that part. [recording-save-policy.md](recording-save-policy.md) describes it.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-resume-policy.swift` | Shared | line 13: MeetingResumePolicy declares the resume gate and the transcript merge |
| `native/sources/native-app/controller.swift` | Handler | resumeFinishedMeeting reopens the meeting and merges the result |
| `native/sources/native-app/speaker-resume-labels.swift` | Shared | line 24: setApart of `SpeakerResumeLabels` moves the new session's labels past the numbers the earlier transcript uses |
| `native/sources/transcriber-core/transcript-time-base.swift` | Shared | `TranscriptTimeBase.sessions` divides a transcript at each resume |
| `native/sources/transcriber-core/recorded-session.swift` | Shared | `RecordedSession` names the place of a recording's text in the transcript |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | The "Resume" button calls resumeFinishedMeeting |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | prepareMeetingForResume snapshots the row and reopens it for recording |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-resume-policy-tests.swift` | Automated test | Checks the completed-only gate, the separator, the visual context merge and which session a recording holds |
| `native/tests/transcriber-tests/speaker-resume-label-tests.swift` | Automated test | Checks that a second pass over one recording keeps the text, labels and names of the other sessions |
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Checks which recording a resumed meeting names after each ending and which session that recording holds |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Checks the files on disk after a discard, a failure and a delete |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/resume-meeting.md`
- Origin: fork-changed (speaker-identification)

Related references:
- [follow-up-meeting.md](follow-up-meeting.md) - Follow-up meeting
- [discard-recording.md](discard-recording.md) - Discard a recording
- [voice-memory.md](voice-memory.md) - Remember a voice across meetings
