---
title: "Tasks: Phase 87: finder-folder-browser"
description: "The task list for the Finder-style folder browser, each done line naming its evidence."
trigger_phrases:
  - "folder browser tasks"
  - "finder folder browser tasks"
  - "phase 87 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 87: finder-folder-browser

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and reading

- [x] T001 q107s passed its gates: 3041 tests in 270 suites twice, per `~/transcriber-recovery/builds/q107s-summary.md`. The clone starts from its head `bc920348`
- [x] T002 Packet design docs read in full: `decision.md`, round two to four decisions and research, the architecture analysis, the mockup generators
- [x] T003 Checker baseline at `bc920348`: catalog 277 entries, 1037 anchors and the one known agent-terminal finding, playbook 277 and 0, convention 0, README images PASS
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Data and pure logic

- [x] T004 `FolderMeetingRow` in `storage-models.swift`. `folderMeetingRows` and `meetingParticipantNames` in `dictation-store.swift`
- [x] T005 `FolderSummaryLogic`, `FolderBrowserLogic`, `MeetingsFolderBrowserMemory`, `FolderBrowserHistory`, `MeetingsFolderLocation` and the sort and view enums in `meetings-list-layout.swift`
- [x] T006 `AppState` browser history and light rows. Controller `openFolderBrowser`, `folderBrowserBack`, `folderBrowserForward`, history in `showMeetingsHome`, cleanup in `deleteFolder`. Sidebar row selection at Unfiled
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Components and views

- [x] T007 `TranscriberTileGrid`, `TranscriberTileGridCell` and `TranscriberTileGridLayout` in `tile-grid.swift`. `TranscriberSlider` in `slider.swift`. `TranscriberSortChip` in `sort-chip.swift`
- [x] T008 `TranscriberSegmentedSwitch` gains an icon-only segment through `accessibilityTitle`. The key monitor gains `onTypeSelect`
- [x] T009 `FolderTile`, `FolderTileLabel`, `FolderTileMeta`, `MeetingThumbnail`, `FolderSummaryDetail`, `FolderBrowserLocationRow`, `FolderBrowserCrumbLabel`, `FolderBrowserPathBar`, `FolderBrowserTodayLine`, `FolderBrowserListRowView`, `FolderBrowserColumnRow` and `FolderBrowserColumnView` in `meetings-folder-browser.swift`
- [x] T010 `MeetingsView` branches to `folderBrowserPage` when grouped by Folder: search row tools, Today line, location row, three views, preview pane, path bar, action panel, action bar and keys. Panel and bar wiring. Alerts
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Design system and docs

- [x] T011 `components.json`: Tile grid, Slider, Sort chip and Folder tile entries and the Segmented switch note
- [x] T012 README Folder browser section and the Tile grid, Slider, Sort chip and Folder tile entries under the five headings. HTML Folder Browser entry with specimens. `mapping.md` ledger rows
- [x] T013 Catalog entry `meetings-library/folder-browser.md`, `meeting-folders.md` updated, root catalog sections and fork table. Playbook MUE-278 and root table. Changelog, README and ARCHITECTURE
- [x] T014 Anchors re-anchored after the line shifts and the checkers at baseline
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Tests, renders and verification

- [x] T015 `meetings-folder-browser-tests.swift` with `FolderSummaryTests`, `FolderBrowserTests`, `TranscriberTileGridTests` and `FolderMeetingRowsStoreTests` in `TEST_FILTERS`
- [x] T016 Renders: the folder browser screens and tile specimen added, the folder shots re-taken, the full set drawn in one run at the code commit and `check_set.py` passed
- [x] T017 Build prints its `ok` line on the final app tree. Evidence: `scratch/build.log`
- [x] T018 Two gate runs pass at or above 2928 tests. Evidence: `scratch/gate1.log` and `scratch/gate2.log`
- [x] T019 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T020 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T020 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` Option A with round four tile B
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A and tile B approved in `decision.md`
- [x] CHK-103 [P1] q107s gate results read and the checker baseline captured at `bc920348`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed code, no raw color or hard-coded size
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `.contextMenu`: the path bar and sort chip open the shared Menu panel
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `FolderSummaryTests`, `FolderBrowserTests`, `TranscriberTileGridTests` and `FolderMeetingRowsStoreTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The mockup names were swapped for placeholders and the renders use invented fixtures
- [x] CHK-131 [P0] No third-party reference image in `research/references/`. The folder was deleted from the clone
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, ARCHITECTURE.md, README and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline, one known finding as at the base
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 9 | 9/9 |
| P1 Items | 8 | 7/8 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
