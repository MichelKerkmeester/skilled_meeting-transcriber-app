---
title: "Acceptance Criteria: Phase 16: core-cli-scripts"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "core cli scripts acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/016-core-cli-scripts"
    last_updated_at: "2026-12-07T08:00:00Z"
    last_updated_by: "doc-update"
    recent_action: "Recorded the review and the reworded license guard"
    next_safe_action: "Commit and push on the operator's go-ahead, then mark AC-002, AC-005 and AC-006"
    blockers:
      - "AC-002, AC-005 and AC-006 need the commit, which waits for the operator's go-ahead"
      - "The fork README row of this phase names 42 license lines, a count no recorded command prints"
    key_files:
      - "scratch/proof.txt"
      - "scratch/reader.tsv"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-016-core-cli-scripts"
      parent_session_id: null
    completion_pct: 85
    open_questions:
      - "Fork README row: keep the count 42, or state the 27 lines the guard word list finds?"
      - "Header tool: it capitalizes a command that starts a comment line. Exempt such lines before phase 017?"
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 16: core-cli-scripts

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/016-core-cli-scripts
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
| AC-001 | REQ-001 | Given the 170 files of this phase, When the convention check runs on the tree after the phase, Then it reports no violation | `python3 -I "$K/convention_check.py" muesli-app --scope specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt \| tail -n 1` prints `violations=0` Observed 2026-12-07 on the tree after `land`: `violations=0` | Met | - |
| AC-002 | REQ-002 | Given the commit of this phase, When every changed code file is compared with comments and whitespace stripped, Then no file differs | `python3 -I "$K/logic_diff.py" --repo "$PWD" --base "$(cat specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/commit.txt)~1" --head "$(cat specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/commit.txt)" --path muesli-app/native --path muesli-app/scripts \| tail -n 1` prints `logic_changes=0 files_checked=170` Not observed yet: the command reads `scratch/commit.txt`, which the commit task writes. Before the commit, the same tool in worktree mode, `logic_diff.py --repo . --base HEAD --worktree --path muesli-app/native --path muesli-app/scripts`, printed `logic_changes=0 files_checked=170` on 2026-12-07 | Unmet | - |
| AC-003 | REQ-003 | Given the tree and the upstream base, When the delta check runs, Then it lists the recorded files and no other | `delta_check \| tail -n 1` prints a line that starts with `delta=same` Observed 2026-12-07 before the edits and after `land`: `delta=same files=54` | Met | - |
| AC-004 | REQ-004 | Given the tree after the phase, When the whole list and the build run, Then both pass with the baseline counts | `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`, and the last line of `bash scripts/fork.sh build` starts with `ok` Observed 2026-12-07 from the tree: `Test run with 906 tests in 43 suites passed` and `gate exit=0`, and the list of passed test names equals the baseline list, so `scratch/gate-names-diff.txt` is empty. The last line of `~/Library/Caches/muesli-fork/build-last.log`, written at 07:26, reads `ok    ~/Library/Caches/muesli-fork/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers` | Met | - |
| AC-005 | REQ-005 | Given the commit of this phase, When its removed lines, which include the old form of every changed line, are searched for license and provenance words, Then none is found | `git show "$(cat specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/commit.txt)" -- muesli-app/native muesli-app/scripts \| grep -E '^-' \| grep -vE '^--- (a/\|/dev/null)' \| grep -ciE 'copyright\|licen[sc]e\|vendored from\|adapted from\|ported from\|generated by\|swift-tools-version'` prints 0 Not observed yet: it needs the commit. The operator answered `Count removed or changed lines` on 2026-12-07 and the row was reworded to it. Before the commit the same guard printed 0 on `git diff HEAD -- muesli-app/native muesli-app/scripts` in the tree and 0 on the commit `land` made in the work copy. With the word list of the guard the 170 files hold 27 such lines at `HEAD`, and all 27 are in the tree byte for byte. The count 42 of `scratch/proof.txt` comes from a wider word list that is not on record | Unmet | - |
| AC-006 | REQ-006 | Given the commit of this phase, When its files are listed, Then each is in the phase's list, the fork README or the timeline | `git show --name-only --format= "$(cat specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/commit.txt)" \| sed 's#^muesli-app/##' \| grep -vxFf specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt \| grep -vcE '^(fork/README.md\|references/history-and-open-items.md)$'` prints 0 Not observed yet: it needs the commit. Before the commit the same filter over `git status --short -- muesli-app` printed 0 on 2026-12-07 | Unmet | - |
| AC-007 | REQ-007 | Given the review part of this phase, When its summary is read, Then it lists two lineages with three iterations each and a verdict | `review-report.md` of the new part in `specs/system/013-phase-reviews/review/` names a verdict and the merged counts Observed 2026-12-07 in `013-phase-reviews-pt-09`: `fanout-attribution.md` lists `go` and `vibe` with three iterations each, and `review-report.md` names the verdict FAIL with P0 0, P1 0 and P2 3. The verdict comes from the `scope` and `coverage` gates, not from a finding. No P0 and no P1 holds. Each finding is answered in `scratch/review-triage.txt`, and the one fix is in the working tree. `orchestration-summary.json` is the one of the last `vibe` run, and `attempt-1/orchestration-summary.json` lists `go` | Met | - |
| AC-008 | REQ-008 | Given the slices of this phase, When the record of the second reader is read, Then every slice has a row, every read caught its control and every reworded comment was judged `same` or went back to its original wording | `wc -l < specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/reader.tsv` equals `wc -l < specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/slices.tsv`, and `awk -F'\t' '($8!="none" && $8!="clean" && $8!="reread" && $8!="restored") \|\| ($8!="none" && $7!="changed")' specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/reader.tsv \| wc -l` prints 0 Observed 2026-12-07: 12 rows equal 12 slices, and the check prints 0 | Met | - |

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

**Closeable:** Not yet. The phase is built in the working tree on 2026-12-07 and is not committed.

Five rows are Met on 2026-12-07: AC-001, AC-003, AC-004, AC-007 and AC-008. Three rows wait for the commit, which waits for the operator's go-ahead: AC-002, AC-005 and AC-006. The operator ruled on the license guard and on the review route on 2026-12-07, and both rows follow the answers. No row is waived.
<!-- /ANCHOR:closure -->
