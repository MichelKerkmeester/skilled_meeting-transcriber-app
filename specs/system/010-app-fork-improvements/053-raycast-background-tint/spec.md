---
title: "Feature Specification: Phase 53: raycast-background-tint"
description: "The user found the near-black backgrounds too deep and hard to read and chose a warm off-black a little darker than #141110. The whole surface ladder moves with it, every text role keeps 4.5:1, and hard-coded panel blacks follow the theme."
trigger_phrases:
  - "raycast background tint"
  - "phase 53 raycast"
  - "warm off-black background"
  - "surface ladder tint"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 53: raycast-background-tint

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | In Progress |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/muesli-recovery/053` at `e04239f` and handed back as `scratch/053.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 53 of 53 |
| **Predecessor** | 052-raycast-layout-user-feedback-1 |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `e04239f`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and six screens have a before and after image |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the color tokens of `muesli-theme.swift`, the hard-coded near-black panel and window colors that stand for those tokens, the role map and ledger in `design-system/styles/mapping.md`, the Muesli extension of `design-system/styles/raycast/DESIGN.md`, the token swatch page, the theme playbook wording, two tests and the redrawn screenshots. No layout, size or text color changes. This packet lands first in its wave. Nothing is committed, pushed or installed, and Muesli is not quit or launched.

**Dependencies**:
- Main of the nested repo at `e04239f` (Chat and 052 landed); the change was first built on `40385e5` and rebased.
- Decision 1 of `specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html`: the user picked a warm off-black slightly darker than `#141110`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The surfaces used Raycast's blue near-black ladder, from `#040506` under the sidebar to `#252628` under a selected row. The user found them too deep and hard to read.

### Purpose
Move every surface to a warm off-black ladder in one change, keep each text role at 4.5:1 on every surface it sits on, and make windows, panels, sheets and the floating composer follow the same tokens.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate (e04239f, from the pending changelog entry; not rerun here)
Test run with 2099 tests in 194 suites passed.
$ checkers.sh (clean e04239f worktree)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Sidebar `#0D0B0A`, page `#110F0D`, raised `#1A1715`, hover `#1E1B18`, chip fill `#221E1B`, selected row `#282421`, list hairline `#262220`.
- A WCAG check of every text role on every surface, with a one-step lift only where a role falls under 4.5:1.
- Hard-coded near-black window and panel colors routed to the tokens: onboarding window, meeting notification and dictionary suggestion cards, Cotypist and accessibility guides, the floating indicator tints, and the computer-use question card and Vidshot pill when they float.
- Every sheet, the Vidshot captures window and the screen source picker window paint the page step at their root.
- Role map, ledger and contrast table in `mapping.md`; a warm ladder table in the Muesli extension of `DESIGN.md`; the swatch page.
- Two tests, the redrawn screenshots and six before and after images.

### Out of Scope
- Text grays, Mist, Iron, Ash, Slate, coral and the status colors.
- The notch and its previews, which stay black to merge with the hardware cutout.
- The Insights share card and the feedback capture renderer, which draw exported images with their own palette.
- System popover chrome, which draws the macOS popover material and never used a theme hex.
- The public website under `muesli-app/docs/`.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The surface ladder uses the warm values app-wide, and windows, panels, sheets and the floating composer follow |
| REQ-002 | Every text role reads 4.5:1 on every surface, the selected row included |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | `mapping.md` and the Muesli extension of `DESIGN.md` change with the theme, so `MuesliModeStyleTests` ties them |
| REQ-005 | The changed screenshots are redrawn and copied; six screens shown before and after |
| REQ-006 | The checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The images in `~/muesli-recovery/053-work/sbs/` show six screens before and after.
- **SC-002**: `git apply --check` of `scratch/053.patch` exits 0 on a fresh `e04239f`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Every screenshot changes | Later patches of the wave conflict on pictures | This packet lands first; later patches redraw on top |
| Risk | The main tree has an uncommitted two-line edit near the top of `DESIGN.md` | A merge conflict | This change only appends to the end of the file |
| Risk | A lighter selected row lowers tertiary contrast | Text under 4.5:1 | Measured: tertiary reads 4.62:1 on the new selected row, above the old 4.55:1 |
| Dependency | Patch on `e04239f` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What the user should confirm is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
