---
title: "MUE-130 -- Dictionary bulk actions"
description: "This scenario checks Dictionary bulk actions for MUE-130: two selected words take one tag, the count follows a filter and one confirmation deletes both."
version: 1.0.0.0
---

# MUE-130 -- Dictionary bulk actions

---

## 1. OVERVIEW

This scenario checks Command-click marking, the bulk bar and the tag action that apply to many words at once. A filter hides one selected word, so the count must follow the visible rows. The delete confirmation names the number of words it removes.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No dictionary word is spelled `Velmoor` or `Kestrelite` and no word carries the tag `lantern`.

- Feature ID: MUE-130
- Feature Name: Dictionary bulk actions
- Scenario Objective: Two selected fixture words take one tag, the count follows a filter and the delete dialog removes both after it shows the title `Delete 2 words?`.
- Exact Prompt: `I want to tag several dictionary words at once and then delete them together.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `Velmoor` into the **New word** field and press Return.
3. Press Shift-Command-N again, type `Kestrelite` into **New word** and press Return.
4. Click the `Velmoor` row, then Command-click the `Kestrelite` row.
5. Press Shift-Command-Return twice, then press Return. Press Escape once to close the choices.
6. Click **Add tag** in the action bar, type `lantern` into the **Search or create a tag** field, click **Create tag “lantern”**, then click outside the picker to close it.
7. Click the search field at the top of the page and type `Velmoor`.
8. Clear the search field, then click **Delete…** in the action bar.
9. Check the dialog title and click **Delete** in the dialog.

### Expected Signals

- Step 4: the action bar shows `2 selected` with **Clear**, **Delete…** in coral (VoiceOver reads "Delete 2 words"), **Add tag** and **Set match**, then **Ask** (Command-J) beside **Actions** (Command-K), and both rows show a ticked check box.
- Step 5: the first press unmarks `Kestrelite` and the bar shows `1 selected`, the second marks it again. **Set match** draws the Return key cap, Return opens its choices under the button, and both rows stay marked after Escape.
- Step 6: both fixture rows show a `lantern` chip.
- Step 7: only the `Velmoor` row remains and the action bar shows `1 selected`.
- Step 8: the dialog is titled `Delete 2 words?` and its message says the words leave the dictionary.
- Step 9: both fixture rows disappear and the action bar shows the word count again.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when one tag lands on two selected words, the count drops to one while a filter hides a row and the confirmation deletes both fixture rows.
- FAIL when Command-click marks no second row, or Shift-Command-Return stops marking after one press, or Return drops the marks, or **Add tag** leaves one fixture row untagged, or the count ignores the filter, or a fixture row survives the confirmation.

### Failure Triage

1. With the search field empty, press Command-A and check that the action bar count matches the listed rows. Press Escape to clear the selection and delete nothing while your own words are selected.
2. Clear the search field and check that both fixture rows are listed before deleting.
3. Click one fixture row, press Command-T and check the picker for the `lantern` chip.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a word spelled `Velmoor` already exists and must stay.
- Undo: nothing to undo when step 9 ran. Otherwise select both fixture rows and click **Delete**, then confirm the dialog.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/dictionary-bulk-actions.md`](../../feature-catalog/dictionary/dictionary-bulk-actions.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-130
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/dictionary-bulk-actions.md`
