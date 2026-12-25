---
title: "MUE-186 -- Sidebar navigation"
description: "This scenario checks Sidebar navigation for MUE-186: every sidebar row opens its screen, the Meetings folder tree folds and opens folders, Insights sits in Capture, Settings opens the page, and the toggle collapses the sidebar to an icon rail."
version: 1.0.0.0
---

# MUE-186 -- Sidebar navigation

---

## 1. OVERVIEW

This scenario checks the sidebar as the navigation of the app. Each row must change the screen, the **Meetings** row must hold the folder list and the toggle must collapse the sidebar to icons and bring it back.

Design wave check, only with a separate update-available fixture: the Settings row keeps the icon and whole word Settings on one line with a text-only Update or Ready capsule beside it. The indicator size keeps the word with tighter horizontal padding before the fixed Settings label could truncate. Hover and keyboard focus show the same shortcut hint in the fixed count column, and a New tag retires after its destination is visited.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is open and the dashboard window is in front.
- The sidebar is expanded, not the narrow icon rail.
- The design wave check uses a separate update-available fixture. Skip only that check when no update fixture is available.

- Feature ID: MUE-186
- Feature Name: Sidebar navigation
- Scenario Objective: The sidebar rows open their screens, the Meetings tree folds and unfolds and the toggle collapses the sidebar to a rail and restores it.
- Exact Prompt: `I want to move between the Skilled Transcriber screens from the sidebar and fold the sidebar away when I need the space.`

### Exact Command Sequence

1. Note the top of the sidebar, the name **Transcriber** and the **Search** row with its **⌘F** key cap, on any page but Settings.
2. Click **Dictations**.
3. Click **Meetings**.
4. Hold the pointer over the **Meetings** row and click the chevron button before its icon. Its help text reads **Collapse meeting folders**.
5. Click the same button again. Its help text now reads **Expand meeting folders**.
6. Click the sidebar toggle at the top right of the sidebar. Its help text reads **Hide sidebar ⌃⌘S**.
7. Click the same toggle again. Its help text now reads **Show sidebar ⌃⌘S**.
8. Click **Search**.
9. Close the search panel with Escape, open **Insights** and click **Start meeting**. Click the live pill to open the recording.
10. Read the **Meetings** row.
11. Click the sidebar toggle to collapse the sidebar and read the **Meetings** icon.
12. Click the **Dictations** icon in the rail, then click the **Meetings** icon.
13. Click **Stop** in the meeting header.
14. Expand the sidebar again and hold the pointer over **Dictations**, then over **Insights**.
15. Press Command-3.
16. Drag **Dictionary** above **Meetings**, hold the pointer over **Dictionary**, then press Command-1.
17. Click a folder under **Meetings**, then press mouse button 3 or swipe left on the trackpad to step back to the parent place.
18. Open the **View** menu and read the sidebar item. Press Control-Command-S, then open the **View** menu again. Press Control-Command-S once more, then press Command-K and read the last row of the panel. Open **Shortcuts** and find the sidebar row under **Navigation**.
19. With a synthetic meeting, drag to a folded parent and pause. Drop on a child, then select **Undo**. Repeat using **Move to folder** and search by path.
20. Drag a folder across parents and cancel. Drag between siblings, check the insertion line, drop and use **Undo**. Repeat with **Move down** in the grip panel.
21. In a disposable fixture with a failed save, use **Try again** after restoring write access. Repeat with the destination removed.
22. Check Command-N from Dictionary and Templates with the recording fixture. Stop each recording. Check Shift-Command-N for the page creation action.
23. Stop a recording and, while it is processing, read the top of the sidebar and press Command-N. Stop that recording too.
24. Open **Meetings**, press Tab until **Search** has the focus ring and press Space. Close the panel with Escape. Press Tab until the **Meetings** row has the ring. Press Down, then Left and Right on a folder that holds folders, then Return. Point at a folder inside another folder and read its tooltip. Rename a folder to a name longer than its row, rest the pointer on it for a second and read the whole name beside the row, then press the row and right-click it. With **Keyboard navigation** on in the macOS settings, click a meeting in the list and press Down.
25. Right click a folder, choose **Rename**, clear the name and press Return. Type the name of a folder beside it and press Return, then press Escape and Down.
26. Focus a folder with the arrows, press Shift-F10, choose **Move down**, then select **Undo**. Focus the folder again, press Tab to reach its grip and press Space, then Escape. Open a folder inside another one, then fold its parent, then fold the whole tree with the chevron on **Meetings**.
27. Drag the **Capture** heading above **Library**, then collapse the sidebar and check that Dictations and Insights lead the rail.
28. Drag the **App** heading to the top, hold the pointer over **Chat**, and check Command-1, Chat and Terminal at the top and Settings at the foot. With a model preparation fixture, check that its card stays directly above App.
29. Right-click a section heading and a movable destination row, choose **Move section up** and **Move section down**, then focus a heading and press Shift-F10. Check the same actions with VoiceOver.
30. Choose **Reset sidebar order** and check the default rows and Library, Capture, App in the full sidebar and rail.
31. If the update fixture is available, read the Settings row at its label size and at the narrower indicator size. Repeat with a downloaded-app-update fixture.

### Expected Signals

