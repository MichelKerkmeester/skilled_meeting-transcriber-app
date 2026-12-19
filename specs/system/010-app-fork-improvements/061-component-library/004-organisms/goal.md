---
title: "Goal: Phase 4: Organisms"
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
    packet_pointer: "system/010-app-fork-improvements/061-component-library/004-organisms"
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
# Goal: Phase 4: Organisms

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make cards, the action bar, the action panel, the player controls and the list screen shell come from one component each, with every hand-built copy moved onto it.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | `MuesliCard` is the only card chrome in the main-window set; the exported share card stays exempt and chart internals keep named local constants. |
| D2 | Off-scale radii snap per screen, and each snap shows before and after pictures to the operator. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] The card look-alike rule reports zero main-window sites for raised fill plus `strokeBorder` in a large rounded rectangle, and card radius literals in main-window views reach zero.
- [x] `rg -n MeetingPlayButtonStyle muesli-app/native/muesli-native/sources/muesli-native-app` prints nothing.
- [x] `ActivityActionPanelOverlay` is gone or is a thin use of the panel API, and no screen wraps or re-implements the action panel.
- [x] At least the meetings, dictations and people screens use `MuesliListScreen`.
- [x] Each organism has a gallery in the render sheet and a doc page, `swift test` exits 0, and the screenshot diff is reviewed and approved.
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
| Phase built and committed | Done | Commit `d407bcea`, see `implementation-summary.md` |
| Rebased head | Done | `fdbea13d6392813de8d958807e58a3b4b32e6a7d` on `rc061`, see `implementation-summary.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Sources | This phase is Level 1 with no `acceptance-criteria.md`; criteria come from `spec.md` REQUIREMENTS and SUCCESS CRITERIA |
<!-- /ANCHOR:log -->