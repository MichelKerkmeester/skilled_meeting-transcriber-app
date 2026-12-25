---
title: "Insights"
description: "The Insights screen shows period and lifetime dictation totals, a daily activity bar chart, a numbered dictation streaks calendar, app, speech model and meeting type breakdowns, typing suggestion figures, separate word chips, a first-dictation state and a local Save image PNG, with cards a person can arrange, hide and restore on the page."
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

The Insights screen shows period and lifetime dictation totals, a daily activity bar chart, a numbered dictation streaks calendar, app, speech model and meeting type breakdowns, typing suggestion figures, separate word chips and a first-dictation state for a selected time range.

A person opens it from the Insights row in the Capture group of the sidebar, from a figure in the gray line under the search field of the activity feed or the Dictations screen, and from "Open insights" in their action panels. The Insights row carries the chart glyph, the label Insights and its numbered Command shortcut, and a saved sidebar order from before Insights gains the row once at the end of Capture without losing its arrangement. The stat strip routes stay. One header bar names the page, and Escape returns to the originating list (Meetings or Dictations).

Every existing card can move, hide and return on this page, with no editing mode and no second page. The order and hidden names persist under `insightsCardLayout.v1`. The standard order keeps the present rows, and a damaged or older stored value never empties the page by accident.

---

## 2. HOW IT WORKS

### Header and totals

The header is one `TranscriberActionBar` with the chart glyph, the title Insights, the filled Save image button, Ask and Actions. There is no breadcrumb. The Overview row carries the period as a `TranscriberMenuTrigger` scope chip (a `TranscriberScopeChipLabel`) with "7 days", "30 days", "90 days", "12 months" and "All time" in the shared menu panel, then Cards, Refresh, which keeps its busy state and help, Copy image and Copy summary. Cards stays visible in every form, including the tightest two-line row, and shows its glyph alone where the words do not fit. Where the row has no room for its words, Copy image shows its glyph alone. The period defaults to 30 days. Changing the period updates the date range, the totals, the chart, the heatmap, the breakdowns and the word chips together. The previous snapshot stays mounted while the new range loads, so the chart and heatmap keep their state and morph in place without replaying the reveal.

The Overview heading names the selected date range. One `TranscriberStatStrip` card shows four period totals: Words dictated with its session count, Words transcribed with "In meetings" or "No meetings yet", Meetings with the recorded duration and Dictation pace with words per minute. A total draws a sparkline only when TranscriberStatStripItem.showsTrend is true, meaning its trend contains at least two points. A metric with no active day has no trend points, pace requires at least two timed days, and FirstDictation supplies an empty day list so none of its four cells draws a sparkline. Hovering a sparkline shows the date and value of the nearest day in a tooltip that stays inside the card. The pace line skips days without a timed dictation instead of dropping to zero. When the chosen period is empty but the library holds earlier history, a notice names the lifetime totals and offers Show all time in place of the empty figures, and Save image and Copy summary stay disabled until the period has data. With no history at all the page keeps the Overview row with its actions disabled and shows "No activity yet" with Open Dictations (Start meeting stays in the sidebar), and the Achievements card waits for the first capture. The first load keeps the Overview row over a skeleton of the totals, the two charts with the streak calendar grid and the breakdowns, and announces "Loading your activity" once. The figures of the last visit show at once, with "Updating figures" in the header bar until newer ones arrive. A refresh keeps the figures and says "Refreshing local insights" there. A failed first load keeps the Overview row with Refresh, says "Couldn't load your activity" and offers Try again for the same period, and a failed refresh keeps the last figures. The separate All time strip is drawn only when canExport is true (the loaded snapshot matches the selected range and that range has dictation sessions or meetings), FirstDictation is nil, and the selected range is not All time; otherwise no second lifetime strip is drawn. The old hero and side list are gone.

### Daily activity

Daily activity is a `TranscriberBarChart` with a compact "Dictated" and "Meetings" switch. It draws one bar per day for 7, 30 and 90 days, weekly bars for 12 months and monthly bars for All time. Each dictation bar takes the colour of the streak calendar's word band for its words a day, deep teal, teal, green or lime, and a weekly or monthly bar takes it from its average day, so one colour means one pace in both cards. Meeting bars climb from blue to violet by their share of the peak. Zero days draw a baseline. The footer names the busiest day and counts the days with the shown measure. Hover or keyboard focus, whichever came last, draws the crosshair, dot, date pill and tooltip, dims other bars to 0.3 and fades the tooltip in over the `tooltipFadeIn` role and out after the delay over `tooltipFadeOut`. A click, Return or Space pins the day until a second press, Escape, Clear selection in the footer or a new period clears it, and a second Escape leaves the page. The chart uses the `TranscriberChartMotion` reveal, stagger, morph and Reduced Motion roles.

### Dictation streaks

Dictation streaks names the months its calendar shows, keeps the current streak and all-time best above a `TranscriberCalendarHeatmap`: Monday to Sunday columns, week rows, numbered cells, the five-step heat ramp from graphite through deep teal, teal and green to lime, today outlined, the Fewer words to More legend, a hover or focus tooltip and month paging for long ranges. A streak counts days in the time zone of the Mac, the same days the calendar shows.

