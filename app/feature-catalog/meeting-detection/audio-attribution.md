---
title: "App audio attribution"
description: "Skilled Transcriber asks CoreAudio which processes are running audio input and maps each one to an app."
trigger_phrases:
  - "app audio attribution"
  - "which app is playing audio"
  - "audio input process"
  - "call audio from an app"
version: 1.0.0.0
---

# App audio attribution

## 1. OVERVIEW

Skilled Transcriber asks CoreAudio which processes are running audio input and maps each one to an app.

A person whose call runs inside a desktop app meets it as the app name on the detected meeting.

---

## 2. HOW IT WORKS

`activeInputProcesses()` on `AudioProcessAttributionCollector` reads the process list from `kAudioHardwarePropertyProcessObjectList` and keeps the objects where `kAudioProcessPropertyIsRunningInput` is true. For each one it reads `kAudioProcessPropertyPID` and `kAudioProcessPropertyBundleID`, and it records the process start time through proc_pidinfo so a pid reused after the original process quit can be told apart from the process that was remembered.

A missing bundle ID is taken from `NSRunningApplication(processIdentifier:)`. A missing app name falls back to the same running application, then to `MeetingCandidateResolver.browserApps` or `MeetingCandidateResolver.dedicatedApps`, then to the bundle ID. `deviceIDsForInput` lists the input devices the process holds.

`refreshTrackedProcesses` rechecks only the objects kept by the previous full pass and drops one whose PID no longer matches, so a later pass does not enumerate every CoreAudio client again, and it carries the remembered start time forward so the liveness probe can compare it against the live process, or fills it in when it could not be read before. `AudioAttributionService` runs the collection on a private queue and wakes the detector when a full pass completes or a tracked pass changed something, so a blocked HAL call does not hold the detector actor.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/audio-process-attribution-collector.swift` | Shared | line 149: AudioProcessAttributionCollector maps audio input processes to apps |
| `native/sources/native-app/meeting-monitor.swift` | Shared | line 1326: AudioAttributionService runs the collection off the detector actor |
| `native/sources/native-app/meeting-candidate-resolver.swift` | Shared | line 327: MeetingCandidateResolver names apps the collector cannot resolve |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-candidate-resolver-tests.swift` | Automated test | Builds audio process activities and resolves candidates from them |
| `native/tests/transcriber-tests/audio-process-attribution-collector-tests.swift` | Automated test | Checks the default host enumeration, the pid scoped enumeration, failed property reads and process identity |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/audio-attribution.md`
- Origin: upstream

Related references:
- [browser-meeting-activity.md](browser-meeting-activity.md) - Reads a meeting URL from a browser tab
- [meeting-detection-signals.md](meeting-detection-signals.md) - Combines the signals into one meeting
