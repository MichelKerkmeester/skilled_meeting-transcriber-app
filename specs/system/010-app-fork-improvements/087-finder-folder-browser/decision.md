---
title: "Decision: a Finder-like folder browser for the Meetings page"
description: "The approved design of Folder mode: round two's Option A layout with round four's timeline tile B, the rounds two to four decisions and the operator's approved defaults."
trigger_phrases:
  - "folder browser decision"
  - "finder folder tile decision"
  - "timeline folder tile"
importance_tier: "normal"
contextType: "planning"
---
# Decision: a Finder-like folder browser for the Meetings page

The operator picks one of three proposals. The mockups are in `mockups/`. Open `mockups/index.html` for the comparison, or a proposal's `index.html` for its five screens. Every screen also exists as a PNG beside its page. The research behind them is `research/research.md`.

## Current state: rounds two to four

This file records round one. Three later rounds refined it, and the latest wins where they differ.

- **Round two** (`round-2/decision.md`) recommended its direction A: a Finder translation with Graphite Big Sur folders in icon view, the preview pane, a foot path bar and a column view. The operator answered: "i like it but the folders can be more custom styled with some sort of preview".
- **Round three** (`round-3/decision.md`) keeps that layout and changes only the folder. It compares three styles that preview the newest meetings and recommends **A, pages peek out**: the round-two Graphite folder with the newest three meetings rising out of it as paper pages. At the small icon size the pages carry bars, at the default medium size the front page is a date leaf (month over day), and at the large size it carries the newest title and date, with a waveform strip of recent lengths on the front flap. Empty folders show "Empty" and one-meeting folders a single page. List and column rows keep the plain 18 point folder and gain a Latest column. The operator answered: "Lets go for more minimal dark folders that dont literally need to look like folders", and then "nah sorry give more design proposals", so none of round three's styles stands.
- **Round four** (`round-4/decision.md`) keeps the round-two layout and round three's size tiers, and replaces the folder with a flat dark tile. It proposes six: A outline and count, B timeline, C hairline rows, D monogram, E dot and age, F two layers. It recommends **B, timeline**: a `backgroundRaised` plate with a hairline edge whose lower half is a faint eight-week timeline, one thin bar per meeting at its date with its length as height, the newest bar in Mist. Medium adds the newest date, large the newest length and the month marks. Empty is an unfilled dashed plate, Unfiled a filled dashed plate. List and column rows get an 18 point mini plate with the tile's mark beside the Latest column.

### How round four changes the build plan

Round four replaces round three's folder drawing and keeps everything else in the table below. These rows change:

| Area | Files | Round-four change |
| --- | --- | --- |
| Folder drawing | new `app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | `FolderTile(summary:width:state:)` replaces round three's `FolderPreviewIcon`. One `RoundedRectangle` plate (`cornerSmall`, `cornerMedium` or `cornerLarge` by tier) filled `backgroundRaised`, `backgroundHover` or `surfaceSelected` and stroked white at `opacitySubtle`, `surfaceBorder` or `borderStrong` for rest, hover and selected. A `Canvas` draws the timeline in white at `opacityMedium` with the newest bar in `accent`. Labels use `metadata()` |
| Folder summaries | `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | `FolderSummary` gains `recentMeetings`, the date and length of every meeting in the last 56 days, rolled up from subfolders. It replaces round three's lengths of the newest twelve |
| List and column rows | `meetings-folder-browser.swift` | An 18 point mini plate with five timeline bars replaces the plain folder glyph in rows. The sidebar keeps its folder glyph, which packet 095 owns |
| Palette | none | Round three's two paper greys are dropped. The timeline tile uses only existing roles, so `mapping.md` and `MuesliModeStyleTests` do not change |
| Tests | `app/muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift`, `screenshot-reference-render-tests.swift` | The 56-day window and the subfolder roll-up, plus round three's tier boundaries and render declarations for the round-four landing and specimen |

### How round three changes the build plan

Section 5 below holds round one's plan, and `round-2/decision.md` section 4 its round-two changes. Round three changes these rows on top of both.

