---
title: "Implementation Plan: Phase 002: Insights redesign and bklit charts"
description: "How child 002 builds the approved Insights boards: shared header and origin route, period and lifetime stat strips, shared TranscriberBarChart and TranscriberCalendarHeatmap ported from bklit with exact motion tokens, reconciled session and meeting type breakdowns, word chip rows, first-dictation notice, narrow layout, local Save image PNG, design-system registration, docs, renders, two gates and done-check."
trigger_phrases:
  - "insights redesign plan"
  - "bklit chart port plan"
  - "insights motion tokens"
  - "daily activity chart plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 002: Insights redesign and bklit charts

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice from the build lane |
| **Clone** | `~/transcriber-recovery/lanes/design-002/src`, branch `design-002` at the parent head `bb70798c` |
| **Design source** | `mockups/project/Wide.dc.html`, `FirstView.dc.html`, `FirstDictation.dc.html`, `Narrow.dc.html` and `mockups/DESIGN-NOTES.md` |
| **Dependency** | Child 011 lands first with the shared search highlight, chart roles and shared component fixes |

### Overview

`insights-view.swift` becomes the composed Insights page: the shared `TranscriberPaneHeader` breadcrumb header, Overview range and period `TranscriberStatStrip`, the `TranscriberBarChart` Daily activity card, the `TranscriberCalendarHeatmap` Dictation streaks card, paired `TranscriberListRow` breakdown cards, separate word chip rows, the first-dictation `TranscriberNotice` and the shared `TranscriberActionBar`. `bar-chart.swift` and `calendar-heatmap.swift` are new design-system organisms with pure behaviour models. `stat-strip.swift` is a new design-system molecule (tier 1) at `design-system/molecules/stat-strip.swift`. The chart motion and component metrics join the theme tokens and `tokens.json`. `dictation-store.swift` and `storage-models.swift` gain meeting type usage, first-dictation destination and reconciled saved-dictation session counts. `insights-share-view.swift` becomes the local aggregate PNG renderer only. Tests live in `insights-bklit-chart-tests.swift`, added to `scripts/fork.sh`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- The four approved boards and `DESIGN-NOTES.md` are copied under `mockups/` and read against the current renders.
- Child 011 has landed the shared search highlight, chart role tokens and shared component fixes, or those names are read from its spec and recorded as the dependency.
- The baseline test count is at or above 3194 tests and the four checker outputs are captured in `scratch/checkers-baseline.txt`.

### Definition of Done

