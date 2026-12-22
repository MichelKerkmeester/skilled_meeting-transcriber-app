---
title: "MUE-187 -- Reorder sidebar items"
description: "This scenario checks Reorder sidebar items for MUE-187: a row moved with its context menu keeps the new place after a quit and a relaunch."
version: 1.0.0.0
---

# MUE-187 -- Reorder sidebar items

---

## 1. OVERVIEW

This scenario checks that the sidebar rows can be reordered and that the new order survives a relaunch. It uses the row context menu, so no drag is needed.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open and the dashboard window is in front.
- The sidebar is expanded, not the narrow icon rail.
- **Open dashboard on launch** is on, so the window returns after a relaunch.

- Feature ID: MUE-187
- Feature Name: Reorder sidebar items
- Scenario Objective: Moving **Insights** up with the row menu puts it above **Dictations** and the new order survives a quit and a relaunch.
- Exact Prompt: `I want to put the Insights row higher in the sidebar and have it stay there after I restart Skilled Transcriber.`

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

### Expected Signals

- Step 1: a menu shows **Move up**, **Move down** and **Reset sidebar order**.
- Step 2: **Insights** moves above **Dictations**.
- Step 4: the window closes and the menu bar icon goes away.
- Step 5: the dashboard window opens by itself.
- Step 6: **Insights** still sits above **Dictations**.
- Step 8: **Insights** returns to the place it had before step 2.
- Step 9: **Move up** is greyed, because a row moves only within its own section and **Dictations** heads **Capture**. **Insights** sits below **Dictations** in **Capture** with its own numbered shortcut.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when **Insights** moves above **Dictations** and holds that place after the relaunch.
- FAIL when the menu does not move the row or the row is back below **Dictations** after the relaunch.

### Failure Triage

1. Right-click another row and check **Move up** and **Move down** appear there too.
2. Quit and open Skilled Transcriber once more, then check the order again.
3. Check **Open dashboard on launch** is on, so the sidebar is on screen after the relaunch.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example your saved sidebar order no longer has **Insights** directly below **Dictations**.
- Undo: nothing to undo after step 8, which put **Insights** back in its earlier place. If you stopped before step 8, right-click **Insights** and choose **Move down**.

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
