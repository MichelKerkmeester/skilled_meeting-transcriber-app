---
title: "Feature Specification: Phase 87: finder-folder-browser"
description: "Folder mode of the Meetings page becomes a Finder-style browser: three views (timeline folder tiles, a sortable list with a Latest column and Miller columns), a preview pane, a foot path bar whose folder parts open the shared Menu panel, back and forward, a folded Today line, an icon-size slider and per-folder view memory, with the Tile grid, Slider, Sort chip and Folder tile in the design system."
trigger_phrases:
  - "finder folder browser"
  - "folder browser"
  - "folder mode"
  - "timeline folder tile"
  - "path bar menus"
  - "phase 87"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 87: finder-folder-browser

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request, Option A approved, round-four tile B chosen |
| **Status** | Built on branch `q087` in the clone `~/muesli-recovery/land/q087/src` and refined on branch `r087` in `~/muesli-recovery/land/r087/src`, not pushed and not installed |
| **Created** | 2026-12-17 |
| **Branch** | `q087`, started from the q107s head `bc920348`, then `r087` from the q087 head `7cdc8ff2` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md` (round four tile B on round two's Option A layout), `round-2/`, `round-3/`, `round-4/`, `research/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator called the Group by Folder view of the Meetings page "basically useless" and asked for something "collapsed by default", "more like a finder with grid items", that keeps "all other folders and meetings" in reach after a sidebar click. Round two's Option A was approved: a Finder translation with a view switch, a preview pane, a foot path bar and a column view. Round four replaced the folder drawing with the timeline tile B: "Lets go for more minimal dark folders that dont literally need to look like folders", approved as "is approved do make sure we properly update and use design system".

### Problem Statement

Folder mode drew one flat section per folder: a sidebar folder click filtered the page to that folder with no path, no siblings and no way back, folders spilled their meetings onto the page, every folder was a list header rather than something to open, and a folder with more than a few meetings pushed the rest of the library off screen. There was no icon view, no column view, no preview of what a folder holds and no way to reach a sibling folder in one click.

### Purpose