### Breakdowns

Dictations by app is a card of `TranscriberListRow` meter rows with an icon, name, meter, count and percentage sorted descending, each meter in its own categorical chart colour. Meetings by type is a `TranscriberDonutChart` in the categorical colours with the total in the centre and a legend of counts and shares. Hovering a slice or its legend row grows that slice, names it in the centre and dims the other slices and legend rows. The named rows are display-only and carry no button action for VoiceOver. The top four named rows plus Other apps fill the app card, each with its words on a second line. Other apps is a button that opens every row in place, and Show fewer folds them again. Under the meeting type donut Show all types does the same, and meetings without a template type group under Unclassified. One saved non-deleted dictation counts as one session, excluding Quill and computer use, and the same count feeds the overview sessions, the app breakdown and the lifetime totals. A period with no meetings shows No completed meetings.

Dictations by app stands beside Meetings by type, and Dictations by model stands in the next row beside Typing suggestions. In a narrow layout each pair stacks. It ranks the speech models by sessions, with the words and, led by the company that made the model, the route on the second line, such as OpenAI · On-device · whisper or OpenAI · api.example.com, and Other models opens like Other apps. The share counts only sessions whose model is known. Sessions without a recorded model are not ranked, and one sentence under the rows counts them. A period without dictations draws no model card. When at least one suggestion was accepted in the period, the card shows Words written for you and Suggestions accepted. It adds the acceptance share only when totals.acceptanceRate is non-nil (the store calculates it only when shownForRate is greater than zero). Its caption is Of suggestions shown, or Taken, last N days when the range's day count exceeds totals.rateDays.

### Achievements, words and curiosities

The Achievements card follows the breakdowns with one tile per track, as described in [contribution-milestone.md](contribution-milestone.md). Most-used words draws separate Dictations and Meetings chip rows and no mixed word cloud. Curiosities stays collapsed below All time and loads on expansion. With exactly one saved dictation in the lifetime, the FirstDictation state shows the day and destination notice with Open Dictations, the single bar, one-day streaks, and the one-line app row, and leaves out the meeting types, the word chips, All time and Curiosities.

### Card arrangement

A grip and a Hide button appear over each card under the pointer or keyboard focus. The grip and the heading start a drag, while the content keeps every chart, button, field and disclosure action. They show an open hand on hover through `TranscriberDragHandCursorModifier`. `InsightsDragSession` records the region that started the drag, and that region owns the closed hand with the pointer until release or cancellation. A hidden grip, a vanished card and a window without the keyboard restore the arrow. The Curiosities disclosure keeps the arrow because a click expands it. The other cards close the gap when the dragged middle crosses a place, and a drop mark shows the insertion. Escape restores the drag's origin. `InsightsCardFlowLayout` keeps every card as a direct child of one layout, so a reorder moves its identity instead of building the card again. Drag offset and pointer hover stay outside `InsightsCardsInputs`, while layout, focus and the drag target join it.

The Cards `TranscriberMenuTrigger` lists all eleven cards with a mark for shown and hidden. A press toggles one and the checkbox section stays open for several changes. A shown card without figures in this period stays listed with that subtitle. History offers Undo and Redo, and Reset layout stands last. The Actions panel offers the same rows. Hide also offers Undo in the message after the card leaves.

The grip holds each card's keyboard place, and the rows, charts and tiles inside the card keep their own. Arrow keys on a focused grip move the card earlier or later, and Return or Space opens its actions. Move earlier, Move later and Hide are VoiceOver actions and right-click actions too. Command Z and Shift Command Z undo and redo each move, hide, show and reset, while fields, charts and open panels keep their own keys. All hidden cards leave one message with another Cards action. A hidden section link returns to Overview instead of an anchor that no card carries.

`InsightsCardLayout` stores only stable names. Reading drops unknown and double names and inserts missing cards at their standard place. A read never rewrites a damaged or older value, and only a choice by the person saves over it. Two neighbouring half-width cards share a row, a lone half-width card takes the whole row and a narrow page takes one column.

### Save image and actions

Save image renders a local aggregate PNG at 1200 by 630 with the range label, period totals, streaks and aggregate breakdowns, ranking meeting types anonymously with no template names and no transcript, person name, meeting title or email address. It opens a save panel and writes the file locally. Copy image puts the same picture on the clipboard. The sheet and the system share picker are gone. A lock glyph and "All stats stay on this Mac." close the page under its last card. Copy summary stays in the Overview row and on Command-C, and Copy image is on Shift-Command-C. Actions opens `TranscriberActionPanel`.

### Layout

