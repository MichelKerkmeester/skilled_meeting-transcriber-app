---
title: "Goal: A manual test scenario for every feature of the app"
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
    packet_pointer: "system/010-app-fork-improvements/023-manual-testing-playbook"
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
# Goal: A manual test scenario for every feature of the app

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Write `muesli-app/manual-testing-playbook/` so that every entry of the app's feature catalog has one scenario in the sk-doc shape that states its needs, preconditions, steps, expected result and what counts as a fail, with invented content only.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The playbook lives in `muesli-app/manual-testing-playbook/` with the catalog's folders and file names. Ids are `MUE-NNN` |
| D2 | Every scenario has a `Needs:` line and one `FAIL when` sentence or more. Every step goes through the app or one `muesli-cli` command |
| D3 | Fixtures are invented and written by the orchestrator. No scenario uses an existing meeting, a real name or a key |
| D4 | Workers run on `go`, `vibe` and `devin`, 20 at most. The orchestrator makes every check and writes the root file and the sample list |
| D5 | No scenario runs in this phase. The operator runs the sample at install point E |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `python3 -I muesli-app/fork/conversion/check_playbook_scenarios.py --playbook muesli-app/manual-testing-playbook --catalog muesli-app/feature-catalog | tail -1` ends with `violations=0`
- [ ] The count of scenario files equals the count of catalog entries
- [ ] The sk-doc validator named in this phase's `scratch/validator.txt` reports no violation
- [ ] This phase's `scratch/sample.txt` holds 40 scenario ids that exist
- [ ] `gate "$(gate_list)"` prints `gate exit=0` and `bash scripts/fork.sh build` ends with a line that starts with `ok`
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

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
<!-- /ANCHOR:log -->
