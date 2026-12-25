---
title: "MUE-122 -- Dictionary screen"
description: "This scenario checks Dictionary screen for MUE-122: adding two words in the insertion row, editing a cell in place, then sorting by a column header, searching and filtering the table"
version: 1.0.0.0
---

# MUE-122 -- Dictionary screen

---

## 1. OVERVIEW

This scenario checks the **Dictionary** table: the insertion row Add word opens, a saved word's cells edited where they sit, the tags cell, the column headers that sort and the bar that holds the search field, the filter chip and the sort chip. The count label in the action bar is the quickest way to see whether a filter narrowed the list. The editable table, header sorting, filtering and that count label are what this fork changed on this page.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No word in the dictionary is spelled `vel more` and no word is spelled `Kestrelite`.
- The **Dictionary suggestions** switch on the **Dictionary** page is off.

- Feature ID: MUE-122
- Feature Name: Dictionary screen
- Scenario Objective: Two words added in the insertion row of the **Dictionary** table can be edited in their cells, tagged, sorted by a column header, searched and filtered while the count label follows each change.
- Exact Prompt: `I want to sort and filter my dictionary so I can find one word quickly.`

### Exact Command Sequence

1. Click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `Kestrelite` into the **New word** field and press Return.
3. The **New word** field keeps the caret. Type `vel more`, press Tab, type `Velmoor` into the **Write as** field and press Return. Then press Escape.
4. Click the **Write as** cell of the `Kestrelite` row, which reads `Same as heard`, type `Kestrel` and press Tab. Then click the **Added** date of the `vel more` row, press Command-T, choose **Add tag…** on the **Tags** page that opens, type `lantern` into the **Search or create a tag** field of the popover and click **Create tag “lantern”**. Then click outside the picker to close it.
5. Click the **Added** column header.
6. Type `Kestr` into the search field at the top of the page.
7. Press Escape to clear the search field.
8. Open the filter chip, which reads **All words**, and choose `lantern (1)` under **Tag**.

### Expected Signals

- Step 2: Shift-Command-N opens the insertion row and the header reads **Dictionary**, **New word** with the amber **Unsaved** mark and its warning dot as soon as the row opens, before anything is typed, one **Cancel** and **Save** with Command-S. After Return a row for `Kestrelite` appears under the insertion row, the row is empty again with the caret in **New word**, and the count label in the action bar counts the words. Note that count. A new install already lists the word `Skilled Transcriber`.
- Step 3: a second row for `vel more` appears with `Velmoor` in its **Write as** cell and the count label is one higher than after step 2. This is your total. Every row shows its **Match** percent and band and its **Added** date without a click.
- Step 4: the cell shows a field well while you type, Tab saves it with the toast `Saved Kestrelite` and the row then reads `Kestrel` in **Write as**. A `lantern` chip shows in the **Tags** cell of the `vel more` row and the filter chip menu lists `lantern (1)` under **Tag**.
- Step 5: the `Kestrelite` row moves above the `vel more` row, **Added** shows an up arrow and the sort chip reads `Added ↑`, with the full sentence "Sort: Added, Oldest first" in its tooltip and VoiceOver.
- Step 6: only the `Kestrelite` row is listed, the count label reads `1 of <total>` and the search field shows `Kestr`.
- Step 7: every word is listed again and the count label reads your total.
- Step 8: only the `vel more` row is listed with the `lantern` chip and the count label reads `1 of <total>`.
- Library page review: the create row percentage lines up with word rows, one Tags submenu holds checkable tags and Add tag… (the marked-words page lists the full tag names plus New tag…), the check gutter never shifts columns in bulk mode, count actions read "Set match for 3 words" and "Add tag to 3 words", a word row's Tags cell shows its tags as chips while they all fit the column and collapses to a count button such as "3 tags" that opens the full tag names only when they do not fit (three tags that fit draw as three chips), the arrow gutter clears the focused field, and the narrow bar gives up Edit word first.
- Zoom review: with text typed in the insertion row, or in a saved word's **Heard as** cell before Return, zoom in or narrow the window until the row stacks, then go back. The caret stays in the same field with the typed text, the saved word is not renamed by the change and Escape still puts it back.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when both rows carry the text you typed, the `Kestrelite` replacement was saved from its own cell, the `lantern` tag is on the `vel more` row and each of the header sort, search and tag controls changes the list as listed.
- FAIL when a row is missing after a step, a cell edit is lost when the caret leaves it, the count label names a number that does not match the rows on screen or the header sort, search or tag control leaves the list unchanged.

### Failure Triage

1. Click the clear button beside the filter chip, or choose **Clear filters** in its menu, and check that both rows are listed again.
2. Quit and reopen Skilled Transcriber, open **Dictionary** and check that both rows and the `lantern` chip are still there.
3. Check that no other word in the dictionary carries the `lantern` tag, which would make the tag filter list more than one row.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a word spelled `vel more` or `Kestrelite` already exists and must stay.
- Undo: choose **Clear filters** in the filter chip, Command-click both rows you added, click the coral **Delete…** button in the action bar (VoiceOver reads "Delete 2 words") and confirm **Delete** in the dialog titled **Delete 2 words?**. Click the **Added** header again so the sort chip reads `Added ↓`.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/dictionary-screen.md`](../../feature-catalog/dictionary/dictionary-screen.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-122
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/dictionary-screen.md`
