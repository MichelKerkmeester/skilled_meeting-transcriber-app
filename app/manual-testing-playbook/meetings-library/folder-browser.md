---
title: "MUE-278 -- Folder browser"
description: "This scenario checks Folder browser for MUE-278: Folder mode draws the Finder-style browser with the timeline tiles, the sortable list, the columns, the preview pane, the path bar menus, back and forward, the view keys, the icon-size slider and per-folder memory."
version: 1.0.0.0
---

# MUE-278 -- Folder browser

---

## 1. OVERVIEW

This scenario checks Folder mode of the Meetings page. The Date and Folder control beside the search field switches the page from the day-grouped list to a Finder-style browser: folder tiles with an eight-week timeline in icon view, a sortable list with a Latest column, or Miller columns, with the preview pane on the right and the foot path bar whose folder parts open menus of the folders at each level. It also checks the view keys Control-Command-1, 2 and 3, the five sort keys and both directions, the icon-size slider, back and forward, and the per-folder memory with Use as defaults. A wrong view, a native menu, a lost sidebar selection or a folder that leaks its meetings onto the landing page misleads every later step in Folder mode.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Muesli is open on the Meetings page.
- The library holds at least three folders, one of them with a subfolder and one with no meetings, and at least one meeting in no folder.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and sits in a folder.
- The Meetings page opens in Date mode. If it does not, pick Group by Date in the scope menu before step 1.

