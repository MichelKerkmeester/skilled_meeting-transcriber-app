---
title: "MUE-143 -- Share insights"
description: "This scenario checks Save image for MUE-143: the Insights Save image button writes a local 1200 by 630 aggregate PNG with anonymous meeting type ranks and no transcript, person name, template name, meeting title or email address and reports the save in the action bar."
version: 1.0.0.0
---

# MUE-143 -- Share insights

---

## 1. OVERVIEW

This scenario checks that Save image on the Insights header writes a local PNG of aggregate figures only at 1200 by 630 points. The card carries the period totals, streaks and aggregate breakdowns, so it must carry the same numbers as the screen and no transcript, person name, template name, meeting title or email address.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording exists in the library and its meeting shows **Completed**.
- A dictation exists that holds the word `lantern`.
- The selected 30-day range contains the completed fixture meeting or an eligible saved dictation. Record `SKIP` and name the unmet range or snapshot state otherwise.

- Feature ID: MUE-143
- Feature Name: Share insights
- Scenario Objective: Save image writes a local aggregate PNG at the fixed size and confirms the save.
- Exact Prompt: `I want to save a picture of my activity numbers to show someone.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Meetings** in the sidebar.
2. Choose **All activity** in the scope menu, then click the **words** figure to open Insights. Select **30 days**, wait for the snapshot for that range and read the four totals under **Overview**.
3. Click **Save image** in the header.
4. Choose a folder and file name in the save panel and save.
5. Open the saved file in Finder and read its size and contents.
6. Return to Insights and click **Actions**, then **Copy summary**.
7. Click **Copy image** in the **Overview** row and paste into an empty Preview or TextEdit document.

### Expected Signals

- Step 2: the selected range is **30 days** and its snapshot has loaded, so Save image is enabled.
- Step 3: a save panel opens for a PNG file named after the app, activity and period. No share sheet opens.
- Step 4: the file saves and **Saved image** appears in the action bar.
- Step 5: the file is a PNG of 1200 by 630 points showing the range label, the period totals, the current and all-time streaks, aggregate app names and numbered anonymous meeting type ranks with no template names, and no transcript, person name, meeting title or email address.
- Step 6: the action panel opens through TranscriberActionPanel and **Copied summary** appears after Copy summary.
- Step 7: **Copied image** appears in the action bar and the pasted picture is the card of step 5.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the saved PNG repeats the aggregate figures at 1200 by 630 and carries no transcript, person name, meeting title or email address.
- FAIL when the saved image has another size, contains private content such as a meeting template name, or no confirmation appears.

### Failure Triage

1. If Save image is disabled, select a 30-day range that contains the completed fixture meeting or an eligible saved dictation and wait for the snapshot for that range. Record `SKIP` when that range or snapshot state is unmet.
2. Return to Meetings and open Insights again, then confirm the same 30-day range and loaded snapshot.
3. Save into a folder you own, because a protected folder makes the write fail and the action bar then reports that the image could not be saved.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name the unmet range or snapshot state, for example the selected 30-day range has no completed fixture meeting or eligible saved dictation, or its snapshot has not loaded.
- Undo: delete the saved PNG from the folder you chose.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`search-and-insights/insights-share.md`](../../feature-catalog/search-and-insights/insights-share.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Search and insights
- Playbook ID: MUE-143
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `search-and-insights/insights-share.md`
