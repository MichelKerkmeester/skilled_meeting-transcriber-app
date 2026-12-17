---
title: "Goal: Code conventions in the test sources"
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
    packet_pointer: "system/010-app-fork-improvements/020-test-sources"
    last_updated_at: "2026-12-07T15:30:00Z"
    last_updated_by: "implement-session"
    recent_action: "Logged the built phase of 2026-12-07: landings 1 and 2 in the working tree, not committed"
    next_safe_action: "Commit on the operator's go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 85
    open_questions: []
    answered_questions: []
---
# Goal: Code conventions in the test sources

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Convert the headers, sections and comments of the 245 files of the test targets to the sk-code conventions with no logic change, as one commit on `main`.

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

- [ ] `python3 -I muesli-app/fork/conversion/logic_diff.py --repo . --base "$(cat scratch/commit.txt)~1" --head "$(cat scratch/commit.txt)" --path muesli-app/native --path muesli-app/scripts | tail -n 1` prints `logic_changes=0 files_checked=247`, with `scratch/commit.txt` of this phase
- [x] `python3 -I muesli-app/fork/conversion/convention_check.py` over the 247 files of this phase prints `violations=0`. Observed 2026-12-07 on the tree after landing 1: `violations=0`
- [x] `python3 -I muesli-app/fork/conversion/logic_diff.py` in folder mode, from the upstream base to `muesli-app` with `--expect muesli-app/fork/conversion/fork-delta.txt`, ends with a line that starts with `delta=same`. Observed 2026-12-07 after landing 1: `delta=same files=68`
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with the test and suite counts that phase 013 recorded as its baseline. Observed 2026-12-07 after landing 1: 906 tests in 43 suites, `gate exit=0`. After landing 2: `Test run with 906 tests in 43 suites passed after 21.666 seconds.`, `gate exit=0`, the same 904 test names and 948 `passed after` lines
- [x] `bash scripts/fork.sh build` ends with its `ok` line. Observed 2026-12-07 after landing 1: `build exit=0` and the `ok` line. After landing 2: `build exit=0` and the same `ok` line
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
| Built in the tree | Done 2026-12-07 | 247 files changed, not staged, not committed, not installed |
| Logic proof | Done | `logic_changes=0 files_checked=247` in the work copy and on the tree after landing 1 |
| Checker | Done | `violations=0` over `scratch/files.txt` in the work copy and on the tree after landing 1. Whole app `violations=0`, down from 562 |
| Delta | Done | `delta=same files=68` before the edits and after landing 1 |
| Gate | Done | After landing 1: `Test run with 906 tests in 43 suites passed after 24.605 seconds.`, `gate exit=0`, same 904 test names |
| Second reader | Done | 40 rows for 40 slices. 8 reads, 9 items judged `same` by `codex`, every control caught. 2 comments restored on the orchestrator's verdict |
| Build | Done | `build exit=0` and the `ok` line after landing 1 |
| Gate review | Done | One Opus worker, read-only, over the diff of landing 1: `COMMENTED`, P0 0, P1 0, 3 P2. All three acted on: the doc count is fixed in these docs, the `was` line went back to upstream wording and the `Warmup` line was reworded |
| Landing 2 | Done | Comments only, 2 files and 2 lines. `codex` read both as `same`, control caught. Fix worktree `logic_changes=0 files_checked=2`, `violations=0`. Landed diff after it: 247 files, 1,217 lines added and 245 removed. The gate, the build and the other checks after it: the gate printed `Test run with 906 tests in 43 suites passed after 21.666 seconds.`, `gate exit=0`, the same 904 test names and 948 `passed after` lines, the build printed `build exit=0` and the same `ok` line, the tree printed `logic_changes=0 files_checked=247` and `violations=0`, the whole app printed `violations=0`, the delta check printed `delta=same files=68` and the license guard printed 0 |
| Final checks | Done | From the tree after landing 1: license guard 0, 0 added lines with a spec id or phase number, 0 changed lines with a mail address, only the 249 paths of `scratch/commit-paths.txt` changed and nothing staged |
| Review | Done | Part `013-phase-reviews-pt-13`, in a scratch clone at `070d27b`, `compared=249 different=0`: verdict FAIL from the `coverage` and `scope` gates with P0 0, P1 0 and P2 6. The six are three findings that each lineage wrote once: a sentence of the README row about `// MARK:` lines, the count of 245 files in these docs and history sentences that upstream wrote. The first two are fixed and the third is accepted and asked of the operator (`scratch/review-triage.txt`) |
| Validate | Done | `RESULT: PASSED` after `repair-derived.cjs --apply` |
| Commit | Open | Waits for the operator's go-ahead |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Scope count | 247 files and 103,127 lines, not 245 and 102,303. The dictionary corpora commit added `CustomWordCorpusTests` and `MeetingVocabularyCorpusTests` after the planning count, and counts are read at run time |
| Worker ceiling | The ceiling of 18 with `go` capped at 3 and `vibe` dispatched first follows the orchestrator rulings. One wave of 7 lanes did all 40 slices, so at most 7 writers ran at once |
| Lanes | Workers ran in lanes that take slices from a queue per route (`lane.sh`), not in two fixed waves |
| Dispatch | 42 write dispatches, all finished: 27 on `vibe`, 9 on `go` and 6 on `devin`. No `429` or `402`, no retry |
| Briefs | 42 briefs for 40 slices, because each of the two long files has one brief per run. The brief has no divider rule and says that no `// MARK:` line changes |
| Worktrees | Slice worktrees under `/private/tmp/muesli-fork-020/wt`, so no brief holds the account name. The work copy under the cache |
| One label changed | `// MARK: - Source Attribution (Issue #97)` in `transcript-formatter-tests.swift` lost its issue number, as the brief of slice s038 named |
| Restores | Two rewordings went back to the original on the orchestrator's verdict, though the reader had passed them |
| Two landings | Two P2 findings of the gate review were fixed through landing 2, though the task names P0 and P1 |
| Warnings | CHK-012 rests on the recompile of the test target in the work copy gate, which named 242 of the 247 files |
| Empty slices | `slice_merge` cannot merge a slice with no change. The worktrees of the 31 unchanged slices and of s013 were removed after `git status --porcelain` printed nothing for each |
| Close slip | The first close run was typed into a shell whose `grep` is a wrapper with other exit codes. Six slices merged correctly in it. The rest was closed with `close2.sh` under `bash` |
<!-- /ANCHOR:log -->
