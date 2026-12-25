---
title: "MUE-187 -- Reorder sidebar items and sections"
description: "This scenario checks MUE-187: row and whole-section moves keep their places after a quit and a relaunch, and different drag types keep separate marks."
version: 1.0.0.0
---

# MUE-187 -- Reorder sidebar items and sections

---

## 1. OVERVIEW

This scenario checks that sidebar rows and whole sections can be reordered and that both orders survive a relaunch. It covers pointer drags, heading and row menus, keyboard menu access and VoiceOver actions.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open and the dashboard window is in front.
- The sidebar is expanded, not the narrow icon rail.
- **Open dashboard on launch** is on, so the window returns after a relaunch.

- Feature ID: MUE-187
- Feature Name: Reorder sidebar items and sections
- Scenario Objective: Moving **Insights** up with the row menu and **Capture** up with its heading menu puts Capture above Library, and both orders survive a quit and a relaunch.
- Exact Prompt: `I want to put Capture above Library and keep the sidebar the way I arrange it.`

### Exact Command Sequence

1. Right-click **Insights** in the sidebar.
2. Choose **Move up**.
3. Click the menu bar icon.
4. Choose **Quit**.
5. Open Skilled Transcriber again from the Applications folder.
6. Note where **Insights** sits in the list.
7. Right-click **Insights**.
8. Choose **Move down**.
9. Right-click **Dictations**, the first row under **Capture**.
10. Right-click the **Capture** heading and choose **Move section up**.
11. Drag the **App** heading to the upper half of **Capture** and drop it there.
12. Right-click the **Meetings** row and choose **Move section down**.
13. Focus the **App** heading with Tab, press Shift-F10 and choose **Move section up**.
14. Turn on VoiceOver, focus the **Capture** heading and choose its **Move section up** action, then turn VoiceOver off.
15. Click the menu bar icon, choose **Quit**, and open Skilled Transcriber again from the Applications folder.
16. Drag **Dictionary** over the **Capture** heading, drag the **Capture** heading over **Dictionary**, and drag a folder and a synthetic meeting over a heading. Cancel each drag.
17. Open a heading menu and choose **Reset sidebar order**.

### Expected Signals

- Step 1: a menu shows **Move up**, **Move down** and **Reset sidebar order**.
- Step 2: **Insights** moves above **Dictations**.
- Step 4: the window closes and the menu bar icon goes away.
- Step 5: the dashboard window opens by itself.
- Step 6: **Insights** still sits above **Dictations**.
- Step 8: **Insights** returns to the place it had before step 2.
- Step 9: **Move up** is greyed, because a row moves only within its own section and **Dictations** heads **Capture**. **Insights** sits below **Dictations** in **Capture** with its own numbered shortcut.
- Step 10: **Capture** and its rows stand above **Library**, and **Move section up** is greyed on the first section.
- Step 11: the **App** heading shows an open hand on hover and requests a closed hand when the system drag starts, while macOS can choose the visible pointer. **App** stands first with **Chat** and **Terminal**. **Chat** shows Command-1, the other numbered rows follow from the top, and **Settings** stays at the foot with Command-comma. The arrow returns after the drop.
- Step 12: **Library** moves with the Meetings folder tree, and the row menu contains both section moves beside its row moves.
- Step 13: the heading's shared action panel opens from the keyboard and moves the whole App section.
- Step 14: VoiceOver reads the heading, its drag hint and the available section actions. A boundary has no action in the missing direction.
- Step 15: the arranged rows and sections hold their places after the relaunch.
- Step 16: a row drag shows no section mark, a section drag shows no row mark, and folder and meeting drags show no section mark. Rows inside a section keep their own drops, and no mark remains after release. Every cancelled drag releases its hand and restores the arrow. Movable destination rows and whole folder rows keep the arrow because a click opens them.
- Step 17: **Reset sidebar order** restores the default rows and Library, Capture, App, and stores an empty value.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when **Insights** moves above **Dictations**, whole sections move with all their rows, both orders hold after the relaunch, and the drag types keep separate marks.
- FAIL when a menu or drag does not move its target, either order is lost after the relaunch, or one drag type shows another type's mark.

### Failure Triage

1. Right-click another row and check **Move up** and **Move down** appear there too.
2. Quit and open Skilled Transcriber once more, then check the order again.
3. Check **Open dashboard on launch** is on, so the sidebar is on screen after the relaunch.
4. Check both custom payload identifiers in the packaged app's exported type declarations, then repeat the pointer drops.
5. Release outside every target and check that no insertion mark remains.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example your saved sidebar order no longer has **Insights** directly below **Dictations**.
- Undo: step 17 restores the default rows and sections. If you stopped earlier, choose **Reset sidebar order** from any heading or movable row menu.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/sidebar-order.md`](../../feature-catalog/app-shell/sidebar-order.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-187
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/sidebar-order.md`
