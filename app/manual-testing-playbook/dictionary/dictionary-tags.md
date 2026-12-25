---
title: "MUE-129 -- Dictionary tags"
description: "This scenario checks Dictionary tags for MUE-129: a tag added to one word shows on its row and narrows the word list."
version: 1.0.0.0
---

# MUE-129 -- Dictionary tags

---

## 1. OVERVIEW

This scenario checks that a tag added to one dictionary word shows on its row and narrows the word list to that word. Tags are how a long dictionary stays findable.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No dictionary word is spelled `Velmoor` and no word carries the tag `lantern`.

- Feature ID: MUE-129
- Feature Name: Dictionary tags
- Scenario Objective: A tag added to the fixture word shows as a chip on its row and the tag filter then shows only that word.
- Exact Prompt: `I want to tag a word in my dictionary and then see only the words with that tag.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `Velmoor` into the **New word** field and press Return.
3. Click the `Velmoor` row, press Command-T and choose **Add tag…** on the **Tags** page that opens.
4. Type `lantern` into the **Search or create a tag** field of the popover and click **Create tag “lantern”**.
5. Click outside the picker, open the filter chip that reads **All words** and choose `lantern (1)` under **Tag**.
6. Without the mouse, press Command-K, choose **Tags** with the arrow keys and Return, then press Return on the checkable `lantern` row to uncheck it.
7. Choose **Clear filters** from Command-K, select the `Velmoor` row, press Command-T, choose **Add tag…** on the **Tags** page, type `all` into the **Search or create a tag** field of the popover and click **Create tag “all”**, then press Escape. Press Command-K, choose **Tag**, press the Down Arrow until the cursor passes `all (1)` and reaches the last row, come back to `all (1)` and press Return.

### Expected Signals

- Step 2: a row for `Velmoor` appears in the word list.
- Step 3: Command-T opens the **Tags** page, and **Add tag…** opens the popover with the caret in the **Search or create a tag** field.
- Step 4: `lantern` appears under **On this word** in the popover and a `lantern` chip shows in the row.
- Step 5: the list shows the `Velmoor` row and no other word, and the filter chip reads `lantern`.
- Step 6: no toast appears, and with the `lantern` filter still on the row leaves the filtered list because it no longer carries the tag.
- Step 7: the cursor moves through every row of the **Tag** page, and Return leaves the filter chip reading `all` with only `Velmoor` listed, not **All words**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the chip shows on the row, the tag filter leaves only `Velmoor` and the keyboard removes the tag again, and a tag named `all` stays its own choice.
- FAIL when no chip appears after the tag is created, or the `lantern` row stays in the filtered list after its tag is unchecked, or the filtered list shows a word that does not carry the tag, or the cursor sticks on `all (1)` or Return on it shows every word.

### Failure Triage

1. Choose **Clear filters** in the filter chip and check that the `Velmoor` row still carries the chip.
2. Quit and reopen Skilled Transcriber, then check whether the chip is still there.
3. Open the filter chip again and check that `lantern (1)` is still offered under **Tag**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a word spelled `Velmoor` already exists and must stay.
- Undo: choose **Clear filters** in the filter chip, then select the `Velmoor` row, press Control-X and click **Delete** in the dialog.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/dictionary-tags.md`](../../feature-catalog/dictionary/dictionary-tags.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-129
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/dictionary-tags.md`
