---
title: "Goal: Phase 6: Enforcement and migration"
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
    packet_pointer: "system/010-app-fork-improvements/061-component-library/006-enforcement-and-migration"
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
# Goal: Phase 6: Enforcement and migration

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Keep new raw values and look-alikes out through a design-system convention suite on a ratchet, and sweep the main-window counts to zero outside the allowlist.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Every rule runs against `design-system-baseline.tsv` so counts may fall but never rise; a rule becomes a plain fail once its count reaches zero. |
| D2 | Exempt surfaces stay exempt, chart internals use named local constants on an allowlist, and every allowlist entry carries a reason string. |
| D3 | The phase records in `decision-record.md` whether the layer moves to its own SwiftPM target, with reasons. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Adding one raw `cornerRadius: 9` to a main-window view makes `swift test --filter DesignSystemConventionTests` in `muesli-app/native/muesli-native` fail; removing it passes.
- [ ] Every raw-value rule reports zero main-window sites outside the allowlist, and the raw literal total reaches zero outside the allowlist.
- [x] A planted badge recipe and a planted card recipe each fail the suite.
- [x] Every allowlist entry carries a reason string and the suite prints the allowlist size.
- [x] `decision-record.md` names whether the layer moves to its own SwiftPM target, with reasons.
- [x] `swift test` in `muesli-app/native/muesli-native` passes with the new suite enabled.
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
| Convention suite, ratchet and decision record | Done | `design-system-convention-tests.swift`, `design-system-baseline.tsv`, `decision-record.md`, commit `d610f146` |
| Raw-literal sweep to zero | Open | Fresh baseline holds 1190 raw font, radius, padding, spacing and color literals plus 73 allowlisted plain buttons and 24 dividers; the ratchet holds at the baseline and the worst-offender sweep is still open |
| Rebased head | Done | `fdbea13d6392813de8d958807e58a3b4b32e6a7d` on `rc061`, see `implementation-summary.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Sources | This phase is Level 1 with no `acceptance-criteria.md`; criteria come from `spec.md` REQUIREMENTS and SUCCESS CRITERIA |
<!-- /ANCHOR:log -->
