---
title: "Feature Specification: Phase 38: mode-restyle"
description: "Light, Dark and Ultra Dark take their values from the Granola, Raycast and Warp Style References, kept in the app's design system with a role map that a test pins."
trigger_phrases:
  - "mode restyle"
  - "phase 38 mode restyle"
  - "granola raycast warp"
  - "Skilled Transcriber style references"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 38: mode-restyle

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
| **Branch** | none; built in the clone `~/transcriber-recovery/038` on its local branch `work-038` and handed back as `scratch/038.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 38 of 38 |
| **Predecessor** | 037-screenshot-reference |
| **Successor** | None |
| **Handoff Criteria** | The patch applies to main with `git apply --check`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and a redrawn screenshot set exists beside the before set |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the color values of `TranscriberTheme`, one comment in the notification controller, the new `design-system/styles/` folder, one new test file and an edit to the color roles tests, the gate and CI shard lists, the design reference, the design rules in `transcriber-app/AGENTS.md`, the theme catalog entry and playbook scenario, the fork records and the history file. Nothing is committed on main, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main at `cb13941`, the commit 037 drew the screenshot reference from.
- The Style References in the Skilled design library: `sk-design-md-generator/styles/library/bundles/{granola,raycast,warp}/`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The three appearance modes share one generic palette with no stated source, so there is no reference a new screen can take a value from, and a change can drift from the intended look without any test noticing. The operator chose three measured Style References, one per mode, and wants them to stay the app's lasting design source.

### Purpose
Map each reference onto the existing color roles, keep the references and the mapping in the app's design system, and pin every value with a test so future UI work starts from the mapping.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/038   (clone at cb13941, before any change)
Test run with 1955 tests in 165 suites passed after 45.037 seconds.
$ docchecks.sh ~/transcriber-recovery/038
anchors: entries=267 anchors=811 violations=1
playbook: scenarios=267 entries=267 violations=0
convention sources: violations=21
convention tests: violations=0
$ bash transcriber-app/scripts/test_ci_test_shards.sh
New test suites missing from every required CI shard: (112 suites listed), exit 1
```
At `cb13941` the Light tertiary text reads 4.45:1 on `surfaceSelected` `#D6DFFE` and 4.50:1 on `surfacePrimary`, which the new contrast test reports on the old theme.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Map each style's canvas, surface steps, text levels, borders and accent onto the `TranscriberTheme` roles per mode, keeping role names and structure.
- Decide how the style accent relates to the user's accent presets, and decide the typography, with evidence.
- Add the three `DESIGN.md` files with their `source.md` and a mapping doc to `transcriber-app/design-system/styles/`, and point the design README and `AGENTS.md` at it.
- Add a test that pins every role per mode to the mapping and checks contrast, test first, with mutants.
- Compute every contrast pair in all modes for all accents; redraw the screenshot set and keep a before set in this folder.

### Out of Scope
- Changing the six accent presets, which a test keeps exact as the user's choice.
- A per-mode font, radius or spacing, which would need a new appearance-dependent mechanism.
- Installing the build or checking it in the running app, which is the operator's.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/sources/native-app/theme.swift` | Modify | Mode values and default accents |
| `transcriber-app/native/sources/native-app/meeting-notification-controller.swift` | Modify | Comment names the new contrast |
| `transcriber-app/native/tests/transcriber-tests/mode-style-tests.swift` | Create | Pinning and contrast suite |
| `transcriber-app/native/tests/transcriber-tests/color-roles-tests.swift` | Modify | Ultra Dark surfaces read from the theme |
| `transcriber-app/design-system/styles/` | Create | Three references and `mapping.md` |
| `transcriber-app/design-system/design-system.html`, `README.md`, `transcriber-app/AGENTS.md` | Modify | Reference values and pointers to the mapping |
| `scripts/fork.sh`, `transcriber-app/scripts/run_ci_test_shard.sh` | Modify | Register the new suite |
| `transcriber-app/feature-catalog/`, `transcriber-app/manual-testing-playbook/`, `transcriber-app/fork/`, `references/history-and-open-items.md` | Modify | Catalog, playbook, fork and history records |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every themed role resolves in Light, Dark and Ultra Dark to the value the mapping's role map names, and a test fails when either side drifts |
| REQ-002 | Text reaches 4.5:1 on every surface of its mode, a field edge 3:1, accent text 6:1, for every preset and the default |
| REQ-003 | The gate passes twice with no baseline test missing, and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | The references, their provenance and the mapping live in `transcriber-app/design-system/styles/`, and the design README and `AGENTS.md` send future work there |
| REQ-005 | The accent and typography decisions are recorded with their evidence |
| REQ-006 | The screenshot set is redrawn after the change, a before set from `cb13941` is kept in this folder, and the renders are compared with the Refero previews |
| REQ-007 | Catalog, playbook, fork records and history follow, and the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `TranscriberModeStyleTests` fails on the theme at `cb13941`, passes after the change, and catches one theme mutant and one mapping mutant.
- **SC-002**: The gate prints `1961 tests in 166 suites passed` twice, against 1955 in 165 before, and no baseline test name is missing.
- **SC-003**: `git apply --check` of `scratch/038.patch` on main exits 0.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | The style values fail contrast in places, such as Raycast's Smoke at 3.7:1 | A literal copy would make tertiary text unreadable | Lift only the failing value toward the mode's ink until 4.5:1 holds on every surface, and record each lift |
| Risk | Raycast's coral reads like the recording and destructive red | A primary button could look like Stop | The Dark default accent is Raycast's Electric Sky; coral is recorded as rejected |
| Risk | Ultra Dark loses its stronger text and borders | The mode's rule breaks | Each Ultra Dark text step sits above its Dark step, and the border keeps its Ultra Dark alpha |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocks the work. The Amber and Green preset switch fills under 3:1 on Light surfaces predate this change and are left to the operator.
<!-- /ANCHOR:questions -->
