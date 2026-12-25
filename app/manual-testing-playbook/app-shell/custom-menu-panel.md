---
title: "MUE-259 -- Custom Menu panel"
description: "This scenario checks the custom Menu panel family for MUE-259: every dropdown, chip, context menu, status panel and date field opens a custom panel with marks, pages, type-to-select and keys, and no native dropdown remains outside the menu bar exceptions."
version: 1.0.0.0
---

# MUE-259 -- Custom Menu panel

---

## 1. OVERVIEW

This scenario checks that the app opens its own Menu panel for every menu, picker, chip, context menu, status panel and date field instead of a native dropdown. It exercises the status item panel, a pop-up button, a pull-down chip, a context menu, a date field and calendar, keyboard navigation, and the narrow meeting header Actions button. A native pop-up, a clipped panel, a keyboard gap or a panel that stays open when it should close fails the scenario.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is built from this branch and open on the Meetings page.
- The library has at least one meeting and one folder.
- Nothing is recording.

- Feature ID: MUE-259
- Feature Name: Custom Menu panel
- Scenario Title: Custom Menu panel across the app
- Scenario Objective: Confirm that every dropdown, picker, chip, context menu, the status panel and the date field use the custom Menu panel family with the mark column, drill-in pages, type-to-select, the full keyboard table and a VoiceOver menu role.
- Exact Prompt: `regarding dropdowns, make sure we dont use any native swift components anywhere and only use our custom design system components. Also make date fields and the graphical calendar custom.`

### Exact Command Sequence

1. Click the menu bar status icon.
2. Press Down until the **Cleanup model** row is highlighted (the fifth row when no upcoming calendar events are shown), then press Right, then Left and Escape.
3. On the Meetings page click the scope chip, press Down and type two letters of a folder name, then pick that folder's row with Return.
4. Right-click a meeting row and move the pointer over a row.
5. Open Settings and click a finite setting pop-up, then press Down and Return.
6. Open a meeting, open the Export page and read its rows. Open Edit people for the speaker-picker check. Then open Chat's scope picker, enable **Date range** and click the **From** date field.
7. In the calendar press Right, Page Down and then Return.
8. Narrow the window until the meeting header becomes compact and look for the Actions button.
9. Open the notification card chevron if a prompt is visible, or open a Models row chip, and read its choices.
10. Press Command-K on the Meetings page and read the panel's back row, mark column and keys.
11. Open a date field and type an invalid date, press Return, then type a valid date and press Return.
12. Scroll a long list away from a pull-down trigger, then click the trigger and check the panel anchors to the trigger's current position.
13. Set the window zoom to 125 percent and open a pop-up button, a pull-down chip and the Settings model pop-up, checking the chosen row and title stay lined up with the trigger.
14. Move the main window near a screen edge and open a pull-down chip and a context menu, checking the panel stays inside the visible screen.
15. Open the chat window's history, skills and model menus and a date field calendar inside a floating panel, checking each anchors to its trigger.
16. Resize the main window while a menu is closed, then open a pull-down chip, checking it anchors to the resized trigger.

### Expected Signals

- Step 1: a custom dark panel opens under the status icon on the clicked screen, with the status item shown pressed. The rows are in sentence case and no native macOS menu is drawn.
- Step 2: the highlight wraps at the ends, the Cleanup model page opens with its back row, Left returns and Escape closes the panel.
- Step 3: the scope chip opens a List panel with a mark column, the typed prefix moves the highlight, and Return chooses the folder, closes the panel and opens the folder in the browser.
- Step 4: the context menu opens at the pointer, the meeting row keeps a one point Mist outline while open, and an outside click closes it.
- Step 5: the setting pop-ups share the column's right and left edges, the setting pop-up shows its current value, the opened list places the chosen row over the trigger with its title aligned and reaches the trigger's right edge, and the new choice is saved.
- Step 6: the Export page lists the current document and the full meeting as PDF and Markdown before the save panel opens. Edit people supplies the speaker-picker check. Chat's **From** date field and its calendar draw on the same custom floating surface, and no native popover is drawn.
- Step 7: the calendar highlight moves one day and one month inside the allowed range, Return commits the day and closes the panel.
- Step 8: the narrow header shows an Actions button with a Command-K key cap and no Export or More actions menu. It opens the same panel as Command-K.
- Step 9: the notification chevron is a custom pull-down with a Record as section header and radio marks. The Models chip is a radio list with mark column icons kept.
- Step 10: Command-K shows a mark column on chosen rows, a back row on pages, and no ellipsis on rows that open a page.
- Step 11: the invalid date keeps the calendar panel open with a destructive edge and one helper line, and the valid date commits and closes the panel.
- Step 12: the panel opens directly under the scrolled trigger with its title aligned and inside the visible screen, never at the trigger's old position.
- Step 13: at 125 percent zoom the gap, margin and pop-up row offset scale with the panel so the chosen row stays over the trigger and its title lines up.
- Step 14: the panel clamps inside the visible frame at both edges and flips above or left when needed, on the screen that holds the trigger.
- Step 15: every floating panel menu and date calendar anchors to its trigger on the anchor screen and stays inside the visible frame.
- Step 16: the pull-down opens under the resized trigger with its edges and title aligned.

### Evidence

The verdict and one line of reason. Copy no meeting content, name or key.

### Pass/Fail Criteria

- PASS when every listed surface opens a custom Menu panel or calendar, keyboard and pointer navigation follow the table, the mark column keeps icons, and the panel closes on the expected triggers.
- FAIL when a native menu, pop-up button, picker or popover appears, a panel is clipped at a window edge, a key does nothing or leaves focus in the panel, a chosen row loses its icon, or an invalid typed date is accepted.

### Failure Triage

1. Check whether the surface is one of the allowed native exceptions: the menu bar menus, text editing menu, save and open panels, NSAlert, or the share and contact pickers.
2. Check whether the focused field keeps typing keys, as the List with field variant does.
3. Check the app version: a build before this packet still shows native menus.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting exists.
- Undo: set any changed setting or scope back to the value it had before the run.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/custom-menu-panel.md`](../../feature-catalog/app-shell/custom-menu-panel.md) | Feature catalog entry with the behavior, the source files and the tests |
| [`app-shell/menu-bar-menu.md`](../../feature-catalog/app-shell/menu-bar-menu.md) | Feature catalog entry for the status item panel |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-259
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/custom-menu-panel.md`
