---
title: "MUE-142 -- Insights"
description: "This scenario checks Insights for MUE-142: the one header bar, the 30 day default period, the four period totals, the Daily activity bar chart, the numbered Dictation streaks calendar, the app, model and meeting type breakdowns, the word chips and the action bar all load from local history, and every card can be arranged, hidden and restored on the page."
version: 1.0.0.0
---

# MUE-142 -- Insights

---

## 1. OVERVIEW

This scenario checks that the Insights screen opens from its Capture sidebar row and from a figure of the gray line of the activity feed, names the page in one header bar and shows the redesigned page: the period totals under Overview, the Daily activity bar chart, the numbered Dictation streaks calendar, the app, model and meeting type breakdowns, separate Dictation and Meetings word chips, the All time row and the collapsed Curiosities row. It also checks that every card can be dragged, hidden and restored on the page, with the arrangement kept between launches. It matters because these panels are the only place that sums a person's local history in one view.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording exists in the library and its meeting shows **Completed**.
- A dictation exists that holds the word `lantern`.
- The fixture meeting and the lantern dictation fall inside the selected 30-day range.
- At least two saved non-deleted lifetime dictations have a source other than `quil` or `cua`, so FirstDictation is nil and the lifetime cards can draw.
- The saved card layout can be reset. Record `SKIP` and name the unmet range, layout or history state when any of these preconditions is missing.

- Feature ID: MUE-142
- Feature Name: Insights
- Scenario Objective: Every panel renders from local history, the period picker and the activity switch each change what they control, every card can be arranged, hidden and restored on the page, and Escape returns to the origin list.
- Exact Prompt: `I want to see my totals and my daily activity and then look at the last thirty days instead.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Insights** in the Capture group of the sidebar. Select **30 days**, choose **Cards > Reset layout** and wait for the snapshot for that range before making any assertions.
2. Click **Meetings** in the sidebar, choose **All activity** in the scope menu, then click the **words** figure in the gray line under the search field.
3. Read the header bar and the five period choices.
4. Read the four totals under **Overview** and the date range beside it.
5. Click **90 days**, then click **30 days**.
6. In **Daily activity** click **Meetings** and point at a bar. Click the bar, move the pointer away, then click **Clear selection**. Pin a bar again and press Escape.
7. Scroll to **Dictation streaks** and point at a day cell.
8. If Other apps is present, click it and then Show fewer. Otherwise verify that no fold row appears. Read **Dictations by model** and, with an accepted typing suggestion in the period, **Typing suggestions**. Scroll to **Most-used words** and **Curiosities**.
9. Point at **Daily activity** and drag its grip below **Dictations by app**. Watch the other cards close the gap and the drop mark, then press Escape to cancel a second drag.
10. Move the keyboard to the grip of **Most-used words** and press Down. Use its VoiceOver action **Move earlier**, then right-click it and choose **Move later**.
11. Choose **Hide** on **Curiosities** and **Most-used words**. Open **Cards** in the Overview row and read both unmarked rows. Press **Most-used words** to restore it, then press **Curiosities** to restore that too.
12. Press Command Z and Shift Command Z to step back and forward through the changes. Choose **Reset layout** at the end of the Cards menu, then Command Z to undo the reset.
13. Click **Actions**, verify the panel rows and choose **Copy summary**, then press Escape once.

### Expected Signals

- Step 2: the Insights row sits in Capture with its chart glyph, label and numbered shortcut, and the stat strip figure opens the same page. The header bar reads **Insights** with **Save image**, **Ask** and **Actions** on the right, and **All stats stay on this Mac.** stands under the last card. The **Overview** row carries the period picker, **Cards**, **Refresh**, **Copy image** and **Copy summary**.
- Step 3: the period picker offers **7 days**, **30 days**, **90 days**, **12 months** and **All time** with **30 days** selected.
- Step 4: **Overview** shows the date range and four totals: **Words dictated** with a session count, **Words transcribed** with **In meetings**, **Meetings** with the recorded duration and **Dictation pace** with words per minute.
- Step 5: the date range and every figure update with the chosen period.
- Step 6: the subtitle under **Daily activity** changes to **Meetings recorded per day** and a tooltip shows the bar's date and value. After the click the tooltip reads **Pinned** and stays until **Clear selection** removes it. Escape clears the second pin and keeps the page open, and the count at the right of the footer names days with meetings.
- Step 7: **Dictation streaks** shows **Current streak** and **All-time best** above the numbered calendar and a cell tooltip shows its day count and date.
- Step 8: when **Other apps** is present it opens every app in place and **Show fewer** folds them. With five apps or fewer there is no fold row and no fold action to judge. **Dictations by model** ranks the models with their words and route, and counts sessions without a known model in one sentence. **Typing suggestions** is absent when none was accepted. **Most-used words** shows **Dictations** and **Meetings** chip rows, and **Curiosities** is collapsed below **All time** and keeps the arrow because a click expands it.
- Step 9: the grip shows an open hand on hover and keeps a closed hand throughout its own drag, including when the card moves under the pointer. The dragged card moves on the page, the others close the gap and the drop mark shows the insertion. Release restores the arrow. A second drag from the heading records that source and keeps the closed hand with the pointer during its own drag, and Escape puts the card back and restores the arrow without a new undo step.
- Step 10: Down and the VoiceOver and right-click actions move the card earlier and later by the same rule.
- Step 11: both hidden cards leave the page and stand unmarked in Cards. A press restores each to its stored place, and the message after a hide offers **Undo**.
- Step 12: Command Z and Shift Command Z step through the moves, hides and reset. Reset layout restores the standard rows and can itself be undone.
- Step 13: the Actions panel lists Refresh insights, Save image, Copy image, Copy summary, Ask about activity and the Period and Daily activity choices. Choosing **Copy summary** closes the panel and shows **Copied summary** in the action bar. The single Escape returns to the activity feed with the same figures in its gray line.
- The chart footer says Busiest day, Busiest week with its range, or Busiest month, matching what a bar holds.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when every panel fills from local history, the period picker and the **Meetings** switch change the figures they control, and every card moves, hides and returns with the arrangement kept after a relaunch.
- FAIL when a panel stays empty or on its loading state, the period picker leaves **30 days** unchecked at start, **Meetings** leaves the chart on dictated words, a card action is reachable only by pointer, or the arrangement is lost after a relaunch.

### Failure Triage

1. Click **Refresh** in the Overview row, because the first load can fail while the index is still being built.
2. Confirm that the fixture meeting and lantern dictation are inside the selected 30-day range and that at least two eligible lifetime dictations exist. Record `SKIP` and name the unmet range or history state otherwise.
3. Check that the fixture meeting shows **Completed**, because a meeting still processing adds no meeting words.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name the unmet range, layout or history state, for example a missing completed fixture inside the 30-day range, an unreset layout or insufficient eligible lifetime history.
- Undo: Choose **Reset layout** at the end of the Cards menu to restore the standard order and unhide every card. Delete the fixture recording and dictation when the run ends.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`search-and-insights/insights.md`](../../feature-catalog/search-and-insights/insights.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Search and insights
- Playbook ID: MUE-142
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `search-and-insights/insights.md`
