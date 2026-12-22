---
title: "Implementation Plan: Phase 87: finder-folder-browser"
description: "How the Finder-style folder browser is built: light store rows, pure summaries and browser logic, the tile, preview, path bar and view components, the shared tile grid, slider and sort chip, the Meetings page integration, design-system registration, docs and renders."
trigger_phrases:
  - "folder browser plan"
  - "finder folder browser plan"
  - "phase 87 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 87: finder-folder-browser

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run by `~/transcriber-recovery/q061-work/bin/gate.sh` |
| **Clone** | `~/transcriber-recovery/land/q087/src`, branch `q087` from `bc920348` |

### Overview

The store gains two light reads: every live meeting's date, length and folder as `FolderMeetingRow`, and the participant display names grouped by meeting. `FolderSummaryLogic` rolls the rows up into one `FolderSummary` per folder plus Unfiled, with the eight-week `recentMeetings`. `FolderBrowserLogic` holds the pure rules: sorting, entries for one place, path crumbs and their menus, Miller columns, history and the grid keyboard. `meetings-folder-browser.swift` draws the tile, the meeting thumbnail, the folder summary pane, the location row, the path bar, the Today line, the list rows and the columns. The shared `TranscriberTileGrid`, `TranscriberSlider` and `TranscriberSortChip` live in their own files and are registered in the design system. `MeetingsView` branches to `folderBrowserPage` when the grouping is Folder. The sidebar and controller keep the browser's place and the sidebar's selected folder in step.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] q107s passed its gates at `bc920348`, per `~/transcriber-recovery/builds/q107s-summary.md`: 3041 tests in 270 suites twice
- [x] Option A of `decision.md` and round four's tile B approved
- [x] The packet design docs (`decision.md`, round two to four decisions and research, the mockups) read before writing code
- [x] The operator's dropdown and component-reference rules and the c107 architecture analysis read

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests, the new suites running
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

```text
DictationStore.folderMeetingRows / meetingParticipantNames   (light rows)
   -> AppState.folderBrowserMeetings / meetingPeopleByMeeting (syncAppState)
        -> FolderSummaryLogic.summaries -> [FolderSummary]     (pure roll-up, 56-day window)
             -> FolderBrowserLogic.entries / sorted / columns / crumbs / menuChoices
                  -> MeetingsView.folderBrowserPage
                       search row (+ view switch, sort chip)
                       FolderBrowserTodayLine
                       FolderBrowserLocationRow (back, forward)
                       icon view: TranscriberTileGrid + FolderTile / MeetingThumbnail
                       list view: TranscriberTableHeader + FolderBrowserListRowView
                       column view: FolderBrowserColumnView
                       preview: FolderSummaryDetail | MeetingsDetailPane
                       FolderBrowserPathBar (TranscriberMenuTrigger per folder part, TranscriberSlider)
             -> MeetingsFolderBrowserMemory (per-folder view, sort, icon size)
        -> FolderBrowserHistory + MeetingsFolderLocation (MeetingsView / controller / sidebar)
```

The tiered design-system components are `TranscriberTileGrid` (Tier 2 model plus Root), `TranscriberSlider`, `TranscriberSortChip` and `FolderTile` (Tier 1).
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Store reads: `FolderMeetingRow`, `folderMeetingRows`, `meetingParticipantNames`.
2. Pure logic in `meetings-list-layout.swift`: summaries, sort, entries, path crumbs and menus, columns, history, memory, grid keyboard and labels.
3. Shared components: `TranscriberTileGrid`, `TranscriberSlider`, `TranscriberSortChip`, icon-only segmented switch, type-select on the key monitor.
4. Views in `meetings-folder-browser.swift`: tile, thumbnail, folder pane, location row, path bar, Today line, list row, column row and column view.
5. Meetings page integration: `folderBrowserPage`, folder tools in the search row, panel, bar, keys, alerts. Controller and sidebar place sync.
6. Tests, gate filters, renders, design system, catalog, playbook, changelog and README.
7. Build, two gates, done-check, commits.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `FolderSummaryTests`: the roll-up through subfolders, a folder with no own meetings, the eight-week window and subfolder bars, orphaned meetings in Unfiled and distinct people.
- `FolderBrowserTests`: all five sort keys both ways, header clicks, list columns, root and folder entries with search, meeting sorting, path crumbs and menu choices, Miller columns, history, enclosing, per-folder memory and Use as defaults, view modes and keys, icon sizes and tile tiers, labels, list rows with expansion, search misses.
- `TranscriberTileGridTests`: two-dimensional arrow movement with clamping, type-to-select and wrapping, grid column count.
- `FolderMeetingRowsStoreTests`: the light store rows newest first and the participant names per meeting.
- The render suite adds the browser screens, re-takes the changed folder screens and adds the tile and browser part galleries.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

q107s head `bc920348` (the component manifest and token export). `TranscriberMenuTrigger` and the anchored presenter come from the existing Menu panel and guided-form work. The shared `TranscriberTableHeader`, `TranscriberTableDisclosure` and `TranscriberTableSortChip` come from the editable-table work.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed. Drop the branch `q087`, or revert its commits, to return to `bc920348`. No data migration runs. The only new local state is the view preference under `meetings.folderBrowser.v1` in the user defaults.
<!-- /ANCHOR:rollback -->
