---
title: "MUE-146 -- Achievements"
description: "This scenario checks Achievements for MUE-146: Insights lists one badge per track, unlocked badges carry a date and a tile opens its detail card with the support asks and Share image."
version: 1.1.0.0
---

# MUE-146 -- Achievements

---

## 1. OVERVIEW

This scenario checks the Achievements section of Insights and the detail card a badge opens. The celebration card appears only when a refresh crosses a new tier after the first scan, so it is out of reach in a short run. The gallery, the unlock dates and the detail card are what this run can judge.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- The library holds at least one dictation or one completed meeting.
- The Achievements gallery contains at least one unlocked but incomplete track with a non-nil unlock date and a next tier, and at least one still-locked track. Record `SKIP` and name the missing track state when either is absent.
- No achievement card is on screen when the run starts.

- Feature ID: MUE-146
- Feature Name: Achievements
- Scenario Objective: Insights shows one badge per track and a badge opens its detail card with its tier steps.
- Exact Prompt: `I want to see what I have achieved so far and what the next step is.`

### Exact Command Sequence

1. Click **Insights** in the sidebar.
2. Scroll down to the **Achievements** card.
3. Read the count at the top right of the card.
4. Click the dated tile of an unlocked but incomplete track with a next tier. Do not choose a complete track, which shows **Every tier** instead.
5. Read the card that opens.
6. Click **Close**.
7. Click the grey tile with a lock on a still-locked track and read its card.
8. Click **Close**.

### Expected Signals

- Step 2: the card shows eight tiles, one per track, each with a round badge.
- Step 3: the count reads like **3 of 8 unlocked**.
- Step 5: the card shows the large coloured badge, a **Tier N of 6** label, the tier title, the unlock date, a progress bar toward the next tier, six tier steps and **Close** beside **Share image**, which is dimmed with a reason in its tooltip while the chosen period is empty. The star or coffee ask shows only when it was never clicked.
- Step 7: the card shows a grey lock badge, **Locked** and how many more counts the first tier needs.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card lists eight tracks with the unlocked count and both a dated and a locked tile open a matching detail card.
- FAIL when a track is missing, an unlocked tile has no date, or a tile opens no card.

### Failure Triage

1. Click **Refresh** next to **Overview**, because the badges follow the history totals refresh.
2. Quit Skilled Transcriber and reopen it, because the first scan of a new library seeds the badges silently on launch.
3. Check that the library holds a completed meeting or a dictation, because an empty library has no unlocked badge.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the library is empty, no unlocked but incomplete track has an unlock date and next tier or no still-locked track exists.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`search-and-insights/contribution-milestone.md`](../../feature-catalog/search-and-insights/contribution-milestone.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Search and insights
- Playbook ID: MUE-146
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `search-and-insights/contribution-milestone.md`
