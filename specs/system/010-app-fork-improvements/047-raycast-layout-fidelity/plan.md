---
title: "Implementation Plan: Phase 47: raycast-layout-fidelity"
description: "How the Raycast redesign is brought to the mockups: shared tokens and pieces first, then each screen in order of how visible its gap is, then tests, records, renders beside the mockups and the patch."
trigger_phrases:
  - "raycast layout fidelity plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 47: raycast-layout-fidelity

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/047` at `459bdae`; `~/transcriber-recovery/047-base` is a clean checkout for the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-047` |
| **Work folder** | `~/transcriber-recovery/047-work`: scripts, gate and render logs, mockup renders, before and after renders, comparison images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render |

### Overview
The mockup CSS gives the numbers. Two tokens (`listHairline`, `listBorder`) and the shared pieces in `list-components.swift` carry most of them, so every list screen follows at once. Each screen then gets its own layout fixes, in the order of the audit's ranking.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Coordinator baseline at `459bdae`: 2051 tests in 189 suites, twice
- [x] Checker baseline from the clean tree: anchors 42, playbook 0, convention 21 and 0
- [x] Mockups rendered and the audit written

### Definition of Done
- [ ] The gate passes twice from the final tree. Waived by ADR-001 of decision-record.md on 2026-12-18 in the recB lane: the proof was not produced and cannot be produced retroactively, because the final tree is gone. The build half of AC-003 is Met
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Changed screens redrawn, reviewed and set beside the mockups
- [x] `scratch/047.patch` applies on `459bdae`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `TranscriberKeyCap` and `TranscriberShortcutHint`: one cap per shortcut.
- `TranscriberListMetrics`, `TranscriberListSectionHeader`, `.transcriberListSearchBar()`, `.transcriberScopeChip()` and the bare `transcriberField` chrome: the list numbers in one place.
- `TranscriberActionBar` with an optional secondary action, wired through `MeetingsListChrome.secondaryRequest`.
- `TranscriberActionPanel`: filter on top, groups split by hairlines, the Return cap on the highlighted row.
- `SidebarSection`, `SidebarOrder` and `SidebarMetrics`: grouping, saved order and row height.
- `TodayOverviewBand.columns(forWidth:)`, `TodayCardView` and `TodayDayLine`: the band as one row.
- `MeetingDetailHeaderLogic`: the 48 point header and the title width.
- `GlobalSearchRowLogic.groupedByKind` and `sections`: grouped results.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Audit
Mockups rendered, before render, real window capture, ranked gap list in `audit.md`.

### Phase 2: Fixes and records
Shared pieces, sidebar, Meetings and Today band, meeting page, Timeline and Dictations, global search; tests; catalog, playbook and design reference; screenshots.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Sidebar tests: grouping, display order, neighbors, a saved order that still holds Chat, the row height and the Dictionary count.
- Meetings list tests: the first `.meeting` as default selection, `firstTodayItem`, `shortDuration`, band columns for 200, 600, 985 and 3000 points, the Command-T shortcut, short accessories.
- Activity tests: day headers, short lengths, figure line wording, app tags and the missing dictation icon.
- Global search tests: count wording and grouping by kind.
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/047.patch` restores `459bdae`. No config key or stored data changes: the saved sidebar order keeps its format.
<!-- /ANCHOR:rollback -->
