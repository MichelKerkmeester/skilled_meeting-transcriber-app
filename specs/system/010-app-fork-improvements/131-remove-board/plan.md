---
title: "Implementation Plan: Remove the Board"
description: "Repair the shared menus first, then delete the Board, purge its data once and correct every document that named it."
trigger_phrases:
  - "remove board plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Remove the Board

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 5 with SwiftUI and Observation on macOS 14.2 |
| **Framework** | SwiftUI design system, AppKit panel host |
| **Storage** | One JSON file and three preferences to delete |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview

The menu repair of the stopped lane comes over alone, without the parts only the Board used. Then the Board folder goes and the compiler names what still reads it. A pass of its own in `RetiredFeatureCleanup` deletes the stored data.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Lane `w125b`, the inventory and the earlier removal packets read.
- [x] Every stored name of the Board checked in its own source.

### Definition of Done
- [x] The suites of the changed files pass, beside one test outside this packet that `implementation-summary.md` names.
- [x] Checkers report zero violations.
- [x] Sidebar and one menu drawn at 100 and 150 percent and looked at.
- [x] This packet passes strict validation.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One pure rule for the names, one guarded pass that uses it, one shared check for the library copy.

### Key Components
- **RetiredFeatureCleanup.isBoardFile**: the exact names, with the numbered copies from 2 up.
- **RetiredFeatureCleanup.removeBoard**: settings first, then regular files with `unlink`, then the record `retiredBoardCleanup.v1`.
- **IdentityMigration.isExcluded**: what never travels from an earlier library, read at all three places of the copy.
- **DashboardTab.restored**: names of removed pages open Meetings.
- **TranscriberActionPanelMoreBelow**: the fade and caret of a list that goes on.

### Data Flow
`TranscriberController.start()` runs the pass with the support folder of the config store. Without a failure it writes its record and never looks again.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| Board page and sidebar row | Tasks and notes | delete | `savedOrderDropsTheBoard`, `boardNameOpensMeetings` |
| Support folder and preferences | Hold the Board's data | delete once | `boardIsDeleted`, `boardPurgeFollowsNoLink`, `boardPurgeRetries` |
| Library copy | Copies every entry not excluded | exclude | `boardStaysBehind` |
| Menus of every page | Scaled in parts | repair | `openMenuScalesExactlyOnce`, `menuRowWordsFollowTheZoom`, `rowsBelowTheCutEdge` |

Required inventories:
- Same-class producers: every writer of `board.json` and of a `board.` preference on any branch.
- Consumers: every switch over `DashboardTab` and every caller of the menu parts.
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns setup, implementation, verification and closure evidence.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Purge, links, retry, library copy, saved orders | `RetiredFeatureCleanupTests`, `IdentityMigrationTests`, `SidebarSectionTests` |
| Unit | Menu size and row words at 150 percent | `TranscriberZoomGlobalTests` with `TRANSCRIBER_ZOOM_GLOBAL_TESTS=1` |
| Visual | Sidebar and menus at 100 and 150 percent | `ScreenshotReferenceRenderTests` |
| Full gate and full picture set | Merged tree only | Not run in this packet |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Shared heavy build slot | External | Queued when busy | Build, suites and pictures wait |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A suite of meetings, widgets or the sidebar fails for a reason of this packet.
- **Procedure**: Revert the removal commit on branch `no-board`. The menu repair stands alone and can stay. Data the first launch deleted does not come back.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Menu repair ──► Removal ──► Verification ──► Closure
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | None | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Closure |
<!-- /ANCHOR:phase-deps -->
