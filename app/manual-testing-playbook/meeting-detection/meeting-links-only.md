---
title: "MUE-077 -- Meetings with a link only"
description: "This scenario checks Meetings with a link only for MUE-077: an event without a join link leaves the calendar lists while the switch is on and comes back when it is off."
version: 1.0.0.0
---

# MUE-077 -- Meetings with a link only

---

## 1. OVERVIEW

This scenario checks that **Only show events with a meeting link** keeps calendar events without a join link off the **Up next** line and out of the menu bar list, and that turning the switch off brings them back. The switch starts on, so a person who adds a plain calendar event sees nothing at first and needs to know which switch hides it.

---

## 2. SCENARIO CONTRACT

Needs: calendar-event, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Calendar access is granted, so Skilled Transcriber can read the calendar that holds the fixture event.
- **Only show events with a meeting link** is on.
- No other calendar event starts in the next hour.

- Feature ID: MUE-077
- Feature Name: Meetings with a link only
- Scenario Objective: With the switch on, removing the join link from the fixture event takes its card out of **Today** and its row out of the menu bar list, and turning the switch off brings the card back.
- Exact Prompt: `I added a calendar event without a link and I want to know why Skilled Transcriber does not list it.`

### Exact Command Sequence

1. Open **Settings…** from the Skilled Transcriber menu and click the **Meetings** tab in the Settings page's section navigation.
2. Under **Calendars**, read **Only show events with a meeting link** and note the value. It is on.
3. In Calendar, create the fixture calendar event with a start five minutes from now, a length of 15 minutes and the link in the location field.
4. Click **Meetings** in the sidebar, open **All meetings** and look at the **Up next** line.
5. In Calendar, clear the location field of that event and save it.
6. Return to Skilled Transcriber and wait up to a minute.
7. Open the Skilled Transcriber menu in the menu bar.
8. Turn **Only show events with a meeting link** off on the **Meetings** pane.

### Expected Signals

- Step 4: **Today** shows a card for `Lantern Orchard check-in` with its time range and **Join & transcribe**, or the join default action chosen in Settings.
- Step 6: the card is gone from **Today** and the count line no longer counts it.
- Step 7: the Skilled Transcriber menu does not list that event.
- Step 8: the card is back in **Today** when you return to the **Meetings** list, now with **Add to meetings** as its action.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the event leaves **Today** and the menu bar list while the switch is on and returns as soon as the switch is off.
- FAIL when the event stays listed without a link while the switch is on, or it does not come back when the switch is off.

### Failure Triage

1. Check the event in Calendar. The location field must be empty and the change saved.
2. Check that a minute has passed. Skilled Transcriber rereads the calendar on a timer and when the calendar changes.
3. Check that **Upcoming meetings** on the **Calendars** section still covers the event start. **Today only** reaches midnight.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no Calendar access is granted to Skilled Transcriber.
- Undo: set **Only show events with a meeting link** back to the value noted in step 2, then delete the fixture calendar event.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/meeting-links-only.md`](../../feature-catalog/meeting-detection/meeting-links-only.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-077
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/meeting-links-only.md`
