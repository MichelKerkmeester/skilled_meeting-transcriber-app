---
title: "Goal: Phase 1: Token tiers"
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
    packet_pointer: "system/010-app-fork-improvements/061-component-library/001-token-tiers"
    last_updated_at: "2026-12-16T00:00:00Z"
    last_updated_by: "create-goal"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files:
      - "scratch/token-tiers.patch"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Phase 1: Token tiers

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Split `MuesliTheme` into primitive and semantic token tiers with the missing roles and recursive convention readers, and record the ratchet baseline, with no rendered change.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The `MuesliPalette` primitive tier holds the app's hex palette and only the semantic tier reads it; `MuesliTheme` keeps every public name working. |
| D2 | `paneTitle()` names the 15 point value; snapping off-scale values waits for the screen that owns each title. |
| D3 | The component tier stays each component's own `Tokens` or `Metrics` enum; no separate component-token file is created. |
| D4 | The built change lands from `scratch/token-tiers.patch` through the queue. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `rg -n 'Hex = 0x' muesli-app/native/muesli-native/sources/muesli-native-app` lists only `design-system/tokens/muesli-palette.swift`.
- [ ] `rg -n 'paneTitle|controlHeight|compactControlHeight|hairline|iconSmall|iconMedium|iconLarge' muesli-app/native/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` prints every role.
- [ ] A planted offender in a `design-system/tokens` subfolder makes `swift test --filter UIPolishConventionTests` fail, and after removal the suite exits 0.
- [ ] `muesli-app/native/muesli-native/tests/muesli-tests/design-system-baseline.tsv` exists with rows for font, radius, padding, spacing and color totalling 1308.
- [ ] `swift test` in `muesli-app/native/muesli-native` exits 0 and the screenshot reference comparison reports `unapproved=0`.
- [ ] `scratch/token-tiers.patch` is applied to `main` by the queue, both gate runs end `gate exit=0`, and `scripts/fork.sh build` prints its `ok` line.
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
| Source build | Done | `implementation-summary.md`: commit e36c24b, gate reruns `gate exit=0`, build `ok`, render `unapproved=0` |
| Ready patch | Pending land | `scratch/token-tiers.patch` applies to `main` at `1dde569` |

### Deviations and findings

| Item | Note |
|------|------|
| Baseline total | `design-system-baseline.tsv` records 1308, the pre-change tree count at `1dde569`, not the 1299 measured at `dd126b6`; the 9 later literals belong to screens that landed since |
<!-- /ANCHOR:log -->
