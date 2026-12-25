---
title: "MUE-067 -- Stop recording when a meeting ends"
description: "This scenario checks Stop recording when a meeting ends for MUE-067: the switch turns on and a call end stops the recording at once, after a countdown or behind a quiet notice"
version: 1.0.0.0
---

# MUE-067 -- Stop recording when a meeting ends

---

## 1. OVERVIEW

This scenario checks the **Stop recording when a meeting ends** switch and what a call end does to a running recording. A tracked browser call stops at once and shows the **Meeting stopped** notice with **Undo**. An untracked call shows the configured countdown with **Keep recording** and **Stop now**. With the switch off or an unconfirmed end, the quiet notice reads **The call seems to have ended** over **Recording is still running.** with **Stop recording** while the recording runs on. The **Meeting signal lost** advisory reads **Recording continues even if this notice closes.** and keeps its **Stop recording** button, but it appears only for a source with no end rule, so closing a browser tab never raises it. The silence-net check records the configured threshold and countdown. It keeps both streams quiet past that threshold and through the resulting countdown before it judges the stop.

---

## 2. SCENARIO CONTRACT

Needs: recording, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Skilled Transcriber holds the Accessibility permission, shown as **Granted** next to **Accessibility** in the **General** pane of Settings.
- **Auto-detected meetings** is turned on in the **Meeting notifications** section of the **Meetings** pane in Settings.
- Chrome is open and no tab is on a meeting link.
- No meeting is recording.
- No calendar event in Skilled Transcriber carries the fixture meeting link.
- `auto_record_detected_meeting_platforms` does not list the fixture sources, so each source offers its detected-meeting prompt.

- Feature ID: MUE-067
- Feature Name: Stop recording when a meeting ends
- Scenario Objective: With the switch on, ending the call stops the recording: a tracked browser call stops at once with **Undo**, an untracked one counts down with **Keep recording** and **Stop now**, and an unconfirmed end shows the quiet notice with **Stop recording** while the recording runs on.
- Exact Prompt: `I want Skilled Transcriber to notice when my call ends and offer to stop the recording.`

### Exact Command Sequence

1. In **Settings**, click **Meetings**, scroll to the **Recording** section and note whether **Stop recording when a meeting ends** is on. Record `call_end_silence_threshold_seconds` and `call_end_countdown_seconds` under **Advanced call-end timing**. The silence threshold defaults to 600 seconds and is clamped to 300...1800. The countdown defaults to 10 seconds.
2. Turn the **Stop recording when a meeting ends** switch on and read the description under the row.
3. Open a Chrome tab at `https://meet.google.com/abc-defg-hij` and keep that tab in the front window.
4. Click the Skilled Transcriber window, then click the Chrome window again and wait for a **meeting detected** prompt.
5. Click **Start transcribing** in that prompt.
6. Run `transcriber-cli meetings list --limit 3`.
7. Run `transcriber-cli meetings signals --bundle com.google.Chrome --watch --seconds 60 --follow-log` before closing the Chrome tab and again after it closes.
8. Close the Chrome tab and wait thirty seconds.
9. Run `transcriber-cli meetings list --limit 3` and read the meeting of step 6.
10. Stop the prior recording if it is still running. Start a Slack desktop call and wait for its detected-meeting prompt. Click **Start transcribing**, verify the new meeting's **Recording** tag and the armed Slack source in `transcriber-cli meetings signals --bundle com.tinyspeck.slackmacgap --watch --seconds 60 --follow-log`, then end the call while the diagnostic capture runs before and after the end.
11. Stop the prior recording if it is still running. Start a Slack huddle in a Chrome tab and wait for its detected-meeting prompt. Click **Start transcribing**, verify the new meeting's **Recording** tag and the armed browser source in `transcriber-cli meetings signals --bundle com.google.Chrome --watch --seconds 60 --follow-log`, then end the huddle while the diagnostic capture runs before and after the end.
12. Stop the prior recording if it is still running. Start a FaceTime call and wait for its detected-meeting prompt. Click **Start transcribing**, verify the new meeting's **Recording** tag and the armed FaceTime source in `transcriber-cli meetings signals --bundle com.apple.FaceTime --watch --seconds 60 --follow-log`, then end the call while the diagnostic capture runs before and after the end.
13. Stop the prior recording if it is still running. Take a call on another audio device and wait for its detected-meeting prompt. Click **Start transcribing**, verify the new meeting's **Recording** tag and the armed other-device source in `transcriber-cli meetings signals --watch --seconds 60 --follow-log`, then end the call. Keep both streams quiet past the recorded `call_end_silence_threshold_seconds` and through the resulting `call_end_countdown_seconds` countdown before judging the stop.
14. Where a source has no reliable end signal, click **Keep recording** in the countdown once, then let a later countdown end the call or click **Stop now**.
15. After a reliable stop, click **Undo** in the **Meeting stopped** notice.

