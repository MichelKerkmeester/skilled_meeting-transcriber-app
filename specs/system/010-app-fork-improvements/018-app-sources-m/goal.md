---
title: "Goal: Code conventions in the app sources M"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/018-app-sources-m"
    last_updated_at: "2026-12-07T12:00:00Z"
    last_updated_by: "doc-update"
    recent_action: "Logged the built phase, the review and the second landing of 2026-12-07"
    next_safe_action: "Commit and push on the operator's go-ahead"
    blockers:
      - "The commit waits for the operator's go-ahead"
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 96
    open_questions: []
    answered_questions: []
---
# Goal: Code conventions in the app sources M

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Convert the headers, sections and comments of the 106 files of the app target whose file names start with m to the sk-code conventions with no logic change, as one commit on `main`.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The commit changes comments and blank lines only. Code tokens, string literals, identifiers, declaration order, file names and license lines stay byte-identical |
| D2 | The mechanical layer comes from `apply_mechanical.py`. The swarm does the judgement layer in file-disjoint slices of a work copy, and a worker runs no shell command |
| D3 | Workers run on the routes named in the orchestration and delegation section of `plan.md`. No LLM Gateway |
| D4 | The tree is the source. The phase lands with `land` and ends with a commit and push, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `python3 -I muesli-app/fork/conversion/logic_diff.py --repo . --base "$(cat scratch/commit.txt)~1" --head "$(cat scratch/commit.txt)" --path muesli-app/native --path muesli-app/scripts | tail -n 1` prints `logic_changes=0 files_checked=106`, with `scratch/commit.txt` of this phase
- [x] `python3 -I muesli-app/fork/conversion/convention_check.py` over the 106 files of this phase prints `violations=0`. Observed 2026-12-07 on the tree after landing 2: `violations=0`
- [x] `python3 -I muesli-app/fork/conversion/logic_diff.py` in folder mode, from the upstream base to `muesli-app` with `--expect muesli-app/fork/conversion/fork-delta.txt`, ends with a line that starts with `delta=same`
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with the test and suite counts that phase 013 recorded as its baseline
- [x] `bash scripts/fork.sh build` ends with its `ok` line
- [ ] After the operator's go-ahead for this phase, `git status --short -- muesli-app scripts/fork.sh` prints nothing and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-06 with operation `phase-add`, from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Built in the tree | Done 2026-12-07 | 106 files changed, not staged, not committed, not installed |
| Logic proof | Done | `logic_changes=0 files_checked=106` in the work copy, and on the tree after landing 1 and after landing 2 |
| Checker | Done | `violations=0` over `scratch/files.txt` in the work copy and directly on the tree after landing 2. Whole app `violations=707`, down from 831 |
| Delta | Done | `delta=same files=54` before the edits, after landing 1 and after landing 2 |
| Gate | Done | After landing 2: `Test run with 906 tests in 43 suites passed after 22.584 seconds.`, `gate exit=0`, same 904 test names |
| Second reader | Done | 19 rows for 19 slices, 45 items judged `same`, every control caught |
| Build | Done | `build exit=0` and the `ok` line, after landing 1 and after landing 2 |
| Review | Done | Part `013-phase-reviews-pt-11`, two lineages, three iterations each on the first attempt, verdict FAIL from the `coverage` gate, P0 0, P1 0, P2 2. Gate review `COMMENTED`, 4 P2. Triage in `scratch/review-triage.txt`: 6 distinct P2, 4 fixed and 2 accepted |
| Second landing | Done | `land "app-sources-m-review-fixes"` printed `tree-ok`: 11 files, 52 lines, comments only. The fix worktree printed `logic_changes=0 files_checked=11` and `violations=0`. The `s000` read judged 1 item `same` and caught its control |
| Final checks | Done | From the tree after landing 2: license guard 0, second tool pass `changed=0`, 0 added lines with a spec id or phase number, 0 changed lines with a mail address, only the 108 paths of `scratch/commit-paths.txt` changed and nothing staged |
| Commit | Open | Waits for the operator's go-ahead |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Worker ceiling | The ceiling of 18 with `go` capped at 3 and `vibe` dispatched first follows the orchestrator rulings of phase 017. At most 10 workers ran at once |
| Dispatch | 25 write dispatches, all finished: 16 on `vibe`, 6 on `go` and 3 on `devin`. No `429` or `402`, no retry |
| Slice moves | s004, s008 and s012 were planned for `go` and ran on `devin`. Every other slice ran on its planned route |
| Long file | `muesli-controller.swift` ran on `vibe` in six runs, not on `go`. Each run read its own 2,600 lines |
| Briefs | 25 briefs for 19 slices, because the two long files have one brief per run. The brief gained three sentences: keep a comment that gives a unit, a value or a limit, copy a label's words letter by letter, and a code name in a label keeps its spelling |
| Worktrees | Slice worktrees under `/private/tmp/muesli-fork-018/wt`, the work copy under the cache |
| Orchestrator edits | Three comment edits inside slice worktrees before their read, in `muesli-controller.swift`, `meeting-participants-view.swift` and `meeting-exporter.swift` |
| s005 | Read twice, because the orchestrator numbered one label after the first read. The row is the second read |
| Warnings | CHK-012 rests on a recompile of the app target, not a full recompile, by the orchestrator ruling of phase 017 |
| Gate rerun | The first gate run on the work copy had an incomplete log and was run again |
| Two landings | The second came after the reviews. Four P2 findings were fixed, though the task names P0 and P1 |
| Orchestrator edits after the review | The orchestrator rewrote 47 worker labels by script and made four more comment edits itself. Record: `scratch/orchestrator-edits.txt` |
| Deleted-comment count | The review target text said nine deleted comments. The count is 8 |
| Review report | `synthesis-closeout.cjs` did not run. The orchestrator ran the merge and the verdict script and wrote the review report by hand, as in phases 016 and 017 |
| Brand words | Labels such as `ICLOUD`, `COREML` and `OPENAI` stay in capitals, as in phases 016 and 017. A question for the operator |
| `.github/` folder | An untracked `.github/` folder appeared at the repository root during the run. This run did not write it or read it, and it is not in `scratch/commit-paths.txt` |
<!-- /ANCHOR:log -->
