---
title: "Tasks: Phase 43: raycast-layout-pilot"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout pilot tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 43: raycast-layout-pilot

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

`C` is the clone `~/transcriber-recovery/043`. `W` is the work folder `~/transcriber-recovery/043-work` with its scripts, briefs, worker logs, gate logs and renders.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the nested repo at `250fa18` into C, apply `041.patch` and commit it locally as the base `7c71154`; copy the cache to `~/Library/Caches/transcriber-fork-recovery-043` without its module caches. Verify: `W/logs/gate-baseline.log` prints `1958 tests in 168 suites passed`.
- [x] T002 Write the pure seams and their five suites, registered in `TEST_FILTERS` and the CI shards (`meetings-list-layout-tests.swift`, `scripts/fork.sh`, `run_ci_test_shard.sh`). Verify: the focused run passes 63 tests in 8 suites.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Shared pieces (`list-components.swift`, `list-keyboard.swift`).
- [x] T011 The Meetings list, its actions and keys (`meetings-view.swift`, `meetings-list-layout.swift`).
- [x] T012 The Today band (`meetings-today-overview.swift`).
- [x] T013 The bottom edge: one mounted composer folded on the list, the action bar, a composer focus request (`dashboard-root-view.swift`, `meeting-chat-view.swift`). Verify: `WindowAppearanceTests` passes, 76 tests in 8 suites in the focused run.
- [x] T014 Screenshot fixtures and shots for the list, the panel, the composer, a narrow window, the Today band and a quiet day (`screenshot-reference-render-tests.swift`).
- [x] T015 Catalog by hand: the Meetings screen rewritten, Today overview and Meetings list keyboard added, eleven entries edited, anchors repointed.
- [x] T016 [P] Playbook: MUE-079 rewritten and MUE-268 and MUE-269 added by hand; 54 scenarios updated by DeepSeek V4.1 Flash workers in 13 batches on opencode-go, every diff read; three out-of-scope worker edits reverted and three wrong claims corrected.
- [x] T017 Design reference, user guide, source and test READMEs, fork README, markers, fork delta, history, the menu bar tooltip that named Coming Up.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `gate-final-1.log` and `gate-final-2.log` print `1980 tests in 173 suites passed`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/logs/build-2.log` ends with the `ok` line.
- [x] T032 Checkers. Verify: anchors 1, playbook 0, convention 21 and 0, as at baseline.
- [x] T033 Redraw the set and review the meeting shots. Verify: `W/logs/render-final.log` prints `wrote 97 pictures`.
- [x] T034 Write `scratch/043.patch`. Verify: `git apply --check` on a fresh `250fa18` with `041.patch` applied exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`.
- Predecessor: `../041-raycast-full-look/`, whose `layout-proposal.md` this packet builds the first step of.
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

A blocked task stays `[B]` with the reason and the evidence beside it.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-008)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: the 041 base, the clone cache, the worker route
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile in the gate build; the convention checker reports 21 for the sources and 0 for the tests, as at baseline
- [x] CHK-011 [P0] The five new suites pass in both final gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree; no baseline test name is missing
- [x] CHK-022 [P1] Edge cases: an empty day, the midnight boundary, a recording live across midnight, hidden and ended events, a recorded event not shown twice, many meetings, menu shortcut collisions, each focus kind
- [x] CHK-023 [P1] Pictures reviewed: list, action panel, chat panel, narrow window, Today band, quiet day
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, private path or real person in the code, docs or pictures; fixtures are invented and the render uses a temporary home
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook, fork records, design reference, user guide and history follow the change
- [x] CHK-042 [P2] What does not match yet is listed in the summary
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder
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
