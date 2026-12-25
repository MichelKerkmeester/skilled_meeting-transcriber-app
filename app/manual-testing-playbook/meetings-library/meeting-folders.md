---
title: "MUE-079 -- Meeting folders"
description: "This scenario checks Meeting folders for MUE-079: a new folder starts empty in column 1, takes a moved meeting, lists it in the folder's date groups and gives the meeting back to Unfiled when it is deleted."
version: 1.0.0.0
---

# MUE-079 -- Meeting folders

---

## 1. OVERVIEW

This scenario checks a new folder in column 1 of the meetings browser, the **Move to folder** action that puts a meeting into it, and how the folder's meetings show inside it. The folder count and the folder's column are how a long library stays sorted. A search narrows the folder's meetings, and deleting a folder must never take the meetings with it: they return to Unfiled.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is open.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and sits in no folder. Record the fixture script through the app if no such recording is there yet and set that title on the meeting.
- No meeting folder named `Lantern Orchard` exists.
- The browser shows the Columns view. Press Control-Command-3 if it does not.

- Feature ID: MUE-079
- Feature Name: Meeting folders
- Scenario Objective: A new folder shows an empty column and a count of `0`. Moving the meeting into it raises the count to `1` and lists the meeting in the folder's week groups, a search narrows the folder, deleting the folder leaves the meeting in Unfiled, and the narrow window and VoiceOver checks pass.
- Exact Prompt: `I want to put a meeting into a new folder, see it there and then remove the folder again.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and read the sidebar and column 1.
2. Click the plus button beside **Folders** in column 1.
3. Type `Lantern Orchard` in the name field that shows `New Folder` and press Return.
4. Click the `Lantern Orchard` row in column 1 and read the next column.
5. Click **All meetings** in column 1.
6. Select the `Lantern Orchard check-in` row, press Shift-Command-M and choose `Lantern Orchard`.
7. Click the `Lantern Orchard` row in column 1 again and read its count and its column.
8. Type `lantern` in the search field, read the column, then press Escape.
9. Right-click the `Lantern Orchard` row, choose **Rename**, type `Lantern Grove`, press Escape and read the name.
10. Right-click the `Lantern Orchard` row, choose **Delete folder…** and confirm with **Delete**.
11. Click **Unfiled** in column 1 and read the list.
12. Drag the window edge until it is narrower than about 700 points and read the browser, then widen it again.
13. Turn VoiceOver on with Command-F5, move through the Folders header, a folder row and its plus button, then turn VoiceOver off.

### Expected Signals

- Step 1: the sidebar shows the **Meetings** row with its nested, collapsible folder tree under it and the selected folder highlighted. Column 1 lists All meetings, Unfiled, a hairline, a **Folders** header with a plus button and the top-level folders.
- Step 3: a folder row named `Lantern Orchard` appears in column 1 with a count of `0`.
- Step 4: the next column reads `Lantern Orchard` with its own plus button and the empty state **Empty folder**. The header path reads Meetings, Lantern Orchard.
- Step 6: a card over the list shows "Moved to Lantern Orchard" with **Undo** for about twelve seconds and the row's folder chip reads `Lantern Orchard`.
- Step 7: the count beside the folder row reads `1` and the folder's column lists the `Lantern Orchard check-in` row under a week or month header such as This week, as a row and never as a tile.
- Step 8: while `lantern` is typed the folder's column keeps the row with its match count, and after Escape the full column is back.
- Step 9: Escape reverts the name field and the folder keeps the name `Lantern Orchard`.
- Step 10: the `Lantern Orchard` row leaves column 1 and the header path returns to a place that still exists.
- Step 11: Unfiled lists the `Lantern Orchard check-in` row in its day group.
- Step 12: the browser switches to the List view with one level at a time, the preview pane hides, and widening returns to Columns.
- Step 13: VoiceOver reads the folder row's name and count, and the plus button as New folder in the place it sits in.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

#### Check Verdicts

| Check | Expected | Verdict |
|---|---|---|
| Folder column | The folder's meetings show as rows in week or month groups after its subfolders | SKIP: the worker does not run the installed app; the operator records the manual pass |
| Search inside a folder | The folder's column narrows to the matches with their counts | SKIP: the worker does not run the installed app; the operator records the manual pass |
| Deleted folder | The folder row drops and its meetings appear in Unfiled | SKIP: the worker does not run the installed app; the operator records the manual pass |
| Narrow window | The browser switches to List and the rows keep their accessories readable | SKIP: the worker does not run the installed app; the operator records the manual pass |
| VoiceOver | Folder rows read their name and count, the plus button reads New folder | SKIP: the worker does not run the installed app; the operator records the manual pass |

### Pass/Fail Criteria

- PASS when the folder count goes from `0` to `1` as the meeting moves in, the folder's column lists the meeting as a row in a date group, a search narrows the folder, Escape reverts a rename, deleting the folder leaves the meeting in Unfiled, the sidebar folder tree follows the folder and shows its count, the narrow window switches to List and VoiceOver reads the rows and the plus button.
- FAIL when the count never changes, the folder's column does not list the moved meeting, a meeting draws as a tile, the sidebar folder tree does not match column 1, deleting a folder takes the meeting out of the library, or the narrow window or VoiceOver check misses its expected signal.

### Failure Triage

1. Look for a second `New Folder` row in column 1, since each click on the plus button creates another folder.
2. Click **All meetings** and read the folder chip on the meeting row to see where the meeting is filed.
3. Reopen the folder row after a moment, since the counts follow the meeting list.
4. Check whether a view was picked for the place, since a picked List or Icons view replaces the columns.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture recording is missing from the library.
- Undo: Nothing to undo when every step finishes, because the delete step removes the folder. If a step stops earlier, right-click the `Lantern Orchard` row in column 1, choose **Delete folder…** and confirm with **Delete**, then check the meeting is back in **Unfiled**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meeting-folders.md`](../../feature-catalog/meetings-library/meeting-folders.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-079
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meeting-folders.md`
