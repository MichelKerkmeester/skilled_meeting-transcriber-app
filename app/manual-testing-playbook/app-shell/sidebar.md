---
title: "MUE-186 -- Sidebar navigation"
description: "This scenario checks Sidebar navigation for MUE-186: every sidebar row opens its screen, the Meetings folder tree folds and opens folders, Insights sits in Capture, Settings opens the page, and the toggle collapses the sidebar to an icon rail."
version: 1.0.0.0
---

# MUE-186 -- Sidebar navigation

---

## 1. OVERVIEW

This scenario checks the sidebar as the navigation of the app. Each row must change the screen, the **Meetings** row must hold the folder list and the toggle must collapse the sidebar to icons and bring it back.

Design wave check: the Settings row keeps the icon and whole word Settings on one line with the compact Update capsule beside it, which drops to its indicator arrow before the label truncates. Hover and keyboard focus show the same shortcut hint in the fixed count column, and a New tag retires after its destination is visited.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is open and the dashboard window is in front.
- The sidebar is expanded, not the narrow icon rail.

- Feature ID: MUE-186
- Feature Name: Sidebar navigation
- Scenario Objective: The sidebar rows open their screens, the Meetings tree folds and unfolds and the toggle collapses the sidebar to a rail and restores it.
- Exact Prompt: `I want to move between the Skilled Transcriber screens from the sidebar and fold the sidebar away when I need the space.`

### Exact Command Sequence

1. Note the top of the sidebar, the name **Skilled Transcriber** and the **Search** row with its **⌘F** key cap.
2. Click **Dictations**.
3. Click **Meetings**.
4. Hold the pointer over the **Meetings** row and click the chevron button that shows at its right. Its help text reads **Collapse meeting folders**.
5. Click the same button again. Its help text now reads **Expand meeting folders**.
6. Click the sidebar toggle at the top right of the sidebar. Its help text reads **Hide sidebar ⌃⌘S**.
7. Click the same toggle again. Its help text now reads **Show sidebar ⌃⌘S**.
8. Click **Search**.
9. Close the search panel with Escape and start a meeting recording from the menu bar icon.
10. Read the **Meetings** row.
11. Click the sidebar toggle to collapse the sidebar and read the **Meetings** icon.
12. Click the **Dictations** icon in the rail, then click the **Meetings** icon.
13. Click **Stop** in the meeting header.
14. Expand the sidebar again and hold the pointer over **Dictations**, then over **Insights**.
15. Press Command-3.
16. Drag **Dictionary** above **Meetings**, hold the pointer over **Dictionary**, then press Command-1.
17. Click a folder under **Meetings**, then press mouse button 3 or swipe right on the trackpad to step back to the parent place.
18. Open the **View** menu and read the sidebar item. Press Control-Command-S, then open the **View** menu again. Press Control-Command-S once more, then press Command-K and read the last row of the panel. Open **Shortcuts** and find the sidebar row under **Navigation**.

### Expected Signals

- Step 1: there is no greeting under **Skilled Transcriber**. Small gray headers in sentence case group the 28 point rows: **Library** over **Meetings**, **Templates**, **People** and **Dictionary**, **Capture** over **Dictations** and **Insights** with no **Timeline** row, and **App** over **Chat** and **Terminal**, with the **Settings** row at the foot behind a hairline. **Meetings**, **Dictations** and **Dictionary** show gray counts, and the **New** tags are gray, not blue.
- Step 2: the Dictations screen fills the right side and the row stays highlighted.
- Step 3: the Meetings screen shows the whole library, the **Meetings** row is highlighted with its count, and the folders sit indented under it.
- Step 4: the indented rows fold away and the chevron points right.
- Step 5: the folder rows come back.
- Step 6: the sidebar narrows to a rail of icons where **Skilled Transcriber** and **Search** are gone.
- Step 7: the full sidebar returns with the same row still highlighted.
- Step 8: a search panel opens over the window with a field that reads **Search all history…**.
- Step 9: the meeting page opens with the recording running.
- Step 10: a red dot and a running time sit on the **Meetings** row.
- Step 11: the rail shows the dot at the top right of the **Meetings** icon and no time.
- Step 12: the live meeting page comes back instead of the meeting list.
- Step 13: the dot leaves the row and the rail.
- Step 14: **Dictations** shows **⌘** **5** in place of its count, and **Insights** shows **⌘** **6** key caps on its right: the keys count the rows from the top, and **Chat** takes **⌘** **7**.
- Step 15: the **People** page opens and its row is highlighted.
- Step 16: **Dictionary** shows **⌘** **1**, Command-1 opens the Dictionary page, and **Meetings** now shows **⌘** **2** under the pointer.
- Step 17: clicking a folder under Meetings opens that folder in the browser with the folder highlighted in the sidebar, and mouse button 3 or a swipe right steps back to the parent place.
- Step 18: the **View** menu lists **Hide Sidebar** with **⌃⌘S**. The first Control-Command-S narrows the sidebar to the rail and the menu item now reads **Show Sidebar**. The second brings the full sidebar back. The Command-K panel ends with a **Hide sidebar** row that shows the **⌃⌘S** key cap. The Shortcuts table lists **Show or hide sidebar** with **⌃⌘S** under **Navigation**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when each row opens its screen, the tree folds and unfolds, the rail keeps the icons and returns the full sidebar, and Control-Command-S toggles the sidebar with the key shown in the menu, the tooltips and the Command-K panel.
- FAIL when a row does not change the screen, the tree does not fold or the collapsed sidebar keeps the labels.

### Failure Triage

1. Click the toggle twice more and check the full sidebar returns with the same row selected.
2. Check a folder row was not clicked, because folder rows open a folder instead of folding the tree.
3. Quit Skilled Transcriber and open it again, then check the sidebar starts expanded.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a sidebar left on the narrow icon rail, where the rows are not on screen.
- Undo: open **Meetings**, select the row of the meeting you recorded, press Control-X and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/sidebar.md`](../../feature-catalog/app-shell/sidebar.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-186
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/sidebar.md`
