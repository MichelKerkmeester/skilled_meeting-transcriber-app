---
title: "Tasks: Show a cut folder name whole in the sidebar"
description: "Tasks for the whole name of a cut folder."
trigger_phrases:
  - "sidebar full names tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Show a cut folder name whole in the sidebar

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

- [x] T001 List every sidebar text that can be cut (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: the list stands in `implementation-summary.md`. Evidence: the list stands in `implementation-summary.md` [VERIFIED_AT:e1f0e2e30:79ee92cc82f7]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Measure the name under the pointer and publish it (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: `SidebarNameTipTests` prints `issues 0`. Evidence: `SidebarNameTipTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:9d02e5890fc4]
- [x] T003 Draw it over the window (`app/native/sources/native-app/dashboard-root-view.swift`). Verify: the picture shows the whole name. Evidence: picture 23ae shows the whole name [VERIFIED_AT:e1f0e2e30:1dd8dabcbdfd]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T004 Compile and run the sidebar, drag and resize suites (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: name tip, sidebar and drag suites print `issues 0`. The meeting page resize suite failed once in a batch on the place of its find field and passed all seven reruns [VERIFIED_AT:e1f0e2e30:a6b74d22116b]
- [x] T005 Look at the picture at 100 and 150 percent (`app/native/tests/transcriber-tests/sidebar-state-shots.swift`). Verify: the name is whole and inside the window. Evidence: picture 23ae at 100 and 150 percent shows the whole name inside the window [VERIFIED_AT:e1f0e2e30:2f79f47ca31d]
- [x] T006 Update documents and changelog (`app/`). Verify: all checkers print `violations=0`. Evidence: the checkers print `violations=0` [VERIFIED_AT:e1f0e2e30:524293c03ac1]
- [x] T007 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`. Evidence: `validate.sh --strict --quiet` prints `RESULT: PASSED` [VERIFIED_AT:e1f0e2e30:f3197ab34109]
- [ ] T008 Ask the operator to press, drag and leave a cut folder name in the next installed version (`implementation-summary.md`). Verify: the answer is quoted there.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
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

- [x] CHK-020 [P0] The name tip, sidebar, drag and resize suites print `issues 0` Evidence: the run named in the verification table [VERIFIED_AT:e1f0e2e30:f13d6de9a6aa]
- [x] CHK-021 [P0] Tests use a store of their own, never the settings of the app Evidence: each test makes a store of its own [VERIFIED_AT:e1f0e2e30:f1003f043afc]
- [x] CHK-022 [P1] A cut name, a whole name and a nested folder are tested Evidence: `SidebarNameTipTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:2694d61d0b08]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Nothing is stored or logged Evidence: the name lives in a preference of the drawing only [VERIFIED_AT:e1f0e2e30:cf53d6d43a26]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Changelog, catalog, playbook, design system and the code skill describe the tooltip as built Evidence: `app/changelog/v0.1.1.0.md`, catalog, playbook, design system and the code skill name it [VERIFIED_AT:e1f0e2e30:c5e2aca1a8c2]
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

**Verification Date**: 2026-12-25, T008 open
<!-- /ANCHOR:summary -->

---
