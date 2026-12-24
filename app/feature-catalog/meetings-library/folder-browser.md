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

The user meets it in three views. Columns is the default on a page of 760 unzoomed points or more, and one list level takes over below that. Icons shows folders as the round-four timeline tile, an eight-week preview of the folder's meetings. A row holds as many tiles as fit the list, at every width and zoom. Meetings are always rows, never tiles. One header row holds back and forward, the full path, the count and recorded time, and the view switch. Each meeting row shows up to three of its people as initials avatars. Hovering one opens a person card with Open in People, Meetings with the person and Rename speaker. One click on a part of the path opens that place. The caret beside a part, the sort chip and the person card open the app's own Menu panel, never a native menu.

---

## 2. HOW IT WORKS

The meeting document route no longer draws a separate date meetings column. Back from a meeting returns to the same folder and selection in the merged browser, and the context rail lists the other meetings in the meeting folder.

`FolderSummaryLogic.summaries` rolls each folder up from the light rows `DictationStore.folderMeetingRows` returns: the rolled-up meeting count, the newest date, the summed length, the distinct people, the subfolder count, the newest three meetings and the date and length of every meeting in the last eight weeks. Unfiled holds the meetings whose folder is nil or gone. `librarySummary` makes the same summary over the whole library for the All meetings preview.

`FolderBrowserLogic` holds the pure rules. `sorted` orders summaries by the five keys, Name, Last meeting, Recorded time, Meetings and People, in both directions, folders first and empty folders last. `entries` builds what one place holds: All meetings and Unfiled pinned above the top-level folders at the root, every meeting at All meetings, and a folder's subfolders and direct meetings, narrowed by the search text. `columns` always starts with the root column and adds one column per level down to the place. `sections` groups meeting rows by day, or by week and month inside a folder. `crumbs` builds the path from Meetings down to the selection, `FolderBrowserCrumb.destination(isLast:)` says where a click on a part goes, and `menuChoices` lists the places at each part's level. `defaultView(width:zoom:)` returns Columns when the content holds two `TranscriberBrowserMetrics.column` widths at the zoom, else List. `filtered` keeps the meetings a person took part in by person id. `FolderBrowserHistory` keeps the back and forward stacks. `sortedMeetings`, `listRows`, `visibleItems`, `gridColumns`, `columnWidth` and the grid keyboard rules cover the three views. The selection, the arrows and type-to-select walk `visibleItems`: the outline rows in list view, folded-out subfolders included, and the level's own items in the other views. In icon view the meetings start a new row under the folders, so Up and Down cross between the two sections. `columnWidth` shares the room evenly between the 220 point minimum and the 330 point ceiling, so a short path fills the page.

`MeetingsFolderBrowserMemory` stores the sort, the icon size and a picked view per place under `meetings.folderBrowser.v1`. A place with no picked view follows the width, worked out again on every resize and zoom. A pick or "Use as defaults" in the action panel wins. `migrate` runs once: it drops the stored view choices, keeps the sorts and icon sizes, and removes the retired `meetings_grouping` preference.

The views live in `meetings-folder-browser.swift` and `person-card.swift`. `FolderTile(summary:width:state:)` draws the timeline tile in three tiers picked from the unzoomed width (small under 64 points, medium 64 to 119, large 120 and up, drawn at 48, 96 and 144). The list view reuses `TranscriberTableHeader` and `TranscriberTableDisclosure` over Name, Latest, Last meeting, Meetings, Recorded and People. `TranscriberBrowserColumns` lays out the columns, with the widths of `MeetingsPaneWidths.resolve(pane:)`, and puts each folder's newest meeting under its name. From 1012 points the preview takes 344 points and grows to 520 on a large window, and the folder column takes 268. From 904 to 1011 points they are 284 and 220, and from 760 to 903 they are 243 and 200, so the list has 320 points or more and is never the smallest pane. The meeting rows of all three views stop at 1240 points and are centred in the pane left for them, so a very wide window keeps the title, time and length of a row together. A level without meetings names its cause in the middle of the free width, and the preview steps aside. The meeting list gets its room first, and the folder column stays in sight. A meeting row is the 44 point `TranscriberListRow` with a short folder chip at All meetings and Unfiled, the `TranscriberAvatarStack`, the time or weekday and the length. A row in an earlier column keeps the title and the date only. The preview pane shows a meeting's notes with person chips, `FolderSummaryDetail` for a folder, or the library summary for All meetings.

