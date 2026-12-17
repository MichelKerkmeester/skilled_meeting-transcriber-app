---
title: "MUE-130 -- Dictionary search, sort and filters"
description: "This scenario checks Dictionary search, sort and filters for MUE-130: search text, a sort picker and a replacement filter narrow and reorder the word list without changing the words, and the shared search bar tints matches and clears with one click."
version: 1.0.0.0
---

# MUE-130 -- Dictionary search, sort and filters

---

## 1. OVERVIEW

This scenario checks that the bar above the word list searches words and replacements, sorts the rows and filters by replacement. The two fixture words carry a replacement that holds `lantern`, so each control has something to show. No word, tag or setting of the user is changed.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Muesli is installed and open.
- No dictionary word is spelled `Velmoor` or `Kestrelite` and no other word or replacement contains `lantern`.
- The Dictionary screen shows no active filter and the scope chip reads **All words**.

- Feature ID: MUE-130
- Feature Name: Dictionary search, sort and filters
- Scenario Objective: A search for `lantern` leaves the two fixture rows, the sort pickers order them in opposite ways and the replacement filter hides both until the filters are cleared, and the clear button empties the search field.
- Exact Prompt: `I want to narrow my dictionary to a few words and change the order they appear in.`

### Exact Command Sequence

1. Open Muesli and click **Dictionary** in the sidebar.
2. Press Command-N, type `Velmoor` into the **Word** field, press Tab, type `lantern` into the **Replace with** field and press Return.
3. Press Command-N again, type `Kestrelite` into **Word**, press Tab, type `lantern frame` into **Replace with** and press Return.
4. Type `lantern` into the search field at the top of the page.
5. Open the scope chip on the right of the search field and choose **A to Z** under **Sort**.
6. Choose **Z to A** under **Sort** in the same menu.
7. Choose **Plain words** under **Show** in the same menu.
8. Click **Clear filters**.
9. Without the mouse, press Command-K, choose **Sort** with the arrow keys and Return, then choose **A to Z** and press Return.
10. Type `lantern` into the search field, click the clear button at the right end of the field, then type `x`.

### Expected Signals

- Step 2: a `Velmoor` row appears with `lantern` after its arrow.
- Step 3: a `Kestrelite` row appears with `lantern frame` after its arrow.
- Step 4: only the two fixture rows remain and the count at the right of the **Words** header shows two visible words out of the total. `lantern` carries a light fill in each replacement, the field shows only its caret with no focus ring, and a clear button sits at its right end.
- Step 5: `Kestrelite` sits above `Velmoor`.
- Step 6: `Velmoor` sits above `Kestrelite`.
- Step 7: neither fixture row is shown, and **No words match** appears unless another word also matches.
- Step 8: every row returns, the search field is empty and **Z to A** under **Sort** still carries the checkmark.
- Step 9: the scope chip reads `All words · A to Z`, and the **Sort** page of Command-K shows the check on **A to Z**.
- Step 10: the clear button empties the field and goes away, every row comes back, and the typed `x` lands in the field because the caret stayed there.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the search leaves exactly the two fixture rows, the two sort choices order them in opposite ways, **Plain words** hides both and **Clear filters** brings the whole list back, and the **Sort** page of Command-K sorts without the mouse, and the clear button empties the field with the caret kept in it.
- FAIL when the search leaves a row without `lantern`, or both sort choices give the same order, or a fixture row survives **Plain words**, or **Clear filters** leaves the list narrowed, or the focused field draws a ring, or the clear button leaves text or takes the caret away.

### Failure Triage

1. Choose **Clear filters** in the scope chip and check that both fixture rows are still in the list before trying again.
2. Check that no other word or replacement holds `lantern`, which would keep that word in the search result.
3. Check that the scope chip reads **All words**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a dictionary word already uses the spelling `Velmoor` and must stay.
- Undo: choose **Clear filters** in the scope chip, Command-click the `Velmoor` and `Kestrelite` rows, click **Delete 2** in the action bar and click **Delete** in the dialog.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/dictionary-search-sort.md`](../../feature-catalog/dictionary/dictionary-search-sort.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-130
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/dictionary-search-sort.md`
