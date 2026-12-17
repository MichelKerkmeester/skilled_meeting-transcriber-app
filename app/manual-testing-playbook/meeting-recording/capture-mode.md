---
title: "MUE-221 -- Live meeting or In person"
description: "This scenario checks Live meeting or In person for MUE-221: an upcoming card switches its mode with one click and Command-L, the meeting starts in it, and a live switch moves to the other mode or reads the old one back."
version: 1.0.0.0
---

# MUE-221 -- Live meeting or In person

---

## 1. OVERVIEW

This scenario checks that a meeting's capture mode can be picked on its Today card before it starts and switched while it records. It matters because an in-room meeting must not open the call tap, and a switch that cannot apply must show the mode the meeting really records in.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission, calendar-event

Preconditions:
- Muesli is installed and open on **Meetings**.
- A meeting transcription model is downloaded with **Models**.
- Microphone access is granted for muesli in System Settings.
- Calendar access is granted and today has an invented event with a meeting link that starts within the hour.
- **Settings > Meetings > Recording > Capture mode** is **Automatic**.
- The fixture script is open and ready to read aloud.

- Feature ID: MUE-221
- Feature Name: Live meeting or In person
- Scenario Objective: The upcoming card switches between Live meeting and In person by click and by Command-L, the meeting starts in the chosen mode, a live switch moves the control and the recording tag, and the finished meeting names both modes in its header line.
- Exact Prompt: `I'm in the room for this one, so record only my mic, and switch to the call if someone dials in.`

### Exact Command Sequence

1. In the Today band, hold the pointer over the two-segment control at the end of the linked event's time line.
2. Click the right segment of that control.
3. Press Command-T, select the same card with the arrow keys and press Command-L twice.
4. Click the right segment again so the card shows In person, then press Return on the card.
5. Read the opening line of the fixture script aloud.
6. In the meeting header, click the left segment of the control beside Stop.
7. Read the closing line of the fixture script aloud.
8. Click **Stop** in the meeting header, then open the finished meeting from **Meetings**.

### Expected Signals

- Step 1: the tooltip names the mode in force, Live meeting, and says Command-L switches it.
- Step 2: the right segment takes the plate and the bar reads that the event records In person.
- Step 3: the first Command-L moves the card back to Live meeting and the second to In person.
- Step 4: the meeting starts and its recording tag reads **Recording · In person** with the right segment selected.
- Step 6: the left segment takes the plate and the tag reads **Live meeting**. With audio capture refused instead, the control returns to In person and the bar reads **Couldn't switch to Live meeting**.
- Step 8: the header line of the finished meeting reads **Live meeting, then In person** or **In person, then Live meeting** as the switch landed.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card switches by click and by Command-L, the meeting starts In person, the live switch moves the control and the tag together, or a refusal reads the old mode back with the bar notice, and the finished header names both modes.
- FAIL when the card ignores the click or Command-L, the meeting starts as a Live meeting after the card showed In person, the control shows a mode the tag does not, or a refused switch leaves the control on the mode it could not reach.

### Failure Triage

1. Check that the card and the recording use the same event, because a choice is kept by event id until that recording starts.
2. Check the Capture mode setting, because it decides the mode of a card nobody switched.
3. Check audio capture access in System Settings, because a switch to Live meeting is refused without it.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no calendar event with a link today.
- Undo: open **Meetings** and delete the fixture meeting row.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/capture-mode.md`](../../feature-catalog/meeting-recording/capture-mode.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-221
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/capture-mode.md`
