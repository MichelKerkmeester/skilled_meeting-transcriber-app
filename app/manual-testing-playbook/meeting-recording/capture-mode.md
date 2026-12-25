---
title: "MUE-200 -- Live meeting or In person"
description: "This scenario checks Live meeting or In person for MUE-200: the menu of an upcoming Today card switches an upcoming event's mode, the meeting starts in it, and a live switch moves to the other mode or reads the old one back."
version: 1.0.0.0
---

# MUE-200 -- Live meeting or In person

---

## 1. OVERVIEW

This scenario checks that a meeting's capture mode can be picked on a Today card before it starts and switched while it records. It matters because an in-room meeting must not open the call tap, and a switch that cannot apply must show the mode the meeting really records in.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission, calendar-event

Preconditions:
- Skilled Transcriber is installed and open on **Meetings**.
- A meeting transcription model is downloaded with **Models**.
- Microphone access is granted for Skilled Transcriber in System Settings.
- Calendar access is granted and today has an invented event with a meeting link that starts within the hour.
- **Settings > Meetings > Recording > Capture mode** is **Automatic**.
- The fixture script is open and ready to read aloud.

- Feature ID: MUE-200
- Feature Name: Live meeting or In person
- Scenario Objective: The menu of an upcoming Today card switches the event between Live meeting and In person, the meeting starts in the chosen mode and a live switch from the capture mode chip beside Stop moves the chip's mode word to the new mode. An accepted scripted recording names In person and then Live meeting. A refused switch leaves the summary as In person.
- Exact Prompt: `I'm in the room for this one, so record only my mic, and switch to the call if someone dials in.`

### Exact Command Sequence

1. On **Meetings**, click **All meetings** in column 1 and right-click the **Today** card of the linked event.
2. Pick **Switch to In person** in the Menu panel.
3. Right-click the line again, pick **Switch to Live meeting**, then right-click it once more and pick **Switch to In person**.
4. Press Command-T to join the event and start its recording.
5. Read the opening line of the fixture script aloud.
6. In the meeting header, click the capture mode chip beside Stop and pick **Live meeting** in the menu it opens.
7. Read the closing line of the fixture script aloud.
8. Click **Stop** in the meeting header, then open the finished meeting from **Meetings**.

### Expected Signals

- Step 1: the app's own Menu panel opens with the event's actions and **Switch to In person**, since the event starts as a Live meeting.
- Step 2: the menu closes and the event now records In person.
- Step 3: after the first switch to In person, the menu offers **Switch to Live meeting**. After the second switch to Live meeting, it offers **Switch to In person**, so the event ends on In person.
- Step 4: the meeting starts and the bar shows the state word **Recording** with the running timer, then a divider, then the mode control reading **In person** (its menu titled **Capture mode, In person**).
- Step 6: the chip opens a menu titled **Capture mode, In person** whose **Capture mode** section lists **Live meeting** and **In person** with the mode in force checked. After the switch the chip's mode word reads **Live meeting**. With audio capture refused instead, the chip reads In person back and the bar reads **Couldn't switch to Live meeting**.
- Step 8: the accepted scripted recording reads **In person, then Live meeting** in the finished meeting header. A refused switch leaves the summary as **In person** rather than naming both modes.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the menu of an upcoming Today card switches the event both ways with the expected menu titles and the meeting starts In person. The live switch moves the chip's mode word to the new mode or a refusal reads the old mode back on the chip with the bar notice. The accepted finished header reads **In person, then Live meeting**. A refused switch leaves the summary as **In person**.
- FAIL when the menu switch does not hold, the meeting starts as a Live meeting after the menu set In person, the chip's mode word does not read the new mode after an accepted switch, or a refused switch leaves the chip on the mode it could not reach.

### Failure Triage

1. Check that the card and the recording use the same event, because a choice is kept by event id until that recording starts.
2. Check the Capture mode setting, because it decides the mode of an event nobody switched.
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
- Playbook ID: MUE-200
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/capture-mode.md`
