---
title: "Acceptance Criteria: Phase 25: upstream-update"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "upstream update acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/025-upstream-update"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 025 records in the recB lane on 2026-12-18"
    next_safe_action: "None: superseded by 076-retire-upstream-repin, records closed"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-025-upstream-update"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 25: upstream-update

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/025-upstream-update
**Level:** 2
**Status:** Met
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a synthetic upstream with one file of each kind, When the tool merges it into a synthetic tree, Then each kind is handled as the contract states | `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_upstream*.py' 2>&1 \| tail -n 1` prints `OK`. Observed: `Ran 28 tests`, `OK` | Met | - |
| AC-002 | REQ-002 | Given a tree with a `fork/` folder and a removed path, When the tool runs, Then nothing outside the tree changes and both stay untouched | The tests `test_writes_stay_inside_tree` and `test_fork_folder_untouched` pass. Observed: Both tests pass in that run | Met | - |
| AC-003 | REQ-003 | Given this repository, When `repin` runs to the current base and on a dirty tree, Then it exits 0 and 2 and changes no file | The two runs of `tasks.md` print `Already at v0.8.6.` with `exit=0` and `exit=2`, and `git status --short` is unchanged. Observed: In a scratch clone with the phase files committed: `Already at v0.8.6.` `exit=0`, then `exit=2`, no file changed. Here `repin` refuses with `exit=2` until the commit | Met | - |
| AC-004 | REQ-004 | Given a scratch copy of this repository, When `repin` runs to an older tag, Then the rehearsal prints a report and this repository is unchanged | `specs/system/010-app-fork-improvements/025-upstream-update/scratch/rehearsal.txt` holds the report and the exit line. Observed: `scratch/rehearsal.txt`: `conflicts=104`, `exit=1`, `real repository untouched` | Met | - |
| AC-005 | REQ-005 | Given a merged copy with one upstream hunk removed, When the fidelity check runs, Then it fails and names the file | The test `test_fidelity_catches_lost_change` passes. Observed: Passes. The end-to-end run also shows a mangled new file failing the check | Met | - |
| AC-006 | REQ-006 | Given the edited script, When six functions are compared with the commit before and the build runs, Then they are identical and the build ends with the same `ok` line | The byte check prints 0 and the last line of `bash scripts/fork.sh build` ends with `fork settings, fork markers`. Observed: Only `verify_app` differs, by the comment line of REQ-011. Build line ends `fork settings, fork markers` | Met | - |
| AC-007 | REQ-007 | Given the fork README and the user guide, When they are read, Then the procedure and the pointer are there | `grep -c '\-\-resume' transcriber-app/fork/README.md` prints 1 or more and `grep -c 'fork.sh repin' USER-GUIDE.md` prints 1 or more. Observed: 5 and 1 | Met | - |
| AC-008 | REQ-008 | Given the review part of this phase, When its summary is read, Then it lists two lineages with three iterations each and a verdict | `review-report.md` of the new part in `specs/system/013-phase-reviews/review/` names a verdict and the merged counts. Observed: `review-report.md` of part `013-phase-reviews-pt-19`: FAIL, 0 P0, 2 P1, 18 P2, both P1 fixed | Met | - |
| AC-009 | REQ-009 | Given an upstream that cannot be reached, When `status` runs, Then it prints the `upstream  unknown` line and exits 0. The operator moved this item here from phase 014 on 2026-12-06 | `GIT_ALLOW_PROTOCOL=file bash scripts/fork.sh status; echo "exit=$?"` prints a line that starts with `upstream  unknown` and then `exit=0`. Observed: `upstream  unknown: could not list release tags (offline?)`, `exit=0` | Met | - |
| AC-010 | REQ-010 | Given a compared folder whose pin file sits under `fork/`, When `logic_diff.py` runs in folder mode, Then it applies the remove list and the delta file holds no line for a removed path. The operator moved this item here from phase 014 on 2026-12-06 | The test `test_folder_mode_finds_pin_file_under_fork` passes, `grep -c '^only-old skills/' transcriber-app/fork/conversion/fork-delta.txt` prints 0 and `delta_check \| tail -n 1` starts with `delta=same`. Observed: Test passes, 0 lines, `delta=same files=56` | Met | - |
| AC-011 | REQ-011 | Given the edited script, When `verify_app` is compared with the commit before, Then only its stale comment line changed. The operator moved this item here from phase 014 on 2026-12-06 | `grep -c 'or the patch did not land' scripts/fork.sh` prints 0 and the diff of `verify_app` against `HEAD` in T025 counts 2 changed lines. Observed: 0 matches, 2 changed lines | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Closed on 2026-12-18 in the recB lane as superseded.

All eleven rows are Met on 2026-12-09 with evidence from the final state. AC-003 was observed in a scratch clone, because the command refuses uncommitted work in this repository. The work landed as commit 9fb527b7 on 2026-12-09, which 026-conversion-install tasks.md T001 records as an ancestor of HEAD that day.

The packet is superseded by 076-retire-upstream-repin, which retired the flow on the operator's decision of 2026-12-14. At the recB head `grep -nE 'repin|UPSTREAM\.json|upstream_merge' scripts/fork.sh` prints nothing, `scripts/fork.sh:589-592` dispatches only `status`, `build` and `install`, `app/fork/conversion/` holds only the four checkers, their tests, `exclusions.txt` and the README, and `app/fork/README.md:185-187` carries "UPSTREAM AS AN IDEAS REFERENCE" instead of the procedure. The rows stay Met because they record what was observed on 2026-12-09. The retirement is recorded in `decision-record.md` ADR-001. The gitignored `scratch/` folder (`.gitignore:41`) is absent from a fresh clone by design, so the observed values live in the rows above.
<!-- /ANCHOR:closure -->
