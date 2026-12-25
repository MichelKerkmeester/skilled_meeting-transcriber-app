---
title: "Tasks: Drag whole sections of the sidebar to another place"
description: "Tasks for dragging whole sections of the sidebar."
trigger_phrases:
  - "sidebar sections draggable tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Drag whole sections of the sidebar to another place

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

- [ ] T001 List every reader of the order and every drop type of the sidebar (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: the list stands in the build summary.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T002 Add the order of the sections to the saved value, with moves for sections and row moves that keep it (`app/native/sources/native-app/sidebar-order.swift`). Verify: the order tests print `issues 0`.
- [ ] T003 Draw the three sections in that order, wide, scrolling and as a rail, with the scroll marks (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: the present sidebar suites print `issues 0`.
- [ ] T004 Let the number keys follow the shown order, Chat included (`app/native/sources/native-app/sidebar-order.swift`). Verify: the key tests print `issues 0`.
- [ ] T005 Add drag source, drop target and mark for a section (`app/native/sources/native-app/sidebar-order.swift`). Verify: the drop rule tests print `issues 0`.
- [ ] T006 Add the menu and the VoiceOver actions (`app/native/sources/native-app/sidebar-order.swift`). Verify: the action tests print `issues 0`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T007 Write the suite and put it into the gate and a shard (`app/native/tests/transcriber-tests/sidebar-section-order-tests.swift`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0.
- [ ] T008 Compile and run the sidebar, menu and Shortcuts suites (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`.
- [ ] T009 Draw Capture first, App first and a drag, wide and as a rail, at 100 and 150 percent and look at them (`app/assets/screenshots/`). Verify: each picture is named with what it shows.
- [ ] T010 Update component page, manifest, catalog, playbook, both skills and changelog (`app/`). Verify: all checkers print `violations=0`.
- [ ] T011 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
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

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: `spec.md` section 4
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: `plan.md` section 3
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] `scripts/checks/convention_check.py app` prints `violations=0`
- [ ] CHK-011 [P0] The compile log holds no error
- [ ] CHK-012 [P1] Comments explain the durable why and name no packet or task
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] The sidebar suites and the new suite print `issues 0`
- [ ] CHK-021 [P0] Tests use a store of their own, never the settings of the app
- [ ] CHK-022 [P1] Damaged, unknown and missing section names are tested
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] Only section and destination names are stored
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] Changelog, catalog, playbook, design system and both skills describe the controls as built
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Logs and trial pictures live outside the tracked tree
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|---|---|---|
| P0 Items | 7 | 2/7 |
| P1 Items | 4 | 0/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: not verified, planned on 2026-12-25
<!-- /ANCHOR:summary -->

---