- Feature ID: MUE-278
- Feature Name: Folder browser
- Scenario Title: Folder browser in icon, list and column views
- Scenario Objective: Folder mode opens with every folder closed and draws the timeline tiles, the list and the columns. The preview pane follows the selection, the path bar parts open the folders at each level in the app's Menu panel, back and forward and the view keys work, and the view, sort and icon size are remembered per folder with Use as defaults.
- Exact Prompt: `I want to browse my folders like a Finder, with tiles that preview what is inside and a path bar I can click.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and read the Date and Folder control right of the search field.
2. Click **Folder** in that control and read the location row, the tile grid, the preview pane and the foot path bar.
3. Click the tile of a folder with no meetings, read it, then click the tile of a folder with meetings.
4. Click a tile once, press the arrow keys to move the selection, then press Return to open the selected folder. Read the Folders and Meetings sections inside it, select the last folder tile and press Down.
5. Press Command-Up, then Command-[, then Command-], reading the location row each time.
6. Press Control-Command-2, Control-Command-3 and Control-Command-1 and read the three views.
7. In the list view, click the **Name** header twice, then the **Recorded** header, and read the arrow and the sort chip. Click a disclosure triangle and read the subfolders under the folder. Press Down to select an indented subfolder, read the preview pane and the path bar, then fold its parent with Left.
8. In the column view, click a folder in the first column, read the next column, then click a meeting in the last column and read the preview pane.
9. Click each part of the foot path bar, read the menu that opens, and pick a folder from it.
10. In the icon view, drag the icon-size slider at the right of the path bar to its ends and read the tile tiers. Press Tab until the slider holds the keyboard, press Up and Down and read the tiles. Click a folder again and read the size it kept.
11. Press Command-K, read the View, Sort by, Order, Icon size and Use as defaults rows, pick a different sort and a different icon size, then pick **Use as defaults**. Open another folder and read its view and sort.
12. Click a folder row in the sidebar while in Folder mode and read the location row, the path bar and the preview pane.
13. Press Option-Command-G or pick Group by Date, then read the page and the scope chip.
14. Drag the window edge to make the window narrower than about 820 points and read the browser.
15. Turn VoiceOver on with Command-F5, move through a tile, a header and a path bar part, then turn VoiceOver off.
16. Press Command-K and pick **Use as defaults** before leaving, or leave the browser as it was.

### Expected Signals

- Step 1: the Date and Folder control sits beside the scope chip with Date selected, and the page shows the day-grouped list with the Today band.
- Step 2: the location row reads Meetings with back and forward disabled, the statistics strip is gone and the Today band is one line with the day, the counts, the next meeting, join next with Command-T and show today with Option-Command-T. The grid shows one tile per top-level folder with a faint eight-week timeline, the newest bar lighter than the rest, the name and the meeting count under it. The selected tile takes the selected plate and its name a pill. An empty folder shows a dashed plate and Empty. Unfiled ends the grid with a dashed edge. The preview pane shows the selected folder's large tile, its name, its facts and its newest three meetings. No meeting is listed on the landing page.
- Step 3: the empty folder's tile is dashed with Empty and its preview reads Folder, Empty with No meetings yet. The folder with meetings shows bars, a count and its newest meetings. Medium tiles show the newest date at the top left, large tiles add the newest length and two month marks, small tiles show no text.
- Step 4: arrows move the selection across the grid, and Return opens the folder: the location row names it, the path bar adds its part, and the page lists its subfolders under Folders and its own meetings under Meetings as page thumbnails. Down from the last folder row selects the meeting below it.
- Step 5: Command-Up returns to the folder above or Meetings. Command-[ returns to the place left behind and Command-] goes forward again, and the forward button dims when there is nothing ahead.
- Step 6: Control-Command-2 draws the sortable list with the columns Name, Latest, Last meeting, Meetings, Recorded and People. Control-Command-3 draws the Miller columns. Control-Command-1 returns to the icons. Control-Command-2 and 3 never jump to a sidebar row.
- Step 7: the first click on Name sorts A to Z, the second flips to Z to A, and the arrow moves with the active column. The Recorded header starts longest first. The sort chip names the same key and direction. The disclosure triangle folds the subfolders out under their parent with an indent, and Unfiled stays last. The indented subfolder takes the selection plate, the preview pane shows it and the path bar names its parent and itself. Left folds the parent and the selection moves to the parent.
- Step 8: a clicked folder appends its column, the columns share the width, and each folder row shows its newest meeting and date under its name. A clicked meeting puts the selection plate on its row and the meeting's notes in the preview pane with the folder path up to that meeting in the path bar.
- Step 9: each folder part of the path bar opens the app's own Menu panel anchored under it, with the folders at that level and the current one checked, never a system menu. Choosing one moves the browser there. The Meetings part lists the top-level folders and Unfiled.
- Step 10: the icon-size slider steps the tiles through 48, 96 and 144 points with the tier's radius. With the slider focused, Up and Down step it and the tile selection stays put. A folder remembers the size it was given.
- Step 11: the action panel lists Icons, List and Columns with the current view checked, Sort by with the five keys, Order with the two directions, Icon size with the three sizes, and Use as defaults. After Use as defaults another folder opens with the chosen view and sort.
- Step 12: a sidebar folder click opens that folder in the same browser, with its name in the location row and its part in the path bar, and back returns to the previous place. Unfiled in the browser does not select the Meetings row in the sidebar.
- Step 13: the page returns to the day-grouped list with its Today band, and the scope chip keeps the folder if the browser was opened in one.
- Step 14: the preview pane hides, the tiles or rows keep readable labels, and the path bar keeps its slider and its menus.
- Step 15: a tile reads its spoken summary, such as Dailies folder, 98 meetings, last meeting Today, and never reads its bars or glyph. A header reads its name and sort direction. A path bar part reads its name as a button with the hint that it opens a menu.
- Step 16: the browser is left as the operator found it or as they chose it.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when Folder mode draws the timeline tiles, the sortable list with the Latest column, the Miller columns, the folder summary and meeting preview pane, the path bar with app-owned menus, the folded Today line, back and forward, the view keys, the sort keys and directions, the three icon sizes and per-folder memory with Use as defaults, hides the stats strip and the preview pane at a narrow width, and reads tile, header and path bar names to VoiceOver.
- FAIL when a native menu opens from the path bar or the sort chip, a meeting appears on the landing page, the tiles lose their timeline or the Empty and Unfiled plates, a sidebar click leaves the browser out of step, Control-Command-1, 2 or 3 jumps to a sidebar row, the list has no Latest column, sorting the header and the chip disagree, Unfiled is not last, the sort or view is not remembered per folder, the narrow window clips the rows, or VoiceOver reads bars, glyphs or an unnamed control.

### Failure Triage

1. Check whether the library holds at least one folder, since the Folder choice is disabled when none exists.
2. Check the scope chip: a folder scope keeps Folder mode scoped to that folder's tree, and All meetings returns the top level.
3. Check whether the search field holds text, since a search narrows the meetings the browser lists and hides the Today line.
4. Check the user defaults key `meetings.folderBrowser.v1` when a folder does not remember its view, sort or icon size.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a library with no folder.
- Undo: choose Group by Date in the Date and Folder control or the scope menu, open Command-K and pick Use as defaults only if you meant to, and move any meeting back to the folder it was in.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/folder-browser.md`](../../feature-catalog/meetings-library/folder-browser.md) | Feature catalog entry with the behavior, the source files and the tests |
| [`meetings-library/meeting-folders.md`](../../feature-catalog/meetings-library/meeting-folders.md) | Feature catalog entry for the folder tree and the Move to folder flow |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-278
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/folder-browser.md`
