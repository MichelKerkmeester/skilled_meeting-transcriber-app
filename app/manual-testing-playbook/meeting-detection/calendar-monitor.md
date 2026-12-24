---
title: "MUE-068 -- Calendar monitoring"
description: "This scenario checks Calendar monitoring for MUE-068: an event created, renamed or deleted in Apple Calendar reaches the meeting list without a restart"
version: 1.0.0.0
---

# MUE-068 -- Calendar monitoring

---

## 1. OVERVIEW

This scenario checks that Skilled Transcriber follows changes in Apple Calendar while it stays open. The same monitor supplies the meeting titles and the saved participants of a calendar-linked recording, so a stale read shows up as a wrong title. Participants come from the same events and the fixture event has no invitees, so this run does not cover them.

---

## 2. SCENARIO CONTRACT

Needs: calendar-event, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Skilled Transcriber holds Calendar access, shown as **Access granted** with a check icon in the **Calendars on this Mac** card of the **Calendars** section in the **Meetings** pane.
- Every calendar is included in the **Calendars** section.
- Apple Calendar is open.
- No event titled `Lantern Orchard check-in` exists today.
- No meeting is recording.

- Feature ID: MUE-068
- Feature Name: Calendar monitoring
- Scenario Objective: An event created, renamed and deleted in Apple Calendar appears, changes and leaves the **Up next** line while Skilled Transcriber stays open.
- Exact Prompt: `I want to see a meeting I just added to my calendar in Skilled Transcriber without restarting it.`

### Exact Command Sequence

1. In Skilled Transcriber, click **Meetings** in the sidebar.
2. In Apple Calendar, create the fixture calendar event `Lantern Orchard check-in` starting five minutes from now with `https://meet.google.com/abc-defg-hij` in the location field.
3. Return to Skilled Transcriber without quitting it and wait a minute.
4. In Apple Calendar, change the title of that event to `Lantern Orchard check-in moved`.
5. Return to Skilled Transcriber and wait a minute.
6. In Apple Calendar, delete the event.
7. Return to Skilled Transcriber and wait a minute.

### Expected Signals

- Step 3: on the **Meetings** page at **All meetings**, the **Up next** line above the day groups names `Lantern Orchard check-in` with its time range when it is the next event of today, or counts it in **N more today** when an earlier event comes first.
- Step 5: the event's **Today** card now reads `Lantern Orchard check-in moved`.
- Step 7: the event's card is gone and the count in the **Today** header is one lower. When no other event of today is left, the header names the next event of the coming days or reads **No more meetings today**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the new event shows on the **Up next** line or in its count, its new title replaces the old one and it leaves after the delete, all without a restart.
- FAIL when the event never shows on the **Up next** line or in its count or an old title or a deleted event stays on the page after a minute.

### Failure Triage

1. Click **Meetings** again to draw the page afresh, then check the **Calendars** section lists the calendar that holds the event.
2. Check the **Calendars on this Mac** card reads **Access granted** and confirm in System Settings that the switch for Skilled Transcriber is on.
3. Check that the search field is empty and the scope menu shows **All meetings**, since a search hides the **Up next** line and a folder does not show it.
4. Check that the fixture event starts before midnight, since cards show only for today.
5. Wait one more minute, since the app also refreshes the list on its own timer.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Calendar access is not granted to Skilled Transcriber.
- Undo: delete the `Lantern Orchard check-in` event in Apple Calendar if it is still there.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/calendar-monitor.md`](../../feature-catalog/meeting-detection/calendar-monitor.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-068
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/calendar-monitor.md`
