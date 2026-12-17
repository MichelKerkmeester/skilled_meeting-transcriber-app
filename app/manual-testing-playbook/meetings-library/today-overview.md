---
title: "MUE-268 -- Today overview"
description: "This scenario checks Today overview for MUE-268: the Today band shows the fixture recording and the fixture calendar event as cards of today, folds finished meetings into the Finished disclosure, and names the next event or the quiet line on an empty day."
version: 1.0.0.0
---

# MUE-268 -- Today overview

---

## 1. OVERVIEW

This scenario checks the Today band at the top of the Meetings list. A finished meeting folds into one quiet Finished (N) disclosure so live and upcoming meetings keep full card size and visual priority. Expanding the disclosure shows compact single-line rows. It also checks the action row on each card type as a real button: the upcoming card's armed join row and the live card's Stop row, with hover and pressed feedback, a separate capture mode hit area, and one warning before Stop finalizes a recording. The band covers zero-upcoming and many-finished days, Command-T, the fixture calendar event and the way the band leaves for a search. The band is the first thing on the page, so a wrong day, a missing event, a full-size finished card or a missing warning misleads every glance at it.

---

## 2. SCENARIO CONTRACT

Needs: recording, calendar-event

Preconditions:
- Muesli is open and reads the calendar that holds the fixture calendar event.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and was made today, with status Notes ready or Note.
- The fixture calendar event starts 30 minutes from now. Create it if it is not there yet, with a disposable test URL that opens nothing real.
- No meeting is recording.
- At least one folder holds no meeting of today.
- Disposable invented meetings can be created for the only-finished day and the seven-finished day, and removed again after the pass.

