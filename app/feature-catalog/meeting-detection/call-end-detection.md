---
title: "Call-end detection"
description: "Each call source reports its own end signal. A certain end stops the recording at once with Undo or counts down with a silence safety net, an uncertain end shows the quiet call-ended notice with Stop recording while recording continues, and the settings store the grace, countdown and per-source class override, with the call-end rows shown when auto-stop is on."
trigger_phrases:
  - "call end detection"
  - "stop recording when a call ends"
  - "slack huddle end detection"
  - "browser meeting end signal"
  - "meeting silence auto stop"
version: 1.0.0.0
---

# Call-end detection

## 1. OVERVIEW

Each call source reports its own end signal. A certain end stops the recording at once with Undo or counts down with a silence safety net, an uncertain end shows the quiet call-ended notice with Stop recording and keeps recording, and the settings store the grace, countdown and per-source class override, with the call-end rows shown when auto-stop is on.

The operator's Slack call and closed Google Meet tab cases share one fix: the recorder reads the armed source's own signals, classifies the source from what it actually emits, and applies the stop path its class earns.

---

## 2. HOW IT WORKS

`MeetingEndSignalReader` reads only the armed source: the tracked CoreAudio client refreshed in place through `refreshTrackedProcesses`, the assertion target, the camera attribution from the sensor snapshot, the live browser window room state and the sensor mic line as corroboration. The reader itself never walks every CoreAudio process while a recording runs, and an unavailable signal stays `.unknown`, which never ends a call. The tracked list the reader consumes comes from `AudioAttributionService`. When source liveness begins without a tracked client of the source, as when a recording starts by hand from a calendar candidate before discovery has retained a client, the service starts one background discovery seed that keeps only clients of the source bundle and retries after an in-flight observation when it was skipped, without holding the detector actor. A diagnostic `call_end_client_tracking` log line records the source, source bundle, tracked count and match count when no tracked client matches the source, with no room, title or other app names. The browser room probe reads the tab strip of every window when the browser offers it. A meeting tab behind another tab therefore keeps the room present, and a room with an unreadable tab or no available tab strip reads unknown, never gone. The reader remembers each source client it observed running input, so a client whose process quits reads as a release with the tracked client still available instead of an unavailable signal, even after the attribution service prunes the vanished object out of its tracked list, and a release timer already running survives that pruning. A live process that merely loses its CoreAudio object reads `.unknown`, so a transient refresh miss never arms the release end, and the attribution service keeps such a client remembered by process identity and re-acquires its recreated CoreAudio object through a throttled pid-scoped enumeration that runs only inside a bounded recovery window and independently of the mic evidence, so a device switch mid-call or a call end with the app still open does not blind liveness tracking for the rest of the recording. A recording keeps the start prompt suppressed for its whole length, and that suppression holds back only the full discovery scan, so the tracked refresh and the re-acquisition keep running until the recording stops. Liveness and re-acquisition key on the process start time read through proc_pidinfo, so a pid that was reused after the original process quit reads as gone instead of alive, and a re-acquired activity is merged only when its bundle and start time match the remembered entry. A pid that no live process holds, or that another user's process took over, also reads as gone. When a start time cannot be read, a different app behind the pid reads as gone, and a client remembered without a start time is merged again only when the found process already ran at the moment the client was lost. A tracked refresh that cannot read the input flag drops the entry instead of reading it as released, so a failed property read reads unknown through the reader's process liveness probe rather than a false release. A client never observed running input still reads `.unknown`, which never ends a call.

`MeetingCallEndPolicy` holds one rule per source class and one decision function. A primary signal needs one observed positive before a release counts and the release must hold past `call_end_grace_seconds`. A corroborating signal named by a rule is checked for every class and the log line names it only when it was checked and held past the same grace. For a reliable rule, a readable corroborating signal that still says the call is active holds the stop back, and one inside its grace or unreadable also holds the stop for one grace period. If the second signal stays unreadable past that grace the result is the quiet notice, never a stop on the primary alone and never waiting silently. The reliable browser rule checks the room for this reason, so a mute or a device change that releases the input does not end a call while the room is still present. A browser call without a tracked client needs both the assertion clear and the room gone, each seen active first in this recording and each held past the grace. When the room cannot be read, the assertion alone gives the notice, never an end or a countdown. The room signal stays a corroborating signal only and never ends a call on its own because the operator decided on 2026-12-21 to drop the standalone room-gone end after three review rounds could not prove it safe. Slack desktop has no assertion target and no second signal, so its tracked input release still stops, while the Zoom, Teams, Webex and FaceTime reliable rules check their assertion or camera when it can be read. Camera off alone or a cleared assertion alone never stops anything and never counts down. It gives the notice, once until the call is seen alive again, also when `MeetingAutoStopObserver` sees Zoom, Teams or Webex lose its assertion. A read that resumes after its recording stopped returns unavailable and reaches neither the controller nor the fresh reader state, and the reader state is serialized on its own actor so a stop cannot land between the stale-read check and the state update. A start waits for the cleanup a stop still owes, and a start, stop or mode change that was overtaken while it waited installs nothing. A certain end reports once per kind of evidence and stays silent on later polls, while a new kind of evidence or a fresh silence run after Keep recording reports once again, and a decision that sees the call alive re-arms every kind. The reliable path stops once through `stopMeetingRecording` with no prompt. Every automatic stop, including the countdown finish, shows the same post-stop notice with Undo. A click on Undo records again at once, a finished meeting reopens and a processing one gets a linked follow-up in the same folder. When the audio device does not close within 10 seconds the app says that nothing is recording. A certain corroborated or unreliable end shows the live `MeetingCountdownNoticeState` with Keep recording and Stop now. Keep recording cancels the pending stop and keeps the same evidence quiet until a new kind of evidence or a fresh silence run reports again, and a running countdown cancels itself and its notice goes when the call is seen alive again, for a browser call also by its open connection. A certain end that weakens to an uncertain one withdraws its countdown and leaves the notice. Switching the setting on judges a waiting end again and switching it off cancels a running countdown and closes its notice at once. An uncertain end, and any call end while `meeting_auto_stop` is off, gives the quiet notice "The call seems to have ended" over "Recording is still running." with Stop recording. It comes once per kind of evidence and again after a new sign, takes no focus, and leaves by itself or when the recording ends while the recording continues. For a tracked browser call the closed WebRTC connection also counts: the microphone let go and the connection gone, both past the grace, start the countdown even while the page keeps the address of the call or the tabs cannot be read. Every tab group of a window is read within 1.5 seconds, and one that cannot be read leaves the room unknown. An open connection reads as a mute and keeps the call alive.

