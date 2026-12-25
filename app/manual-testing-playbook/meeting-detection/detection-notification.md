---
title: "MUE-063 -- Detected meeting prompt"
description: "This scenario checks Detected meeting prompt for MUE-063: the card names the call, pauses its countdown under the pointer and starts a recording."
version: 1.0.0.0
---

# MUE-063 -- Detected meeting prompt

---

## 1. OVERVIEW

This scenario checks the card Skilled Transcriber shows for a call that is not listed for automatic recording: its two lines, its countdown bar, the pause under the pointer and the recording its button starts. Without that fallback, a detected call on any other platform would have no way to start.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open. No meeting recording is running.
- In **Settings** under **Meetings**, **Auto-detected meetings** is switched on.
- In **Settings** under **Meetings**, the **Transcription** section shows a model in the **Final transcript** row, not **No downloaded models**.
- In **Settings** under **General**, the **Permissions** section shows **Granted** next to **Microphone** and next to **Accessibility**.
- Google Meet is not listed for automatic recording of detected meetings, because steps 1 to 8 need the card. No screen in the app edits that list, so record `SKIP` when Google Meet is listed. Slack may be listed, since step 9 expects the card or the no-card recording either way.
- No calendar event starts within the next five minutes.

- Feature ID: MUE-063
- Feature Name: Detected meeting prompt
- Scenario Objective: The detected meeting card names the platform, holds while the pointer rests on it and starts a meeting recording from its button.
- Exact Prompt: `I want to see what Skilled Transcriber offers when it notices a call by itself.`

### Exact Command Sequence

1. In Safari, open `https://meet.google.com/abc-defg-hij`.
2. When the card appears near the top right, read its two lines and its button.
3. Rest the pointer on the card and keep it still for 20 seconds.
4. Move the pointer off the card.
5. Click **Start transcribing** before the countdown ends.
6. Click the Skilled Transcriber icon in the menu bar.
7. Stop the recording from the menu, then open the same Meet link in Chrome and in Arc and read the card in each browser.
8. Close the Meet tabs in Safari, Chrome and Arc, then confirm that the browser used for the dictation tab has no meeting URL open.
9. Open a browser tab that runs microphone input without a call, such as a dictation or voice memo web app, and wait one minute. Keep every Meet tab closed until the no-call control finishes, then close the dictation tab.
10. Start a huddle in the Slack desktop app and wait one minute.

### Expected Signals

- Step 2: the card shows **Google Meet** over **now · meeting detected**, a thin blue bar along its bottom edge and a **Start transcribing** button.
- Step 3: the card stays on screen past 15 seconds and the blue bar stops shrinking.
- Step 4: the bar shrinks again from the point where it stopped.
- Step 5: the card fades out and disappears.
- Step 6: the menu lists **Stop meeting recording** in place of **Start meeting recording**.
- Step 7: the card shows **Google Meet** over **now · meeting detected** in Chrome and in Arc as it did in Safari.
- Step 8: every Meet tab is closed and the browser used for the dictation tab has no meeting URL open.
- Step 9: no card appears for the tab that runs microphone input without a call while every Meet tab stays closed.
- Step 10: the card names **Slack**, or the recording starts with no card when Slack is listed for automatic recording.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card shows **Google Meet** over **now · meeting detected** and a **Start transcribing** button and the bar pauses under the pointer and the click starts a meeting recording, the card appears the same way in Chrome and in Arc, no card appears for a tab that runs microphone input without a call, and the Slack huddle either names **Slack** on the card or records with no card when Slack is listed.
- FAIL when no card appears within a minute or the card shows no **meeting detected** or no **Google Meet** or no **Start transcribing** button or the bar keeps shrinking under the pointer or the click starts no recording or a tab that runs microphone input without a call raises the card.

### Failure Triage

1. Check that the browser of the failing step is the frontmost app and that its address bar still shows the fixture link, and for step 10 that the Slack huddle is still running.
2. Check the **Final transcript** row and the **Microphone** permission, since a missing model stops the recording with an alert instead.
3. Check that Google Meet is not listed for automatic recording, since a listed platform records with no card at all, and that the Slack listing matches the branch step 10 expects.
4. For the false start check, confirm the tab really holds the microphone and that no meeting URL is open in that browser, then read the detector log for the audio candidate it saw.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: Click the Skilled Transcriber icon, choose **Stop and discard recording…** and confirm with **Stop and discard**. Then close the tab in Safari, close the extra tabs in Chrome and Arc, and leave the Slack huddle.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/detection-notification.md`](../../feature-catalog/meeting-detection/detection-notification.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-063
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/detection-notification.md`
