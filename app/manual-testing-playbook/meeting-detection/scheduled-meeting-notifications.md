---
title: "MUE-072 -- Scheduled meeting reminders"
description: "This scenario checks Scheduled meeting reminders for MUE-072: a reminder panel appears before the fixture calendar meeting starts and offers the three join actions."
version: 1.0.0.0
---

# MUE-072 -- Scheduled meeting reminders

---

## 1. OVERVIEW

This scenario checks that a calendar meeting with a join link raises a reminder panel before the meeting starts, at the lead time chosen in Settings. The reminder is how Skilled Transcriber tells a person that a meeting is close, so a missed panel leaves a meeting unseen until its start.

---

## 2. SCENARIO CONTRACT

Needs: calendar-event, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Calendar access is granted, so Skilled Transcriber can read the calendar that holds the fixture event.
- On the **Meetings** pane, **Scheduled meetings** is on.
- **Auto-record calendar meetings** is off.
- **Default action** reads **Join & transcribe**.
- No meeting recording is running and no other calendar event starts in the next ten minutes.

- Feature ID: MUE-072
- Feature Name: Scheduled meeting reminders
- Scenario Objective: A panel titled **Upcoming meeting** appears before the fixture event starts once **Reminder timing** is set to `3 minutes before`.
- Exact Prompt: `I want Skilled Transcriber to remind me a few minutes before a calendar meeting starts.`

### Exact Command Sequence

1. Open **Settings…** from the Skilled Transcriber menu and click the **Meetings** tab in the Settings page's section navigation.
2. Under **Meeting notifications**, read **Reminder timing** and note the value. It reads **At start** on a fresh install.
3. Set **Reminder timing** to `3 minutes before`.
4. In Calendar, create the fixture calendar event with a start five minutes from now, a length of 15 minutes and the link in the location field.
5. Click **Meetings** in the sidebar, open **All meetings** and find that event on the **Up next** line.
6. Leave Skilled Transcriber in the background and watch the top right corner of the screen for three minutes.

### Expected Signals

- Step 3: **Reminder timing** now reads `3 minutes before`.
- Step 5: the **Up next** line at **All meetings** names `Lantern Orchard check-in` with its time range, or counts it in **N more today** when an earlier event comes first.
- Step 6: a dark panel appears with the title **Upcoming meeting** and, under it, a second line holding the event title and the minutes left. A light gray button on the panel reads **Join & transcribe** with a chevron beside it, and with the pointer away from the panel it leaves by itself after about 15 seconds.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the panel titled **Upcoming meeting** appears one to three minutes before the event start and its join button reads **Join & transcribe**.
- FAIL when no panel appears before the event start, or the panel that appears does not carry a join button reading **Join & transcribe**.

### Failure Triage

1. Check the fixture event in Calendar and confirm the link sits in its location field. An event with no join link is never reminded about.
2. Check that **Scheduled meetings** still reads on and that **Auto-record calendar meetings** is off. With auto-record on, Skilled Transcriber still reminds before the event and also starts a recording once the event has started, which this scenario does not want.
3. Quit and reopen Skilled Transcriber and wait for the next calendar check. A check that ran while the event was still outside the window does not consume the reminder.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no Calendar access is granted to Skilled Transcriber.
- Undo: set **Reminder timing** back to the value noted in step 2, then delete the fixture calendar event.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/scheduled-meeting-notifications.md`](../../feature-catalog/meeting-detection/scheduled-meeting-notifications.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-072
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/scheduled-meeting-notifications.md`
