---
title: "MUE-075 -- Upcoming meetings in the menu bar"
description: "This scenario checks Upcoming meetings in the menu bar for MUE-075: the Skilled Transcriber menu lists the next calendar meeting in a time group with its own submenu and the menu bar title carries that meeting."
version: 1.0.0.0
---

# MUE-075 -- Upcoming meetings in the menu bar

---

## 1. OVERVIEW

This scenario checks that the Skilled Transcriber menu lists the coming calendar meetings in time groups, each with its start and end time and with a submenu, and that the menu bar title names the next meeting. The menu is the quickest way to see what is coming without opening the window, so a missing row hides an event Skilled Transcriber already knows about.

---

## 2. SCENARIO CONTRACT

Needs: calendar-event, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Calendar access is granted, so Skilled Transcriber can read the calendar that holds the fixture event.
- **Only show events with a meeting link** is on and the fixture event carries its link.
- **Show next meeting in menu bar** is on.
- No other calendar event starts in the next hour.

- Feature ID: MUE-075
- Feature Name: Upcoming meetings in the menu bar
- Scenario Objective: The Skilled Transcriber menu lists the fixture event under a **Starts in** header with its submenu, and the menu bar title carries that meeting until the title switch is turned off.
- Exact Prompt: `I want to see my next meeting in the menu bar and open its details from the menu.`

### Exact Command Sequence

1. In Calendar, create the fixture calendar event with a start five minutes from now, a length of 15 minutes and the link in the location field.
2. Click **Meetings** in the sidebar, open **All meetings** and find that event on the **Up next** line.
3. Click the Skilled Transcriber icon in the menu bar.
4. Point at the row for `Lantern Orchard check-in` until its submenu opens.
5. Press Escape to close the menu.
6. Open **Settings…** from the Skilled Transcriber menu and click **Appearance**.
7. Find the **Show next meeting in menu bar** row and note its value.
8. Turn **Show next meeting in menu bar** off.

### Expected Signals

- Step 2: the **Up next** line at **All meetings** names `Lantern Orchard check-in` with its time range, or counts it in **N more today** when an earlier event comes first.
- Step 3: beside the icon the menu bar title shows a shortened form of the meeting title with the time left, and the open menu starts with a grey header line reading **Starts in** followed by the time left, then a row with `Lantern Orchard check-in` and a second line holding its start and end time.
- Step 4: the submenu shows **Record Meeting** and **Hide from Skilled Transcriber**.
- Step 8: the menu bar title no longer shows a meeting title.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the menu lists the fixture event under a **Starts in** header, its submenu holds both actions and the menu bar title carries the meeting until the switch is turned off.
- FAIL when the fixture event is missing from the menu or its submenu lacks **Record Meeting** or **Hide from Skilled Transcriber**, or the menu bar title keeps a meeting title after the switch is turned off.

### Failure Triage

1. Check that **Only show events with a meeting link** is on and that the event carries its link. An event with no join link is dropped from this list.
2. Check that **Upcoming meetings** on the **Calendars** section still covers the event start. **Today only** reaches midnight.
3. Check that the event starts within the next hour. A later event moves into a **Today** or **Tomorrow** group instead of the **Starts in** group.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no Calendar access is granted to Skilled Transcriber.
- Undo: set **Show next meeting in menu bar** back to the value noted in step 7, then delete the fixture calendar event.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/upcoming-in-menu-bar.md`](../../feature-catalog/meeting-detection/upcoming-in-menu-bar.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-075
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/upcoming-in-menu-bar.md`
