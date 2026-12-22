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

- [x] T001 Record freeze head, checker baselines and suite count in scratch/freeze-head.md. Verify: test -s scratch/freeze-head.md exits 0. Done 2026-12-21: the file holds head dffacabf285f1e743be7276a9432ad1c7c722a6e, the four checker baselines, the licence pins and the suite count 335 in the old wrapper filter.
- [x] T002 Move the 10 conversion files to scripts/checks with git mv and keep CLI flags and exit codes. Verify: 119 checker tests pass from scripts/checks. Done 2026-12-21: `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` prints `Ran 119 tests` and `OK`, before and after the caller edits.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Move features.tsv, settings.json and markers.json to app/maintenance and prove exact bytes and counts. Verify: cmp against dffacabf blobs exits 0 and counts are 54, 32 and 2. Done 2026-12-21: `git show dffacabf:app/fork/<file> | cmp - app/maintenance/<file>` exits 0 for all three files, `tail -n +2 app/maintenance/features.tsv | wc -l` prints 54, markers.json holds 32 entries and settings.json 2 keys. The planning head fb963158 held 50 rows, see the spec deviation note.
- [x] T004 Rename scripts/fork.sh to scripts/app.sh and update usage, error prefix, status, cache and backup roots and rsync exclusion. Verify: bash -n passes and rg finds no active fork naming. Done 2026-12-21: `bash -n scripts/app.sh` exits 0, `rg -n 'fork' scripts/app.sh` prints no line, and the wrapper carries TRANSCRIBER_CACHE, TRANSCRIBER_BACKUP_DIR and TRANSCRIBER_SIGN_IDENTITY with the maintenance rsync exclusion.
- [x] T005 Create scripts/gate-config.sh with package path and TEST_FILTERS and source it from scripts/app.sh. Verify: empty filter and missing suite each exit nonzero. Done 2026-12-21: an empty filter exits 1, a suite name with no Swift test declaration exits 1 naming it, and a live source exits 0 with 334 filter names and package app/oldname-native. MarkdownEditorZoomTests was dropped from the old list of 335 because commit c40384ce deleted its Swift declaration.
- [x] T006 Update every active caller, workflows, checkers fixtures, scripts check_licenses.sh and docs path references. Verify: rg old active paths returns only reviewed exceptions. Done 2026-12-21: `rg -l 'app/fork|fork/conversion|scripts/fork\.sh' . --hidden -g '!.git' -g '!specs/**'` prints 5 files, each classified as a reviewed historical or legal exception in scratch/caller-review.md, and 2 Swift test file names keep fork for child 002.
- [x] T007 Update external runners land/integ-check.sh and q061-work/bin/gate.sh and record excerpts. Verify: bash -n passes and scratch/external-runners.md holds excerpts. Done 2026-12-21: both runners pass `bash -n`, gate.sh sources scripts/gate-config.sh when present with a documented awk bridge over scripts/fork.sh for pre-001 roots, and integ-check.sh detects scripts/app.sh versus scripts/fork.sh. Excerpts in scratch/external-runners.md.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T008 Verify repin-only tooling is already absent and record absence in scratch. Verify: rg for UPSTREAM.json, upstream_merge.py, fork-delta.txt, renames.json and patches returns 0. Done 2026-12-21: all five are absent from the tree, recorded in scratch/repin-tooling-absence.md. Nothing to delete.
- [x] T009 Run build, previews, filtered and full tests and two gate runs in isolated caches. Verify: build prints ok and both gates exit 0 equal counts at or above baseline. Done 2026-12-21: the build at head `16567a9d` prints the ok line `ok ... signature, com.oldname.app, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata` and `build exit=0` in `scratch/build.log`, and both gates print `Test run with 3883 tests in 334 suites passed` with `gate exit=0`, equal counts above the 3125 floor, in `scratch/gate1.log` and `scratch/gate2.log`. Previews and the unfiltered full test run were not exercised, the dispatched brief defines the child gate as the build plus two filtered gate runs, see the implementation summary deviations.
- [x] T010 Run strict validation and close the child done-check. Verify: validate prints RESULT: PASSED and done-check has no automated FAIL. Done 2026-12-21: strict validation prints `RESULT: PASSED` and `scratch/done-check.log` records every leg OK with `RESULT: PASS`.
- [x] T011 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-21: the command prints exactly one `RESULT: PASSED` line with 0 errors and 0 warnings after the derived metadata repair.
- [x] T012 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-21: every leg reports OK, the log ends `RESULT: PASS`, and the only open rows are the operator manual rows in `scratch/manual.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. Observed 2026-12-21: T001 to T012 all carry observed output and no blocked task exists.
- [x] Every requirement verification command ran and its observed output is recorded. Observed 2026-12-21: R-001 to R-008 evidence sits in the task notes, `scratch/` and `acceptance-criteria.md`.
- [x] Both gate runs passed with zero failures and equal counts at or above baseline. Observed 2026-12-21: both print `Test run with 3883 tests in 334 suites passed` with `gate exit=0` and no failure line.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`. Observed 2026-12-21: `scratch/done-check.log` ends `RESULT: PASS` and the validator prints `RESULT: PASSED`.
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

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded. Observed 2026-12-21: this child is the first in packet 116, the lane start head `dffacabf` is the clean predecessor, and `scratch/freeze-head.md` records the four checker baselines.
- [x] CHK-102 [P0] Inventory rows and compatibility map rows for this child match the tree at head. Observed 2026-12-21: `scratch/freeze-head.md` records the inventory at `dffacabf` and the repin tooling absence at `scratch/repin-tooling-absence.md`.
- [x] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit. Observed 2026-12-21: `scratch/freeze-head.md` and `scratch/external-runners.md` were written before the first edit.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Observed 2026-12-21: the scan of the new and moved scripts finds none, only the convention checker's own detection patterns.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Observed 2026-12-21: the added-lines scan finds no em dash and no new prose semicolon, and commit `16567a9d` removed the two found in new maintenance README prose.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style. Observed 2026-12-21: `convention_check.py` prints `violations=0` over the tree after the edits.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Observed 2026-12-21: R-001 to R-008 all carry observed output in the task notes and `acceptance-criteria.md`.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline. Observed 2026-12-21: both gates print `Test run with 3883 tests in 334 suites passed` with `gate exit=0`, equal and above the 3125 floor.
- [x] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`. Observed 2026-12-21: `Ran 119 tests` and `OK`.
- [x] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines. Observed 2026-12-21: the empty filter guard exits 1 and a deliberately missing suite name exits 1 naming it, both recorded in the T005 evidence.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator. Observed 2026-12-21: `scratch/manual.md` holds them unticked.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Observed 2026-12-21: the added-lines scan of the diff finds no email pattern, and the changes are path moves and doc references.
- [x] CHK-131 [P0] No push and no install happen in the lane. Observed 2026-12-21: no push command ran, `cmd_install` never ran, the build staged only into the cache, and `git status --porcelain` shows only this child's paths.
- [x] CHK-132 [P0] Remote contracts, licence text and historical evidence stay exact under the compatibility map. Observed 2026-12-21: `THIRD-PARTY-NOTICES` and the changelogs are untouched and the licence check prints `pins=24 missing=0`.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated. Observed 2026-12-21: the catalog checker prints `entries=264 anchors=1138 violations=0` and the playbook checker `scenarios=264 violations=0` after the edits.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Observed 2026-12-21: all present, the derived metadata was re-generated with `repair-derived.cjs --apply`, and strict validation prints `RESULT: PASSED`.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Observed 2026-12-21: the final run at closure prints exactly one `RESULT: PASSED` with 0 errors and 0 warnings.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change. Observed 2026-12-21: `git status --porcelain` and the diff against `dffacabf` show only the moved paths, the new scripts, the caller updates and this packet folder.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets. Observed 2026-12-21: `git check-ignore` confirms `PKT/scratch` is ignored.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed 2026-12-21 in the identity lane at head `16567a9d`. Every task and checklist row carries observed command output, the acceptance rows AC-001 to AC-009 are Met, the build and both gates passed at equal counts of 3883 tests in 334 suites, the done-check prints `RESULT: PASS` and strict validation prints `RESULT: PASSED`. The operator manual and installed-app rows stay unticked for the operator in `scratch/manual.md`.
<!-- /ANCHOR:summary -->
