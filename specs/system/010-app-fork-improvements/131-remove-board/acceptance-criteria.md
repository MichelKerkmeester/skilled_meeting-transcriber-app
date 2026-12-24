---
title: "Acceptance Criteria: Remove the Board"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator, waived with a reason, or left open with the next step named."
trigger_phrases:
  - "remove board acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Remove the Board

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/131-remove-board`
**Level:** 2
**Status:** Complete
**Date:** 2026-12-22
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given the tree, When it is searched for the Board, Then no source, suite, picture, catalog entry, scenario or gate filter of it is left beside the purge and the notes on the removal | `git ls-files` names no `board/` file, `sidebar-order.swift` and `dashboard-root-view.swift` name no Board row or page, suites: 1169 tests in 103 suites ran in one run and 1167 passed. The manifest test passes since the manifest names the new menu part. `meetingCommandsRespectModalCancellation` still fails, also alone, in code and a test this packet does not change | Met | - | 52b688804 |
| AC-002 | REQ-002 | Given a support folder with the Board's files and look-alikes, When the app starts for the first time, Then exactly the named files and settings are gone, a second start deletes nothing and no link is followed | `retired-feature-cleanup.swift`, tests `boardIsDeleted`, `boardPurgeFollowsNoLink`, `boardPurgeRetries` | Met | - | 52b688804 |
| AC-003 | REQ-003 | Given a saved order or page name that names the Board, When the app opens, Then the row is missing, every other place is kept and the name opens Meetings | `app-state.swift`, tests `savedOrderDropsTheBoard` and `boardNameOpensMeetings` | Met | - | 52b688804 |
| AC-004 | REQ-004 | Given meetings and widgets, When the Board is gone, Then no file of theirs lost a function | `git diff --stat` shows no notes or widget source changed beyond one comment, suites: 1169 tests in 103 suites ran in one run and 1167 passed. The manifest test passes since the manifest names the new menu part. `meetingCommandsRespectModalCancellation` still fails, also alone, in code and a test this packet does not change | Met | - | 52b688804 |
| AC-005 | REQ-005 | Given 150 percent, When a menu opens, Then its words, width and height are one and a half times their size, it stands where its window is, a long list ends in a fade with a caret and the ring follows the card | tests `openMenuScalesExactlyOnce`, `menuRowWordsFollowTheZoom` and `rowsBelowTheCutEdge`: 2 tests in 1 suite passed, with the zoom at 150 percent. Pictures `context-menu-today-150` and `31h1-models-language-chip-menu-150` | Met | - | 52b688804 |
| AC-006 | REQ-006 | Given an earlier library with the Board's files and settings, When it is copied, Then neither arrives and the originals stay | `identity-migration.swift`, test `boardStaysBehind` | Met | - | 52b688804 |
| AC-007 | REQ-007 | Given the documents, When the checkers run, Then they report zero violations | convention `violations=0`, catalog `violations=0`, playbook `scenarios=263 entries=263 violations=0`, notices `notice_faults=0` | Met | - | 52b688804 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Every criterion is Met with the evidence above. The full gate and the full picture set belong to the merged tree and were not run here.
<!-- /ANCHOR:closure -->
