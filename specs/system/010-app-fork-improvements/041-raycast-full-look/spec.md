---
title: "Feature Specification: Phase 41: raycast-full-look"
description: "Makes Skilled Transcriber's one Dark appearance read as Raycast: a neutral Mist accent with no chromatic control, the six accent presets removed with a config migration, coral and a rationed status set for meaning only, Inter on the Raycast type scale, a pinned sidebar column, and a layout proposal for the next step."
trigger_phrases:
  - "raycast full look"
  - "phase 41 raycast"
  - "neutral accent"
  - "remove accent presets"
  - "Skilled Transcriber inter font"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 41: raycast-full-look

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-11 |
| **Branch** | none; built in the clone `~/transcriber-recovery/041` on its local branch `work-041` and handed back as `scratch/041.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 41 of 41 |
| **Predecessor** | 039-dark-only-raycast |
| **Successor** | None |
| **Handoff Criteria** | The patch applies to `250fa18` with `git apply --check`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the Dark screenshot set is redrawn |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the accent, semantic colors, type and the sidebar column of the native app; the accent presets, their setting and config key; the tests that pin them; the Raycast `DESIGN.md` extension, the mapping ledger, the design reference page and rules; the catalog, playbook, fork records and history; the Dark screenshot set; and a layout proposal that is written, not built. Nothing is committed on main, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main at `250fa18`, the Dark-only change the operator installed and looked at.
- The Inter 4.1 release (OFL) from `github.com/rsms/inter`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The operator opened the 039 build and said: "it doesnt utilize raycast design md i still see blue and looks nothing like raycast". Blue stayed as the accent (primary buttons, segmented selection, links, sort, folder chips, countdowns), the join button stayed green, the text stayed Nunito Sans, and six chromatic accent presets stayed in Settings. The operator also saw the sidebar cut off on its left edge ("esli", "ichel Kerkmeester", "eline", "tings") in a window about 1516 points wide.

### Purpose
Make the installed app read as Raycast at a glance while keeping every screen layout: neutral controls, color only for meaning, Inter, and a sidebar whose rows always start at their left margin. Propose, without building, how the layouts could follow the Raycast app next.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/041   (clone at 250fa18, before any change)
Test run with 1958 tests in 167 suites passed after 47.078 seconds.
$ docchecks.sh (fresh checkout of 250fa18)
anchors: entries=267 anchors=814 violations=1
playbook: scenarios=267 entries=267 violations=0
convention sources: violations=21
convention tests: violations=0
```
At `250fa18` the Default accent is `#63A1FF`, the join button `#33B887`, text is Nunito Sans, and the sidebar column is a fixed 240 point frame, centered, inside an `HSplitView` pane.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The accent becomes Raycast's Mist `#E6E6E6` with Iron `#454647` labels; switches that are on are Ash `#9C9C9D`; join, Donate and every plain control lose their hue.
- Remove the six accent presets, the Accent color row and the `recording_color_hex` key; an old config loads and saves back without it.
- Coral `#FF6363` for recording, live and destructive; amber `#FFC531`, Success Green `#59D499` and Info Blue `#56C2FF` for status only, recorded as a marked Skilled Transcriber extension of `DESIGN.md` and in the `mapping.md` color ledger.
- Inter 4.1 bundled in place of Nunito Sans, with tabular figures, on the Raycast sizes and weights, never heavier than 600.
- The sidebar clipping: find the cause and fix it with a test.
- `layout-proposal.md`: per screen what changes, why, effort, risk, questions, and an order.

### Out of Scope
- Building any layout change from the proposal.
- Installing the build or checking it in the running app, which is the operator's.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `theme.swift`, `accent-palette.swift`, `recording-indicator-palette.swift` | Modify | Neutral accent, status colors, coral live state, Inter fonts capped at semibold |
| `app-fonts.swift`, `resources/fonts/` | Modify / Create / Delete | Six Inter faces replace seven Nunito Sans faces |
| `models.swift`, `settings-options.swift`, `settings-definitions.swift`, `controller.swift`, `settings-view.swift` | Modify | Presets, setting, key and picker removed |
| `dashboard-root-view.swift` | Modify | Sidebar column pinned to its leading edge behind a hairline |
| About 15 views and controllers | Modify | Raw system hues replaced by ledger roles; the green success button kind removed |
| Tests: one new suite and eight edited files | Create / Modify | Migration, removed setting, neutral roles, role map, type, sidebar edge |
| `design-system/`, `AGENTS.md`, docs, catalog, playbook, fork records, history, screenshots | Modify | Records and the Raycast reference |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | No plain control draws blue or green: primary, join, selection, segmented, links, sort and filter, focus and switches are neutral |
| REQ-002 | A saved config naming any accent preset loads without error, keeps every other setting and is written back without the key; no setting offers an accent |
| REQ-003 | Every role resolves to the role map, every new color pair meets its WCAG target, and a test fails on drift |
| REQ-004 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Inter is bundled and used for all theme text at Raycast sizes and weights |
| REQ-006 | Every added color is recorded in a Skilled Transcriber extension section of `DESIGN.md` and in `mapping.md` with its role |
| REQ-007 | The sidebar clipping has a found cause, a fix and a test, or a plain statement of what was tried |
| REQ-008 | `layout-proposal.md` covers each screen with change, reason, effort, risk, questions and an order |
| REQ-009 | The Dark screenshot set is redrawn and reviewed; catalog, playbook, fork records and history follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `TranscriberNeutralAccentTests` fails on `250fa18` and passes after; the sidebar overflow test fails on the old composition and passes after.
- **SC-002**: The gate passes twice from the final tree with the counts recorded in `implementation-summary.md`.
- **SC-003**: `git apply --check` of `scratch/041.patch` on a fresh checkout of `250fa18` exits 0.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A gray accent removes the hue cue from selection and switches | State reads less clearly | Selection keeps its lighter plate, switches move their knob, focus is the brightest edge; a Mist switch would hide its white knob, so switches use Ash |
| Risk | Inter is wider than Nunito Sans | Layouts and measured heights shift | The gate's layout and zoom tests pass; the redrawn set was reviewed |
| Risk | The sidebar clipping is not reproduced with fixtures | The fix may not address the operator's trigger | The fix removes the only mechanism that cuts the leading edge (centered overflow in a split pane); the unproven link is stated |
| Dependency | The patch carries 2.5 MB of Inter faces and 91 redrawn pictures | A large binary patch | `git apply --check` on `250fa18` |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None blocks the work. The layout proposal ends with four questions for the operator.
<!-- /ANCHOR:questions -->
