---
title: "Implementation Plan: Phase 45: raycast-layout-timeline-dictations"
description: "How the Timeline and Dictations pages become keyboard lists: pure seams for rows, actions, keys, figures and the notice with their tests, then one shared list model and row view, then the two pages, screenshots, records and the patch."
trigger_phrases:
  - "raycast layout timeline dictations plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 45: raycast-layout-timeline-dictations

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/045`, a clone of the nested repo at `b7ab1e9`; `~/transcriber-recovery/045-base` is a clean checkout for the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-045` |
| **Work folder** | `~/transcriber-recovery/045-work`: `bin/render.sh`, gate logs, renders, build log |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
Every decision the two lists make is a pure function in `activity-list-layout.swift`: what one row shows, what Return does on it, which actions the panel lists, how a key routes, what the figure line reads and which notice the bar carries. `ActivityListModel` in `activity-list-components.swift` holds the selection, panel, toast, expansion and delete confirmation for either page, so the two pages only draw their header and hand it their rows.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate in the clone: 2012 tests in 180 suites
- [x] Checker baseline from the clean tree: anchors 42, playbook 0, convention 21 and 0

### Definition of Done
- [x] The four new suites pass
- [x] The gate passes twice apart from known load flakes; `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Timeline and Dictations screenshots redrawn and reviewed
- [x] `scratch/045.patch` applies on `b7ab1e9`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `ActivityShortcuts`: Return, Command-Return, Command-Y, Control-X, Command-J and Command-K, none owned by the menus.
- `ActivityListLogic`: one `ActivityRow` per timeline entry or dictation, day groups and the selection fallback.
- `ActivityActionLogic`: the actions of a row per kind, Return's first and the destructive one last, and the delete confirmation text.
- `ActivityKeyLogic`: arrows and Return with rows, Escape closes the composer then clears the search, the composer editor gives up only Command-J.
- `ActivityStatsLogic` and `ActivityStatsLine`: the figure line.
- `ActivityNotice`: formatting first, then sync on Dictations; both dismissals read from the saved config.
- `FrontAppPastePolicy` and `pasteToFrontApp`: hide, wait for another app, paste with the dictation paste shortcut.
- `MeetingsBottomEdge.layout`: Timeline and Dictations give the bottom edge to the action bar.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and seams
Clone, cache, baseline gate and checkers. The seams and four suites.

### Phase 2: Views and records
Shared model and row, both pages, bar notice, compact sync card, controller paste and search; fixtures and shots; catalog, playbook and other records by hand.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `ActivityRowTests` (rows of each kind, the Dictations kind rule, details, day groups and selection fallback), `ActivityActionTests` (actions per kind, empty text, trace, meeting, Cotypist), `ActivityKeyTests` (arrows, empty list, Escape order, editor keys, Command-Return routing, a collision check against the real main menu with a Return probe), `ActivityHeaderTests` (figures, singulars, notice order, saved dismissal, paste target).
- `MeetingsBottomEdgeTests` updated for the two pages that now take the action bar.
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/045.patch` restores `b7ab1e9`; installing an earlier build restores the app. No config key or stored data changes: the two dismissals use keys that already existed.
<!-- /ANCHOR:rollback -->
