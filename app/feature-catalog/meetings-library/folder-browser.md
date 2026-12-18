---
title: "Folder browser"
description: "Folder mode of the Meetings page draws a Finder-style browser: timed folder tiles or a sortable list or columns, a preview pane, a foot path bar whose folder parts open menus of the folders at each level, back and forward, and a sidebar folder click that opens that folder in the same browser."
trigger_phrases:
  - "folder browser"
  - "folder mode"
  - "timeline folder tile"
  - "path bar menus"
  - "meetings view switch"
version: 1.0.0.0
---

# Folder browser

## 1. OVERVIEW

Folder mode of the Meetings page is a Finder-style browser instead of a flat list of folder sections. The operator switches the Date and Folder control beside the search field, or uses Group by Folder in the action panel, and the page draws the folders as tiles, as a sortable list or as Miller columns, with the preview pane on the right and a foot path bar.

The user meets it in three ways. The icon view shows each folder as the round-four timeline tile, an eight-week preview of the folder's meetings, with the name and meeting count under it. The list view shows folders and meetings as rows with a sortable header and a Latest column. The column view shows one column per folder level with the browsed folder's contents closing the row. Every folder part of the path bar and the sort chip open the app's own Menu panel, never a native menu.

---

## 2. HOW IT WORKS

`FolderSummaryLogic.summaries` rolls each folder up from the light rows `DictationStore.folderMeetingRows` returns: the rolled-up meeting count, the newest date, the summed length, the distinct people from `meetingParticipantNames`, the subfolder count, the newest three meetings and the date and length of every meeting in the last eight weeks (`recentMeetings`, 56 days). Unfiled holds the meetings whose folder is nil or gone and always ends the grid. A folder with no meetings of its own takes its newest meetings and timeline bars from its subfolders.

`FolderBrowserLogic` holds the pure rules. `sorted` orders summaries by the five keys, Name, Last meeting, Recorded time, Meetings and People, in both directions, folders first and empty folders last. `entries` builds what one place holds: subfolders, Unfiled at the root, and the direct meetings narrowed by the search text. `crumbs` builds the path bar and `menuChoices` lists the folders at each part's level, the navigation root for the Meetings part and the child folders for a folder part. `columns` builds the Miller columns from the top level down to the browsed folder. `FolderBrowserHistory` keeps the back and forward stacks. `sortedMeetings`, `listRows`, `visibleItems`, `gridColumns`, `columnWidth` and the grid keyboard rules cover the three views. The selection, the arrows and type-to-select walk `visibleItems`: the outline rows in list view, folded-out subfolders included, and the level's own items in the other views. In icon view the meetings start a new row under the folders, so Up and Down cross between the two sections. `MeetingsFolderBrowserMemory` stores the view, sort and icon size per place in the user defaults under `meetings.folderBrowser.v1`, falling back to the defaults and resetting them with "Use as defaults" in the action panel.

The views live in `meetings-folder-browser.swift` over the shared `MuesliTileGrid`, `MuesliSlider` with its `MuesliSliderTrack`, `MuesliSortChip`, `MuesliSegmentedSwitch` and `MuesliPathBar`. `FolderTile(summary:width:state:)` draws the timeline tile in three tiers picked from the unzoomed width (small under 64 points, medium 64 to 119, large 120 and up, drawn at 48, 96 and 144) with a `Canvas` for the eight-week bars, hover and selected states, an unfilled dashed plate and the word Empty for an empty folder, and a filled dashed plate for Unfiled. Inside a folder, meetings draw as `MeetingThumbnail` pages. The list view reuses `MuesliTableHeader` and `MuesliTableDisclosure` with the columns Name, Latest, Last meeting, Meetings, Recorded and People. Latest names the newest meeting and its date and does not sort. Folded-out subfolders step in by one disclosure width per level. Folder and column rows keep the plain folder glyph. Column view puts the Latest line under each folder's name, shares the width between 220 and 330 points per column and scrolls to the newest column. The preview pane is the existing detail pane, with `FolderSummaryDetail` for a folder: the large tile, the facts and the newest three meetings.

The location row holds back and forward, the current place and its meta figure. The path bar is the shared `MuesliPathBar` and carries the browsed path and the selected item, with every folder in between when the list outline selects a subfolder. A folder part with folders below it opens the shared Menu panel anchored under it. The Today band folds to one 34 point line with Command-T for join next and Option-Command-T for the Date mode band, and hides inside a folder with nothing today. The stats strip leaves Folder mode. View keys are Control-Command-1, 2 and 3, because Command-1, 2 and 3 jump to sidebar rows. Return or Command-Down opens, Command-Up goes to the enclosing folder, Command-[ and Command-] go back and forward, arrows walk the grid, list or column and scroll the chosen item into view, and typing letters selects by title. While the icon-size slider holds the keyboard the arrows step it. The icon-size slider at the right of the path bar has no key.