- Build log has the fork ok line and `build exit=0` under a bound head.
- Two gate runs pass with zero failures, equal counts and at or above 3194 tests, including `InsightsBklitChartTests`.
- Four board-sized renders plus the updated `21-insights` and `21-insights-full` are indexed, `check_set.py` passes with plain `python3`, the side-by-side check against each board is recorded, and the parent `board-ledger.json` holds 002's four complete rows for Wide, FirstView, FirstDictation and Narrow with source and render hashes, exact viewports, render paths, code SHA bound to the rendered code, Pass decisions and REQ-001 to REQ-027 mapped.
- Design-system entries, component pages, README, HTML catalogue, `DESIGN.md`, `tokens.json`, feature catalog, playbook, changelog and architecture docs are aligned with checkers at baseline.
- `scripts/done-check.sh` passes every automated leg and fails only on operator manual and VoiceOver rows, and `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### View and components

- **Header.** `TranscriberPaneHeader` gains a breadcrumb form with back and forward history, the origin crumb from `insightsReturnTab` (Meetings or Dictations), the Insights crumb and accessories for the period `TranscriberSegmentedControl`, refresh and Save image. The page-local Back label, kicker and subtitle leave `insights-view.swift` and `app-state.swift`.
- **Period and lifetime totals.** `TranscriberStatStrip` is a tier 1 molecule at `design-system/molecules/stat-strip.swift` that draws one raised `TranscriberCard` with four equal cells, dividers, a small icon and label, a large tabular number and a caption. Period totals use the Overview range heading. Lifetime totals use the All time row.
- **Daily activity.** `TranscriberBarChart` is a tier 2 organism with `TranscriberBarChartLogic`: bar layout from daily points, aggregation to week or month for long spans, bar reveal order and stagger delay, hover index hit testing, other-bar dimming, crosshair and tooltip placement, y domain interpolation for the 500 ms morph, reduced-motion snapping and accessible labels. The view draws the grid, bars, crosshair, dot, date pill and tooltip on the card.
- **Dictation streaks.** `TranscriberCalendarHeatmap` is a tier 2 organism with `TranscriberCalendarHeatmapLogic`: week rows and weekday columns, numbered cells, five-step sequential level mapping, today outline, month paging for long ranges, focus and hover count, dimming other cells and streak calculations. It uses the chart scale tokens from 011.
- **Breakdowns.** `TranscriberListRow` gains a `meter` accessory for the 6 point track and fill, count and percentage trailing columns. `InsightsSnapshot` gains `meetingTypeUsage: [InsightsUsage]`, derived from the applied template name with Unclassified as the fallback. Its `dictationSessions` uses the same saved non-deleted dictation rule as `appUsage`, excluding Quill and computer use.
- **First dictation.** The snapshot exposes the single saved dictation destination and day when lifetime holds exactly one, so the notice copy and Open Dictations action are pure data decisions. Word rankings, All time and Curiosities hide in that state.
- **Words.** Most-used words uses the existing `dictationWords` and `meetingWords` lists rendered as wrapping word and count chips in two rows. Curiosities stays the existing collapsed disclosure.
- **Save image and footer.** `insights-share-view.swift` keeps only the local `InsightsShareRenderer` aggregate card and PNG save path, at fixed points. The page uses `TranscriberActionBar` with a new optional leading glyph before its detail line and the existing `onSecondary`, `onAsk` and `onActions` slots: Copy summary on Command-C, Ask on Command-J and Actions on Command-K opening the shared `TranscriberActionPanel`.

### Motion and tokens

`TranscriberChartMotion` in the design-system token layer carries the exact bklit values as named roles: reveal 1.1 s, curve cubic-bezier(0.85, 0.0, 0.15, 1.0), bar stagger window about 1.2 s, heatmap sweep 1.1 s, cell settle 0.45 s, sparkline draw 0.9 s, pie tick 1.4 s ease-out, tooltip fade-out delay 0.12 s, morph 0.5 s, crosshair spring stiffness 300 and damping 30, tooltip damping 20 and the reduced-motion branches. Views read these tokens, never numeric literals. Chart role tokens (`chartGrid`, `chartAxisLabel`, `chartCrosshair`, `chartSeries` and the five sequential steps) come from 011, and 002 re-exports any added motion and metric roles into `tokens.json`.

### Board ledger rows

002 writes its four rows for Wide, FirstView, FirstDictation and Narrow into `../board-ledger.json` in the `boards` list with `child` set to `002-insights-bklit-charts`. Each row records its board name, source id and SHA-256 hash from `proposals/astra-2026-12-19/insights/project/`, exact viewport (1440x1200 for Wide, 1440x900 for FirstView and FirstDictation, 740x900 for Narrow), comparison region, fixture, state, production route, owner, test, re-rendered PNG path and SHA-256 hash under `app/assets/screenshots/screens/dark/`, code SHA bound to the rendered code, Pass side-by-side decision and fixes naming every requirement id the row covers. The four rows are set equal to the four approved source boards, map REQ-001 to REQ-027, and the done-check ledger leg verifies them.

### Navigation and handlers

`openInsights(section:)` continues to record the return tab. The header reads that origin for its crumb and Back returns to it. Copy summary builds a plain-text aggregate summary from the snapshot, Ask invokes the existing chat panel or window route and Actions opens the Insights `TranscriberActionPanel` sections. Save image calls the local aggregate renderer and an `NSSavePanel`, with no share picker.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Setup: read the four approved boards and `DESIGN-NOTES.md`, confirm 011's landed token and highlight names, capture the baseline tests and checkers in `scratch/`.
2. Implementation: build the shared header, stat strips, bar chart and heatmap organisms, motion tokens, reconciled snapshot counts, breakdown rows, word chips, first-dictation state, narrow layout, local Save image and action bar, then register components and align docs.
3. Verification: add and register `InsightsBklitChartTests`, re-render the board-sized screens, record the side-by-side check and the four 002 rows in `../board-ledger.json`, run build, two gate runs, done-check, Mistral reviews and validate.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`InsightsBklitChartTests` covers `headerShowsOriginAndReturns`, `periodControls`, `periodTotals`, `dailyBarsStaggerToReveal`, `heatmapSweepsAndShowsFocusCount`, `reducedMotionSnapsBarsAndSkipsSprings`, `rangeMorphKeepsDomainAndRollsNumbers`, `sessionCountsAgreeAcrossOverviewAndApps`, `meetingTypesGroupUnclassified`, `firstDictationShowsDestinationAndNotice`, `narrowLayoutKeepsFourTotals` and `saveImageExcludesPrivateContent`. `InsightsTests` covers the extended snapshot fields and the saved-dictation count rule against the SQLite store. `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests` and `DesignSystemConventionTests` cover manifest entries, component folders and tiers, component behaviour, token export and the convention ratchet. Renders cover the four approved board sizes plus the existing Insights states, and the done-check ledger leg verifies the four 002 rows in `../board-ledger.json` with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and REQ-001 to REQ-027 mapped.

| Test Type | Scope | Command |
|-----------|-------|---------|
| Unit | Chart geometry, aggregation, stagger timing, hover index, morph interpolation, heatmap levels, paging, counts, first-dictation rule | `swift test --package-path app/native --filter InsightsBklitChartTests` |
| Store | Saved-dictation session count, meeting type usage and first-dictation destination | `swift test --package-path app/native --filter InsightsTests` |
| Design system | Manifest entries, component tests, token export and convention ratchet | Gate via `scripts/fork.sh` |
| Visual | Four board-sized renders and the existing Insights states plus `check_set.py` | Render suite and `python3 specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/scripts/check_set.py app/assets/screenshots` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 011 shared search highlight, chart roles and shared fixes | Internal | Planned first | 002 cannot name a chart role or highlight without duplicate tokens |
| `TranscriberSegmentedControl`, `TranscriberCard`, `TranscriberNotice`, `TranscriberListRow`, `TranscriberActionBar`, `TranscriberPaneHeader` | Internal | Present | Shared chrome must be extended in place rather than copied |
| `InsightsSnapshot`, `InsightsRange` and `dictation-store.swift` | Internal | Present | Meeting type and reconciled session counts need snapshot and SQL changes |
| `ScreenshotReferenceRenderTests` harness and check_set.py | Internal | Present | Board-sized renders and set check depend on the render host |
| `DesignTokenExportTests` and design-system manifest tests | Internal | Present | Token and component registration must pass these guards |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed or installed. Reverting the build lane commits on the clone returns the tree to the planning head. The snapshot additions are additive Codable fields with defaults, so an older database keeps reading. The saved-dictation count change is query-level only and reverses with the reverted store file. Generated renders are regenerated from the previous revision with the screenshot harness. The planning commit itself sits on branch `design-002` and is reverted with `git revert`.
<!-- /ANCHOR:rollback -->
