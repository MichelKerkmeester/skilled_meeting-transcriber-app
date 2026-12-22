---
title: "MUE-086 -- Save a participant as a contact"
description: "This scenario checks Save a participant as a contact for MUE-086: a contact created from the participants menu is written to Apple Contacts and attached to the meeting."
version: 1.0.0.0
---

# MUE-086 -- Save a participant as a contact

---

## 1. OVERVIEW

This scenario checks the **Create New Contact** sheet of a meeting. The sheet writes the fixture person to Apple Contacts and the meeting then lists that person. It matters because this is the only way a person of a meeting also lands in Apple Contacts.

---

## 2. SCENARIO CONTRACT

Needs: recording, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A fixture recording of the fixture script exists in **Meetings**, it is completed and it lists no people yet. Record the fixture script through the app first if the library has none.
- Contacts access for Skilled Transcriber is granted in System Settings.
- No contact named `Captain Teasel` exists in Apple Contacts.

- Feature ID: MUE-086
- Feature Name: Save a participant as a contact
- Scenario Objective: A new contact typed into the sheet is saved to Apple Contacts and then listed as a person of the meeting.
- Exact Prompt: `I want to add the person I met with as a new contact on this Mac.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and open the fixture recording.
2. Press Shift-Command-P for **Edit people…**.
3. Open the **Add person** menu and choose **Create New Contact…**.
4. Look at **Save contact** while **First name** and **Last name** are empty.
5. Type `Captain` into **First name** and `Teasel` into **Last name**.
6. Click **Save contact**.
7. Press Shift-Command-P for **Edit people…** again, which opens the popover under the meta line.

### Expected Signals

- Step 2: a popover titled **People** opens with **No one has been added yet.**
- Step 3: a sheet titled **New contact** opens with **First name**, **Last name** and **Email (optional)** fields and the line **Enter a first or last name**.
- Step 4: **Save contact** is greyed out.
- Step 5: **Save contact** becomes active.
- Step 6: the sheet closes and the header control shows `Captain Teasel`.
- Step 7: the **People** popover lists `Captain Teasel` as a person of this meeting.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the sheet saves without an alert and the meeting lists `Captain Teasel` as a person.
- FAIL when **Save contact** stays greyed out after a name is typed, or the sheet reports that the contact could not be saved, or the gray line under the title still names no one after the sheet closes.

### Failure Triage

1. Open Contacts and search for `Captain Teasel` to see whether the person was written.
2. Open System Settings, Privacy and Security, Contacts and check that Skilled Transcriber is allowed.
3. Open the meeting again and check the **People** popover for the person.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Contacts access for Skilled Transcriber is refused.
- Undo: remove `Captain Teasel` from the meeting with the remove button in its **People** row, then delete the `Captain Teasel` contact in Contacts. If you recorded a new fixture recording for this run, delete it with **Delete meeting…** in the Command-K panel.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meeting-contacts.md`](../../feature-catalog/meetings-library/meeting-contacts.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-086
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meeting-contacts.md`
