---
title: "MUE-125 -- Word replacements"
description: "This scenario checks Word replacements for MUE-125: an edited replacement survives an import that carries no replacement for that word"
version: 1.0.0.0
---

# MUE-125 -- Word replacements

---

## 1. OVERVIEW

This scenario checks the **Write as** cell of a saved dictionary word and the rule an import follows. A word is added without a replacement, exported, then given a replacement by hand. Importing that older file must leave the hand written replacement in place, because an import that cleared it would undo the text the person chose.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- No word in the dictionary is spelled `lantern`.
- Run `mktemp -d` in Terminal and record the new empty folder path before the run.

- Feature ID: MUE-125
- Feature Name: Word replacements
- Scenario Objective: A replacement typed into a saved word stays in place after a dictionary file that has no replacement for that word is imported.
- Exact Prompt: `I want the replacement I typed to survive when I import an older copy of my dictionary.`

### Exact Command Sequence

1. Click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `lantern` into the **New word** field, leave the **Write as** field empty and press Return.
3. Press Escape to close the insertion row.
4. Press Command-E and save the file as `transcriber-dictionary.json` inside the new temporary folder.
5. Read the alert titled **Dictionary** and click **OK**.
6. Click the **Write as** cell of the `lantern` row, type `lantern frame` and press Return.
7. Press Shift-Command-I and choose `transcriber-dictionary.json` inside the new temporary folder.
8. Read the message in the alert and click **OK**.

### Expected Signals

- Step 2: a row for `lantern` appears with `Same as heard` in gray in its **Write as** cell instead of a replacement.
- Step 5: the alert reports `Exported <total> dictionary entries.`, where the total is the number of words the page lists, your own words included.
- Step 6: the cell shows a field well while you type, and after Return the **Write as** cell shows `lantern frame` in gray.
- Step 7: an alert titled **Dictionary** appears.
- Step 8: the message reads `All dictionary entries were already present.` and the **Write as** cell of the row still holds `lantern frame`.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the row still holds `lantern frame` after the import and the alert says all dictionary entries were already present.
- FAIL when the import empties the **Write as** cell or the alert reports an imported entry or an updated entry.

### Failure Triage

1. Click **OK** and read the **Write as** cell of the `lantern` row once more.
2. Quit and reopen Skilled Transcriber, open **Dictionary** and check that the row still holds `lantern frame`.
3. Check that the file from step 4 was saved before you typed the replacement in step 6.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a word spelled `lantern` already exists and must stay.
- Undo: select the `lantern` row, press Control-X and click **Delete** in the dialog, then move only the new temporary folder recorded in setup, with its fixture export, to the Trash. Never remove a shared or pre-existing pathname.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/replacements.md`](../../feature-catalog/dictionary/replacements.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-125
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/replacements.md`
