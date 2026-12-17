---
title: "Acceptance Criteria: Phase 20: test-sources"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "test sources acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/020-test-sources"
    last_updated_at: "2026-12-07T15:30:00Z"
    last_updated_by: "implement-session"
    recent_action: "Recorded the build of landing 1 and the fixes of landing 2: four rows Met"
    next_safe_action: "Commit on the operator's go-ahead"
    blockers:
      - "AC-002, AC-005 and AC-006 need the commit, which waits for the operator's go-ahead"
      - "AC-007 waits for the outcome of the review part"
    key_files:
      - "scratch/proof.txt"
      - "scratch/reader.tsv"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-020-test-sources"
      parent_session_id: null
    completion_pct: 85
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 20: test-sources

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/020-test-sources
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-07
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the 247 files of this phase, When the convention check runs on the tree after the phase, Then it reports no violation | `python3 -I "$K/convention_check.py" muesli-app --scope specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt \| tail -n 1` prints `violations=0` Observed 2026-12-07 on the tree after landing 1: `violations=0` over the 247 files. The checker over the whole app prints `violations=0`, down from 562. The fix worktree of landing 2 printed `violations=0` | Met | - |
| AC-002 | REQ-002 | Given the commit of this phase, When every changed code file is compared with comments and whitespace stripped, Then no file differs | `python3 -I "$K/logic_diff.py" --repo "$PWD" --base "$(cat specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt)~1" --head "$(cat specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt)" --path muesli-app/native --path muesli-app/scripts \| tail -n 1` prints `logic_changes=0 files_checked=247` Not observed yet: the command reads `scratch/commit.txt`, which the commit task writes. Before the commit, the same tool in worktree mode on the tree, `logic_diff.py --repo . --base HEAD --worktree --path muesli-app/native --path muesli-app/scripts`, printed `logic_changes=0 files_checked=247` on 2026-12-07 after landing 1 | Unmet | - |
| AC-003 | REQ-003 | Given the tree and the upstream base, When the delta check runs, Then it lists the recorded files and no other | `delta_check \| tail -n 1` prints a line that starts with `delta=same` Observed 2026-12-07 before the edits and after landing 1: `delta=same files=68` | Met | - |
| AC-004 | REQ-004 | Given the tree after the phase, When the whole list and the build run, Then both pass with the baseline counts | `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`, and the last line of `bash scripts/fork.sh build` starts with `ok` Observed 2026-12-07 from the tree after landing 1: `Test run with 906 tests in 43 suites passed after 24.605 seconds.` and `gate exit=0`, and the list of 904 passed test names equals the baseline list, so `scratch/gate-names-diff.txt` is empty. The build printed `build exit=0` and its last line starts with `ok` and names `fork settings`. The gate and the build after landing 2: the gate printed `Test run with 906 tests in 43 suites passed after 21.666 seconds.`, `gate exit=0`, the same 904 test names and 948 `passed after` lines and the build printed `build exit=0` and the same `ok` line | Met | - |
| AC-005 | REQ-005 | Given the commit of this phase, When its removed lines, which include the old form of every changed line, are searched for license and provenance words, Then none is found | `git show "$(cat specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt)" -- muesli-app/native muesli-app/scripts \| grep -E '^-' \| grep -vE '^--- (a/\|/dev/null)' \| grep -ciE 'copyright\|licen[sc]e\|vendored from\|adapted from\|ported from\|generated by\|swift-tools-version'` prints 0 Not observed yet: it needs the commit. Before the commit the same guard printed 0 on the staged diff in the work copy and on the tree diff after landing 1 on 2026-12-07, and a control diff with one changed copyright line printed 1. No comment of the 247 files holds a license or provenance word | Unmet | - |
| AC-006 | REQ-006 | Given the commit of this phase, When its files are listed, Then each is in the phase's list, the fork README or the timeline | `git show --name-only --format= "$(cat specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt)" \| sed 's#^muesli-app/##' \| grep -vxFf specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt \| grep -vcE '^(fork/README.md\|references/history-and-open-items.md)$'` prints 0 Not observed yet: it needs the commit. Before the commit the same filter over `git status --short -- muesli-app` printed 0 on 2026-12-07. After landing 1, `git diff --name-only` holds the 249 paths of `scratch/commit-paths.txt`, the 247 files, the fork README and the timeline, and nothing is staged | Unmet | - |
| AC-007 | REQ-007 | Given the review part of this phase, When its summary is read, Then it lists two lineages with three iterations each and a verdict | `review-report.md` of the new part in `specs/system/013-phase-reviews/review/` names a verdict and the merged counts. Observed 2026-12-07 in part `013-phase-reviews-pt-13`: verdict FAIL from the `coverage` and `scope` gates with P0 0, P1 0 and P2 6. The six are three findings that each lineage wrote once: a sentence of the README row about `// MARK:` lines, the count of 245 files in these docs and history sentences that upstream wrote. The first two are fixed and the third is accepted and asked of the operator (`scratch/review-triage.txt`). `vibe` finished three iterations on the first attempt. The first attempt of `go` was refused by the runner as `stamped_after_completion` and is kept as `attempt-1/`. The second attempt of `go` finished three iterations. The part ran in a scratch clone at `070d27b` with the diff of the 249 paths applied, `compared=249 different=0`. The gate review returned `COMMENTED` with P0 0, P1 0 and 3 P2, and all three were acted on | Met | - |
| AC-008 | REQ-008 | Given the slices of this phase, When the record of the second reader is read, Then every slice has a row, every read caught its control and every reworded comment was judged `same` or went back to its original wording | `wc -l < specs/system/010-app-fork-improvements/020-test-sources/scratch/reader.tsv` equals `wc -l < specs/system/010-app-fork-improvements/020-test-sources/scratch/slices.tsv`, and `awk -F'\t' '($8!="none" && $8!="clean" && $8!="reread" && $8!="restored") \|\| ($8!="none" && $7!="changed")' specs/system/010-app-fork-improvements/020-test-sources/scratch/reader.tsv \| wc -l` prints 0 Observed 2026-12-07: 40 rows equal 40 slices, and the check prints 0. All 8 slice reads caught their control, and `codex` judged all 9 items `same`. 2 reworded comments, in s013 and s036, went back to their original wording on the orchestrator's verdict, so those rows read `restored`. 6 rows read `clean` and 32 read `none` | Met | - |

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

**Closeable:** No. The phase is built and verified in the working tree on 2026-12-07. It is not committed, not pushed and not installed.

Five rows are Met on 2026-12-07: AC-001, AC-003, AC-004, AC-007 and AC-008. Three rows wait for the commit, which waits for the operator's go-ahead: AC-002, AC-005 and AC-006. Each reads `scratch/commit.txt`, which the commit writes. No row is waived.
<!-- /ANCHOR:closure -->
