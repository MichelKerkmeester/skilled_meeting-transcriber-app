---
title: "MUE-065 -- Mute detection for an app"
description: "This scenario checks Mute detection for an app for MUE-065: a meeting in a muted app raises no prompt and the prompt returns once the app is unmuted"
version: 1.0.0.0
---

# MUE-065 -- Mute detection for an app

---

## 1. OVERVIEW

This scenario checks that a browser meeting raises no **meeting detected** prompt while its app carries a tick in the mute list and that the prompt comes back after the tick is removed. Muting keeps an app that sits in calls all day from asking about every one of them. The run uses one browser tab at the fixture meeting link, not a real call.

---

## 2. SCENARIO CONTRACT

Needs: permission

Preconditions:
- Skilled Transcriber is installed and open.
- Skilled Transcriber holds the Accessibility permission, shown as **Granted** next to **Accessibility** in the **General** pane of Settings.
- **Auto-detected meetings** is turned on in the **Meeting notifications** section of the **Meetings** pane in Settings.
- Google Meet (`googleMeet`) is not listed in `auto_record_detected_meeting_platforms`. Record `SKIP` when it is listed.
- Chrome is open and no tab is on a meeting link.
- No calendar event in Skilled Transcriber carries the fixture meeting link, so the detected call takes the platform name.

- Feature ID: MUE-065
- Feature Name: Mute detection for an app
- Scenario Objective: A meeting in a muted app raises no prompt and the same meeting raises the prompt after the app is unmuted.
- Exact Prompt: `I want Skilled Transcriber to stop asking me about calls in an app I have muted and to ask again when I unmute it.`

### Exact Command Sequence

1. In **Settings**, click **Meetings**, then find the **Meeting notifications** section and check that the switch for **Auto-detected meetings** is on.
2. Open the **Muted apps** disclosure in that section, note which app buttons already carry a tick, then click **Chrome** if it shows no tick.
3. Open a Chrome tab at `https://meet.google.com/abc-defg-hij` and keep that tab in the front window.
4. Click the Skilled Transcriber window, then click the Chrome window again and stay in Chrome for a minute.
5. Return to Skilled Transcriber and click **Chrome** again in that list so the tick is gone.
6. Click the Chrome window and wait fifteen seconds.

### Expected Signals

- Step 2: the **Chrome** button shows a tick.
- Step 4: no **meeting detected** prompt appears for the whole minute.
- Step 5: the tick on **Chrome** disappears.
- Step 6: a **meeting detected** prompt appears near the top right of the screen with a **Start transcribing** button.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when no prompt appears while Chrome is muted and a **meeting detected** prompt appears within a minute of unmuting it.
- FAIL when a **meeting detected** prompt appears while Chrome is muted or no prompt appears within a minute of unmuting while the meeting tab stays in front.

### Failure Triage

1. Check that **Accessibility** shows **Granted** in the **General** pane of Settings and grant it if it does not.
2. Check that the switch for **Auto-detected meetings** is on and that no other notification sits on screen.
3. If no prompt appears after unmuting, check whether `googleMeet` is listed in `auto_record_detected_meeting_platforms`. A listed platform starts recording instead of showing the prompt, so judge that branch as auto-record behavior rather than a mute-detection failure.
4. Close every other tab that points at a meeting link and bring the fixture tab to the front window again.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Accessibility permission is not granted so Skilled Transcriber cannot read the meeting tab.
- Undo: click **Chrome** in the **Muted apps** disclosure so the tick matches the value you noted in step 2, then close the tab.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/mute-detection-apps.md`](../../feature-catalog/meeting-detection/mute-detection-apps.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-065
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/mute-detection-apps.md`