A sidebar folder click calls `showMeetingsHome`, which moves the browser to that folder through `FolderBrowserHistory`. `openFolderBrowser`, `folderBrowserBack` and `folderBrowserForward` keep the sidebar's selected folder and the browser place in step. Unfiled is a place without a folder id, so the Meetings row in the sidebar does not claim the selection while the browser sits there.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 1739: folderMeetingRows returns every live meeting as a light row for the summaries |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 1778: meetingParticipantNames groups the non-suppressed display names by meeting |
| `muesli-native/sources/muesli-core/storage-models.swift` | Shared | line 995: FolderMeetingRow holds the date, length and folder a summary reads |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1131: MeetingsFolderLocation names the library root, a folder and Unfiled |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1172: FolderSummary holds the rolled-up count, newest date, duration, people, newest three and recent timeline |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1199: FolderSummaryLogic.summaries rolls the folders up and appends Unfiled last |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1364: FolderSortKey names the five sort keys and their two directions |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1546: MeetingsFolderBrowserMemory stores view, sort and icon size per folder with Use as defaults |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1658: FolderBrowserHistory keeps the back and forward stacks |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1726: FolderBrowserLogic sorts, builds entries, path crumbs, menus, columns and the grid keyboard |
| `muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | View | line 20: FolderTile draws the round-four timeline tile in three tiers and three states |
| `muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | View | line 252: FolderSummaryDetail draws the folder preview pane with its facts and newest meetings |
| `muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | View | line 459: FolderBrowserPathBar draws the foot path bar and opens the Menu panel per folder part |
| `muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | View | line 498: FolderBrowserTodayLine draws the folded one-line Today band |
| `muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | View | line 582: FolderBrowserListRowView draws one list row across the sortable columns |
| `muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | View | line 774: FolderBrowserColumnView draws the Miller columns |
| `muesli-native/sources/muesli-native-app/muesli-tile-grid.swift` | Shared | line 18: MuesliTileGridLayout moves the grid selection in two dimensions and types to select |
| `muesli-native/sources/muesli-native-app/muesli-tile-grid.swift` | Shared | line 161: MuesliTileGrid lays out media, label and meta cells with hover and selected states |
| `muesli-native/sources/muesli-native-app/muesli-slider.swift` | Shared | line 14: MuesliSlider snaps a thumb to a small ordered list of steps with keyboard and VoiceOver |
| `muesli-native/sources/muesli-native-app/muesli-sort-chip.swift` | Shared | line 12: MuesliSortChip names the sort key and opens the Menu panel anchored under itself |
| `muesli-native/sources/muesli-native-app/muesli-path-bar.swift` | Shared | line 78: MuesliPathBar draws the path parts with chevrons and opens the Menu panel from each part that has one |
| `muesli-native/sources/muesli-native-app/muesli-stepped-slider.swift` | Shared | line 131: MuesliSliderTrack draws the track, marks and thumb both sliders share |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2043: folderBrowserPage draws Folder mode over the search row, Today line, location row, views, preview pane and path bar |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2855: handleFolderKey routes the browser keys to navigation, views, opening and type-to-select |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 7126: openFolderBrowser moves the browser and keeps the sidebar's selected folder in step |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 7115: showMeetingsHome records the place left behind for Back |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | line 211: folderBrowserHistory holds the browser's place and history |
| `muesli-native/sources/muesli-native-app/sidebar-view.swift` | Handler | line 454: the Meetings sidebar row leaves the selection to Unfiled while the browser sits there |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meetings-folder-browser-tests.swift` | Automated test | Checks the summaries, roll-up, eight-week window, newest bar and month marks, sorting both ways, entries, path bar menus and nested paths, the visible items per view, Miller columns and their width, history, per-folder memory, the grid keyboard across sections and the light store rows |
| `muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Automated test | Draws the folder browser screens and the tile specimen from invented folders and meetings |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/folder-browser.md`
- Origin: fork-changed (meetings-list-review)

Related references:
- [meeting-folders.md](meeting-folders.md) - Groups meetings into nested folders
- [meetings-screen.md](meetings-screen.md) - Lists meetings and opens one
- [meetings-list-keyboard.md](meetings-list-keyboard.md) - Keyboard list, action bar and action panel
