---
title: "MUE-057 -- Microphone recovery"
description: "This scenario checks Microphone recovery for MUE-057: a silent microphone during a meeting raises a warning on the meeting page and in the sidebar that clears once the voice returns."
version: 1.0.0.0
---

# MUE-057 -- Microphone recovery

---

## 1. OVERVIEW

This scenario checks the warning that appears when the microphone stops delivering sound while the meeting still hears the Mac. It matters because the transcript then quietly loses your side of the meeting. User-muted or zero-gain input can show the health warning but skips recovery work. Step 5 zeroes the input gain, so this scenario is explicitly warning-only and does not exercise a recovery attempt or handoff.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and chosen under **Final transcript** in the **Meetings** pane of Settings.
- **Microphone** and **System Audio** are granted in the **Permissions** section of Settings.
- A fixture audio file of part B exists in a folder you can play from.
- The Mac speakers are loud enough for the meeting to hear the played file.
- No meeting is recording.

- Feature ID: MUE-057
- Feature Name: Microphone recovery
- Scenario Objective: Silencing the microphone while the Mac plays audio raises the silent microphone warning and speaking again clears it.
- Exact Prompt: `I want to see the warning when my microphone stops picking up my voice during a meeting.`

### Exact Command Sequence

1. Open Skilled Transcriber, click **Meetings** in the sidebar.
2. Press Command-N on the **Meetings** list and wait until the header shows a running timer.
3. In a window narrower than about 880 points click **Transcript** in the path bar, or in a wider window read the live transcript beside the notes.
4. Play the fixture audio file of part B through the Mac speakers and read part A aloud.
5. Open System Settings, click Sound, note the current input volume of the chosen input and drag that volume to zero.
6. Watch the space under the recording bar for ten seconds.
7. Click **Dictionary** in the sidebar, then click the recording row in the sidebar to return.
8. Raise the input volume back and read part A aloud again.
9. Watch the space under the recording bar and the live transcript pane for fifteen seconds.

### Expected Signals

- Step 2: the new meeting opens and its header shows a red dot beside a running timer.
- Step 4: lines from the played audio and from your voice appear in the live transcript pane.
- Step 6: an amber notice with a warning triangle appears directly under the recording bar, reading **Microphone audio is silent. This meeting transcript may miss your side. Check the microphone in System Settings.** **Pause** and **Stop** stay where they were.
- Step 7: on **Dictionary** the same words stand under the sidebar's recording row.
- Step 9: the warning is gone and new lines with your words appear in the live transcript pane.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the warning appears on the meeting page and in the sidebar while your voice is gone and clears after speech returns.
- FAIL when either place shows no warning while the microphone is silent or the warning stays after speech returns.

### Failure Triage

1. Check the **Microphone** row in **Permissions** and that the **Microphone** setting in the **Meetings** pane names the input you silenced.
2. Check the played file was loud enough for the Mac to pick it up while your voice was gone.
3. If the Sound pane shows no input volume slider for that device, choose another input in the **Microphone** setting and repeat.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Mac cannot play the fixture audio file while the meeting records.
- Undo: set the input volume back to its old value, click **Stop** and wait until the **Notes** and **Transcript** tabs show. Then press Command-K, choose **Delete meeting…** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/microphone-recovery.md`](../../feature-catalog/meeting-recording/microphone-recovery.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-057
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/microphone-recovery.md`
