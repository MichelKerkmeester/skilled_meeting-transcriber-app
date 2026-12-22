---
title: "Feature Specification: Phase 39: dark-only-raycast"
description: "Skilled Transcriber keeps only its Dark appearance, removes Light, Follow System and Ultra Dark with their setting, config keys, branches and references, and makes Dark follow the Raycast Style Reference beyond its colors."
trigger_phrases:
  - "dark only raycast"
  - "phase 39 dark only"
  - "remove light mode"
  - "raycast rule ledger"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 39: dark-only-raycast

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P2 |
| **Status** | Complete |
| **Created** | 2026-12-11 |
| **Branch** | none; built in the clone `~/transcriber-recovery/039` on its local branch `work-039` and handed back as `scratch/039.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 39 of 39 |
| **Predecessor** | 038-mode-restyle |
| **Successor** | None |
| **Handoff Criteria** | The patch applies to main with `git apply --check`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and a Dark-only screenshot set is redrawn |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the appearance modes, their setting, config keys and theme branches in the native app; the theme values, shared control shapes and depth that the Raycast reference governs; the tests that pin them; the design-system folder, reference page and rules; the catalog, playbook, fork records, schema note and history; and the screenshot set. Nothing is committed on main, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main at `c0cfee8` (the installed build is `238dac2`, the same app code).
- The Raycast Style Reference in the Skilled design library: `sk-design-md-generator/styles/library/bundles/raycast/`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The operator asked to "delete all modes except dark mode" and to "make sure dark mode is designed with raycast design md". The app still carries three other modes with their picker, settings values, branches and two style references, and the earlier restyle took only Raycast's colors: secondary and tertiary text sit about 1.2:1 apart, and the shapes, borders and depth do not follow the reference.

### Purpose
Leave one Dark appearance, keep old configs loading as Dark, and make Dark follow the Raycast reference wherever it maps onto Skilled Transcriber's shared components, with each Raycast rule recorded as applied, adapted or not applied.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/039   (clone at c0cfee8, before any change)
Test run with 1961 tests in 166 suites passed after 48.713 seconds.
$ docchecks.sh ~/transcriber-recovery/039
anchors: entries=267 anchors=811 violations=1
playbook: scenarios=267 entries=267 violations=0
convention sources: violations=21
convention tests: violations=0
```
At `c0cfee8` Dark text is `#E6E6E6`, `#9C9C9D` and `#8C8D8D`: the secondary and tertiary steps read 1.21 times apart.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Remove Light, Follow System and Ultra Dark: `AppAppearanceMode`, the `appearance` setting and its pickers, the three `AppConfig` keys, the Ultra Dark flag, every Light and Ultra Dark token and branch, the Granola and Warp folders, and their screenshot folders.
- An old config naming any removed mode loads as Dark with every other setting kept.
- Apply the Raycast reference to colors, text hierarchy, borders, radii, depth, badges, fields, cards and title weight, within Skilled Transcriber's rules; record a rule ledger in `mapping.md`.
- Tests first, mutants, gate twice, build, checkers, screenshot redraw and review, records.

### Out of Scope
- Changing the six accent presets (kept; the decision is recorded).
- A new font family (Nunito Sans stays; the reason is recorded).
- Installing the build or checking it in the running app, which is the operator's.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `theme.swift`, `accent-palette.swift` | Modify | One fixed Dark palette, Raycast values, one accent derivation |
| `models.swift`, `settings-definitions.swift`, `controller.swift`, `recent-history-window-controller.swift` | Modify | Mode, setting and config keys removed; the app always takes dark |
| `settings-view.swift`, `sidebar-view.swift`, `setting-control.swift` | Modify | Theme row, sidebar switcher and appearance grid removed |
| `control-styles.swift` and seven small call sites | Modify | Raycast radii, badge, card, button highlight; Ultra Dark branches removed |
| Tests: one new suite, eight edited Swift test files and the tests README | Create / Modify | Migration, removed options, role map, contrast, hierarchy, metrics |
| `design-system/`, `transcriber-app/AGENTS.md`, catalog, playbook, fork records, `database-schema.md`, history, screenshots | Modify / Delete | Records and the Dark-only reference |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A saved config naming light, system or ultraDark loads as Dark without error and keeps every other setting |
| REQ-002 | No picker, setting definition or voice choice offers an appearance other than Dark |
| REQ-003 | Every themed role resolves to the one-column role map, text reaches 4.5:1 on every surface, adjacent text steps read at least 1.6 times apart, and a test fails on drift |
| REQ-004 | The gate passes twice with no baseline test missing beyond the removed mode tests, and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | `mapping.md` records each Raycast rule as applied, adapted or not applied, with the accent preset and font decisions |
| REQ-006 | The Granola and Warp material, the Light and Ultra Dark screenshot folders and every doc mention of the removed modes are gone or rewritten |
| REQ-007 | The Dark screenshot set is redrawn and reviewed against the Raycast preview |
| REQ-008 | Catalog, playbook, fork records and history follow, and the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `TranscriberDarkOnlyAppearanceTests` fails on `c0cfee8` and passes after the change; mutants that restore a removed key or choice are caught.
- **SC-002**: The gate passes twice from the final tree with the counts recorded in `implementation-summary.md`.
- **SC-003**: `git apply --check` of `scratch/039.patch` on main exits 0.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | An old config fails to decode or loses settings | The user's settings reset | The decoder ignores unknown keys; a fixture test loads each old mode through the config store |
| Risk | Raycast's neutral CTA rule conflicts with the accent presets | A gray default hides state cues | Default stays Electric Sky; recorded as adapted in the ledger |
| Risk | Shape changes shift layouts that tests pin | Gate failures | Metrics tests updated with the new tokens; full gate twice |
| Dependency | The patch deletes 186 tracked files (two style folders, two screenshot themes) | A mass-deletion guard may stop a push | Named in the handback so the operator can approve it |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocks the work. Whether the Default accent should turn neutral, as Raycast's CTA rule suggests, is recorded as a judgment the operator can reverse.
<!-- /ANCHOR:questions -->
