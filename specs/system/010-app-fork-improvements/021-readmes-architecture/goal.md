---
title: "Goal: A README in every code folder and an architecture document"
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
    packet_pointer: "system/010-app-fork-improvements/021-readmes-architecture"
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
# Goal: A README in every code folder and an architecture document

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give each of the 19 code folders of the forked app a README in the sk-doc code-folder shape and the app an ARCHITECTURE.md with the eight fixed sections, as one commit on `main`, with no change to source logic.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The commit adds documents and `exclude` entries in two `Package.swift` files. No source line changes, and upstream's three READMEs stay as they are |
| D2 | A README names only files that are on disk in its own folder, by their kebab-case names. No README sits in a `resources/` folder, and none ships in the app bundle |
| D3 | One README is one slice for one worker. Workers run on `cli-mistral-vibe` with `deepseek-flash` and on `cli-opencode` with `opencode-go/deepseek-v4.1-flash#max` |
| D4 | The phase lands with `land` and ends with a commit and push, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Each of the 19 folders named in this phase's `plan.md` holds a `README.md` for which `python3 -I .skilled/skills/sk-doc/shared/scripts/validate_document.py` reports no blocking error
- [x] `grep -c '^## [1-8]\. ' transcriber-app/ARCHITECTURE.md` prints 8
- [ ] `scratch/manifest_proof.py` prints `equal-after-strip` for both manifests of the commit in `scratch/commit.txt` of this phase
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with the baseline counts of phase 013, and its log holds as many `unhandled` lines as before the phase, 2
- [x] `bash scripts/fork.sh build` ends with its `ok` line and the staged app holds as many `README.md` files as before the phase
- [ ] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more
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

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
<!-- /ANCHOR:log -->