| Source | Default class | Primary end signal | Corroboration | Stop path |
|---|---|---|---|---|
| Slack desktop | Reliable | Tracked input release | None named, no assertion target | Stop at once with Undo |
| Slack in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window, required with assertion clear when untracked, closed connection counts down while the room is present or unknown | Stop at once, else countdown, single signal notice |
| Google Meet in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window, required with assertion clear when untracked, closed connection counts down while the room is present or unknown | Stop at once, else countdown, single signal notice |
| Zoom app | Reliable when tracked, otherwise corroborated | Tracked input release | Assertion clear when readable, holds release while held or inside grace | Stop at once, else countdown, assertion clear alone notice |
| Zoom in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window, required with assertion clear when untracked, closed connection counts down while the room is present or unknown | Stop at once, else countdown, single signal notice |
| Teams app | Reliable when tracked, otherwise corroborated | Tracked input release | Assertion clear when readable, holds release while held or inside grace | Stop at once, else countdown, assertion clear alone notice |
| Teams in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window, required with assertion clear when untracked, closed connection counts down while the room is present or unknown | Stop at once, else countdown, single signal notice |
| Webex app | Reliable when tracked, otherwise corroborated | Tracked input release | Assertion clear when readable, holds release while held or inside grace | Stop at once, else countdown, assertion clear alone notice |
| Webex in a browser | Reliable when a mic client is tracked, otherwise unreliable | Browser mic client release, else assertion clear | Room URL leaves the window, required with assertion clear when untracked, closed connection counts down while the room is present or unknown | Stop at once, else countdown, single signal notice |
| FaceTime | Reliable when input is held, otherwise corroborated | Tracked input release | Camera clear when readable, holds release while held or inside grace | Stop at once, else countdown, camera clear alone notice |
| Other audio devices | Unreliable | Input device idle plus silence | None | Countdown and silence net |

A tracked input release beats a stale assertion or a stale Control Center sensor positive when the assertion is not the rule's corroboration, and the log line names the winning signal and the positive signals it ignored. A source that stops giving its reliable signal falls back to the countdown. The silence safety net runs beside the countdown for unreliable sources only, defaults to 10 minutes, accepts 5 to 30 minutes, needs both streams quiet past the threshold and resets on pause or resume. After Keep recording the net starts a fresh quiet run and reports once again. The old signal-lost notice remains for a source with no end rule at all. Known limit: a second call merged into one recording by the boundary decision is not monitored for its own end because the reader stays armed to the first call.

The floating call notices draw through the shared `TranscriberCallNotice` in `design-system/organisms/call-notice.swift`, each as one low row with two short lines at the left and the actions at the right. The countdown notice reads "Recording stops in 10 seconds" over "Call ended · still recording" with Stop now and Keep recording, carries the 3 point timed strip and has no close control. In the final three seconds the title reads "1 second" singular and the title and strip take the warningText role. The signal-lost advisory reads "Meeting signal lost" over "Recording continues even if this notice closes." with Stop recording, and it never shares the countdown strip. The unconfirmed-end advisory and the setting-off advisory read "The call seems to have ended" over "Recording is still running." with the first word in amber, Stop recording and the same automatic leave. The post-stop Undo notice reads "Meeting stopped" over "Undo resumes this meeting." and shows the remaining time beside Undo, updated once per second, returning focus to the control that had it when the notice retires. The transcript-inactivity notice keeps its question title over "Recording · no speech for a while" with Stop recording and Keep recording, and the scheduled-end notice also reads Stop recording. The close control of every notice but the countdown appears under the pointer or with the keyboard.

