---
title: "Checklist: Insights redesign and bklit charts"
description: "The working checklist for child 002 of the design review wave: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "insights redesign checklist"
  - "bklit chart checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: Insights redesign and bklit charts

One line per thing that has to be true. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned on branch `design-002` and the build lands locally in its own lane, never pushed and never installed.

## Page, header and totals

- [x] CHK-001 The custom Back label, INSIGHTS kicker and Private and on-device subtitle are gone and the shared `MuesliPaneHeader` breadcrumb shows the origin list then Insights. Met: `InsightsBklitChartTests.headerShowsOriginAndReturns`, render `21b-insights-board-wide`.
- [x] CHK-002 Back returns to Meetings or Dictations according to the origin and Insights stays off the sidebar. Met: `InsightsBklitChartTests.headerShowsOriginAndReturns`, `UpdateFailureGuidanceTests` sidebar check.
- [x] CHK-003 The period `MuesliSegmentedControl` offers 30 days, 90 days, 12 months and All time and defaults to 30 days, with refresh and Save image in the header. Met: render `21b-insights-board-wide`, `InsightsBklitChartTests`.
- [x] CHK-004 Overview shows the selected date range and one period `MuesliStatStrip` with Words dictated and sessions, Words transcribed and In meetings, Meetings and recorded duration, Dictation pace and Words per minute. Met: render `21b-insights-board-wide`, `21c-insights-board-first-view`, `21e-insights-board-narrow`.
- [x] CHK-005 The old hero is removed and the All time strip sits below the period sections with four lifetime figures. Met: render `21b-insights-board-wide`, `rg -n 'Your time with' insights-view.swift` prints none.

## Charts, heatmap and motion

- [x] CHK-006 Daily activity uses the shared `MuesliBarChart` with the Dictated and Meetings switch, board ticks, dashed grid, peak white bar, Mist bars, zero baseline, busiest day footer and active day count. Met: render `21b-insights-board-wide`, `InsightsBklitChartTests.dailyBarsStaggerToReveal`.
- [x] CHK-007 Long spans group by week for 12 months and by month for All time while 30 and 90 days stay daily. Met: `InsightsBklitChartTests.dailyBarsStaggerToReveal`.
- [x] CHK-008 Dictation streaks keeps current streak and all-time best together above the numbered `MuesliCalendarHeatmap` with weekday columns, numbered cells, five-step scale, today outline, legend, focus count and month paging. Met: render `21b-insights-board-wide`, `InsightsBklitChartTests.heatmapSweepsAndShowsFocusCount`.
- [x] CHK-009 Chart motion roles carry reveal 1100 ms and cubic-bezier(0.85, 0, 0.15, 1), bar stagger ending about 1.2 s, heatmap sweep 1100 ms, cell settle 450 ms, sparkline 900 ms, pie ring 1.4 s ease-out, crosshair spring stiffness 300 damping 30, tooltip damping 20 and 120 ms fade-out delay, morph 500 ms, diagonal shimmer and the reduced-motion mapping. Met: `InsightsBklitChartTests.reducedMotionSnapsBarsAndSkipsSprings`, `DesignTokenExportTests`.
- [x] CHK-010 Range changes morph values over 500 ms with the y domain tweened, labels fading and cascading and totals rolling without replaying the reveal. Met: `InsightsBklitChartTests.rangeMorphKeepsDomainAndRollsNumbers`.
- [x] CHK-011 Chart roles come from 011 and the theme adds motion and component metrics with no raw values and no bklit indigo. Met: `DesignSystemConventionTests`, `DesignTokenExportTests`.
- [x] CHK-012 Hovering a bar dims others to 0.3 and hovering a heatmap cell dims others to 0.3, and focus shows the day count and tooltip. Met: `InsightsBklitChartTests.heatmapSweepsAndShowsFocusCount`, `dailyBarsStaggerToReveal`.

## Breakdowns, words and states

