---
title: "Stop recording when a meeting ends"
description: "The app stops a meeting recording on certain end evidence. A reliable release stops at once with Undo. A corroborated source counts down and an unreliable source counts down with the silence safety net. A likely end shows a quiet notice with Stop recording while recording continues."
trigger_phrases:
  - "stop recording when a meeting ends"
  - "meeting auto stop"
  - "meeting_auto_stop_enabled"
  - "stop recording when the call ends"
version: 1.0.0.0
---

# Stop recording when a meeting ends

## 1. OVERVIEW

The app stops a meeting recording only when the call end evidence is certain. A reliable release stops at once with Undo. A corroborated source counts down with Keep recording. An unreliable source counts down with Keep recording and the silence safety net, which backs unreliable sources only. When the evidence is only likely the app shows the quiet notice "The call seems to have ended" with Stop recording and keeps recording, and that notice comes back after a new sign. The setting is on by default for a person who never chose, while a stored false is left as stored.

The toggle sits in the "Recording" section of the Meetings settings under "Stop recording when a meeting ends". The row explains: "On by default. Stops recording when a call ends with confidence. A certain end stops at once with Undo or counts down first, and an unconfirmed end shows a quiet notice with Stop recording while the recording continues. The silence safety net stops a recording that stays quiet. With this off, a call end shows the notice and the recording continues."

---

## 2. HOW IT WORKS

With the toggle on, `setMeetingAutoStopEnabled` stores `meetingAutoStopEnabled` and calls `syncMeetingAssertionAutoStop`. Turning the setting on judges a waiting end again and turning it off cancels a running countdown and closes its notice at once. The recording arms `MeetingAutoStopSource` from its candidate or room, and the source-liveness pass reads only that source through `MeetingEndSignalReader`: the tracked CoreAudio client refreshed in place, the assertion target, the camera attribution, the live browser window room state and the sensor mic line as corroboration. The full CoreAudio enumeration stays discovery-only except for a background seed scan when source liveness has no client of the source in the tracked list, as when a recording starts by hand from a calendar candidate. That seed keeps only clients of the source bundle, retries after an in-flight observation when it was skipped, logs the source and counts without naming other apps, and does not hold the detector actor while it runs. A `call_end_client_tracking` diagnostic line records the source, source bundle, tracked count and match count when no tracked client matches the source, with no room, title or other app names. The browser room probe reads every tab when the browser offers its tab strip. A room that cannot be proven gone because a tab is unreadable or the tab strip is unavailable stays unknown, never gone. `syncMeetingAssertionAutoStop` never starts the assertion-only observer for a browser source, because a browser assertion is process-wide and cannot stop a browser call on its own.

`MeetingCallEndPolicy` maps the observed source to one of the eleven source rows and a class of reliable, corroborated or unreliable. Slack desktop, Zoom, Teams, Webex and FaceTime with a tracked client are reliable. A browser call is reliable when its mic client was tracked and unreliable otherwise. FaceTime with only camera state is corroborated. A source with no process or assertion is unreliable. A source that stops giving its reliable signal falls back to the countdown, and `call_end_class_override` can force one source to a class. A corroborating signal named by a rule is checked for every class and is logged only when it was checked and held. For a reliable rule a readable corroborating signal that still says the call is active holds the stop back, and a corroborating signal that is inside its grace or unreadable also holds the stop for one grace period. If the second signal stays unreadable past that grace the result is the quiet notice instead of waiting without word or stopping on the primary alone. The reliable browser rule checks the room when it can be read, so a mute or device change does not end a call while the room is present. A browser call without a tracked client ends only when the assertion is clear and the room is gone, each seen active first and each held past the grace. An unreadable room gives the notice from the assertion alone, never an end or a countdown. Slack desktop has no second signal and still stops on its tracked input release. Camera off alone or a cleared assertion alone never stops anything and gives the notice, while the silence net still backs unreliable sources. For a tracked browser call the closed WebRTC connection also counts: the microphone let go and the connection gone, both past the grace, start the countdown even while the page keeps the address of the call or the tabs cannot be read, and an open connection reads as a mute and keeps the call alive.

Every automatic stop, the reliable stop and the countdown finish, goes through `stopMeetingRecording` and then offers the same "Meeting stopped" notice with Undo, so no audio or notes are lost and every stop can be undone. A click on Undo records again at once: a meeting that is already finished reopens, and one that is still processing gets a linked follow-up meeting in the same folder, so the rest of the call lands in a second meeting. When the audio device does not close within 10 seconds the app says that nothing is recording. A certain corroborated or unreliable end shows the countdown notice "Recording stops in 10 seconds" with a live count, Keep recording and Stop now. Keep recording cancels the pending stop, keeps the same evidence quiet and lets a new kind of evidence or a fresh silence run report once again. Stop now stops at once. A running countdown cancels itself and its notice goes when the call is seen alive again, so a short false end stops nothing. An uncertain end shows the quiet notice "The call seems to have ended" over "Recording is still running." with Stop recording, comes once per kind of evidence and again after a new sign, steals no focus, and leaves by itself or when the recording ends while the recording continues. With the toggle off the same quiet notice is shown for a call end and the recording continues. Manual recordings keep transcript inactivity.

