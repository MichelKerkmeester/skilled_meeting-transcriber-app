---
title: "Folder browser"
description: "The Meetings page is one Finder-style browser: column 1 lists All meetings, Unfiled and the folders, the chosen place opens as date-grouped meeting rows or a folder's subfolders and meetings, one header row carries the full path, and meeting rows link their people to a hover person card."
trigger_phrases:
  - "folder browser"
  - "merged meetings browser"
  - "timeline folder tile"
  - "path bar menus"
  - "meetings view switch"
  - "person card"
version: 1.0.0.0
---

# Folder browser

## 1. OVERVIEW

The Meetings page is one Finder-style browser that merges the old Date and Folder modes. Column 1 always lists All meetings, Unfiled and the top level of the folder tree. All meetings and Unfiled open as day-grouped meeting rows. A folder opens its subfolders, then its own meetings grouped This week, Last week, Earlier in the month and by month.

The user meets it in three views. Columns is the default while the window is wide enough for two 220 point columns, and List takes over below that. Icons shows folders as the round-four timeline tile, an eight-week preview of the folder's meetings. Meetings are always rows, never tiles. One header row holds back and forward, the full path, the count and recorded time, and the view switch. Each meeting row shows up to three of its people as initials avatars. Hovering one opens a person card with Open in People, Meetings with the person and Rename speaker. Every folder part of the path, the sort chip and the person card open the app's own Menu panel, never a native menu.

---

## 2. HOW IT WORKS

The meeting document route no longer draws a separate date meetings column. Back from a meeting returns to the same folder and selection in the merged browser, and the context rail lists the other meetings in the meeting folder.

`FolderSummaryLogic.summaries` rolls each folder up from the light rows `DictationStore.folderMeetingRows` returns: the rolled-up meeting count, the newest date, the summed length, the distinct people, the subfolder count, the newest three meetings and the date and length of every meeting in the last eight weeks. Unfiled holds the meetings whose folder is nil or gone. `librarySummary` makes the same summary over the whole library for the All meetings preview.

`FolderBrowserLogic` holds the pure rules. `sorted` orders summaries by the five keys, Name, Last meeting, Recorded time, Meetings and People, in both directions, folders first and empty folders last. `entries` builds what one place holds: All meetings and Unfiled pinned above the top-level folders at the root, every meeting at All meetings, and a folder's subfolders and direct meetings, narrowed by the search text. `columns` always starts with the root column and adds one column per level down to the place. `sections` groups meeting rows by day, or by week and month inside a folder. `crumbs` builds the path from Meetings down to the selection and `menuChoices` lists the places at each part's level. `defaultView(width:zoom:)` returns Columns when the content holds two `MuesliBrowserMetrics.column` widths at the zoom, else List. `filtered` keeps the meetings a person took part in by person id. `FolderBrowserHistory` keeps the back and forward stacks. `sortedMeetings`, `listRows`, `visibleItems`, `gridColumns`, `columnWidth` and the grid keyboard rules cover the three views. The selection, the arrows and type-to-select walk `visibleItems`: the outline rows in list view, folded-out subfolders included, and the level's own items in the other views. In icon view the meetings start a new row under the folders, so Up and Down cross between the two sections. `columnWidth` shares the room evenly between the 220 point minimum and the 330 point ceiling, so a short path fills the page.

`MeetingsFolderBrowserMemory` stores the sort, the icon size and a picked view per place under `meetings.folderBrowser.v1`. A place with no picked view follows the width, worked out again on every resize and zoom. A pick or "Use as defaults" in the action panel wins. `migrate` runs once: it drops the stored view choices, keeps the sorts and icon sizes, and removes the retired `meetings_grouping` preference.

The views live in `meetings-folder-browser.swift` and `muesli-person-card.swift`. `FolderTile(summary:width:state:)` draws the timeline tile in three tiers picked from the unzoomed width (small under 64 points, medium 64 to 119, large 120 and up, drawn at 48, 96 and 144). The list view reuses `MuesliTableHeader` and `MuesliTableDisclosure` over Name, Latest, Last meeting, Meetings, Recorded and People. `MuesliBrowserColumns` lays out the columns, sharing the room evenly between 220 and 330 points, and puts each folder's newest meeting under its name. A meeting row is the 44 point `MuesliListRow` with a short folder chip at All meetings and Unfiled, the `MuesliAvatarStack`, the time or weekday and the length. A row in an earlier column keeps the title and the date only. The preview pane shows a meeting's notes with person chips, `FolderSummaryDetail` for a folder, or the library summary for All meetings.

`MuesliPathBar` is the 40 point header: back and forward, the scrolling path whose folder parts open the shared Menu panel anchored under the bar, the meta figure, the icon-size slider in icon view and the view switch. Nothing sits at the foot of the browser but the action hint bar. At All meetings with no search or person filter, `FolderBrowserTodayLine` shows the next event above the day groups with Command-T for its armed action. View keys are Control-Command-1, 2 and 3. Return or Command-Down opens, Command-Up goes to the enclosing place, Command-[ and Command-] go back and forward, the mouse back and forward buttons and trackpad swipe call `folderBrowserBack` and `folderBrowserForward` through the app-level page history router, arrows walk the view, and typing letters selects by title.

