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

The user meets folders in column 1 of the Meetings page, under All meetings and Unfiled. Each folder row shows its name, its meeting count and a chevron. The sidebar keeps one Meetings row and lists no folders.

---

## 2. HOW IT WORKS

The Folders header in column 1 and each folder's column header carry a plus button, and the action panel offers "New folder". `createFolder(parent:)` creates "New Folder" at the top level or inside the browsed folder, selects it and starts its inline name field: Return commits and Escape reverts. The context menu on a folder row, the app's own Menu panel, offers "Open folder", "New subfolder", "Rename", "Delete folder…" and "Move to top level" for a nested folder. A folder row can be dragged to reorder the tree, and a meeting row dropped on a folder or on Unfiled moves there.

A folder row calls `showMeetingsHome`. The browser then lists the meetings returned by `recentMeetings`, which includes meetings in descendant folders. `meetingCounts` counts each folder together with all folders below it.

"Move to folder…" in the action panel of the Meetings list, or Shift-Command-M on the selected row, opens a page with "Unfiled", every folder path and "New folder…". A choice calls `moveMeeting` and the action bar shows "Moved to" and the folder for three seconds; "New folder…" asks for a name and calls `createFolderAndMoveMeeting`. Deleting a folder moves its meetings to unfiled and reparents its subfolders to the deleted folder's parent or to the top level.

The Meetings page draws one browser for every place, described in [folder-browser.md](folder-browser.md). There is no Date or Folder switch any more: All meetings shows every meeting in day groups with a folder chip on each row, and a folder shows its subfolders and then its own meetings in week and month groups. The folder tree, its counts and the Move to folder flow above are unchanged.
---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 5143: createFolder inserts a folder row with an optional parent |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2598: createFolder makes a folder in the browsed place and starts its inline name field |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `createFolder`, `createSubfolder`, `moveMeeting` and `deleteFolder` call the store and refresh app state |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1024: folderSections lists the folders a meeting can move to and offers a new folder |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2615: placeActions lists a folder's open, subfolder, rename, top-level and delete actions |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 2084: sections groups a place's meetings by day, or by week and month inside a folder |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2635: managedFolder adds the rename field, the context menu, reordering and meeting drops to a folder row |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2557: MuesliListSectionHeader draws one section header per date group |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictation-store-tests.swift` | Automated test | Covers folder creation, nesting, reparenting, deletion and meeting moves |
| `muesli-native/tests/muesli-tests/meetings-folder-browser-tests.swift` | Automated test | Checks the merged columns for All meetings, Unfiled and a nested folder, the week and month groups inside a folder and the inline folder name commit and revert |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-folders.md`
- Origin: fork-changed (meetings-list-review)

Related references:
- [meetings-screen.md](meetings-screen.md) - Lists meetings and opens one
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
