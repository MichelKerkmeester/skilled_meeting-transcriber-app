---
title: "Goal: Phase 77: sk-code-transcriber-local-mode"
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
    packet_pointer: "system/010-app-fork-improvements/077-sk-code-transcriber-local-mode"
    last_updated_at: "2026-12-18T00:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed the mode build and packet records"
    next_safe_action: "Await operator wiring approval and push"
    blockers:
      - "Machine-global wiring awaits operator approval"
      - "075 Track A remains planned"
    key_files:
      - "local-skills/local-skilled-transcriber/SKILL.md"
      - "local-skills/local-skilled-transcriber/graph-metadata.json"
      - "app/AGENTS.md"
      - "implementation-summary.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "l077-lane-worker-2026-12-18"
      parent_session_id: null
    completion_pct: 85
    open_questions: []
    answered_questions:
      - "Q1 Mode name: local-skills/local-skilled-transcriber/, name local-skilled-transcriber, label TRANSCRIBER"
      - "Q2 Swift rules' home: sk-code-skilled owns generic Swift, the local mode points at it and keeps specifics"
      - "Q3 Workflow doctrine: pointer files to the shared sk-code workflow references, no copies"
      - "Q4 Vibe: mirror A. Nobel, not linked"
      - "Q5 Tracking: tracked in the public repo with fixtures-only checks"
      - "Q6 app/AGENTS.md pointer: slimmed to pointer plus identity, architecture and legal notices"
      - "Q7 Benchmark: layout created, routing run deferred to the operator"
