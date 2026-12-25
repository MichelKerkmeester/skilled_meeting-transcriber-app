---
title: "MUE-144 -- Word analytics"
description: "This scenario checks Word analytics for MUE-144: the local dictated word total rises after a dictation and the About page shows no analytics switch."
version: 1.0.0.0
---

# MUE-144 -- Word analytics

---

## 1. OVERVIEW

This scenario checks that the local dictated word total rises after a dictation and that Skilled Transcriber has no network analytics switch. The count stays on this Mac.

---

## 2. SCENARIO CONTRACT

Needs: recording, permission

Preconditions:
- Skilled Transcriber is installed and open.
- **Microphone** access is granted to Skilled Transcriber in the macOS privacy settings.
- The fixture script is ready to read aloud as one dictation.
- Before the new dictation, at least two saved non-deleted lifetime dictations have a source other than `quil` or `cua`.
- An active 30-day range already contains an eligible saved dictation or a completed meeting, and the new dictation will fall inside that same range. Record `SKIP` and name the unmet range or history state otherwise.

- Feature ID: MUE-144
- Feature Name: Word analytics
- Scenario Objective: The local dictated word total rises by the words of one dictation and no analytics switch appears in About.
- Exact Prompt: `I want to see my dictated word count go up without any network analytics.`

### Exact Command Sequence

1. Open **Settings** from the sidebar's **Settings** row and choose the **About** tab.
2. Check that the page has no analytics switch or analytics card.
3. Click **Meetings** in the sidebar and choose **All activity** in the scope menu.
4. Click the **words** figure, select **30 days**, wait for the snapshot for that range and read the **Words dictated** value under **Overview** and the separate **All time** row.
5. Press Escape (or click **Meetings** in the sidebar) and dictate the fixture script through the app.
6. Click the **words** figure again, wait for the snapshot for the same 30-day range and read the same period totals and separate **All time** row.

### Expected Signals

- Step 1: the About page opens with its **Support** and **Local data and licenses** groups. The **Acknowledgements** row inside Local data and licenses expands to its Acknowledgements group, and **Spread the word** shows only once the library's dictated words reach 1,000.
- Step 2: no analytics switch appears anywhere on the About page.
- Step 3: the activity feed opens with its figures in one gray line under the search field, above the list.
- Step 4: the Insights header reads **Insights** with its chart glyph. The active range is **30 days** and its snapshot has loaded. **Overview** shows a whole number for **Words dictated** with its session count, and the separate non-All-time **All time** strip shows the lifetime words dictated.
- Step 5: the new dictation appears under **Today** in the feed.
- Step 6: after the new snapshot loads, the same 30-day period totals and separate **All time** strip both remain present and show a larger number that has risen by about the words you spoke.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when no analytics switch appears and the dictated word total rises by about the words of the dictation.
- FAIL when an analytics switch appears or the dictated word total does not move after a dictation.

### Failure Triage

1. Check the dictation appears under **Today** on the **Dictations** page, because a dictation that was not saved adds no words.
2. Click **Refresh** in the Overview row, because the screen keeps its old snapshot until it reloads. Confirm that the active 30-day range has activity before and after the new dictation and that two eligible lifetime dictations existed before it. Record `SKIP` for an unmet range or history state.
3. Return to **About** and check that the Privacy card is gone.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name the blocker or the unmet range and history state, for example no dictation can be made without **Microphone** access, the active 30-day range lacks activity or fewer than two eligible lifetime dictations existed before the run.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`search-and-insights/word-analytics.md`](../../feature-catalog/search-and-insights/word-analytics.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Search and insights
- Playbook ID: MUE-144
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `search-and-insights/word-analytics.md`
