---
title: "Implementation Summary: Phase 002 Insights redesign and bklit charts"
description: "The approved Insights redesign and bklit chart port landed in the design lane: shared breadcrumb header and origin crumb, period and lifetime stat strips, MuesliBarChart and MuesliCalendarHeatmap with the exact bklit motion tokens, reconciled session counts and meeting type breakdowns, word chip rows, first-dictation state, narrow layout, local aggregate Save image PNG, design-system entries, docs, tests, four board renders and the four 002 board ledger rows."
trigger_phrases:
  - "insights redesign implementation summary"
  - "phase 002 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts"
    last_updated_at: "2026-12-19T23:03:29.413Z"
    last_updated_by: "design-002"
    recent_action: "Fixed review round 3 and re-verified 002"
    next_safe_action: "Operator manual and VoiceOver checks in the installed app"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/board-check.md"
      - "scratch/manual.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "design-002-build-2026-12-19"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Default period is 30 days as all four approved boards draw it"
      - "Long ranges group 12 months by week and All time by month"
      - "Save image is a local 1200 by 630 aggregate PNG with no share picker"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 002 Insights redesign and bklit charts

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator. The approved Insights redesign, the bklit chart components and motion tokens, the reconciled snapshot counts, the local aggregate Save image PNG, the design-system entries, docs, tests, four board renders and the four 002 board ledger rows are built and proven. Manual checks in the running app and VoiceOver checks are deferred to the operator.

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What was built

### Header, period controls and totals

- `app/muesli-native/sources/muesli-native-app/insights-view.swift:372` `InsightsView` opens with the shared `MuesliPaneHeader` breadcrumb form at `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift:167`: back and forward history buttons, the origin crumb from `insightsReturnTab` (Meetings or Dictations), the Insights crumb with its chart glyph and the period `MuesliSegmentedControl` (30 days, 90 days, 12 months, All time) with 30 days default, refresh with its busy state and help, and the Save image primary button. The old Back label, INSIGHTS kicker and Private and on-device subtitle are gone from `insights-view.swift` and `app-state.swift`, and `insightsBackLabel` is removed.
- `InsightsPageLogic` at `insights-view.swift:132` holds the tested pure page decisions: origin label, date range label such as 20 Nov – 19 Dec 2026, period and lifetime items, breakdown folding, chart aggregation and ticks, busiest-day footer, first-dictation notice and summary copy.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stat-strip.swift:58` `MuesliStatStrip` draws the one period card of four totals (Words dictated with sessions, Words transcribed with In meetings or No meetings yet, Meetings with recorded duration, Dictation pace with words per minute) in the cells layout and the separate All time row in the inline layout. The old hero and Overview side list are removed.
- The narrow layout branch in `insights-view.swift` uses `InsightsPageLogic.isNarrow(detailWidth:)` at 900 points: the period control sits beside Overview, the compact stat strip keeps four totals in one row, Daily activity and Dictation streaks stack and the breakdowns stay side by side.

### Daily activity and bklit motion

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-bar-chart.swift:219` `MuesliBarChart` with `MuesliBarChartLogic` at line 50 draws the Daily activity plot: 30 and 90 days daily bars, 12 months weekly bars and All time monthly bars, the 0, 500, 1,000, 1,500 scale and seven x ticks, dashed grid, peak bar in `textPrimary`, other bars in `chartSeries`, zero baseline, hover and keyboard crosshair, dot, date pill, tooltip with dimmed neighbours at 0.3, busiest day and active days footer and the empty sentence.
- `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift:523` `MuesliChartMotion` carries the exact bklit values: reveal 1.1 s, bar stagger window 1.2 s, heatmap sweep 1.1 s, cell settle 0.45 s, sparkline 0.9 s, pie tick 1.4 s, morph 0.5 s, tooltip fade out delay 0.12 s, curve cubic-bezier(0.85, 0, 0.15, 1), crosshair spring stiffness 300 and damping 30, tooltip damping 20, shimmer sweep and the Reduce Motion branches. `MuesliChartMetrics` at line 613 carries the fixed chart geometry, and every declared motion and geometry role exports to the Motion collection of `app/design-system/tokens/tokens.json` through `DesignTokenExportTests`, which now fails when any declared role is missing.
- Range changes morph values and the y domain over 500 ms without replaying the reveal, tick labels and totals roll with `contentTransition(.numericText())`, the loading skeleton carries the diagonal shimmer and `accessibilityReduceMotion` snaps bars and cells and skips springs and morphs.

