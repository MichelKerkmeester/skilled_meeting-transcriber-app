---
title: "MUE-255 -- Item context menu"
description: "This scenario checks the anchored item context menu for MUE-255: right-click, Control-click and Shift-F10 open one item's actions below it, the menu flips above near the bottom, and outside click, Escape, scroll, resize and window resign close it and return focus."
version: 1.0.0.0
---

# MUE-255 -- Item context menu

---

## 1. OVERVIEW

This scenario checks the anchored item context menu on a real Mac: a right click and a Control-click on a Meetings row, Shift-F10 on the selected row, the flip above near the bottom edge, the closes on outside click, Escape, scroll, resize and window resign, a disabled row, and VoiceOver naming the item and landing in the search field. The automated tests cover placement, the registry, the command mapping, the coordinator state and the source convention; they cannot drive a real pointer or VoiceOver.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished, so the dashboard opens in place of the setup window.
- The fixture meetings are present and the Meetings list shows at least three rows.
- Note the selected page so Undo can return to it.

- Feature ID: MUE-255
- Feature Name: Item context menu
- Scenario Objective: A right click, Control-click or Shift-F10 on an item opens one anchored action panel with only that item's actions, it flips and clamps inside the window, closes on the named triggers, ignores a disabled row and is reachable with VoiceOver.
- Exact Prompt: `I want to right-click a meeting and see its own actions in the action panel below it, not the menu bar or the whole page.`

### Exact Command Sequence

1. Open Meetings and click the third row once, so the row is selected without opening the meeting.
2. Right-click the third row and read the panel.
3. Press Escape, then right-click the same row again and press Shift-F10 instead.
4. Press Escape, then Control-click the third row.
5. Right-click a row near the bottom edge of the window and read where the panel opens.
6. With a menu open, click outside the panel; repeat with Escape, scroll the list, resize the window and click another app to resign the window. After each close press the Down arrow once.
7. Open a menu on a row, type `rename` in its search field and press Return.
8. Select a row whose action is disabled, or a fixed Shortcuts row with no item actions, and right-click it.
9. Turn on VoiceOver, focus the third row and use the Show actions custom action; listen for the item name and where focus lands, then press Escape.
10. Open Command K on the Meetings page and read the group headers.
11. Open the Dictionary menu on a word, choose Set threshold and read the second-level page; do the same for Merge with on a People row.

### Expected Signals

- Step 2: the action panel opens below the third row with Open meeting, Copy notes, Rename, Move to folder and Delete only, and no Start meeting or Import audio file.
- Step 3: Escape closes the panel and returns focus to the list; Shift-F10 opens the same panel for the selected row.
- Step 4: Control-click opens the same panel as a right click.
- Step 5: the panel flips above the row near the bottom edge and stays fully inside the window.
- Step 6: each trigger closes the panel, the row stays selected and is not opened, and the next Down arrow moves the list selection.
- Step 7: typing filters the actions and Return runs the Rename action.
- Step 8: no menu opens on a disabled row.
- Step 9: VoiceOver reads the item title, focus lands in the action panel search field and Escape closes the panel.
- Step 10: the item group has the item title as its header and the global group has the page name as its header.
- Step 11: the second-level threshold and merge pages open in the anchored panel and run a choice.

### Evidence

The verdict and one line of reason. Copy no meeting title, note text, name or key.

### Pass/Fail Criteria

- PASS when steps 2 to 11 show every expected signal: only the item's actions below the row, the same path from Shift-F10 and Control-click, the flip and clamp, every close trigger returns focus, a disabled row opens nothing, VoiceOver names the item and lands in the search field, and Command-K labels both groups.
- FAIL when a screen action appears in the item menu, a trigger leaves the panel open or opens the row, a second menu stacks, a disabled row opens a menu, or Command-K has no group headers.

### Failure Triage

1. Click the Skilled Transcriber window once so it is frontmost, then retry the secondary click.
2. Check the row selection, because Shift-F10 acts on the selected item.
3. Check that Global search is closed, because the panel may sit over the list.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker.
- Undo: return to the page noted in the preconditions. No library item or setting changed.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/item-context-menu.md`](../../feature-catalog/app-shell/item-context-menu.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-255
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/item-context-menu.md`
