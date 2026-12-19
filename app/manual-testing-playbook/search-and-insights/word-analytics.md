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

- Feature ID: MUE-144
- Feature Name: Word analytics
- Scenario Objective: The local dictated word total rises by the words of one dictation and no analytics switch appears in About.
- Exact Prompt: `I want to see my dictated word count go up without any network analytics.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **About** in the sidebar.
2. Check that the page has no analytics switch or analytics card.
3. Click **Meetings** in the sidebar.
4. Click the **words** figure and read the number under **Words dictated · all time**.
5. Click **Back to Meetings** and dictate the fixture script through the app.
6. Click the **words** figure again and read the same line.

### Expected Signals

- Step 1: the About page opens with its Support, Data and Acknowledgements cards.
- Step 2: no analytics switch appears anywhere on the About page.
- Step 3: the Meetings page opens with its three figures in one gray line under the search field, above the list.
- Step 4: the Insights header reads **INSIGHTS** and the line under the large number reads **Words dictated · all time** with a whole number.
- Step 5: the new dictation appears under **Today** in the feed.
- Step 6: the same line shows a larger number that has risen by about the words you spoke.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when no analytics switch appears and the dictated word total rises by about the words of the dictation.
- FAIL when an analytics switch appears or the dictated word total does not move after a dictation.

### Failure Triage

1. Check the dictation appears under **Today** on the **Dictations** page, because a dictation that was not saved adds no words.
2. Click the refresh button in the Insights header, because the screen keeps its old snapshot until it reloads.
3. Return to **About** and check that the Privacy card is gone.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no dictation can be made without **Microphone** access.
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
