---
title: "Tasks: Phase 002: Insights redesign and bklit charts"
description: "The ordered task list for the Insights redesign and bklit chart port, one line per step, each open line naming its file and Verify command."
trigger_phrases:
  - "insights redesign tasks"
  - "bklit chart tasks"
  - "insights motion tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 002: Insights redesign and bklit charts

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Open |
| `[x]` | Done, with the evidence named on the line |
| `[P]` | Parallelizable with another open task |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the four approved boards and `mockups/DESIGN-NOTES.md` against the current renders and record the board sizes and copy checklist (`mockups/project/`). Verify: `ls mockups/project/Wide.dc.html mockups/project/FirstView.dc.html mockups/project/FirstDictation.dc.html mockups/project/Narrow.dc.html mockups/DESIGN-NOTES.md` lists five files and each board size matches 1440x1200, 1440x900, 1440x900 and 740x900. Evidence: four approved boards read and copied under mockups/project with sizes 1440x1200, 1440x900, 1440x900 and 740x900
- [x] T002 Confirm the landed 011 names for the shared search highlight, chart role tokens, chart scale steps and shared component fixes, and record any missing role (`../011-component-library-and-search-highlight/spec.md`). Verify: `rg -n 'MuesliMatchCount|chartGrid|chartAxisLabel|chartCrosshair|chartSeries|chartScale' app/muesli-native/sources/muesli-native-app/design-system app/design-system/tokens/tokens.json` prints the landed names or the missing-role note is in `scratch/011-dependency.md`. Evidence: scratch/011-dependency.md records the landed 011 highlight, count style and chart role names
- [x] T003 Capture the baseline test count and the four checker outputs before the first code change (`scratch/checkers-baseline.txt`). Verify: `test -s scratch/checkers-baseline.txt` exits 0 and the file holds a `catalog violations=<n>` line, a `playbook violations=<n>` line, a `convention violations=<n>` line and a `readme_images stale=<n> missing=<n> unlisted=<n>` line. Evidence: scratch/checkers-baseline.txt holds the four captured baseline lines
- [x] T004 Copy the approved boards and notes into `mockups/` with placeholder-safe content and no real names or email addresses (`mockups/DESIGN-NOTES.md`). Verify: `git grep -nE '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' -- mockups` prints none. Evidence: mockups copied with placeholder-safe invented content and no email addresses
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### Shared chrome, page header and totals

- [x] T005 Extend `MuesliPaneHeader` with the shared breadcrumb header form for the origin list and Insights, with back and forward history and header accessories, and register the change (`app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift`). Verify: `rg -n 'MuesliPaneHeader' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints the shared header use and `rg -n 'Back to Meetings|Back to Dictations|INSIGHTS' app/muesli-native/sources/muesli-native-app/insights-view.swift app/muesli-native/sources/muesli-native-app/app-state.swift` prints none. Evidence: MuesliPaneHeader breadcrumb form used by InsightsView, old Back labels and kicker removed
- [x] T006 Build the period header controls: period `MuesliSegmentedControl` for 30 days, 90 days, 12 months and All time, refresh busy state and Save image primary button, with the 30 day default (`app/muesli-native/sources/muesli-native-app/insights-view.swift`). Verify: `rg -n '30 days|90 days|12 months|All time|Save image' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints all five and `swift test --package-path app/muesli-native --filter InsightsTests` passes. Evidence: period MuesliSegmentedControl with 30 days default, refresh busy state and Save image primary button
- [x] T007 Add the shared tier 1 molecule `MuesliStatStrip` and build the Overview date range and four period totals plus the separate All time strip (`app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stat-strip.swift`). Verify: `rg -n 'Words dictated|Words transcribed|Dictation pace|All time' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints the four period labels and the lifetime row, and `rg -n 'Your time with' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints none. Evidence: MuesliStatStrip period cells and inline All time strip in insights-view.swift and the new molecule file

### Charts and motion

