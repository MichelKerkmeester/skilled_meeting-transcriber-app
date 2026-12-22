---
title: "Goal: Upstream releases taken by three-way merge"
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
    packet_pointer: "system/010-app-fork-improvements/025-upstream-update"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 025 records in the recB lane on 2026-12-18"
    next_safe_action: "None: superseded by 076-retire-upstream-repin, records closed"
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
# Goal: Upstream releases taken by three-way merge

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build `upstream_merge.py` and a new `fork.sh repin` that take an upstream release into the converted, renamed tree as a rehearsed three-way merge through the rename map, with a check that no upstream change was lost, and write the procedure down.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | An upstream update is a three-way merge per file: the file here, upstream at the base and upstream at the target. The rename map finds the file here, and new Swift files are named by `kebab_names.py` |
| D2 | `repin` rehearses in a copy under the cache and changes this repository only at the swap. A conflict exits 1 and changes nothing. `--resume` continues after a person resolved it |
| D3 | The fidelity check allows a logic difference from upstream only in the files of `fork-delta.txt` and of the conflict report |
| D4 | The tool and its tests are written by different workers from the same contract. The app tree does not change and no upstream release is taken in this phase |
| D5 | The phase ends with a commit and push, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK` and `test_upstream_merge.py` holds 11 or more tests
- [x] `bash scripts/fork.sh repin v0.8.6; echo "exit=$?"` prints `Already at v0.8.6.` and `exit=0`, and `git status --short` is unchanged by it. Evidence: AC-003 records the observation on 2026-12-09 in a scratch clone with the phase committed (`Already at v0.8.6.`, `exit=0`, no file changed). The command no longer exists at the recB head because 076-retire-upstream-repin retired `repin` (decision-record.md ADR-001)
- [x] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] `scratch/rehearsal.txt` of this phase holds the report and the exit line of a rehearsal in a scratch copy of the repository
- [x] `bash scripts/fork.sh build` ends with a line that starts with `ok` and ends with `fork settings, fork markers`, and `swift test` over the whole filter list exits 0
- [x] `git diff --quiet "$(cat scratch/commit.txt)~1" "$(cat scratch/commit.txt)" -- transcriber-app/native transcriber-app/scripts transcriber-app/fork/UPSTREAM.json` exits 0. Evidence: re-run on 2026-12-18 in the recB lane against the landing commit 9fb527b7 with the same path list, exit 0. The commit object is present in this clone, `scratch/commit.txt` is gitignored and absent, so the id was taken from the git object itself
- [ ] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more. Open at the recB head: the commit landed as 9fb527b7 on 2026-12-09 and 026-conversion-install tasks.md T001 records it as an ancestor of HEAD that day, but the 2026-12-17 fresh-history rewrite (108) replaced the remote history, so `git branch -r --contains` no longer resolves. The push is the operator's step and stays unticked. No operator action remains, because 076-retire-upstream-repin retired the flow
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
| Built | Done, landed as 9fb527b7 on 2026-12-09 | 2026-12-09: 318 tool tests `OK`, `shellcheck` silent, `delta=same files=56`, gate 906 tests in 43 suites with the same names, build `ok` line |
| Superseded | Done 2026-12-14 | 076-retire-upstream-repin retired the flow on the operator's decision, recorded in decision-record.md ADR-001 |
| Records closed | Done 2026-12-18 | recB lane: spec.md Status, this log, the acceptance-criteria.md closure statement, the plan.md and tasks.md boxes and implementation-summary.md updated |
| Review | Done | Part `013-phase-reviews-pt-19`, 0 P0, 2 P1 fixed |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Criterion 2 | `repin v0.8.6` prints `Already at v0.8.6.` in a clone with the phase committed. Here it refuses with exit 2 until the commit, as step 1 of the plan says |
| Criteria 6 and 7 | Criterion 6 re-verified on 2026-12-18 against 9fb527b7, exit 0. Criterion 7 stays open: the push proof no longer resolves after the 2026-12-17 fresh-history rewrite (108), and the push is the operator's step |
<!-- /ANCHOR:log -->
