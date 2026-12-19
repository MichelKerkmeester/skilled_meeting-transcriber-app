---
title: "Tasks: Phase 001: relocate fork layer"
description: "Ordered tasks for relocate fork layer: setup, implementation, verification, done-check and strict validation of packet 116 child 001."
trigger_phrases:
  - "relocate fork layer tasks"
  - "identity cleanup relocate fork layer tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 001: relocate fork layer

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/001-relocate-fork-layer` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [ ] T001 Record freeze head, checker baselines and suite count in scratch/freeze-head.md. Verify: test -s scratch/freeze-head.md exits 0.
- [ ] T002 Move the 10 conversion files to scripts/checks with git mv and keep CLI flags and exit codes. Verify: 119 checker tests pass from scripts/checks.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Move features.tsv, settings.json and markers.json to app/maintenance and prove exact bytes and counts. Verify: cmp against fb963158 blobs exits 0 and counts are 50, 32 and 2.
- [ ] T004 Rename scripts/fork.sh to scripts/app.sh and update usage, error prefix, status, cache and backup roots and rsync exclusion. Verify: bash -n passes and rg finds no active fork naming.
- [ ] T005 Create scripts/gate-config.sh with package path and TEST_FILTERS and source it from scripts/app.sh. Verify: empty filter and missing suite each exit nonzero.
- [ ] T006 Update 65 callers, workflows, checkers fixtures, scripts check_licenses.sh and docs path references. Verify: rg old active paths returns only reviewed exceptions.
- [ ] T007 Update external runners land/integ-check.sh and q061-work/bin/gate.sh and record excerpts. Verify: bash -n passes and scratch/external-runners.md holds excerpts.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T008 Verify repin-only tooling is already absent and record absence in scratch. Verify: rg for UPSTREAM.json, upstream_merge.py, fork-delta.txt, renames.json and patches returns 0.
- [ ] T009 Run build, previews, filtered and full tests and two gate runs in isolated caches. Verify: build prints ok and both gates exit 0 equal counts at or above baseline.
- [ ] T010 Run strict validation and close the child done-check. Verify: validate prints RESULT: PASSED and done-check has no automated FAIL.
- [ ] T011 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T012 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain.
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
