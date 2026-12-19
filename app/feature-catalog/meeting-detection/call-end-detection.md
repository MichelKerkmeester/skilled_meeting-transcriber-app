---
title: "Call-end detection for every call source"
description: "Each call source reports its own end signal. A reliable release stops the recording at once with Undo, an unreliable source counts down and has a silence safety net, and the settings store the grace, countdown and per-source class override, with the call-end rows shown when auto-stop is on."
trigger_phrases:
  - "call end detection"
  - "stop recording when a call ends"
  - "slack huddle end detection"
  - "browser meeting end signal"
  - "meeting silence auto stop"
version: 1.0.0.0
---

# Call-end detection for every call source

## 1. OVERVIEW

Each call source reports its own end signal. A reliable release stops the recording at once with Undo, an unreliable source counts down and has a silence safety net, and the settings store the grace, countdown and per-source class override, with the call-end rows shown when auto-stop is on.

The operator's Slack call and closed Google Meet tab cases share one fix: the recorder reads the armed source's own signals, classifies the source from what it actually emits, and applies the stop path its class earns.

---

## 2. HOW IT WORKS

`MeetingEndSignalReader` reads only the armed source: the tracked CoreAudio client refreshed in place through `refreshTrackedProcesses`, the assertion target, the camera attribution from the sensor snapshot, the live browser window room state and the sensor mic line as corroboration. It never walks every CoreAudio process while a recording runs, and an unavailable signal stays `.unknown`, which never ends a call.

`MeetingCallEndPolicy` holds one rule per source class and one decision function. A primary signal needs one observed positive before a release counts, the release must hold past `call_end_grace_seconds`, and the corroborating signal can only confirm an end. The reliable path stops once through `stopMeetingRecording` with no prompt and then shows the post-stop notice with Undo. The corroborated and unreliable paths show the live `MeetingCountdownNoticeState` with Keep recording and Stop now; Keep recording cancels the pending stop and extends the tracker by one countdown period. When `meeting_auto_stop` is off only the existing warning path is offered.

| Source | Default class | Primary end signal | Corroboration | Stop path |
|---|---|---|---|---|
| Slack desktop | Reliable | Tracked input release | Sensor mic line clears | Stop at once with Undo |
| Slack in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window | Stop at once, else countdown |
| Google Meet in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window | Stop at once, else countdown |
| Zoom app | Reliable when tracked, otherwise corroborated | Tracked input release | Assertion clear | Stop at once, else countdown |
| Zoom in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window | Stop at once, else countdown |
| Teams app | Reliable when tracked, otherwise corroborated | Tracked input release | Assertion clear | Stop at once, else countdown |
| Teams in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window | Stop at once, else countdown |
| Webex app | Reliable when tracked, otherwise corroborated | Tracked input release | Assertion clear | Stop at once, else countdown |
| Webex in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window | Stop at once, else countdown |
| FaceTime | Reliable when input is held, otherwise corroborated | Tracked input release | Camera clear | Stop at once, else countdown |
| Other audio devices | Unreliable | Input device idle plus silence | None | Countdown and silence net |

A tracked input release beats a stale assertion or a stale Control Center sensor positive, and the log line names the winning signal and the positive signals it ignored. A source that stops giving its reliable signal falls back to the countdown. The silence safety net runs beside the countdown for unreliable sources only, defaults to 10 minutes, accepts 5 to 30 minutes, needs both streams quiet past the threshold and resets on pause or resume. The old signal-lost notice remains for a source with no end rule at all.

The floating call notices draw through the shared `MuesliCallNotice` in `design-system/organisms/muesli-call-notice.swift`. The countdown notice reads "Recording stops in 10 seconds" over "The call ended. Keep recording to continue." with Stop now and Keep recording, carries the 3 point timed strip and has no close control. In the final three seconds the title reads "1 second" singular and the title and strip take the warningText role. The signal-lost advisory reads "Meeting signal lost" over "Recording continues even if this notice closes." with Stop recording on its own row and a close control, and it never shares the countdown strip. The post-stop Undo notice reads "Meeting stopped" over "Undo resumes this meeting." and shows the remaining time beside Undo, updated once per second, returning focus to the control that had it when the notice retires. The transcript-inactivity notice keeps its question title with the Stop recording action and the scheduled-end notice also reads Stop recording.

