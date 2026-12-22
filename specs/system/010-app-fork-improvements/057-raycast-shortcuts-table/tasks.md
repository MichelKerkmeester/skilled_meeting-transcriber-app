---
title: "Tasks: Phase 57: raycast-shortcuts-table"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast shortcuts table tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 57: raycast-shortcuts-table

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`C` is the clone `~/transcriber-recovery/057`. `W` is the work folder `~/transcriber-recovery/057-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `40385e5` into C and seed the cache from the 053 SwiftPM cache (matching `Package.resolved`). Verify: `W/compile-base.log` ends in `compile exit=0`.
- [x] T002 Take the checker baseline on the clean tree. Verify: `W/checkers-base.txt` reads anchors 42, playbook 0, convention 21 and 0.
- [x] T003 Draw the 4A window with headless Chrome. Verify: `W/mock/optA-4.png` exists.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Table, search and conflict logic (`shortcuts-table-layout.swift`).
- [x] T011 Page as search bar, pinned column header, table, Options group, action bar and Command-K (`shortcuts-view.swift`).
- [x] T012 Recorder: held modifiers and Delete to clear (`hotkey-shortcut-recorder.swift`); `closeLabel` on the action bar (`list-components.swift`).
- [x] T013 Tests (`shortcuts-table-tests.swift`) and the suite in `scripts/fork.sh`.
- [x] T014 Render harness: preview value, conflict seed and reset, three new shots, full height 3000.
- [x] T015 Catalog, playbooks, folder READMEs, the app changelog entry; three shifted anchors moved.
- [x] T016 Screenshots: five pictures copied (three new), index and contact sheet updated.
- [x] T017 Rebase onto `d81a564`: two conflicts (picture count, harness environment) resolved keeping both sides.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice with the loop runner from the final tree. Verify: `W/loop/gate1.log` and `W/loop/gate2.log` print `Test run with 2109 tests in 195 suites`; gate 1 failed only in two dictionary suites that pass in `W/loop/gate1-flakes.log`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line.
- [x] T032 Checkers. Verify: anchors 42, playbook 0, convention 21 and 0.
- [x] T033 Redraw on `d81a564`. Verify: the five shots match the copied pictures byte for byte.
- [x] T034 Write `scratch/057.patch`. Verify: `git apply --check` on a clean `d81a564` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Comparisons: `audit.md`.
- Predecessor: `../049-raycast-layout-settings-models/`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-006)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: the base commit and the clone cache
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile; the convention checker reports 21 and 0, as at baseline
- [x] CHK-011 [P0] The changed suites pass in both final gates
- [x] CHK-012 [P1] No packet or task id in a code comment; no em dash on an added line
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate ran twice from the final tree; its only failures are known load flakes that pass on rerun
- [x] CHK-022 [P1] Edge cases: a shortcut that is off never conflicts, Delete with a modifier is not a clear, Delete without a clear action stays ordinary, an empty width gives zero columns, a spelled search with a word is not a chord
- [x] CHK-023 [P1] Pictures reviewed beside the mockup for the default, recording, conflict and search states
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret or real person added; the pictures use the harness fixtures
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbooks, folder READMEs and the app changelog follow the change
- [x] CHK-042 [P2] What does not match yet is listed in the summary and the audit
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder and the loop node record
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-12
<!-- /ANCHOR:summary -->
