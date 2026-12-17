---
title: "Goal: Code conventions in the core, the CLI, the bridges and the build scripts"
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
    packet_pointer: "system/010-app-fork-improvements/016-core-cli-scripts"
    last_updated_at: "2026-12-07T06:30:00Z"
    last_updated_by: "doc-update"
    recent_action: "Logged the review and the reworded license guard of 2026-12-07"
    next_safe_action: "Commit and push on the operator's go-ahead"
    blockers:
      - "The commit waits for the operator's go-ahead"
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 85
    open_questions: []
    answered_questions: []
---
# Goal: Code conventions in the core, the CLI, the bridges and the build scripts

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Convert the headers, sections and comments of the 170 files of the core library, the CLI, the app shell, the icon library, the C and Objective-C bridges and the build scripts to the sk-code conventions with no logic change, as one commit on `main`.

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

- [ ] `python3 -I muesli-app/fork/conversion/logic_diff.py --repo . --base "$(cat scratch/commit.txt)~1" --head "$(cat scratch/commit.txt)" --path muesli-app/native --path muesli-app/scripts | tail -n 1` prints `logic_changes=0 files_checked=170`, with `scratch/commit.txt` of this phase
- [x] `python3 -I muesli-app/fork/conversion/convention_check.py` over the 170 files of this phase prints `violations=0`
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
| Built in the tree | Done 2026-12-07 | 170 files changed, not staged, not committed |
| Logic proof | Done | `logic_changes=0 files_checked=170`, work copy and tree |
| Checker | Done | `violations=0` over `scratch/files.txt` |
| Delta | Done | `delta=same files=54` |
| Gate | Done | `Test run with 906 tests in 43 suites passed`, `gate exit=0`, same test names |
| Build | Done | Last line starts with `ok` and names `fork settings` |
| Commit | Open | Waits for the operator's go-ahead |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| `devin` out | Daily quota used up. Its share went to `go` and `vibe` |
| 429 on `go` | Five workers stopped by PID, their slices moved to `vibe` |
| Header names | Taken from the old stems. 26 differ from the kebab stem form |
| Worktrees | Slice worktrees under `/private/tmp`, the work copy under the cache |
| Restored comment | One comment in s006 put back although the reader said `same` |
| License guard | Reworded on 2026-12-07 by the operator's answer `Count removed or changed lines`. Prints 0 |
| Review | Ran on 2026-12-07 in a scratch clone as part 09, by the operator's answer `Link inside a scratch clone`. No P0 or P1 holds. One comment fixed, see `scratch/review-triage.txt` |
<!-- /ANCHOR:log -->