---
# Goal: Phase 77: sk-code-transcriber-local-mode

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build the private `local-skilled-transcriber` sk-code surface for the Skilled Transcriber app from the local-webflow pattern, with the citation-backed wiring, detection markers, reference map, rule migration and validation records needed to scaffold it, and close the packet with the machine-global wiring left to the operator.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as one item in the 010 parent's `/deep:loop` graph loop. Open questions Q1 to Q7 take each question's proposed default. Q1 names the local mode `local-skilled-transcriber` under the frontmatter-equals-folder rule. The seven answers are recorded in `spec.md` section 10 on 2026-12-18 |
| D2 | One-way decisions held by this packet: none. Stop for the operator only if the work reaches a history rewrite or new public repo, the bundle ID change, a repo or folder rename, or deletion of user data. The machine-global Skilled symlink and `~/.zshrc` trusted root remain the operator's to approve |
| D3 | The upstream project is never repinned again. This packet carries no repin decision and describes only the post-076 `fork.sh` commands `status`, `build` and `install`; `076-retire-upstream-repin` owns the tooling retirement |
| D4 | Amended by the l077 lane brief: this lane created `local-skills/local-skilled-transcriber/`, moved the app rules into it, slimmed `app/AGENTS.md`, `app/CONTRIBUTING.md`, `references/code-conventions.md` and the pointer docs, and wrote the closure records. It changed nothing in the Skilled checkout, `~/.zshrc`, A. Nobel, `scripts/` or the 059 loop scripts, and pushed and installed nothing |
| D5 | Done where app code changes: `scripts/fork.sh build` prints its `ok` line and both runs of `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` pass. This lane changes no Swift code, tests or scripts, so build and gate do not apply. It runs the document and changelog validators, the link check, the packet done-check and `validate.sh --strict`. The closing `/local-skilled-alignment` report-only run stays an operator item because the lane does not push and the command lives in the Skilled repo |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `spec.md` section 2 quotes the operator request verbatim, names read-only A. Nobel `local-skills/local-webflow` reference path, and cites local-webflow structure, Skilled symlink and ignore rule, `SPECKIT_PRIVATE_SKILL_ROOTS`, runtime links, `surface_detection` block and advisor and sk-code routing contracts to file and line, with observed probes separated from inference
- [x] `spec.md` section 4 proposes `local-skills/local-skilled-transcriber/` with `name: local-skilled-transcriber`, detection label `TRANSCRIBER`, `family: sk-code`, `role: specific`, path markers `app/`, `native/`, `ai-elements-swift/`, `cotypist-input-method/`, `xcode/` and `scripts/fork.sh`, no bare `.swift` marker, reference-map domains for Swift, SwiftUI, testing, build/install/land, privacy, docs alignment, Python and shell, single-source workflow doctrine, manual testing playbook, `changelog/v0.1.0.0.md`, benchmark layout and graph metadata. The mode exists with this shape
- [x] `spec.md` section 5 gives a move-or-stay verdict with file and line citations for each source row: `app/AGENTS.md`, `app/CONTRIBUTING.md`, 059 loop scripts, `references/` of `sk-cli-skilled-transcriber`, `references/code-conventions.md`, and app and design-system docs, with a Status per row and no meeting-library procedure moved
- [x] `spec.md` section 6 covers `.claude`, `.opencode`, `.pi`, `.vibe` and absent `.codex`, `.cursor` and `.devin`, naming one gitignored Skilled symlink, `SPECKIT_PRIVATE_SKILL_ROOTS` addition in `~/.zshrc` and Vibe exception, with no hub file change and the as-built status marked operator-owned
- [x] `spec.md` section 10 holds Q1 to Q7: Q1 names `local-skilled-transcriber`, `local-Skilled Transcriber` and `sk-code-Skilled Transcriber` under frontmatter-equals-folder rule with wiring reason and a proposed default, Q2 states generic Swift rules' home with a default, Q3 to Q7 cover workflow link, Vibe, tracking, `AGENTS.md` pointer and benchmark, and the recorded answers are dated 2026-12-18
- [x] `plan.md` section 4 waits in Phase 0 for `075-sk-code-alignment` Track A, `074-flatten-app-layout`, `078` and `076-retire-upstream-repin`, names Phases 1 to 5 scaffold, migrate, wire, validate and docs with DeepSeek as owner in every phase, and every task in `tasks.md` carries a `Verify:` line
- [x] `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/077-sk-code-transcriber-local-mode --strict` prints `RESULT: PASSED`, `git status --short` shows only intended files, citations in `spec.md` sections 2, 4.4, 5 and 6 match opened files and lines or name the pre-migration head `2a15bfa9`, and nothing is pushed or installed
- [ ] A report-only run of `/local-skilled-alignment` on landed commits is recorded in `implementation-summary.md`. Operator item: not run in l077 because the lane does not push and the command lives in the Skilled repo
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
| Mode scaffold | Done | `local-skills/local-skilled-transcriber/` with SKILL.md, README.md, graph-metadata.json, references, checklists, templates, changelog at 0.1.0.0, playbook and benchmark layout |
| Rule migration and pointer docs | Done | Swift, SwiftUI, testing, build and land, privacy, docs, python and shell, internals, debugging and verification references. `app/AGENTS.md`, `app/CONTRIBUTING.md`, `references/code-conventions.md`, `app/fork/README.md` and `references/system-map.md` point at the mode. One dated row in `references/history-and-open-items.md` |
| Local validation | Done | 33 mode markdown files pass `validate_document.py`, changelog shape passes with `fail=0`, link check reports 0 broken, packet validator prints `RESULT: PASSED` |
| Operator wiring and proof | Open | Shared Skilled symlink, trusted root, advisor and workspace proof, routing playbook run, closing alignment and push await the operator |

### Deviations and findings

| Item | Note |
|------|------|
| Operator runbook | Loop context, open-question defaults and landing rules read from `specs/system/010-app-fork-improvements/wednesday-queue.md`; this packet holds no one-way decision |
| 075 Track A gap | `075 implementation-summary.md:54` says Track A remains planned. The Swift reference points at the planned `sk-code-skilled` Swift surface and records the gap |
| No build or gate | No Swift code, test or script changed, so only document, changelog, link and packet validators ran |
| Done-check origin/main legs | The lane does not push, so the landed-commit legs of `scripts/done-check.sh` fail by design until the operator pushes. Machine-global wiring legs also fail until the operator approves the wiring |
| Skill package validator | `validate_skill_package.py --strict` reports the expected standalone-shape gaps for a `local-*` skill (no sibling `ROUTER.md` and a section 2b machine block outside its standard). The mode keeps local-webflow's private shape |
<!-- /ANCHOR:log -->
