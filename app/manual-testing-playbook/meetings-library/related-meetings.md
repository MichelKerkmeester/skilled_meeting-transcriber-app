---
title: "MUE-091 -- Related meetings"
description: "This scenario checks Related meetings for MUE-091: the context rail lists the meetings that share a person with the open meeting first, then the other meetings of its folder, and a click opens one of them."
version: 1.0.0.0
---

# MUE-091 -- Related meetings

---

## 1. OVERVIEW

This scenario checks the related groups of the context rail beside the document of a meeting, which list the meetings that share a person first and then the other meetings of the folder. It needs two fixture recordings that both list `Captain Teasel` and it opens the other one from the **With the same people** group. It matters because the people of a meeting are what link it to the rest of the library.

---

## 2. SCENARIO CONTRACT

Needs: recording, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Two fixture recordings of the fixture script exist in **Meetings** and both are completed. Record the fixture script twice through the app first if the library has none.
- Both recordings list the same `Captain Teasel` contact as a person. Create the contact once with **Create new contact…** and add it to the other recording with **Choose from Contacts…**.
- Contacts access for Skilled Transcriber is granted in System Settings.

- Feature ID: MUE-091
- Feature Name: Related meetings
- Scenario Objective: The **With the same people** section lists the other meeting that shares the name and the chosen row opens that meeting.
- Exact Prompt: `I want to see the other meetings I had with the person in this one.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and open one of the two fixture recordings.
2. Click **Notes** if the meeting opens on **Transcript**.
3. Scroll the context rail beside the document to its end.
4. Read the section **With the same people**.
5. Click the row of the other fixture recording.
6. Look at the start time at the top of the meeting that opens.

### Expected Signals

- Step 3: the rail beside the document ends with a heading that reads **With the same people**.
- Step 4: one row shows the other fixture recording's title with its day and duration beside it.
- Step 5: the other fixture recording opens.
- Step 6: the start time at the top is not the start time of the first recording.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the **With the same people** section lists the other fixture recording and the chosen row opens that meeting.
- FAIL when no section appears although both meetings list the same `Captain Teasel` contact, or the chosen row leaves the first meeting open.

### Failure Triage

1. Check that `Captain Teasel` was added in both meetings from the same contact, not typed by name.
2. Widen the window past 760 points when the rail is missing, since the rail hides below the narrow breakpoint.
3. Quit and reopen Skilled Transcriber, then open the meeting again.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the two recordings do not share a contact.
- Undo: if you created the `Captain Teasel` contact for this run, delete it in Contacts. If you recorded a second fixture recording, open it and delete it with **Delete meeting…** in the Command-K panel.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/related-meetings.md`](../../feature-catalog/meetings-library/related-meetings.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-091
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/related-meetings.md`
