---
title: "Tasks: Phase 32: design-pass"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "design pass tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 32: design-pass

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`R` is the design clone `/private/tmp/transcriber-ui-people/repo`. `W` is the work folder `/private/tmp/Skilled Transcriber-032`, which holds the snapshot `pre/tree.tar`, the logs and the patches applied. Both were lost in the reboot of 2026-12-10. `Z` is the durable recovery folder `~/transcriber-recovery/032z`, which holds the rebuilt trees, the recovered tools, the renders and the logs of the zoom proofs.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Snapshot `transcriber-app/`, `references/` and the parent `spec.md` before any change (`W/pre/tree.tar`). Verify: `ls -la W/pre/tree.tar` prints a 44503552 byte file.
- [x] T002 Run the baseline gate in the main cache (`W/gate-before.log`). Verify: the log prints `1535 tests in 125 suites` and `names.sh` prints `missing: 0`. It printed 2 timing issues at a load average of 18.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Apply the People and Dictionary commits (`W/pd.patch`, `git diff --binary d8171b7 c33dcc7` of R). Verify: `git apply --check` exits 0, then `git apply` exits 0.
- [x] T004 Apply the three switch files of `6da9dc3` (`W/sw1.patch`). Verify: both base files `cmp` equal to `c33dcc7` first, and `git apply` exits 0.
- [x] T005 Apply `switches.patch` without its delta hunk (`/private/tmp/transcriber-ui-switches/switches.patch`). Verify: `git apply --check --exclude=transcriber-app/fork/conversion/fork-delta.txt` exits 0, and the `cmp` loop against R prints `same` for all 19 Swift files.
- [x] T006 Add the 13 design-pass lines (`transcriber-app/fork/conversion/fork-delta.txt`). Verify: `diff` against the old file shows 13 added lines and no removed line, `LC_ALL=C sort -c` passes, and `logic_diff.py` output holds every line of the file.
- [x] T007 Correct the stale catalog sentences (`transcriber-app/feature-catalog/dictionary/` and `meetings-library/`). Verify: the strings the entries quote are in `dictionary-view.swift` and `people-view.swift`.
- [x] T008 Correct the stale playbook lines (`transcriber-app/manual-testing-playbook/`). Verify: `rg 'last heard|highlighted row|\*\*Match\*\*|Add correction\*\* (stores|leaves)'` over the playbook prints nothing.
- [x] T009 Re-point the moved line anchors (`/private/tmp/transcriber-cli/bin/fix_anchors3.py`). Verify: it prints `fixed 50 skipped 0`.
- [x] T010 Add one timeline row (`references/history-and-open-items.md`). Verify: `diff` against the snapshot shows one added line.

### Zoom (reopened 2026-12-10)

