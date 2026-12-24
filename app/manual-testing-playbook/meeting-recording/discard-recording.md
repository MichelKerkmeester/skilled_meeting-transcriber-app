---
title: "MUE-055 -- Discard a recording"
description: "This scenario checks Discard a recording for MUE-055: Stop and discard with Option-Command-period stops a live recording without processing, Return cancels the sheet and a typed note can stay on a Note only meeting."
version: 1.1.0.0
---

# MUE-055 -- Discard a recording

---

## 1. OVERVIEW

This scenario checks **Stop and discard…**, its sheet and what happens to a note typed during the meeting. It matters because the sheet is the last chance to keep that note before the captured audio is thrown away, and because a stray Return must never discard.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and chosen under **Final transcript** in the **Meetings** pane of Settings.
- **Microphone** and **System Audio** are granted in the **Permissions** section of Settings.
- No meeting is recording.

- Feature ID: MUE-055
- Feature Name: Discard a recording
- Scenario Objective: Stop and discard on a live recording asks first, Return cancels, and with the keep box ticked the typed note stays on a Note only row with nothing processed.
- Exact Prompt: `I want to stop a meeting I just started and throw the audio away but keep the note I typed.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Meetings** in the sidebar.
2. Press Command-N on the **Meetings** list and wait until the header shows a running timer.
3. Click into the empty note area below the recording controls and type `Kestrelite frames stay`.
4. Press Command-K and look at the panel's groups.
5. Press Escape, then press Option-Command-period.
6. Press Return.
7. Press Option-Command-period again and tick **Keep my written notes as a note-only meeting**.
8. Press Command-Delete.

### Expected Signals

- Step 2: the new meeting opens with a running timer in the header and an X button beside **Stop**.
- Step 3: the note area holds the note you typed.
- Step 4: **Stop recording** leads the **Recording** group, and **Stop and discard…** with ⌥⌘. leads the **Delete** group, below **Organize** and above **Delete meeting…**.
- Step 5: a sheet titled **Stop and discard?** shows the meeting name at the head of its message, says nothing is processed, shows the keep box unticked and lists **Cancel**, **Stop and process instead** and **Stop and discard** last.
- Step 6: the sheet closes and the timer is still running.
- Step 7: the keep box is ticked.
- Step 8: the status chip reads **Note only**, the note is still in the note area, and no summary or notes export appears.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the row sits in the Delete group apart from Stop, Return cancels the sheet and the meeting stays as **Note only** with the typed note and no summary.
- FAIL when no sheet appears, Return discards, the meeting disappears together with the note, or a summary or notes export is written.

### Failure Triage

1. Check the note is still in the box before you press Option-Command-period.
2. Open the **Meeting** menu: **Stop and Discard Recording…** shows ⌥⌘. below a separator. If the key does nothing, check whether a system service claims Option-Command-period on this Mac.
3. Check that the header shows the running timer and not **Preparing** before you press the key.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the header never shows a running timer, so the discard row stays disabled.
- Undo: open the fixture meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/discard-recording.md`](../../feature-catalog/meeting-recording/discard-recording.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-055
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/discard-recording.md`
