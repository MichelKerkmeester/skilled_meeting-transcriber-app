---
title: "Implementation Plan: Phase 43: raycast-layout-pilot"
description: "How the Meetings list becomes a Raycast keyboard list: pure view-model seams and their tests first, shared list pieces, the list and Today band on top of them, the bottom edge kept to one mounted composer, then screenshots, records and the patch."
trigger_phrases:
  - "raycast layout pilot plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 43: raycast-layout-pilot

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/043`, a clone of the nested repo at `250fa18` with `041.patch` committed locally as the base |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-043`, a copy of the 041 cache with its module caches removed |
| **Work folder** | `~/transcriber-recovery/043-work`: `bin/gate.sh`, `bin/render.sh`, `bin/docchecks.sh`, `bin/dispatch.sh`, `bin/run-batches.sh`, `bin/fix-anchors.py`, briefs, worker logs, gate logs, renders |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
Every decision the list makes is a pure function: selection moves and reconciliation, key routing by focus kind, the action panel filter, the Today grouping, the row accessories and the bottom edge layout. The views only call them. A local key monitor on the host window feeds the routing and checks the live main menu, so a menu shortcut always reaches its menu item.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate in the clone: 1958 tests in 168 suites
- [x] The 041 layout proposal and the operator decisions read

### Definition of Done
- [x] The new suites pass, the persistent chat test passes
- [x] The gate passes twice apart from the known flake; `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Meeting screenshots redrawn and reviewed
- [x] `scratch/043.patch` applies on `250fa18` plus `041.patch`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `TranscriberListSelection`: `moved` and `reconciled`, so a surviving item keeps the selection and a removed one hands it to the next survivor.
- `TranscriberKeyRouting`: arrows, Return and Escape become list commands only with no field focused, arrows also from a single-line field; Delete and plain typing are never taken; a command or control key becomes a shortcut unless the main menu owns it; a multi-line editor gives up only the keys it lists.
- `TranscriberActionPanelLogic`: word filter without case or accents, sections, the first enabled row, and shortcut lookup that skips disabled and menu-owned actions.
- `TodayOverviewLogic`: cards for today from the meetings and the upcoming events, a recording live for 24 hours across midnight, events deduped against recorded meetings, the count line, the day window and the next-event line.
- `MeetingsBottomEdge.layout`: which composer and bar each screen shows. `MeetingsListChrome` carries the bar and the requests between the dashboard and the list, so the composer stays one instance in the dashboard.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and seams
Clone, base commit, cache, baseline gate. The pure seams and their tests.

### Phase 2: Views and records
Shared pieces, the list, the Today band, the bottom edge; fixtures and shots; catalog by hand; playbook bulk edits by DeepSeek V4.1 Flash workers, each diff read.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `TranscriberListSelectionTests`, `TranscriberKeyRoutingTests` (with a collision check against `AppDelegate().standardMenus()`), `TranscriberActionPanelTests`, `TodayOverviewTests` (grouping, empty day, midnight, live across midnight, filters, many meetings, durations), `MeetingsBottomEdgeTests` (layouts, chrome toggle, row accessories).
- `WindowAppearanceTests` keeps the persistent composer and its draft across screens.
- The full gate twice with a delta against the baseline.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- Workers: DeepSeek V4.1 Flash at max thinking through cli-pi. The default route ran over a VPN (`utun9`), OpenScale streams closed and the slot script link was missing, so the playbook batches ran on opencode-go.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/043.patch` restores the 041 tree; installing an earlier build restores the app. No config key or stored data changes.
<!-- /ANCHOR:rollback -->
