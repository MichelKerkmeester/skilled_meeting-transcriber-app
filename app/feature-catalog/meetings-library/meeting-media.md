---
title: "Meeting video playback"
description: "The meeting media area plays the screen recordings captured for a meeting and offers the controls that start, pause or stop a capture."
trigger_phrases:
  - "meeting video playback"
  - "play a screen recording"
  - "meeting media"
  - "record screen for a meeting"
version: 1.0.0.0
---

# Meeting video playback

## 1. OVERVIEW

The meeting media area plays the screen recordings captured for a meeting and offers the controls that start, pause or stop a capture.

A user meets the finished recording under the audio player of the meeting page, or alone when the meeting has no sound. The controls of a running one stand under the recording bar.

---

## 2. HOW IT WORKS

While a screen recording runs for the open meeting, `MeetingScreenRecordingRow` shows "Recording screen" or "Screen paused" with the name of the source, next to "Pause screen" or "Resume screen" and "Stop screen". It also says when a recording is prepared or saved. Without a capture it draws nothing, and "Record screen…" in the Command-K panel starts one. A missing screen permission adds a "Review permissions" button.

`MeetingScreenVideoCard` lists the clips that `MeetingScreenRecordingController` holds for the meeting. It is one row that names the length or the number of parts, and it starts closed. "Show video" opens the player under it and "Hide video" closes it. With more than one clip a "Part" picker lists them as "Part 1 · time" and so on. The chosen clip plays in `MeetingVideoPlayerView`, which hosts an `AVPlayerView` with inline controls. A file that is gone shows "Screen recording unavailable".

On a short page whose audio player is present, a closed screen recording draws as the `MeetingScreenVideoLine` in the head beside the linked meetings (or under them when the head is narrow), not as a card under the player. "Show video" opens the card under the player. "Hide video" returns it to the line. Tall pages and a meeting with only a video keep the card.

The audio player and the video stand under each other, so neither hides the other. Starting one pauses the other.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-media-view.swift` | Handler | line 33: MeetingScreenVideoCard shows the clips of a finished meeting, and `MeetingScreenRecordingRow` the controls of a running one |
| `native/sources/native-app/meeting-screen-recording-controller.swift` | Shared | Holds the captured clips, the capture state and the file URL of a clip |
| `native/sources/transcriber-core/meeting-video-store.swift` | Shared | `MeetingVideoClip` with its `meetingVideo` kind |
| `native/sources/native-app/controller.swift` | Handler | `startMeetingScreenRecording`, `stopMeetingScreenRecording` and `toggleMeetingScreenPause` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-video-store-tests.swift` | Automated test | Saves and reads back a `MeetingVideoClip` of the `meetingVideo` kind |
| `native/tests/transcriber-tests/meeting-page-tests.swift` | Automated test | Finds the video row and Stop screen on the drawn page |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-media.md`
- Origin: upstream

Related references:
- [recording-player.md](recording-player.md) - Plays the saved audio above the video
- [meeting-detail.md](meeting-detail.md) - The meeting detail view that hosts the media area
