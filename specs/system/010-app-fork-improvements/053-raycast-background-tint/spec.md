---
title: "Feature Specification: Phase 53: raycast-background-tint"
description: "The surface ladder moved from Raycast's blue near-black to a warm off-black, then two levels darker per channel at the operator's later request. At HEAD the primitives live in MuesliPalette: window #0B0908, page and sidebar #0F0D0B, raised #181513, hover #1C1916, chip fill #201C19, selected row #26221F and list hairline #24201E. Every text role keeps 4.5:1, and hard-coded panel blacks follow the theme."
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
| **Status** | Done: closed on 2026-12-18 in the fixB lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-12 |
| **Branch** | main, built in the hand-off clone at e04239f and handed back as scratch/053.patch, then landed on main |
| **Parent Spec** | ../spec.md |
| **Phase** | 53 of 53 |
| **Predecessor** | 052-raycast-layout-user-feedback-1 |
| **Successor** | None |
| **Handoff Criteria** | Closed: the packet validates with RESULT: PASSED, the ladder at HEAD is the warm palette below, and the manual check in the running app stays with the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the color primitives in `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift` and their roles in `muesli-theme.swift`, the hard-coded near-black panel and window colors that stand for those tokens, the role map and ledger in `app/design-system/styles/mapping.md`, the Muesli extension of `app/design-system/styles/raycast/DESIGN.md`, the token swatch page, the theme playbook wording, two tests and the redrawn screenshots. No layout, size or text color changes. This packet landed on main. The fixB lane closed the remaining review nits in the clone and pushed and installed nothing.

**Dependencies**:
- Main of the nested repo at `e04239f` (Chat and 052 landed); the change was first built on `40385e5` and rebased.
- Decision 1 of `specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html`: the user picked a warm off-black slightly darker than `#141110`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The surfaces are a warm off-black ladder at HEAD, from `#0B0908` under the window to `#26221F` under a selected row, with the list hairline at `#24201E`. The user found Raycast's blue near-black ladder from `#040506` to `#252628` too deep and hard to read, so the ladder moved warm and later two levels darker per channel at the operator's request.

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
- The warm ladder at HEAD is `#0B0908` for the window, `#0F0D0B` for the page and sidebar, `#181513` raised, `#1C1916` hover, `#201C19` chip fill, `#26221F` selected row and `#24201E` list hairline, held as `MuesliPalette` primitives and mapped by `MuesliTheme` (`app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift:15-27`, `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:203-237`). The original 053 ladder was two levels lighter per channel and the operator later asked for every step a tad darker.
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
- The public website under `app/docs/`.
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

- **SC-001**: The warm ladder at HEAD is recorded in `app/design-system/styles/mapping.md` section 1 and `app/design-system/styles/raycast/DESIGN.md`, and `MuesliModeStyleTests.warmSurfaceLadder` pins its order and warmth.
- **SC-002**: The packet validates with `RESULT: PASSED` and the fixB lane build and both gate runs pass at HEAD.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Every screenshot changes | Later patches of the wave conflict on pictures | This packet lands first; later patches redraw on top |
| Risk | The main tree has an uncommitted two-line edit near the top of `DESIGN.md` | A merge conflict | This change only appends to the end of the file |
| Risk | A lighter selected row lowers tertiary contrast | Text under 4.5:1 | Measured at HEAD: tertiary reads 4.74:1 on the selected row, above the old 4.55:1 |
| Dependency | Patch on `e04239f` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What the user should confirm is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
