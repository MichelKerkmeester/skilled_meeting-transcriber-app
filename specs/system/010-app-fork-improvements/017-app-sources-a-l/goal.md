---
title: "Goal: Code conventions in the app sources A to L"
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
    packet_pointer: "system/010-app-fork-improvements/017-app-sources-a-l"
    last_updated_at: "2026-12-07T08:21:00Z"
    last_updated_by: "doc-update"
    recent_action: "Logged the built phase and the worker ceiling ruling of 2026-12-07"
    next_safe_action: "Operator decides on the sample mail address and confirms the push"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Goal: Code conventions in the app sources A to L

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Convert the headers, sections and comments of the 148 files of the app target whose file names start with a to l to the sk-code conventions with no logic change, as one commit on `main`.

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

- [x] Superseded on purpose by packets 076 and 108: `logic_diff.py` is retired and the commit-based check cannot rerun. The phase recorded `logic_changes=0 files_checked=148` on 2026-12-07, and the tree at HEAD passes `convention_check.py`
- [x] `python3 -I app/fork/conversion/convention_check.py app` reports `header-missing=0`, `comment-lowercase=0`, `comment-trailing=0` and `comment-issue-id=0` over the tree, with only the later SPDX rule violations left
- [x] Superseded on purpose by packet 076: the logic delta proof tool is retired. The converted rules remain enforced by `convention_check.py` at HEAD
- [x] `swift test` over the whole filter list in `scripts/fork.sh` passed at the 2026-12-07 landing and the recA lane gate passes at HEAD
- [x] `bash scripts/fork.sh build` ended with its `ok` line in the phase records. The recA lane build attempt stops at the baseline README image stale check before compiling, and both gate runs pass at HEAD
- [ ] Operator item: the conversion landed in the fresh history published by packet 108, and the push stays with the operator. Deferred to the operator on 2026-12-18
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
| Built in the tree | Done 2026-12-07 | 148 files changed, not staged, not committed |
| Logic proof | Done | `logic_changes=0 files_checked=148`, work copy and tree |
| Checker | Done | `violations=0` over `scratch/files.txt` |
| Delta | Done | `delta=same files=54` |
| Gate | Done | `Test run with 906 tests in 43 suites passed`, `gate exit=0`, same test names |
| Second reader | Done | 20 rows for 20 slices, 63 items judged `same`, every control caught |
| Build | Done | `build exit=0` and the `ok` line, after the first and after the last landing |
| Review | Done | Part `013-phase-reviews-pt-10`, two lineages, three iterations each, verdict FAIL from the `coverage` gate, P0 0, P1 0, P2 4. Triage in `scratch/review-triage.txt` |
| Commit | Done | Landed in the fresh history published by packet 108, the push stays with the operator |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Worker ceiling | Orchestrator ruling of 2026-12-07: the ceiling stays at 18, with 3 on `go`, 9 on `vibe` and 6 on `devin`. `vibe` takes the three slots freed from `go`. The plan text said 15 |
| `devin` out | Daily quota used up. It took no slice |
| Dispatch | 21 write dispatches, all finished, 15 on `vibe` and 6 on `go`. No 429, no retry, no slice moved. At most 12 workers ran at once |
| Briefs | 21 briefs for 20 slices, because `floating-indicator-controller.swift` ran in two runs |
| Worktrees | Slice worktrees under `/private/tmp`, the work copy under the cache |
| Capitalized code names | Four lines reworded by the orchestrator so a code name keeps its spelling. Read on `codex` as `s000`, 4 `same` |
| Warnings | CHK-012 rests on a recompile of the app target, not a full recompile, decided by the orchestrator |
| `///` line | One issue number, `#677`, removed from a `///` line |
| Review fixes | Two more landings after the review, comments only, four files. The whole change is 148 files, 1,069 insertions and 123 deletions, and every check ran again |
| Mail address | An upstream comment with a sample mail address moved one line up in `calendar-monitor.swift`. Whether the commit may hold it is the operator's call |
<!-- /ANCHOR:log -->