The page keeps a fluid side gutter from 16 to 24 points (16 up to a page of 400 points, 24 from 600), 20 point card insets and one centred column no wider than the wide page width, and cards side by side share the height of the taller one. Every text, glyph and gap follows the window zoom once. The page adapts to the narrow layout below 900 points of page width, which a 1225 point window reaches at 150 percent zoom: the period pop-up stays beside Overview, the four compact totals with sparklines sit in two rows of two, Daily activity and Dictation streaks stack full width and the app and model cards stack below them. The model card keeps its meters from 480 points of page width. A visible scroll bar sits inside the right gutter, and the loading shapes take the loaded cards' heights, so nothing moves when the figures arrive. Below 420 points of page width, which the 520 point window reaches at 150 percent zoom, the header bar drops Ask and then the Actions key caps with the title glyph, the period control takes its own line, the app rows drop their meters and the meeting type legend moves under its donut.

### Chart footer and stacked figures

The chart footer names its peak by what a bar holds: Busiest day, Busiest week with its range, or Busiest month. Stacked, the Typing suggestions figures stand on the columns of the All time strip.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/insights-view.swift` | Handler | line 706: InsightsView declares the screen, its page logic, header, totals, chart, streaks, breakdowns, words and first-dictation state |
| `native/sources/native-app/insights-layout.swift` | Handler | line 74: InsightsCardLayout owns the order, hidden names and pure packing, line 197: InsightsLayoutStore persists names only, and line 230: InsightsLayoutSession records Undo and Redo |
| `native/sources/native-app/insights-card-editing.swift` | Handler | line 215: InsightsCardFlowLayout keeps card identity through a reorder, and line 316: InsightsEditableCard draws the grip, Hide, drag and drop controls |
| `native/sources/native-app/design-system/atoms/drag-hand-cursor.swift` | Shared | line 27: DragHandCursorOwner coalesces pointer states and clears them, and line 183: TranscriberDragHandCursorModifier tracks hover without redrawing the cards |
| `native/sources/native-app/insights-share-view.swift` | Handler | line 89: InsightsShareRenderer draws the local aggregate PNG and the file writer saves it |
| `native/sources/native-app/controller.swift` | Handler | `insightsSnapshot` loads the data off the main actor and `closeInsights` returns to the origin tab |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 3732: insightsSnapshot builds the totals, meeting type usage, first dictation and word rankings |
| `native/sources/transcriber-core/storage-models.swift` | Shared | line 1127: InsightsSnapshot, `InsightsTotals`, `InsightsFirstDictation` and `InsightsRange` define the snapshot |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | line 866: InsightsView renders the screen for the Insights tab and wires the Ask and Open Dictations routes |
| `native/sources/native-app/insights-snapshot-loader.swift` | Handler | `InsightsSnapshotLoader.figures(range:now:calendar:)` answers with the saved figures of the last visit at once and streams newer ones behind them, driving the "Updating figures" header detail, wired in the loadFigures closure of dashboard-root-view.swift |
| `native/sources/native-app/design-system/molecules/stat-strip.swift` | Design system | line 64: TranscriberStatStrip draws the period cells and the inline All time row |
| `native/sources/native-app/design-system/organisms/bar-chart.swift` | Design system | line 320: TranscriberBarChart and `TranscriberBarChartLogic` draw Daily activity |
| `native/sources/native-app/design-system/organisms/calendar-heatmap.swift` | Design system | line 206: TranscriberCalendarHeatmap and `TranscriberCalendarHeatmapLogic` draw Dictation streaks |
| `native/sources/native-app/sidebar-order.swift` | Shared | The sidebar tab is labeled "Insights" |
| `native/sources/native-app/design-system/molecules/stats-line.swift` | Design system | `TranscriberStatsLine` figures call `onSelect` to open a section |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/insights-tests.swift` | Automated test | Checks snapshot ranges, saved dictation sessions, meeting types, first dictation, heatmap paging and share rendering |
| `native/tests/transcriber-tests/insights-bklit-chart-tests.swift` | Automated test | Checks the header, period controls, totals, chart stagger and ticks, heatmap levels, reduced motion, range morph, session agreement, meeting types, first dictation, narrow totals and save image privacy |
| `native/tests/transcriber-tests/insights-layout-tests.swift` | Automated test | Checks that the header bar and cards keep their places from loading to loaded beside a scroll bar, down to the 520 point window |
| `native/tests/transcriber-tests/insights-card-layout-tests.swift` | Automated test | Checks order, packing, damaged and older stores, isolated preferences, history, page controls, keyboard and VoiceOver actions, and the card run counter |
| `native/tests/transcriber-tests/insights-state-shots.swift` | Reference pictures | Draws the card controls under the pointer, the Cards menu, a drag, two hidden cards, all hidden and one narrow column at 100 and 150 percent |
| `native/tests/transcriber-tests/drag-hand-cursor-tests.swift` | Automated test | Checks open, closed and arrow states, cleanup and the separate grip and heading sources |

---

## 4. SOURCE METADATA

- Group: Search and insights
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `search-and-insights/insights.md`
- Origin: fork-changed (insights-editable-cards)

Related references:
- [insights-share.md](insights-share.md) - Saves the aggregate snapshot as a local PNG
- [insights-word-analysis.md](insights-word-analysis.md) - Builds the words in the word chip rows
