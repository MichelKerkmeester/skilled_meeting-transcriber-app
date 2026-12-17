---
title: "Goal: Code conventions in the app sources N to W"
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
    packet_pointer: "system/010-app-fork-improvements/019-app-sources-n-w"
    last_updated_at: "2026-12-07T13:00:00Z"
    last_updated_by: "scaffold"
    recent_action: "Logged the built phase of 2026-12-07: landing 1 in the working tree, not committed"
    next_safe_action: "Commit and push on the operator's go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Code conventions in the app sources N to W

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Convert the headers, sections and comments of the 108 files of the app target whose file names start with n to w to the sk-code conventions with no logic change, as one commit on `main`.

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

- [ ] `python3 -I muesli-app/fork/conversion/logic_diff.py --repo . --base "$(cat scratch/commit.txt)~1" --head "$(cat scratch/commit.txt)" --path muesli-app/native --path muesli-app/scripts | tail -n 1` prints `logic_changes=0 files_checked=108`, with `scratch/commit.txt` of this phase
- [x] `python3 -I muesli-app/fork/conversion/convention_check.py` over the 108 files of this phase prints `violations=0`. Observed 2026-12-07 on the tree after landing 1: `violations=0`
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
| Built in the tree | Done 2026-12-07 | 108 files changed, not staged, not committed, not installed |
| Logic proof | Done | `logic_changes=0 files_checked=108` in the work copy and on the tree after landing 1 |
| Checker | Done | `violations=0` over `scratch/files.txt` in the work copy and on the tree after landing 1. Whole app `violations=562`, down from 707 |
| Delta | Done | `delta=same files=68` before the edits and after landing 1 |
| Gate | Done | After landing 1: `Test run with 906 tests in 43 suites passed after 22.883 seconds.`, `gate exit=0`, same 904 test names |
| Second reader | Done | 13 rows for 13 slices, 62 items judged `same`, every control caught |
| Build | Done | `build exit=0` and the `ok` line after landing 1 |
| Gate review | Done | One Opus worker, read-only, over the diff of landing 1: `COMMENTED`, P0 0, P1 0, 6 P2. 3 fixed through landing 2, 3 accepted as fact |
| Landing 2 | Done | Comments only, 3 files and 9 lines: one misspelled label, seven labels to `OPEN ROUTER` and one article. `codex` read all nine as `same`, control caught. After it: `logic_changes=0 files_checked=108`, `violations=0`, `delta=same files=68`, gate 906 tests in 43 suites with the same 904 names, `build exit=0` with the `ok` line |
| Final checks | Done | From the tree after landing 1: license guard 0, 0 added lines with a spec id or phase number, 0 changed lines with a mail address, only the 110 paths of `scratch/commit-paths.txt` changed and nothing staged |
| Review | Done | Part `013-phase-reviews-pt-12`, in a scratch clone with the links inside the clone only. Two lineages, three iterations each, both on the first attempt. Verdict FAIL from the `coverage` gate, P0 0, P1 0, P2 0. The clone is deleted and the four links of this repository are unchanged |
| Commit | Open | Waits for the operator's go-ahead |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Worker ceiling | The ceiling of 18 with `go` capped at 3 and `vibe` dispatched first follows the orchestrator rulings. At most 7 writers ran at once |
| Dispatch | 14 write dispatches, all finished: 9 on `vibe`, 3 on `go` and 2 on `devin`. No `429` or `402`, no retry |
| Slice moves | s004 and s012 were planned for `go` and ran on `devin`. s006 was planned for `go` and ran on `vibe`. Every other slice ran on its planned route |
| Long file | `settings-view.swift` (s006) ran on `vibe` in two runs, not on `go` |
| Briefs | 14 briefs for 13 slices, because the long file has one brief per run. The brief carries the label rules of `code-conventions.md` as six short rules, with the unit-comment sentence and more examples of it. The sentence of phase 018 about code names in labels is gone |
| Worktrees | Slice worktrees under `/private/tmp/muesli-fork-019/wt`, so no brief holds the account name. The work copy under the cache |
| Warnings | CHK-012 rests on a recompile of the app target, not a full recompile, by the orchestrator ruling |
| No `devin` edit canary | Its edit shape was proven in phase 018, and both `devin` slices were verified by their diff |
| Delta count | `delta=same files=68`, not 54, since the cleanup commit `efe597a` listed 14 deleted scripts as `only-old` |
| Read slip | The first start of four reads passed slice and control as one argument, so no read started and four empty item files were written. They were removed and the reads started again. No dispatch row came from the slip |
<!-- /ANCHOR:log -->
