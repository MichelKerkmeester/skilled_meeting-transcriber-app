---
title: "Implementation Plan: Phase 46: raycast-layout-search-sidebar"
description: "How the global search panel and the sidebar move onto the shared Raycast pieces: pure seams for the scope, rows, actions, sections, keys and row accessories with their tests, then the panel and sidebar views, the View menu, screenshots, records and the patch."
trigger_phrases:
  - "raycast layout search sidebar plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 46: raycast-layout-search-sidebar

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/046`, a clone of the nested repo at `d5120de`; `~/transcriber-recovery/046-base` is a clean checkout for the render baseline and the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-046` |
| **Work folder** | `~/transcriber-recovery/046-work`: `bin/render.sh`, `bin/check_set.py`, `classify.py`, gate logs, renders, build log |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render and set check |

### Overview
Every decision the panel and the sidebar make is a pure function: `global-search-layout.swift` holds the scope menu, the row, the count line, the panel items and the key routing; `sidebar-order.swift` gains the sections, the View menu key list, the row accessory and the drop rule. The views only draw what those return, and the View menu is built from the same key list the sidebar rows show.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate in the clone: 2034 tests in 184 suites
- [x] Checker baseline from the clean tree: anchors 42, playbook 0, convention 21 and 0

### Definition of Done
- [x] The five new suites pass
- [x] The gate passes twice apart from known load flakes; `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Search panel, sidebar and the dashboard screens redrawn and reviewed
- [x] `scratch/046.patch` applies on `d5120de`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `GlobalSearchScope`: All, each kind, People after Meetings; reads a request and applies itself as the chips did.
- `GlobalSearchRowLogic`: one row per result (kind symbol, title or kind name, flattened excerpt, app, Text only, date) and the bar's count line.
- `GlobalSearchActionLogic`: Open or Show meetings on Return, Back to people, Show more meetings, a preview's Copy text and Back to results, and the scope and date pages.
- `GlobalSearchKeyLogic` and `GlobalSearchShortcuts`: the field keeps arrows, Return and Escape; Command-K toggles the panel.
- `SidebarSection`, `SidebarOrder.sections`, `neighbors` and `acceptsDrop`: the three groups over the one saved order, moves and drops kept inside a group in the UI.
- `SidebarShortcuts`: Command-1 to Command-9 per destination and Command-F; `AppDelegate.addDestinationItems` builds the View menu from it and `openSidebarDestination` lands where the row does.
- `SidebarRowAccessory`: the key while hovered, else the Dictations count.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and seams
Clone, cache, baseline gate and checkers. The seams and five suites.

### Phase 2: Views and records
Panel and sidebar views, View menu, New tag; fixtures and shots; catalog, playbook and other records by hand.

### Phase 3: Verify and hand back
Render against a d5120de render, copy the changed shots, build, gate twice, checkers, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `GlobalSearchScopeTests` (order, People after Meetings, apply and read back), `GlobalSearchRowTests` (one line, untitled and Text only, count line), `GlobalSearchActionTests` (primary actions, preview, filter pages, keys, the main menu collision check).
- `SidebarSectionTests` (grouping, saved order inside sections, drops, neighbours) and `SidebarShortcutTests` (every hint bound in the real View menu, keyless rows, accessories).
- The existing order, hit area, menu and zoom suites unchanged and passing.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- None beyond the base commit. No worker agents were used; the work ran in this session.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/046.patch` restores `d5120de`; installing an earlier build restores the app. No config key or stored data changes: the saved sidebar order keeps its format and meaning.
<!-- /ANCHOR:rollback -->
