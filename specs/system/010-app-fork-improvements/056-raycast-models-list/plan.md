---
title: "Implementation Plan: Phase 56: raycast-models-list"
description: "How Models becomes decision 3A: pure list logic and row pieces in a new layout file, the page rebuilt as list, pane and action bar around the existing model cards, then tests, records, renders beside the mockup and the patch."
trigger_phrases:
  - "raycast models list plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 56: raycast-models-list

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Clone** | `~/muesli-recovery/056` at `40385e5`; `~/muesli-recovery/056-base` is a clean checkout for before renders and the patch check |
| **Cache** | `~/Library/Caches/muesli-fork-recovery-056`, seeded from the 052 SwiftPM cache (matching `Package.resolved`) |
| **Work folder** | `~/muesli-recovery/056-work`: scripts, gate, build and render logs, the 3A mockup renders, before and after renders, comparison images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The model cards keep every flow, so the page is rebuilt around them: the list reads entries built from the model library, the pane shows the selected entry's card without its old header, and the actions Return and Command-K run are built from the same functions the card buttons call.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline at `40385e5`: 2089 tests in 194 suites (coordinator)
- [x] Checker baseline from the clean checkout: anchors 42, playbook 0, convention 21 and 0
- [x] Before render of the clean tree

### Definition of Done
- [x] The gate runs twice from the final tree with no new failures
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Changed screens redrawn and set beside the mockup
- [x] `scratch/056.patch` applies on `d81a564`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `models-list-layout.swift` (new): `ModelsShortcuts`, `ModelsListStatus`, `ModelsListEntry`, `ModelsListLogic` (status, grouping, search, scope, tour rows, labels), `ModelsListRow`, `ModelsStatusChip`, `ModelsGlyph`, `ModelsPaneHeader`, `ModelsUpdateNotice` and the harness-only first selection environment value.
- `models-view.swift`: the list, pane and action bar, entries from the model library, the action builders, the dialogs; the cards lose their headers and take the entry.
- `settings-section-list.swift`: `SettingsPageSearch` for a page's own search, one Models row in the section list.
- `ActivityListModel`, `MuesliActionPanel` and `MuesliActionBar` reused unchanged for selection, Command-K and the bar.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup and baseline
Clone, cache, before render, checker baseline, mockup renders of 3A.

### Phase 2: List and pane
Layout logic and rows, page rebuild, cards into the pane, actions and keys, section list row, tests, renders, catalog, playbook and guide.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `ModelsListLayoutTests`: chip priority and percent clamping, grouping with experimental and unavailable headings, search and scope, first rows for a category and a tour step, labels and initials, list keys free of the menu bar.
- `SettingsSectionListTests`: the list order now ends in one Models row.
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/056.patch` restores `d81a564`. No config key or stored data changes.
<!-- /ANCHOR:rollback -->
