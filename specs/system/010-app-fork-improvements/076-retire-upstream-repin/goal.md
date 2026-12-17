---
title: "Goal: Phase 76: retire-upstream-repin"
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
    packet_pointer: "system/010-app-fork-improvements/076-retire-upstream-repin"
    last_updated_at: "2026-12-16T05:04:08Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 76: retire-upstream-repin

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Retire the upstream repin and merge tooling, its tests, test data and documentation so the fork tree is the sole source and upstream Muesli is an ideas reference only, while keeping every legal notice and every validator the fork still runs.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Q1 to Q5 take each question's proposed default: delete `UPSTREAM.json`, keep the marker check, retire all four conversion tools including `logic_diff.py`, keep `features.tsv` and `settings.json`, and add `references/upstream-ideas.md` with its row in `references/README.md`. No edit rests on an unanswered question |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. Deleted files are tracked tooling, tests and docs, not user data; the app folder rename belongs to 074 and 078 |
| D3 | Upstream Muesli is an ideas reference only and is never repinned again; no pin, merge engine, rename map, fork delta or repin command survives here |
| D4 | Deletion and wording only: no app source, test, behavior, installed app, database, settings or meeting change; every legal notice stays byte-identical. Lands before 074 and 078 under today's `muesli-app/` paths, adds one dated retirement row to `references/history-and-open-items.md`, and edits no completed spec packet or old history row |
| D5 | Done: `scripts/fork.sh build` prints its `ok` line, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` passes twice from the final tree, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. Landing is commit, push the public repo, AI Systems mirror commit and push, and a hidden install after the no-recording check where app code changed; no app code changes here, so no hidden install applies |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `muesli-app/fork/UPSTREAM.json` is absent; `muesli-app/fork/conversion/` holds only `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, their three tests, `exclusions.txt` and `README.md`; `features.tsv`, `markers.json` and `settings.json` remain under `muesli-app/fork`
- [ ] `rg -n "repin|UPSTREAM\.json|pin_get|latest_release_tag|remove_paths" scripts/fork.sh` returns nothing, `bash scripts/fork.sh repin` exits 2, `bash scripts/fork.sh status` prints no base or upstream line, and `scripts/fork.sh` still defines `verify_app`, `verify_markers`, `verify_shortcuts`, `build` and `install`
- [ ] `git diff -- LICENSE muesli-app/LICENSE muesli-app/NOTICE muesli-app/DCO` is empty, `muesli-app/native/` licence and notice files are unchanged, and upstream licence, notice and attribution sentences remain in `muesli-app/fork/README.md` and `muesli-app/README.md`
- [ ] `references/upstream-ideas.md` exists, is indexed in `references/README.md`, carries no merge, pin or `remove` list step, and `rg -n "repin|UPSTREAM\.json|upstream_merge|renames\.json|fork-delta|apply_mechanical|kebab_names|plan_slices|logic_diff"` over tracked files outside `specs/`, `references/history-and-open-items.md`, `references/upstream-ideas.md`, `changelog/v1.1.4.0.md` (an old release note kept unchanged) and `muesli-app/native/muesli-native/tests/muesli-tests/fork-query-plan-tests.swift` (test comments kept unchanged) returns nothing
- [ ] `bash scripts/fork.sh build` prints one `ok` line ending with a `Shortcuts` metadata check and still runs a marker check, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` exits 0 on two consecutive runs at closure with identical test and suite counts, and `python3 -I -m unittest discover -p 'test_*.py'` in `muesli-app/fork/conversion` prints `OK` with `convention_check.py`, `check_catalog_anchors.py` and `check_playbook_scenarios.py` at phase 1 baselines
- [ ] `check-markdown-links.cjs` reports no broken link, `validate_document.py` on edited and new docs reports no `render_*` warning, `check_changelog_shape.py` prints `fail=0`, `package_skill.py --check` on a copy named `sk-muesli-meetings` holds its baseline, and `validate.sh --strict` on this packet prints `RESULT: PASSED`
- [ ] The closing `/local-skilled-alignment` report-only run on commits landed by this packet is recorded in `implementation-summary.md`, one dated retirement row sits in `references/history-and-open-items.md`, `git status --porcelain` names only intended files with no completed spec packet or old history row changed, and no commit, stage, push or install ran before the operator's go-ahead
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
| Goal authored | Done | create-goal-auto.yaml run 2026-12-16 with operation child from spec.md, plan.md, tasks.md, checklist.md and acceptance-criteria.md |

### Deviations and findings

| Item | Note |
|------|------|
| Operator runbook | Loop context, open-question defaults, one-way decisions and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
<!-- /ANCHOR:log -->
