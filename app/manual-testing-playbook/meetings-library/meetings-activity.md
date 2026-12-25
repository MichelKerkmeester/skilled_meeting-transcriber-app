---
title: "MUE-141 -- Meetings activity feed"
description: "This scenario checks the Meetings activity feed for MUE-141: the Meetings scope menu turns the page into one keyboard list of the fixture meeting and the fixture dictation by day, its search, scope and date menu narrow it, and a meeting opens with the full meeting page, its path and page actions and no separate meetings column."
version: 1.0.0.0
---

# MUE-141 -- Meetings activity feed

---

## 1. OVERVIEW

This scenario checks that the Meetings page's activity scope shows the fixture recording and a dictation in one day-grouped list of one-line rows, and that the search field, the scope menu and the date menu each narrow it. It also checks that Return opens the meeting on the full meeting page, its path and page actions and no separate meetings column, that a figure in the gray line opens the matching Insights section and that the Timeline page is gone from the sidebar. The feed is how a person finds an earlier recording without knowing which page holds it.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording exists: record the fixture script through the app, or use an earlier fixture recording that is still in the library.
- The fixture meeting shows **Completed** in **Meetings**.
- A dictation exists that holds the word `lantern`.
- The Meetings scope menu right of the search field shows **All meetings**, and the date menu at the end of the search row shows no label beside its icon.

- Feature ID: MUE-141
- Feature Name: Meetings activity feed
- Scenario Objective: The feed shows both fixture records by day, the search, the scope and the date menu each narrow it, Return opens the meeting with the full meeting page, its path and page actions and no separate meetings column and the sidebar has no Timeline row.
- Exact Prompt: `I want to see everything I recorded in one list and narrow it down to one word or one day.`

### Exact Command Sequence

1. Open Skilled Transcriber, read the **Capture** section of the sidebar and click **Meetings**.
2. Open the scope menu that shows **All meetings** and choose **All activity** under **Activity**.
3. Read the day header above the fixture meeting row.
4. Type `Kestrelite` into the field whose placeholder reads **Search activity…**.
5. Open the scope menu, which now shows **All activity**, and choose **Dictations**.
6. Choose **All activity** again, clear the search field, press the down arrow until the fixture meeting row is highlighted and press Return, then press Escape.
7. Open the date menu at the right end of the gray line under the search field and choose **Last 2 days**.
8. Press Command-K, choose **Activity type** and choose **Meetings**.
9. Choose **All activity** in the scope menu again and click the figure that ends in **day streak**.

### Expected Signals

- Step 1: **Capture** lists **Dictations** and **Insights** and no **Timeline** row. The Meetings page shows no line of figures. Its search row ends with the **Privacy** switch, whose 12 point explanation shows on hover and focus before toggling, and the date menu.
- Step 2: the chip reads **All activity**, the placeholder reads **Search activity…**, the path reads **Meetings** and then **All activity**, a gray line under the search shows the **day streak**, **words**, **WPM** and **meetings** figures drawn by the shared `TranscriberStatsLine`, and rows of every kind sit one line each under upper-case day headers; the action bar at the top reads **All activity** and names the highlighted row's action with a Return key cap.
- Step 3: the header is **Today** or **Yesterday** or a date. The meeting row beneath it looks as it does on the meetings list: the waveform glyph, the fixture meeting title, then its start time and its length on the right.
- Step 4: the list narrows to the rows whose text holds `Kestrelite` and the dictation row drops out. Each row ends its gray text with a count such as **2 matches**, and the search bar shows the total after the field.
- Step 5: only dictation rows remain, the chip reads **Dictations** and the search text is still there.
- Step 6: the action bar at the top reads **Open meeting**, Return opens the fixture meeting with the full meeting page, its path and page actions and no separate meetings column, and Escape returns to the feed, still on **All activity**.
- Step 7: the list holds entries from the last two days only and the date menu now shows the words **Last 2 days**.
- Step 8: the Command-K panel names the scope submenu **Activity type** with the current activity beside it, and choosing **Meetings** brings the meetings list back with the chip reading **All meetings**.
- Step 9: the Insights screen opens with a header bar titled **Insights** and no back link. Escape is the way back and returns to the page Insights was opened from.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the sidebar has no Timeline row, the feed groups the fixture records by day, each of the three controls narrows it, Return opens the meeting with the full meeting page, its path and page actions and no separate meetings column and the figure opens Insights. The fixture meeting stays listed while it falls inside the chosen range.
- FAIL when a **Timeline** row shows, the search word does not narrow the feed, the **Dictations** choice leaves a meeting row, the date menu leaves an entry older than two days, Return opens a meeting page with a separate meetings column or without the full meeting page, its path or page actions, or the figure opens nothing.

### Failure Triage

1. Clear the search field and set the scope menu back to **All activity**, then check that the fixture meeting row is in the feed at all.
2. Check the meeting shows **Completed** in **Meetings**, because a meeting still processing has no transcript to match.
3. Open the date menu and choose **All time**, because a filter left from an earlier run hides newer rows.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture meeting is not in the library.
- Undo: press Escape, clear the search field, set the date menu back to **All time** and set the scope menu back to **All meetings**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meetings-activity.md`](../../feature-catalog/meetings-library/meetings-activity.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-141
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meetings-activity.md`
