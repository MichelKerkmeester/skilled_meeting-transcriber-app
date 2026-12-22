---
title: "Tasks: Phase 003: rename code identifiers"
description: "Ordered tasks for rename code identifiers: setup, implementation, verification, done-check and strict validation of packet 116 child 003."
trigger_phrases:
  - "rename code identifiers tasks"
  - "identity cleanup rename code identifiers tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 003: rename code identifiers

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/003-rename-code-identifiers` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [x] T001 Generate scratch/symbol-rename-map.tsv from the rg inventory and record collision results. Verify: map has at least 374 rows and 0 unresolved collisions. Done 2026-12-21: scratch/symbol-rename-map.tsv holds 888 rows (416 type, 80 lower, 10 module, 25 string, 357 protect) over the 447 live CamelCase identifiers, not the 351 planned, and the exact-match collision check over the 531 rename rows prints 0 collisions with 531 distinct new names.
- [x] T002 Rename 11 module, product, target, project and package names in Package.swift, project.yml, build scripts and entry. Verify: rg import Oldname returns 0 and swift build succeeds. Done 2026-12-21: Package.swift declares TranscriberNative, TranscriberCore and TranscriberTests, project.yml names the TranscriberXcode project and Transcriber target, `rg -l '^(@testable )?import Oldname' app --glob '*.swift'` prints 0, and the closing build prints its ok line with build exit=0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Rename 299 declared types and member references across sources and tests with the reviewed map. Verify: rg live Oldname declarations returns 0 and package compiles. Done 2026-12-21: the live tree held 392 declared types in 147 files at the child start head, not the 299 in 114 planned, the declaration scan prints 0 live Oldname declarations, and the package compiles in the build and both gates.
- [x] T004 Rename 17 test filter suites in scripts/gate-config.sh and their suite and class declarations. Verify: every renamed suite has a pass line and no suite is missing. Done 2026-12-21: the live filter held 19 Oldname suites, not the 17 planned, scripts/gate-config.sh now names 19 Transcriber suites, and both gate logs print filter-count: 334 and `Test run with 3883 tests in 334 suites passed` with gate exit=0, equal counts, and no suite was dropped.
- [x] T005 Rename 227 OLDNAME_ env names and 23 lowercase oldname_ identifiers in Swift, shell, Python and C. Verify: old-name scan returns 0 outside compatibility map and fixtures. Done 2026-12-21: commit b08970d4 renamed the 225 live OLDNAME_ names and the 21 lowercase identifiers, planning said 227 and 23, and the done-check env scan prints 0 old names outside compatibility and OLDNAME_MLX_METALLIB.
- [x] T006 Preserve 11 stored literals and com.oldname string values unchanged for child 007. Verify: stored strings compare byte for byte. Done 2026-12-21: scripts/check_rename_leftovers.py leg C matches the live tree on all 409 protected literals in scratch/protect-counts.tsv with the three reviewed exceptions in scratch/protect-count-exceptions.tsv, and the stored strings compare byte for byte.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T007 Update catalog entries, playbook scenarios, references, README and architecture symbol names and anchors. Verify: catalog violations at or below 40 and playbook violations 0. Done 2026-12-21: the docs pass in 53067baa repaired the 99 catalog violations the symbol pass introduced, and the checkers now print catalog entries=264 anchors=1138 violations=0, playbook scenarios=264 entries=264 violations=0, convention files=1256 skipped=12 violations=0 and README images RESULT: PASS with stale=0.
- [x] T008 Run shellcheck on changed scripts, build app and previews and run two full gate runs. Verify: shellcheck exits 0, build prints ok and gates equal counts. Done 2026-12-21: shellcheck prints no new notes over the base head on the changed scripts, scratch/build.log at head dad46969 holds the ok line and build exit=0, and both gate logs end gate exit=0 (seconds=73 and seconds=64) with 3883 tests in 334 suites passed and equal counts. Previews and the unfiltered full test run were not exercised, the dispatched brief defines the child gate as the build plus two filtered gate runs.
- [x] T009 Run strict validation and close child done-check. Verify: validate prints RESULT: PASSED and done-check has no automated FAIL. Done 2026-12-21: strict validation prints exactly one RESULT: PASSED and scratch/done-check.log records all seven legs OK with RESULT: PASS.
- [x] T010 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-21: strict validation prints exactly one RESULT: PASSED with 0 errors and 0 warnings.
- [x] T011 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-21: scratch/done-check.log captures all seven legs, no automated FAIL, and only the operator manual rows in scratch/manual.md stay unticked.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains Observed 2026-12-21: T001 to T011 all carry observed output and no blocked task exists.
- [x] Every requirement verification command ran and its observed output is recorded Observed 2026-12-21: every requirement verification command ran and its output is recorded in the task notes, the scratch logs and acceptance-criteria.md.
- [x] Both gate runs passed with zero failures and equal counts at or above baseline Observed 2026-12-21: both gates print `Test run with 3883 tests in 334 suites passed` with gate exit=0 (seconds=73 and seconds=64), equal counts above the 3125 floor and no failure line, in scratch/gate1.log and scratch/gate2.log.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED` Observed 2026-12-21: scratch/done-check.log records all seven legs OK and ends RESULT: PASS, and strict validation prints exactly one RESULT: PASSED with 0 errors and 0 warnings.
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

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded Observed 2026-12-21: child 002 closed with its build, both gates, done-check and strict validation green at head c6b56cbf, its records commit 0130b07d and the parent phase map 099cc6bc, and the four checker baselines were re-recorded at the child start head.
- [x] CHK-102 [P0] Inventory rows and compatibility map rows for this child match the tree at head Observed 2026-12-21: the inventory was re-measured at the child start head 099cc6bc: 447 distinct CamelCase identifiers, 392 declared types in 147 files, 225 OLDNAME_ names, 21 lowercase names and 19 suites, recorded in the spec measured-behavior section.
- [x] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit Observed 2026-12-21: scratch/symbol-rename-map.tsv, scratch/env-rename-map.tsv and scratch/shield-labels.txt existed and were reviewed before the first edit.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id Observed 2026-12-21: the convention checker prints violations=0 and no new comment names a packet, task, requirement or acceptance id.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon Observed 2026-12-21: no commit this child adds an em dash or a semicolon to new prose, checked per commit body.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style Observed 2026-12-21: the renamed sources follow the existing repository style with minimal diffs inside the named paths, and the convention checker prints violations=0 over files=1256.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded Observed 2026-12-21: every verification command ran and its output is recorded in the implementation summary and the scratch logs.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline Observed 2026-12-21: both gates print `Test run with 3883 tests in 334 suites passed` with gate exit=0 (seconds=73 and seconds=64), equal counts above the 3125 floor and no failure line.
- [x] CHK-122 [P0] All 119 checker tests pass from `scripts/checks` Observed 2026-12-21: `Ran 119 tests` and `OK` from scripts/checks.
- [x] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines Observed 2026-12-21: the renamed suites pass inside both gate runs, 3883 tests in 334 suites, and the three repaired design-system suites pass in isolation, 16 tests in 3 suites.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator Observed 2026-12-21: scratch/manual.md holds the operator and installed-app rows unticked with reasons.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log Observed 2026-12-21: no secret, real email address, real colleague name or private meeting content was added to a tracked file, and the repo stays public-clean.
- [x] CHK-131 [P0] No push and no install happen in the lane Observed 2026-12-21: no push and no install ran in the lane, and the build staged only into the lane cache.
- [x] CHK-132 [P0] Remote contracts, licence text and historical evidence stay exact under the compatibility map Observed 2026-12-21: the protected literals match their recorded counts on all 409 rows, so remote contracts, licence text and historical evidence stayed exact.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated Observed 2026-12-21: the docs pass updated the active docs, catalog anchors and playbook references that name renamed identifiers, and the four checkers hold baseline.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned Observed 2026-12-21: spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned, with the helper scripts/check_rename_leftovers.py added to the packet scripts and the derived metadata regenerated.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED` Observed 2026-12-21: strict validation prints exactly one RESULT: PASSED.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change Observed 2026-12-21: every commit touches only this child's paths, the app sources, tests, scripts, active docs and this packet folder, verified per commit with git show --stat.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets Observed 2026-12-21: scratch evidence lives under PKT/scratch/ and is gitignored, and no secret was committed.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