The settings are `meeting_auto_stop` (on by default for a new configuration, while a stored false is left as stored), `call_end_grace_seconds` (default 3), `call_end_countdown_seconds` (default 10), `call_end_class_override` (empty by default, `source=class` entries, set through config or the CLI and kept out of the Settings page), `call_end_merge_floor_seconds` (default 10), `call_end_split_threshold_seconds` (default 60) and `call_end_silence_threshold_seconds` (default 600). The Settings page shows the call-end rows only when `meeting_auto_stop` is on, puts the countdown and silence safety net first, and folds the rest under **Advanced call-end timing**. `MeetingSignalProbe` and `transcriber-cli meetings signals` print the assertions, mic clients, camera attribution, room state and default output state with no meeting title, URL text or file path, and the detection log writes a `call_signal mic=<bucket> system=<bucket>` line every two seconds while recording.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-end-signals.swift` | Shared | line 13: MeetingEndSignals holds one observation of the armed source signals |
| `native/sources/native-app/meeting-end-signals.swift` | Shared | line 57: MeetingEndSignalReader reads retained processes, assertion, camera and room state |
| `native/sources/native-app/meeting-call-end-policy.swift` | Shared | line 9: MeetingEndSourceClass names reliable, corroborated and unreliable |
| `native/sources/native-app/meeting-call-end-policy.swift` | Shared | line 64: MeetingEndRule names the primary and corroborating signal for one source |
| `native/sources/native-app/meeting-call-end-policy.swift` | Shared | line 234: MeetingCallEndPolicy builds the rule and decides the end |
| `native/sources/native-app/meeting-call-boundary-policy.swift` | Shared | line 12: MeetingCallBoundaryPolicy decides merge, new meeting or too short to know |
| `native/sources/native-app/meeting-silence-scanner.swift` | Shared | line 158: MeetingSilenceAutoStopTracker schedules one stop after both streams stay quiet |
| `native/sources/native-app/meeting-signal-probe.swift` | Shared | line 36: MeetingSignalProbe prints the signal groups without meeting content |
| `native/sources/native-app/meeting-signal-probe.swift` | Shared | line 183: MeetingCallSignalLogState emits the call_signal line once per two seconds |
| `native/sources/native-app/meeting-monitor.swift` | Shared | `MeetingDetectionService` runs the end reader in source liveness and logs call_signal |
| `native/sources/native-app/meeting-signal-refresh-policy.swift` | Shared | `MeetingMonitoringMode.allowsTrackedAudioRefresh` allows tracked rechecks in source liveness only, and prompt suppression never gates them |
| `native/sources/native-app/controller.swift` | Handler | `handleCallEndDecision` routes reliable stops and countdown stops to stopMeetingRecording |
| `native/sources/native-app/meeting-notification-controller.swift` | Handler | line 14: MeetingNotificationController shows the countdown, Keep recording, Stop now and post-stop Undo through TranscriberCallNotice |
| `native/sources/native-app/design-system/organisms/call-notice.swift` | Component | line 293: TranscriberCallNotice draws every floating notice card. line 90: TranscriberCallNoticeLogic holds the approved copy, the prompt words and the strip rules |
| `native/sources/native-app/meeting-notification-controller.swift` | Handler | line 39: MeetingCountdownNoticeState holds the live count and cancellation state |
| `native/sources/transcriber-cli/cli.swift` | Script | line 922: MeetingsSignalsCommand exposes meetings signals |
| `native/sources/transcriber-cli/meetings-end-command.swift` | Script | `MeetingsSignalsRunner` samples one source and groups the signal rows |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-call-end-policy-tests.swift` | Automated test | Exercises the eleven source rows, the reliable and countdown classes, stale positives, tracked rechecks and a closed browser tab that only corroborates |
| `native/tests/transcriber-tests/meeting-detection-service-tests.swift` | Automated test | Drives the detection service through its own evaluation: the tracked refresh and call end while the prompt is suppressed, and overlapping start, stop and mode changes |
| `native/tests/transcriber-tests/meeting-signal-refresh-policy-tests.swift` | Automated test | Checks which refreshes each trigger, mode and suppression state allows |
| `native/tests/transcriber-tests/meeting-end-signals-tests.swift` | Automated test | Exercises the remembered client release, the release timer across object loss, a quit client through the policy, process identity liveness, the default wiring reads and the suspended-probe reset |
| `native/tests/transcriber-tests/meeting-silence-auto-stop-tests.swift` | Automated test | Exercises the silence net threshold, pause, resume and Keep recording |
| `native/tests/transcriber-tests/meeting-signal-probe-tests.swift` | Automated test | Checks the probe groups, no private content and the call_signal cadence |
| `native/tests/transcriber-tests/meeting-notification-controller-tests.swift` | Automated test | Checks the live countdown, Keep recording, Stop now and the post-stop Undo order |
| `native/tests/transcriber-tests/meeting-auto-stop-policy-tests.swift` | Automated test | Checks the rewritten Slack huddle boundary, the setting-off warning path and the probe bypass |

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
