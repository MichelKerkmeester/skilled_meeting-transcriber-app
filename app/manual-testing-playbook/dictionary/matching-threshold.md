---
title: "MUE-124 -- Matching threshold"
description: "This scenario checks Matching threshold for MUE-124: a typed percentage is clamped to the range the threshold control offers"
version: 1.0.0.0
---

# MUE-124 -- Matching threshold

---

## 1. OVERVIEW

This scenario checks the threshold cell of a dictionary word and the small panel behind it. Typed percentages above and below the range must each land on the nearest end of the range. The import message that reports adjusted thresholds is left out, because a dictionary exported by the app always holds values inside the range.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No word in the dictionary is spelled `Kestrelite`.

- Feature ID: MUE-124
- Feature Name: Matching threshold
- Scenario Objective: A typed `99` lands on `95`, a typed `10` lands on `70` and the saved word shows the percentage that was kept.
- Exact Prompt: `I want to set how close a word has to be before my dictionary replaces it.`

### Exact Command Sequence

1. Click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `Kestrelite` into the **New word** field, press Return and then Escape.
3. Click the **Match** cell of the `Kestrelite` row, which reads `85%` and `Default`.
4. Type `99` into the field beside the **Match threshold** caption and press Return.
5. Type `10` into the same field and press Return.
6. Type `90` into the same field, press Return and click outside the panel.
7. Click the **Write as** cell of the `Kestrelite` row, press Tab, then press the Right Arrow key twice and press Escape.
8. Open the filter chip on the right of the search field, which reads **All words**, and choose **Strict, above 85%** under **Threshold**.

### Expected Signals

- Step 3: a panel opens under the cell with the **Match threshold** caption, a field reading `85`, a slider, the three presets **Loose 75**, **Default 85** and **Strict 95** with **Default 85** filled, and a line that says the arrow keys step by one.
- Step 4: the field shows `95` and the slider handle sits at the right end.
- Step 5: the field shows `70` and the slider handle sits at the left end.
- Step 6: the field shows `90`, and once the panel closes the row's **Match** cell reads `90%` and `Strict` with a longer meter.
- Step 7: Tab moves the field well from **Write as** to the **Match** cell, each Right Arrow raises the percent by one, and the cell reads `92%`.
- Step 8: the `Kestrelite` row stays in the list, next to any word of yours with a threshold above 85%.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when typing `99` leaves `95` in the field, typing `10` leaves `70`, the saved row carries `90%` and the arrow keys step it to `92%`.
- FAIL when a typed percentage stays in the field above `95` or below `70`, the saved row carries a percentage outside that range or an arrow key moves the row instead of the threshold.

### Failure Triage

1. Click the `Kestrelite` row's **Match** cell again and check that its field matches the percent the cell shows. Press Escape after.
2. Choose **Default, 85%** under **Threshold** in the filter chip and check that the row disappears, then choose **Strict, above 85%** again.
3. Set the value with the slider instead of the field and check that the field and the row's **Match** cell keep the same whole percentage.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a word spelled `Kestrelite` already exists and must stay.
- Undo: choose **Clear filters** in the filter chip, then select the `Kestrelite` row, press Control-X and click **Delete** in the dialog.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/matching-threshold.md`](../../feature-catalog/dictionary/matching-threshold.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-124
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/matching-threshold.md`
