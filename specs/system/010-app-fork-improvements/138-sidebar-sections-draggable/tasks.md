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

- [x] T001 List every reader of the order and every drop type of the sidebar (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: the list stands in the build summary. Evidence: no order reader and no drop type is left out: rows, sections, rail, number keys, View menu, Shortcuts page and the migration read one value, and rows, sections and filing have three drop types [VERIFIED_AT:e1f0e2e30:f6f1b43f299d]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Add the order of the sections to the saved value, with moves for sections and row moves that keep it (`app/native/sources/native-app/sidebar-order.swift`). Verify: the order tests print `issues 0`. Evidence: `SidebarSectionOrderTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:4d682bbe05e7]
- [x] T003 Draw the three sections in that order, wide, scrolling and as a rail, with the scroll marks (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: the present sidebar suites print `issues 0`. Evidence: the present sidebar suites print `issues 0` [VERIFIED_AT:e1f0e2e30:117d5b5fe56f]
- [x] T004 Let the number keys follow the shown order, Chat included (`app/native/sources/native-app/sidebar-order.swift`). Verify: the key tests print `issues 0`. Evidence: `SidebarSectionOrderTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:630fbdc1a98e]
- [x] T005 Add drag source, drop target and mark for a section (`app/native/sources/native-app/sidebar-order.swift`). Verify: the drop rule tests print `issues 0`. Evidence: `SidebarSectionOrderTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:81eccb497dbe]
- [x] T006 Add the menu and the VoiceOver actions (`app/native/sources/native-app/sidebar-order.swift`). Verify: the action tests print `issues 0`. Evidence: `SidebarSectionOrderTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:bfb25e0cb369]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T007 Write the suite and put it into the gate and a shard (`app/native/tests/transcriber-tests/sidebar-section-order-tests.swift`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0. Evidence: `app/scripts/test_ci_test_shards.sh` exits 0 [VERIFIED_AT:e1f0e2e30:126001eb2101]
- [x] T008 Compile and run the sidebar, menu and Shortcuts suites (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: sidebar, menu and Shortcuts suites print `issues 0` [VERIFIED_AT:e1f0e2e30:d15d9ae457fb]
- [x] T009 Draw Capture first, App first and the rail at 100 and 150 percent and a drag at 100 percent, and look at them (`app/assets/screenshots/`). Verify: each picture is named with what it shows. Evidence: pictures 23aa to 23ad show Capture first, App first, a held section and the rail with Capture first at 100 and 150 percent. 23ac shows the drag at 100 only [VERIFIED_AT:e1f0e2e30:7b7a3206bf22]
- [x] T010 Update component page, manifest, catalog, playbook, both skills and changelog (`app/`). Verify: all checkers print `violations=0`. Evidence: the checkers print `violations=0` [VERIFIED_AT:e1f0e2e30:82f7dbb48548]
- [x] T011 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`. Evidence: `validate.sh --strict --quiet` prints `RESULT: PASSED` [VERIFIED_AT:e1f0e2e30:7234fcd59ee6]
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

- [x] CHK-020 [P0] The sidebar suites and the new suite print `issues 0` Evidence: the run named in the verification table [VERIFIED_AT:e1f0e2e30:252bdda47d2c]
- [x] CHK-021 [P0] Tests use a store of their own, never the settings of the app Evidence: each test makes a store of its own [VERIFIED_AT:e1f0e2e30:f1003f043afc]
- [x] CHK-022 [P1] Damaged, unknown and missing section names are tested Evidence: `SidebarSectionOrderTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:238f42c90cb2]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Only section and destination names are stored Evidence: the saved value holds section and destination names only [VERIFIED_AT:e1f0e2e30:f5aadea6074d]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Changelog, catalog, playbook, design system and both skills describe the controls as built Evidence: `app/changelog/v0.1.1.0.md`, both skills, catalog, playbook and component page name them [VERIFIED_AT:e1f0e2e30:144ad5c63cfa]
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
