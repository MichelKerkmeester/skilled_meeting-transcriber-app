# Decision, round two: a Finder-like folder browser for the Meetings page

Round one was rejected as "needs better designs". This round redraws the folder browser inside the shipped app's own chrome, with real folder icons, after research across meeting apps, file browsers, Finder and its alternatives (`research/round-2.md`). Open `mockups/index.html` for the before and after and the three directions, or a direction's own `index.html` for its six screens. Every screen is also a PNG beside its HTML. All titles, folders and initials are placeholders.

## 1. Shared by all three directions

- Folder mode opens with every folder closed. Folders are the largest things on the page.
- The stats strip leaves Folder mode, and the Today band folds to one line with Command-T to join the next meeting.
- A toolbar view switch with three symbols: icons, list and columns. A sort button beside it names the current key. Sort keys are name, last meeting, recorded time, meeting count and people, ascending or descending. In list view every header sorts too, and both controls change the same setting.
- Folders come before meetings. Unfiled is last and uses a tray glyph.
- Folder icons use the macOS Big Sur silhouette in the Graphite tint, so the page carries no hue on plain items, as `app/design-system/styles/mapping.md` requires.
- The right pane is the existing detail pane. A selected meeting shows its notes. A selected folder shows a summary: last meeting, recorded time, people and the newest three meetings.
- Keys: Return or Command-Down opens, Command-Up goes to the enclosing folder, Command-[ and Command-] go back and forward, and Control-Command-1, 2 and 3 switch views (round one's Q1 still applies).
- The column view is the same in all three: the top level in column one, folders before meetings, a chevron on every folder, the meeting detail as the preview column. It follows the operator's Finder screenshot and the HIG column view guidance.
- The Date and Folder toggle stays where it ships.

## 2. The directions

### A. Finder translation (`mockups/a-finder/`)

Icon view with 72pt Graphite folders, item info under each name, selection as a backdrop and a name pill. Inside a folder, subfolders come first, then meetings drawn as page thumbnails with summary bars, a waveform and their length. Finder's path bar sits at the foot of the window body. A sidebar click navigates the browser to that folder, and every path-bar segment opens a menu of the folders at its level, so any other folder is two clicks away.

- For: the closest match to "mimic a finder or app like qspace". It is the most native on a Mac, uses only patterns Mac users already know (path bar, preview pane, view switch), and needs the least new interaction design.
- Against: the other folders are reachable but not on screen after a sidebar click. They sit behind the path-bar menus, back and the sidebar. The meeting thumbnails are new drawing work.

### B. Library grid, then columns (`mockups/b-library-columns/`)

The landing is a calm grid of folders with labels at the right (Finder's "label position: right"), with the five newest meetings across all folders below it. This is the folders-then-recent shape of Langdock, Adobe Express, Sana and Dovetail. Opening any folder, from the grid or the sidebar, switches to column view, so column one always lists every top-level folder and a sidebar click shows two levels of siblings at once.

- For: answers "I still want to see all other folders" by construction. The landing gives new meetings a home in Folder mode. Recurring series read well as a column of dates.
- Against: two models in one mode. The grid is only a launcher, and the work happens in columns, which some will find abrupt. Long titles truncate in narrow columns. At 860pt only two columns fit and the preview drops.

### C. Open in place (`mockups/c-open-in-place/`)

Folder icons with pages peeking out, so a closed folder says it holds meetings. Space or a click opens a folder as a panel inside the grid, under its row, with subfolders as chips and the meetings as a sortable list capped at about seven rows. The rest of the grid stays above and below. A sidebar click scrolls to the folder and opens it there. Command-Down still drills in for a full page.

- For: nothing ever leaves the screen, which is the most literal answer to the sidebar complaint. It is distinctive and calm, and peeking at a folder costs one key.
- Against: it is not a Finder behaviour, so it fails "mimic a finder". The open panel pushes later rows down, and a large folder still needs the full page. It is the hardest to build well in SwiftUI, because it needs a full-width row inserted into a lazy grid with a pointer to the opened tile, and focus moving between grid and panel.

## 3. Recommendation

Build A.

A is the only direction that is plainly Finder. That is what the operator asked for twice ("more like a finder with grid items", "mimic a finder or app like qspace"), and they sent a Finder column-view screenshot as the reference. The sidebar complaint was that the page became "an empty page" with "no visible way back". A fixes that cause: the page stays a browser with back and forward, a path bar whose every segment lists its siblings, and the same column view B uses, one key away for anyone who wants every folder on screen. B's always-visible folder column comes free through A's column view, so B's main gain does not need its own mode. C is the most original, but it is the least Finder-like and the costliest to build.

Two things carry over from the others into A:

1. From B: when the operator works in column view, a sidebar click opens the columns at that folder, as B's arrival screen shows. Finder remembers the view per folder (round one's Q2).
2. From C: the folder summary in the preview pane lists the newest three meetings, so the contents of a closed folder show without opening it.

## 4. How this updates the round-one build plan

The round-one plan in `../decision.md` section 5 still holds for its structure, files and tests. These are the changes.

| Round-one plan | Round-two change | Why |
| --- | --- | --- |
| Tiles with count, last meeting, recorded time, four avatars and an activity bar | A `FolderGlyph` vector view (Graphite Big Sur silhouette, plus the tray glyph for Unfiled) with the name and one line of item info under it. Selection is a backdrop plus a name pill | Round one read as a web dashboard. Finder shows a name and one info line |
| No meeting tile | A `MeetingThumbnail` view: a page with title and summary bars, a waveform and the length, with the date as item info | Meetings need their own shape in icon view, never a second kind of card |
| Sibling strip under the path bar | Removed. The path bar moves to the foot of the body, as in Finder, and each segment is a `Menu` of its level's folders with counts | HIG path control guidance, and the pills read as a web tab bar |
| Recent strip under the grid | Removed from icon view. The folder summary in the detail pane lists the newest three | Keeps the grid a Finder grid. The same need is served in the pane |
| Path row with back, forward and breadcrumb at the top | A location row with back, forward and the current folder's name and glyph. The breadcrumb lives in the path bar | Finder puts the title at the top and the path at the bottom |
| Detail pane shows meetings only | The detail pane also renders a folder summary for a selected folder | The preview pane pattern from Finder, ForkLift and Path Finder |
| Columns view in step 2 | Unchanged, step 2. In step 2 a sidebar click opens columns at the folder when the folder's remembered view is columns | Carries B's strength into A |
| Tile corner question (round one Q4) | Dropped. There are no tile cards | No cards remain to round |

Files, with the round-one names kept. Each was checked to exist on 2026-12-17.

| Area | Files | Change |
| --- | --- | --- |
| Folder summaries and sort | `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | As round one: a pure `FolderSummary` (rolled-up count, newest date, summed duration, distinct people, subfolder count, newest three meetings) and the five sort keys in both directions, folders first, Unfiled last |
| Browse state | `app/muesli-native/sources/muesli-native-app/app-state.swift` | As round one: the browsed folder, a back and forward stack, view and sort per folder |
| Browser view | new `app/muesli-native/sources/muesli-native-app/meetings-folder-browser.swift` | Icon grid with `FolderGlyph` and `MeetingThumbnail`, list view with sortable headers and disclosure triangles, the foot path bar with segment menus, the location row |
| Meetings page | `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | Folder mode draws the browser. Stats strip hidden in Folder mode. Keys as in section 1. Selection reveal |
| Today band | `app/muesli-native/sources/muesli-native-app/meetings-today-overview.swift` | One-line folded form in Folder mode |
| Sidebar | `app/muesli-native/sources/muesli-native-app/sidebar-view.swift`, `sidebar-order.swift` | A folder click navigates the browser instead of filtering. View keys stay clear of the sidebar's Command-1, 2, 3 |
| Detail pane | the existing meeting detail pane (its file is not confirmed in this design pass) | A folder summary variant |
| Tests | `app/muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift`, `meetings-navigation-tests.swift`, `sidebar-layout-tests.swift`, `screenshot-reference-render-tests.swift` | Summaries, sort order, the navigation stack, the sidebar click, path-bar menus, and render declarations for the six mocked states |
| Docs | `app/assets/screenshots/`, the feature catalog, the manual testing playbook, the pending app changelog | New screenshots and entries, per the packet rule that docs move with the code |

The design-system mapping gains one ledger line: folder glyphs use the Graphite greys, with no hue.

## 5. Open questions for the operator

| # | Question | Default if not answered |
| --- | --- | --- |
| Q1 | View keys: Control-Command-1, 2 and 3, since Command-1, 2 and 3 jump to sidebar rows | Control-Command-1, 2 and 3 |
| Q2 | Remember the view and sort per folder, as Finder does, or one setting for all? | Per folder, with "Use as defaults" in the action panel |
| Q3 | Meetings in icon view: page thumbnails as mocked, or plain waveform icons? | Page thumbnails |
| Q4 | Graphite folders as mocked, or Finder blue folders, which would be the only hue on the page? | Graphite |

## 6. How the mockups were made and checked

`scripts/generate.py` writes one HTML file per screen with the shipped tokens, the bundled Inter faces and the measured chrome. `scripts/render.sh` renders each at 1225 by 800 (narrow 860 by 760) with headless Chrome, which opens no window. Every PNG was opened and inspected, and the defects found were fixed and re-rendered: the meeting length overlapping the waveform, the column view leaving a dead strip, the open panel in C landing after the wrong row, and the path bar showing a folder glyph for a meeting.
