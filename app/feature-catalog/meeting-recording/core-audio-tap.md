---
title: "Core Audio tap capture"
description: "The Core Audio tap backend records the system audio mix from a private aggregate device during a meeting."
trigger_phrases:
  - "core audio tap capture"
  - "core audio tap"
  - "process tap"
  - "system audio recording permission"
version: 1.0.0.0
---

# Core Audio tap capture

## 1. OVERVIEW

The Core Audio tap backend records the system audio mix from a private aggregate device during a meeting.

`MeetingSession` creates this backend when `useCoreAudioTap` is true, which is the default.

---

## 2. HOW IT WORKS

### Capture

`CoreAudioSystemRecorder` creates a global stereo process tap through `start` that excludes Skilled Transcriber's own process. The tap feeds a private aggregate device named "Skilled Transcriber System Audio". The device uses the UID `com.skilled.transcriber.system-audio-tap`. A second attempt uses `com.skilled.transcriber.system-audio-tap-fallback` when the first UID is taken.

`makeAggregateDeviceDescription` sets `kAudioAggregateDeviceTapAutoStartKey` to false, so the recorder starts the device with `AudioDeviceStart` even while the mix is silent. Buffers are mixed to mono. When the tap rate differs from `targetSampleRate` of 16 kHz, `AVAudioConverter` resamples them. Converted samples go to a temporary WAV and to `onPCMSamples`.

### Permissions

`checkSystemAudioPermission` reads the answer macOS stored. A question nobody answered counts as not granted, so setup and Settings ask it before a meeting does. Where macOS does not give that answer, creating and destroying a tap decides. `requestSystemAudioAccess` starts a short tap recording, which brings up the question, and `waitForAnswer` reads the answer every 300 milliseconds. It gives up after 12 seconds, not counting the time the question is open. macOS asks only once, so after a refusal the button opens System Settings instead. The General settings pane shows a "System Audio" permission row while `useCoreAudioTap` is on.

The first meeting under a new app identity can open the macOS question for system audio. The start of the tap hangs while that question is open, and Core Audio gives up on it after 30 seconds, answered or not. The meeting records the microphone meanwhile. When the start ended before the answer, the meeting starts the tap again once the question is gone.

A refusal does not have to come as an error. Public reports describe a refused tap that starts and gives only zeros. `access` therefore reads the answer macOS stored, through `TCCAccessPreflight` of the private TCC framework, and asks for nothing. It returns `unknown` where that call is missing or nobody answered yet.

### Recovery

A default output change does not rebuild the tap. `restartTapForDefaultOutputDeviceChange` records the transition and calls `onRouteChange`. A restart of the audio service or the end of the aggregate device does: `noteCaptureGraphLost` starts a rebuild, and one that comes during a pause waits for Resume. Silence alone never starts a rebuild. A failed rebuild retries after 2 seconds and then 5 seconds under `RebuildRetryPolicy`. When the budget runs out, `captureIsDead` becomes true and `onCaptureFailure` reports the error. The meeting page and the floating transcript then say that the other side of the call is not recorded anymore, until call audio arrives again or the meeting switches to In person. A later loss is told again. Pause and resume tries once more.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/core-audio-system-recorder.swift` | Shared | line 117: CoreAudioSystemRecorder creates the tap and the aggregate device |
| `native/sources/native-app/meeting-session.swift` | Shared | Creates this backend when `useCoreAudioTap` is true |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "System Audio" permission row and requests access |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/core-audio-system-recorder-tests.swift` | Automated test | Checks the stored permission, the wait for an answer, the tap description, the aggregate description and the rebuild retry policy |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/core-audio-tap.md`
- Origin: upstream

Related references:
- [system-audio-capture.md](system-audio-capture.md) - Records system audio with ScreenCaptureKit
- [echo-cancellation.md](echo-cancellation.md) - Removes speaker playback from the microphone input
