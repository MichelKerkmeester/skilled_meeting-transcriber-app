---
title: "Goal: Phase 77: sk-code-muesli-local-mode"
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
    packet_pointer: "system/010-app-fork-improvements/077-sk-code-muesli-local-mode"
    last_updated_at: "2026-12-16T05:04:42Z"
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
# Goal: Phase 77: sk-code-muesli-local-mode

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Design the private `local-skilled-transcriber` sk-code surface for the Skilled Transcriber app from the local-webflow pattern, with the citation-backed wiring, detection markers, reference map, rule migration and phased build plan needed to scaffold it after 074, 076, 078 and 075 Track A land.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Open questions Q1 to Q7 take each question's proposed default; Q1 recommends the local mode name `local-skilled-transcriber` under the frontmatter-equals-folder rule. No document rests on an unresolved question outside those defaults |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if the work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. This packet is planning and scaffold only and writes only its own folder; the `muesli-app` to `app/` folder rename belongs to 074 and 078, and the Skilled symlink and `~/.zshrc` trusted root belong to the later build |
| D3 | Upstream Muesli is never repinned again. This packet carries no repin decision and describes only the post-076 `fork.sh` commands `status`, `build` and `install`; `076-retire-upstream-repin` owns the tooling retirement |
| D4 | Scope lock: this packet writes only its own seven documents (`spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md`, `description.json`, `graph-metadata.json`) and changes nothing under `local-skills/`, `app/`, `references/`, `scripts/`, the Skilled checkout, `~/.zshrc` or A. Nobel; nothing is staged or committed without the operator's go-ahead. Future-state paths use `app/` and `local-skills/local-skilled-transcriber/` |
| D5 | Done where app code changes: `scripts/fork.sh build` prints its `ok` line and both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` pass; this planning packet changes no app code, so those and the hidden install do not apply. `validate.sh --strict` prints `RESULT: PASSED` and the closing `/local-skilled-alignment` report-only run on the landed commits is recorded in `implementation-summary.md`. Landing: commit, push the public repo, AI Systems mirror commit and push, and a hidden install after the no-recording check where app code changed |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `spec.md` section 2 quotes the operator request verbatim, names read-only A. Nobel `local-skills/local-webflow` reference path, and cites local-webflow structure, Skilled symlink and ignore rule, `SPECKIT_PRIVATE_SKILL_ROOTS`, runtime links, `surface_detection` block and advisor and sk-code routing contracts to file and line, with observed probes separated from inference
- [ ] `spec.md` section 4 proposes `local-skills/local-skilled-transcriber/` with `name: local-skilled-transcriber`, detection label `TRANSCRIBER`, `family: sk-code`, `role: specific`, path markers `app/`, `muesli-native/`, `ai-elements-swift/`, `cotypist-input-method/`, `muesli-xcode/` and `scripts/fork.sh`, no bare `.swift` marker, reference-map domains for Swift, SwiftUI, testing, build/install/land, privacy, docs alignment, Python and shell, single-source workflow doctrine, manual testing playbook, `changelog/v0.1.0.0.md`, benchmark layout and graph metadata
- [ ] `spec.md` section 5 gives a move-or-stay verdict with file and line citations for each source row: `app/AGENTS.md`, `app/CONTRIBUTING.md`, 059 loop scripts, `references/` of `sk-muesli-meetings`, `app/fork/code-conventions.md`, and app and design-system docs; no meeting-library procedure moves
- [ ] `spec.md` section 6 covers `.claude`, `.opencode`, `.pi`, `.vibe` and absent `.codex`, `.cursor` and `.devin`, naming one gitignored Skilled symlink, `SPECKIT_PRIVATE_SKILL_ROOTS` addition in `~/.zshrc` and Vibe exception, with no hub file change
- [ ] `spec.md` section 10 holds Q1 to Q7: Q1 names `local-skilled-transcriber`, `local-muesli` and `sk-code-muesli` under frontmatter-equals-folder rule with wiring reason and a proposed default, Q2 states generic Swift rules' home with a default, and Q3 to Q7 cover workflow link, Vibe, tracking, `AGENTS.md` pointer and benchmark
- [ ] `plan.md` section 4 waits in Phase 0 for `075-sk-code-alignment` Track A, `074-flatten-app-layout`, `078` and `076-retire-upstream-repin`, names Phases 1 to 5 scaffold, migrate, wire, validate and docs with DeepSeek as owner in every phase, and every task in `tasks.md` carries a `Verify:` line
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/077-sk-code-muesli-local-mode --strict` prints `RESULT: PASSED`, `git status --short` shows nothing changed outside this packet and nothing staged, citations in `spec.md` sections 2 and 6 match opened files and lines, and a report-only run of `/local-skilled-alignment` on landed commits is recorded in `implementation-summary.md`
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
