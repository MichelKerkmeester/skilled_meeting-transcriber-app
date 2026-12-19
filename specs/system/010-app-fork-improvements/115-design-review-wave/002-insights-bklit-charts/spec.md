---
title: "Feature Specification: Phase 002: Insights redesign and bklit charts"
description: "Child phase 002 of the design review wave: the approved Insights redesign with the shared page header and origin crumb, period totals and lifetime row, the bklit-ported DailyActivityChart and numbered calendar heatmap with exact motion values, app and meeting type breakdowns with agreed session counts, separate word rankings, the first-dictation state, the 740 point narrow layout and a local Save image PNG."
trigger_phrases:
  - "insights redesign"
  - "insights bklit charts"
  - "daily activity chart"
  - "dictation streaks calendar"
  - "first dictation state"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 002: Insights redesign and bklit charts

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, all 4 Insights boards approved to build on 2026-12-19 |
| **Status** | Done: closed on 2026-12-19 in the design lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `design-002` planning clone. Build lane branch pending, starts after 011 lands |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/115-design-review-wave` |
| **Predecessor** | `../001-meeting-page/spec.md` |
| **Successor** | `../003-onboarding/spec.md` |
| **Handoff Criteria** | Build starts after 011 lands the shared search highlight, chart roles and tokens. All four approved Insights boards are re-rendered at their board sizes with a recorded side-by-side check and complete rows in `../board-ledger.json` with source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and mapped requirements, the build prints its ok line, two gate runs pass with zero failures and equal counts at or above 3194 tests, done-check is green except operator manual rows, and `validate.sh` prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 002** of the Design review wave phase parent `115-design-review-wave`, child 2 of 11. It plans the approved Insights redesign from `proposals/astra-2026-12-19/insights/` (four boards: Wide 1440 by 1200, FirstView 1440 by 900, FirstDictation 1440 by 900, Narrow 740 by 900, plus `DESIGN-NOTES.md` and `project/*.dc.html`) and applies the operator direction of 2026-12-19 to port bklit's chart look and micro animations to SwiftUI and the app design system as closely as possible.

**Scope Boundary:** the Insights page, its local save image export, the shared chart components and chart tokens it needs, its tests, docs, design-system entries, re-taken renders and this packet. The shared search highlight, the base chart role tokens and the common design-system foundation land first in 011. This child consumes those names and adds the chart motion and component tokens it needs. It does not change another child's surface.

**Dependencies:**
- `../011-component-library-and-search-highlight/spec.md` for the shared design-system search highlight and MuesliMatchCount, the chart role tokens (grid, axis label, crosshair, series, five-step sequential scale) and the shared component fixes.
- `app/muesli-native/sources/muesli-native-app/insights-view.swift`, `insights-share-view.swift`, `muesli-segmented-control.swift`, `muesli-list-row.swift`, `muesli-notice.swift`, `muesli-card.swift`, `muesli-action-bar.swift` and the design-system manifest at this head.
- `app/muesli-native/sources/muesli-core/storage-models.swift` and `dictation-store.swift` for `InsightsSnapshot`, `InsightsRange`, `InsightsDailyActivity`, `InsightsUsage` and meeting template fields.
- `bklit-chart-research.md` for chart geometry, chart roles and every motion value quoted in requirements REQ-012 to REQ-016.

**Sources:** the four approved boards in `mockups/project/` and `mockups/DESIGN-NOTES.md`, the operator picks page `proposals/astra-2026-12-19/operator-picks.md`, `bklit-chart-research.md`, the current screenshots `app/assets/screenshots/screens/dark/21-insights.png` and `21-insights-full.png`, and the design system in `app/design-system/`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement

The Insights page carries its own Back to Meetings header with an INSIGHTS kicker that does not match the other main-window pages and loses the route when it opens from Dictations. The old oversized hero headline stays fixed while the period changes, the daily heatmap is a tiny plot lost in a large card, the word cloud mixes dictation and meeting words in one panel, and the page scrolls long before its key numbers read. The overview session count comes from the broader daily cache while the app breakdown counts saved records and excludes Quill and computer use, so the two totals can disagree. Chart motion has no shared language, no chart or motion tokens exist, and Share opens a sheet with a native share picker and external destinations instead of one local aggregate image.

### Purpose

Rebuild Insights on the approved boards: one shared page header that names the originating list and Insights, one period card of totals under a range heading, a lifetime row below the period sections, the `MuesliBarChart` Daily activity chart and `MuesliCalendarHeatmap` ported from bklit with exact motion values and design-system tokens, paired app and meeting type breakdowns with one agreed session count, separate word ranking chip rows, a first-dictation state, the 740 point narrow layout, a local Save image PNG and the shared action bar.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read at head `bb70798c` in this clone:

```text
$ rg -n 'private var range|Text\("Share"\)|ActivityHeatmap\(' app/muesli-native/sources/muesli-native-app/insights-view.swift
17:    @State private var range: InsightsRange = .ninetyDays
194:            Label { Text("Share") } icon: { MuesliIcon(.export, size: MuesliTheme.glyphMedium) }
264:            ActivityHeatmap(activity: data.dailyActivity, metric: metric, now: data.generatedAt)

$ rg -n 'insightsReturnTab == .dictations' app/muesli-native/sources/muesli-native-app/app-state.swift
424:        insightsReturnTab == .dictations ? "Back to Dictations" : "Back to Meetings"

$ rg -n -i 'chart|sparkline|heatmap|sequential' app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift
# no output

$ python3 - <<'PY'
import json
c = json.load(open("app/design-system/components.json"))["components"]
t = json.load(open("app/design-system/tokens/tokens.json"))
print("components=%d roles=%d" % (len(c), len(t["Roles"]["color"])))
print("has_chart_roles=%s" % any("chart" in k.lower() or "series" in k.lower() or "crosshair" in k.lower() for k in t["Roles"]["color"]))
PY
components=59 roles=37
has_chart_roles=False

$ rg -c '@Test' app/muesli-native/tests/muesli-tests/insights-tests.swift
46

$ ls proposals/astra-2026-12-19/insights/png
FirstDictation.png FirstView.png Narrow.png Wide.png
```

These facts ground the requirements: the page defaults to 90 days while all four approved boards draw 30 days selected, the header is a custom Back label rather than a shared origin crumb, the heatmap is a private `ActivityHeatmap`, the theme has no chart role, the manifest has 59 components with no chart or heatmap component, and the existing Insights suite holds 46 tests.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Replace the custom Insights header with the shared page header built on `MuesliPaneHeader`: back and forward history, the originating list crumb (Meetings or Dictations), the Insights crumb, period control, refresh and Save image. Keep Insights off the sidebar.
- Put the date range and Overview heading above one `MuesliStatStrip` card of period totals: Words dictated with sessions, Words transcribed with In meetings, Meetings with recorded duration, Dictation pace with Words per minute.
- Move lifetime figures to a separate All time strip. Remove the old hero and the old Overview side list.
- Add the shared `MuesliBarChart` organism with the Daily activity configuration: Dictated and Meetings switch, bar reveal and hover motion, tooltip, grid, axis labels, busiest day footer, active day count, long-span grouping by week or month, and empty state.
- Add the shared `MuesliCalendarHeatmap` organism as a numbered calendar with numbered week cells, five-step sequential scale, weekday columns, month paging for long ranges, focus and hover counts, legend and current and all-time streak values kept together.
- Pair Dictations by app and Meetings by type cards using `MuesliListRow` rows with a meter accessory, sorted totals and percentages, top five plus Other apps and Unclassified, and one saved-dictation session rule shared with the overview.
- Replace the mixed word cloud with separate Dictations and Meetings word-count chip rows. Keep Curiosities collapsed below All time.
- Add the first-dictation state with the day and destination notice and the adjusted sections from the FirstDictation board.
- Adapt the 740 point narrow layout so the period control sits beside Overview, all four totals stay in one row, and Daily activity and Dictation streaks stack.
- Replace the Share sheet and native share picker with Save image local PNG of aggregate figures only, and put the privacy line and Copy summary, Ask and Actions shortcuts in `MuesliActionBar`. Actions opens the shared `MuesliActionPanel`.
- Add chart roles consumed from 011, add chart motion and component metrics as theme tokens, export to `tokens.json`, register new and changed components in `components.json`, README, HTML catalogue, component pages and `DESIGN.md`.
- Add the `InsightsBklitChartTests` suite, register it in `scripts/fork.sh`, re-render the screens at board sizes, record the side-by-side check and the four 002 rows in `../board-ledger.json`, run the done-check and align the touched docs.

### Out of Scope
- Another child folder or the parent map. Child 011 lands the shared highlight, chart role names and shared components first.
- Any cloud, account, sharing or sync flow. No `NSSharingServicePicker`, no Mail or Messages share destination and no remote service.
- Light mode. Dark is the only appearance.
- Native menus, pop-up buttons, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or a new `.popover`.
- A new Figma file, a live library file, install, push or rewriting earlier packets.
- Deleting the Cotypist or model usage data or tests. They stay in the snapshot, with their default placement recorded in section 10.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/muesli-native/sources/muesli-native-app/insights-view.swift` | Modify | Shared page header, Overview period strip, chart and heatmap panels, breakdown rows, word chips, first-dictation notice, narrow layout and action bar |
| `app/muesli-native/sources/muesli-native-app/insights-share-view.swift` | Modify | Local Save image PNG of aggregate figures only, remove the share sheet actions and `NSSharingServicePicker` |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-bar-chart.swift` | Create | Shared `MuesliBarChart` organism, chart geometry, hover, tooltip, reveal and morph behaviour |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-calendar-heatmap.swift` | Create | Shared `MuesliCalendarHeatmap` organism with numbered cells, sequential scale, focus count and month paging |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stat-strip.swift` | Create | Shared `MuesliStatStrip` tier 1 molecule for the period and lifetime totals row |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | Modify | Consume 011 chart roles, add chart motion roles and component metrics with reduced-motion mapping |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | Modify | Add the meter accessory and keep search highlight slots on the shared row |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift` | Modify | Add the optional leading glyph with the detail line for the privacy note |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift` | Modify | Shared breadcrumb header variant showing the origin list and Insights |
| `app/muesli-native/sources/muesli-core/storage-models.swift`, `dictation-store.swift` | Modify | Meeting type usage, first-dictation destination and day, and agreed saved-dictation session counts |
| `app/muesli-native/sources/muesli-native-app/app-state.swift`, `muesli-controller.swift`, `dashboard-root-view.swift` | Modify | Origin route and crumb, Copy summary, Ask, Actions panel and local Save image wiring |
| `app/muesli-native/tests/muesli-tests/insights-bklit-chart-tests.swift` | Create | `InsightsBklitChartTests` suite covering the chart, heatmap, counting, motion and first-dictation rules |
| `app/muesli-native/tests/muesli-tests/insights-tests.swift`, `screenshot-reference-render-tests.swift` | Modify | Updated snapshot and count tests plus the four board-sized render states |
| `scripts/fork.sh` | Modify | Add `InsightsBklitChartTests` to `TEST_FILTERS` |
| `app/design-system/tokens/tokens.json`, `components.json`, `README.md`, `muesli-design-system.html`, `DESIGN.md`, `components/bar-chart/README.md`, `components/calendar-heatmap/README.md`, `components/stat-strip/README.md`, `components/action-bar/README.md`, `components/list-row/README.md`, `components/pane-header/README.md` | Modify/Create | Chart roles and motion tokens, new component entries, five-heading README entries, HTML anchors, component folder pages and touched `DESIGN.md` sections |
| `app/feature-catalog/search-and-insights/insights.md`, `insights-share.md`, `word-analytics.md`, `insights-word-analysis.md` | Modify | Aligned feature behavior and copy |
| `app/manual-testing-playbook/search-and-insights/insights.md`, `insights-share.md`, `word-analytics.md`, `insights-word-analysis.md` | Modify | Aligned manual scenarios |
| `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`, `app/muesli-native/sources/muesli-native-app/README.md` | Modify | Changelog, architecture and source README entries |
| `app/assets/screenshots/screens/dark/`, `index.md`, `contact-sheet.html` | Modify/Create | Re-taken Insights renders at approved sizes and updated indexes |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Four 002 board ledger rows for Wide, FirstView, FirstDictation and Narrow with source and render hashes, exact viewports, render paths, bound code SHA, Pass decisions and mapped requirements (parent CC-13) |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The page header is the shared main-window header built on `MuesliPaneHeader` and shows the originating list then Insights: back and forward history buttons, the origin crumb (Meetings or Dictations, matching `insightsReturnTab`), the Insights crumb with its chart glyph, and the old Back to Meetings or Back to Dictations label, INSIGHTS kicker and Private and on-device subtitle removed. Back returns to the originating list. Insights stays off the sidebar. |
| REQ-002 | The header carries the period `MuesliSegmentedControl` with 30 days, 90 days, 12 months and All time, a refresh button that keeps its busy state and help, and the Save image primary button. Every header control is keyboard reachable and separately labelled. |
| REQ-003 | The Overview heading shows the selected range as a date range in the board format (for example 20 Nov – 19 Dec 2026). One period `MuesliStatStrip` card shows four totals for the selected period: Words dictated with its session count, Words transcribed with In meetings, Meetings with recorded duration and Dictation pace with Words per minute. Changing the period updates the date range, every figure, the chart, the heatmap, the breakdowns and the word rankings together. The board's 30 days selection is the default pending the operator. |
| REQ-004 | Lifetime figures move out of the old hero into a separate All time strip below the period sections: words dictated, words transcribed, meetings and dictation pace. The old oversized hero card and the old Overview side list are removed. The section order is Overview, Daily activity beside Dictation streaks, Dictations by app beside Meetings by type, Most-used words, All time, Curiosities. |
| REQ-005 | Daily activity renders a `MuesliBarChart` configured as the Daily activity chart with the Untitled UI bar chart look and bklit geometry and motion. One bar per day for 30 and 90 days, weekly bars for 12 months and monthly bars for All time (default pending the operator). A compact `MuesliSegmentedControl` switches Dictated and Meetings with the subtitle Words dictated per day or Meetings recorded per day. The peak or current bar draws in white, other non-zero bars in Mist, zero days as a 2 point baseline. The footer shows Busiest day with its date and value and the active day count. Hover or focus draws the crosshair, series dot, date pill and tooltip and dims other bars to 0.3. The y ticks (0, 500, 1,000 and 1,500 in the board), seven x ticks (20 Nov, 25 Nov, 1 Dec, 6 Dec, 11 Dec, 16 Dec and 19 Dec in the 30 day board), horizontal dashed grid at (4, 4), five rows, faded edges, 40 point plot margin and 2 to 1 aspect follow the bklit chrome and the board scale. An empty range draws a quiet zero line and a short sentence. |
| REQ-006 | Dictation streaks keeps current streak and all-time best together above a numbered `MuesliCalendarHeatmap`: weekday columns Mon to Sun, week rows, numbered cells, 4 point cell corners and 4 point gaps per the board, the five-step sequential scale from empty neutral to peak, today outlined in white, and the legend Fewer words to More with 12 point swatches. Hover or keyboard focus shows that day's count and date in an in-surface tooltip and accessibility value. Longer ranges page through months. The panel is 340 points wide beside the chart in the wide layout. |
| REQ-007 | Dictations by app and Meetings by type render as paired `MuesliCard` panels of `MuesliListRow` rows with a meter accessory: icon, name, meter bar, count and percentage, sorted descending, with header totals such as 184 sessions and 24 meetings. Show five rows, fold remaining apps into Other apps, and group meetings without a template type under Unclassified using the applied template name as meeting type. Count one saved non-deleted dictation record as one session, excluding Quill and computer use, and use that same count for the overview sessions, the app breakdown and the lifetime figures so they agree. A period with no meetings shows No completed meetings and Finish a transcript to see meeting types and common words here. |
| REQ-008 | Most-used words has separate Dictations and Meetings chip rows (word plus count chips that wrap, top five per board) and replaces the mixed-size word cloud. Curiosities stays collapsed by default below All time and loads on expansion through the existing curiosity loader. Both word rankings fit before the collapsed Curiosities row on the 1440 by 1200 Wide board. |
| REQ-009 | With one saved dictation lifetime the page draws the FirstDictation board: period totals show 24 words in 1 session, 0 words transcribed with No meetings yet, 0 meetings with 0 min recorded and the pace. Daily activity shows the single white bar with footer First dictation today 24 words and 1 of 30 days active. Streaks show 1 day current and 1 day all-time best. A `MuesliNotice` reads Your first dictation is in <app> with the actual day (today or the date), Dictate again tomorrow to reach a two-day streak and Open Dictations. The app panel shows Notes with 1 session · 24 words and the meeting type panel shows the empty copy. Word rankings, All time and Curiosities wait until repeated words or more data. |
| REQ-010 | At 740 points with the 68 point rail the period control sits beside Overview, all four period totals stay in one row, Daily activity and Dictation streaks stack full width, the breakdowns stay side by side and the header keeps back, forward, the origin crumb, refresh and Save image. Nothing clips. Existing zoom, 200 percent minimum window and rail behaviour keep working. |
| REQ-011 | Save image is the header's primary button and writes a local PNG of aggregate figures only (range label, period totals, streaks and aggregate breakdowns, with anonymous meeting type ranks and no transcript, person name, template name, meeting title or email address) at fixed points independent of window zoom. `saveImageExcludesPrivateContent` proves the PNG excludes transcript, person name, meeting title and email address. The Share sheet, Copy Image, Share… and `NSSharingServicePicker` leave Insights. The footer is the shared `MuesliActionBar` with a lock glyph and All stats stay on this Mac. on the left and Copy summary ⌘C, Ask ⌘J and Actions ⌘K on the right. Copy summary copies the local aggregate summary, Ask runs the existing Ask route and Actions opens `MuesliActionPanel`. No cloud, account, sharing or sync flow is added. |
| REQ-012 | Chart reveal motion uses the exact bklit values: line and area clip reveal left to right over 1100 ms with cubic-bezier(0.85, 0, 0.15, 1), bars grow from zero with a stagger that ends the whole set in about 1.2 s with the same easing, heatmap cells sweep in left to right over 1100 ms with each cell fading and settling over 450 ms, sparklines draw over 900 ms with the same easing, and pie ticks light up around the ring over 1.4 s ease-out. |
| REQ-013 | Hover motion uses the exact bklit values: the crosshair and dot spring with stiffness 300 and damping 30, the tooltip panel follows with damping 20, the tooltip fades in on first hover and out after a 120 ms delay, hovering a bar dims other bars to 0.3 and hovering a heatmap cell dims other cells to 0.3. |
| REQ-014 | Data and range changes morph values in place over 500 ms with the y domain tweening and never replay the reveal. Old y labels fade out and new ones cascade in. Totals and centre numbers roll to the new value with `contentTransition(.numericText())`. |
| REQ-015 | Chart loading shows a skeleton with a diagonal shimmer, then the reveal. With `accessibilityReduceMotion` on, reveals become zero or a short fade, bars snap, morphs become a short fade or snap and springs are skipped. The motion roles carry this mapping. |
| REQ-016 | Chart roles live in the design system tokens: grid, axis label, crosshair, series and a five-step sequential scale. 011 lands those roles first and 002 consumes them by name, never as raw values. 002 adds the chart motion roles (durations, cubic-bezier curve, stagger, springs, morph, shimmer, reduced-motion mapping) and component metrics as theme tokens in `MuesliChartMotion` and the theme, exports them to `app/design-system/tokens/tokens.json` with `DesignTokenExportTests`, uses the app type scale with tabular digits, and never imports a bklit colour. |
| REQ-017 | Every new or changed shared component is registered in `app/design-system/components.json`, gets a five-heading README entry, a component page at `app/design-system/components/<name>/README.md` (operator amendment A1) and an anchor in `app/design-system/muesli-design-system.html`, and its touched sections in `app/design-system/DESIGN.md` are updated. New shared components are Bar chart (`MuesliBarChart`), Calendar heatmap (`MuesliCalendarHeatmap`) and Stat strip (`MuesliStatStrip`). List row gains the meter accessory and Action bar gains the leading glyph detail slot. Each entry names its open-source reference (Untitled UI first, then shadcn/ui, Radix or React Aria). Components follow the atom, molecule and organism tiers with one shared component per pattern and no page-local copies. Stat strip is a tier 1 molecule at `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stat-strip.swift`, while Bar chart and Calendar heatmap are tier 2 organisms in `design-system/organisms/`. Shared helpers that draw no component of their own, such as the chip flow layout and the date formatter, live outside the component tier folders and the manifest. |
| REQ-018 | `InsightsBklitChartTests` in `app/muesli-native/tests/muesli-tests/insights-bklit-chart-tests.swift` covers `headerShowsOriginAndReturns`, `periodControls`, `periodTotals`, `dailyBarsStaggerToReveal`, `heatmapSweepsAndShowsFocusCount`, `reducedMotionSnapsBarsAndSkipsSprings`, `rangeMorphKeepsDomainAndRollsNumbers`, `sessionCountsAgreeAcrossOverviewAndApps`, `meetingTypesGroupUnclassified`, `firstDictationShowsDestinationAndNotice`, `narrowLayoutKeepsFourTotals` and `saveImageExcludesPrivateContent`. It is registered in `scripts/fork.sh` `TEST_FILTERS` and the existing `InsightsTests` suite keeps passing. The fork build prints its ok line and two full gate runs pass with zero failures, equal counts and at or above 3194 tests. |
| REQ-019 | Insights is re-rendered at the approved board sizes: Wide 1440 by 1200, FirstView 1440 by 900, FirstDictation 1440 by 900 and Narrow 740 by 900, plus the existing `21-insights` and `21-insights-full` states. The renders are indexed and the packet's `scripts/check_set.py` passes with plain `python3`. A side-by-side check against each of the four approved boards is recorded with the render paths and the result in `scratch/board-check.md` and in the four 002 rows of `../board-ledger.json`. |
| REQ-020 | Touch docs are aligned: `app/feature-catalog/search-and-insights/insights.md`, `insights-share.md`, `word-analytics.md` and `insights-word-analysis.md`, the same four under `app/manual-testing-playbook/search-and-insights/`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md` and `app/muesli-native/sources/muesli-native-app/README.md`. Feature catalog anchors, playbook scenarios, convention checker and README image checker stay at their captured baselines. |
| REQ-021 | Charts, heatmap cells, totals, breakdown rows and header controls keep keyboard focus order, accessibility labels and values, non-hue cues (number and text labels, never colour alone), period-change VoiceOver announcements and reduced motion. Existing keyboard, focus, IME, undo and selection behaviour stays. |
| REQ-022 | Every menu, picker or dropdown goes through `MuesliActionPanel`, never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover`. Design-system tokens only with the convention ratchet never raised, dark only, everything stays on this Mac, invented fixtures only with no real names or email addresses. No em dashes and no semicolons in prose or copy. Code comments explain the durable why only and never name packet, task, requirement or acceptance ids. |
| REQ-023 | Insights shows no search results and the parent ledger in section 5.1 lists zero search highlight call sites for 002. The page adds no private highlight or tint helper. Any future search match uses the 011 shared search highlight and `MuesliMatchCount`. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-024 | The Cotypist totals and model usage fields stay in `InsightsSnapshot` and their tests stay green even though the approved boards do not draw them. Default pending operator: hide those two panels from the default page until the operator places them. |
| REQ-025 | Update the packet records, defaults and open questions in this spec, plan, tasks, acceptance criteria and checklist as the work lands, write `implementation-summary.md` with the files changed and verification results, and keep manual and VoiceOver rows in `scratch/manual.md` for the operator only. |
| REQ-026 | Capture the checker baselines before the first code change in `scratch/checkers-baseline.txt` and keep `catalog`, `playbook`, `convention` and `README image` results no worse than that baseline after the change. |
| REQ-027 | The first-dictation state triggers only when the lifetime holds exactly one saved non-deleted dictation record. Its notice uses the destination app name and the day of that dictation (today when it is today, otherwise the date) and Open Dictations opens the Dictations page. |
| REQ-028 | Board ledger rows (parent CC-13). Write 002's four rows for the approved Wide, FirstView, FirstDictation and Narrow boards into `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` in the `boards` list with `child` set to `002-insights-bklit-charts`. Each row records its `board` name and unique `source_id` and `source_hash` from `proposals/astra-2026-12-19/insights/project/`, exact `viewport` (1440x1200 for Wide, 1440x900 for FirstView and FirstDictation, 740x900 for Narrow), proposed `region` for comparisons, `fixture`, `state`, production `route`, `owner`, `test`, actual `render_path` and `render_hash` under `app/assets/screenshots/screens/dark/`, `code_sha` bound to the rendered code, `side_by_side` decision and `fixes` naming every requirement id the row covers. The four rows are set equal to the four approved source boards and map REQ-001 to REQ-027 to their rows. The child closes only with two passing child gate runs, the automated done-check and the complete ledger rows. A collage, screenshot viewer, repeated render or deferred board cannot close the child. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`, which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All four approved boards are re-rendered at their board sizes and the recorded side-by-side check equals the mockups in structure, copy and motion values, with every difference explained.
- **SC-002**: Build prints its ok line and two gate runs pass with zero failures, equal counts and at or above 3194 tests including `InsightsBklitChartTests`.
- **SC-003**: Chart motion roles carry every value in REQ-012 to REQ-015 and the tokens export matches the theme.
- **SC-004**: Session counts agree across overview, app breakdown and lifetime totals, and meeting types group unclassified meetings correctly.
- **SC-005**: done-check passes every automated leg with only operator manual and VoiceOver rows left open, and `validate.sh` prints `RESULT: PASSED`.
- **SC-006**: New and changed components are registered in the manifest, README, HTML catalogue, component pages and `DESIGN.md`, with docs and checkers at baseline.
- **SC-007**: The parent `board-ledger.json` holds 002's four complete rows for Wide, FirstView, FirstDictation and Narrow, set equal to the four approved `proposals/astra-2026-12-19/insights` boards, with source id and SHA-256 hash, exact viewport, region, fixture and state, route, owner, test, render path and SHA-256 hash, code SHA bound to the rendered code, Pass side-by-side decision and all REQ-001 to REQ-027 mapped in `fixes`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:design -->
## 6. DESIGN

The four boards in `mockups/project/` are the visual source of truth and `mockups/DESIGN-NOTES.md` carries the approved rationale. `Wide.dc.html` is 1440 by 1200, `FirstView.dc.html` is 1440 by 900, `FirstDictation.dc.html` is 1440 by 900 and `Narrow.dc.html` is 740 by 900. Exact copy, pixel sizes, radii, colors and section order come from those files.

Where the bklit reference defaults differ from the approved boards, the approved boards win for layout and the bklit rules win for motion: numbered calendar cells use the board's weekday columns, week rows, 24 point (20 point narrow) cells, 4 point corners and 4 point gaps, while the sweep, settle, dimming and scale behaviours follow bklit. Chart roles are the app's own roles from 011: grid, axis label, crosshair, series and a five-step sequential scale. The type scale is the app type scale with tabular digits. The bklit indigo series colour is never imported.

New shared components follow the method in `app/design-system/component-entry-template.md`: Untitled UI's bar chart and calendar first, then shadcn/ui, Radix or React Aria where Untitled UI has no counterpart. References are named in each README entry. Components keep atom, molecule and organism tiers, one shared component per pattern, and no page-local copies.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:source-coverage -->
## 7. SOURCE COVERAGE

Source counts match the parent section 5.5 for this child: 4 mockup boards, 0 High, 0 Medium, 0 Low findings.

| Source | What it covers | Requirements |
|--------|----------------|--------------|
| `mockups/project/Wide.dc.html` 1440 by 1200 | Full page header, Overview range and totals, Daily activity and Dictation streaks, breakdowns, Most-used words, All time, Curiosities, action bar | REQ-001 to REQ-008, REQ-011 to REQ-017, REQ-020 to REQ-023 |
| `mockups/project/FirstView.dc.html` 1440 by 900 | First viewport without scrolling, header and controls, Overview and chart and streaks and breakdowns | REQ-001 to REQ-008, REQ-011, REQ-021 |
| `mockups/project/FirstDictation.dc.html` 1440 by 900 | First-dictation notice, single bar, one-day streaks, empty meetings by type, deferred sections | REQ-003, REQ-005, REQ-009, REQ-027 |
| `mockups/project/Narrow.dc.html` 740 by 900 | 68 point rail, period control beside Overview, four totals in one row, stacked chart and streaks, narrow calendar and typography | REQ-010, REQ-021 |
| `DESIGN-NOTES.md` | Page header origin, lifetime row, chart card, numbered calendar, breakdowns, word rankings, first dictation, narrow layout, local Save image and action bar | REQ-001 to REQ-011, REQ-024 to REQ-027 |
| `bklit-chart-research.md` | Chart geometry, chart roles, exact motion values, reduced motion and colour and type rules | REQ-005, REQ-006, REQ-012 to REQ-016 |
| Parent cross-cutting requirements 5.1 to 5.4 and 5.6 | Operator rules, design-system first, child acceptance, search highlight ledger and board ledger | REQ-016 to REQ-023, REQ-026, REQ-028 |
<!-- /ANCHOR:source-coverage -->

---

<!-- ANCHOR:risks -->
## 8. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Child 011 lands the shared search highlight, chart role tokens and shared component fixes first | High if absent | Wait for 011 or read its landed names, consume them and never duplicate a token or raw value |
| Dependency | `InsightsSnapshot` has no meeting type usage and its overview session cache includes Quill and computer-use records | High | Extend the snapshot with applied template names and reconcile the saved-record count in one store query with tests |
| Risk | Broader daily cache and saved dictation counts disagree | High | One counting rule for overview sessions, app breakdown and lifetime, covered by `sessionCountsAgreeAcrossOverviewAndApps` |
| Risk | SwiftUI springs differ from Motion in bklit | Medium | Keep the exact stiffness and damping values in chart motion tokens and tune only by eye against the recorded values |
| Risk | Long ranges create hundreds of bars or unreadable labels | Medium | Aggregate 12 months by week and All time by month, keep seven x ticks and test the aggregation boundaries |
| Risk | Save image could export names, meeting titles or post-meeting content | High | Aggregate-only renderer with `saveImageExcludesPrivateContent` and no share destinations |
| Risk | Narrow 740 by 900 clips totals or calendar | Medium | Dedicated narrow layout and a board-sized render with a recorded side-by-side check |
| Risk | First-dictation detection misfires when the selected range has one record but lifetime has many | Medium | Detect on lifetime count, keep the rule pure and test both cases |
| Risk | Convention ratchet could rise with chart literals | Medium | Put every duration, radius, spacing and color in tokens and keep component metrics in the component namespace |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 9. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator:

1. The default period starts at 30 days because all four boards draw 30 days selected, while the current code defaults to 90 days.
2. Long ranges group 12 months into weekly bars and All time into monthly bars. 30 and 90 days stay daily.
3. The Cotypist panel and model usage ranking are not drawn on the approved boards. Their snapshot fields and tests stay, but the panels are hidden from the default page until the operator places them.
4. Save image replaces the Share sheet and the external share picker with one local 1200 by 630 aggregate PNG, written through a local save panel at fixed points.
5. The first-dictation state triggers on exactly one saved non-deleted dictation in all time. Its notice says today when the dictation is today and otherwise names the date.
6. The origin crumb uses the stored return tab label (Meetings or Dictations) and back returns there. Forward history uses the existing navigation history.
7. Where the board and bklit defaults differ, board geometry and copy win and bklit motion and behavior rules win.
8. Chart role names come from 011. If a role is missing, 002 adds the token with its export and records the dependency rather than a raw value.
9. The bar chart and heatmap are tier 2 organism components and the stat strip is a tier 1 molecule, all with pure behaviour models, so 002 adds no page-local chart recipe.
10. 002's four side-by-side results are recorded in `scratch/board-check.md` and in the four 002 rows of `../board-ledger.json`, verified by done-check leg 9.

Open questions for the operator: none blocking. The operator may change any default above during the build lane.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Approved boards**: `mockups/project/Wide.dc.html`, `FirstView.dc.html`, `FirstDictation.dc.html`, `Narrow.dc.html` and `mockups/DESIGN-NOTES.md`
- **Parent spec**: `../spec.md` and the parent map `specs/system/010-app-fork-improvements/spec.md`
- **Board ledger**: `../board-ledger.json` under the phase parent, populated by the build lane with the four 002 rows
- **Child 011**: `../011-component-library-and-search-highlight/spec.md` for the shared highlight and chart roles
- **Chart reference**: `/Users/michelkerkmeester/muesli-recovery/proposals/astra-2026-12-19/bklit-chart-research.md`
- **Design system**: `app/design-system/README.md`, `components.json`, `tokens/tokens.json`, `muesli-design-system.html` and `DESIGN.md`
- **Current renders**: `app/assets/screenshots/screens/dark/21-insights.png` and `21-insights-full.png`
- **Model packets**: `specs/system/010-app-fork-improvements/112-merged-meetings-browser/` and `110-design-system-conformance/`
- **Graph metadata**: `graph-metadata.json`
