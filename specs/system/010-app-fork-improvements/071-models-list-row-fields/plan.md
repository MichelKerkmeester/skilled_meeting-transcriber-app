---
title: "Implementation Plan: Phase 71: models-list-row-fields"
description: "How the Models row is restated: one pure resolver for a row's chips, the status column and the chip controls in the shared row view, the entry values that feed them, the two detail pane fixes, then tests, renders and records."
trigger_phrases:
  - "models list row fields plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 71: models-list-row-fields

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS, Swift Testing |
| **Files** | `models-list-layout.swift` (row, chip, resolver), `models-view.swift` (entry values, pane fixes), tests, renders |
| **Testing** | `ModelsLibraryTests` extension, `ScreenshotReferenceRenderTests`, the gate, `fork.sh build`, the three checkers |

### Overview

The list row is drawn once, in `ModelsListRow` (`models-list-layout.swift:323-368`), so the
status column and the chips are one edit there plus the values that feed them. A pure
resolver decides which chips a row draws, so the view holds no model knowledge and the
resolver is the test target.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] Baseline gate, checker and render counts captured from the current tree
- [ ] Q1 to Q6 answered, with Q1's measured column width
- [ ] The widest status label and the chip values for every family listed

### Definition of Done
- [ ] The gate passes twice and `fork.sh build` prints `ok`
- [ ] Three renders reviewed: the list column, an open chip menu, the detail pane
- [ ] The resolver test covers every family, an incompatible model and a model with no setting
- [ ] Every row of `acceptance-criteria.md` is `Met`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `ModelsListRow` gains a leading status cell of fixed width, then the glyph, the name, a chip group and the size.
- A new `ModelsListChip` draws one setting, its value and its chevron, and hosts the existing control or picker in a popover.
- `ModelsRowChipResolver` (pure, in `models-list-layout.swift`) takes a `ModelsListEntry` plus the Bodhan variant table and returns the chips a row draws, each with an id, a control id or variant list, and a disabled reason.
- `ModelsListEntry` gains no stored field for a setting value; the view reads the setting and the variant from `appState` and the controller, as the pane does today.
- `models-view.swift`: the Precision label takes `.frame(width: rem(64), alignment: .leading)`, and the Download button keeps `modelCardButton` at `rem(28)` with no width expansion.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and measure (logic owner, DeepSeek)
Capture the gate, checker and render counts. Measure the widest status label and list every model family with the setting it exposes. Records: `W/baseline.txt`, `W/labels.md`.

### Phase 2: The resolver (logic owner, DeepSeek)
Add `ModelsRowChipResolver` and its tests: a model with a language, a model with a language and a precision, a model with no setting, an incompatible model. Records: the resolver test.

### Phase 3: The row (visual owner, Opus medium)
Draw the status column, the chip group and the trailing size, with the chip drawn as a control. Keep the 36 point height and the selection, hover and accessibility shape. Records: the list render.

### Phase 4: The chips act (logic owner, DeepSeek)
Wire each chip to the existing setter or variant selection, with the disabled rule and the confirmation from Q3. Prove that a chip click never selects or opens the row. Records: the hit-routing test and the manual pass.

### Phase 5: The detail pane (visual owner, Opus medium)
Give the Precision label its 64 point column and size the Download button to the card's other controls. Records: the pane render.

### Phase 6: Records and gate (logic owner, DeepSeek)
Catalog, playbook and changelog, then the gate twice, the build and the checkers. Records: the three checker outputs.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Extend the existing Models suite rather than add a new target if one already covers the list; add the suite to `TEST_FILTERS` only if it is new.
- Resolver tests: one per family, one per disabled reason, one for no setting, one for the widest label.
- Row order and column width are pinned by a layout value test, not a screenshot diff.
- The chip's click is proven by the hit-routing test; the menu's contents by the manual pass.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `TranscriberSettingControl` for `bodhan_language`, `cohere_language` and `qwen_language`.
- The Bodhan variant table (`BackendOption.bodhanFamily`) for the precision chip.
- The screenshot harness (`TRANSCRIBER_SCREENSHOT_RENDER=1`, a synthetic `CFFIXED_USER_HOME`).
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

No branch is created by this packet and no stored data changes. If the build lands and must
be undone, revert the phase commits in reverse order; the row and the resolver are one
commit, so the revert restores the previous row order without touching a model file.
<!-- /ANCHOR:rollback -->