### Expected Signals

- Step 2: the switch shows on and the row reads "On by default. Stops recording when a call ends with confidence. A certain end stops at once with Undo or counts down first, and an unconfirmed end shows a quiet notice with Stop recording while the recording continues. The silence safety net stops a recording that stays quiet. With this off, a call end shows the notice and the recording continues." The row names no apps.
- Step 5: the **meeting detected** prompt closes.
- Step 6: the command exits with status 0 and its newest entry carries the status `recording`.
- Step 7: the diagnostic command prints the assertion names, mic clients, camera attribution, room state and default output state without a meeting title, URL text or file path; the followed `call_signal` line shows the live mic and system buckets fall after the tab closes.
- Step 10: the new recording carries the **Recording** tag and is armed to Slack before the call ends. A tracked Slack source stops with no prompt and shows **Meeting stopped** with **Undo**. Without a tracked client, the unreliable source uses silence and takes the countdown and silence-net path.
- Step 11 and step 12: each new recording carries the **Recording** tag and is armed to its own browser or FaceTime source before that call ends. The browser huddle and FaceTime calls stop the same way when their mic client is tracked.
- Step 13: the new recording is armed to the other audio device. After both streams stay quiet past the recorded `call_end_silence_threshold_seconds` (600 seconds by default, clamped to 300...1800), the unreliable end takes the configured countdown path. The countdown uses `call_end_countdown_seconds` (10 seconds by default), shows **Keep recording** and **Stop now** and then stops the recording. The title reads **Recording stops in 10 seconds** at the default and **Recording stops in 1 second** when one second remains.
- Step 14: **Keep recording** keeps the recording running and the next countdown still ends the call; **Stop now** stops at once.
- Step 15: a recording runs again within a second or two of the click. While the stopped meeting is still processing it is a new **Follow-up** meeting in the same folder, linked to the first one. When the stopped meeting is already finished, that meeting reopens and records on.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the switch stays on and the command lists each new meeting as `recording` with its own armed source. The diagnostic output names the signals without meeting content. A reliable source stops at once with **Undo** and an unreliable source counts down with **Keep recording** and **Stop now**. The silence net stops only after both streams stay quiet past the recorded threshold and through the configured countdown.
- FAIL when the switch turns itself off, no recording starts, a reliable end prompts or fails to stop, the countdown has no Keep recording or Stop now, or Undo fails to restore the recording.

### Failure Triage

1. Check on the **Meetings** page that the live row still shows the **Recording** tag before step 7, so a recording exists to stop.
2. Point at the prompt to hold its countdown while you read it.
3. Check that no other browser holds a tab at the same meeting link, which would keep the call signal alive.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no detected recording ever starts so there is no call signal to lose.
- Undo: set **Stop recording when a meeting ends** back to the value you noted in step 1. Restore `call_end_silence_threshold_seconds` and `call_end_countdown_seconds` to the values recorded in step 1. Then select each fixture meeting row in **Meetings**, press Control-X and confirm with **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/auto-stop-meeting.md`](../../feature-catalog/meeting-detection/auto-stop-meeting.md) | Feature catalog entry with the behavior, the source files and the tests |
| [`meeting-detection/call-end-detection.md`](../../feature-catalog/meeting-detection/call-end-detection.md) | Feature catalog entry with the per-source classes and signal table |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-067
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/auto-stop-meeting.md`
