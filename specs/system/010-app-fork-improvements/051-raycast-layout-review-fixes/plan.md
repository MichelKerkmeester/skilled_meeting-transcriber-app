---
title: "Implementation Plan: Phase 51: raycast-layout-review-fixes"
description: "How the review gaps of the fidelity pass are closed: shared values first (selection plate, accessory ink, sidebar width, top edge), then each screen in the review's order of visibility, then tests, renders beside the mockups at one scale, records and the patch."
trigger_phrases:
  - "raycast layout review fixes plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 51: raycast-layout-review-fixes

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2, Swift Testing |
| **Clone** | `~/transcriber-recovery/051` at `855f64e`; `~/transcriber-recovery/051-work/base` is a clean worktree for the baseline and the patch check |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-051`, seeded from the 048 SwiftPM cache |
| **Work folder** | `~/transcriber-recovery/051-work`: scripts, gate, render and build logs, the after render and the side-by-side images |
| **Testing** | The gate (`TEST_FILTERS` of `scripts/fork.sh`), `fork.sh build`, the catalog, playbook and convention checkers, the screenshot render and set check |

### Overview
The review lists each gap with its file, line and fix, and the mockup CSS gives the numbers. Shared values go first because every screen reads them: the selection plate, the Ash accessory ink, the sidebar width and the top edge under the titlebar. Each screen then follows in the review's order. Shared files change at the value level only, so the designers building People, Settings and Models, and Chat in parallel can rebase.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Gate baseline at `855f64e` from the coordinator: 2068 tests in 191 suites
- [x] Checker baseline from a clean worktree: anchors 42, playbook 0, convention 21 and 0
- [x] Review read, mockups and their CSS read

### Definition of Done
- [x] The gate passes twice from the final tree
- [x] `fork.sh build` prints `ok`
- [x] Checkers at the baseline
- [x] Changed screens redrawn, reviewed and set beside the mockups
- [x] `scratch/051.patch` applies on `855f64e`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- `DashboardWindowLayout.sidebarWidth` and `DashboardContentLayout`: the 196 point column; beside a sidebar the detail ignores the top safe area and the sidebar is padded by the titlebar height read from a `GeometryReader`.
- `.transcriberWindowDragArea()` and `.transcriberListSearchBar(dragsWindow:)`: a `WindowDragStrip` (AppKit `performDrag`) behind the bars that sit in the titlebar strip, on every supported macOS.
- `DashboardTopEdge`, `DashboardReachesTopEdgeKey` and `.dashboardReachesTopEdge()`: a screen opts in to the top edge; the layout grants it beside a sidebar that clears the traffic lights.
- `TranscriberSelectionPlate`, `.transcriberTopHighlight(radius:)`, `TranscriberTheme.listAsh`: the `surfaceSelected` plate with a white 7 percent top line, and Ash row accessories.
- `DashboardICloudSyncAction`: the iCloud command for each screen's action panel.
- `GlobalSearchPanelLayout`, `GlobalSearchRowLogic.shortDate`, `subtitle(excerpt:title:)`, `sectionOrder`: the panel size and the row content.
- `MeetingNotesRhythm`: per line spacing of notes on a meeting page.
- `MarkdownRichTextEditor.horizontalInset`: the editor inset that puts live notes on the 28 point document inset.
- `TimelineStatlineSwitchStyle`: the Privacy switch in Slate and Ash.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 1: Setup
Clone, cache, baseline checkers, review and mockups read.

### Phase 2: Fixes and records
Shared values, sidebar, top edge, iCloud, search panel, notes and edit modes, recording layout, Timeline, small items; tests; catalog and playbook; screenshots.

### Phase 3: Verify and hand back
Gate twice, build, checkers, render and review at one scale, packet docs, patch with `git apply --check`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- Window test: a titled window with a see-through titlebar puts the detail at y 0 and the sidebar at the titlebar height, and the compact layout keeps the detail below it.
- Color test: Ash and the secondary ink keep 4.5:1 on the selected plate and the pages; the old plate failed the tertiary ink.
- Panel test: the iCloud command's titles, its disabled state and its filter match.
- Row tests: Timeline rows carry no kind tag and name the kind by glyph; search dates, subtitles, section order and panel size.
- Notes test: the rhythm per line kind and the 40 point list text.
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

Nothing is applied to main. If the patch is applied and must be undone, `git apply -R scratch/051.patch` restores `855f64e`. No config key or stored data changes.
<!-- /ANCHOR:rollback -->
