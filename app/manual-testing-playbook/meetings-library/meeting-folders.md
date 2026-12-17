---
title: "MUE-080 -- Meeting folders"
description: "This scenario checks Meeting folders for MUE-080: a new folder starts empty, takes a moved meeting, groups the Meetings list by folder and gives the meeting back to Unfiled when it is deleted."
version: 1.0.0.0
---

# MUE-080 -- Meeting folders

---

## 1. OVERVIEW

This scenario checks a new folder in the Meetings section of the sidebar, the **Move to folder…** action that puts a meeting into it, and the **Group by Folder** view of the Meetings list. The folder count and the folder page are how a long library stays sorted. Grouping by folder keeps the folder filter, combines with a search, drops a deleted folder's section and leaves its meetings under Unfiled. Deleting a folder must never take the meetings with it.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Muesli is open.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and sits in no folder. Record the fixture script through the app if no such recording is there yet and set that title on the meeting.
- No meeting folder named `Lantern Orchard` exists.
- The Meetings list grouping is **Group by Date**; if it is not, pick **Group by Date** in the scope menu before step 1.

- Feature ID: MUE-080
- Feature Name: Meeting folders
- Scenario Objective: A new folder shows an empty page and a count of `0`. Moving the meeting into it raises the count to `1`, Folder grouping and the folder filter work together, a search keeps the grouping, deleting the folder while grouped leaves the meeting under Unfiled, and the narrow window and VoiceOver checks pass.
- Exact Prompt: `I want to put a meeting into a new folder, group my meetings by folder and then remove the folder again.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Click the **New Meeting Folder** button in the Meetings sidebar row.
3. Click the sidebar field that shows `New Folder`, type `Lantern Orchard` to replace it and press Return.
4. Read the page under the sidebar.
5. Click **Meetings** in the sidebar.
6. Click the `Lantern Orchard check-in` row, press Command-K and choose **Move to folder…**, then choose `Lantern Orchard`.
7. Click the `Lantern Orchard` row in the sidebar.
8. Click **Meetings** in the sidebar, click the scope menu right of the search field and choose **Group by Folder**.
9. Click the `Lantern Orchard` row in the sidebar again, so the folder filter and Folder grouping are both active.
10. Type `lantern` into the field whose placeholder reads **Search Lantern Orchard…**, read the list, then clear the field with Escape.
11. Open the scope menu and choose **All meetings**, then right-click the `Lantern Orchard` row in the sidebar, choose **Delete** and confirm with **Delete**.
12. Drag the window edge to make the window narrower than about 820 points and read the grouped list.
13. Turn VoiceOver on with Command-F5, move through the section headers and the Group by choices, then turn VoiceOver off.
14. Open the scope menu and choose **Group by Date**.

### Expected Signals

- Step 3: a folder row named `Lantern Orchard` appears under **Meetings** in the sidebar with a count of `0`.
- Step 4: the scope menu at the right of the search field reads `Lantern Orchard` and the page shows **No meetings in this folder**.
- Step 6: the meeting row keeps its place in the list and gains the folder name `Lantern Orchard` after its title.
- Step 7: the count beside the folder row reads `1` and the page lists the `Lantern Orchard check-in` row.
- Step 8: the grouped list shows the `Lantern Orchard check-in` row under a small gray header that reads `Lantern Orchard`, while the scope chip reads **All meetings**; the action panel View section lists **Group by Date** and **Group by Folder** with Folder checked, and the scope menu marks Group by Folder checked.
- Step 9: the scope chip reads `Lantern Orchard`, the folder filter stays active, and the list keeps the `Lantern Orchard` header with the row under it.
- Step 10: while `lantern` is typed the row stays under the `Lantern Orchard` header with its match count, no day header replaces the folder header, and the **Today** band steps aside; after Escape the full grouped list is back.
- Step 11: the `Lantern Orchard` folder leaves the sidebar and its section header; the `Lantern Orchard check-in` row moves under a header that reads **Unfiled**, last in the list.
- Step 12: the detail pane is hidden, the folder or Unfiled header and the row stay readable, and the folder path accessory is not repeated on the row inside its own section.
- Step 13: VoiceOver reads each section header as a heading and reads the current Group by choice as selected.
- Step 14: the list returns to its day headers with the **Today** band above them.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

#### Check Verdicts

| Check | Expected | Verdict |
|---|---|---|
| Folder filter plus Folder mode | Scope chip names the folder, its own section stays first, its meetings are listed under it | SKIP: the worker does not run the installed app; the operator records the manual pass |
| Search plus Folder mode | Matches stay under their folder headers and the Today band steps aside | SKIP: the worker does not run the installed app; the operator records the manual pass |
| Deleted folder while grouped | The folder section drops and its meetings appear under Unfiled last | SKIP: the worker does not run the installed app; the operator records the manual pass |
| Narrow window | The detail pane hides and the grouped rows keep their accessories readable | SKIP: the worker does not run the installed app; the operator records the manual pass |
| VoiceOver | Section headers read as headings and the Group by choice reads as selected | SKIP: the worker does not run the installed app; the operator records the manual pass |

### Pass/Fail Criteria

- PASS when the folder count goes from `0` to `1` as the meeting moves in, Folder grouping shows the folder path header with the folder filter and with a search, deleting the folder leaves the meeting under Unfiled, the narrow window stays readable and VoiceOver reads the headers and the current choice.
- FAIL when the count never changes, the folder page does not list the moved meeting, Folder grouping drops the folder filter or the grouped rows, deleting a folder takes the meeting out of the library, or the narrow window or VoiceOver check misses its expected signal.

### Failure Triage

1. Look for a second `New Folder` row in the sidebar, since each click on **New Meeting Folder** creates another folder.
2. Click **Meetings** in the sidebar, or pick **All meetings** in the scope menu, and read the folder name on the meeting row, since a row hides its folder while its own folder is the scope you are on or grouped under its own section.
3. Reopen the folder row after a moment, since the sidebar count follows the meeting list.
4. Pick **Group by Date** or **Group by Folder** in the scope menu, since the choice is remembered between launches and Folder is disabled when no folder exists.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture recording is missing from the library.
- Undo: Nothing to undo when every step finishes, because the last step sets Group by Date and the delete step removes the folder. If a step stops earlier, right-click the `Lantern Orchard` row in the sidebar, choose **Delete** and confirm with **Delete**, then check the meeting is back under **Meetings** with no folder name on its row, and pick **Group by Date** in the scope menu.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meeting-folders.md`](../../feature-catalog/meetings-library/meeting-folders.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-080
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meeting-folders.md`