- [x] T008 Add the chart motion roles to the token layer: reveal 1100 ms, cubic-bezier(0.85, 0, 0.15, 1), bar stagger ending about 1.2 s, heatmap sweep 1100 ms, cell settle 450 ms, sparkline 900 ms, pie ring 1.4 s ease-out, tooltip delay 120 ms, morph 500 ms, crosshair spring stiffness 300 damping 30, tooltip damping 20 and reduced-motion branches (`app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift`). Verify: `rg -n 'MuesliChartMotion' app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` prints the role type and `swift test --package-path app/muesli-native --filter DesignTokenExportTests` passes. Evidence: MuesliChartMotion in muesli-theme.swift with exact values and tokens.json export
- [x] T009 Build the shared `MuesliBarChart` organism and its pure `MuesliBarChartLogic`: bar layout, week and month aggregation, stagger schedule, hover index, dimming, crosshair, tooltip, y domain morph and reduced-motion snap (`app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-bar-chart.swift`). Verify: `rg -n 'struct MuesliBarChart|enum MuesliBarChartLogic' app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-bar-chart.swift` prints both and `swift test --package-path app/muesli-native --filter DesignSystemOrganismTests` passes. Evidence: MuesliBarChart and MuesliBarChartLogic in design-system/organisms/muesli-bar-chart.swift
- [x] T010 Configure Daily activity on `MuesliBarChart` with the Dictated and Meetings `MuesliSegmentedControl`, subtitles, y and x ticks, dashed grid, peak white bar, Mist bars, zero baseline, busiest day footer, active days and empty range sentence (`app/muesli-native/sources/muesli-native-app/insights-view.swift`). Verify: `rg -n 'Daily activity|Busiest day|first dictation|Words dictated per day' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints the panel copy. Evidence: Daily activity card configured with the Dictated and Meetings switch, ticks, grid, footer and empty copy
- [x] T011 Build the shared `MuesliCalendarHeatmap` organism and pure `MuesliCalendarHeatmapLogic`: weekday columns, week rows, numbered cells, five-step sequential level, today outline, month paging, focus and hover tooltip, other-cell dimming, legend and streak values (`app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-calendar-heatmap.swift`). Verify: `rg -n 'struct MuesliCalendarHeatmap|enum MuesliCalendarHeatmapLogic' app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-calendar-heatmap.swift` prints both and `swift test --package-path app/muesli-native --filter DesignSystemOrganismTests` passes. Evidence: MuesliCalendarHeatmap, MuesliCalendarHeatmapLogic and MuesliCalendarHeatmapLegend in the new organism file
- [x] T012 Wire loading shimmer, reveal and reduced-motion behavior through the chart components and the page loading state (`app/muesli-native/sources/muesli-native-app/insights-view.swift`). Verify: `rg -n 'accessibilityReduceMotion' app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-bar-chart.swift app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-calendar-heatmap.swift` prints the mapping in both. Evidence: accessibilityReduceMotion wired in both organisms and the Insights shimmer

### Data, breakdowns and states

- [x] T013 Extend `InsightsSnapshot` and the store query with `meetingTypeUsage` from the applied template name with Unclassified fallback, the first-dictation destination and day, and one saved non-deleted dictation session rule shared with `appUsage` excluding Quill and computer use (`app/muesli-native/sources/muesli-core/storage-models.swift`, `dictation-store.swift`). Verify: `swift test --package-path app/muesli-native --filter InsightsTests` prints all tests passed with no failure. Evidence: store query and snapshot fields for meeting type usage, first dictation and agreed saved dictation sessions
- [x] T014 Add the `meter` accessory to `MuesliListRow` and build the paired Dictations by app and Meetings by type cards with top five rows, Other apps, Unclassified, count, percentage and empty copy (`app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift`). Verify: `rg -n 'meter|Other apps|Unclassified|No completed meetings' app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift app/muesli-native/sources/muesli-native-app/insights-view.swift` prints each. Evidence: MuesliListRow meter, stat and percent accessories and paired breakdown cards with Other apps and Unclassified
- [x] T015 Replace the word cloud with separate Dictations and Meetings word-count chip rows and keep Curiosities collapsed below All time (`app/muesli-native/sources/muesli-native-app/insights-view.swift`). Verify: `rg -n 'Most-used words|Curiosities' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints both, `rg -n 'WordFlowLayout' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints the shared layout use and `rg -n 'InsightsChipFlowLayout' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints none. Evidence: separate Dictations and Meetings chip rows on the shared WordFlowLayout at design-system/molecules/muesli-flow-layout.swift, Curiosities collapsed below All time, no page-local chip layout
- [x] T016 Add the first-dictation state with the day and destination `MuesliNotice`, Open Dictations action, single bar, one-day streaks, one-line app row, empty meetings by type and deferred sections (`app/muesli-native/sources/muesli-native-app/insights-view.swift`). Verify: `rg -n 'Your first dictation is in|Open Dictations|First dictation today|No completed meetings' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints each. Evidence: first-dictation notice, single bar, one-day streaks, one-line app row and empty meeting type copy
- [x] T017 Adapt the 740 point narrow layout: period control beside Overview, four totals in one row, Daily activity and Dictation streaks stacked, breakdowns side by side and no clipping with the 68 point rail (`app/muesli-native/sources/muesli-native-app/insights-view.swift`). Verify: `rg -n 'narrow|740' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints the narrow layout branch and `swift test --package-path app/muesli-native --filter InsightsTests` passes. Evidence: 740 point narrow layout with period control beside Overview, compact totals and stacked chart and streaks
- [x] T018 Replace the Share sheet and native share picker with the local aggregate Save image PNG at fixed points, and add the `MuesliActionBar` leading glyph detail for the privacy line with Copy summary, Ask and Actions opening `MuesliActionPanel` (`app/muesli-native/sources/muesli-native-app/insights-share-view.swift`, `design-system/organisms/muesli-action-bar.swift`). Verify: `rg -n 'NSSharingServicePicker|Share…|Copy Image' app/muesli-native/sources/muesli-native-app/insights-view.swift app/muesli-native/sources/muesli-native-app/insights-share-view.swift` prints none and `rg -n 'All stats stay on this Mac|Copy summary' app/muesli-native/sources/muesli-native-app/insights-view.swift` prints both. Evidence: local aggregate Save image PNG through NSSavePanel and MuesliActionBar with Copy summary, Ask and Actions

