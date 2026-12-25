---
title: "MUE-255 -- Item context menu"
description: "This scenario checks the anchored item context menu for MUE-255: right-click, Control-click and Shift-F10 open one item's floating actions at a derived screen point. The panel flips and clamps inside the screen visible frame. Outside click, Escape, resize and window resign close it and return focus."
version: 1.0.0.0
---

# MUE-255 -- Item context menu

---

## 1. OVERVIEW

This scenario checks the anchored item context menu on a real Mac. A right click and a Control-click on a Meetings row and Shift-F10 on the selected row open the same panel. The panel flips and clamps inside the screen visible frame. Outside click, Escape, resize and window resign close it. A disabled item or empty resolved item sections open no menu. VoiceOver names the item and lands in the search field. The automated tests cover the registry, command mapping, coordinator state and source convention. They cannot drive a real pointer or VoiceOver.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished, so the dashboard opens in place of the setup window.
- The fixture meetings are present and the Meetings list shows at least three rows.
- The third row is a finished meeting, so step 2 uses the finished-fixture action list.
- The Shortcuts fixture includes an editable row whose **Reset to default** action is disabled.
- Note the selected page so Undo can return to it.

- Feature ID: MUE-255
- Feature Name: Item context menu
- Scenario Objective: A right click, Control-click or Shift-F10 on an item opens one anchored action panel with only that item's actions at the derived screen point. It flips and clamps inside the screen visible frame with the 12-point context margin. Outside click, Escape, resize and window resign close it. A disabled item or empty resolved item sections open no menu. VoiceOver reaches the same panel.
- Exact Prompt: `I want to right-click a meeting and see its own actions in a floating action panel, not the menu bar or the whole page.`

### Exact Command Sequence

1. Open Meetings and click the third row once, so the row is selected without opening the meeting.
2. Right-click the third row and read the panel.
3. Press Escape, then right-click the same row again and press Shift-F10 instead.
4. Press Escape, then Control-click the third row.
5. Right-click a row near the bottom edge of the screen and read where the panel opens.
6. With a menu open, click outside the panel. Repeat with Escape, resize the window and click another app to resign the window. After each close press the Down arrow once.
7. Open a menu on a row, type `rename` in its search field and press Return.
8. Open Shortcuts and right-click a fixed row with no item sections.
9. Right-click an editable Shortcuts row whose **Reset to default** action is disabled.
10. Turn on VoiceOver, focus the third row and use the Show actions custom action. Listen for the item name and where focus lands, then press Escape.
11. Open Command K on the Meetings page and read the group headers.
12. Open the Dictionary menu on a word, choose Set threshold and read the second-level page. Do the same for Merge with on a People row.

### Expected Signals

- Step 2: the finished fixture lists **Open meeting**, **Copy summary** or **Copy notes** as appropriate, **Rename…**, **Move to folder**, **Edit people…** and **Delete meeting…**. Page-only actions such as Start meeting and Import audio file… stay out of the menu.
- Step 3: Escape closes the panel and returns focus to the list. Shift-F10 opens the same panel for the selected row.
- Step 4: Control-click opens the same panel as a right click.
- Step 5: the floating panel's top-left starts at the derived screen point whose x is the secondary click's `pointX` and whose y comes from the item anchor's `minY`. It flips and clamps inside the screen's visible frame with the 12-point context margin.
- Step 6: each named trigger closes the panel. The row stays selected and is not opened. The next Down arrow moves the list selection.
- Step 7: typing filters the actions and Return runs the Rename action.
- Step 8: a fixed Shortcuts row with no item sections opens no menu.
- Step 9: an editable row with a disabled action still opens its menu and shows that action disabled.
- Step 10: VoiceOver reads the item title, focus lands in the action panel search field and Escape closes the panel.
- Step 11: the item group has the item title as its header and the global group has the page name as its header.
- Step 12: the second-level threshold and merge pages open in the anchored panel and run a choice.

### Evidence

The verdict and one line of reason. Copy no meeting title, note text, name or key.

### Pass/Fail Criteria

- PASS when steps 2 to 12 show every expected signal. The item's actions open at the derived screen point through right click, Control-click and Shift-F10. The panel flips and clamps inside the screen visible frame, and every named close trigger returns focus. No menu opens for a disabled item or empty resolved item sections. An editable row keeps its menu when one action is disabled. VoiceOver names the item and lands in the search field. Command-K labels both groups.
- FAIL when a screen action appears in the item menu. A trigger must not leave the panel open or open the row. A second menu must not stack.
- FAIL when a disabled item or empty resolved item sections opens a menu. An editable row must keep its menu when one action is disabled. Command-K must label both groups.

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
