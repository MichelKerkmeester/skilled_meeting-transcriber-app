---
title: "Tasks: Write every list date as 25.12.2026"
description: "Tasks for one date form in every list."
trigger_phrases:
  - "list dates tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Write every list date as 25.12.2026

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

- [ ] T001 List every date format of the app, with list or no list (`app/native/sources/native-app/`). Verify: the list stands in `implementation-summary.md`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T002 Write the shared functions (`app/native/sources/native-app/date-formatting.swift`). Verify: the folder browser tests print `issues 0`.
- [ ] T003 Use them in every list (`app/native/sources/native-app/`). Verify: the suites of the lists print `issues 0`.
- [ ] T004 Give the date column its width and folder rows that column (`app/native/sources/native-app/design-system/molecules/list-row.swift`). Verify: the molecule tests print `issues 0`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T005 Compile and run the suites of the lists (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`.
- [ ] T006 Look at pictures of folder rows and the Folders column at 100 and 150 percent (`app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: no date is cut.
- [ ] T007 Update documents and changelog (`app/`). Verify: all checkers print `violations=0`.
- [ ] T008 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`.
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

- [ ] CHK-020 [P0] The folder, People, Dictionary, search and chat suites print `issues 0`
- [ ] CHK-021 [P0] Tests use a store of their own, never the settings of the app
- [ ] CHK-022 [P1] Near days, one digit days and another year are tested
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] Nothing is stored or logged
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] Changelog, catalog, playbook, design system and the code skill describe the date form as built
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