`TranscriberPathBar` is the 40 point header: back and forward, the path, the meta figure, the icon-size slider in icon view and the view switch. Every part before the last one is a link: Meetings opens the library root, All meetings the full list, and Unfiled and each folder their own page, at the top level. Each click draws the list afresh from the top, also when its place is already open. The click ends the search and the person filter, and it leaves People or an activity feed when the meeting was opened from there, while the date range and the source stay. A pick from a part's menu does the same. The last part opens a selected folder that is not open yet and is plain text otherwise. The caret after a part lists the places inside it, as a secondary click on the part does, and it keeps its room so pointing never moves the path. A path too long for the row folds its middle into an ellipsis that lists the hidden parts. The narrow page draws the same path bar. While the path holds the keyboard, `FolderBrowserLogic.pathKeeps` leaves it Return, Space and the arrows. The action bar is the row above it, and nothing sits at the foot of the browser. At All meetings with no search or person filter, the Today band stands above the browser in every view, also at the Meetings root, a folder with a meeting of today shows a band of its own meetings, and `FolderBrowserTodayLine` takes its place while the band is folded. View keys are Control-Command-1, 2 and 3. Return or Command-Down opens, Command-Up goes to the enclosing place, Command-[ and Command-] go back and forward, the mouse back and forward buttons and the trackpad swipe take the same step through the app-level page history router, deleted meetings and folders are left out of that history, arrows walk the view, and typing letters selects by title.

`browserParticipants` in the speaker identity store reads each meeting's people through the same identity union the People page uses. `TranscriberPersonTrigger` opens the person card after a 500 ms hover, or on Control-Command-P for the selected row's first person, through the Menu panel host. A click opens People on that person. Meetings with the person sets a removable filter chip beside the search field. Rename speaker opens People with that person's inline rename, the same speaker rename path. The sidebar's Meetings row shows the nested, collapsible folder tree under it as well as column 1 holding the tree. A folder click there calls `openFolderBrowser`, the selected folder highlights, folder reorder and meeting drops work in the sidebar, and the mouse back and forward buttons and the trackpad swipe step the same folder history as the header arrows.

---

At compact detail widths below 760 points the browser resolves to one List level beside the 243 point preview: the path header names Meetings then the whole current scope with no leading ellipsis and carries the view switch, the list follows the current location and search query with matching titles drawn through the shared search highlight, rows are those of the wide page, and the header bar states the count and duration then Move Shift-Command-M while a meeting is selected, Open meeting, Ask Command-J and Actions Command-K. As the bar narrows it drops the duration total first and the count next, keeping the location title as its scope. When the commands still do not fit it gives up Ask first and then Move, which stay in the Actions panel. The narrow page is the wide one without the action row, so it answers the keyboard like the wide browser: the up and down arrows walk its rows, Return opens the highlighted one, and the Actions panel lists that meeting's actions and runs them with the arrows and Return. A new folder is named in its own row of the list. With Icons or Columns picked, the bar, the keys, type-to-select and the preview are the wide browser's, and Icons scrolls to the highlight. The preview hides before it would squeeze titles. An explicit Columns choice stays picked and keeps the folder column beside the list. At the library root the list shows All meetings, Unfiled and the top-level folders with the first one selected, so the arrows walk them and Return and Open open the selected one, and in a folder the subfolders stand above the meetings.

