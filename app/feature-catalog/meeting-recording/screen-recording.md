---
title: "Screen recording of a meeting"
description: "Skilled Transcriber records the meeting screen into a video file and writes the meeting audio into the same file."
trigger_phrases:
  - "screen recording of a meeting"
  - "record screen"
  - "record meeting screen"
  - "meeting video"
version: 1.0.0.0
---

# Screen recording of a meeting

## 1. OVERVIEW

Skilled Transcriber records the meeting screen into a video file and writes the meeting audio into the same file.

A user chooses "Record screen…" in the meeting view or the status bar menu and confirms a source. The clip is stored with the meeting.

---

## 2. HOW IT WORKS

`startMeetingScreenRecording` connects the meeting audio sink to `ScreenAudioRouter` through `setScreenAudioSink`, so the cleaned microphone and system samples reach `appendAudio` on `ScreenVideoRecorder`. `requestRecording` checks the Screen Recording permission and shows the source picker sheet titled "Record meeting screen".

`start` writes an MP4 with `AVAssetWriter` and captures video only at a `minimumFrameInterval` of 1/15 second. The writer uses HEVC when `hasHardwareEncoder` finds a hardware encoder, otherwise H.264, with `AVVideoAverageBitRateKey` at 2_000_000 and `AVVideoMaxKeyFrameIntervalKey` at 30. `audioOutputSettings` writes AAC at 16 kHz mono and 32 kbps.

`beginClip` refuses to record unless free space is above 2_000_000_000 bytes. `stop` drains the remaining audio and finishes the writer. When the drain stalls, the writer finishes without the audio that is left. On success it returns the clip duration. A pause closes the clip and a resume starts a new one, so a meeting can show several parts. Stopping the meeting stops the screen recording too.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/screen-video-recorder.swift` | Shared | line 15: ScreenVideoRecorder writes the screen video and the meeting audio |
| `native/sources/native-app/meeting-screen-recording-controller.swift` | Handler | line 152: requestRecording runs the permission check and the source picker |
| `native/sources/native-app/controller.swift` | Handler | line 9825: startMeetingScreenRecording connects the meeting audio sink |
| `native/sources/native-app/meeting-media-view.swift` | Handler | line 180: MeetingScreenRecordingRow draws the running recording with Pause and Stop, and MeetingScreenVideoCard plays the clips of a finished meeting |
| `native/sources/native-app/meeting-session.swift` | Shared | line 309: setScreenAudioSink forwards meeting samples to the video recorder |
| `native/sources/transcriber-core/meeting-video-audio.swift` | Shared | line 27: MeetingVideoAudioBuffer mixes microphone and system samples |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-video-audio-tests.swift` | Automated test | Checks the timestamped mix in `MeetingVideoAudioBuffer` |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/screen-recording.md`
- Origin: upstream

Related references:
- [screen-source-picker.md](screen-source-picker.md) - Chooses the window or display to record
- [recording-save-policy.md](recording-save-policy.md) - Decides whether the recording is kept
