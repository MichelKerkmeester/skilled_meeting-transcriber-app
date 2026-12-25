---
title: "MUE-126 -- Import and export the dictionary"
description: "This scenario checks Import and export the dictionary for MUE-126: the word list goes out to a JSON file and the same file brings a deleted fixture word back with a count of what it added."
version: 1.0.0.0
---

# MUE-126 -- Import and export the dictionary

---

## 1. OVERVIEW

This scenario checks that the Dictionary screen writes every word to a JSON file and reads the same file back. The fixture word is deleted first, so the import must report one new entry and restore the row. Threshold adjustments and unreadable files are not part of this run.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No dictionary word is spelled `Velmoor`.
- Run `mktemp -d` in Terminal and record the new empty folder path before the run.
- The Dictionary screen shows no active filter.

- Feature ID: MUE-126
- Feature Name: Import and export the dictionary
- Scenario Objective: A save writes a JSON file that holds every word, and importing it after one word is deleted restores that word and reports one new entry.
- Exact Prompt: `I want to save my dictionary to a file and load it back so a word I removed returns.`

### Exact Command Sequence

1. Open Skilled Transcriber and click **Dictionary** in the sidebar.
2. Note how many rows the word list shows.
3. Press Shift-Command-N, type `Velmoor` into the **New word** field and press Return.
4. Press Command-K, choose **Export dictionary…**, choose the new temporary folder and keep the name `transcriber-dictionary.json`, then click **Export** in the panel. Read the **Dictionary** alert and click **OK**. Require that alert to be dismissed before Failure Triage or Undo continues.
5. Select the `Velmoor` row, press Control-X and click **Delete** in the dialog.
6. Press Command-K, choose **Import dictionary…** and choose `transcriber-dictionary.json` inside the new temporary folder.
7. Read the **Dictionary** alert and click **OK**. Require that alert to be dismissed before Failure Triage or Undo continues.

### Expected Signals

- Step 3: a `Velmoor` row appears in the list and the count label beside the **Dictionary** title in the action bar shows one more word.
- Step 4: the alert titled **Dictionary** gives the number of entries it exported and `transcriber-dictionary.json` is inside the new temporary folder.
- Step 5: the `Velmoor` row disappears.
- Step 7: the alert reports one new entry before you dismiss it and the `Velmoor` row is back in the list.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the file lands in the new temporary folder, the export alert names the number of entries and the import restores `Velmoor` with a report of one new entry.
- FAIL when no file is written, or the import alert reports no new entry, or the `Velmoor` row stays missing.

### Failure Triage

1. Press Shift-Command-I again with the same file and check that the alert reads **All dictionary entries were already present.**
2. Press Command-E a second time and compare the reported number with the row count of the word list.
3. Check that the name in the save panel ends with `.json` before saving.

Read each **Dictionary** alert and click **OK** before continuing to Undo.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a word spelled `Velmoor` already exists and must stay.
- Undo: select the `Velmoor` row, press Control-X and click **Delete** in the dialog, then move only the new temporary folder recorded in setup, with its `transcriber-dictionary.json` export, to the Trash. Never remove a shared or pre-existing pathname.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/dictionary-import-export.md`](../../feature-catalog/dictionary/dictionary-import-export.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-126
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/dictionary-import-export.md`
