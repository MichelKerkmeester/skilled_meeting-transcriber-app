---
title: "Tasks: Show a hand over everything that can be dragged"
description: "Tasks for the hand over drag handles."
trigger_phrases:
  - "drag hand cursor tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Show a hand over everything that can be dragged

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`. When `spec.md` declares a Watch Set, a `[x]` task appends `[VERIFIED_AT:<sha>]` naming the commit its Verify ran at, plus `:<digest12>` copied from the `expected_digest` detail EVIDENCE_STATE_FINGERPRINT prints with `--digests`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 List every place that can be dragged, with yes or no (`app/native/sources/native-app/`). Verify: the list stands in the build summary. Evidence: every drag in the app sources was judged: yes for the grips of notes, folders and Insights cards and for section headings, no for rows that open on a click, sliders, the player and window moves [VERIFIED_AT:e1f0e2e30:109fe875c756]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Build the shared part (`app/native/sources/native-app/design-system/atoms/drag-hand-cursor.swift`). Verify: the state tests print `issues 0`. Evidence: `DragHandCursorTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:a91ad152773d]
- [x] T003 Use it on notes blocks and Insights cards (`app/native/sources/native-app/design-system/molecules/block-handle.swift`). Verify: the present suites print `issues 0`. Evidence: notes and Insights suites print `issues 0` [VERIFIED_AT:e1f0e2e30:6a6693c479b5]
- [x] T004 Use it on folder grips and section headings (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: the present suites print `issues 0`. Evidence: sidebar suites print `issues 0` [VERIFIED_AT:e1f0e2e30:66ce25b14f94]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T005 Write the suite and put it into the gate and a shard (`app/native/tests/transcriber-tests/drag-hand-cursor-tests.swift`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0. Evidence: `app/scripts/test_ci_test_shards.sh` exits 0 [VERIFIED_AT:e1f0e2e30:f21149c6f94d]
- [x] T006 Compile and run the suites of the four places (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: notes, sidebar, Insights and hand suites print `issues 0` [VERIFIED_AT:e1f0e2e30:a67db60f6f80]
- [x] T007 Update component page, both skills and changelog (`app/`). Verify: all checkers print `violations=0`. Evidence: the checkers print `violations=0` [VERIFIED_AT:e1f0e2e30:6f73dd0f98fc]
- [x] T008 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`. Evidence: `validate.sh --strict --quiet` prints `RESULT: PASSED` [VERIFIED_AT:e1f0e2e30:ef92c1255ef6]
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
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

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: `spec.md` section 4 [VERIFIED_AT:e1f0e2e30:4305ae0d1043]
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: `plan.md` section 3 [VERIFIED_AT:e1f0e2e30:7bb592508282]
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `scripts/checks/convention_check.py app` prints `violations=0` Evidence: it prints `violations=0` [VERIFIED_AT:e1f0e2e30:691e42b07796]
- [x] CHK-011 [P0] The compile log holds no error Evidence: the compile ends with `exit=0` [VERIFIED_AT:e1f0e2e30:dbca04b06cf5]
- [x] CHK-012 [P1] Comments explain the durable why and name no packet or task Evidence: the convention checker reads every changed file [VERIFIED_AT:e1f0e2e30:88b98a5836b1]
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The notes, sidebar and Insights suites and the new suite print `issues 0` Evidence: the run named in the verification table [VERIFIED_AT:e1f0e2e30:ad3205337c35]
- [x] CHK-021 [P0] Tests use a store of their own, never the settings of the app Evidence: each test makes a store of its own [VERIFIED_AT:e1f0e2e30:f1003f043afc]
- [x] CHK-022 [P1] Drop, cancel, vanished view and lost keyboard are tested Evidence: `DragHandCursorTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:b313fae7cde9]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Nothing is stored or logged Evidence: the part keeps its state in memory and has no log line [VERIFIED_AT:e1f0e2e30:e03a312b3bea]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Changelog, catalog, playbook, design system and both skills describe the controls as built Evidence: `app/changelog/v0.1.1.0.md`, both skills, catalog, playbook and component page name it [VERIFIED_AT:e1f0e2e30:c02e72e6b9a5]
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Logs and trial pictures live outside the tracked tree Evidence: they stand in the recovery folder outside the repository [VERIFIED_AT:e1f0e2e30:d8f702358f37]
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|---|---|---|
| P0 Items | 7 | 7/7 |
| P1 Items | 4 | 4/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-25
<!-- /ANCHOR:summary -->

---