- Step 1: there is no greeting under **Transcriber**. Small gray headers in sentence case group the 28 point rows: **Library** over **Meetings**, **Templates**, **People** and **Dictionary**, **Capture** over **Dictations** and **Insights** with no **Timeline** row, and **App** over **Chat** and **Terminal**, with the **Settings** row at the foot behind a hairline. **Meetings**, **Dictations** and **Dictionary** show gray counts, and the **New** tags are gray, not blue.
- Step 2: the Dictations screen fills the right side and the row stays highlighted.
- Step 3: the Meetings screen shows the whole library, the **Meetings** row is highlighted with its count, and the folders sit indented under it.
- Step 4: the indented rows fold away and the chevron points right.
- Step 5: the folder rows come back.
- Step 6: the sidebar narrows to a rail of icons where **Transcriber** and **Search** are gone.
- Step 7: the full sidebar returns with the same row still highlighted.
- Step 8: a search panel opens over the window with a field that reads **Search all history…**.
- Step 9: the button turns into a pill with the meeting title over a red dot, **Recording** and the running time, and the meeting page opens with the recording running.
- Step 10: a red dot and a running time sit on the **Meetings** row.
- Step 11: the rail shows the dot at the top right of the **Meetings** icon and no time.
- Step 12: the live meeting page comes back instead of the meeting list.
- Step 13: the dot leaves the row and the rail.
- Step 14: **Dictations** shows **⌘** **5** in place of its count, and **Insights** shows **⌘** **6** key caps on its right: the keys count the rows from the top, and **Chat** takes **⌘** **7**.
- Step 15: the **People** page opens and its row is highlighted.
- Step 16: **Dictionary** shows **⌘** **1**, Command-1 opens the Dictionary page, and **Meetings** now shows **⌘** **2** under the pointer.
- Step 17: clicking a folder under Meetings opens that folder in the browser with the folder highlighted in the sidebar, and mouse button 3 or a swipe left steps back to the parent place.
- Step 18: the **View** menu lists **Hide Sidebar** with **⌃⌘S**. The first Control-Command-S narrows the sidebar to the rail and the menu item now reads **Show Sidebar**. The second brings the full sidebar back. The Command-K panel ends with a **Hide sidebar** row that shows the **⌃⌘S** key cap. The Shortcuts table lists **Show or hide sidebar** with **⌃⌘S** under **Navigation**.
- Step 20: the folder grip shows an open hand on hover and requests a closed hand when the system drag starts. macOS can replace that hand during the system drag. Release and cancellation restore the arrow, and the whole folder row keeps the arrow because a click opens it.
- Steps 19 to 22 show the destination, omit the current folder from Move, preserve the subtree, reject cross-parent drops and restore the old location on Undo. Retry reopens Move for a missing destination. Command-N starts a meeting on both pages and Shift-Command-N opens the word or template editor.
- Step 23: **Start meeting** stays under the header with a pill below it that reads **Processing**, and Command-N starts the next recording.
- Step 24: Space opens the search panel and the meeting list stays as it was. The focus ring walks the visible rows. Left folds the parent or moves to the row that holds it, Right unfolds it or enters it, Return opens the folder, and the page beside the sidebar does not move. The tooltip names the whole path, such as **Client projects / Workshops**. After the click in the list, Down moves the list selection and not the sidebar.
- Step 25: the line under the field reads **Enter a folder name**, then **Name already in use**, and Escape brings the old name back. The field has an outline and its empty text is dimmer than a folder name. Down moves on from the folder's row.
- Step 26: a focused folder without subfolders shows its six-dot grip. The action panel opens at the focused folder from the key and from the grip, while the page stays where it was. The folded parent keeps a quiet plate with a chevron between its name and its count, and the **Meetings** row keeps the plate when the whole tree is folded.
- Step 27: the Capture heading shows an open hand on hover and requests a closed hand for its system drag. Capture moves with Dictations and Insights, and the rail follows the same section order. The arrow returns after release.
- Step 28: App moves with Chat and Terminal, Chat shows Command-1, Settings stays at the foot, and the model preparation card stays directly above App. The heading releases its hand after the drop, and movable destination rows keep the arrow.
- Step 29: heading and movable-row menus offer both section moves and Reset sidebar order. The heading opens its menu from the keyboard and offers VoiceOver actions with a drag hint. Moves respect Reduce Motion.
- Step 30: Reset restores both default orders and leaves an empty saved value. Row, section, folder and meeting drags never show one another's marks.
- Step 31: the update fixture shows a text-only Update capsule and the downloaded-app fixture shows Ready. Both sizes keep the word, and the indicator size uses tighter horizontal padding while the Settings label stays whole.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when each row opens its screen and the tree folds and unfolds. The rail follows the saved section order and returns the full sidebar. Whole sections move by pointer and menu. Control-Command-S toggles the sidebar with the key shown in the menu, the tooltips and the Command-K panel. With an update fixture, the Settings row also keeps the Update or Ready word at both badge sizes.
- FAIL when a row does not change the screen, the tree does not fold or the collapsed sidebar keeps the labels. With an update fixture, also FAIL when the badge loses its Update or Ready word or the Settings label truncates.

### Failure Triage

1. Click the toggle twice more and check the full sidebar returns with the same row selected.
2. Check a folder row was not clicked, because folder rows open a folder instead of folding the tree.
3. Quit Skilled Transcriber and open it again, then check the sidebar starts expanded.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a sidebar left on the narrow icon rail, where the rows are not on screen.
- Undo: choose **Reset sidebar order** for the arrangement and open **Meetings**, select the row of the meeting you recorded, press Control-X and confirm **Delete**.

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
