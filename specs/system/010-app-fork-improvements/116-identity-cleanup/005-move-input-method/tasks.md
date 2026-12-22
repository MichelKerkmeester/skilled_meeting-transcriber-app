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

- [x] T001 Move main.m, CotypistController.m and README.md to app/native/sources/cotypist-input-method with git mv. Verify: old folder gone and ls app/*/sources/cotypist-input-method/CotypistController.m prints path. Done 2026-12-21: commit 69ef17fa moved the three files with git mv, `test ! -e app/cotypist-input-method` exits 0 and `ls app/*/sources/cotypist-input-method/CotypistController.m` prints the new path, both sources at 100 percent similarity and the README changed only in its path text and link climbs.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Update app/scripts/build_native_app.sh clang source paths and helper path references to the new folder. Verify: rg cotypist-input-method in build script shows only native/sources path and build compiles. Done 2026-12-21: commit 69ef17fa updated the clang line 439, `rg -n 'cotypist-input-method' app/scripts/build_native_app.sh` prints only the native/sources line, `rg -n 'cotypist-input-method' app/native/Package.swift` prints no line, and the build at 5033fad3 compiled the helper from the new path with the ok line and build exit=0.
- [x] T003 Update helper path and executable constants in cotypist-service.swift, cotypist-setup.swift, cotypist-socket-server.swift and test_packaged_cli.sh for the moved folder and intermediate helper names. Do not apply the final helper identity names here. Verify: the moved folder path resolves in app native sources and scripts and the staged helper path matches the helper built at this child. Child 007 owns final helper identity alignment. Done 2026-12-21: rg showed those four files name only the staged helper bundle and the socket name, never the source folder, so no edit was needed, the staged path in test_packaged_cli.sh line 55 matches the helper the build staged, and the packaged CLI smoke test passed with the helper present (packaged-cli exit=0). The final identity names stay untouched for child 007.
- [x] T004 Update convention checker roots and exclusions for moved C files and fixtures. Verify: convention_check.py app reports violations=0 and 119 tests pass. Done 2026-12-21: commit 69ef17fa removed the cotypist-input-method entry from APP_ROOTS, `python3 -I -B scripts/checks/convention_check.py app` prints files=1262 skipped=13 violations=0, and the checker unit tests print Ran 119 tests OK. No exclusions.txt entry or fixture change was needed because none named cotypist.
- [x] T005 Update app README, architecture, two typing suggestion catalog entries, local skill metadata and SKILL, and history timeline. Verify: catalog anchors at or below 40 and playbook violations 0. Done 2026-12-21: commit 5033fad3 updated app/README.md, app/ARCHITECTURE.md, both catalog entries, the local skill SKILL.md and graph-metadata.json, the anchor checker prints entries=264 anchors=1138 violations=0 with and without --features, the playbook checker prints scenarios=264 entries=264 violations=0, and the dated history row lands in the records commit.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T006 Build app, verify helper Info.plist, connection name, signature and packaged CLI check. Verify: build prints ok, codesign verifies helper and test_packaged_cli.sh exits 0. Done 2026-12-21: the build at 5033fad3 printed the ok line naming com.oldname.app with build exit=0 (scratch/build.log), the staged helper holds its Info.plist keys with InputMethodConnectionName com.oldname.app.inputmethod.Cotypist_Connection, codesign -dv shows TeamIdentifier PYJLSWYJ2N, `codesign --verify --deep --strict` exits 0, and test_packaged_cli.sh passed against an isolated temp bundle with packaged-cli exit=0. Evidence in scratch/input-method-build.md.
- [x] T007 Run two full gate runs and strict validation. Verify: gates equal counts and validate prints RESULT: PASSED. Done 2026-12-21: both gates passed 3883 tests in 334 suites with equal counts, gate exit=0 seconds=100 and gate exit=0 seconds=85, zero failures (scratch/gate1.log, scratch/gate2.log), and strict validation prints exactly one RESULT: PASSED.
- [x] T008 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-21: after the records close and the metadata re-derivation the command prints exactly one RESULT: PASSED with 0 errors and 0 warnings.
- [x] T009 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-21: the done-check prints OK on all seven legs and RESULT: PASS, captured in scratch/done-check.log, and only the operator manual rows in scratch/manual.md remain unticked.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. Done 2026-12-21: T001 to T009 ticked with observed output, no blocked task.
- [x] Every requirement verification command ran and its observed output is recorded. Done 2026-12-21: the R-001 to R-006 outputs are recorded in scratch/rename-map.md, scratch/input-method-build.md, scratch/build.log, scratch/packaged-cli.log, scratch/gate1.log and scratch/gate2.log.
- [x] Both gate runs passed with zero failures and equal counts at or above baseline. Done 2026-12-21: 3883 tests in 334 suites in both runs, equal to the child 004 baseline and above the 3125 floor.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`. Done 2026-12-21: done-check RESULT: PASS with all seven legs OK, validation exactly one RESULT: PASSED with 0 errors and 0 warnings.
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

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded. Done 2026-12-21: child 004 closed at head 14b282a9 and the baselines read convention files=1262 skipped=13 violations=0, catalog entries=264 anchors=1138 violations=0, playbook scenarios=264 entries=264 violations=0 and README images RESULT: PASS.
- [x] CHK-102 [P0] Inventory rows and compatibility map rows for this child match the tree at head. Done 2026-12-21: the live counts re-measured at 14b282a9 match the planning counts exactly, three files and 15 broad-pattern referencing files, recorded in scratch/rename-map.md.
- [x] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit. Done 2026-12-21: scratch/rename-map.md holds the move and reference map measured live at 14b282a9, built from the handoff wiring facts with each fact re-verified against the tree before the edit that used it.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Done 2026-12-21: the comment hygiene script exits 0 on the four changed code files and the convention checker reports violations=0 including its comment-issue-id rule.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Done 2026-12-21: the scan over every added line of the changed files prints 0 em dashes and 0 semicolons in markdown.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style. Done 2026-12-21: no Swift source changed, the shell and python edits match their files' existing style, and the convention checker reports violations=0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Done 2026-12-21: the R-001 to R-006 verification commands ran and their outputs are recorded in scratch/rename-map.md, scratch/input-method-build.md and the build, packaged CLI and gate logs.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline. Done 2026-12-21: both runs print Test run with 3883 tests in 334 suites passed, gate exit=0 seconds=100 and seconds=85, equal counts above the 3125 floor.
- [x] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`. Done 2026-12-21: `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` prints Ran 119 tests and OK.
- [x] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines. Done 2026-12-21: the spec names no new suite, and the child-specific checks pass with their own lines, the packaged CLI smoke test prints Packaged CLI smoke test passed with packaged-cli exit=0 and `codesign --verify --deep --strict` on the staged helper exits 0.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator. Done 2026-12-21: scratch/manual.md holds rows M1 to M5 and A1 to A4, all unticked.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Done 2026-12-21: the scan over every added line prints 0 email-like patterns and the changes carry path literals only.
- [x] CHK-131 [P0] No push and no install happen in the lane. Done 2026-12-21: nothing was pushed, the build staged into the lane cache only and the packaged CLI test built into a mktemp root, never /Applications.
- [x] CHK-132 [P0] Remote contracts, licence text and historical evidence stay exact under the compatibility map. Done 2026-12-21: no licence or notice file changed, `bash scripts/check_licenses.sh` prints notices=complete missing=0, and the historical timeline rows stay byte-identical with only a new dated row appended.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated. Done 2026-12-21: app/README.md, app/ARCHITECTURE.md, both typing suggestion catalog entries, the local skill SKILL.md and graph-metadata.json updated, anchor checker violations=0 and playbook violations=0.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Done 2026-12-21: all present, the status lines aligned to Done and the graph metadata re-derived after the status change.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Done 2026-12-21: exactly one RESULT: PASSED with 0 errors and 0 warnings after the metadata re-derivation.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change. Done 2026-12-21: the diff against 14b282a9 names only the three moved files, the build script, the convention checker, the app README, the architecture, the two catalog entries, the local skill files, the history reference and this packet folder.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets. Done 2026-12-21: all logs and maps live under the gitignored scratch folder and none is committed.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed 2026-12-21 in the identity lane: every task, checklist row and acceptance row carries its observed command output and exit status, recorded above and in `scratch/`. Only the operator manual rows in `scratch/manual.md` remain open.
<!-- /ANCHOR:summary -->
