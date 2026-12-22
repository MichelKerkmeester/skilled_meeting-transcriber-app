---
title: "Tasks: Phase 48: raycast-layout-people"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout people tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 48: raycast-layout-people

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

`C` is the clone `~/transcriber-recovery/048`. `W` is the work folder `~/transcriber-recovery/048-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `31e36ad` into C, a clean checkout in `~/transcriber-recovery/048-base`, the cache `~/Library/Caches/transcriber-fork-recovery-048` with its package checkouts copied from the 038 cache. Verify: `W/render-before.log` prints `wrote 105 pictures`.
- [x] T002 Take the checker baseline on the clean tree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Read the mockup CSS, section 3.4 of the layout proposal and the Raycast Style Reference through `sk-design`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Store reads and rename (`speaker-identity-store.swift`, `dictation-store.swift`).
- [x] T011 List logic, scope and keys (`people-list-layout.swift`).
- [x] T012 View model: counts, Contacts flag, meetings, merge candidates, rename, merge (`people-view-model.swift`).
- [x] T013 Screen, panel, dialogs and the voice settings sheet (`people-view.swift`, `dashboard-root-view.swift`, `meetings-list-layout.swift`).
- [x] T014 Pane and its pieces (`person-voice-detail-view.swift`); Iron token, 22 point avatar and the swatch icon (`theme.swift`, `list-components.swift`).
- [x] T015 Tests: `people-list-layout-tests.swift` (two suites, added to `TEST_FILTERS`), the render and screenshot tests updated.
- [x] T016 Catalog, playbook, user guide, fork README and the `people-page` build marker; anchors moved only where this change shifted them.
- [x] T018 Design review fixes: pane title ink, Ash labels, empty state, rename wording and tests, selection after a merge, sequential sheets, switches in Settings only (`review.md`).
- [x] T017 Screenshots: 12-people, 13-people-empty and the new 12b copied, 12-people-full removed, index and contact sheet updated.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/gate-final6.log` and `W/gate-final8.log` print `Test run with 2068 tests in 191 suites passed`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line.
- [x] T032 Checkers. Verify: anchors 42 with the same findings as `31e36ad` (sorted diff empty), playbook 0, convention 21 and 0.
- [x] T033 Render, measure and compare. Verify: `W/render-after.log` prints `wrote 105 pictures`; `W/sbs/` holds the list and pane comparisons; `audit.md` lists the numbers.
- [x] T034 Write `scratch/048.patch`. Verify: `git apply --check` on the clean `31e36ad` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Numbers and comparisons: `audit.md`.
- Predecessor: `../047-raycast-layout-fidelity/`.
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
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree
- [x] CHK-022 [P1] Edge cases: an empty or taken name, a Contacts name, a deleted meeting, a merge without shared evidence, one sample and one meeting, a scope with no rows
- [x] CHK-023 [P1] Pictures reviewed beside the mockup: the list, the pane, the panel, the empty state
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, real person or real meeting in the code, docs or pictures; fixture names only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; no screen capture; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook and user guide follow the change
- [x] CHK-042 [P2] What does not match yet is listed in `audit.md`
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