- [x] CHK-013 Dictations by app and Meetings by type are paired `MuesliListRow` meter rows with counts, percentages, top five, Other apps and Unclassified and the meeting type comes from the applied template name. Met: `InsightsBklitChartTests.meetingTypesGroupUnclassified`, render `21b-insights-board-wide`.
- [x] CHK-014 One saved non-deleted dictation counts as one session excluding Quill and computer use, and overview, app breakdown and lifetime counts agree. Met: `InsightsBklitChartTests.sessionCountsAgreeAcrossOverviewAndApps`, `InsightsTests`.
- [x] CHK-015 Most-used words shows separate Dictations and Meetings chip rows and Curiosities stays collapsed below All time. Met: render `21b-insights-board-wide`, `InsightsBklitChartTests`.
- [x] CHK-016 The first-dictation state shows the day and destination notice with Open Dictations, the single bar, one-day streaks, one-line app row, empty meeting type copy and deferred sections. Met: render `21d-insights-board-first-dictation`, `InsightsBklitChartTests.firstDictationShowsDestinationAndNotice`.
- [x] CHK-017 The 740 point narrow layout keeps all four totals in one row, moves the period control beside Overview and stacks the chart and streaks without clipping. Met: render `21e-insights-board-narrow`, `InsightsBklitChartTests.narrowLayoutKeepsFourTotals`.
- [x] CHK-018 The Cotypist and model usage snapshot fields and tests stay green while their panels stay off the approved default page. Met: `InsightsTests`, `InsightsBklitChartTests`.

## Save image, action bar and rules

- [x] CHK-019 Save image writes a local aggregate PNG at fixed points, with no transcript, name, meeting title or email, and no share sheet, share picker or Copy Image remains. Met: `InsightsBklitChartTests.saveImageExcludesPrivateContent`, `rg` scan in done-check leg 5.
- [x] CHK-020 The footer is `MuesliActionBar` with the lock glyph and All stats stay on this Mac., Copy summary ⌘C, Ask ⌘J and Actions ⌘K opening `MuesliActionPanel`. Met: render `21b-insights-board-wide`, done-check leg 5.
- [x] CHK-021 No native menu, pop-up button, SwiftUI Menu, picker style menu, context menu or new popover is added. Met: done-check leg 5.
- [x] CHK-022 Design-system tokens only, dark only, everything stays on this Mac, invented fixtures only and no real names or email addresses. Met: `DesignSystemConventionTests`, done-check privacy leg.
- [x] CHK-023 No em dash and no semicolon in prose, notes and copy, and code comments state the durable why and name no packet or task id. Met: done-check leg 5 comment scan and prose scan.
- [x] CHK-024 Insights has zero search highlight call sites and adds no private highlight or tint helper, and any future match uses the 011 shared highlight and `MuesliMatchCount`. Met: `rg -n -i 'highlight|searchMatch|tint' app/muesli-native/sources/muesli-native-app/insights-view.swift` finds no search highlight and `InsightsBklitChartTests`.

## Design system, docs and verification

