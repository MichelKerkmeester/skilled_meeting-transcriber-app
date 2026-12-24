---
title: "MUE-066 -- Auto-record detected meetings"
description: "This scenario checks Auto-record detected meetings for MUE-066: a detected meeting on a listed platform starts recording by itself with no prompt"
version: 1.0.0.0
---

# MUE-066 -- Auto-record detected meetings

---

## 1. OVERVIEW

This scenario checks that a detected browser meeting starts recording by itself, with no **meeting detected** prompt, when its platform stands in the auto-record list. The point of the list is a call that begins before the person reaches the mouse. That list has no screen in Settings, so it is put in place before the run and everything after that is done in the app.

---

## 2. SCENARIO CONTRACT

Needs: recording, permission

Preconditions:
- Skilled Transcriber is installed and open.
- The setting `auto_record_detected_meeting_platforms` holds `googleMeet` and was in place before Skilled Transcriber launched. No screen in the app can set it.
- Skilled Transcriber holds the Accessibility permission, shown as **Granted** next to **Accessibility** in the **General** pane of Settings.
- **Auto-detected meetings** is turned on in the **Meeting notifications** section of the **Meetings** pane in Settings.
- Chrome is open and no tab is on a meeting link.
- No meeting is recording.
- No calendar event in Skilled Transcriber carries the fixture meeting link, so the new recording takes the platform name.

- Feature ID: MUE-066
- Feature Name: Auto-record detected meetings
- Scenario Objective: A detected Google Meet call starts a recording with no prompt and the new meeting shows in the library as recording.
- Exact Prompt: `I want a call on a platform I trust to start recording by itself without asking me first.`

### Exact Command Sequence

1. In **Settings**, click **Meetings** and check that the switch for **Auto-detected meetings** is on.
2. Open a Chrome tab at `https://meet.google.com/abc-defg-hij` and keep that tab in the front window.
3. Click the Skilled Transcriber window, then click the Chrome window again and stay in Chrome for a minute.
4. Switch to Skilled Transcriber and click **Meetings** in the sidebar.
5. Run `transcriber-cli meetings list --limit 3`.
6. Select the live **Google Meet** row on the **Meetings** page and press Command-period, or choose **Stop recording** in its action panel.

### Expected Signals

- Step 3: no **meeting detected** prompt appears during that minute.
- Step 4: the **Meetings** page lists a row titled **Google Meet** under **Today** with the **Recording** tag, and its action panel offers **Stop recording**.
- Step 5: the command exits with status 0 and its newest entry carries the title `Google Meet`.
- Step 6: the card shows its recorded status and the meeting stays in the list with its notes.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when no prompt appears, the **Meetings** page shows the live row with the **Recording** tag and the command lists a meeting titled `Google Meet`.
- FAIL when a **meeting detected** prompt appears for the listed platform or no recording starts within a minute of the meeting tab sitting in front.

### Failure Triage

1. Check that **Accessibility** shows **Granted** in the **General** pane of Settings and grant it if it does not.
2. Check that no window sits above the Chrome tab, so the tab really is the front window of the front app.
3. Quit Skilled Transcriber, confirm that `auto_record_detected_meeting_platforms` still holds `googleMeet`, reopen Skilled Transcriber and try the run once more.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the auto-record list does not hold `googleMeet` and no screen in the app can set it.
- Undo: click **Stop** if a recording still runs, select the new meeting row in **Meetings**, press Control-X and confirm with **Delete**, then close the Chrome tab.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/auto-record-detected.md`](../../feature-catalog/meeting-detection/auto-record-detected.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-066
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/auto-record-detected.md`
