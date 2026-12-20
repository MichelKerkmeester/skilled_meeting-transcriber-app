---
title: "Skilled Transcriber Meeting Screen Recording"
description: "How explicit meeting screen recording is started in Skilled Transcriber, what it captures, its limits, and where the clips are stored and deleted."
trigger_phrases:
  - "meeting screen recording"
  - "record meeting screen"
  - "record screen during a meeting"
  - "Skilled Transcriber screen recording"
  - "meeting video clips"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# Skilled Transcriber Meeting Screen Recording

Open this when a question covers recording a meeting's screen, the video limits, or where meeting video clips live and when they are removed.

---

## 1. OVERVIEW

### Purpose

States the explicit screen-recording flow, the encoding limits and the local-only storage contract so a session can explain or check the mode without guessing at its settings.

### When to Use

- Explaining how to start, pause or stop a meeting screen recording.
- Checking what resolution, frame rate, bitrate and audio settings a clip uses.
- Answering where clips live or why a clip was removed.

### Boundaries

- **In scope:** the meeting screen-recording mode, its announcement, its limits, playback and clip deletion.
- **Out of scope:** starting or stopping a live meeting; the operator does that in the app, and the skill never starts this mode.

### Key Sources

- [`screen-video-recorder.swift`](../../app/muesli-native/sources/muesli-native-app/screen-video-recorder.swift): `ScreenVideoRecorder`, the encoder settings and the 2 GB reserve check.
- [`meeting-screen-recording-controller.swift`](../../app/muesli-native/sources/muesli-native-app/meeting-screen-recording-controller.swift): `MeetingScreenRecordingController`, `requestRecording`, the 2560-pixel cap, pause and announcement.
- [`meeting-screen-source-picker.swift`](../../app/muesli-native/sources/muesli-native-app/meeting-screen-source-picker.swift): the source picker sheet and announcement toggle.
- [`meeting-video-store.swift`](../../app/muesli-native/sources/muesli-core/meeting-video-store.swift) and [`database-schema.md`](../../app/database-schema.md): the `meeting_video_clips` table and recovery.

Taken from `app/docs/meeting-screen-recording.md` on 2026-12-04.

---

## 2. STARTING AND ANNOUNCEMENT

Start a meeting, choose **Record Screen…**, select a window or entire display from the preview grid, and confirm. Preview images are transient. System utility windows and the app's own windows are excluded from the window list. The operator starts this mode in the app, and the skill never starts it.

The optional announcement is a bundled AIFF generated locally with macOS Samantha text-to-speech. `NSSound` plays it on the Mac's selected output; it is not injected into the remote meeting. Announcement failure displays a warning and does not stop capture.

---

## 3. LIMITS

| Setting | Value |
| --- | --- |
| Maximum capture width | 2560 pixels (scaled down from the selected source when wider) |
| Frame rate | 15 fps |
| Video codec and bitrate | Hardware HEVC with hardware H.264 fallback, nominal 2 Mbps |
| Audio | 16 kHz mono AAC at 32 kbps from the existing cleaned microphone and system feeds |
| Free disk space reserve | At least 2 GB free disk space before capture starts |

Each uninterrupted interval is a local MP4. Screen pause and stop are independent controls. Pausing the meeting also pauses video; resuming does not override an explicit screen pause. Sleep and lock pause capture for privacy.

---

## 4. STORAGE, PLAYBACK AND DELETION

- **Saving:** Ending the meeting saves video automatically. A screen-recorded meeting skips the redundant prompt for retaining separate audio; an explicit never-retain-audio preference remains respected. Video playback below Notes/Transcript does not require a separate audio file. Clips play individually; transcript-linked seeking is not implemented.
- **Location:** Video files live under the lane's Application Support `meeting-recordings/videos/` directory, beside retained meeting audio. The `meeting_video_clips` child table in `muesli.db` links each clip to `meetings.id` with a foreign key. They are local only.
- **Deletion:** Deleting or explicitly discarding a meeting removes its video; ordinary completion retains it. Clip ownership is journaled before capture starts, and completed videos are journaled before database persistence, so an interrupted clip keeps its meeting association and recovery publishes only playable video. Discarding a resumed session removes only its new clips.
- **Playback audio:** Playback uses host-clock microphone positions retained through AEC with a 3.5-second encoding buffer for delayed AEC output; system samples are timestamped on receipt. Late samples are never shifted forward, and the recorder finalizes the encoded media if the audio input stays blocked rather than retrying indefinitely.

---

## 5. RELATED RESOURCES

- [`meeting-chat-architecture.md`](./meeting-chat-architecture.md): Chat over meetings and its document attachments.
- [`typography.md`](./typography.md): the app's type and layout contract.
- [`cli-capabilities.md`](../cli-capabilities.md): the model and command verdicts this setup applies.