### Dictation streaks and breakdowns

- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-calendar-heatmap.swift:194` `MuesliCalendarHeatmap` with `MuesliCalendarHeatmapLogic` at line 33 and the `MuesliCalendarHeatmapLegend` part at line 471 draws the numbered calendar: Monday to Sunday columns, padded week rows, 4 point corners and gaps, five sequential steps from empty neutral to peak, today outlined, hover and keyboard focus tooltip, dimmed neighbours, month paging for ranges over 62 days and the Fewer words to More legend, with current streak and all-time best above it.
- `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift:74` adds the `.meter`, `.stat` and `.percent` accessories and `titleColumnWidth` to `MuesliListRow`, used by the paired Dictations by app and Meetings by type cards with five rows, Other apps folding, counts, percentages, Unclassified and the No completed meetings empty copy.
- `app/muesli-native/sources/muesli-core/storage-models.swift:946` extends `InsightsSnapshot` with `meetingTypeUsage` and `firstDictation` (with tolerant decoding) and `InsightsTotals` with `meetingDurationSeconds` at line 842. `app/muesli-native/sources/muesli-core/dictation-store.swift:3861` `cachedInsightsTotals` counts one saved non-deleted dictation record as one session excluding Quill and computer use, matching `insightsUsage`, `insightsMeetingTypeUsage` at line 3976 groups applied template names with Unclassified fallback and `insightsFirstDictation` at line 4007 fires only with exactly one saved dictation in the lifetime.
- Most-used words at `insights-view.swift` draws separate Dictations and Meetings word and count chip rows in the shared `MuesliWordFlowLayout` at `muesli-flow-layout.swift:10`. Curiosities stays collapsed below All time and loads on expansion through `InsightsCuriosityModel`. With one saved dictation the titled `MuesliNotice` info card at `design-system/molecules/muesli-notice.swift:161` shows the destination and today or the date with Open Dictations, the single bar and First dictation today footer, one-day streaks, the one-line app row, the empty meeting type card and hides the words, All time and Curiosities sections. The Cotypist and model usage fields stay in the snapshot and tests while their panels stay off the default page.

### Save image and action bar

- `app/muesli-native/sources/muesli-native-app/insights-share-view.swift:14` `InsightsShareContent` builds the aggregate-only card text and `InsightsShareRenderer` at line 89 draws the local PNG at fixed 1200 by 630 points. `insights-view.swift` Save image opens `NSSavePanel` and writes through `InsightsShareFileWriter` at line 75. The share sheet, Copy Image, Share… and `NSSharingServicePicker` are gone.
- `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift:23` adds the optional `detailSymbol` leading glyph. The Insights footer is `MuesliActionBar` with the lock glyph and All stats stay on this Mac. on the left and Copy summary ⌘C, Ask ⌘J and Actions ⌘K on the right. Ask opens the existing chat window route and Actions opens `MuesliActionPanel` at `insights-view.swift` with Refresh insights, Save image, Copy summary, Ask about activity, Open Dictations, the four periods and the two metrics.

### Design system, docs, renders and ledger

- `app/design-system/components.json` registers Bar chart (tier 2), Calendar heatmap (tier 2) and Stat strip (tier 1) with `components/<slug>/README.md` pages and dedicated galleries, and updates List row, Action bar, Pane header and Notice. The component folders hold the five-heading READMEs, relative Swift source symlinks and gallery PNG symlinks. `app/design-system/README.md` gains the five-heading entries and component page links, `app/design-system/muesli-design-system.html` gains the anchors, `app/design-system/DESIGN.md` gains the chart motion and chart components sections and `app/design-system/components/{bar-chart,calendar-heatmap,stat-strip,list-row,action-bar,pane-header}/README.md` document the new slots.
- The shared component gallery additions and updates are rendered at `app/assets/screenshots/components/dark/` as `bar-chart.png`, `calendar-heatmap.png`, `stat-strip.png` and refreshed `pane-header.png`, `action-bar.png` and `list-row.png`; the component index and contact sheet are regenerated with the manifest.
- The four approved board renders and the refreshed 21-insights states live at `app/assets/screenshots/screens/dark/` as `21b-insights-board-wide.png` (1440x1200), `21c-insights-board-first-view.png` (1440x900), `21d-insights-board-first-dictation.png` (1440x900), `21e-insights-board-narrow.png` (740x900), `21-insights.png` and `21-insights-full.png`, indexed in `screens/index.md` and on `screens/contact-sheet.html`. The side-by-side check is in `scratch/board-check.md` and the four rows are in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`.
- Docs aligned: the four Insights feature catalog entries and four playbook scenarios, `app/changelog/v0.1.1.0.md` and `app/changelog/README.md`, `app/ARCHITECTURE.md` and `app/muesli-native/sources/muesli-native-app/README.md`. Catalog line anchors shifted by the shared controller and store edits are repointed; checkers stay at the captured baseline.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:verification -->
## Verification evidence

