---
title: "Goal: Phase 5: Catalog"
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
    packet_pointer: "system/010-app-fork-improvements/061-component-library/005-catalog"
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
# Goal: Phase 5: Catalog

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Turn the component render suite into a full render sheet of every component, variant, size and state, grouped by tier on the contact sheet, with a completeness test.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Build the debug-only Components screen from the gallery views; it never ships in release builds. |
| D2 | Snapshot assertions stay opt-in behind `MUESLI_SCREENSHOT_RENDER=1` in the normal gate, and `MuesliForcedInteractionState` defaults to nil and is read only by design-system chrome and the debug screen. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Every interactive component gallery shows rest, hover, pressed, focused and disabled states, plus selected where it applies.
- [x] Removing one gallery shot or one doc page makes `swift test --filter DesignSystemCatalogTests` in `muesli-app/native/muesli-native` fail.
- [x] `muesli-app/assets/screenshots/components/index.md` shows every component gallery grouped by tier and its link checker passes.
- [x] `rg -n MuesliForcedInteractionState muesli-app/native/muesli-native/sources/muesli-native-app` shows only design-system chrome and the debug screen.
- [x] The component picture count rises from 27 to one per component, `swift test` exits 0, and the screenshot diff is reviewed and approved.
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
| Phase built and committed | Done | Commit `575dec87`, see `implementation-summary.md` |
| Rebased head | Done | `fdbea13d6392813de8d958807e58a3b4b32e6a7d` on `rc061`, see `implementation-summary.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Sources | This phase is Level 1 with no `acceptance-criteria.md`; criteria come from `spec.md` REQUIREMENTS and SUCCESS CRITERIA |
<!-- /ANCHOR:log -->