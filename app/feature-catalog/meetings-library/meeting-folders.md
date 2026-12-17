---
title: "Meeting folders"
description: "Meeting folders group meetings into a tree of named folders that the sidebar shows."
trigger_phrases:
  - "meeting folders"
  - "new meeting folder"
  - "new subfolder"
  - "move meeting to folder"
version: 1.0.0.0
---

# Meeting folders

## 1. OVERVIEW

Meeting folders group meetings into a tree of named folders that the sidebar shows.

The user meets folders in the "Meetings" section of the sidebar. Each folder row shows its name and its meeting count.

---

## 2. HOW IT WORKS

The sidebar header offers "New Meeting Folder". `createNewFolder` calls `createFolder` with "New Folder", expands the Meetings section and starts a rename field. The context menu on a folder row offers "New Subfolder", "Rename" and "Delete", plus "Move to Top Level" for a nested folder. `createNewSubfolder` passes the parent folder id to the store.

A folder row calls `showMeetingsHome`. The browser then lists the meetings returned by `recentMeetings`, which includes meetings in descendant folders. `meetingCounts` counts each folder together with all folders below it.

"Move to folder…" in the action panel of the Meetings list, or Shift-Command-M on the selected row, opens a page with "Unfiled", every folder path and "New folder…". A choice calls `moveMeeting` and the action bar shows "Moved to" and the folder for three seconds; "New folder…" asks for a name and calls `createFolderAndMoveMeeting`. Deleting a folder moves its meetings to unfiled and reparents its subfolders to the deleted folder's parent or to the top level.

The Meetings page also groups its list by folder. A Group by Date or Folder choice sits in the scope chip and in the View section of the action panel. Date is the default and the choice is remembered between launches as a view preference. Folder mode walks the folders in their tree order, draws one section per folder that holds a meeting, heads each section with the folder's full path and puts the meetings with no folder or an unknown folder id in an Unfiled section last; a folder named Unfiled makes that last header read Unfiled (no folder). Nested folders stay a flat list of full-path headers, empty folders show no section, and the path accessory is hidden inside a meeting's own section. A folder filter from the sidebar stays active with Folder grouping: each subfolder that holds matches gets its own section, with the browsed folder's own meetings first, and the scope chip clears the filter. When the library holds no folder, the Folder choice is disabled and the page reads as Date. Deleting a folder while grouped drops its section and moves its meetings into Unfiled. The Today band stays above the sections, and a search keeps the grouping while the band steps aside.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 5078: createFolder inserts a folder row with an optional parent |
| `muesli-native/sources/muesli-native-app/sidebar-view.swift` | Handler | `createNewFolder` and `createNewSubfolder` create a folder and start its rename field |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `createFolder`, `createSubfolder`, `moveMeeting` and `deleteFolder` call the store and refresh app state |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1470: folderSections lists the folders a meeting can move to and offers a new folder |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 919: MeetingsGrouping names the Date and Folder grouping choices and their labels |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 988: sections builds the day or folder sections and appends Unfiled last |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1113: folderAccessoryHidden hides the folder path inside its own section and the browsed folder |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 390: groupingStored remembers the Group by choice, Date by default |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1061: MuesliListSectionHeader draws one section header per folder or day section |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1315: viewActions offers Group by Date and Folder with the current choice checked |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/dictation-store-tests.swift` | Automated test | Covers folder creation, nesting, reparenting, deletion and meeting moves |
| `muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift` | Automated test | Checks Date pass-through, folder order, Unfiled last, full-path headers, duplicate names, the folder filter, unknown folder ids and the unknown preference fallback |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-folders.md`
- Origin: fork-changed (meetings-list-review)

Related references:
- [meetings-screen.md](meetings-screen.md) - Lists meetings and opens one
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
