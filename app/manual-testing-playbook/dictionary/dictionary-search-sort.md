---
title: "MUE-128 -- Dictionary search, sort and filters"
description: "This scenario checks Dictionary search, sort and filters for MUE-128: search text, a column header, the sort chip and a replacement filter narrow and reorder the word table without changing the words, and the shared search bar tints matches and clears with one click."
version: 1.0.0.0
---

# MUE-128 -- Dictionary search, sort and filters

---

## 1. OVERVIEW

This scenario checks that the bar above the word list searches words and replacements, sorts the rows by a column header and filters by replacement. The two fixture words carry a replacement that holds `lantern`, so each control has something to show. No word, tag or setting of the user is changed.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No dictionary word is spelled `Velmoor` or `Kestrelite` and no other word or replacement contains `lantern`.
- The Dictionary screen shows no active filter and the filter chip reads **All words**.

- Feature ID: MUE-128
- Feature Name: Dictionary search, sort and filters
- Scenario Objective: A search for `lantern` leaves the two fixture rows, a column header and the sort chip order them both ways and the replacement filter hides both until the filters are cleared, and the clear button empties the search field.
- Exact Prompt: `I want to narrow my dictionary to a few words and change the order they appear in.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `Velmoor` into the **New word** field, press Tab, type `lantern` into the **Write as** field and press Return.
3. Type `Kestrelite` into **New word**, which kept the caret, press Tab, type `lantern frame` into **Write as**, press Return and then Escape.
4. Type `lantern` into the search field at the top of the page.
5. Click the **Heard as** column header.
6. Click the **Heard as** column header again.
   Confirm that VoiceOver announces the column and order and the panel marks the active choices.
7. Open the filter chip on the right of the search field and choose **Plain words** under **Show**.
8. Click **Clear filters**.
9. Without the mouse, press Command-K, choose **Sort** with the arrow keys and Return, then choose **Write as** and press Return.
10. Type `lantern` into the search field, click the clear button at the right end of the field, then type `x`.

### Expected Signals

- Step 2: a `Velmoor` row appears with `lantern` after its arrow.
- Step 3: a `Kestrelite` row appears with `lantern frame` after its arrow.
- Step 4: only the two fixture rows remain and the count label in the action bar shows two visible words out of the total. `lantern` carries a light fill in each **Write as** cell, the field shows only its caret with no focus ring, and a clear button sits at its right end.
- Step 5: `Kestrelite` sits above `Velmoor`, **Heard as** shows an up arrow and the sort chip reads `Heard as ↑`, with the full sentence "Sort: Heard as, A to Z" in its tooltip and VoiceOver.
- Step 6: `Velmoor` sits above `Kestrelite`, the arrow points down and the sort chip reads `Heard as ↓`.
- Step 7: neither fixture row is shown, and the empty state reads **No words match “lantern”** with a **Show all words** button.
- Step 8: every row returns, the search field is empty and the sort chip still reads `Heard as ↓`.
- Step 9: the sort chip reads `Write as ↑`, **Write as** shows the header arrow, and the **Sort** page of Command-K shows the check on **Write as**.
- Step 10: the clear button empties the field and goes away, every row comes back, and the typed `x` lands in the field because the caret stayed there.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the search leaves exactly the two fixture rows, two clicks on one header order them in opposite ways, **Plain words** hides both and **Clear filters** brings the whole list back, and the **Sort** page of Command-K sorts without the mouse, and the clear button empties the field with the caret kept in it.
- FAIL when the search leaves a row without `lantern`, or both header clicks give the same order, or a fixture row survives **Plain words**, or **Clear filters** leaves the list narrowed, or the focused field draws a ring, or the clear button leaves text or takes the caret away.

### Failure Triage

1. Choose **Clear filters** in the filter chip and check that both fixture rows are still in the list before trying again.
2. Check that no other word or replacement holds `lantern`, which would keep that word in the search result.
3. Check that the filter chip reads **All words**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a dictionary word already uses the spelling `Velmoor` and must stay.
- Undo: choose **Clear filters** in the filter chip, Command-click the `Velmoor` and `Kestrelite` rows, click **Delete…** in the action bar and click **Delete** in the dialog.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/dictionary-search-sort.md`](../../feature-catalog/dictionary/dictionary-search-sort.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-128
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/dictionary-search-sort.md`