- [x] CHK-025 Bar chart, Calendar heatmap and Stat strip are registered in `components.json` with tier, model, slots, refs and pages at `components/<name>/README.md`, List row has the meter accessory and Action bar and Pane header have their updated entries. Met: `DesignSystemManifestTests`, `DesignSystemComponentsTests`.
- [x] CHK-026 README five-heading entries, HTML anchors, component folder pages at `components/<name>/README.md`, `DESIGN.md` sections and `tokens.json` export are aligned and name their open-source references. Met: done-check leg 6.
- [x] CHK-027 Catalog, playbook, changelog, README and ARCHITECTURE are aligned and the four checkers are no worse than the recorded baseline. Met: done-check leg 7.
- [x] CHK-028 The four board renders plus `21-insights` and `21-insights-full` are indexed and `check_set.py` passes with plain `python3`. Met: done-check leg 8.
- [x] CHK-029 The side-by-side check against Wide, FirstView, FirstDictation and Narrow is recorded with render paths and result. Met: `scratch/board-check.md`.
- [x] CHK-030 Build prints its ok line and two gate runs pass with zero failures, equal counts and at or above 3194 tests. Met: done-check legs 2 and 3.
- [x] CHK-031 Packet records stay consistent and `validate.sh --strict --no-recursive` prints `RESULT: PASSED`. Met: done-check docs leg and validator.
- [x] CHK-032 Mistral review of component architecture completed with no blocking finding. Met: `scratch/mistral-review.md`.
- [x] CHK-033 Mistral review of code style completed with no blocking finding. Met: `scratch/mistral-review.md`.
- [x] CHK-034 Mistral review of comments completed with no blocking finding and no packet or task ids in comments. Met: `scratch/mistral-review.md`, done-check comment scan.
- [ ] CHK-035 Operator manual and VoiceOver checks in `scratch/manual.md` after an install when nothing is recording. Open: the operator's. This is the only allowed open item.
- [x] CHK-036 The four approved boards have complete rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` for Wide, FirstView, FirstDictation and Narrow, set equal to the four approved `proposals/astra-2026-12-19/insights` boards, each with source id and SHA-256 source hash, exact viewport (1440x1200 Wide, 1440x900 FirstView and FirstDictation, 740x900 Narrow), region, fixture and state, route, owner, test, render path to `21b-insights-board-wide`, `21c-insights-board-first-view`, `21d-insights-board-first-dictation` or `21e-insights-board-narrow` and SHA-256 render hash, code SHA bound to the rendered code, Pass side-by-side decision and fixes mapping REQ-001 to REQ-027. Met: REQ-028, parent CC-13, done-check leg 9, T030.
- [x] CHK-037 Review round 1 fixed the architecture finding: the Insights word chip rows use the shared `MuesliWordFlowLayout` at `insights-view.swift:941` and the page-local flow layout copy is gone. Met: `rg -n 'WordFlowLayout|InsightsChipFlowLayout' insights-view.swift` prints the shared use and no private copy, done-check leg 4.
- [x] CHK-038 The busiest day footer reads the active metric unit, so the Meetings toggle labels its peak in meetings rather than words and a meetings fixture test guards it. Met: `InsightsBklitChartTests.dailyBarsStaggerToReveal`, `insights-view.swift:635`, done-check leg 4.
- [x] CHK-039 Save image replaces meeting template names with anonymous type ranks, so a person-named template never reaches the aggregate PNG, and a person-named template test proves it. Met: `InsightsBklitChartTests.saveImageExcludesPrivateContent`, `saveImageSanitizesMeetingTemplateNames`, `insights-share-view.swift:62`, done-check leg 5.
- [x] CHK-040 `actionSections` no longer takes the unused origin label parameter and its call site drops that argument. Met: `insights-view.swift:333`, `insights-view.swift:417`, done-check leg 4.
- [x] CHK-041 The heatmap level mapping takes only the value and the unused maximum argument is gone from the logic and view. Met: `muesli-calendar-heatmap.swift:93`, done-check leg 4.
- [x] CHK-042 `MuesliCalendarHeatmap` and `MuesliCalendarHeatmapLegend` take accessibility label and count unit parameters with dictation word defaults, so another count reuses the calendar without editing the design-system file. Met: `muesli-calendar-heatmap.swift:208`, `muesli-calendar-heatmap.swift:472`, `InsightsBklitChartTests.heatmapSweepsAndShowsFocusCount`, done-check leg 4.
- [x] CHK-043 The Monday-first column mapping and short and full date text live in one shared `MuesliDateFormatting`, read by the bar chart, heatmap and Insights page. Met: `muesli-date-formatting.swift:10`, `muesli-bar-chart.swift:64`, `muesli-calendar-heatmap.swift:47`, `insights-view.swift:259`, done-check leg 4.
- [x] CHK-044 The month-name table and duration and day count text are consolidated in `MuesliDateFormatting` with no duplicate tables or share helper copies. Met: `muesli-date-formatting.swift`, `insights-share-view.swift:48`, done-check legs 4 and 5.
- [x] CHK-045 The bar chart position clamps and offsets read `MuesliBarChartMetrics` entries instead of raw literals. Met: `muesli-bar-chart.swift:190`, `muesli-bar-chart.swift:372`, `muesli-bar-chart.swift:409`, done-check leg 4.
- [x] CHK-046 The streaks card is a `@ViewBuilder` if/else view with no `AnyView` return. Met: `insights-view.swift:690`, `rg -n 'AnyView' insights-view.swift` prints none, done-check leg 4.
- [x] CHK-047 The chart token export includes the eleven motion and geometry roles the theme declares and the charts read, `tooltipFadeOut`, `chartPlotLeadingMargin`, `chartPlotTrailingMargin`, `chartPlotTopMargin`, `chartAxisLabelGap`, `chartAxisLabelSize`, `chartCardHeight`, `chartCardHeightNarrow`, `chartCardPadding`, `chartTooltipCornerRadius` and `chartLegendGap`, `tokens.json` is regenerated to match, and the export test now fails if any declared chart motion or metric role is missing. Met: `design-token-export-tests.swift:159`, `design-token-export-tests.swift:427`, `muesli-theme.swift:523`, `DesignTokenExportTests`, done-check leg 6.
- [x] CHK-048 The shared flow layout is no longer an unregistered file in the design-system molecule tier: it moved out to `muesli-flow-layout.swift` as a shared non-component helper recorded in `DESIGN.md`, with no component manifest entry claimed and the two consuming pages using it directly. Met: `muesli-flow-layout.swift:10`, `insights-view.swift:941`, `design-system/DESIGN.md:106`, done-check leg 4.
- [x] CHK-049 The flow layout type carries the Muesli prefix as `MuesliWordFlowLayout` and all four Models call sites plus the Insights call site are updated. Met: `muesli-flow-layout.swift:10`, `models-view.swift:1239`, `models-view.swift:1403`, `models-view.swift:1526`, `models-view.swift:1792`, `insights-view.swift:941`.
- [x] CHK-050 `MuesliDateFormatting` moved out of the molecule tier folder to `muesli-date-formatting.swift` with no references left to the old path, and `DESIGN.md` names it among the shared non-component helpers. Met: `muesli-date-formatting.swift:10`, `design-system/DESIGN.md:106`, done-check leg 4.
- [x] CHK-051 The heatmap `levelIndex` comment states the fixed absolute word band rule without naming design artifacts. Met: `muesli-calendar-heatmap.swift:90`, done-check leg 4.
- [x] CHK-052 The bar chart domain comment keeps the 1, 2, 5 round tick reason and drops the mockup board scale and peak pointer. Met: `muesli-bar-chart.swift:75`, done-check leg 4.
- [x] CHK-053 The `MuesliChartMetrics` comment states the fixed unzoomed chart geometry constraint without naming design artifacts. Met: `muesli-theme.swift:611`, done-check leg 4.
- [x] CHK-054 The `insightsRenderSnapshot` comment explains the screenshot harness injects a fixed aggregate snapshot rather than naming board renders. Met: `muesli-controller.swift:1940`, done-check leg 4.
- [x] CHK-055 The screenshot render comments name the fixed snapshot harness purpose without pointing at mockup boards. Met: `screenshot-reference-render-tests.swift:523`, `screenshot-reference-render-tests.swift:3371`, done-check leg 4.
- [x] CHK-056 The storage model section MARKs are renumbered without duplicates: Insights snapshot 39, Insights Cotypist totals 40 and Folder meeting row 41. Met: `storage-models.swift:1028`, `storage-models.swift:1046`, done-check leg 4.