### Design system and docs

- [x] T019 Register Bar chart, Calendar heatmap and Stat strip in `components.json` with `page` set to `components/<name>/README.md`, write their five-heading README entries at `app/design-system/components/<name>/README.md` and HTML anchors, and update the List row, Action bar and Pane header entries and README pages in their component folders (`app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `components/bar-chart/README.md`, `components/calendar-heatmap/README.md`, `components/stat-strip/README.md`, `components/action-bar/README.md`, `components/list-row/README.md`, `components/pane-header/README.md`). Verify: `swift test --package-path app/muesli-native --filter 'DesignSystemManifestTests|DesignSystemComponentsTests'` passes with zero findings. Evidence: components.json, component folders, five-heading READMEs
- [x] T020 Update the touched `DESIGN.md` sections for motion, chart roles, component tiers and dark theme rules, export `tokens.json`, and keep `styles/mapping.md` aligned if a role value changes (`app/design-system/DESIGN.md`, `tokens/tokens.json`). Verify: `swift test --package-path app/muesli-native --filter DesignTokenExportTests` passes and `rg -n 'bar chart|calendar heatmap|motion' app/design-system/DESIGN.md` prints the updated sections. Evidence: DESIGN.md motion, chart roles and component sections with tokens.json export
- [x] T021 Align the feature catalog, manual testing playbook, changelog, architecture and source README entries with the new page, Save image and motion (`app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`). Verify: `python3 -I app/fork/conversion/convention_check.py app` prints `violations=0` and the scenario checker prints zero violations. Evidence: feature catalog, playbook, changelog, architecture and source README aligned with checkers at baseline

---

<!-- /ANCHOR:phase-2 -->

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T022 Add `InsightsBklitChartTests` with `headerShowsOriginAndReturns`, `periodControls`, `periodTotals`, `dailyBarsStaggerToReveal`, `heatmapSweepsAndShowsFocusCount`, `reducedMotionSnapsBarsAndSkipsSprings`, `rangeMorphKeepsDomainAndRollsNumbers`, `sessionCountsAgreeAcrossOverviewAndApps`, `meetingTypesGroupUnclassified`, `firstDictationShowsDestinationAndNotice`, `narrowLayoutKeepsFourTotals` and `saveImageExcludesPrivateContent`, where the privacy test proves the Save image PNG excludes transcript, person name, meeting title and email address, and add the suite to `TEST_FILTERS` (`app/muesli-native/tests/muesli-tests/insights-bklit-chart-tests.swift`, `scripts/fork.sh`). Verify: `rg -n 'InsightsBklitChartTests' scripts/fork.sh app/muesli-native/tests/muesli-tests/insights-bklit-chart-tests.swift` prints the registration and suite. Evidence: InsightsBklitChartTests with twelve named tests in insights-bklit-chart-tests.swift and registered in scripts/fork.sh
- [x] T023 Add the four board-sized render states and re-take `21-insights` and `21-insights-full`, update the screenshot indexes and contact sheet, and run `check_set.py` with plain `python3` (`app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/`). Verify: `python3 specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS` and each board render exists at its approved size. Evidence: four board renders and the updated 21-insights states rendered, indexed and check_set.py PASS
- [x] T024 Record the side-by-side check against Wide, FirstView, FirstDictation and Narrow with render paths, copy and structure notes and any explained difference (`scratch/board-check.md`). Verify: `rg -n 'Wide|FirstView|FirstDictation|Narrow' scratch/board-check.md` prints all four with a result line. Evidence: scratch/board-check.md records the four side-by-side board results
- [x] T025 Build with the fork script and run the full gate twice on the final tree, writing bound logs (`scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`). Verify: `build.log` carries the ok line and `build exit=0`, both gate logs print `gate exit=0` with equal test counts at or above 3194 and zero failures. Evidence: scratch/build.log, gate1.log and gate2.log bound to the code head with zero failures and 3255 tests
- [x] T026 Run `scripts/done-check.sh` and confirm every automated leg is OK, leaving only the operator manual and VoiceOver rows failing. Verify: `bash specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/scripts/done-check.sh` prints OK on each automated leg and FAIL only on Manual or VoiceOver rows. Evidence: scratch/done-check.log reports OK on every automated leg and FAIL only on operator Manual and VoiceOver rows
- [x] T027 Mistral review of component architecture: run the review over the new and changed components, tiers, manifest entries, README entries and page-local copies, fix every blocking finding and record the rest. Verify: `scratch/mistral-review.md` names component architecture with no blocking finding and every note has a resolution or follow-up. Evidence: scratch/mistral-review.md records the component architecture review with no blocking finding
- [x] T028 Mistral review of code style: run the review over the new and changed Swift files for sk-code style, token-only values, naming and boundaries, fix every blocking finding and record the rest. Verify: `scratch/mistral-review.md` names code style with no blocking finding. Evidence: scratch/mistral-review.md records the code style review with no blocking finding
- [x] T029 Mistral review of comments: run the review over new and changed comments for the durable why, no packet or task ids and no raw-value excuses, fix every blocking finding and record the rest. Verify: `scratch/mistral-review.md` names comments with no blocking finding and `git diff --check` plus the comment-id scan find none. Evidence: scratch/mistral-review.md records the comments review with no blocking finding
- [x] T030 Write 002's four board rows for Wide, FirstView, FirstDictation and Narrow into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` as entries in the top-level `boards` list with `child` set to `002-insights-bklit-charts`, `board` set to the board name, unique `source_id` `proposals/astra-2026-12-19/insights/project/<Board>.dc.html` for Wide, FirstView, FirstDictation and Narrow and its SHA-256 `source_hash`, `viewport` `1440x1200` for Wide, `1440x900` for FirstView and FirstDictation and `740x900` for Narrow, `region`, `fixture`, `state`, production `route`, `owner`, `test`, `render_path` `app/assets/screenshots/screens/dark/21b-insights-board-wide.png`, `21c-insights-board-first-view.png`, `21d-insights-board-first-dictation.png` and `21e-insights-board-narrow.png` and its SHA-256 `render_hash`, `code_sha` from the commit that produced the renders, `side_by_side` `Pass` and `fixes` listing every requirement id covered so REQ-001 to REQ-027 map across the four rows, preserving any rows for other children (REQ-028, parent CC-13). Verify: `rg -c '"child"[[:space:]]*:[[:space:]]*"002-insights-bklit-charts"' specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` prints 4 and done-check leg 9 prints OK with the four complete rows, matching source and render hashes, exact viewports, render paths, bound code SHAs, Pass decisions and REQ-001 to REQ-027 mapped. Evidence: the four 002 board ledger rows written with source and render hashes, viewports, code SHA, Pass decisions and REQ-001 to REQ-027 mapped
- [ ] T031 Operator: manual and VoiceOver checks in the installed app after an install when nothing is recording (`scratch/manual.md`). Verify: operator ticks each `- [x]` row in `scratch/manual.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- All P0 requirements are met with evidence and all P1 requirements are met or explicitly deferred to the operator with approval.
- The only open task is the operator's T031.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-101 [P0] Requirements documented in `spec.md`
- [ ] CHK-102 [P0] Approach defined in `plan.md` and the four approved boards in `mockups/`
- [ ] CHK-103 [P1] 011 chart role names, shared highlight and baseline checkers recorded
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] Convention checker reports 0 violations and the ratchet did not rise
- [ ] CHK-111 [P1] Chart motion, chart roles and component metrics are tokens only with no raw colour, radius, spacing, type or motion literal
- [ ] CHK-112 [P1] Code comments keep the durable why and name no packet, task, requirement or acceptance id
- [ ] CHK-113 [P0] No new native dropdown, menu, picker, context menu or popover is added and Actions opens `MuesliActionPanel`
- [ ] CHK-114 [P1] Mistral review of component architecture completed with no blocking finding
- [ ] CHK-115 [P1] Mistral review of code style completed with no blocking finding
- [ ] CHK-116 [P1] Mistral review of comments completed with no blocking finding
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `InsightsBklitChartTests` passes with all twelve named tests and is in `TEST_FILTERS`
- [ ] CHK-121 [P0] `InsightsTests`, `DesignSystemManifestTests`, `DesignSystemComponentsTests` and `DesignTokenExportTests` pass
- [ ] CHK-122 [P0] Two gate runs pass with zero failures at or above 3194 tests and equal counts
- [ ] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set with plain `python3`
- [ ] CHK-124 [P0] The recorded side-by-side check covers all four approved boards
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security and Privacy

- [ ] CHK-130 [P1] No colleague name, meeting title or email address in a tracked file
- [ ] CHK-131 [P1] No third-party reference image is tracked under the packet
- [ ] CHK-132 [P0] Save image exports aggregate figures only and no share picker or external destination remains
- [ ] CHK-133 [P1] No cloud, account, sharing or sync flow is added and all data stays on this Mac
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned and checkers at baseline
- [ ] CHK-141 [P0] Design system manifest, README, HTML catalogue, component pages and `DESIGN.md` aligned
- [ ] CHK-142 [P0] `validate.sh --strict --no-recursive` reports `RESULT: PASSED`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] New shared components live under `app/muesli-native/sources/muesli-native-app/design-system/`
- [ ] CHK-151 [P1] Packet docs, scripts, mockups and scratch logs live in the packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks are planned. The only open task after automation is the operator's manual and VoiceOver row in `scratch/manual.md`.
<!-- /ANCHOR:summary -->
