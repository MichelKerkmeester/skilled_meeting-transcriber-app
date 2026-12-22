# Insights

- The custom Back to Meetings header loses the route in from Dictations. Keep Insights off the sidebar because both lists already link through their stats. TranscriberPaneHeader shows the originating list and Insights.
- The old headline stays fixed when the period changes. Put the date range above one TranscriberCard with period totals, sessions, completed meetings and pace. Keep lifetime figures in a separate row.
- Replace the tiny plot with a DailyActivityChart based on the Untitled UI bar chart. TranscriberSegmentedControl selects the period and switches the plot between dictated words and completed meetings. Group long spans by week or month.
- Adapt the existing heatmap into a numbered calendar. Keep current and longest dictation streaks together. For longer periods, page through months and expose daily counts on focus.
- Pair app and meeting type rankings in TranscriberListRow rows. Count one saved dictation per session, excluding deleted records, Quill and computer use. Group meetings without a type under Unclassified.
- Most-used words stay separate for dictations and meetings. Keep Curiosities collapsed so both rankings fit in the first wide viewport.
- With one saved dictation, show the actual day and destination. A TranscriberNotice explains how to continue the streak. Defer word rankings until there are repeated words.
- At 740 pt the 68 pt rail leaves room for all four totals. Move the period control beside Overview and stack the chart and streaks.
- Save image exports a local PNG of aggregate figures only. Keep the privacy line and shortcuts in TranscriberActionBar. Actions opens TranscriberActionPanel.

**Build cost** Medium. The biggest risk is reconciling the broader daily session cache with saved dictation counts so the overview and app totals agree.
