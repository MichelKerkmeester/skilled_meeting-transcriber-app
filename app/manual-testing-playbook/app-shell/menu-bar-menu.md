---
title: "MUE-183 -- Menu bar menu"
description: "This scenario checks Menu bar menu for MUE-183: the menu lists the recording row, the recent dictations, the model submenus and the item that opens settings."
version: 1.0.0.0
---

# MUE-183 -- Menu bar menu

---

## 1. OVERVIEW

This scenario checks the menu that opens from the menu bar icon. The menu must show the recording row, the recent dictations and the dictation and meeting model submenus. Its Settings item must open the Settings screen.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open and its icon shows in the menu bar.
- The dashboard window is closed.
- No meeting is recording.

- Feature ID: MUE-183
- Feature Name: Menu bar menu
- Scenario Objective: The menu bar menu lists the recording, dictation and model rows and its Settings item opens the Settings screen.
- Exact Prompt: `I want to see what the menu bar icon offers and open the Skilled Transcriber settings from it.`

### Exact Command Sequence

1. Click the menu bar icon.
2. Check that the menu shows **Start meeting recording** near the top and **Recent dictations**, **Dictation model** and **Meeting summary provider** below it.
3. Move the pointer over **Recent dictations**.
4. Move the pointer over **Dictation model**.
5. Move the pointer over **Meeting summary provider**.
6. Click **Settings…**.
7. Click the menu bar icon again.

### Expected Signals

- Step 2: the menu lists those rows in that order, with **Settings…** and **Quit Skilled Transcriber** near the bottom.
- Step 3: the submenu shows **No dictations yet** when no dictation was saved, otherwise a short list of recent dictation texts.
- Step 4: the submenu opens with an **On this Mac** heading and lists the local models that are on disk.
- Step 5: the submenu lists the meeting backends such as **ChatGPT** and **Anthropic**, with a tick in front of the current one.
- Step 6: the Settings page opens with its toolbar of tabs and the **Search settings…** field at the toolbar's trailing edge.
- Step 7: the same rows are listed again.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the menu lists the recording row and the three submenus, each submenu opens and the Settings item opens the Settings screen.
- FAIL when a row is missing, a submenu does not open or the Settings item does not open the Settings screen.

### Failure Triage

1. Click the menu bar icon once more and check the same rows are listed.
2. Quit Skilled Transcriber and open it again, then check the rows return.
3. Check that no meeting is recording, because the recording rows change while one records.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a menu bar too full to show the Skilled Transcriber icon.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/menu-bar-menu.md`](../../feature-catalog/app-shell/menu-bar-menu.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-183
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/menu-bar-menu.md`