| Area | Files | Round-three change |
| --- | --- | --- |
| Folder summaries | `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | `FolderSummary` already carries the newest three meetings. It gains their durations and the lengths of the newest twelve for the waveform strip. For a folder with no meetings of its own the newest three come from its subfolders |
| Folder drawing | new `app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | Round two's `FolderGlyph` stays for the sidebar, the path bar, list rows and menus. A new `FolderPreviewIcon(summary:width:)` draws icon view: the folder back, up to three pages and the front flap, with the tier picked from the unzoomed width (under 64, 64 to 119, 120 and up) so text never drops below 11 points. Pages carry bars at small, the date leaf at medium, title and date at large. Empty and single-meeting states and the Unfiled tray are its own cases |
| Icon size | `app/muesli-native/sources/muesli-native-app/app-state.swift`, `meetings-folder-browser.swift` | An icon size per folder beside the view and sort it already remembers, set by a slider at the right of the path bar. No key: Command-Plus and Command-Minus zoom the window and Command-J is Ask. Widths go through `rem` like every other length |
| List and column views | `meetings-folder-browser.swift` | List view gains a Latest column (newest title and date). The column view's preview column draws the selected folder with `FolderPreviewIcon` at the large size |
| Preview pane | the existing detail pane | The folder summary draws the selected folder large with `FolderPreviewIcon` above its facts |
| Palette | `app/design-system/styles/mapping.md`, the palette and theme files | Two paper greys for the pages (`#F1EFEC` front, `#D6D3CF` behind) and the dark page ink become palette values with roles, and the mapping gains a ledger line: folder pages are achromatic paper, no hue. The mapping and `MuesliModeStyleTests` change in the same commit |
| Tests | `app/muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift`, `screenshot-reference-render-tests.swift` | Tier selection at the three boundaries and under window zoom, the empty, one, many and subfolders-only cases, and render declarations for the five round-three screens |
| Docs | `app/assets/screenshots/`, the feature catalog, the manual testing playbook, the pending app changelog | As before, plus the icon size slider |

Packet 095 (Phosphor icons) picks the UI icons. `FolderPreviewIcon` draws no UI icon, so the two packets do not touch the same glyphs.

## 1. What every proposal shares

- Folder mode opens with every folder closed. No folder spills its meetings onto the landing page.
- A view switch with three views: icons, list and columns. Each proposal only changes which view Folder mode opens on.
- A sort control with the five keys the operator named: name, last meeting (date), recorded time (duration), meeting count and people, ascending or descending. In list view every column header sorts too, and a second click flips the direction. The header and the menu change the same setting.
- Subfolders sort before meetings, like Finder's "Keep folders on top".
- A path bar with back and forward, Command-Up for the parent folder, Return or Command-Down to open.
- Unfiled stays last, as 065 decided.
- The Today band folds to one line in Folder mode. The dictation stats leave the top of the page.
- View keys: the operator asked for Command-1, 2 and 3. Those keys already jump to sidebar rows (`SidebarShortcuts` in `sidebar-order.swift`), so the mockups show Control-Command-1, 2 and 3. See open question Q1.

## 2. The options

### A. Folder grid (Finder icon view)

Folders are closed tiles with the count, the last meeting, the recorded time, up to four people and a small activity bar. Opening a tile drills in. Inside a folder, subfolder tiles come first, then a compact meeting list with sortable headers. A sidebar folder click navigates the browser to that folder, and a sibling strip under the path bar lists every folder at the same level with its count. A Recent strip under the grid keeps the three newest meetings in reach.

- For: matches the request almost word for word ("collapsed by default", "grid items not list", "like a finder"). Carries the most metadata per folder. The sibling strip and back button answer the sidebar-click complaint. The Recent strip keeps new meetings visible in Folder mode.
- Against: the most new UI to build. Tiles cost height, so about eight folders fit above the fold at 1280 by 800, which suits this library but gets tight past 30 folders. A folder with no direct meetings, such as Dailies, needs a rule for what to show under its subfolders (the mockup shows the newest from its subfolders, marked as such).

### B. Columns (Finder column view)

Miller columns. The first column is always the top level, each next column one level deeper, and the last column is the existing meeting preview. On landing, with nothing open, the empty area becomes a library summary holding the stats and Today. A sidebar click opens the columns at that folder, so its siblings stay visible in the first column.

- For: siblings and parents are always on screen, which answers "I still want to be able to see all other folders" by construction. Closest to the Finder screenshot the operator sent. Gives Today and the stats a natural home.
- Against: little metadata per folder, only the name and count. Long meeting titles truncate in a 250pt column. Weakest in a narrow window, where only two columns fit and the preview drops off. Not a grid.

### C. Outline list (Finder list view)

One list with disclosure triangles. Every folder row starts closed and carries four sortable metadata columns. A sidebar click expands and selects the folder in the full outline and scrolls it into view. Command-Down focuses a folder, which re-roots the list there with a path bar.

- For: the smallest change from the 065 build, since it is the same list made collapsed, sortable and legible. The best density and the best narrow-window behaviour. Column-header sorting is native to it.
- Against: it is still a list, which the operator rejected in plain words. Expanding a large folder pushes the rest down, so the mockup caps an open folder at a few rows with a "more" line.

## 3. Recommendation

Build A, and make B's column view the Control-Command-3 view in a second step.

