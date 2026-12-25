---
title: "Meeting folders"
description: "Meeting folders group meetings into a tree of named folders that the first column of the meetings browser shows."
trigger_phrases:
  - "meeting folders"
  - "new meeting folder"
  - "new subfolder"
  - "move meeting to folder"
version: 1.0.0.0
---

# Meeting folders

## 1. OVERVIEW

Meeting folders group meetings into a tree of named folders that the first column of the meetings browser shows.

The user meets folders in column 1 of the Meetings page, under All meetings and Unfiled. Each folder row shows its name over its newest meeting, its meeting count and a chevron. Every row that opens a place, All meetings and Unfiled included, has that second line and the same height, and an empty one says "No meetings". The sidebar's Meetings row shows the nested, collapsible folder tree under it, and column 1 holds the same tree.

---

## 2. HOW IT WORKS

The Folders header in column 1 and each folder's column header carry a plus button, and the action panel offers "New folder". `createFolder(parent:)` creates "New Folder" at the top level or inside the browsed folder, selects it and starts its inline name field: Return commits and Escape reverts. The context menu on a folder row, the app's own Menu panel, offers "Open folder", "New folder", "New subfolder", "Rename" and "Move folder", whose destination page lists "Top level" for a nested folder, then "Move up", "Move down" and "Delete folder…". A folder row can be dragged to reorder its siblings, and a meeting row dropped on a folder or on Unfiled moves there. Both end in the same notice with Undo.

A folder row calls showMeetingsHome. FolderBrowserLogic.entries lists only meetings whose folderID equals the open folder. Meetings in descendant folders appear in those folders and in the parent's rolled-up counts and previews, not in its direct meeting rows.

"Move to folder" in the action panel of the Meetings list, Move in the row of actions above All meetings, or Shift-Command-M on the selected row, opens a page with "Unfiled", every other folder as a path and "New folder…", and leaves the meeting's current folder out. A choice calls `moveMeeting`, and `FilingNoticeBar` shows a card over the list titled "Moved to" and the folder with Undo for twelve seconds. When the selected meeting leaves the open folder, the next meeting takes the selection. A failed write keeps the meeting where it was and shows "Couldn't move" with Try again until it is answered, and Command-Z also undoes the move; "New folder…" asks for a name and calls `createFolderAndMoveMeeting`. Deleting a folder moves its meetings to unfiled and reparents its subfolders to the deleted folder's parent or to the top level.

The Meetings page draws one browser for every place, described in [folder-browser.md](folder-browser.md). There is no Date or Folder switch any more: All meetings shows every meeting in day groups with a folder chip on each row, and a folder shows its subfolders and then its own meetings in week and month groups. The folder tree, its counts and the Move to folder flow above are unchanged.
---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 6318: createFolder inserts a folder row with an optional parent |
| `native/sources/native-app/meetings-view.swift` | Handler | line 3666: createFolder makes a folder in the browsed place and starts its inline name field |
| `native/sources/native-app/controller.swift` | Handler | `createFolder`, `createSubfolder`, `moveMeeting` and `deleteFolder` call the store and refresh app state |
| `native/sources/native-app/meetings-view.swift` | Handler | line 1147: folderSections lists the folders a meeting can move to and offers a new folder |
| `native/sources/native-app/meetings-view.swift` | Handler | line 3697: placeActions lists a folder's open, subfolder, rename, top-level and delete actions |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 2763: sections groups a place's meetings by day, or by week and month inside a folder |
| `native/sources/native-app/meetings-view.swift` | Handler | line 3710: managedFolder adds the rename field, the context menu, reordering and meeting drops to a folder row |
| `native/sources/native-app/meetings-view.swift` | Handler | line 3500: TranscriberListSectionHeader draws one section header per date group |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Covers folder creation, nesting, reparenting, deletion and meeting moves |
| `native/tests/transcriber-tests/meetings-folder-browser-tests.swift` | Automated test | Checks the merged columns for All meetings, Unfiled and a nested folder, the week and month groups inside a folder and the inline folder name commit and revert |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-folders.md`
- Origin: fork-changed (meetings-list-review)

Related references:
- [meetings-screen.md](meetings-screen.md) - Lists meetings and opens one
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
