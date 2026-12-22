---
title: "Goal: Conversion rules, proof tools and baseline"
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
    packet_pointer: "system/010-app-fork-improvements/013-code-conventions"
    last_updated_at: "2026-12-06T23:30:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Recorded commit 5b973c9 and follow-up c5f9dd3, both pushed, and checked the criteria the phase docs confirm"
    next_safe_action: "Nothing is left in this phase. Phase 014 is built and committed"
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
# Goal: Conversion rules, proof tools and baseline

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Write the Swift form of the sk-code conventions with the kebab-case file rule, build the tools that prove a conversion changed no logic and record the baselines, so phases 014 to 026 can convert the forked app.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The phase changes no file of the app tree. Its files live in `transcriber-app/fork/`, which the build copy leaves out |
| D2 | `logic_diff.py` is the proof of every later phase: Swift and C by token comparison, Python by `ast.dump`, shell by pure insertion |
| D3 | `kebab_names.py` is the only place the kebab rule is code. `main.swift` and `Package.swift` keep their names and the rule has no exception list |
| D4 | Vendored and generated files are excluded from content changes by `exclusions.txt`: 12 Swift files today |
| D5 | Workers run on the routes named in the orchestration and delegation section of `plan.md`. The phase ends with a commit and push on the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK`, and the test file holds a test for each of ten mutants
- [ ] `ls transcriber-app/fork/conversion` lists `logic_diff.py`, `convention_check.py`, `apply_mechanical.py`, `plan_slices.py`, `kebab_names.py`, `exclusions.txt`, `test_conversion_tools.py` and `README.md`
- [x] `python3 -I transcriber-app/fork/conversion/kebab_names.py check` on the map of the tree ends with `collisions=0`
- [ ] `scratch/baseline.txt` of this phase holds the line `Test run with 764 tests in 35 suites passed` and the result line after the guard suites were added
- [x] `scratch/pilot.txt` of this phase holds `logic_changes=0` twice, once per executor, and the merge spike counts
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with a `passed` line and `bash scripts/fork.sh build` ends with its `ok` line
- [x] `git status --short -- transcriber-app/native transcriber-app/scripts` prints nothing, so the app tree is unchanged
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
| Commit and push | Done | 2026-12-06: commit `5b973c9`, with the review triage fixes in follow-up commit `c5f9dd3`. Both are pushed and on `origin/main`. `scratch/commit.txt` holds the full id of `5b973c9` |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
<!-- /ANCHOR:log -->
