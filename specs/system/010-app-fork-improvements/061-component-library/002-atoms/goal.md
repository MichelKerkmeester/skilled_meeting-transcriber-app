---
title: "Goal: Phase 2: Atoms"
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
    packet_pointer: "system/010-app-fork-improvements/061-component-library/002-atoms"
    last_updated_at: "2026-12-16T00:00:00Z"
    last_updated_by: "create-goal"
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
# Goal: Phase 2: Atoms

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make every atom one SwiftUI style or small view with variant and size enums, a gallery and a doc page, and move its look-alikes onto it.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Atoms live in `design-system/atoms/`; their doc pages live in `transcriber-app/design-system/components/`. |
| D2 | `TranscriberSwitchStyle` is landed from the recovery tree and reconciled so its on track reads `TranscriberTheme.toggleAccent`. |
| D3 | Checkboxes stay native. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `rg -n ': (Primitive)?ButtonStyle|: ToggleStyle' transcriber-app/native/sources/native-app` lists only design-system files.
- [x] `.buttonStyle(.plain)` ratchet count falls from 76 and every remaining site is allowlisted with a reason.
- [x] Every atom has `Kind` or `Size` enums where it has more than one look, a gallery in the render sheet and a doc page in `transcriber-app/design-system/components/`.
- [x] `TranscriberSwitchStyle`'s on track reads `TranscriberTheme.toggleAccent` and its doc comment names Ash, not Success Green.
- [ ] `swift test` in `transcriber-app/native` exits 0 and the screenshot reference comparison shows only operator-approved changes.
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
| Goal authored | Done | `/create:goal` `:auto`, operation `child`, from this phase's `spec.md`, `plan.md` and `tasks.md` |
| Phase built and committed | Done | Commit `55cb2cb9`, see `implementation-summary.md` |
| Rebased head | Done | `fdbea13d6392813de8d958807e58a3b4b32e6a7d` on `rc061`, see `implementation-summary.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Sources | This phase is Level 1 with no `acceptance-criteria.md`; criteria come from `spec.md` REQUIREMENTS and SUCCESS CRITERIA |
<!-- /ANCHOR:log -->