The settings are `call_end_grace_seconds` (default 3), `call_end_countdown_seconds` (default 10), `call_end_class_override` (empty by default, `source=class` entries, set through config or the CLI and kept out of the Settings page), `call_end_merge_floor_seconds` (default 10), `call_end_split_threshold_seconds` (default 60) and `call_end_silence_threshold_seconds` (default 600). The Settings page shows the call-end rows only when `meeting_auto_stop` is on, puts the countdown and silence safety net first, and folds the rest under **Advanced call-end timing**. `MeetingSignalProbe` and `muesli-cli meetings signals` print the assertions, mic clients, camera attribution, room state and default output state with no meeting title, URL text or file path, and the detection log writes a `call_signal mic=<bucket> system=<bucket>` line every two seconds while recording.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meeting-end-signals.swift` | Shared | line 12: MeetingEndSignals holds one observation of the armed source signals |
| `muesli-native/sources/muesli-native-app/meeting-end-signals.swift` | Shared | line 47: MeetingEndSignalReader reads retained processes, assertion, camera and room state |
| `muesli-native/sources/muesli-native-app/meeting-call-end-policy.swift` | Shared | line 9: MeetingEndSourceClass names reliable, corroborated and unreliable |
| `muesli-native/sources/muesli-native-app/meeting-call-end-policy.swift` | Shared | line 64: MeetingEndRule names the primary and corroborating signal for one source |
| `muesli-native/sources/muesli-native-app/meeting-call-end-policy.swift` | Shared | line 117: MeetingCallEndPolicy builds the rule and decides the end |
| `muesli-native/sources/muesli-native-app/meeting-call-boundary-policy.swift` | Shared | line 12: MeetingCallBoundaryPolicy decides merge, new meeting or too short to know |
| `muesli-native/sources/muesli-native-app/meeting-silence-scanner.swift` | Shared | line 144: MeetingSilenceAutoStopTracker schedules one stop after both streams stay quiet |
| `muesli-native/sources/muesli-native-app/meeting-signal-probe.swift` | Shared | line 36: MeetingSignalProbe prints the signal groups without meeting content |
| `muesli-native/sources/muesli-native-app/meeting-signal-probe.swift` | Shared | line 183: MeetingCallSignalLogState emits the call_signal line once per two seconds |
| `muesli-native/sources/muesli-native-app/meeting-monitor.swift` | Shared | `MeetingDetectionService` runs the end reader in source liveness and logs call_signal |
| `muesli-native/sources/muesli-native-app/meeting-signal-refresh-policy.swift` | Shared | `MeetingMonitoringMode.allowsTrackedAudioRefresh` allows tracked rechecks in source liveness only |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `handleCallEndDecision` routes reliable stops and countdown stops to stopMeetingRecording |
| `muesli-native/sources/muesli-native-app/meeting-notification-controller.swift` | Handler | line 13: MeetingNotificationController shows the countdown, Keep recording, Stop now and post-stop Undo through MuesliCallNotice |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-call-notice.swift` | Component | line 157: MuesliCallNotice draws the raised countdown, Undo and advisory notice cards. line 45: MuesliCallNoticeLogic holds the approved copy and strip rules |
| `muesli-native/sources/muesli-native-app/meeting-notification-controller.swift` | Handler | line 38: MeetingCountdownNoticeState holds the live count and cancellation state |
| `muesli-native/sources/muesli-cli/muesli-cli.swift` | Script | line 582: MeetingsSignalsCommand exposes meetings signals |
| `muesli-native/sources/muesli-cli/meetings-end-command.swift` | Script | `MeetingsSignalsRunner` samples one source and groups the signal rows |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-call-end-policy-tests.swift` | Automated test | Exercises the eleven source rows, the reliable and countdown classes, stale positives, tracked rechecks and room URL loss |
| `muesli-native/tests/muesli-tests/meeting-silence-auto-stop-tests.swift` | Automated test | Exercises the silence net threshold, pause, resume and Keep recording |
| `muesli-native/tests/muesli-tests/meeting-signal-probe-tests.swift` | Automated test | Checks the probe groups, no private content and the call_signal cadence |
| `muesli-native/tests/muesli-tests/meeting-notification-controller-tests.swift` | Automated test | Checks the live countdown, Keep recording, Stop now and the post-stop Undo order |
| `muesli-native/tests/muesli-tests/meeting-auto-stop-policy-tests.swift` | Automated test | Checks the rewritten Slack huddle boundary, the setting-off warning path and the probe bypass |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/call-end-detection.md`
- Origin: fork-added (call-end-detection)

Related references:
- [auto-stop-meeting.md](auto-stop-meeting.md) - Stops the recording when a meeting ends
- [auto-record-detected.md](auto-record-detected.md) - Starts recording for a detected meeting without the prompt
- [../meetings-library/split-recording.md](../meetings-library/split-recording.md) - Splits one stored long recording into separate meetings
