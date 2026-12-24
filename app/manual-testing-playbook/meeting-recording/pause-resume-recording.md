---
title: "MUE-042 -- Pause and resume a recording"
description: "This scenario checks Pause and resume a recording for MUE-042: the Pause control holds a recording and the same control resumes it into one meeting."
version: 1.0.0.0
---

# MUE-042 -- Pause and resume a recording

---

## 1. OVERVIEW

This scenario checks that a meeting can be paused and resumed from the meeting header and from the menu bar without ending the meeting. It matters because a pause must keep one meeting and one transcript instead of stopping capture or starting a second meeting.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded with **Models**.
- Microphone access is granted for Skilled Transcriber in System Settings.
- The meeting window stays open while the meeting records.
- The fixture script is open and ready to read aloud.

- Feature ID: MUE-042
- Feature Name: Pause and resume a recording
- Scenario Objective: The action panel entry swaps between **Pause recording** and **Resume recording**, the menu bar offers the resume item while paused and one saved transcript holds the words from before and after the pause.
- Exact Prompt: `I want to pause a meeting recording for a moment and then carry on in the same meeting.`

### Exact Command Sequence

1. Open the menu bar icon and choose **Start meeting recording**.
2. Read the opening line of the fixture script aloud.
3. Press Command-K and choose **Pause recording**. Wait two minutes and note the time on the clock.
4. Open the menu bar icon and read the meeting items.
5. Press Command-K and choose **Resume recording**.
6. Read the closing line of the fixture script aloud.
7. Click **Stop** in the meeting header.
8. Open **Meetings**, open the new row and click **Transcript**.

### Expected Signals

- Step 3: the coral dot and timer in the header turn into an amber dot and **Paused**, and the panel now lists **Resume recording**.
- Step 4: the menu shows **Resume meeting recording** and **Stop meeting recording**.
- Step 5: the dot turns coral again, the timer returns and the panel lists **Pause recording**.
- Step 7: the meeting ends once and its row appears at the top of **Meetings**.
- Step 8: the transcript holds the opening line and the closing line. The closing line starts a line of its own with the time on the clock, at least two minutes after the opening line, and the length of the meeting leaves the pause out.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the panel entry swaps between **Pause recording** and **Resume recording**, the menu bar offers **Resume meeting recording** while paused and one saved transcript holds the words from before and after the pause, each at the time it was said.
- FAIL when the pause ends the meeting, the menu bar offers no **Resume meeting recording** while paused, the saved transcript misses the words read after the resume, or the closing line is early by the length of the pause.

### Failure Triage

1. Check that the meeting still records after the resume, because the header tag is coral again and the panel lists **Pause recording**.
2. Check the menu bar items, because the paused state is shared with the meeting header.
3. Check that only one new row appears in **Meetings**, because a second start makes a second meeting.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the meeting window is closed so the header control is out of reach.
- Undo: open **Meetings** and delete the fixture meeting row.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/pause-resume-recording.md`](../../feature-catalog/meeting-recording/pause-resume-recording.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-042
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/pause-resume-recording.md`