- Build: `scratch/build.log` carries `head=d8ad27d2e250e451298e68bf21b5ba21b122539e`, the fork ok line with signature, `com.muesli.app`, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and `build exit=0`.
- Gates: `scratch/gate1.log` and `scratch/gate2.log` both passed at `head=d8ad27d2e250e451298e68bf21b5ba21b122539e` with zero failures and equal counts of 3255 tests in 300 suites at or above the 3194 floor, with `Suite "Insights bklit charts"`, `Suite "Local insights"`, `Suite "Design system catalog"`, `Suite "Design system manifest"` and `Suite "Design token export"` passing. Both gate runs used the shared gate cache while holding the shared slot.
- Renders: `scratch/render.log` carries `head=d8ad27d2e250e451298e68bf21b5ba21b122539e`, `SCREENSHOT-RENDER wrote 12 pictures`, `render exit=0` and no recorded issue. `check_set.py` with plain `python3` printed `RESULT: PASS` in `scratch/check-set.log`. `scratch/board-check.md` records Pass for Wide, FirstView, FirstDictation and Narrow. The four board renders and the component galleries are byte-identical to the round two renders; the two general Insights states were redrawn with the current-day fixture and committed at head `8df8c82df20644857b588b97984addc6bf8ddc81`.
- Board ledger: `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` holds the four 002 rows for Wide, FirstView, FirstDictation and Narrow with source SHA-256 hashes, exact viewports, render paths and SHA-256 hashes, bound code SHA `d8ad27d2e250e451298e68bf21b5ba21b122539e`, Pass decisions and `fixes` covering REQ-001 to REQ-027.
- Done-check: `scratch/done-check.log` reports OK on automated legs 1 to 9. The only FAIL lines are the unchecked operator Manual and VoiceOver rows in `scratch/manual.md`.
- Validator: `scratch/validate.log` from `validate.sh <packet> --strict` prints `RESULT: PASSED`.
- Checkers: catalog `violations=1` (known agent-terminal row), playbook `violations=0`, convention `violations=0`, README images `missing=0 unlisted=0 stale=0`, equal to the baseline in `scratch/checkers-baseline.txt`.
- Grader review: `scratch/mistral-review.md` records the component architecture, code style and comments reviews with no blocking finding, and `git diff --check` plus the comment-id scan are clean.
- Review round 1: the P1 architecture finding is fixed by using the shared `MuesliWordFlowLayout` at `insights-view.swift:952` with the page chip gap, deleting the page-local chip layout, removing its unused width metric and updating the shared layout comment. The packet records, build, gate and render logs and board ledger bind to the verification head `972b9cc11bb1aae570b1829c18b2e14011245e23`, which carries the Swift fix, the Insights catalog anchor repoint and the refreshed renders.
- Review round 2: the busiest day footer reads the active metric unit (`insights-view.swift:269`, `insights-view.swift:635`) with a meetings fixture assertion in `dailyBarsStaggerToReveal`. Save image replaces meeting template names with anonymous type ranks (`insights-share-view.swift:62`) and `saveImageSanitizesMeetingTemplateNames` proves a person-named template never reaches the PNG. `actionSections` lost its unused origin label (`insights-view.swift:333`, `insights-view.swift:417`), `levelIndex` lost its unused maximum (`muesli-calendar-heatmap.swift:93`), `MuesliCalendarHeatmap` and its legend gained accessibility label and unit parameters (`muesli-calendar-heatmap.swift:208`, `muesli-calendar-heatmap.swift:472`), `MuesliDateFormatting` owns the shared column mapping, month names, duration and day text (`muesli-date-formatting.swift:10`), the bar chart position clamps and offsets read `MuesliBarChartMetrics` (`muesli-bar-chart.swift:190`, `muesli-bar-chart.swift:204`, `muesli-bar-chart.swift:206`, `muesli-bar-chart.swift:409`) and `streaksCard` returns its branches directly from a view builder (`insights-view.swift:690`). The build, both gates and the render check ran at verification head `17686fc972504897e8b5e260ffa2ff88cf0a2d4b` on top of the round two code commit `93c8af3f1752fd807cfe5d4595c17ef1b7f3cdd5`.
- Review round 3: the token export adds the eleven missing motion and geometry roles in `design-token-export-tests.swift:159` (`tooltipFadeOut`, `chartPlotLeadingMargin`, `chartPlotTrailingMargin`, `chartPlotTopMargin`, `chartAxisLabelGap`, `chartAxisLabelSize`, `chartCardHeight`, `chartCardHeightNarrow`, `chartCardPadding`, `chartTooltipCornerRadius` and `chartLegendGap`) and regenerates `app/design-system/tokens/tokens.json`, while `everyTokenIsExported` reads both chart enum bodies (`design-token-export-tests.swift:271`, `design-token-export-tests.swift:427`) so an omission fails the gate. The shared flow layout moved out of the design-system molecule tier to `muesli-flow-layout.swift:10`, is renamed `MuesliWordFlowLayout` and updated at `models-view.swift:1239`, `models-view.swift:1403`, `models-view.swift:1526`, `models-view.swift:1792` and `insights-view.swift:941`; `MuesliDateFormatting` moved out to `muesli-date-formatting.swift:10`. Both are declared shared non-component helpers at `app/design-system/DESIGN.md:106` with no manifest entry, and the moved paths are updated at `app/ARCHITECTURE.md:153` and `app/muesli-native/sources/muesli-native-app/README.md:105`. The comments at `muesli-calendar-heatmap.swift:90`, `muesli-bar-chart.swift:75`, `muesli-theme.swift:611`, `muesli-controller.swift:1940`, `screenshot-reference-render-tests.swift:523` and `screenshot-reference-render-tests.swift:3371` now state the durable constraint without naming archived design artifacts, and the storage model MARKs at `storage-models.swift:1028` and `storage-models.swift:1046` are renumbered 40 and 41. The build, both gates, the render harness and the token check ran at verification head `d8ad27d2e250e451298e68bf21b5ba21b122539e` on top of the round three code commit `22f51a3ec446a9345b9f1f00f9ec556c082ec7c6`.

