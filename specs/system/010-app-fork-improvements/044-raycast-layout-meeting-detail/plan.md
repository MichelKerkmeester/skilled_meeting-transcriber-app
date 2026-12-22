---
title: "Implementation Plan: Phase 44: raycast-layout-meeting-detail"
description: "How the meeting page becomes a keyboard document page: pure seams for shortcuts, the Return action, the panel groups and key routing with their tests first, then the slim header, panel pages and floating composer, then screenshots, records and the patch."
trigger_phrases:
  - "raycast layout meeting detail plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 44: raycast-layout-meeting-detail

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/044`, a clone of the nested repo at `b0a1090`; `~/transcriber-recovery/044-base` is a clean checkout for baselines and the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-044` |
| **Work folder** | `~/transcriber-recovery/044-work`: `bin/render.sh`, gate logs, renders, build log |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
Every decision the page makes is a pure function in `meeting-detail-chrome.swift`: which key does what, what Return runs, which actions the panel lists in each state and how a key is routed by focus. The view only draws and calls them, and the panel reuses the list's `TranscriberActionPanel` with a shared `TranscriberActionPanelState`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate in the clone: 1983 tests in 173 suites
- [x] Checker baseline from a clean `b0a1090`: anchors 42, playbook 0, convention 21 and 0

### Definition of Done
- [x] The seven new suites pass
- [x] The gate passes twice apart from known load flakes; `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Meeting screenshots redrawn and reviewed
- [x] `scratch/044.patch` applies on `b0a1090`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `MeetingDetailShortcuts`: one key per action, none owned by the menus.
- `MeetingDetailPrimaryAction`: Return copies the document the page shows, notes or transcript.
- `MeetingDetailActionLogic`: the groups Meeting, Recording, Notes, Organize and Delete for a finished, live, preparing, processing or failed meeting.
- `MeetingDetailKeyLogic`: Escape closes the composer, then goes back with no field focused; Return runs the primary action with no field focused; the notes editor gives up only Ask and, live, Mark.
- `MeetingDetailHeaderLogic`: the crumb and the gray meta line.
- `MeetingsBottomEdge.layout(documentOpen:)`: the composer floats over the bar on a meeting page and on the list.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Baseline and seams
Clone, cache, baseline gate and checkers. The seams and seven suites.

### Phase 2: Views and records
Slim header, panel and pages, floating composer, player, list gaps; fixtures and shots; catalog, playbook and other records by hand.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `MeetingDetailPrimaryActionTests`, `MeetingDetailActionPanelTests` (each meeting state, unique keys), `MeetingDetailKeyTests` (Escape, composer first, Return, editor keys, a collision check against the real main menu), `MeetingDetailHeaderTests`, `MeetingsComposerPanelTests`, `TranscriberActionPanelStateTests`, `MeetingsListGapTests` (band scope, saved recording symbol, card actions).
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/044.patch` restores `b0a1090`; installing an earlier build restores the app. No config key or stored data changes.
<!-- /ANCHOR:rollback -->
