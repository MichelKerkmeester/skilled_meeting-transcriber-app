---
title: "Save the meeting recording"
description: "The Save meeting recordings setting decides whether the audio of a meeting is dropped, kept without a question or kept after an answer."
trigger_phrases:
  - "save the meeting recording"
  - "save meeting recordings setting"
  - "keep meeting audio"
  - "discard meeting audio"
version: 1.0.0.0
---

# Save the meeting recording

## 1. OVERVIEW

The Save meeting recordings setting decides whether the audio of a meeting is dropped, kept without a question or kept after an answer.

The user meets it in Settings as the "Save meeting recording" menu and at the end of a meeting as the alert "Keep meeting audio?".

---

## 2. HOW IT WORKS

`meetingRecordingSavePolicy` holds the choice and starts as `.never`. The setting offers "Never", "Ask every time" and "Always". The setting decides what is kept, not what is written. In every meeting `setupRetainedRecordingWriterIfNeeded` opens a `MeetingRecordingWriter`, which writes the cleaned microphone audio and the system audio into a WAV file while the meeting runs. With `.always` or `.prompt` that file grows in `meeting-recordings` inside the support folder, with a small recovery reference beside it that names its meeting. With `.never` it is a temporary file, kept because `keepsRecordingForFinalPass` is on, so a final model that is chosen later can still read the audio. In an In person stretch the microphone audio goes to disk as it arrives, because no call audio comes to wait for.

When the session stops, `shouldRetainMeetingRecording` turns the policy and the state of that file into an answer. `.never` keeps nothing: the temporary file is removed after Stop, or after the final pass when one runs. `.always` keeps the file. `.prompt` calls `promptToSaveMeetingRecording`, which shows the alert "Keep meeting audio?" with the buttons "Keep Audio" and "Don't Keep Audio" and returns the first button as a keep. When the meeting has a screen recording, `.prompt` keeps the audio without the alert. The alert says that the notes and the transcript are saved either way. When no window is free for the alert, the recording is kept and a line goes to stderr.

A keep answer reaches `persistTemporaryRecordingAsync`. With the WAV format the file stays where it grew. With M4A that function encodes a copy in the temporary folder, moves it into `meeting-recordings` with its own reference and only then deletes the WAV file. When the copy fails, for example on a full disk, the WAV file is the saved recording. The extension follows `resolvedMeetingRecordingFileFormat`, the value of the "Recording format" setting. The saved path is attached to the meeting. A discard answer removes the file and its reference, unless a final pass still has to read it. That pass keeps the audio in a private temporary folder until it is done.

A recording that the sleep of the Mac stopped is saved first and the alert comes after the wake. "Don't Keep Audio" then goes through `removeRefusedMeetingRecording`. It deletes the saved file and puts the recording of an earlier session back on the row of a resumed meeting. A required final pass that failed or still waits gets a private copy first through `releaseFinalPass`. The pass still looks up its place in the transcript by the saved recording, so its text replaces the live text.

While a pass over the recording runs, or while the meeting records again, `settleMeetingRecordingDecision` holds the refusal and tries every three seconds until the audio is free. Until then the recording stays playable. When a resumed session saved a newer recording by then, only the refused file and its entry in the list of sessions go. When the app quits first, the next launch asks again. The question stays in a small recovery file beside the audio. `recoverRetainedMeetingRecordings` accepts it when the library names that audio for the meeting, or when the meeting still has the start time in that file.

Every live audio file goes through `WavRecordingFile`. A write that fails, most often because the disk is full, ends that file only: the audio written before it stays, the microphones and the live text go on, and the meeting page and the floating transcript show one line about it. `MeetingRecordingDiskSpace` looks at the free space when a meeting starts and once a minute, and the same line warns below 1 GB and goes away at the first look that finds 1.2 GB again. Text that comes from recorded chunks can still miss a part while there is no room.

### After a crash

A crash, a force quit or a power loss leaves the WAV file and its reference. At the next launch `recoverRetainedMeetingRecordings` repairs the header and attaches the file to its meeting. With Always that is all. With any other setting it then asks "Keep meeting audio?", and only "Don't Keep Audio" deletes the file. Never asks too, because the recording began under a setting that may keep it. The answer holds, so no later launch asks again. A recovered file stays WAV whatever the format setting says.

The interrupted part of a resumed meeting stays a file of its own, because a second pass takes a recording for one session. When the live transcript has text of that part, the meeting plays it and lists the earlier recording. Without such text the meeting plays the earlier recording and lists the part. The rate and the channels of the two files do not matter, so an imported recording works too. The end of the resume stores in `meeting_recording_text` which session each file holds.

A step that fails, for example because the disk is full, leaves the file and its reference for the next launch. That holds as well for a recording that could not be saved at Stop. The stop stores which session such a file holds, because the launch that attaches it no longer knows. When the stop itself fails, the live text is saved as after a crash. Without live text the draft of the meeting stays for its audio. A file without any sound is removed, and so is a waiting file whose meeting was deleted, unless another meeting plays it. Quit Anyway during a recording closes the file and leaves the meeting as a crash does, so the next launch handles it the same way. The last seconds before a power loss can be missing. If the recordings folder cannot be written when a meeting starts, the recording grows in the temporary folder instead, and a crash then takes it.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 2193: meetingRecordingSavePolicy stores the choice and defaults to never |
| `native/sources/native-app/settings-definitions.swift` | Handler | line 149: settingsDefinitions declares the "Save meeting recordings" menu |
| `native/sources/native-app/controller.swift` | Handler | line 12656: shouldRetainMeetingRecording maps the policy and the file state to a keep or discard answer |
| `native/sources/native-app/meeting-session.swift` | Handler | line 1948: setupRetainedRecordingWriterIfNeeded opens the temporary track, with never as well when a final pass can still need it |
| `native/sources/native-app/meeting-recording-writer.swift` | Shared | line 291: persistTemporaryRecordingAsync validates the temporary audio and writes the recording file |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-crash-recovery-tests.swift` | Automated test | Leaves half written recordings behind and checks what the next launch attaches, asks, lists, keeps and deletes |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Calls `shouldRetainMeetingRecording` for the `prompt` and `never` policies and sets `meetingRecordingSavePolicy` before a stop |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks the default of `meetingRecordingSavePolicy` and its round trip through the stored config |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/recording-save-policy.md`
- Origin: upstream

Related references:
- [recording-format.md](recording-format.md) - Recording file format
- [discard-recording.md](discard-recording.md) - Discard a recording
