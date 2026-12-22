---
title: "Goal: Phase 73: prerelease-version-renumber"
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
    packet_pointer: "system/010-app-fork-improvements/073-prerelease-version-renumber"
    last_updated_at: "2026-12-16T05:03:09Z"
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
# Goal: Phase 73: prerelease-version-renumber

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Renumber the skill changelog to a pre-release 0.1.0.0 through 0.1.11.0 line with SKILL.md anchored at 0.1.11.0, keep every historical version as written, and put the app changelog and bundle version on their own 0.1.x line at 0.1.0.0 and 0.1.1.0 under Skilled Transcriber.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Open questions Q1 to Q6 take each question's proposed default; no edit rests on an unanswered question |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if the work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. This packet rewrites no history and renames no folder; the `app/` folder rename belongs to 074 and 078, and the Q2 bundle version move is not the bundle ID change |
| D3 | App changelog and bundle defaults: Q1 takes option (a), so `app/changelog/` holds `v0.1.0.0.md` and `v0.1.1.0.md` under the name Skilled Transcriber with upstream `v0.8.6` noted once in `app/changelog/README.md` and not per entry. Q2 and Q7 move the bundle version to `0.1.1.0` with its readers. The upstream project is an ideas reference only and is never repinned again |
| D4 | Renumber contract: rename the twelve skill entries with `git mv` to `v0.1.0.0` through `v0.1.11.0` in order. Change only the title, both identity phrases and `version` key per entry, leaving bodies, summaries and upgrade notes unchanged. Add no date. Keep `SKILL.md` equal to the highest filename. Rewrite `changelog/README.md` in one pass. Leave every history row, spec packet and the 56 per-document editions as written. Read no meeting data or forbidden path |
| D5 | Done and landing: `scripts/fork.sh build` prints its `ok` line where it changes app code, both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` pass where it changes app code, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. Landing is commit, push the public repo, AI Systems mirror commit and push, and a hidden install after the no-recording check where app code changed |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `ls changelog` lists exactly `README.md` and the twelve entries `v0.1.0.0.md` through `v0.1.11.0.md` with no `v1.*` file, and each renamed entry's title, both identity phrases and `version` key carry its new number while `git diff --stat` names only those four fields and the body is unchanged
- [ ] `rg -n '^version:' SKILL.md` prints `5:version: 0.1.11.0`, equal to the highest `changelog/` filename compared as integer tuples, and every changelog `version:` key equals its filename
- [ ] `changelog/README.md` names the `v0.1.x` example file and its twelve rows run in ascending order with every target existing, the folder link check reports no broken target, and `README.md` lines 371 and 372 still resolve
- [ ] `git diff references/history-and-open-items.md` adds one dated row naming the mapping and both older numbers with no earlier row changed, and the 56 per-document `version:` fields outside `changelog/` are unchanged in `git status --porcelain` and `rg -n '^version:'`
- [ ] `app/changelog/` holds `v0.1.0.0.md` and `v0.1.1.0.md` naming Skilled Transcriber with no `v0.8.6-fork.1.md` or `v0.8.6-fork.2.md`, `app/changelog/README.md` notes upstream `v0.8.6` once as the base and matches its file names, and `rg -n 'DEFAULT_APP_VERSION' app/scripts/build_native_app.sh` reads `0.1.1.0` with About, status and diagnostics reading it back
- [ ] `check_changelog_shape.py changelog/*.md` prints `PASS` for every entry and `fail=0`, each entry and filename matches the four-part shape, `validate_document.py` and `hvr_scan.py` report no error or hard blocker on each renamed entry and README, and `rg -n '1\.1\.[0-9]\.0|1\.0\.0\.0' changelog/ SKILL.md` prints nothing
- [ ] `validate.sh --strict` on this packet prints `RESULT: PASSED`, `git status --porcelain` names only intended files with no meeting title, id, participant name, email address or key in the diff, and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`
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
| Operator runbook | Loop context, open-question defaults and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
<!-- /ANCHOR:log -->