Make Folder mode a Finder-style browser. Folders are closed timeline tiles with an eight-week preview of what they hold, or rows in a sortable list or columns, with a preview pane on the right, a foot path bar whose every folder part opens the folders at its level in the app's own Menu panel, back and forward, and a sidebar folder click that opens that folder in the same browser. View, sort and icon size are remembered per folder with Use as defaults.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show bc920348:app/muesli-native/sources/muesli-native-app/meetings-view.swift | grep -c 'folderBrowserPage'
$ git show bc920348:app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift | grep -c 'struct FolderSummary'
```

Both are 0 at the base: Folder mode drew folder sections of meeting rows and had no folder summary, no tile, no path bar and no second view. REQ-001 to REQ-004 are met when Folder mode draws the browser, its three views and the timeline tiles, and no meeting spills onto the landing page.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Folder mode of the Meetings page draws the Finder-style browser. Date mode and the meeting detail page are unchanged.
- Three views: icons, list and columns, switched from the toolbar segmented control or with Control-Command-1, 2 and 3. Command-1, 2 and 3 stay on the sidebar rows.
- `FolderSummary` rolled up from subfolders: count, newest date, summed length, distinct people, subfolder count, newest three meetings, and `recentMeetings` for the last 56 days.
- `FolderTile(summary:width:state:)`: the round-four timeline tile B with a `Canvas` for the eight-week bars, three tiers 48, 96 and 144 picked from the unzoomed width, hover and selected states, Empty as an unfilled dashed plate and Unfiled as a filled dashed plate.
- Meeting thumbnails inside a folder, and the folder summary variant of the existing 330 point preview pane.
- List view with the shared sortable header, a Latest column, disclosure triangles that fold subfolders out, and plain folder glyphs. Column view with one column per level from the top down to the browsed folder, plain folder glyphs and a Latest column on the folder rows.
- Five sort keys (Name, Last meeting, Recorded time, Meetings, People) in both directions, folders first and Unfiled last. The toolbar sort chip and the list headers change the same sort.
- A foot path bar whose folder parts open the shared Menu panel anchored under them with the folders at that level, never a native menu. Back and forward, Command-Up, Command-[ and Command-], Return and Command-Down, type-to-select.
- A sidebar folder click opens that folder in the same browser through the shared history.
- The Today band folds to one line in Folder mode and the stats strip leaves. The icon-size slider sits at the right of the path bar in icon view with no key.
- View, sort and icon size remembered per folder with Use as defaults in the action panel.
- Shared design-system components: `MuesliTileGrid` (Tier 2, model plus Root with media, label and meta slots), `MuesliSlider` (Tier 1) over the `MuesliSliderTrack` it shares with `MuesliSteppedSlider`, `MuesliSortChip` (Tier 1), `MuesliPathBar` (Tier 2) and `FolderTile` (Tier 1), with the Segmented switch entry written, registered in `components.json`, with README entries under the five headings and a Folder Browser entry in the HTML catalogue.
- Docs: feature catalog entry and anchors, playbook scenario MUE-278, changelog, README and ARCHITECTURE. Renders re-taken and new browser renders and a tile specimen.
- Swift Testing coverage registered in `TEST_FILTERS`.

### Out of Scope

- Folder storage, the move flow, the filing hook, search results and Date mode.
- Tag colours per folder (default: none), a per-folder tag field or a new palette value.
- Replacing native menus the app does not touch. The app-wide Menu panel pass belongs to 094 Step B.
- Changing the sidebar's own folder glyph (packet 095 owns it).
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-core/storage-models.swift` | New `FolderMeetingRow` light row |
| `app/muesli-native/sources/muesli-core/dictation-store.swift` | New `folderMeetingRows(origin:)` and `meetingParticipantNames()` reads |
| `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | New `MeetingsFolderLocation`, `FolderMeetingSpan`, `FolderLatestMeeting`, `FolderSummary`, `FolderSummaryLogic`, `FolderSortKey`, `FolderSort`, `FolderBrowserViewMode`, `FolderIconSize`, `FolderTileTier`, `MuesliTileState`, `FolderBrowserSettings`, `FolderBrowserStore`, `MeetingsFolderBrowserMemory`, `FolderBrowserItem`, `FolderBrowserEntries`, `FolderBrowserColumn`, `FolderBrowserCrumb`, `FolderBrowserMenuChoice`, `FolderBrowserHistory`, `FolderListColumn`, `FolderBrowserLogic` and the render-state environment key |
| `app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | New: `FolderTile`, `FolderTileLabel`, `FolderTileMeta`, `MeetingThumbnail`, `FolderSummaryDetail`, `FolderBrowserLocationRow`, `FolderBrowserPathBar`, `FolderBrowserTodayLine`, `FolderBrowserListRowView`, `FolderBrowserColumnRow`, `FolderBrowserColumnView` |
| `app/muesli-native/sources/muesli-native-app/muesli-tile-grid.swift` | New shared Tier 2 `MuesliTileGrid`, `MuesliTileGridCell`, `MuesliTileGridLayout` |
| `app/muesli-native/sources/muesli-native-app/muesli-slider.swift` | New shared Tier 1 `MuesliSlider` over the shared track |
| `app/muesli-native/sources/muesli-native-app/muesli-stepped-slider.swift` | The track part `MuesliSliderTrack` lifted out of `MuesliSteppedSlider`, so both sliders draw one track |
| `app/muesli-native/sources/muesli-native-app/muesli-path-bar.swift` | New shared Tier 2 `MuesliPathBar` with `MuesliPathBarItem`, `MuesliPathBarLink` and `MuesliPathBarSeparator` |
| `app/muesli-native/sources/muesli-native-app/muesli-sort-chip.swift` | New shared Tier 1 `MuesliSortChip` |
| `app/muesli-native/sources/muesli-native-app/muesli-segmented-switch.swift` | Optional `accessibilityTitle` for icon-only segments |
| `app/muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Optional `onTypeSelect` on the key monitor |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | Folder mode branch, folder tools in the search row, `folderBrowserPage` and its views, panel, bar and key handling |
| `app/muesli-native/sources/muesli-native-app/app-state.swift` | `folderBrowserHistory`, `folderBrowserMeetings`, `meetingPeopleByMeeting`, `folderBrowserLocation` |
| `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Browser loads in `syncAppState`, history in `showMeetingsHome`, new `openFolderBrowser`, `folderBrowserBack`, `folderBrowserForward`, folder cleanup in `deleteFolder` |
| `app/muesli-native/sources/muesli-native-app/sidebar-view.swift` | The Meetings row leaves the selection to Unfiled while the browser sits there |
| `app/muesli-native/tests/muesli-tests/meetings-folder-browser-tests.swift` | New suites `FolderSummaryTests`, `FolderBrowserTests`, `MuesliTileGridTests`, `FolderMeetingRowsStoreTests` |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Folder browser fixture seed, re-taken folder shots, new browser shots and component galleries |
| `scripts/fork.sh` | Four suites in `TEST_FILTERS` |
| `app/design-system/` | `components.json` entries, README Folder browser section and four entries, HTML Folder Browser entry and specimens, mapping ledger rows |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `README.md` | Docs aligned with the folder browser |
| `app/assets/screenshots/` | The new and changed renders |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | Folder mode draws a Finder-style browser with a three-way view switch: icons, list and columns. Control-Command-1, 2 and 3 switch views. Command-1, 2 and 3 still jump to sidebar rows |
| REQ-002 | Icon view draws each folder as the timeline tile `FolderTile(summary:width:state:)` in three tiers 48, 96 and 144 picked from the unzoomed width, with hover, selected, empty and Unfiled states and no tag colours |
| REQ-003 | `FolderSummary` rolls up count, newest date, summed length, distinct people, newest three meetings and `recentMeetings` (the last 56 days) from subfolders |
| REQ-004 | Folder mode opens with every folder closed and no meeting on the landing page. Unfiled is last |
| REQ-005 | List view has a sortable header, a Latest column and disclosure triangles that fold subfolders out. List and column rows keep a plain folder glyph |
| REQ-006 | Five sort keys, Name, Last meeting, Recorded time, Meetings and People, in both directions. The toolbar sort chip and the list headers share one sort |
| REQ-007 | The foot path bar lists the browsed path and the selected item. Every folder part opens the shared Menu panel anchored under it with the folders at that level, never a native menu |
| REQ-008 | Back and forward, Command-Up, Command-[ and Command-], Return and Command-Down, arrows in the grid, list and column and type-to-select |
| REQ-009 | A sidebar folder click opens that folder in the same browser and back returns to the place left behind |
| REQ-010 | The preview pane shows the folder summary for a selected folder and the meeting's notes for a selected meeting. The Today band folds to one line and the stats strip leaves Folder mode |
| REQ-011 | The icon-size slider sits at the right of the path bar in icon view with no key. View, sort and icon size are remembered per folder with Use as defaults in the action panel |
| REQ-012 | The design system registers every new or changed component in `components.json` with its tier and enum axes, with a README entry under the five headings and an HTML catalogue entry naming the reference used |
| REQ-013 | Feature catalog, anchors, playbook MUE-278, the pending changelog, README and ARCHITECTURE describe the folder browser. The checkers keep their baselines |
| REQ-014 | The build prints `ok`, two gate runs pass at or above 2928 tests with the new suites, the renders are re-taken and `check_set.py` passes, and `scripts/done-check.sh` fails only on manual and VoiceOver rows |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- The operator switches to Folder and sees a Finder-like browser they can navigate by mouse and keys, with the timeline tiles and the folder preview.
- Every folder is reachable in two clicks through the sidebar and the path bar menus, with no native menu anywhere.
- `scripts/done-check.sh` fails only on the manual and VoiceOver rows.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| Rolling up all meetings in Swift could be slow on a large library | The store returns light rows without notes or transcript, and the summaries are computed once per render from that list |
| The summary's people need participant names that `MeetingRecord` lacks | One light store read groups the non-suppressed display names by meeting |
| The browser's place and the sidebar's selected folder could drift, especially for Unfiled | `MeetingsFolderLocation` and `FolderBrowserHistory` keep both in step, and the Meetings row steps aside at Unfiled |
| A native menu could slip into the path bar or the sort control | Both open the shared Menu panel through the anchored presenter, and `done-check.sh` greps the new files for native menu types |
| Existing catalog anchors shift when lines move in the shared files | The reanchor pass updates them and the checker returns to its one known finding |
| The renders depend on new fixture folders | The browser fixture seed is removed again by `Fixture.reset()` |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The approved design is round two's Option A layout (`round-2/decision.md`) with round four's tile B (`round-4/decision.md`): the timeline tile replaces the folder drawing. Every other part of the layout stays. The operator's defaults apply: an eight-week timeline window, no tag colours, the newest date at medium, Control-Command-1, 2 and 3 view keys, per-folder memory with Use as defaults, and an icon-size slider with no key. The tile geometry, labels and states follow `round-4/scripts/generate.py`. The path bar, location row, Today line, list and columns follow `round-2/scripts/generate.py`. The components follow the tiered hybrid in `107-component-library-reference/research/architecture-analysis.md`.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

1. Timeline window is eight weeks (56 days). Default, pending operator.
2. No tag colours per folder. Default, pending operator.
3. The newest date shows at medium, bars only at small, and date, length and month marks at large. Default, pending operator.
4. View keys are Control-Command-1, 2 and 3. Command-1, 2 and 3 stay on sidebar rows. Default, pending operator.
5. View, sort and icon size are remembered per folder, with Use as defaults making the current folder's choices the default for every folder and clearing the overrides. Default, pending operator.
6. The icon-size slider has no keyboard shortcut. Default, pending operator.
7. List and column rows keep a plain folder glyph (SF Symbol `folder`, `tray` for Unfiled) and gain a Latest column, as the brief states. The round-four table row that proposed a mini plate is superseded by the brief. Default, pending operator.
8. In list view, expanding a folder folds out its subfolders only. Its meetings appear when the folder is opened. Default, pending operator.
9. Folder mode ignores the Date filter in the stats strip, since the strip leaves Folder mode. Default, pending operator.
10. The summary is computed from the meetings the origin filter admits. Default, pending operator.
<!-- /ANCHOR:questions -->
