---
title: "Tasks: Remove the Board"
description: "Task list for the shared menu repair, the removal of the Board and the one-time purge of its data."
trigger_phrases:
  - "remove board tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Remove the Board

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the stopped lane, the inventory and the earlier removal packets, and check each stored name of the Board in its source. Evidence: scope in `spec.md`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Bring the shared menu repair over alone and finish it: row words, panel width, the sign that a list goes on, the ring of a card. Evidence: commit `be12c867`, `action-panel.swift`, `menu-panel.swift`, `item-context-menu.swift`.
- [x] T003 Follow the lines the menu repair moved in the catalog. Evidence: commit `8b294b0c`, checker `violations=0`.
- [x] T004 Delete the page, tasks, notes, editor, masonry, store, their four suites, the sidebar row and the menu modifier only they used. Evidence: commit `52b68880`, `git ls-tree` prints no file under `board/`.
- [x] T005 Delete the stored data once at the first launch and keep it out of the library copy. Evidence: `RetiredFeatureCleanup.removeBoard` and `IdentityMigration.isExcluded`, tests `boardIsDeleted`, `boardPurgeFollowsNoLink`, `boardPurgeRetries` and `boardStaysBehind`.
- [x] T006 Open saved orders and page names without the Board. Evidence: `DashboardTab.restored`, tests `savedOrderDropsTheBoard` and `boardNameOpensMeetings`.
- [x] T007 Correct catalog, playbook, design system pages, provenance registry, gate filters, changelog, README and architecture notes. Evidence: commit `52b68880`.
- [x] T008 Mark packet 102 as withdrawn and keep its history. Evidence: `../102-veil-port-notes-board/spec.md`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the suites of the changed files. Evidence: 1169 tests in 103 suites ran in one run and 1167 passed. The manifest test passes since the manifest names the new menu part. `meetingCommandsRespectModalCancellation` still fails, also alone, in code and a test this packet does not change.
- [x] T010 Run the menu tests at 150 percent. Evidence: 2 tests in 1 suite passed, with the zoom at 150 percent.
- [x] T011 Run the checkers. Evidence: convention `violations=0`, catalog `violations=0`, playbook `scenarios=263 entries=263 violations=0`, notices `notice_faults=0`.
- [x] T012 Draw the sidebar and one menu at 100 and 150 percent and look at them. Evidence: seven pictures drawn and looked at: `sidebar`, `context-menu`, `context-menu-today` and `31h-models-language-chip-menu` at 100 percent, `01y1-browser-columns-root-150`, `context-menu-today-150` and `31h1-models-language-chip-menu-150` at 150 percent. Six were taken over, `context-menu` came out equal.
- [x] T013 Run strict validation of this packet. Evidence: `RESULT: PASSED`.
- [O] T014 Open the installed version once and look at the sidebar and the Meetings page. The lane never drives the installed app.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- The full gate and the full picture set run once on the merged tree, not here.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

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
- [x] CHK-102 [P0] Approach defined in `plan.md`
- [x] CHK-103 [P1] Users of every shared part checked before a part was removed
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] `convention_check.py app` reports `violations=0`
- [x] CHK-111 [P0] `check_catalog_anchors.py` reports `violations=0`
- [x] CHK-112 [P0] `check_playbook_scenarios.py` reports `violations=0`
- [x] CHK-113 [P1] Comments explain the durable why and name no packet, task or finding id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] The suites of the changed files pass, beside one test outside this packet that `implementation-summary.md` names
- [x] CHK-121 [P0] The purge tests use made-up files in a scratch folder only
- [x] CHK-122 [P1] Strict packet validation prints `RESULT: PASSED`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-130 [P0] The changelog says that the notes and tasks are deleted for good, without a question or a backup
- [x] CHK-131 [P1] Counts, keys and scenario ids are true after the removal
- [x] CHK-132 [P1] No real names, titles or addresses in tracked files or renders, fixtures only
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-140 [P0] The purge accepts exact names and regular files only and follows no link
- [x] CHK-141 [P0] Its log names files and never their content
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs and trial pictures live outside the tracked tree
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 10/10 |
| P1 Items | 6 | 6/6 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-22
<!-- /ANCHOR:summary -->
