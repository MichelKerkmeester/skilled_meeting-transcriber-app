---
title: "Acceptance Criteria: Finder folder browser"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "folder browser acceptance criteria"
  - "finder folder browser acceptance criteria"
  - "phase 87 acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Finder folder browser

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/087-finder-folder-browser` |
| **Scope** | Round two's Option A layout with round four's tile B |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given Folder mode, When the view switch or Control-Command-1, 2 or 3 is used, Then icons, list and columns draw and the sidebar keys stay on Command-1, 2 and 3 | `viewModes`, render `01h-meetings-grouped-by-folder`, done-check leg 2 | Met | - |
| AC-002 | REQ-002 | Given a folder tile at 48, 96 or 144, When it draws at rest, hover and selected, Then the tier, plate, eight-week Canvas bars, labels and empty and Unfiled variants follow the round-four design | `FolderSummaryTests`, `iconSizesAndTiers`, render `folder-tile`, done-check leg 2 | Met | - |
| AC-003 | REQ-003 | Given a folder tree and its meetings, When the summaries are built, Then count, newest date, summed length, distinct people, newest three and the 56-day `recentMeetings` roll up from subfolders | `FolderSummaryTests`, `FolderMeetingRowsStoreTests`, done-check leg 1 | Met | - |
| AC-004 | REQ-004 | Given the landing, When Folder mode opens, Then no meeting shows on the landing page and Unfiled is last | `rootEntries`, `listRows`, render `01h-meetings-grouped-by-folder` | Met | - |
| AC-005 | REQ-005 | Given the list view, When it draws, Then the header sorts, a Latest column shows the newest meeting and its date, disclosure triangles fold subfolders out and folder rows keep a plain glyph | `listColumns`, `listRows`, renders `01l-meetings-grouped-collapsed` and `01o-folder-browser-columns` | Met | - |
| AC-006 | REQ-006 | Given the five sort keys, When each is chosen in either direction on the chip or a header, Then both orders hold and the two controls share one sort | `sortsAllKeysBothWays`, `headerClicks`, `meetingSorts`, render `01r-folder-browser-sort-menu` | Met | - |
| AC-007 | REQ-007 | Given the foot path bar, When a folder part is clicked, Then the shared Menu panel opens with the folders at that level and the current one checked, and no native menu is added | `pathBarAndMenus`, render `01q-folder-browser-path-menu`, done-check leg 2 | Met | - |
| AC-008 | REQ-008 | Given the browser, When back, forward, enclosing, open, arrows or letters are used, Then the history, enclosing folder, opening and type-to-select behave as specified | `history`, `enclosing`, `TranscriberTileGridTests`, done-check leg 2 | Met | - |
| AC-009 | REQ-009 | Given a sidebar folder click in Folder mode, When it happens, Then that folder opens in the same browser and back returns to the place left behind | `showMeetingsHome`, `openFolderBrowser`, `folderBrowserLocation`, done-check leg 2 | Met | - |
| AC-010 | REQ-010 | Given a selected folder or meeting, When the preview pane draws, Then it shows the folder summary or the meeting's notes, and the Today band is one line without the stats strip | `FolderSummaryDetail`, `FolderBrowserTodayLine`, render `01h-meetings-grouped-by-folder` | Met | - |
| AC-011 | REQ-011 | Given a folder, When its view, sort or icon size changes and Use as defaults is chosen, Then the choices are remembered per folder and the defaults apply to every folder | `perFolderMemory`, render `01p-folder-browser-action-panel` | Met | - |
| AC-012 | REQ-012 | Given the design system, When read, Then Tile grid, Slider, Sort chip and Folder tile are registered with their axes and have README and HTML entries naming the reference | done-check leg 5 | Met | - |
| AC-013 | REQ-013 | Given the docs, When the checkers run, Then catalog, anchors, playbook MUE-278, changelog, README and ARCHITECTURE describe the browser and the checkers keep their baselines | done-check legs 6 and 7 | Met | - |
| AC-014 | REQ-014 | Given the final app tree, When built, gated twice and checked, Then the build prints `ok`, both runs pass at or above 2928 tests, the renders are current and `check_set.py` passes | done-check legs 8 to 10 | Met | See `implementation-summary.md` |
| AC-015 | REQ-001, REQ-004, REQ-007, REQ-008, REQ-010, REQ-011 | Given the installed app, When the operator runs the manual pass and VoiceOver | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-014 are met with the evidence named. AC-015 is the operator's after an install, when nothing is recording.
<!-- /ANCHOR:closure -->