A page list that the window cuts rests on whole rows under a fade and More below, and keeps the system's scroll bar. The last part of a path keeps at least its first three letters and the dots, and its glyph leaves before its name does. A tight row gives up its faces, then its folder word whole. A folder chip that left a row is still spoken by VoiceOver.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/tests/transcriber-tests/design-review-experimental-tests.swift` | Automated test | line 16: DesignReviewExperimentalTests covers the compact rail view resolution, preview hide order, path scope and action bar commands |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 1783: folderMeetingRows returns every live meeting as a light row for the summaries |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1218: browserParticipants reads each meeting's people through the People identity union |
| `native/sources/transcriber-core/storage-models.swift` | Shared | line 1230: FolderMeetingRow holds the date, length and folder a summary reads |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 1319: MeetingsFolderLocation names the root, All meetings, a folder and Unfiled |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 1404: FolderSummaryLogic rolls the folders up and makes the library summary |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 1809: MeetingsFolderBrowserMemory stores sort, icon size and a picked view per place and migrates once |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 1991: FolderBrowserHistory keeps the back and forward stacks |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 2059: FolderBrowserLogic builds entries, columns, crumbs, menus and the keyboard order |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 2993: defaultView picks Columns or List from the width and zoom |
| `native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 20: FolderTile draws the round-four timeline tile in three tiers and three states |
| `native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 212: FolderSummaryDetail draws the folder or library preview with its facts and newest meetings |
| `native/sources/native-app/design-system/organisms/path-bar.swift` | View | line 294: TranscriberPathBar draws the one header row with a link per part and a Menu panel per caret |
| `native/sources/native-app/meetings-today-line.swift` | View | line 21: FolderBrowserTodayLine draws the Up next line |
| `native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` | View | line 641: TranscriberBrowserColumns lays out the Miller columns |
| `native/sources/native-app/design-system/organisms/person-card.swift` | View | line 86: TranscriberAvatarStack draws up to three faces and the overflow count |
| `native/sources/native-app/design-system/organisms/person-card.swift` | View | line 394: TranscriberPersonTrigger opens the person card on hover or key and People on a click |
| `native/sources/native-app/meetings-view.swift` | Handler | line 1672: folderBrowserPage draws the header, search row, views and preview pane |
| `native/sources/native-app/meetings-view.swift` | Handler | line 2731: handleFolderKey routes the browser keys to navigation, views, opening and the person card |
| `native/sources/native-app/meetings-view.swift` | Handler | line 3137: personLinks builds each person's card, People route, filter and rename |
| `native/sources/native-app/controller.swift` | Handler | line 7330: openFolderBrowser moves the browser and keeps the selected folder in step |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | line 816: meetingsSection draws one Meetings row with no folder rows under it |
| `native/sources/native-app/design-system/organisms/person-card.swift` | View | line 86: TranscriberAvatarStack draws up to three faces, collapsing to the count under width pressure |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meetings-folder-browser-tests.swift` | Automated test | Checks the summaries, the newest bar and month marks, sorting, entries, path menus and nested paths, the visible items per view, Miller columns and their width, history, per-place memory, the default view at two widths and zooms, the migration, the merged columns, date and week groups, the grid keyboard across sections, the avatar overflow, the person filter and the person key |
| `native/tests/transcriber-tests/path-bar-navigation-tests.swift` | Automated test | Clicks the parts of the path on the Meetings list, in a nested folder, on a narrow window and on an opened meeting, also from People, an activity feed, a search and a person filter, and reads where the app is afterwards |
| `native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Automated test | Draws the browser in all three views, at All meetings, in a nested folder, in a narrow window with the rail and with the person card open |

## 3b. DESIGN REVIEW UPDATE

The browser columns follow role-aware widths: a sole places column takes 268 points, every ancestor column caps at 220 points and the active level takes the remainder beside the 344, 284 or 243 point preview. Meeting rows are title-first: the title takes the first line and the folder and match count move to the secondary line, status tags and faces stay visible and faces collapse to a count before the title shortens. At the compact rail the preview drops out, List stays selected and Columns never restores by itself. An empty folder tile shows `0 meetings`, the path menu root reads `Open library root` with counts and the active destination marked, the icon-size control inside a folder view reads `Folder icon size` and the sort chip announces its field and order together. The Up next line, which replaces the folded Today band, holds the full time range, the event title, a labeled Capture mode trigger with checked choices and the join action on one row. The join action's help names the active recording when joining will not transcribe, and a line too narrow for one row says it in words. The source lives in `meetings-list-layout.swift`, `meetings-view.swift`, `design-system/organisms/meetings-folder-browser.swift` and `design-system/organisms/person-card.swift`, proven by `MeetingsAreaDesignTests` and the re-taken board renders `01z-meetings-browser-all`, `01z1-meetings-browser-nested` and `01z2-meetings-browser-rail`.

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