- Feature ID: MUE-268
- Feature Name: Today overview
- Scenario Objective: The band lists today's active cards in time order and folds finished meetings into one calm Finished (N) disclosure with compact rows when expanded, keeps zero-upcoming and many-finished days readable, and reaches the next meeting or the latest finished row from Command-T. Each card's action row runs its action with hover and pressed feedback, and Stop asks for a warning before it finalizes a recording.
- Exact Prompt: `I want to see everything on my day at the top of my meeting list.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Read the header of the band under the search field.
3. Read the active cards of the band from left to right, then the quiet Finished (N) line below them.
4. Read the thin line under the cards.
5. Click the Finished (N) line once to expand it and read the compact rows. Press Space to collapse it, press Space again to expand it, then press Return to collapse it.
6. Hover over the action row of the fixture event card, then hold the pointer pressed on it and move off. Read its tooltip. Click each segment of the capture mode control and read the action row after each click.
7. Click the action row of the fixture event card once and close the test page it opens. Click the card body once and read the bottom bar.
8. Press the down arrow until the card of the fixture event is highlighted, then read the bottom bar.
9. Click the Finished (N) line to expand it. Press the down arrow to a finished row, read the bottom bar, press Return to open the meeting, then go back to the list. Select a finished row, click the Finished (N) line to collapse the group, and read what holds the selection.
10. With the fixture event before it ends, press Command-T and read the highlighted card. On a day with only finished meetings, press Command-T and read the highlighted row and the expanded group.
11. Open a disposable day with two finished meetings and zero upcoming meetings, one Notes ready and one Note, with a later event on a following day, and read the band.
12. Open a disposable day with seven finished meetings, read the collapsed disclosure, expand it, count the rows and read the line under them, then check the meetings list below.
13. Press Command-K, read the panel, then press Escape.
14. Type `lantern` into the field whose placeholder reads **Search meetings…**, then clear it.
15. Open the scope menu right of the search field, pick a folder that holds no meeting of today and read the page, then pick **All meetings**.
16. Start a disposable live recording named `Fixture live check` so a live card joins the band, then read the upcoming card's action row and both rows' hover, press and focus states. Click the **Join only** row and close the test page it opens. Click the **Stop** row once, read the warning sheet, and press Escape. Click the **Stop** row again and confirm with **Stop recording** or Command-Delete. Start another disposable recording, press Command-period, read the warning sheet, press Return to cancel, then press Command-period again and confirm.
17. Delete the fixture calendar event in your calendar, wait one minute and look at the band again.

### Expected Signals

- Step 2: the header reads **Today** with today's weekday, day and month, a count line that includes `1 recorded` and `1 coming up`, and the **next meeting** hint with its Command-T key cap.
- Step 3: the event shows as a full upcoming card with its time range and **Join & transcribe**, or the join default action chosen in Settings, with a Return key cap when it is the selected card or the next upcoming card. A processing, failed or live meeting keeps a full card. The finished fixture recording is not a full card; it sits in **Finished (1)** below the active cards, with no card surface or border.
- Step 4: the line spans the working day with a gray mark for the recording, a mark for the event and a coral tick at the current time.
- Step 5: expanding shows compact single-line rows in the meetings list's own layout: the waveform or note icon, the title, then the start time and short duration on the right, with no status badge, no card border and no action row. The **Finished** label and the row titles start at one left edge. Space and Return toggle the group, Space also while the empty search field holds the focus, and the disclosure keeps its selection plate and hover or focus feedback.
- Step 6: the action row shows a visible hover fill and a pressed state, and its tooltip reads the action with its shortcut in words, such as **Join & transcribe (Return)**. Each capture mode segment switches the mode and leaves the action row unchanged.
- Step 7: the row click opens the disposable test URL once and does not switch the capture mode; the body click selects the card and runs no stop or join.
- Step 8: the highlighted card shows a Return key cap after its action, and the bottom bar shows the same action with a Return key cap. Return on a live card opens its notes, never Stop. The first upcoming card keeps its brighter edge.
- Step 9: one click selects the finished row, Return opens the meeting and the bottom bar names **Open meeting**, and no finished row shows Stop, a join action or a capture mode control. When the group collapses with a finished row selected, focus returns to the Finished (N) disclosure.
- Step 10: Command-T selects the live card if one is recording, else the next card that has not ended. On an only-finished day it expands the finished group and selects the latest finished row.
- Step 11: the band shows the **Today** header, the count line `2 recorded`, the **Next:** line for the later event, the collapsed **Finished (2)** disclosure and the day line. It never shows **Nothing today yet** while cards exist.
- Step 12: the collapsed label reads **Finished (7)**. Expanded, it shows the five most recent finished rows in time order and the quiet line `2 earlier in the meetings list below`. The meetings list below still holds all seven.
- Step 13: the panel lists the event's join actions, **Add to meetings**, **Add to folder…** and **Hide from Today**, then closes.
- Step 14: the band steps aside while the search holds text and comes back when it is cleared.
- Step 15: the scope menu shows a down chevron after its label. The folder shows no band, since it has no meeting of today; a folder that holds one shows a band with only its own meetings and no calendar event. **All meetings** brings the band back.
- Step 16: the live card shows its **Stop** row and the upcoming card reads **Join only** while a recording runs. Both rows show the hover fill, the pressed feedback and a focus ring on keyboard focus. The **Join only** click opens the test URL once and never switches the capture mode. The **Stop** click opens one warning sheet naming `Fixture live check` and saying the recording will be finalized; Cancel is the default button, Escape leaves the recording running and **Stop recording** or Command-Delete stops it once. Command-period opens the same warning sheet; Return cancels, and confirming stops it once.
- Step 17: the event card is gone and the count line no longer mentions `coming up`. With only finished meetings left the band shows the finished meeting folded into Finished (1), not **Nothing today yet**. On a day with no cards at all the band reads **Nothing today yet** and still names the next event when there is one.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the band shows active cards of today in time order with finished meetings folded behind a quiet Finished (N) disclosure, expands to compact single-line rows with no action row, covers zero-upcoming and seven-finished days, runs the event card and Command-T from the keyboard, returns focus to the disclosure on collapse, both action rows run their action with hover and pressed feedback, Stop from the row and Command-period each open one warning that names the meeting and cancels cleanly or stops once on confirm, hides the band for a search and a folder without a meeting of today, and leaves the band when the event is deleted.
- FAIL when a finished meeting draws as a full-size card, a finished row shows Stop, a join action or a capture control, the only-finished day shows **Nothing today yet**, the seven-finished day shows more than five rows without the overflow line, Command-T misses the 059 rule, a card of today is missing, a card of another day shows, the count line is wrong, an action row does nothing or reads human text twice to VoiceOver, a body click stops or joins, a capture mode click runs the row action, Cancel stops the recording, or the deleted event stays after a minute.

### Failure Triage

1. Check that the finished meeting has status Notes ready or Note, since processing and failed meetings stay full cards.
2. Check that the calendar holding the event is turned on under **Settings** > **Meetings**, since the band reads only the calendars muesli follows.
3. Check whether **Only show events with a meeting link** is on and the event has its video call link, since that switch hides events without one.
4. Check the time zone of the Mac, since the band shows the local day and ends it at local midnight.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no calendar access.
- Undo: Delete the fixture calendar event if step 17 did not, delete the disposable fixture recordings if any remains, remove the disposable invented meetings, and restore the fixture recording if its status was changed.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/today-overview.md`](../../feature-catalog/meetings-library/today-overview.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-268
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/today-overview.md`
