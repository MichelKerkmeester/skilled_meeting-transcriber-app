---
title: "Goal: Phase 3: Molecules"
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
    packet_pointer: "system/010-app-fork-improvements/061-component-library/003-molecules"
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
# Goal: Phase 3: Molecules

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give rows, headers, search bars, scope chips, menus, notices and empty states one shared molecule each, consumed by every screen that shows that part.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | One `MuesliNotice` model covers the four notice views and the action-bar toast. |
| D2 | A custom row that needs more than the `MuesliListRow` accessory model stays custom and is listed with its reason in the row doc page. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `rg -n 'struct (ModelsPaneHeader|PeoplePaneHeader)' muesli-app/native/muesli-native/sources/muesli-native-app` prints nothing.
- [x] `rg -n 'struct (ActivityNoticeView|ModelsUpdateNotice|PeopleErrorNotice)' muesli-app/native/muesli-native/sources/muesli-native-app` prints nothing.
- [x] Each of the 14 custom row structs uses `MuesliListRow` or is listed in the row doc page with the reason it stays custom.
- [x] Every main-window `Menu` label uses the shared menu label modifier or is allowlisted, and the molecule look-alike ratchet counts reach zero.
- [x] Each molecule has a gallery in the render sheet and a doc page, `swift test` exits 0, and the screenshot diff is reviewed and approved.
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
| Phase built and committed | Done | Commit `053ce296`, see `implementation-summary.md` |
| Rebased head | Done | `fdbea13d6392813de8d958807e58a3b4b32e6a7d` on `rc061`, see `implementation-summary.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Sources | This phase is Level 1 with no `acceptance-criteria.md`; criteria come from `spec.md` REQUIREMENTS and SUCCESS CRITERIA |
<!-- /ANCHOR:log -->