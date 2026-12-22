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
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "No operator item remains, packet is closed"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 100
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

**Objective:** Retire the upstream repin and merge tooling, its tests, test data and documentation so the fork tree is the sole source and the upstream project is an ideas reference only, while keeping every legal notice and every validator the fork still runs.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Q1 to Q5 take each question's proposed default: delete `UPSTREAM.json`, keep the marker check, retire all four conversion tools including `logic_diff.py`, keep `features.tsv` and `settings.json`, and add `references/upstream-ideas.md` with its row in `references/README.md`. No edit rests on an unanswered question |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. Deleted files are tracked tooling, tests and docs, not user data; the app folder rename belongs to 074 and 078 |
| D3 | The upstream project is an ideas reference only and is never repinned again; no pin, merge engine, rename map, fork delta or repin command survives here |
| D4 | Deletion and wording only: no app source, test, behavior, installed app, database, settings or meeting change; every legal notice stays byte-identical. Lands before 074 and 078 under today's `transcriber-app/` paths, adds one dated retirement row to `references/history-and-open-items.md`, and edits no completed spec packet or old history row |
| D5 | Done: `scripts/fork.sh build` prints its `ok` line, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` passes twice from the final tree, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. Landing is commit, push the public repo, AI Systems mirror commit and push, and a hidden install after the no-recording check where app code changed; no app code changes here, so no hidden install applies |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `transcriber-app/fork/UPSTREAM.json` is absent, `transcriber-app/fork/conversion/` holds only `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, their three tests, `exclusions.txt` and `README.md`, `features.tsv`, `markers.json` and `settings.json` remain under `transcriber-app/fork`. Evidence: at HEAD under the flattened `app/` path, `app/fork/UPSTREAM.json` is absent, `app/fork/` holds `features.tsv`, `markers.json`, `settings.json`, `README.md` and `conversion/`, and `conversion/` holds the three checkers with their tests plus `check_readme_images.py` and its test added later by `081-public-readme-and-docs-marketing` (`specs/system/010-app-fork-improvements/081-public-readme-and-docs-marketing/spec.md:208`)
- [x] `rg -n "repin|UPSTREAM\.json|pin_get|latest_release_tag|remove_paths" scripts/fork.sh` returns nothing, `bash scripts/fork.sh repin` exits 2, `bash scripts/fork.sh status` prints no base or upstream line, and `scripts/fork.sh` still defines `verify_app`, `verify_markers`, `verify_shortcuts`, `build` and `install`. Evidence observed 2026-12-18 at HEAD: `rg` exits 1 with no matches, `bash scripts/fork.sh repin` exits 2 with `fork.sh: usage: fork.sh status | build | install`, `status` prints `fork` and `installed` lines only, and `scripts/fork.sh:396,435,455,480,497,543,589-591` define those functions and dispatch `status`, `build`, `install`
- [x] `git diff -- LICENSE transcriber-app/LICENSE transcriber-app/NOTICE transcriber-app/DCO` is empty, `transcriber-app/native/` licence and notice files are unchanged, and upstream licence, notice and attribution sentences remain in `transcriber-app/fork/README.md` and `transcriber-app/README.md`. Evidence: the landed legal diff was empty per `implementation-summary.md`, at HEAD `LICENSE`, `NOTICE`, `app/LICENSE`, `app/NOTICE`, `app/DCO`, `app/ai-elements-swift/LICENSE`, `app/ai-elements-swift/NOTICE` and `app/native/sources/transcriber-core/qwen3-asr/LICENSE-Apache-2.0` all exist and attribution is kept in `app/README.md` and `app/fork/README.md`
- [x] `references/upstream-ideas.md` exists, is indexed in `references/README.md`, carries no merge, pin or `remove` list step, and `rg -n "repin|UPSTREAM\.json|upstream_merge|renames\.json|fork-delta|apply_mechanical|kebab_names|plan_slices|logic_diff"` over tracked files outside `specs/`, `references/history-and-open-items.md`, `references/upstream-ideas.md`, `changelog/v1.1.4.0.md` (an old release note kept unchanged) and `transcriber-app/native/tests/transcriber-tests/fork-query-plan-tests.swift` (test comments kept unchanged) returns nothing. Evidence observed 2026-12-18 at HEAD: `references/upstream-ideas.md` exists (1845 bytes) and is indexed at `references/README.md:37`, the leftover search only hits `THIRD-PARTY-NOTICES:18`, the exempt old release note now at `changelog/v0.1.5.0.md:23`, the exempt test comments at `app/native/tests/transcriber-tests/query-plan-tests.swift` and the history rows
- [x] `bash scripts/fork.sh build` prints one `ok` line ending with a `Shortcuts` metadata check and still runs a marker check, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` exits 0 on two consecutive runs at closure with identical test and suite counts, and `python3 -I -m unittest discover -p 'test_*.py'` in `transcriber-app/fork/conversion` prints `OK` with `convention_check.py`, `check_catalog_anchors.py` and `check_playbook_scenarios.py` at phase 1 baselines. Evidence: `implementation-summary.md` records the `ok` line and both gate runs at 2321 tests in 213 suites, `app/fork/conversion` holds the four checkers with their four test files
- [x] `check-markdown-links.cjs` reports no broken link, `validate_document.py` on edited and new docs reports no `render_*` warning, `check_changelog_shape.py` prints `fail=0`, `package_skill.py --check` on a copy named `sk-cli-skilled-transcriber` holds its baseline, and `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: `implementation-summary.md` records the doc checks, the recC lane run on 2026-12-18 after regenerating the metadata printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`
- [x] The closing `/local-skilled-alignment` report-only run on commits landed by this packet is recorded in `implementation-summary.md`, one dated retirement row sits in `references/history-and-open-items.md`, `git status --porcelain` names only intended files with no completed spec packet or old history row changed, and no commit, stage, push or install ran before the operator's go-ahead. Evidence: `implementation-summary.md` records `scratch/alignment-report.md`, run `20261216T203435Z` on `943ee16`, P0 0 and P1 0 with two P2 tool failures, the dated retirement row sits at `references/history-and-open-items.md:199`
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
| Packet records closed | Done | recC lane, 2026-12-18: all seven completion boxes hold at HEAD, generated graph metadata and description regenerated and strict validation printed `RESULT: PASSED`. No operator item remains |

### Deviations and findings

| Item | Note |
|------|------|
| Operator runbook | Loop context, open-question defaults, one-way decisions and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
<!-- /ANCHOR:log -->