`browserParticipants` in the speaker identity store reads each meeting's people through the same identity union the People page uses. `MuesliPersonTrigger` opens the person card after a 500 ms hover, or on Control-Command-P for the selected row's first person, through the Menu panel host. A click opens People on that person. Meetings with the person sets a removable filter chip beside the search field. Rename speaker opens People with that person's inline rename, the same speaker rename path. The sidebar's Meetings row shows the nested, collapsible folder tree under it as well as column 1 holding the tree. A folder click there calls `openFolderBrowser`, the selected folder highlights, folder reorder and meeting drops work in the sidebar, and the mouse back and forward buttons and the trackpad swipe step the same folder history as the header arrows.

---

At compact detail widths below 760 points the browser resolves to one List level beside the 243 point preview: the path header names Meetings then the whole current scope with no leading ellipsis and carries the view switch, the list follows the current location and search query with matching titles drawn through the shared search highlight, rows put the title on the first line with status, folder, time and duration below, and the footer states the count and duration then Move Shift-Command-M while a meeting is selected, Open meeting, Ask Command-J and Actions Command-K. As the bar narrows it drops the duration total first and the count next, keeping the location title as its scope and every command visible. The preview hides before it would squeeze titles. An explicit Columns choice stays available with horizontal navigation.

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/design-review-experimental-tests.swift` | Automated test | line 15: DesignReviewExperimentalTests covers the compact rail view resolution, preview hide order, path scope and footer commands |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 1739: folderMeetingRows returns every live meeting as a light row for the summaries |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1168: browserParticipants reads each meeting's people through the People identity union |
| `muesli-native/sources/muesli-core/storage-models.swift` | Shared | line 1060: FolderMeetingRow holds the date, length and folder a summary reads |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1033: MeetingsFolderLocation names the root, All meetings, a folder and Unfiled |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1103: FolderSummaryLogic rolls the folders up and makes the library summary |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1470: MeetingsFolderBrowserMemory stores sort, icon size and a picked view per place and migrates once |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1617: FolderBrowserHistory keeps the back and forward stacks |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 1685: FolderBrowserLogic builds entries, columns, crumbs, menus and the keyboard order |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 2346: defaultView picks Columns or List from the width and zoom |
| `muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 20: FolderTile draws the round-four timeline tile in three tiers and three states |
| `muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 207: FolderSummaryDetail draws the folder or library preview with its facts and newest meetings |
| `muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 389: MuesliPathBar draws the one header row and opens the Menu panel per folder part |
| `muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 483: FolderBrowserTodayLine draws the Up next line |
| `muesli-native/sources/muesli-native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 774: MuesliBrowserColumns lays out the Miller columns |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-person-card.swift` | View | line 83: MuesliAvatarStack draws up to three faces and the overflow count |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-person-card.swift` | View | line 142: MuesliPersonTrigger opens the person card on hover or key and People on a click |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1319: folderBrowserPage draws the header, search row, views and preview pane |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2106: handleFolderKey routes the browser keys to navigation, views, opening and the person card |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2475: personLinks builds each person's card, People route, filter and rename |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 6917: openFolderBrowser moves the browser and keeps the selected folder in step |
| `muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift` | Handler | line 338: meetingsSection draws one Meetings row with no folder rows under it |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-person-card.swift` | View | line 83: MuesliAvatarStack draws up to three faces, collapsing to the count under width pressure |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meetings-folder-browser-tests.swift` | Automated test | Checks the summaries, the newest bar and month marks, sorting, entries, path menus and nested paths, the visible items per view, Miller columns and their width, history, per-place memory, the default view at two widths and zooms, the migration, the merged columns, date and week groups, the grid keyboard across sections, the avatar overflow, the person filter and the person key |
| `muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Automated test | Draws the browser in all three views, at All meetings, in a nested folder, in a narrow window with the rail and with the person card open |

## 3b. DESIGN REVIEW UPDATE

The browser columns follow role-aware widths: a sole places column takes 268 points, every ancestor column caps at 220 points and the active level takes the remainder beside the 344 point preview or 284 point compact preview. Meeting rows are title-first: the title takes the first line and the folder and match count move to the secondary line, status tags and faces stay visible and faces collapse to a count before the title shortens. At the compact rail the preview drops out, List stays selected and Columns never restores by itself. An empty folder tile shows `0 meetings`, the path menu root reads `Open library root` with counts and the active destination marked, the icon-size control inside a folder view reads `Folder icon size` and the sort chip announces its field and order together. The Up next card shows the full time range, the event title, a labeled Capture mode trigger with checked choices and the Join only explanation naming the active recording. The source lives in `meetings-list-layout.swift`, `meetings-view.swift`, `design-system/organisms/meetings-folder-browser.swift` and `design-system/organisms/muesli-person-card.swift`, proven by `MeetingsAreaDesignTests` and the re-taken board renders `01z-meetings-browser-all`, `01z1-meetings-browser-nested` and `01z2-meetings-browser-rail`.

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