<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:operator -->
## Operator items

- Manual checks in the installed app from `scratch/manual.md`: origin crumb and Back from Meetings and Dictations, period changes, chart and heatmap hover and focus, first-dictation state and Open Dictations, Save image PNG size and contents, narrow layout and 200 percent zoom.
- VoiceOver read of the header controls, stat strip, chart bars, heatmap cells, breakdown rows and action bar.
- T031 stays open for the operator. No install, push or release was done by this lane.

<!-- /ANCHOR:operator -->

---

<!-- ANCHOR:integrator -->
## Integrator requests

- Update the parent phase map row for 002 to Done after the child commit lands.
- Keep the catalog anchor repointing for shared files in the integrator queue: `muesli-controller.swift`, `app-state.swift`, `dashboard-root-view.swift`, `muesli-list-row.swift`, `muesli-notice.swift`, `muesli-pane-header.swift`, `muesli-action-bar.swift`, `muesli-theme.swift`, `storage-models.swift`, `dictation-store.swift` and `insights-share-view.swift` shifted lines in other groups' feature catalog entries and this lane repointed them to keep the catalog checker at its baseline.
- `MuesliNotice` gained the titled info card variant in `design-system/molecules/muesli-notice.swift` for the first-dictation state; reconcile it with other lanes' notice edits in the integrator copy.
- The shared `MuesliWordFlowLayout` in `muesli-flow-layout.swift` serves the Models page and the Insights word chip rows, and the Insights page carries no local copy.
- The shared `MuesliDateFormatting` in `muesli-date-formatting.swift` now owns the Monday-first column mapping, month names, duration text and day count for the charts, Insights page and Save image content.
- The screenshot index Head is bound to the code commit `22f51a3ec446a9345b9f1f00f9ec556c082ec7c6`; re-take the full set together with the other lanes' renders at the integrator merge.
- `scripts/fork.sh` gained `InsightsBklitChartTests` in `TEST_FILTERS`; `native-dropdown-guard-tests.swift` allowlist dropped the stale `insights-view.swift` popover entry.

