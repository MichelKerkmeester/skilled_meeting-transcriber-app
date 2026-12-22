---
title: "Acceptance Criteria: Insights redesign and bklit charts"
description: "The criteria this packet must satisfy before it may be closed, one row per requirement, each met with evidence, waived by a decision record or superseded."
trigger_phrases:
  - "insights redesign acceptance criteria"
  - "bklit chart acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Insights redesign and bklit charts

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded` row names a decision record that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts` |
| **Level** | 2 |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |
| **Date** | 2026-12-19 |
| **Scope** | Approved Insights redesign, bklit chart port and motion tokens, reconciled counts, first-dictation state, narrow layout, local Save image, design system, docs, renders, tests and done-check |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, `InsightsBklitChartTests`, `InsightsTests`, the four board renders, `scratch/board-check.md` and the four 002 rows in `../board-ledger.json` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given Insights opened from Meetings or Dictations, When the header draws, Then it shows back and forward history, that origin crumb, the Insights crumb and no old Back label, kicker or subtitle, and Back returns to the origin | `InsightsBklitChartTests.headerShowsOriginAndReturns`, render `21b-insights-board-wide`, done-check leg 4 | Met | - | InsightsBklitChartTests.headerShowsOriginAndReturns, render 21b-insights-board-wide |
| AC-002 | REQ-002 | Given the header, When it draws, Then the period control offers 30 days, 90 days, 12 months and All time, refresh keeps its busy state and help, Save image is the primary action and every control is keyboard reachable | `InsightsBklitChartTests.periodControls`, render `21b-insights-board-wide` | Met | - | InsightsBklitChartTests.periodControls, render 21b-insights-board-wide |
| AC-003 | REQ-003 | Given a selected period, When the page draws or the period changes, Then the Overview date range and the four period totals update together and the 30 day board default holds | `InsightsBklitChartTests.periodTotals`, renders `21b`, `21c`, `21e` | Met | - | InsightsBklitChartTests.periodTotals, renders 21b, 21c, 21e |
| AC-004 | REQ-004 | Given the Wide board, When the page scrolls, Then the hero is gone, lifetime figures sit in a separate All time strip and sections follow the approved order | `rg -n 'Your time with' insights-view.swift`, render `21b-insights-board-wide` | Met | - | render 21b-insights-board-wide, insights-view source scan |
| AC-005 | REQ-005 | Given Daily activity, When it draws and the metric or range changes, Then bars, ticks, dashed grid, peak and Mist colors, zero baseline, footer and tooltip follow the board and bklit chrome and long spans group by week or month | `InsightsBklitChartTests.dailyBarsStaggerToReveal`, renders `21b`, `21c`, `21d` | Met | - | InsightsBklitChartTests.dailyBarsStaggerToReveal, renders 21b, 21c, 21d |
| AC-006 | REQ-006 | Given Dictation streaks, When it draws and a cell is hovered or focused, Then current and all-time streaks sit above the numbered calendar with weekday columns, week rows, five-step scale, today outline, legend, day count and month paging | `InsightsBklitChartTests.heatmapSweepsAndShowsFocusCount`, render `21b-insights-board-wide` | Met | - | InsightsBklitChartTests.heatmapSweepsAndShowsFocusCount, render 21b |
| AC-007 | REQ-007 | Given a period with dictations and meetings, When the breakdowns draw, Then paired meter rows show counts and percentages sorted descending with Other apps and Unclassified, and overview, app and lifetime session counts agree using one saved non-deleted rule excluding Quill and computer use | `InsightsBklitChartTests.sessionCountsAgreeAcrossOverviewAndApps`, `meetingTypesGroupUnclassified`, render `21b` | Met | - | InsightsBklitChartTests.sessionCountsAgreeAcrossOverviewAndApps, meetingTypesGroupUnclassified, render 21b |
| AC-008 | REQ-008 | Given the wide page, When it reaches the word section, Then Dictations and Meetings chips sit in separate rows, the word cloud is gone and Curiosities stays collapsed below All time | `rg -n 'WordFlowLayout' insights-view.swift` prints the shared use and `rg -n 'InsightsChipFlowLayout' insights-view.swift` prints none, render `21b-insights-board-wide` | Met | - | render 21b-insights-board-wide, insights-view uses the shared TranscriberWordFlowLayout with no private copy |
| AC-009 | REQ-009 | Given lifetime holds one saved dictation, When Insights opens, Then the FirstDictation board draws the day and destination notice, single bar, one-day streaks, one-line app row, empty meeting type panel and deferred sections | `InsightsBklitChartTests.firstDictationShowsDestinationAndNotice`, render `21d-insights-board-first-dictation` | Met | - | InsightsBklitChartTests.firstDictationShowsDestinationAndNotice, render 21d |
| AC-010 | REQ-010 | Given a 740 point window with the 68 point rail, When Insights draws, Then the period control sits beside Overview, four totals stay in one row, chart and streaks stack, breakdowns stay side by side and nothing clips | `InsightsBklitChartTests.narrowLayoutKeepsFourTotals`, render `21e-insights-board-narrow` | Met | - | InsightsBklitChartTests.narrowLayoutKeepsFourTotals, render 21e |
| AC-011 | REQ-011 | Given Save image, When it runs, Then a local aggregate PNG is written at fixed points with no transcript, name, template name, meeting title or email, the share picker and share sheet are gone, and the action bar shows the privacy line with Copy summary, Ask and Actions opening TranscriberActionPanel | `InsightsBklitChartTests.saveImageExcludesPrivateContent`, `saveImageSanitizesMeetingTemplateNames`, done-check leg 5, render `21b-insights-board-wide` | Met | - | InsightsBklitChartTests.saveImageExcludesPrivateContent, saveImageSanitizesMeetingTemplateNames, done-check leg 5, render 21b |
| AC-012 | REQ-012 | Given chart reveal motion, When a chart loads, Then it uses 1100 ms cubic-bezier(0.85, 0, 0.15, 1), bar stagger ending about 1.2 s, heatmap sweep 1100 ms and 450 ms cell settle, sparkline 900 ms and pie tick 1.4 s ease-out | `InsightsBklitChartTests.dailyBarsStaggerToReveal`, `DesignTokenExportTests` | Met | - | InsightsBklitChartTests.dailyBarsStaggerToReveal, DesignTokenExportTests |
| AC-013 | REQ-013 | Given a hovered bar or heatmap cell, When the pointer or focus enters, Then the crosshair and dot spring at stiffness 300 and damping 30, the tooltip follows with damping 20, fades in and out after 120 ms and other marks dim to 0.3 | `InsightsBklitChartTests.dailyBarsStaggerToReveal`, `heatmapSweepsAndShowsFocusCount` | Met | - | InsightsBklitChartTests.dailyBarsStaggerToReveal, heatmapSweepsAndShowsFocusCount |
| AC-014 | REQ-014 | Given a period or data change, When values update, Then they morph over 500 ms with the y domain tweened, old labels fade out and new cascade in, totals roll and the reveal does not replay | `InsightsBklitChartTests.rangeMorphKeepsDomainAndRollsNumbers` | Met | - | InsightsBklitChartTests.rangeMorphKeepsDomainAndRollsNumbers |
| AC-015 | REQ-015 | Given loading or Reduce Motion, When a skeleton shows Then it has a diagonal shimmer before the reveal, and with Reduce Motion on reveals become zero or a short fade, bars snap and springs are skipped | `InsightsBklitChartTests.reducedMotionSnapsBarsAndSkipsSprings` | Met | - | InsightsBklitChartTests.reducedMotionSnapsBarsAndSkipsSprings |
| AC-016 | REQ-016 | Given the theme and tokens, When they are inspected, Then chart roles come from 011, motion and component roles live in TranscriberChartMotion and the theme, tokens.json matches the export including every declared motion and geometry role, digits are tabular and no raw value or bklit colour is present | `DesignTokenExportTests`, `DesignSystemConventionTests`, done-check leg 6 | Met | - | DesignTokenExportTests, DesignSystemConventionTests, done-check leg 6, review round 3 exported the eleven missing roles |
| AC-017 | REQ-017 | Given the design system, When the manifest, README, HTML, pages and DESIGN.md are checked, Then Bar chart, Calendar heatmap and Stat strip are registered with five-heading entries, anchors and pages, List row, Action bar and Pane header carry their changes, and shared non-component helpers stay outside the tier folders with no manifest gap | `DesignSystemManifestTests`, `DesignSystemComponentsTests`, done-check legs 4 and 6 | Met | - | DesignSystemManifestTests, DesignSystemComponentsTests, done-check leg 6, review round 3 moved the flow layout and date formatter out of the molecule tier |
| AC-018 | REQ-018 | Given the final tree, When built and gated twice, Then the fork ok line prints, both gates exit 0 with zero failures, equal counts at or above 3194 tests and InsightsBklitChartTests runs from TEST_FILTERS | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, done-check legs 2, 3 and 4 | Met | - | scratch/build.log, gate1.log and gate2.log with 3255 tests, done-check legs 2, 3 and 4 |
| AC-019 | REQ-019 | Given the render suite, When the four board-sized states and the existing Insights states are drawn, Then each file exists at its size, is indexed, check_set.py prints PASS and the side-by-side check is recorded | `scratch/render.log`, `scratch/check-set.log`, `scratch/board-check.md`, done-check leg 8 | Met | - | scratch/render.log, check-set.log, board-check.md, done-check leg 8 |
| AC-020 | REQ-020 | Given the touched docs, When the four checkers run, Then feature catalog, playbook, changelog, ARCHITECTURE and README entries are aligned and results are no worse than the captured baseline | done-check leg 7, `scratch/checkers-baseline.txt` | Met | - | done-check leg 7 and scratch/checkers-baseline.txt |
| AC-021 | REQ-021 | Given keyboard and VoiceOver use, When the page is navigated, Then charts, cells, totals, rows and header controls have labels, values, focus order and count text that never relies on hue alone, and existing input behavior stays | `InsightsBklitChartTests`, completed checklist rows CHK-003, CHK-006, CHK-008 and CHK-012 | Met | - | InsightsBklitChartTests and the checked CHK-003, CHK-006, CHK-008 and CHK-012 rows |
| AC-022 | REQ-022 | Given the diff, When it is scanned, Then no native menu, pop-up button, picker style or context menu or popover is added, tokens only, dark only, local only, no real names or email addresses and no em dash or semicolon in prose, copy or notes, and comments name no id | Done-check leg 5, `DesignSystemConventionTests`, completed checklist row CHK-023 | Met | - | done-check leg 5, DesignSystemConventionTests, CHK-023 |
| AC-023 | REQ-023 | Given the Insights sources, When they are scanned for search highlight terms, Then no search highlight call site or private highlight helper exists and the parent ledger still lists zero for 002 | `rg -n -i 'highlight|searchMatch|tint' app/native/sources/native-app/insights-view.swift`, completed checklist row CHK-024 | Met | - | done-check leg 4 Insights source scan and CHK-024 |
| AC-024 | REQ-024 | Given the snapshot fields, When InsightsTests run, Then Cotypist and model usage fields and tests still pass while their panels are absent from the default page until the operator places them | `InsightsTests`, render `21b-insights-board-wide` | Met | - | InsightsTests and render 21b-insights-board-wide |
| AC-025 | REQ-025 | Given the packet, When the build closes, Then records, defaults, open questions and implementation-summary.md match the final tree and only operator manual and VoiceOver rows stay open | done-check legs 7 and 10, docs leg | Met | - | done-check legs 7 and 10 and implementation-summary.md |
| AC-026 | REQ-026 | Given the build lane, When the checkers run at the end, Then results are no worse than scratch/checkers-baseline.txt | done-check leg 7 | Met | - | done-check leg 7 |
| AC-027 | REQ-027 | Given a lifetime with exactly one saved dictation, When Insights draws, Then the notice names its destination app and day, says today only when it is today, and Open Dictations opens Dictations, while more than one dictation does not trigger the state | `InsightsBklitChartTests.firstDictationShowsDestinationAndNotice` | Met | - | InsightsBklitChartTests.firstDictationShowsDestinationAndNotice |
| AC-028 | REQ-028 | Given the parent board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, When 002's rows are compared with the four approved boards in `proposals/astra-2026-12-19/insights`, Then the ledger holds exactly four rows for Wide, FirstView, FirstDictation and Narrow with source id and SHA-256 source hash, exact viewport (1440x1200 Wide, 1440x900 FirstView and FirstDictation, 740x900 Narrow), region, fixture and state, route, owner, test, render path to `21b-insights-board-wide`, `21c-insights-board-first-view`, `21d-insights-board-first-dictation` or `21e-insights-board-narrow` and SHA-256 render hash, code SHA bound to the rendered code, Pass side-by-side decision and fixes covering REQ-001 to REQ-027, the rows are set equal to the approved source boards and the done-check ledger leg passes | `board-ledger.json` 002 rows, done-check leg 9, T030 | Met | - | board-ledger.json 002 rows, done-check leg 9, T030 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is Met with its evidence recorded in the Verified-At column and in scratch/. No waiver is used and no decision record is required for closure. AC-028 carries 002's four board ledger rows required by parent CC-13.
<!-- /ANCHOR:closure -->
