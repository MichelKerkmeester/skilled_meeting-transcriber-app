---
title: "Implementation Plan: Phase 53: raycast-background-tint"
description: "How the warm surface ladder lands: change the seven surface tokens, measure every text role against them, route hard-coded panel blacks to the tokens, update the mapping and Style Reference extension, then tests, renders, records and the patch."
trigger_phrases:
  - "raycast background tint plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 53: raycast-background-tint

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | The original hand-off clone at `e04239f` is historical and outside this repository. The fixB lane closed the packet in this clone at HEAD. |
| **Cache** | The fixB lane built with `~/Library/Caches/muesli-fork-fixB`, seeded with the validated LocalVQE runtime from an existing cache |
| **Work folder** | Original hand-off logs and renders live outside this repository. The fixB lane verification counts are recorded in `implementation-summary.md` |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render and set check |

### Overview
The theme already routes nearly every surface through seven tokens, so the change is the token values plus the few places that hard-coded the same blacks. The values come from the operator's starting ladder, with hover derived halfway between raised and chip fill, as before. `tools/contrast.py` in the work folder uses the app's WCAG formula and reproduces the old ledger numbers exactly before it measures the new ladder.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Gate baseline at `e04239f`: 2099 tests in 194 suites, as the pending app changelog records it
- [x] Checker baseline from a clean worktree: anchors 42, playbook 0, convention 21 and 0
- [x] Starting values and the reference preview from the coordinator

### Definition of Done
- [x] The gate passes twice from the final tree
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] The fixB lane retook the four pictures its closure changes touched and `check_set.py` printed `RESULT: PASS`
- [x] The packet validates with `RESULT: PASSED` at HEAD, after the original handoff patch applied on `e04239f`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `MuesliPalette` holds the seven warm primitives (`app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift:15-27`) and `MuesliTheme` maps `backgroundDeepHex`, `backgroundBaseHex`, `backgroundRaisedHex`, `backgroundHoverHex`, `surfacePrimaryHex`, `surfaceSelectedHex`, `listHairlineHex` and `backgroundRaisedNSColor` (`app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:203-237`).
- AppKit and SwiftUI windows and panels that hard-coded a near-black now read the tokens: onboarding window, meeting notification card, dictionary suggestion card, Cotypist and accessibility guides, floating indicator tints.
- Sheets already paint `backgroundBase` or `backgroundRaised`, and the floating composer paints `backgroundRaised`, so they follow without code changes.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup
Clone, cache, before render, checker baseline, sk-design loaded, Style Reference, mapping and decision page read.

### Phase 2: Build and records
Tokens, hard-coded colors, contrast table, mapping, Style Reference extension, swatch page, playbook wording, tests, screenshots.

### Phase 3: Verify and hand back
Gate twice, build, checkers, after render and side-by-side images, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- The existing `MuesliModeStyleTests` tie the theme to the role map and measure every text role, the field edge and accent text on the new surfaces.
- The ladder steps up in luminance from the window to the selected row with the hairline between chip fill and selection, and every step is warm (red over green over blue), pinned by `MuesliModeStyleTests.warmSurfaceLadder` at HEAD.
- New: `backgroundRaisedNSColor` resolves to the raised hex under both system appearances.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- None beyond the base commit. No worker agents were used.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The original handoff landed through its patch on `e04239f`. At HEAD the change belongs to the repository history and rollback belongs to git history. No stored value changes.
<!-- /ANCHOR:rollback -->
