---
title: "Stop recording when a meeting ends"
description: "The app stops a meeting recording from each call source's own end signal: a reliable release stops at once with Undo, an unreliable source counts down and has a silence safety net."
trigger_phrases:
  - "stop recording when a meeting ends"
  - "meeting auto stop"
  - "meeting_auto_stop_enabled"
  - "stop recording when the call ends"
version: 1.0.0.0
---

# Stop recording when a meeting ends

## 1. OVERVIEW

The app stops a meeting recording from each call source's own end signal: a reliable release stops at once with Undo, an unreliable source counts down and has a silence safety net.

A person turns this on in the "Recording" section of the Meetings settings under "Stop recording when a meeting ends". The row explains: "A reliable end signal stops at once with Undo. A corroborated or unreliable source counts down 10 seconds with Keep recording and Stop now, and the silence net stops after 10 quiet minutes."

---

## 2. HOW IT WORKS

With the toggle on, `setMeetingAutoStopEnabled` stores `meetingAutoStopEnabled` and calls `syncMeetingAssertionAutoStop`. The recording arms `MeetingAutoStopSource` from its candidate or room, and the source-liveness pass reads only that source through `MeetingEndSignalReader`: the tracked CoreAudio client refreshed in place, the assertion target, the camera attribution, the live browser window room state and the sensor mic line as corroboration. The full CoreAudio enumeration stays discovery-only.

`MeetingCallEndPolicy` maps the observed source to one of the eleven source rows and a class of reliable, corroborated or unreliable. Slack desktop, Zoom, Teams, Webex and FaceTime with a tracked client are reliable; a browser call is reliable when its mic client was tracked and unreliable otherwise; FaceTime with only camera state is corroborated; a source with no process or assertion is unreliable. A source that stops giving its reliable signal falls back to the countdown, and `call_end_class_override` can force one source to a class.

The reliable path stops once through `stopMeetingRecording` with no prompt and then shows the "Meeting stopped" notice with Undo, so the stop never waits for the notice. The corroborated and unreliable paths show the countdown notice "Call ended. Stopping in 10 s." with a live count, Keep recording and Stop now. Keep recording cancels the pending stop and extends the tracker by one countdown period; Stop now stops at once. With the toggle off only the existing warning path runs and the recording continues. Manual recordings keep transcript inactivity.

| Source | Class | End signal | Stop path |
|---|---|---|---|
| Slack desktop | Reliable | Tracked input release, mic line clears | Stop at once with Undo |
| Slack in a browser | Reliable when tracked, otherwise unreliable | Mic client release, room URL leaves | Stop at once, else countdown |
| Google Meet in a browser | Reliable when tracked, otherwise unreliable | Mic client release, assertion clear, URL leaves | Stop at once, else countdown |
| Zoom app | Reliable | Input release plus assertion clear | Stop at once |
| Zoom in a browser | Reliable when tracked, otherwise unreliable | Mic client release, room URL leaves | Stop at once, else countdown |
| Teams app | Reliable | Input release plus assertion clear | Stop at once |
| Teams in a browser | Reliable when tracked, otherwise unreliable | Mic client release, room URL leaves | Stop at once, else countdown |
| Webex app | Reliable | Input release plus assertion clear | Stop at once |
| Webex in a browser | Reliable when tracked, otherwise unreliable | Mic client release, room URL leaves | Stop at once, else countdown |
| FaceTime | Reliable when input held, otherwise corroborated | Input release, camera clear | Stop at once, else countdown |
| Other audio devices | Unreliable | Input device idle plus silence | Countdown and silence net |

The silence safety net needs both streams quiet past `call_end_silence_threshold_seconds` (10 minutes by default, 5 to 30 minutes), applies to unreliable sources only, resets while paused or on resume, and never shares a policy object with `MeetingSystemAudioWatchdog`. The old "Meeting signal lost" notice with "Recording continues. Stop if the meeting ended." stays for a source with no end rule at all and is no longer the only end path. `MeetingAutoStopFacts` keeps the 15 second online grace, 8 minute offline grace and 60 second reconnect grace for an assertion-only source; a tracked input release bypasses the connectivity probe.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meeting-auto-stop-policy.swift` | Shared | line 176: MeetingAutoStopPolicy matches a candidate to the recorded source |
| `muesli-native/sources/muesli-native-app/meeting-auto-stop-policy.swift` | Shared | `MeetingAutoStopSource` builds the assertion target and the native source identity |
| `muesli-native/sources/muesli-native-app/meeting-call-end-policy.swift` | Shared | `MeetingCallEndPolicy` classifies the source and decides the end action |
| `muesli-native/sources/muesli-native-app/meeting-end-signals.swift` | Shared | `MeetingEndSignalReader` reads the armed source signals only |
| `muesli-native/sources/muesli-native-app/meeting-assertion-auto-stop.swift` | Shared | `MeetingAutoStopObserver` polls the call assertion and `MeetingAutoStopFacts` applies the grace periods |
| `muesli-native/sources/muesli-native-app/meeting-silence-scanner.swift` | Shared | `MeetingSilenceAutoStopTracker` is the silence safety net for unreliable sources |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `handleCallEndDecision` and `syncMeetingAssertionAutoStop` wire the end paths to the recording |
| `muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | Handler | Defines the `meeting_auto_stop` toggle and the call-end settings rows |
| `muesli-native/sources/muesli-native-app/settings-section-list.swift` | Handler | Shows the rows in the "Recording" section |
| `muesli-native/sources/muesli-native-app/meeting-notification-controller.swift` | Handler | Draws the countdown, Keep recording, Stop now and the post-stop Undo notice |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-auto-stop-policy-tests.swift` | Automated test | Exercises the observer, assertion patterns, room matching, policy decisions and the Slack huddle boundary |
| `muesli-native/tests/muesli-tests/meeting-call-end-policy-tests.swift` | Automated test | Covers all eleven sources, the reliable and countdown paths, stale positives and tracked rechecks |
| `muesli-native/tests/muesli-tests/meeting-silence-auto-stop-tests.swift` | Automated test | Covers the silence net threshold, pause, resume and Keep recording |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/auto-stop-meeting.md`
- Origin: fork-changed (call-end-detection)

Related references:
- [call-end-detection.md](call-end-detection.md) - The per-source end signals and classes
- [auto-record-detected.md](auto-record-detected.md) - Starts recording for a detected meeting without the prompt
- [meeting-detection-signals.md](meeting-detection-signals.md) - Detects the meeting activity that arms the stop check
