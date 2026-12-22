---
title: "Implementation Plan: Phase 49: raycast-layout-settings-models"
description: "How Settings and Models move to the Raycast form: an additive form style for the shared settings pieces, one page layout with the search bar and section list for both pages, then tests, records, renders beside the mockup and the patch."
trigger_phrases:
  - "raycast layout settings models plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 49: raycast-layout-settings-models

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/049` at `4391285` (started at `31e36ad`); `~/transcriber-recovery/049-applycheck` is a clean checkout for the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-049`, seeded from the 048 SwiftPM cache |
| **Work folder** | `~/transcriber-recovery/049-work`: scripts, gate, build and render logs, the mockup, before and after renders, comparison images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The mockup CSS gives the numbers (`.setnav`, `.si`, `.form`, `.fr`, `.fh`, `.tg`, `.btn`, `.ok`). A `settingsGroupStyle` environment value lets the shared row, heading, note, group and switch draw the form without changing any other screen. One `SettingsPageLayout` holds the search bar and the section list for both pages.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline at `4391285`: 2078 tests in 191 suites (coordinator)
- [x] Checker baseline from a clean export of `4391285`: anchors 42, playbook 0, convention 21 and 0
- [x] Before render of the clean tree

### Definition of Done
- [x] The gate passes twice from the final tree
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Changed screens redrawn, reviewed and set beside the mockup
- [x] `scratch/049.patch` applies on `4391285`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `SettingsGroupStyle`, `SettingsFormMetrics`, `SettingsGroup` and `SettingsDivider` (`settings-row-layout.swift`): the form numbers and pieces; `SettingsRow`, `SettingsSectionHeading` and `SettingsNote` read the style.
- `SettingsDestination`, `SettingsSearchIndex`, `SettingsPageLayout`, `SettingsSectionList` and `SettingsSectionRow` (`settings-section-list.swift`): the list, the search and opening a result.
- `AppState.settingsSearchAnchor`: the heading a result opened, consumed by the Settings scroll view.
- `TranscriberSettingControl`: switches at the mini size in the form.
- `ModelsView.modelFormGroup()`: a model as a group over a hairline.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup and baseline
Clone, cache, before render, checker baseline.

### Phase 2: Form and layout
Form style, page layout and list, Settings panes, Models groups, Time Turner group, tests, catalog and playbook, screenshots.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `SettingsSectionListTests`: list order and a hidden category, search matches and their titles, empty and unmatched queries and a hidden heading, opening a pane with its anchor and a Models category, the index against the source.
- `SettingsFormStyleTests`: a form row and its hairline make 46 points while a card row keeps 36, a bounded control still stacks in the form while a switch does not, the 540 point breakpoint.
- `WindowAppearanceTests`: the editor identity test across the breakpoint now runs in both styles.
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/049.patch` restores `4391285`. No config key or stored data changes; `settingsSearchAnchor` lives only in memory.
<!-- /ANCHOR:rollback -->
