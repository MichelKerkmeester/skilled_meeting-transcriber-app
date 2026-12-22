---
title: "Checklist: finder-folder-browser"
description: "The working checklist for the Finder-style folder browser: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "folder browser checklist"
  - "finder folder browser checklist"
  - "phase 87 checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: finder-folder-browser

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots land locally on branch `q087` with the Spec trailer, never pushed and never installed.

## Folder browser

- [x] CHK-001 Folder mode draws the Finder-style browser with icons, list and columns. Control-Command-1, 2 and 3 switch views. Met: `FolderBrowserTests`, `viewModes`, done-check leg 2.
- [x] CHK-002 Icon view draws `FolderTile(summary:width:state:)` in three tiers 48, 96 and 144 with an eight-week Canvas timeline, hover, selected, empty and Unfiled states and no tag colours. Met: `FolderSummaryTests`, `iconSizesAndTiers`, `labels`, render `folder-tile`, `01h-meetings-grouped-by-folder`.
- [x] CHK-003 `FolderSummary` rolls up count, newest date, summed length, distinct people, newest three and `recentMeetings` over 56 days from subfolders. Met: `FolderSummaryTests`, store `folderMeetingRows` and `meetingParticipantNames`, done-check leg 1.
- [x] CHK-004 No meeting spills onto the landing page. Unfiled stays last. Met: `rootEntries`, render `01h-meetings-grouped-by-folder`.
- [x] CHK-005 The list view has a sortable header, a Latest column and disclosure triangles. List and column rows keep a plain folder glyph. Met: `listColumns`, `listRows`, renders `01l-meetings-grouped-collapsed`, `01o-folder-browser-columns`.
- [x] CHK-006 Five sort keys both ways, shared by the sort chip and the headers. Met: `sortsAllKeysBothWays`, `headerClicks`, `meetingSorts`, renders `01r-folder-browser-sort-menu`.
- [x] CHK-007 The path bar parts open the shared Menu panel with the folders at each level, never a native menu. Met: `pathBarAndMenus`, render `01q-folder-browser-path-menu`, done-check leg 2.
- [x] CHK-008 Back and forward, enclosing, open, arrows and type-to-select. Met: `history`, `enclosing`, `TranscriberTileGridTests`, `handleFolderKey`, done-check leg 2.
- [x] CHK-009 A sidebar folder click opens that folder in the same browser. Unfiled does not claim the Meetings row. Met: `showMeetingsHome`, `openFolderBrowser`, `folderBrowserLocation`, done-check leg 2.
- [x] CHK-010 The preview pane shows the folder summary or the meeting's notes. The Today band folds to one line and the stats strip leaves Folder mode. Met: `FolderSummaryDetail`, `FolderBrowserTodayLine`, render `01h-meetings-grouped-by-folder`.
- [x] CHK-011 The icon-size slider has no key. View, sort and icon size are remembered per folder with Use as defaults. Met: `perFolderMemory`, render `01p-folder-browser-action-panel`.
- [x] CHK-012 The design system registers Tile grid, Slider, Sort chip and Folder tile in `components.json` with their axes, with README entries under the five headings and HTML entries naming the references. Met: done-check leg 5.

## Build and docs

- [x] CHK-013 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 8 and 9.
- [x] CHK-014 Catalog, playbook, changelog, architecture and README aligned, checkers at baseline. Met: done-check legs 6 and 7.
- [x] CHK-015 Renders re-taken and `check_set.py` passes. Met: done-check leg 10.
- [ ] CHK-016 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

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
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `.contextMenu`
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
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
