---
title: "MUE-266 -- Model choice per meeting"
description: "This scenario checks Model choice per meeting for MUE-266: a stored choice is used by its event, a change during the meeting takes over without a gap, and the default stays as it was."
version: 1.0.0.0
---

# MUE-266 -- Model choice per meeting

---

## 1. OVERVIEW

This scenario checks the model control before, during and after a meeting with models on this Mac only. It matters because a choice for one meeting must never change the default, and a change during a meeting must never cost audio.

---

## 2. SCENARIO CONTRACT

Needs: recording, calendar-event, model-download, permission

Preconditions:
- Skilled Transcriber is open and Privacy mode is off.
- **Parakeet Live** and two meeting transcription models are downloaded in **Models**. At least one listed model is not downloaded.
- Microphone access and system audio access are granted.
- The fixture calendar event is in the calendar that the app reads.
- Note the values of **Live transcript model** and **Final transcript** in the meeting settings first.

- Feature ID: MUE-266
- Feature Name: Model choice per meeting
- Scenario Objective: The event starts with its stored model, the live model changes while recording, and the default in Settings keeps its value.
- Exact Prompt: `I want to pick the transcription model for my next meeting and change it while the meeting runs.`

### Exact Command Sequence

1. Open **Meetings** and find the model control in the header. Open it and read its sections.
2. Close it. On the **Up next** card of `Lantern Orchard check-in`, open the model control, choose **Final transcript** and pick the downloaded model that is not the default.
3. Open **Final transcript** in the same control again and read the models that are not downloaded.
4. Start the recording from the event and read the model control in the date line under the meeting title.
5. Read two lines of the fixture script aloud. Open the control, choose **Live text** and pick **Off**. Read two more lines, then pick **Parakeet Live** again and read two more.
6. Rest the pointer on the recording pill and find the same control in the floating transcript.
7. Click **Stop** and wait until the meeting is finished.
8. Click **Re-transcribe** and read which model is marked.
9. Open the meeting settings and read **Final transcript**.

### Expected Signals

- Step 1: the control names the default model. Its sections are **Default for new meetings** and **Only the next meeting you start**.
- Step 2: the control on the card names the picked model.
- Step 3: each of those models offers **Download**.
- Step 4: the control names the model picked in step 2.
- Step 5: live text stops with **Off** and returns with **Parakeet Live**. The timer runs on.
- Step 6: the floating transcript holds the control with the same names.
- Step 7: the transcript holds all six lines and the header names the picked model.
- Step 8: the model from step 2 is marked and highlighted.
- Step 9: the row reads the value you noted.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the event records with its stored model, the live model changes without losing a line, the header names the model that made the transcript and the default is unchanged.
- FAIL when the stored choice is ignored, a line is missing from the transcript, the default changes without **Make this the default**, or a model that is not downloaded is missing from the list.

### Failure Triage

1. Read the note under the recording bar. It says when a chosen model could not run and which one took over.
2. Check in **Models** that both meeting models read **Downloaded** or **Active**.
3. A meeting that you start without the event uses the choice under **Only the next meeting you start**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example only one meeting transcription model is downloaded.
- Undo: set **Live transcript model** and **Final transcript** back when they differ from your note. Delete the fixture meeting and the calendar event.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/meeting-model-choice.md`](../../feature-catalog/meeting-recording/meeting-model-choice.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-266
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/meeting-model-choice.md`
