---
title: "Goal: Models list row restated with status column and setting chips"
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
    packet_pointer: "system/010-app-fork-improvements/071-models-list-row-fields"
    last_updated_at: "2026-12-16T04:59:47Z"
    last_updated_by: "create-goal-auto"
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
# Goal: Models list row restated with status column and setting chips

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Restate Models list row with a fixed status column before glyph, Language and Precision chips after name that change their setting in place, size on right, and fix detail pane's wrapped Precision label and oversized Download button.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Q1 to Q6 take `spec.md` section 7 defaults: status column fixed at measured widest label, ~96 points; one-value setting shows a disabled chip; Precision asks before download, not for on-disk variant; row stays 36 points; status column part of row; Download button `rem(28)` beside other actions |
| D2 | No one-way decision held: no history rewrite or new public repo, bundle ID change, repo or folder rename, or user-data deletion; these stop parent graph loop for operator |
| D3 | Scope is `ModelsListRow`, its status chip, entry feeding it, pure `ModelsRowChipResolver`, row menu controls, detail pane Precision label and Download button, tests, three renders, catalog, playbook, changelog. Chips use existing setters, add no setting; catalog, download engine, store, grouping, search and Settings unchanged |
| D4 | `context/` screenshots are local-only, never copied into app docs, tests, fixtures, screenshot sets or public repo. Renders use invented fixtures and synthetic `CFFIXED_USER_HOME`, never real meetings, people, titles, emails or model data |
| D5 | This packet runs in 010 parent's `/deep:loop` graph loop. The upstream project is never repinned; no repin decision carried |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `ModelsListRow` draws status, glyph, name, chips and trailing size with fixed-width status column aligning logos and names, proven by row order test in `tests/transcriber-tests/models-list-layout-tests.swift` and `list render`
- [ ] `ModelsRowChipResolver` tests in `models-list-layout-tests.swift` pass: no setting returns no chip, two settings return two chips in order, incompatible model returns disabled chips with reason, and one-value setting returns a disabled chip with value
- [ ] Language chip writes through existing setter and reads back on `ModelsListRow`; Bodhan Precision chip selects on-disk variant without prompt and asks before download; chip click never selects or opens `ModelsListRow`; proven by `models-list-layout-tests.swift` tests and `manual pass` in `checklist.md`
- [ ] `pane render` shows `Precision` on one line at narrow width and a Download button at `rem(28)` tall matching other card controls
- [ ] `ModelsListRow` is one accessibility element reading status, name, chips and size in order; chips are buttons reachable and operable without opening model; focus returns to chip on popover close, proven by `manual VoiceOver pass` and `hit-routing test`
- [ ] Both `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` runs from final tree pass with `ModelsListRowTests` in both, `bash scripts/fork.sh build` prints `ok` line, `three render pages` exist, `three checkers` equal baseline, and `feature catalog`, `manual testing playbook` and `app changelog` name `new row order`
- [ ] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/071-models-list-row-fields --strict` prints `RESULT: PASSED`, closing `/local-skilled-alignment` report-only run with report path recorded in `implementation-summary.md`, every `acceptance-criteria.md` row is `Met`, packet lands: commit, push to public repo, AI Systems mirror and push, hidden install after `no-recording check`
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child`, from this packet's `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and the operator runbook `wednesday-queue.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Doc paths | `spec.md` names `transcriber-app/` paths while `tasks.md` names `app/` paths for the catalog and playbook; the goal criteria name the artifacts without pinning a folder that the 074 layout rename may change |
<!-- /ANCHOR:log -->