<!-- /ANCHOR:integrator -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The lane forked after 011 landed, from the design branch head c15b6179. Changes landed in local commits with the child Spec trailer: the design-system components and motion tokens, the Insights page and store changes with tests, the aligned docs, the render refresh and the packet close. No push and no install were done. The build ran once at the final code head, the full gate ran twice under the shared slot, the renders were re-taken with the screenshot harness, and the done-check and strict validator were rerun from the final tree. Review round 2 fixed the nine follow-up findings in one code commit, bound the screenshot indexes to it, and reran the build, both gates, the render harness, done-check and the strict validator. Review round 3 fixed the ten follow-up findings in one code commit, bound the screenshot indexes to it, and reran the same build, gate, render, done-check and validator sequence.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- The default period is 30 days because all four approved boards draw it; the longer ranges aggregate 12 months by week and All time by month.
- The chart and heatmap roles stay the 011 theme tokens; their neutral values differ slightly from the board sample hexes and are recorded in the side-by-side check.
- One saved non-deleted dictation record is one session excluding Quill and computer use across the overview, app breakdown and lifetime figures; meeting types come from the applied template name with the Unclassified fallback.
- The Cotypist and model usage snapshot fields and tests stay while their panels stay off the default page pending the operator.
- Save image replaces the share sheet with a local 1200 by 630 aggregate PNG and no share picker.
- Save image ranks meeting types as anonymous numbered rows because template names are user-edited free text that may hold a person's name.
- The Insights word chip rows use the shared `MuesliWordFlowLayout` in `muesli-flow-layout.swift`, keeping one flow layout component for both pages.
- The flow layout and the date formatter are shared helpers with no drawn surface of their own, so they live at the top level of the app sources beside the other layout helpers instead of in the design-system component tiers and carry no manifest entry.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- Manual checks in the installed app and VoiceOver checks stay with the operator in scratch/manual.md.
- The sidebar in the board renders shows the fixture library counts instead of the board sample counts, as recorded in scratch/board-check.md.
- The full screenshot set is re-taken together with the other lanes' renders at the integrator merge; this lane re-took the Insights screens and the changed component galleries.
- The done-check reports FAIL only for the unchecked operator Manual and VoiceOver rows in scratch/manual.md.
<!-- /ANCHOR:limitations -->
