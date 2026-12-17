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
| **Clone** | `~/muesli-recovery/053` at `e04239f`; `~/muesli-recovery/053-base` is a clean worktree for the before render, the checker baseline and the patch check |
| **Cache** | `~/Library/Caches/muesli-fork-recovery-053`, seeded from the 052 SwiftPM cache |
| **Work folder** | `~/muesli-recovery/053-work`: scripts, the contrast tool, gate, render and build logs, before and after renders and the side-by-side images |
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
- [x] Six screens rendered before and after and viewed
- [x] `scratch/053.patch` applies on `e04239f`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `MuesliTheme`: new values for `backgroundDeepHex`, `backgroundBaseHex`, `backgroundRaisedHex`, `backgroundHoverHex`, `surfacePrimaryHex`, `surfaceSelectedHex`; `listHairlineHex` gets its own value instead of the chip fill; a new `backgroundRaisedNSColor` for AppKit windows and panels.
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
- New: the ladder steps up in luminance from the sidebar to the selected row with the hairline between chip fill and selection, and every step is warm (red over green over blue).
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/053.patch` restores `e04239f`. No stored value changes.
<!-- /ANCHOR:rollback -->
