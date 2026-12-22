---
title: "Goal: A feature catalog of the whole app, anchored to the code"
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
    packet_pointer: "system/010-app-fork-improvements/022-feature-catalog"
    last_updated_at: "2026-12-06T19:00:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: A feature catalog of the whole app, anchored to the code

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Write `transcriber-app/feature-catalog/` so that every user-visible feature of the forked app has one entry in the sk-doc shape, each with a file and line anchor that a checker proves and a mark that says whether the feature is upstream's or the fork's.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The catalog lives in `transcriber-app/feature-catalog/`. The skill's catalog in the root `feature-catalog/` is not touched here |
| D2 | One entry per feature from an inventory derived from the code. Three readings are reconciled by the orchestrator |
| D3 | Every entry has a row that starts with `line N: <symbol>`, and `check_catalog_anchors.py` proves it. sk-doc has no such rule, so this one is the project's |
| D4 | Workers run on `go`, `vibe` and `devin`, 20 at most. `codex` writes the checker and reads a sample. The orchestrator writes the root file and makes every check |
| D5 | No Swift file changes. Examples use invented names and meetings |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `python3 -I transcriber-app/fork/conversion/check_catalog_anchors.py --catalog transcriber-app/feature-catalog --root transcriber-app | tail -1` ends with `violations=0`
- [x] The count of per-feature files equals the count of rows in this phase's `scratch/inventory.tsv`
- [x] The sk-doc validator named in this phase's `scratch/validator.txt` reports no violation
- [x] Each row of kind `feature` in `transcriber-app/fork/features.tsv` is named by an origin line of one entry or more
- [x] `gate "$(gate_list)"` prints `gate exit=0` and `bash scripts/fork.sh build` ends with a line that starts with `ok`
- [ ] This phase's `scratch/commit.txt` holds a commit id that `main` contains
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
| Catalog built | Done, unstaged | 229 entries, `entries=229 anchors=510 violations=0`, validator PASS, gate 906 tests with equal names, `delta=same files=70`, build `ok`, 2026-12-08 |
| Commit | Waits | The operator's go-ahead for this phase |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Build of 2026-12-08 | 229 entries, not about 175. `devin` was out on quota, so `go` and `vibe` wrote and read. Every slice got a second reader, which the plan did not ask for. The checker gained four rules after the reviews. Three entries moved from upstream to fork-changed. Details in `scratch/state.md` |
<!-- /ANCHOR:log -->
