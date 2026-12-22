---
title: "Goal: Phase 72: app-docs-to-skill-references"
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
    packet_pointer: "system/010-app-fork-improvements/072-app-docs-to-skill-references"
    last_updated_at: "2026-12-16T04:58:14Z"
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
# Goal: Phase 72: app-docs-to-skill-references

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Bring every tracked markdown document outside `specs/` to its `sk-doc` target: eight app notes become routed skill references under `references/app/`, 48 stale upstream files are deleted, two kept paths stay in place, and the widened 704-file scope is inventoried and conformed by mode.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Open questions Q1, Q2 and Q4 to Q12 take each question's proposed default; Q3 is retired and Q7 is superseded. No edit rests on an unanswered question |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if the work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. The 48 deletions are stale upstream docs, not user data; the app folder rename belongs to 074 and 078 |
| D3 | The upstream project is an ideas reference only and is never repinned again. This packet carries no repin decision, edits nothing under `app/fork/`, and adds no `remove` entry; `076-retire-upstream-repin` owns the tooling retirement |
| D4 | Every tracked markdown file outside `specs/` gets one target: a dedicated `sk-doc` template where one exists, otherwise a `sk-create-skill` reference or asset; paths a runtime, script or test resolves stay and conform in place. Conformance changes no fact and adds no second source of truth. The app is Skilled Transcriber with CLI `skilled-transcriber`; `app/docs` work waits for 074 and 078 to rename the folder to `app/`, and every future path is written under `app/`. Changelog work waits for 073 and writes no `1.1.5.0` file or string |
| D5 | Done: `validate.sh --strict` prints `RESULT: PASSED` and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. Because this packet changes no app code or test, `scripts/fork.sh build` with its `ok` line, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` run twice, and the hidden install do not apply; landing is commit, push the public repo, and AI Systems mirror commit and push, with the hidden install after the no-recording check only where app code changed |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `inventory.md` rows, groups and exclusions sum to 704 tracked markdown files outside `specs/` with 695 in rewrite scope, and the `spec.md` mapping table holds 58 rows reading 8 Reference, 0 Asset, 2 Keep and 48 Delete
- [ ] `references/app/` holds nine files: eight kebab-case references with title, description, trigger_phrases, importance_tier, contextType and a four-part `version` plus no `render_*` warning from `validate_document.py`, and a `README.md` listing all eight
- [ ] `ROUTER.md` returns `references/app/README.md` for an API-key or Keychain request and no app reference for `daily recap`, and `SKILL.md` `SMART ROUTING` holds 12 non-blank lines or fewer and 180 words or fewer
- [ ] `check-markdown-links.cjs` reports no broken link, `git status --porcelain app/docs` lists exactly 48 deletions, and `app/docs/models/cleanup-models.json` and `app/docs/dictation-recovery-dev-testing.md` are byte-identical to `HEAD`
- [ ] `git diff --stat app/fork` is empty, no `remove` entry was added, no file this packet writes carries `1.1.5.0`, and release entry file follows `073-prerelease-version-renumber`'s scheme with `changelog/README.md` listing it
- [ ] `package_skill.py --check` on a copy named `sk-cli-skilled-transcriber` prints `Result: PASS` with no finding past the 92-finding baseline, catalog, playbook and convention checkers print `violations=0`, `check_changelog_shape.py` prints `fail=0`, and rewritten files clear `validate_document.py` with no `render_*` warning
- [ ] `ARCHITECTURE.md` holds all eight fixed sections in order, front pages and `CONTRIBUTING.md` carry numbered scaffold sections, code-folder `README.md` files hold nine sections, keep rows name a loader or path, `validate.sh --strict` on this packet prints `RESULT: PASSED`, and a `/local-skilled-alignment` report-only run is recorded in `implementation-summary.md`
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
