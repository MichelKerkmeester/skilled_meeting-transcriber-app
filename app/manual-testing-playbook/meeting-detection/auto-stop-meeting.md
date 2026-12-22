---
title: "MUE-067 -- Stop recording when a meeting ends"
description: "This scenario checks Stop recording when a meeting ends for MUE-067: the switch turns on and a lost call signal raises the stop prompt"
version: 1.0.0.0
---

# MUE-067 -- Stop recording when a meeting ends

---

## 1. OVERVIEW

This scenario checks the **Stop recording when a meeting ends** switch and the **Meeting signal lost** prompt that follows once the meeting app stops reporting a call. The prompt is the last guard before a recording runs on into the rest of the day. A silent automatic stop needs the call app to hold its own system sleep assertion, which a written run cannot force, so this run checks the prompt and the stop it offers.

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

- Feature ID: MUE-067
- Feature Name: Stop recording when a meeting ends
- Scenario Objective: With the switch on, losing the meeting tab raises the **Meeting signal lost** prompt and **Stop Transcribing** ends the recording.
- Exact Prompt: `I want Skilled Transcriber to notice when my call ends and offer to stop the recording.`

### Exact Command Sequence

1. In **Settings**, click **Meetings**, scroll to the **Recording** section and note whether **Stop recording when a meeting ends** is on.
2. Turn the **Stop recording when a meeting ends** switch on and read the description under the row.
3. Open a Chrome tab at `https://meet.google.com/abc-defg-hij` and keep that tab in the front window.
4. Click the Skilled Transcriber window, then click the Chrome window again and wait for a **Meeting detected** prompt.
5. Click **Start Transcribing** in that prompt.
6. Run `transcriber-cli meetings list --limit 3`.
7. Run `transcriber-cli meetings signals --bundle com.google.Chrome --watch --seconds 60 --follow-log` before closing the Chrome tab and again after it closes.
8. Close the Chrome tab and wait thirty seconds.
9. Run `transcriber-cli meetings list --limit 3` and read the meeting of step 6.
10. Start a Slack desktop call with the Slack app and end it, running `transcriber-cli meetings signals --bundle com.tinyspeck.slackmacgap --watch --seconds 60 --follow-log` before and after the call ends.
11. Start a Slack huddle in a Chrome tab and end it, running `transcriber-cli meetings signals --bundle com.google.Chrome --watch --seconds 60 --follow-log` before and after the huddle ends.
12. Start and end a FaceTime call, running `transcriber-cli meetings signals --bundle com.apple.FaceTime --watch --seconds 60 --follow-log` before and after the call ends.
13. Take and end a call on another audio device, running `transcriber-cli meetings signals --watch --seconds 60 --follow-log` before and after the call ends.
14. Where a source has no reliable end signal, click **Keep recording** in the countdown once, then let a later countdown end the call or click **Stop now**.
15. After a reliable stop, click **Undo** in the **Meeting stopped** notice.

### Expected Signals

- Step 2: the switch shows on and the row names Zoom, Teams, Webex and browser meetings, and says a reliable end stops at once with Undo while an unreliable source counts down with Keep recording and Stop now.
- Step 5: the **Meeting detected** prompt closes.
- Step 6: the command exits with status 0 and its newest entry carries the status `recording`.
- Step 7: the diagnostic command prints the assertion names, mic clients, camera attribution, room state and default output state without a meeting title, URL text or file path; the followed `call_signal` line shows the live mic and system buckets fall after the tab closes.
- Step 10: after the Slack call ends the recording stops with no prompt and shows **Meeting stopped** with **Undo**.
- Step 11 and step 12: the browser huddle and FaceTime calls stop the same way when their mic client is tracked.
- Step 13: the other-device call shows **Call ended. Stopping in 10 s.** with **Keep recording** and **Stop now**, and the silence safety net stops it after 10 quiet minutes.
- Step 14: **Keep recording** keeps the recording running and the next countdown still ends the call; **Stop now** stops at once.
- Step 15: **Undo** reopens the meeting and continues the same audio file.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the switch stays on, the command lists the meeting as `recording`, the diagnostic output names the signals without meeting content, a reliable source stops at once with **Undo**, an unreliable source counts down with **Keep recording** and **Stop now**, and the silence net stops only after both streams stay quiet past the threshold.
- FAIL when the switch turns itself off, no recording starts, a reliable end prompts or fails to stop, the countdown has no Keep recording or Stop now, or Undo fails to restore the recording.

### Failure Triage

1. Check on the **Meetings** page that the live row still shows the **Recording** tag before step 7, so a recording exists to stop.
2. Point at the prompt to hold its countdown while you read it.
3. Check that no other browser holds a tab at the same meeting link, which would keep the call signal alive.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no detected recording ever starts so there is no call signal to lose.
- Undo: set **Stop recording when a meeting ends** back to the value you noted in step 1, then select the fixture meeting row in **Meetings**, press Control-X and confirm with **Delete**.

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
