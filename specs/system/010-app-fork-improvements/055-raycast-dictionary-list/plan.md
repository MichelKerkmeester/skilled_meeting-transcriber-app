---
title: "Implementation Plan: Phase 55: raycast-dictionary-list"
description: "How the Dictionary becomes the 2A Raycast list: pure list logic in its own file, the view rebuilt on the shared search bar, row, action panel and action bar pieces, then tests, records, renders beside the decisions-page mock and the patch."
trigger_phrases:
  - "raycast dictionary list plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 55: raycast-dictionary-list

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/055` at `40385e5`; `~/transcriber-recovery/055-base` is a clean checkout for the baseline and the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-055`, seeded from the 052 SwiftPM cache (matching `Package.resolved`) |
| **Work folder** | `~/transcriber-recovery/055-work`: scripts, gate, build and render logs, the mock renders, before and after renders, comparison images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The decisions-page CSS gives the mock numbers (`.bar`, `.row`, `.tag`, `.ab`, `.panel`, `.inp`, `.cb`). The list numbers come from the landed shared pieces: `transcriberListSearchBar()`, `TranscriberScopeChipLabel` with `.transcriberScopeChip()`, `TranscriberListMetrics`, `TranscriberSelectionPlate`, `TranscriberActionPanel` and `TranscriberActionBar`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline at `40385e5`: 2089 tests in 194 suites (brief)
- [x] Checker baseline from a clean checkout of `40385e5`: anchors 42, playbook 0, convention 21 and 0
- [x] Before render of the clean tree

### Definition of Done
- [x] The gate passes twice from the final tree, load flakes rerun alone
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Four states rendered and set beside the mock
- [x] `scratch/055.patch` applies on `d81a564` after the review fixes
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `dictionary-list-layout.swift` (new): `DictionaryShortcuts`, `DictionaryThresholdPreset`, `DictionaryListLogic` (placeholder, header count, tag chips, scope label, click marking, key outcomes), `DictionaryEditDraft`, `DictionaryOpenState`.
- `dictionary-view.swift`: `DictionaryView` with the search bar, list, inline editor, panel overlay, action bar and bulk bar; `DictionaryWordRow`, `DictionaryWordChips`, `DictionaryWordTile`, `DictionaryEditRow`, `DictionarySuggestionRow`; the threshold editor and slider kept.
- `dictionary-browser-views.swift`: `DictionaryBrowserBar` and `DictionaryTagsCell` removed; `openState` on `DictionaryBrowserState`; `setThreshold` and `duplicateCustomWord` on the controller.
- `dictionary-browser.swift`: `DictionaryEdits.setting(threshold:)` and `duplicating(id:)`, additive.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup and baseline
Clone, cache, mock renders from the decisions page, before render, checker baseline.

### Phase 2: List and records
Logic, view, tests, renders, catalog, playbook and user guide, screenshots.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Seven tests added to the gated `DictionaryBrowserTests` suite as an extension in `dictionary-list-layout-tests.swift`, so `scripts/fork.sh` needs no new filter: keys free of the menu, threshold bands and presets, scope label and header count, click marking, key outcomes, the edit draft, bulk threshold and duplicate.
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/055.patch` restores `d81a564`. No config key or stored format changes.
<!-- /ANCHOR:rollback -->
