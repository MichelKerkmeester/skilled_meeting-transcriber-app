---
title: "Tasks: Phase 005: move input method into native sources"
description: "Ordered tasks for move input method into native sources: setup, implementation, verification, done-check and strict validation of packet 116 child 005."
trigger_phrases:
  - "move input method into native sources tasks"
  - "identity cleanup move input method into native sources tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 005: move input method into native sources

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/005-move-input-method` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [ ] T001 Move main.m, CotypistController.m and README.md to app/native/sources/cotypist-input-method with git mv. Verify: old folder gone and ls app/*/sources/cotypist-input-method/CotypistController.m prints path.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T002 Update app/scripts/build_native_app.sh clang source paths and helper path references to the new folder. Verify: rg cotypist-input-method in build script shows only native/sources path and build compiles.
- [ ] T003 Update helper path and executable constants in cotypist-service.swift, cotypist-setup.swift, cotypist-socket-server.swift and test_packaged_cli.sh for the moved folder and intermediate helper names. Do not apply the final helper identity names here. Verify: the moved folder path resolves in app native sources and scripts and the staged helper path matches the helper built at this child. Child 007 owns final helper identity alignment.
- [ ] T004 Update convention checker roots and exclusions for moved C files and fixtures. Verify: convention_check.py app reports violations=0 and 119 tests pass.
- [ ] T005 Update app README, architecture, two typing suggestion catalog entries, local skill metadata and SKILL, and history timeline. Verify: catalog anchors at or below 40 and playbook violations 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T006 Build app, verify helper Info.plist, connection name, signature and packaged CLI check. Verify: build prints ok, codesign verifies helper and test_packaged_cli.sh exits 0.
- [ ] T007 Run two full gate runs and strict validation. Verify: gates equal counts and validate prints RESULT: PASSED.
- [ ] T008 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T009 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Every requirement verification command ran and its observed output is recorded
- [ ] Both gate runs passed with zero failures and equal counts at or above baseline
- [ ] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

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

- [ ] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded
- [ ] CHK-102 [P0] Inventory rows and compatibility map rows for this child match the tree at head
- [ ] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id
- [ ] CHK-111 [P0] No new prose uses an em dash or semicolon
- [ ] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded
- [ ] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline
- [ ] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`
- [ ] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines
- [ ] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-131 [P0] No push and no install happen in the lane
- [ ] CHK-132 [P0] Remote contracts, licence text and historical evidence stay exact under the compatibility map
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Only this child folder and its named app paths change
- [ ] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
