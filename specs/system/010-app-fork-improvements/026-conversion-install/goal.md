---
title: "Goal: Whole-app proof, update drill and install point E"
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
    packet_pointer: "system/010-app-fork-improvements/026-conversion-install"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 026 records in the recB lane on 2026-12-18"
    next_safe_action: "Operator runs install point E, the user check and the 46-scenario sample"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 80
    open_questions: []
    answered_questions: []
---
# Goal: Whole-app proof, update drill and install point E

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Prove that the whole conversion changed no logic, measure on upstream `main` what an upstream update costs in the converted, renamed tree and reach install point E.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The phase changes no file of the app tree. A gap it finds goes back to the phase that owns the file |
| D2 | The drill runs `upstream_merge.py` on a scratch copy against upstream `main`. It resolves three conflicts to time them and is thrown away. The base stays at `v0.8.6` |
| D3 | The measured cost goes into the fork README in plain words, with what the conversion and the renames add over the fork's feature conflicts |
| D4 | The install is the operator's step. The phase ends with a commit and push, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `python3 -I transcriber-app/fork/conversion/logic_diff.py` from `last_generated_commit` of `UPSTREAM.json` to `HEAD`, over `transcriber-app/native` and `transcriber-app/scripts` with `--renames transcriber-app/fork/conversion/renames.json`, names only the two `Package.swift` files
- [x] `python3 -I transcriber-app/fork/conversion/logic_diff.py` in folder mode, from the upstream base to `transcriber-app` with `--expect transcriber-app/fork/conversion/fork-delta.txt`, ends with a line that starts with `delta=same`
- [x] `python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app | tail -n 1` prints `violations=0`
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with the baseline counts of phase 013 and `bash scripts/fork.sh build` ends with its `ok` line
- [x] `scratch/repin-drill.txt` of this phase holds a line that starts with `merged=`, a count per conflict kind and three timed fixes
- [ ] `scratch/sample-run.txt` of this phase holds 46 lines, each a scenario id with `PASS` or `SKIP`, and the catalog and playbook checkers end with `violations=0`
- [ ] `scratch/install-E.txt` of this phase holds a `To undo:` line and `bash scripts/fork.sh status` prints an `installed` line with `fork build`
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
| Records closed | Done 2026-12-18 | recB lane: spec.md Status, the acceptance-criteria.md closure and deferred rows, the plan.md and tasks.md boxes and implementation-summary.md updated. T022 landed as bd92744 on 2026-12-09 under the operator's overnight instruction, and the 2026-12-17 fresh-history rewrite (108) orphaned the id |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Run of 2026-12-09 | T001 to T016, T020 and T021 done. T017 to T019 are the operator's and stay unticked. T022 landed as bd92744 the same day under the overnight instruction. Evidence in `tasks.md` |
| First criterion | Left unticked on purpose: the comparison also names later approved changes. ADR-001 of `decision-record.md` supersedes AC-001 |
| Sample criterion | The catalog and playbook checkers end with `violations=0`. `sample-run.txt` is the operator's |
<!-- /ANCHOR:log -->
