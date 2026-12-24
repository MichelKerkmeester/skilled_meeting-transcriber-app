---
title: "MUE-058 -- Meeting detection"
description: "This scenario checks Meeting detection for MUE-058: a call on a listed platform starts a meeting recording with no card on screen."
version: 1.0.0.0
---

# MUE-058 -- Meeting detection

---

## 1. OVERVIEW

This scenario checks what Skilled Transcriber does when the microphone and a meeting page in a browser are active together and the platform is listed for automatic recording. The call must record at once and no **meeting detected** card may appear, because the card is only the fallback for every other call.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open. No meeting recording is running.
- In **Settings** under **Meetings**, **Auto-detected meetings** is switched on.
- In **Settings** under **Meetings**, the **Transcription** section shows a model in the **Final transcript** row, not **No downloaded models**.
- In **Settings** under **General**, the **Permissions** section shows **Granted** next to **Microphone** and next to **Accessibility**.
- Voice Memos can record, so its own microphone request is already answered.
- The Google Meet platform is listed for automatic recording of detected meetings. No screen in the app edits that list, so record `SKIP` when it is not listed.
- No calendar event starts within the next five minutes.

- Feature ID: MUE-058
- Feature Name: Meeting detection
- Scenario Objective: A detected call on the listed platform starts a meeting recording and shows no detected meeting card.
- Exact Prompt: `I want a call on my usual platform to start recording by itself, with no card to click.`

### Exact Command Sequence

1. Open Voice Memos.
2. Start a new audio recording in Voice Memos.
3. Read part A of the fixture script aloud.
4. In Safari, open `https://meet.google.com/abc-defg-hij`.
5. Watch the top right corner of the screen for 30 seconds.
6. Click the Skilled Transcriber icon in the menu bar.

### Expected Signals

- Step 5: no card appears in the top right corner, so no **meeting detected** title shows anywhere.
- Step 6: the menu lists **Stop meeting recording** and **Stop and discard recording…** in place of **Start meeting recording**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when no **meeting detected** card appears and the menu shows that a meeting recording has started.
- FAIL when the **meeting detected** card appears for the call or no meeting recording starts.

### Failure Triage

1. Check the **Final transcript** row and the **Microphone** permission, since a missing model or a refused microphone stops the recording before it begins.
2. Click the Skilled Transcriber icon and look for **Start meeting recording**, which means the platform is not listed after all.
3. Close and reopen Skilled Transcriber and repeat steps 4 to 6, in case the browser page arrived while the app was busy.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Google Meet platform is not listed for automatic recording.
- Undo: Click the Skilled Transcriber icon, choose **Stop and discard recording…** and confirm with **Stop and discard**. Then stop the Voice Memos recording and delete it.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/meeting-detection-signals.md`](../../feature-catalog/meeting-detection/meeting-detection-signals.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-058
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/meeting-detection-signals.md`
