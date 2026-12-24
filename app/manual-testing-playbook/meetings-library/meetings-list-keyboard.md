---
title: "MUE-248 -- Meetings list keyboard and actions"
description: "This scenario checks Meetings list keyboard and actions for MUE-248: the arrow keys, Return, the Command-K action panel and the Command-J composer drive the Meetings list without the mouse."
version: 1.0.0.0
---

# MUE-248 -- Meetings list keyboard and actions

---

## 1. OVERVIEW

This scenario checks that the Meetings list can be driven from the keyboard: the selection, the action panel with its filter and shortcuts, a move to a folder, and the chat composer behind Command-J. The list has no per-row buttons, so an action panel that does not open or a shortcut that does nothing leaves rename, move and delete out of reach.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is open.
- The fixture recording is in the library with the title `Lantern Orchard check-in`.
- A folder named `Lantern Orchard` exists. Create it with the plus button beside **Folders** in column 1 of the browser if it is missing.

- Feature ID: MUE-248
- Feature Name: Meetings list keyboard and actions
- Scenario Objective: The fixture row moves to a folder and back through the action panel and its shortcut, and Command-J opens and closes the composer, all without the mouse.
- Exact Prompt: `I want to move a meeting into a folder and ask a question without touching the mouse.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Type `lantern` into the search field, then press the down arrow until the fixture row is highlighted.
3. Press Command-K.
4. Type `move`.
5. Press Return, type `Lantern Orchard` and press Return again.
6. Press Escape, press Escape again, then choose **Lantern Orchard** in the scope menu and read the list.
7. Choose **All meetings** in the scope menu, highlight the fixture row and press Shift-Command-M, then choose **Unfiled**.
8. Press Command-J and type `hello` into the chat window without clicking.
9. Press Command-J again.
10. Press Command-K, press Escape, then press Command-. only if no meeting is recording.
11. Click the search field, type `lantern`, then click the clear button at the right end of the field and type `x`.
12. Clear the field, narrow the window until the preview pane is gone, highlight the fixture row with the down arrow, then repeat the Shift-Command-M move to `Lantern Orchard` by typing the name and pressing Return. Move it back to **Unfiled** the same way.

### Expected Signals

- Step 2: the list keeps the fixture row and the highlight sits on it, and the action bar at the top reads **Open meeting** with a Return key cap. The row ends its gray text with a match count such as **1 match** or more, the search bar shows the total after the field, and the field shows only its caret with no colored ring or border. A gray circled x sits at the right end of the field while it holds text.
- Step 3: the action panel drops below the action bar at the top with a **Meeting** section (**Open meeting**, **Rename…** with Command-R, **Move to folder** with Shift-Command-M, **Delete meeting…** with Control-X in coral) and a **Meetings** section that starts with **Start meeting** and Command-N.
- Step 4: only **Move to folder** stays in the panel.
- Step 5: the panel shows the folder page with **Unfiled**, every folder except the current one and **New folder…**; the filter narrows it to `Lantern Orchard`, the panel closes and a card over the list reads **Moved to Lantern Orchard** with **Undo** for about twelve seconds.
- Step 6: the first Escape empties the field, the second takes the caret out of it, and the folder view lists the fixture row.
- Step 7: the folder page opens straight from the shortcut and the row returns to unfiled.
- Step 8: the separate chat window opens over the library and its composer reads **Ask a question…**; the typed text lands in it.
- Step 9: the chat window closes and the search field takes the keyboard again. Opening **People** shows the composer docked at the bottom with `hello` still in it.
- Step 10: the panel opens and closes, and Command-. does nothing on the list because it belongs to **Stop Recording** in the Meeting menu.
- Step 11: the clear button empties the field and goes away, the whole list comes back, and the typed `x` lands in the field because the caret stayed there.
- Step 12: the arrow moves the highlight in the narrow list, the folder page opens over it, and Return moves the row both times without opening the meeting.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the row moves into the folder and back through the panel and the shortcut, the panel filters as typed and Command-J opens and closes the chat window with the typed text kept.
- FAIL when the panel does not open, a listed shortcut does nothing, the move does not happen or the composer loses the typed text.

### Failure Triage

1. Click the search field once and retry, since the list keys work only while the keyboard sits in the Meetings window and not in another text field.
2. Close any sheet or alert first, since the list never reads keys while one is open.
3. Check **Shortcuts** in the sidebar for a global hotkey that uses the same keys, since a global hotkey wins before the window sees the key.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture recording is missing from the library.
- Undo: Clear `hello` from the composer, and delete the `Lantern Orchard` folder if this run created it.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meetings-list-keyboard.md`](../../feature-catalog/meetings-library/meetings-list-keyboard.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-248
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meetings-list-keyboard.md`
