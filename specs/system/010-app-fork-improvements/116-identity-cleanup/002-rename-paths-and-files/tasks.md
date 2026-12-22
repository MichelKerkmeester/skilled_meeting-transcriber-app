---
title: "Tasks: Phase 002: rename paths and files"
description: "Ordered tasks for rename paths and files: setup, implementation, verification, done-check and strict validation of packet 116 child 002."
trigger_phrases:
  - "rename paths and files tasks"
  - "identity cleanup rename paths and files tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 002: rename paths and files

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/002-rename-paths-and-files` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [x] T001 Generate scratch/path-rename-map.tsv for 9 directory names and 118 file basenames with explicit exceptions. Verify: map covers 118 basenames and 0 collisions after NFC and casefold. Done 2026-12-21: `gen_map.py` at head `e757bf2e` prints `tracked_outside_specs=3237 renamed_rows=1244 symlink_rows=88 collisions=0 dir_collisions=0`, and the map covers the 230 live basenames, not the 118 measured at the planning head, see the spec deviation note.
- [x] T002 Verify relocation parity and record proof in scratch/path-rename-parity.md. Verify: old minus new and new minus old sets are both empty. Done 2026-12-21: `scratch/path-rename-parity.md` records both set differences empty, old minus new and new minus old.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Move app/oldname-native to app/native and source and test directories to new module folder names. Verify: test -d app/native/sources/native-app and sibling source folders exist. Done 2026-12-21: `test -d` exits 0 for `app/native/sources/native-app`, `native-app-shell`, `transcriber-core`, `transcriber-cli`, `transcriber-llm` and `app/native/tests/transcriber-tests`, verified again by done-check leg 6.
- [x] T004 Move app/oldname-xcode to app/xcode and update Package.swift, project.yml, build scripts, .gitignore and checkers paths. Verify: rg unresolved old paths returns 0 and package resolves. Done 2026-12-21: `app/xcode` exists, commit `2dfa3a45` moved Package.swift, project.yml, build scripts, checkers, CI and gitignore paths, commit `4c78d3bf` fixed the remaining ignore patterns, and the closing build resolves the package.
- [x] T005 Rename 98 Swift files, 10 brand assets, 4 app assets, design-system HTML, SPM cache script and both entitlement files. Verify: basename scan prints 0 old tokens. Done 2026-12-21: the pure move commit `6b52a4ea` shows 1244 rename entries at 100 percent similarity, and `git ls-files | grep -v '^specs/' | grep -ciE 'oldname|fork'` prints 0.
- [x] T006 Update all path references in code, scripts, workflows, docs, feature catalog and playbook entries mechanically. Verify: rg old paths returns only reviewed exceptions. Done 2026-12-21: the map-driven updater rewrote build, catalog, docs, app source, test, data, index and registry references across commits `2dfa3a45` to `c6b56cbf` with zero protected-token conflicts, and the final dry run lists only the 8 reviewed excluded files. The first gate pair caught the veil provenance registry still naming old paths, fixed in `c6b56cbf`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T007 Run four checkers and 119 tests plus README image and set checks. Verify: checkers hold baselines. Done 2026-12-21: convention `violations=0`, catalog `entries=264 anchors=1138 violations=0`, playbook `scenarios=264 violations=0`, README images `RESULT: PASS` with `stale=0`, `check_set.py` passes both sets, and the checker unit tests print `Ran 119 tests` and `OK`.
- [x] T008 Build app and previews and run full filtered and unfiltered tests. Verify: build prints ok and both gates exit 0 equal counts. Done 2026-12-21: the closing build at head `c6b56cbf` prints the ok line `ok ... signature, com.oldname.app, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata` and `build exit=0` in `scratch/build.log`, after the README images checker printed `RESULT: PASS` with `stale=0`. both gates print `Test run with 3883 tests in 334 suites passed` with `gate exit=0` (seconds=68 and seconds=67), equal counts above the 3125 floor and no failure line, in `scratch/gate1.log` and `scratch/gate2.log`. Previews and the unfiltered full test run were not exercised, the dispatched brief defines the child gate as the build plus two filtered gate runs, see the implementation summary deviations.
- [x] T009 Run land-116 path expression, NUL-safe symlink scan and strict validation. Verify: path scan prints 0, broken=0 and validate prints RESULT: PASSED. Done 2026-12-21: the path scan prints 0, the NUL-safe symlink scan prints `broken=0`, and strict validation prints exactly one `RESULT: PASSED` with 0 errors and 0 warnings.
- [x] T010 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-21: strict validation prints exactly one `RESULT: PASSED` with 0 errors and 0 warnings.
- [x] T011 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-21: `scratch/done-check.log` records all seven legs OK and ends `RESULT: PASS`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains Observed 2026-12-21: T001 to T011 all carry observed output and no blocked task exists.
- [x] Every requirement verification command ran and its observed output is recorded Observed 2026-12-21: R-001 to R-007 evidence sits in the task notes, `scratch/` and `acceptance-criteria.md`.
- [x] Both gate runs passed with zero failures and equal counts at or above baseline Observed 2026-12-21: both gates print `Test run with 3883 tests in 334 suites passed` with `gate exit=0` (seconds=68 and seconds=67), equal counts above the 3125 floor and no failure line, in `scratch/gate1.log` and `scratch/gate2.log`.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED` Observed 2026-12-21: `scratch/done-check.log` records all seven legs OK and ends `RESULT: PASS`. strict validation prints exactly one `RESULT: PASSED` with 0 errors and 0 warnings.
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

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded Observed 2026-12-21: child 001 closed with its build, both gates, done-check and strict validation green at head `e9344043`, and the four checker baselines are recorded in the child 001 implementation summary.
- [x] CHK-102 [P0] Inventory rows and compatibility map rows for this child match the tree at head Observed 2026-12-21: the inventory and compatibility map were checked against the live tree and the map was generated from it, which is why the live counts 1244 and 230 replace the planning counts 1119 and 118, see the spec deviation note.
- [x] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit Observed 2026-12-21: `scratch/path-rename-map.tsv`, `scratch/symlink-target-map.tsv` and `scratch/path-rename-parity.md` exist before the first edit, with the generator and apply scripts beside them.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id Observed 2026-12-21: the convention checker prints `violations=0` and no new comment names a packet, task, requirement or acceptance id.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon Observed 2026-12-21: the convention checker prints `violations=0` and no commit this child adds an em dash or a semicolon to new prose.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style Observed 2026-12-21: the edits follow the repository's existing style and the sk-code workflow doctrine, minimal diffs inside the named paths.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded Observed 2026-12-21: every requirement verification command ran and its output is recorded in the task notes and `acceptance-criteria.md`.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline Observed 2026-12-21: both gates print `Test run with 3883 tests in 334 suites passed` with `gate exit=0` (seconds=68 and seconds=67), equal counts above the 3125 floor and no failure line, in `scratch/gate1.log` and `scratch/gate2.log`.
- [x] CHK-122 [P0] All 119 checker tests pass from `scripts/checks` Observed 2026-12-21: `python3 -I -m unittest discover -s scripts/checks -p 'test_*.py'` prints `Ran 119 tests` and `OK`.
- [x] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines Observed 2026-12-21: the token export suite prints `Test run with 5 tests in 1 suite passed` after the locator fixes, the veil provenance suite prints `Test run with 4 tests in 1 suite passed` after the registry fix, and the design-system manifest and convention suites run inside both gates.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator Observed 2026-12-21: `scratch/manual.md` holds the operator and installed-app rows unticked with reasons.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log Observed 2026-12-21: no secret, real email address, real colleague name or private meeting content appears in any tracked file this child touched; fixture data stays invented.
- [x] CHK-131 [P0] No push and no install happen in the lane Observed 2026-12-21: no push and no install ran; the build staged only into the lane cache.
- [x] CHK-132 [P0] Remote contracts, licence text and historical evidence stay exact under the compatibility map Observed 2026-12-21: `THIRD-PARTY-NOTICES`, `app/NOTICE`, the changelogs and the historical references stay byte-identical, listed as reviewed exclusions in the final updater dry run.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated Observed 2026-12-21: the catalog pass updated 265 pages, the docs pass 127 documents, and the hand passes updated the design-system data files, screenshot indexes, package READMEs, skill references and the veil registry, with all four checkers at baseline.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned Observed 2026-12-21: spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned, with the derived metadata regenerated so the validator passes.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED` Observed 2026-12-21: strict validation prints exactly one `RESULT: PASSED` with 0 errors and 0 warnings.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change Observed 2026-12-21: every commit touches only this child's folder, the app paths its plan names and the screenshot indexes, verified per commit.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets Observed 2026-12-21: all evidence lives under `PKT/scratch/`, which is gitignored, and no secret appears in it.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
