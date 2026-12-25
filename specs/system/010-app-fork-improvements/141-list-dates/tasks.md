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

- [x] T001 List every date format of the app, with list or no list (`app/native/sources/native-app/`). Verify: the list stands in `implementation-summary.md`. Evidence: the list stands in `implementation-summary.md` [VERIFIED_AT:e1f0e2e30:fbc716593308]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Write the shared functions (`app/native/sources/native-app/date-formatting.swift`). Verify: the folder browser tests print `issues 0`. Evidence: `FolderBrowserTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:1fbc0a9864c1]
- [x] T003 Use them in every list (`app/native/sources/native-app/`). Verify: the suites of the lists print `issues 0`. Evidence: the suites of the lists print `issues 0` [VERIFIED_AT:e1f0e2e30:c28eb2a625f0]
- [x] T004 Give the date column its width and folder rows that column (`app/native/sources/native-app/design-system/molecules/list-row.swift`). Verify: the molecule tests print `issues 0`. Evidence: `DesignSystemMoleculeTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:1db2bb021d3a]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T005 Compile and run the suites of the lists (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: folder, People, Dictionary, search, chat and Meetings suites print `issues 0` [VERIFIED_AT:e1f0e2e30:2766a5c04ae3]
- [x] T006 Look at pictures of folder rows and the Folders column at 100 and 150 percent (`app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: no date is cut. Evidence: pictures 01n, 01o, 01v, 01x and 05p at 100 and 150 percent cut no date [VERIFIED_AT:e1f0e2e30:2c011215b47a]
- [x] T007 Update documents and changelog (`app/`). Verify: all checkers print `violations=0`. Evidence: the checkers print `violations=0` [VERIFIED_AT:e1f0e2e30:18e2a407f748]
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

- [x] CHK-020 [P0] The folder, People, Dictionary, search and chat suites print `issues 0` Evidence: the run named in the verification table [VERIFIED_AT:e1f0e2e30:f5ada59b85f9]
- [x] CHK-021 [P0] Tests use a store of their own, never the settings of the app Evidence: each test makes a store of its own [VERIFIED_AT:e1f0e2e30:f1003f043afc]
- [x] CHK-022 [P1] Near days, one digit days and another year are tested Evidence: `FolderBrowserTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:ad5f6b80a043]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Nothing is stored or logged Evidence: the functions only write text for the screen [VERIFIED_AT:e1f0e2e30:f8c502e9b3d2]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Changelog, catalog, playbook, design system and the code skill describe the date form as built Evidence: `app/changelog/v0.1.1.0.md`, catalog, playbook, design system and the code skill name it [VERIFIED_AT:e1f0e2e30:f1f64e9f0ad6]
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