| Source | Class | End signal | Stop path |
|---|---|---|---|
| Slack desktop | Reliable when tracked, otherwise unreliable | Tracked input release, else silence | Stop at once when tracked, else countdown and silence net |
| Slack in a browser | Reliable when tracked, otherwise unreliable | Mic client release with room check, else assertion clear and room gone | Stop at once, else countdown, single signal notice |
| Google Meet in a browser | Reliable when tracked, otherwise unreliable | Mic client release with room check, else assertion clear and room gone | Stop at once, else countdown, single signal notice |
| Zoom app | Reliable when tracked, otherwise corroborated | Input release with assertion check when readable | Stop at once, assertion clear alone notice |
| Zoom in a browser | Reliable when tracked, otherwise unreliable | Mic client release with room check, else assertion clear and room gone | Stop at once, else countdown, single signal notice |
| Teams app | Reliable when tracked, otherwise corroborated | Input release with assertion check when readable | Stop at once, assertion clear alone notice |
| Teams in a browser | Reliable when tracked, otherwise unreliable | Mic client release with room check, else assertion clear and room gone | Stop at once, else countdown, single signal notice |
| Webex app | Reliable when tracked, otherwise corroborated | Input release with assertion check when readable | Stop at once, assertion clear alone notice |
| Webex in a browser | Reliable when tracked, otherwise unreliable | Mic client release with room check, else assertion clear and room gone | Stop at once, else countdown, single signal notice |
| FaceTime | Reliable when input held, otherwise corroborated | Input release with camera check when readable | Stop at once, else countdown, camera clear alone notice |
| Other audio devices | Unreliable | Input device idle plus silence | Countdown and silence net |

The silence safety net needs both streams quiet past `call_end_silence_threshold_seconds` (10 minutes by default, 5 to 30 minutes), applies to unreliable sources only, resets while paused or on resume, and never shares a policy object with `MeetingSystemAudioWatchdog`. After Keep recording the net starts a fresh quiet run and reports once again. The "Meeting signal lost" advisory reads "Recording continues even if this notice closes." with its Stop recording button, stays for a source with no end rule at all and is no longer the only end path. `MeetingAutoStopFacts` keeps the 15 second online grace, 8 minute offline grace and 60 second reconnect grace for an assertion-only source. A tracked input release bypasses the connectivity probe.

Known limit: a second call that starts inside one recording is not monitored for its own end when the boundary decision merges it into the current meeting. The reader stays armed to the first call, so the merged call ends only with a manual stop or when the first call's own end evidence arrives.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-auto-stop-policy.swift` | Shared | line 176: MeetingAutoStopPolicy matches a candidate to the recorded source |
| `native/sources/native-app/meeting-auto-stop-policy.swift` | Shared | `MeetingAutoStopSource` builds the assertion target and the native source identity |
| `native/sources/native-app/meeting-call-end-policy.swift` | Shared | `MeetingCallEndPolicy` classifies the source and decides the end action |
| `native/sources/native-app/meeting-end-signals.swift` | Shared | `MeetingEndSignalReader` reads the armed source signals only |
| `native/sources/native-app/meeting-assertion-auto-stop.swift` | Shared | `MeetingAutoStopObserver` polls the call assertion and `MeetingAutoStopFacts` applies the grace periods |
| `native/sources/native-app/meeting-silence-scanner.swift` | Shared | `MeetingSilenceAutoStopTracker` is the silence safety net for unreliable sources |
| `native/sources/native-app/meeting-monitor.swift` | Shared | `MeetingDetectionService` runs the source-liveness pass in `applyMonitoringMode` and emits the `call_end_client_tracking` diagnostic line. `AudioAttributionService.requestTrackedSeedIfNeeded` runs the background seed scan |
| `native/sources/native-app/controller.swift` | Handler | `handleCallEndDecision` and `syncMeetingAssertionAutoStop` wire the end paths to the recording |
| `native/sources/native-app/settings-definitions.swift` | Handler | Defines the `meeting_auto_stop` toggle and the call-end settings rows |
| `native/sources/native-app/settings-section-list.swift` | Handler | Shows the rows in the "Recording" section |
| `native/sources/native-app/meeting-notification-controller.swift` | Handler | Draws the countdown, Keep recording, Stop now and the post-stop Undo notice |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-auto-stop-policy-tests.swift` | Automated test | Exercises the observer, assertion patterns, room matching, policy decisions and the Slack huddle boundary |
| `native/tests/transcriber-tests/meeting-call-end-policy-tests.swift` | Automated test | Covers all eleven sources, the reliable and countdown paths, stale positives and tracked rechecks |
| `native/tests/transcriber-tests/meeting-silence-auto-stop-tests.swift` | Automated test | Covers the silence net threshold, pause, resume and Keep recording |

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