The reason: A is the only proposal that answers all four of the operator's statements at once. It is collapsed by default, it is a grid, it behaves like Finder's icon view with a path bar and back button, and the sibling strip plus back keeps every other folder one click away after a sidebar click. B answers the sidebar complaint even better but drops the grid and most of the metadata, so it works best as the alternative view for operators who want the Finder column habit. C is the cheapest but repeats the list the operator called useless.

Within A, the list view (Control-Command-2) is C's outline in its plain form, so building A gives icons and list in the first step, and the second step adds columns.

## 4. Open questions for the operator

| # | Question | Default if not answered |
| --- | --- | --- |
| Q1 | View keys: Command-1, 2, 3 jump to sidebar rows today. Keep Control-Command-1, 2, 3 for the views, or move the sidebar keys? | Control-Command-1, 2, 3 for the views. The sidebar keys stay |
| Q2 | Should Folder mode remember a view and sort per folder, as Finder does, or one setting for all folders? | Per folder, with "Use as default" in the action panel |
| Q3 | A folder with no meetings of its own (Dailies): show the newest meetings from its subfolders under the tiles, or show nothing? | Show the newest from its subfolders, marked with their folder chip, with a toggle |
| Q4 | Tile corner: 8pt (`cornerMedium`, as mocked) or 16pt (`cornerLarge`, the card token)? | 8pt |
| Q5 | Is Folder mode still a toggle beside Date mode, or does the Meetings page become the folder browser with Date as one of its sorts? | Keep the Date and Folder toggle. The browser replaces only the Folder mode drawing |

## 5. Rough build plan for A

This plan is a sketch. It gets refined once the operator picks.

Step 1: icons and list views, path bar, sidebar navigation

| Area | Files | Change |
| --- | --- | --- |
| Folder summaries | `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | A pure `FolderSummary` per folder: rolled-up count, newest meeting date, summed duration, distinct people, subfolder count, activity buckets. Sort functions for the five keys and both directions, folders first |
| Browse state | `app/muesli-native/sources/muesli-native-app/app-state.swift` | The browsed folder id (today's `selectedFolderID`), a back and forward stack, the view and sort per folder |
| Browser view | new `app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | The tile grid, the folder list with sortable headers, the path bar, the sibling strip and the Recent strip |
| Meetings page | `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | Folder mode draws the browser instead of `folderSections`. Keys: Return and Command-Down open, Command-Up parent, Command-[ and Command-] back and forward, the view keys from Q1. Selection reveal for a meeting opened from search or Today |
| Today band | `app/muesli-native/sources/muesli-native-app/meetings-today-overview.swift`, `meetings-list-layout.swift` (`todayBandScope`) | A folded one-line form in Folder mode, hidden inside a folder with nothing today |
| Sidebar | `app/muesli-native/sources/muesli-native-app/sidebar-view.swift` | A folder click navigates the browser instead of filtering. The sidebar keeps its tree and counts |
| Action panel | `meetings-view.swift`, `meetings-list-layout.swift` (action sections) | View section: Icons, List, Columns, Sort by, direction, Folders first, Use as default |
| Tests | `app/muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift`, `meetings-navigation-tests.swift`, `sidebar-layout-tests.swift`, `screenshot-reference-render-tests.swift` | Summaries, sort order, navigation stack, sidebar click, reveal, render declarations for the new screens |
| Docs | `app/assets/screenshots/`, `feature-catalog/`, `manual-testing-playbook/`, the pending app changelog | New screenshots and entries, per the packet rule that docs and changelogs move with the code |

Step 2: columns view

| Area | Files | Change |
| --- | --- | --- |
| Column browser | `meetings-folder-browser.swift` | A column view over the same summaries and sort, with the meeting preview as the last column, and the library summary when nothing is open |
| Narrow window | `meetings-view.swift` | Two columns below about 800pt, the preview opens full width |
| Tests and docs | as in step 1 | Column navigation keys, screenshots |

Not in scope: folder storage, the move flow, the filing hook, search, Date mode and the meeting detail page. No schema change and no new dependency are expected.

## 6. Verification for the build packet

- The existing gate and test suites pass, with new tests for summaries, sorting, the navigation stack and the sidebar click.
- Rendered screenshots of the five mocked states compared against the mockups.
- Manual checks in the installed app: landing with all folders closed, drill in and out by mouse and keys, sidebar click then back, sibling strip, sort by each key both ways, narrow window, selection reveal from search.

## Operator decision

Approved on 2026-12-17 through the review artifact: round four tile "B: timeline (Recommended)", on round two's layout. Defaults taken: an eight-week timeline window, no tag colours, the newest date shown at medium size. Round two's four questions take their defaults: Control-Command-1, 2 and 3 view keys, view and sort remembered per folder. The meetings-in-icon-view and folder-colour questions are superseded by the tile.