- [x] T015 Design the rem mechanism (`Z/rem-design.md`, recovered from the design worker's transcript). Verify: ADR-002 records it and its four weaker forms.
- [x] T016 Build the zoom foundation tests first (`zoom.swift`, `theme.swift`, `app-delegate.swift`). Verify: the new suites failed first, then 72 tests passed, and all three mutants were killed.
- [x] T017 Convert the 14 file groups and cap the sheets that outgrow a laptop screen (`transcriber-app/native/sources/native-app/`). Verify: `Z/bin/rem_unwrap_check.py` leaves only intended edits per file.
- [x] T018 Apply the approved People UI patch, then convert the deferred speaker files (`people-view.swift`, `person-voice-detail-view.swift`, `meeting-speaker-assignment-view.swift` and two more). Verify: the replayed patch `Z/people2.patch` has 554 lines and 4 files, +313 and -62, as recorded, and `speaker-surface-state-tests.swift` equals the main tree.
- [x] T019 Write the zoom docs and bookkeeping (`app-shell/zoom.md` in the catalog and the playbook, `USER-GUIDE.md`, `features.tsv`, `markers.json`, `fork-delta.txt`, the design system, one timeline row). Verify: the playbook checker prints `violations=0`.
- [x] T020 Add the five non-global zoom suites to `TEST_FILTERS` (`scripts/fork.sh`). Verify: the gate prints 130 suites, and `bash -n` and shellcheck exit 0.
- [x] T021 Correct the catalog lines the People UI patch made stale (`name-a-speaker.md`, `speaker-name-suggestions.md`, `voice-samples.md`, `app-menus.md`) and refresh the anchors (`Z/bin/fix_anchors3.py`). Verify: it prints `fixed 11 skipped 0`, then `fixed 0 skipped 0`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T011 Run the final gate in the main cache (`W/gate-after.log`). Verify: `Test run with 1535 tests in 125 suites passed`, `exit=0`, and `names.sh` prints `baseline names: 1547 missing: 0`.
- [x] T012 Build the app (`scripts/fork.sh build`, `W/build.log`). Verify: the log ends with the `ok` line and `exit=0`.
- [x] T013 Run the checkers (`transcriber-app/fork/conversion/`). Verify: `convention_check.py` prints `violations=0`, `check_playbook_scenarios.py` prints `violations=0`, and `check_catalog_anchors.py` prints `violations=1`, the same agent terminal line the snapshot prints.
- [x] T014 Record and prove the patch (`scratch/032.files`, `scratch/032.patch`). Verify: `git apply -R --check scratch/032.patch` exits 0, and the patch applied to the snapshot leaves `mismatches=0` over the 73 listed files. Superseded by T029 (ADR-003).

### Zoom verification, redone after the reboot

- [x] T022 Rebuild the pre-zoom tree (`Z/prezoom`, tags `pre032`, `prezoom`, `prezoom-people2`). Verify: the pre-image blob ids of the 72 existing files of the old `032.patch` all match (`ok=72 new=1 bad=0`), and against the main tree only zoom, People UI and doc files differ (`Z/prezoom-vs-main.txt`).
- [x] T023 Render the pre-zoom tree with the People UI patch at 100 percent and the main tree at 100, 67, 150 and 200 percent (`Z/renders/`). Verify: `compare-renders.py baseline-p-100 final-100` prints `compared 34 common files (34 byte-identical), 0 problems`.
- [x] T024 Run the process-wide zoom suite with a synthetic home (`Z/logs/global-zoom.log`). Verify: `Test run with 8 tests in 1 suite passed`.
- [x] T025 Run the gate in the recovery cache (`Z/logs/gate-main.log`, `gate-main-2.log`). Verify: 1575 tests in 130 suites, the only issue the known flake at `speaker-cross-process-tests.swift:68`, which passes alone (`Z/logs/xproc-alone.log`, 6 tests passed), and `names.sh` prints `baseline names: 1547 missing: 0 new: 343`.
- [x] T026 Check the order-dependent failure at `window-appearance-tests.swift:295` (`Z/logs/window-subset-1.log` to `-3.log`). Verify: the eight-suite subset that failed in the People UI clone passes the line in 3 of 3 runs, and both full gates pass it.
- [x] T027 Build the app (`TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-032 bash scripts/fork.sh build`, `Z/logs/fork-build.log`). Verify: the log ends with the `ok` line (signature, fork settings, fork markers, Shortcuts metadata) and `exit=0`. It staged to the cache and installed nothing.
- [x] T028 Run the checkers. Verify: `convention_check.py` prints `violations=0`, the playbook checker `violations=0`, and the catalog checker only the `agent-terminal` line.
- [x] T029 Regenerate and prove the patch (`scratch/032.patch`, `scratch/032.files`, 207 files). Verify: applied to the rebuilt snapshot it leaves `files=207 differing=0` and a whole-tree comparison of 0, and `git apply -R --check` on the main tree exits 0 (`Z/logs/patch-proof.txt`).
- [x] T030 Run the review leg and triage it (`scratch/review-032.md`). The brief replaced the Opus review with ten DeepSeek V4.1 Flash max slices through Pi plus the reviewer's own read of the 1302-line non-rem residual. Verify: every finding has a verdict, the held P1 and the small held P2 are fixed, and each new test fails under a mutant (16 mutants, all caught; `Z/review/out/mut-*.log`). The review file has 40 rows (some cover several findings): 12 held and fixed (1 P1, 11 P2), 6 P2 held and left open, 22 not held.
- [x] T031 Re-run the proofs after the review fixes. Verify: gate `1586 tests in 132 suites passed`, `baseline names: 1547 missing: 0 new: 356` (`Z/logs/gate-review-final-2.log`; the first run hit the timing test at `speaker-sources-refresh-tests.swift:158`, which passes alone); process-wide suite `9 tests passed`; 100 percent renders `34 byte-identical` against a baseline rendered in the same run (`Z/logs/compare-100-review-samerun.txt`); `fork.sh build` ends with its `ok` line (`Z/logs/fork-build-review.log`); patch regenerated to 209 files with `differing=0` and `git apply -R --check` exit 0 (`Z/logs/patch-proof-review.txt`).
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] `validate.sh --strict` prints `RESULT: PASSED` for this packet and the parent
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Decisions**: See `decision-record.md`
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

A blocked task stays `[B]` with its reason, and the packet does not close.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: REQ-001 to REQ-007 in `spec.md` §4.
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: `plan.md` §4.
- [x] CHK-003 [P1] Dependencies identified and available. Evidence: R at `6da9dc3` and `switches.patch` present, T003 to T005.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Every design-pass Swift file equals the design clone. Evidence: T005, `same` for all 19 files.
- [x] CHK-011 [P0] `convention_check.py transcriber-app` prints `violations=0`. Evidence: T013, `files=901 skipped=12 violations=0`.
- [x] CHK-012 [P1] `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh` exit 0. Evidence: `BASH_N_OK`, `shellcheck_exit=0`.
- [x] CHK-013 [P1] The delta list keeps all 90 earlier lines. Evidence: T006.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The gate passes. Evidence: T011, `1535 tests in 125 suites passed`, `missing: 0`.
- [x] CHK-021 [P0] The build ends ok. Evidence: T012.
- [x] CHK-022 [P1] The patch reverses cleanly. Evidence: T014, `reverse_check_exit=0`.
- [x] CHK-023 [P1] The playbook checker passes. Evidence: T013, `scenarios=262 entries=262 violations=0`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No meeting content, `config.json`, `local-settings.json` or app data folder was read or changed. Evidence: `scratch/032.files` lists only source, doc and reference files.
- [x] CHK-031 [P0] Nothing was installed and Skilled Transcriber was not started or quit. Evidence: only `fork.sh build` ran, which stages to the cache.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks agree on the scope. Evidence: the file list of `spec.md` §3 matches `scratch/032.files`.
- [x] CHK-041 [P1] No code comment carries a task, phase or spec id. Evidence: the Swift files equal the gated clone, and `convention_check.py` passes.
- [x] CHK-042 [P2] The timeline row is added. Evidence: T010.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Phase records live in `scratch/`. Evidence: `scratch/032.files`, `scratch/032.patch`, `scratch/state.md`.
- [x] CHK-051 [P1] Temporary work stays outside the repository, in W. Evidence: `git status` shows no file under W's names in the tree.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-10
<!-- /ANCHOR:summary -->

---
