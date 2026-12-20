---
title: "Insights"
description: "The Insights screen shows period and lifetime dictation totals, a daily activity bar chart, a numbered dictation streaks calendar, app and meeting type breakdowns, separate word chips, a first-dictation state and a local Save image PNG."
trigger_phrases:
  - "insights"
  - "daily activity chart"
  - "dictation streaks"
  - "word chips"
  - "activity heatmap"
version: 1.0.0.0
---

# Insights

## 1. OVERVIEW

The Insights screen shows period and lifetime dictation totals, a daily activity bar chart, a numbered dictation streaks calendar, app and meeting type breakdowns, separate word chips and a first-dictation state for a selected time range.

A person opens it from the Insights row in the Capture group of the sidebar, from a figure in the gray line under the search field of the Meetings or Dictations screen, and from "Open insights" in their action panels. The Insights row carries the chart glyph, the label Insights and its numbered Command shortcut, and a saved sidebar order from before Insights gains the row once at the end of Capture without losing its arrangement. The stat strip routes stay. The shared breadcrumb header names the originating list (Meetings or Dictations) then Insights, and Back returns to that list.

---

## 2. HOW IT WORKS

The header is the shared `MuesliPaneHeader` breadcrumb form with back and forward history buttons, the origin crumb, the Insights crumb, a `MuesliSegmentedControl` period picker with "30 days", "90 days", "12 months" and "All time", a refresh button that keeps its busy state and help, and the Save image primary button. The period defaults to 30 days. Changing the period updates the date range, the totals, the chart, the heatmap, the breakdowns and the word chips together. The previous snapshot stays mounted while the new range loads, so the chart and heatmap keep their state and morph in place without replaying the reveal.

The Overview heading names the selected date range. One `MuesliStatStrip` card shows four period totals: Words dictated with its session count, Words transcribed with "In meetings" or "No meetings yet", Meetings with the recorded duration and Dictation pace with words per minute. Lifetime figures sit in a separate All time inline strip below the period sections. The old hero and side list are gone.

Daily activity is a `MuesliBarChart` with a compact "Dictated" and "Meetings" switch. It draws one bar per day for 30 and 90 days, weekly bars for 12 months and monthly bars for All time. The peak bar draws in `textPrimary`, other non-zero bars in `chartSeries` and zero days as a baseline. The footer names the busiest day and the active day count. Hover or keyboard focus draws the crosshair, dot, date pill and tooltip, dims other bars to 0.3 and fades the tooltip in over the `tooltipFadeIn` role and out after the delay over `tooltipFadeOut`. The chart uses the `MuesliChartMotion` reveal, stagger, morph and Reduced Motion roles.

Dictation streaks keeps the current streak and all-time best above a `MuesliCalendarHeatmap`: Monday to Sunday columns, week rows, numbered cells, the five-step sequential scale, today outlined, the Fewer words to More legend, a hover or focus tooltip and month paging for long ranges.

Dictations by app and Meetings by type are paired cards of `MuesliListRow` meter rows with an icon, name, meter, count and percentage sorted descending. The rows are display-only and carry no button action for VoiceOver. The top four named rows plus Other apps fill the app card, and meetings without a template type group under Unclassified. One saved non-deleted dictation counts as one session, excluding Quill and computer use, and the same count feeds the overview sessions, the app breakdown and the lifetime totals. A period with no meetings shows No completed meetings.

Most-used words draws separate Dictations and Meetings chip rows and no mixed word cloud. Curiosities stays collapsed below All time and loads on expansion. With exactly one saved dictation in the lifetime, the FirstDictation state shows the day and destination notice with Open Dictations, the single bar, one-day streaks, the one-line app row and the empty meeting type card, and hides the word chips, All time and Curiosities.

Save image renders a local aggregate PNG at 1200 by 630 with the range label, period totals, streaks and aggregate breakdowns, ranking meeting types anonymously with no template names and no transcript, person name, meeting title or email address. It opens a save panel and writes the file locally. The sheet, Copy Image and system share picker are gone. The footer is `MuesliActionBar` with a lock glyph and "All stats stay on this Mac." on the left and Copy summary, Ask and Actions on the right. Actions opens `MuesliActionPanel`.

The page adapts to the 740 point narrow layout: the period control sits beside Overview, the four compact totals stay in one row, Daily activity and Dictation streaks stack full width and the breakdowns stay side by side with the narrow padding, label column and hidden percent accessory. The Cotypist and model usage snapshot fields stay in the model and tests while those panels stay off the default page until the operator places them.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/insights-view.swift` | Handler | line 372: InsightsView declares the screen, its page logic, header, totals, chart, streaks, breakdowns, words and first-dictation state |
| `muesli-native/sources/muesli-native-app/insights-share-view.swift` | Handler | line 89: InsightsShareRenderer draws the local aggregate PNG and the file writer saves it |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `insightsSnapshot` loads the data off the main actor and `closeInsights` returns to the origin tab |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 3481: insightsSnapshot builds the totals, meeting type usage, first dictation and word rankings |
| `muesli-native/sources/muesli-core/storage-models.swift` | Shared | line 957: InsightsSnapshot, `InsightsTotals`, `InsightsFirstDictation` and `InsightsRange` define the snapshot |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | line 717: InsightsView renders the screen for the Insights tab and wires the Ask and Open Dictations routes |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stat-strip.swift` | Design system | line 58: MuesliStatStrip draws the period cells and the inline All time row |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-bar-chart.swift` | Design system | line 219: MuesliBarChart and `MuesliBarChartLogic` draw Daily activity |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-calendar-heatmap.swift` | Design system | line 194: MuesliCalendarHeatmap and `MuesliCalendarHeatmapLogic` draw Dictation streaks |
| `muesli-native/sources/muesli-native-app/insights-view.swift` | Handler | line 372: InsightsView declares the screen and its panels |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `insightsSnapshot` loads the data off the main actor and `closeInsights` returns to the previous tab |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | `insightsSnapshot` builds totals, daily activity, streaks and top words |
| `muesli-native/sources/muesli-core/storage-models.swift` | Shared | `InsightsSnapshot` and `InsightsRange` define the snapshot |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Renders the screen for the Insights tab |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Shared | The sidebar tab is labeled "Insights" |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stats-line.swift` | Handler | `MuesliStatsLine` figures call `onSelect` to open a section |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/insights-tests.swift` | Automated test | Checks snapshot ranges, saved dictation sessions, meeting types, first dictation, heatmap paging and share rendering |
| `muesli-native/tests/muesli-tests/insights-bklit-chart-tests.swift` | Automated test | Checks the header, period controls, totals, chart stagger and ticks, heatmap levels, reduced motion, range morph, session agreement, meeting types, first dictation, narrow totals and save image privacy |

---

## 4. SOURCE METADATA

- Group: Search and insights
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `search-and-insights/insights.md`
- Origin: upstream

Related references:
- [insights-share.md](insights-share.md) - Saves the aggregate snapshot as a local PNG
- [insights-word-analysis.md](insights-word-analysis.md) - Builds the words in the word chip rows
