---
title: "MUE-254 -- Call-end detection for every call source"
description: "This scenario checks that call-end detection reads each source's own signal, stops a reliable source at once with Undo, counts down an unreliable source and prints the diagnostic signal row"
version: 1.0.0.0
---

# MUE-254 -- Call-end detection for every call source

---

## 1. OVERVIEW

This scenario checks **Call-end detection**: a call source is classified from the signals it actually emits, a reliable end stops at once with **Undo**, an unreliable end shows the countdown **Recording stops in 10 seconds** with **Keep recording** and **Stop now**, and `transcriber-cli meetings signals` prints the diagnostic row before and after the call ends without meeting content.

---

## 2. SCENARIO CONTRACT

Needs: recording, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Skilled Transcriber holds the Microphone and System Audio permissions in **Settings**, **General**, **Permissions**.
- **Auto-detected meetings** is turned on in the **Meeting notifications** section of the **Meetings** pane in Settings.
- **Stop recording when a meeting ends** is turned on in the **Recording** section.
- No meeting is recording.
- No calendar event in Skilled Transcriber carries the fixture meeting link.
- `auto_record_detected_meeting_platforms` does not list the fixture sources, so each source offers its detected-meeting prompt.

- Feature ID: MUE-254
- Feature Name: Call-end detection for every call source
- Scenario Objective: A reliable source stops at once with Undo, an unreliable source counts down with Keep recording and Stop now, and the diagnostic command prints the signals before and after the call ends.
- Exact Prompt: `I want Skilled Transcriber to stop each call when its own source says the call ended and show me the signals it read.`

### Exact Command Sequence

1. In **Settings**, click **Meetings**, scroll to the **Recording** section, turn on **Stop recording when a meeting ends** and note **Countdown before stopping**, **Silence safety net** and the rows under **Advanced call-end timing**. Record `call_end_silence_threshold_seconds` (600 seconds by default, clamped to 300...1800) and `call_end_countdown_seconds` (10 seconds by default).
2. Open a Chrome tab at `https://meet.google.com/abc-defg-hij`, start a recording from the **meeting detected** prompt and run `transcriber-cli meetings signals --bundle com.google.Chrome --watch --seconds 60 --follow-log` while the call is live.
3. Leave the call from the call page so the browser stops its mic client, keep the diagnostic capture running for thirty seconds, and read the output.
4. Stop the prior recording if it is still running. Start a Slack desktop call and wait for its detected-meeting prompt. Click **Start transcribing**, verify the new meeting's **Recording** tag and the armed Slack source in `transcriber-cli meetings signals --bundle com.tinyspeck.slackmacgap --watch --seconds 60 --follow-log`, then end the call while the diagnostic capture runs before and after the end.
5. Stop the prior recording if it is still running. Take a call on another audio device and wait for its detected-meeting prompt. Click **Start transcribing**, verify the new meeting's **Recording** tag and the armed other-device source in `transcriber-cli meetings signals --watch --seconds 60 --follow-log`, then end the call. Keep both streams quiet past the recorded `call_end_silence_threshold_seconds` and through the resulting `call_end_countdown_seconds` countdown before judging the stop.
6. When a countdown notice appears, click **Stop now** once; on a later countdown click **Keep recording** and wait for the next countdown.
7. After a reliable stop, click **Undo** in the **Meeting stopped** notice.

### Expected Signals

- Step 2 and step 3: the diagnostic output prints the assertion names, mic clients with pid, input, output and device count, camera attribution, room state and default output state; no meeting title, URL text or file path appears; the followed `call_signal` line shows the mic and system buckets fall after the call ends. Leaving the call so the browser stops its mic client ends the browser call on the mic client release past the grace, with the room state only corroborating. Closing the call tab while the browser process keeps the mic for another tab does not end the recording: the operator decision of 2026-12-21 dropped the standalone room-gone end after three review rounds could not prove it safe, and that closed-tab case stays an open item waiting for the operator live capture.
- Step 4: the new recording carries the **Recording** tag and is armed to Slack before the call ends. A tracked Slack call stops with no prompt and shows **Meeting stopped** with **Undo**. Without a tracked client, the unreliable source uses silence and takes the countdown and silence-net path. Quitting Slack after the call reads as a mic client release once its process is gone and stops a tracked recording the same way. Switch the audio output device mid-call, for example by connecting earbuds, and end the huddle with Slack still open: the tracking gap the device switch causes recovers on its own and the end still fires after the grace instead of waiting for the silence net.
- Step 5: the new recording carries the **Recording** tag and is armed to the other audio device. After both streams stay quiet past the recorded `call_end_silence_threshold_seconds` (600 seconds by default, clamped to 300...1800), the unreliable end takes the configured countdown path. The countdown uses `call_end_countdown_seconds` (10 seconds by default), shows **Call ended** over **still recording** with **Keep recording** and **Stop now**, and then stops the recording. The title reads **Recording stops in 10 seconds** at the default and **Recording stops in 1 second** when one second remains.
- Step 6: **Keep recording** cancels the pending stop and the next countdown still ends the call; **Stop now** stops at once.
- Step 7: **Undo** records again at once, in a linked **Follow-up** meeting while the stopped one is still processing and otherwise in the same meeting.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name, URL text or key.

### Pass/Fail Criteria

- PASS when the diagnostic output carries every signal group and no meeting content, each new recording has its own armed source, a reliable end stops once with no prompt and Undo, an unreliable end shows the live countdown with both actions, and the silence net stops only after both streams stay quiet past the recorded threshold and through the configured countdown.
- FAIL when the diagnostic output names a meeting title, URL text or file path, a reliable end shows a pre-stop prompt, the countdown lacks Keep recording or Stop now, or a stale attribution keeps a released source alive.

### Failure Triage

1. Run `transcriber-cli meetings signals --bundle com.google.Chrome --json` once and check that the mic client list is not empty.
2. Check the detection log for the `call_end` line, its source, class and winning signal.
3. Check the `call_end` log line for the source and class, or the stored `call_end_class_override` config value, to see whether the source class was forced.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no detected recording starts so the end signal cannot be observed.
- Undo: set every setting named in step 1 back to the value you noted, including `call_end_silence_threshold_seconds` and `call_end_countdown_seconds`. Close the fixture meeting rows with Control-X and **Delete**, and restore a meeting reopened with Undo by stopping it when the check is done.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/auto-stop-meeting.md`](../../feature-catalog/meeting-detection/auto-stop-meeting.md) | Feature catalog entry with the end behavior and the class table |
| [`meeting-detection/call-end-detection.md`](../../feature-catalog/meeting-detection/call-end-detection.md) | Feature catalog entry with the per-source classes and signal table |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-254
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/call-end-detection.md`
