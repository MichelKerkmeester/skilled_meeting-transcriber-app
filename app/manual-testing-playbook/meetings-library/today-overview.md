---
title: "MUE-247 -- Today overview"
description: "This scenario checks Today overview for MUE-247: the Up next line at All meetings names the next event with its armed action on Command-T, steps aside for a search and other places, and a live meeting row keeps Stop behind its warning."
version: 1.0.0.0
---

# MUE-247 -- Today overview

---

## 1. OVERVIEW

This scenario checks the day overview as the merged meetings browser shows it. At All meetings one Up next line above the day groups names the next event of the day, how many more are coming up and its armed Join or Add to meetings action with Command-T. Live, processing and failed meetings are ordinary rows with their status tags, and Stop keeps its one warning before a recording is finalized. The line steps aside for a search, a person filter and every other place. It is the first thing on the page, so a wrong event, a missing count or a Stop without its warning misleads every glance at it.

---

## 2. SCENARIO CONTRACT

Needs: recording, calendar-event

Preconditions:
- Skilled Transcriber is open and reads the calendar that holds the fixture calendar event.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and was made today.
- The fixture calendar event starts 30 minutes from now. Create it if it is not there yet, with a disposable test URL that opens nothing real.
- No meeting is recording.

- Feature ID: MUE-247
- Feature Name: Today overview
- Scenario Objective: The Up next line at All meetings names the next event with its time range, the count of more events today and the armed action on Command-T, its context menu carries the event's actions and capture mode, it steps aside for a search, a person filter and other places, and a live meeting row keeps Stop behind its warning.
- Exact Prompt: `I want to see what is coming up next at the top of my meetings.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and click **All meetings** in column 1.
2. Read the Up next line above the day groups, then the **Today** group under it.
3. Hover over the line's action button and read its tooltip.
4. Right-click the Up next line, read the Menu panel, pick **Switch to In person** and right-click the line again.
5. Press Command-T and close the test page it opens.
6. Type `lantern` in the search field and read the page, then press Escape.
7. Click **Unfiled** in column 1 and read the page, then click **All meetings** again.
8. Start a disposable live recording named `Fixture live check` and read its row and the line's action button.
9. Select the live row, press Command-K, read the panel and press Escape. Press Command-period, read the warning sheet, press Return to cancel, then press Command-period again and confirm.
10. Delete the fixture calendar event in your calendar, wait one minute and look at All meetings again.

### Expected Signals

- Step 2: the line reads **Up next** with the event's start and end, the event title, a count such as **2 more today** when more events follow, and the armed action, **Join & transcribe** or the join default chosen in Settings, with its Command-T key cap. The fixture recording is a row in the **Today** group with its status, time and length.
- Step 3: the tooltip names the action and its key.
- Step 4: the app's own Menu panel opens with the event's join actions, **Add to meetings**, **Add to folder…**, **Hide from Today** and the capture mode switch. After the switch the menu offers **Switch to Live meeting**.
- Step 5: Command-T runs the armed action once and opens the disposable test URL.
- Step 6: the line steps aside while the search holds text and comes back after Escape.
- Step 7: Unfiled shows no Up next line. All meetings brings it back.
- Step 8: the live meeting is a row in the **Today** group with a coral **Recording** tag, and the line's action reads **Join only** while a recording runs.
- Step 9: the action panel lists **Stop recording** and **Stop and discard**. Command-period opens one warning sheet naming `Fixture live check` and saying the recording will be finalized. Cancel is the default button, Return leaves the recording running, and confirming stops it once.
- Step 10: the Up next line is gone, or names the next later event when one exists.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the Up next line at All meetings names the next event with its times, the more-today count and the armed action on Command-T, its context menu opens the app's Menu panel with the event actions and capture mode, it steps aside for a search and in other places, the live meeting shows as a Recording row whose Stop opens one warning that cancels cleanly or stops once, and the deleted event leaves the line.
- FAIL when the line names the wrong event, shows outside All meetings or during a search, Command-T runs nothing or runs twice, a native menu opens from the line, the capture mode cannot be switched, a live meeting has no Stop action, Stop finalizes without its warning, Cancel stops the recording, or the deleted event stays after a minute.

### Failure Triage

1. Check that the calendar holding the event is turned on under **Settings** > **Meetings**, since the line reads only the calendars Skilled Transcriber follows.
2. Check whether **Only show events with a meeting link** is on and the event has its video call link, since that switch hides events without one.
3. Check whether a person filter chip sits beside the search field, since a person filter hides the line.
4. Check the time zone of the Mac, since the line reads the local day.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no calendar access.
- Undo: Delete the fixture calendar event if step 10 did not, delete the disposable fixture recording if it remains, and switch the event's capture mode back if it still exists.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/today-overview.md`](../../feature-catalog/meetings-library/today-overview.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-247
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/today-overview.md`
