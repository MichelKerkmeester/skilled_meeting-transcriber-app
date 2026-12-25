// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Calendar Heatmap
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. HEATMAP DAY
/// One numbered day of the calendar: its date and the value it counts.
struct TranscriberCalendarHeatmapDay: Identifiable, Equatable {
    let date: Date
    let value: Int

    var id: Date { date }

    init(date: Date, value: Int) {
        self.date = date
        self.value = value
    }
}

// MARK: - 2. HEATMAP PAGE
/// One month page of a long range, or the whole short range on one page.
struct TranscriberCalendarHeatmapPage: Identifiable, Equatable {
    let id: String
    let monthStart: Date?
    let days: [TranscriberCalendarHeatmapDay]
}

// MARK: - 3. HEATMAP LOGIC
/// The pure calendar rules: Monday-first columns, week rows padded with empty cells, the
/// five-step sequential level, month paging for long ranges, focus text and streak counts.
enum TranscriberCalendarHeatmapLogic {
    static let weekdayLabels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    static let columnCount = 7
    /// Ranges longer than this page by month instead of showing every week at once.
    static let monthPagingThresholdDays = 62

    /// The week rows of one page, each row holding seven columns Monday to Sunday with an empty
    /// slot for a day outside the data.
    static func weeks(from days: [TranscriberCalendarHeatmapDay], calendar: Calendar) -> [[TranscriberCalendarHeatmapDay?]] {
        let sorted = days.sorted { $0.date < $1.date }
        guard let first = sorted.first, let last = sorted.last else { return [] }
        let byDay = Dictionary(uniqueKeysWithValues: sorted.map { (calendar.startOfDay(for: $0.date), $0) })
        let firstDay = calendar.startOfDay(for: first.date)
        let lastDay = calendar.startOfDay(for: last.date)
        let startOffset = TranscriberDateFormatting.columnIndex(for: firstDay, calendar: calendar)
        guard let firstWeek = calendar.date(byAdding: .day, value: -startOffset, to: firstDay) else { return [] }
        var rows: [[TranscriberCalendarHeatmapDay?]] = []
        var weekStart = firstWeek
        while weekStart <= lastDay {
            var row: [TranscriberCalendarHeatmapDay?] = []
            for column in 0..<columnCount {
                let day = calendar.date(byAdding: .day, value: column, to: weekStart).map { calendar.startOfDay(for: $0) }
                row.append(day.flatMap { byDay[$0] })
            }
            rows.append(row)
            guard let next = calendar.date(byAdding: .day, value: 7, to: weekStart) else { break }
            weekStart = next
        }
        return rows
    }

    /// Short ranges stay on one page. Long ranges page by month, with the page holding `now`
    /// chosen first.
    static func pages(from days: [TranscriberCalendarHeatmapDay], now: Date, calendar: Calendar) -> (pages: [TranscriberCalendarHeatmapPage], defaultIndex: Int) {
        let sorted = days.sorted { $0.date < $1.date }
        guard let first = sorted.first, let last = sorted.last else { return ([], 0) }
        let span = calendar.dateComponents([.day], from: calendar.startOfDay(for: first.date), to: calendar.startOfDay(for: last.date)).day ?? 0
        guard span > monthPagingThresholdDays else {
            return ([TranscriberCalendarHeatmapPage(id: "all", monthStart: nil, days: sorted)], 0)
        }
        var grouped: [Date: [TranscriberCalendarHeatmapDay]] = [:]
        for day in sorted {
            let parts = calendar.dateComponents([.year, .month], from: day.date)
            let monthStart = calendar.date(from: DateComponents(year: parts.year, month: parts.month, day: 1)) ?? day.date
            grouped[monthStart, default: []].append(day)
        }
        let ordered = grouped.keys.sorted()
        let pages = ordered.map { monthStart in
            TranscriberCalendarHeatmapPage(id: "\(monthStart.timeIntervalSince1970)", monthStart: monthStart,
                                      days: (grouped[monthStart] ?? []).sorted { $0.date < $1.date })
        }
        let nowParts = calendar.dateComponents([.year, .month], from: now)
        let nowMonth = calendar.date(from: DateComponents(year: nowParts.year, month: nowParts.month, day: 1))
        let defaultIndex = ordered.firstIndex(where: { $0 == nowMonth }) ?? max(0, ordered.count - 1)
        return (pages, defaultIndex)
    }

    /// The sequential level from zero (empty neutral) to four (peak). The fixed absolute word
    /// bands keep the scale comparable across ranges: quiet days under 400 words take the first
    /// step, 400 to 699 the second, 700 to 949 the third and 950 or more the peak.
    static func levelIndex(value: Int) -> Int {
        guard value > 0 else { return 0 }
        if value < 400 { return 1 }
        if value < 700 { return 2 }
        if value < 950 { return 3 }
        return 4
    }

    /// The five-step sequential role for a level index.
    static func color(level: Int) -> Color {
        switch level {
        case 0: return TranscriberTheme.chartSequential1
        case 1: return TranscriberTheme.chartSequential2
        case 2: return TranscriberTheme.chartSequential3
        case 3: return TranscriberTheme.chartSequential4
        default: return TranscriberTheme.chartSequential5
        }
    }

    /// The text ink that keeps the day number legible on its step.
    static func ink(level: Int) -> Color {
        switch level {
        case 0: return TranscriberTheme.textTertiary
        case 1: return TranscriberTheme.textPrimary
        default: return TranscriberTheme.backgroundBase
        }
    }

    /// The day number stays readable while another day is chosen: the step behind it fades, and the
    /// number takes the secondary ink that reads on a faded step.
    static func ink(level: Int, isDimmed: Bool) -> Color {
        isDimmed ? TranscriberTheme.textSecondary : ink(level: level)
    }

    /// The in-surface tooltip line for a day, such as "9 Dec · 1,320 words".
    static func tooltipText(for day: TranscriberCalendarHeatmapDay, calendar: Calendar = .current,
                            unitName: String = "words", singularUnitName: String = "word") -> String {
        "\(TranscriberDateFormatting.shortDate(day.date, calendar: calendar)) · \(valueText(day.value, unitName: unitName, singularUnitName: singularUnitName))"
    }

    /// The VoiceOver value for a day, naming the date and the count in words.
    static func accessibilityValue(for day: TranscriberCalendarHeatmapDay, calendar: Calendar = .current,
                                   unitName: String = "words", singularUnitName: String = "word") -> String {
        let date = day.date.formatted(.dateTime.day().month(.abbreviated).year())
        return "\(date), \(valueText(day.value, unitName: unitName, singularUnitName: singularUnitName))"
    }

    static func valueText(_ value: Int, unitName: String = "words", singularUnitName: String = "word") -> String {
        value == 1 ? "1 \(singularUnitName)" : "\(value.formatted()) \(unitName)"
    }

    /// Current and longest runs of active days, counting today for the current streak only while
    /// today itself has activity.
    static func streaks(days: [TranscriberCalendarHeatmapDay], now: Date, calendar: Calendar = .current) -> (current: Int, longest: Int) {
        let sorted = days.sorted { $0.date < $1.date }
        let active = Set(sorted.filter { $0.value > 0 }.map { calendar.startOfDay(for: $0.date) })
        var longest = 0
        var run = 0
        var previous: Date?
        for day in sorted where day.value > 0 {
            let start = calendar.startOfDay(for: day.date)
            if let previous, let next = calendar.date(byAdding: .day, value: 1, to: previous), calendar.isDate(next, inSameDayAs: start) {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            previous = start
        }
        var current = 0
        var cursor = calendar.startOfDay(for: now)
        while active.contains(cursor) {
            current += 1
            guard let dayBefore = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = dayBefore
        }
        return (current, longest)
    }
}

// MARK: - 3b. GRID PLACE
/// Where the week rows of a calendar stand, for a card that draws its own shapes over a hidden
/// one, such as loading placeholders that must not move when the days arrive.
struct TranscriberCalendarHeatmapGridKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

// MARK: - 4. HEATMAP METRICS
enum TranscriberCalendarHeatmapMetrics {
    static var gap: CGFloat { TranscriberChartMetrics.cellGap }
    static var radius: CGFloat { TranscriberChartMetrics.cellCornerRadius }
    static var regularCellHeight: CGFloat { TranscriberChartMetrics.cellHeight }
    static var compactCellHeight: CGFloat { TranscriberChartMetrics.cellHeightNarrow }
    static var regularWidth: CGFloat { TranscriberChartMetrics.heatmapWidth }
    static var compactWidth: CGFloat { TranscriberChartMetrics.heatmapWidthNarrow }
    static var todayOutlineWidth: CGFloat { rem(1) }
    static var todayOutlineInset: CGFloat { rem(-2) }
    static var tooltipPaddingHorizontal: CGFloat { TranscriberTheme.spacing8 }
    static var tooltipPaddingVertical: CGFloat { TranscriberTheme.spacing4 }
    static var pagerIconSize: CGFloat { TranscriberTheme.glyphSmall }
    static var swatchSize: CGFloat { TranscriberChartMetrics.legendSwatchSize }
    static var swatchRadius: CGFloat { TranscriberChartMetrics.legendSwatchRadius }
    static var legendGap: CGFloat { TranscriberChartMetrics.legendGap }
}

// MARK: - 5. CALENDAR HEATMAP
/// A numbered calendar of daily counts: Monday to Sunday columns, week rows, five sequential
/// steps, today outlined, a hover or focus tooltip and other cells dimmed while a day is active.
/// Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's calendar patterns
/// for the weekday grid and bklit's heatmap for the sweep, dimming and sequential scale.
struct TranscriberCalendarHeatmap: View {
    enum Size: Equatable {
        case regular, compact
    }

    let days: [TranscriberCalendarHeatmapDay]
    var now: Date
    var calendar: Calendar = .current
    var size: Size = .regular
    var showsLegend = true
    var width: CGFloat? = nil
    /// The line the key stands on, for a card that lines it up with a footer beside it.
    var legendHeight: CGFloat? = nil
    /// Resting day for the gallery and screenshot harness, since a render cannot hover.
    var restingDate: Date? = nil
    /// VoiceOver label for the calendar grid.
    var accessibilityLabel: String = "Dictation calendar"
    /// Plural count unit named in tooltips, accessibility values and the legend.
    var unitName: String = "words"
    /// Singular count unit used when a day holds exactly one.
    var singularUnitName: String = "word"
    /// The month page shown, when the card draws its pager beside its own title.
    var pageIndex: Binding<Int>? = nil
    @State private var cursor = TranscriberChartCursor<Date>()
    @State private var storedPageIndex = 0
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var resolvedWidth: CGFloat {
        width ?? (size == .compact ? TranscriberCalendarHeatmapMetrics.compactWidth : TranscriberCalendarHeatmapMetrics.regularWidth)
    }

    private var cellHeight: CGFloat {
        size == .compact ? TranscriberCalendarHeatmapMetrics.compactCellHeight : TranscriberCalendarHeatmapMetrics.regularCellHeight
    }

    private var pageState: (pages: [TranscriberCalendarHeatmapPage], defaultIndex: Int) {
        TranscriberCalendarHeatmapLogic.pages(from: days, now: now, calendar: calendar)
    }

    private var currentPage: TranscriberCalendarHeatmapPage? {
        let state = pageState
        guard !state.pages.isEmpty else { return nil }
        let index = min(max(pageIndex?.wrappedValue ?? storedPageIndex, 0), state.pages.count - 1)
        return state.pages[index]
    }

    private func setPageIndex(_ value: Int) {
        if let pageIndex { pageIndex.wrappedValue = value } else { storedPageIndex = value }
    }

    private var activeDate: Date? {
        cursor.active ?? restingDate
    }

    var body: some View {
        let state = pageState
        let page = currentPage
        let weeks = page.map { TranscriberCalendarHeatmapLogic.weeks(from: $0.days, calendar: calendar) } ?? []
        let activeDay = activeDate.flatMap { date in days.first { calendar.isDate($0.date, inSameDayAs: date) } }
        return VStack(alignment: .leading, spacing: TranscriberCalendarHeatmapMetrics.gap) {
            if state.pages.count > 1, pageIndex == nil {
                pager(state: state)
            }
            weekdayHeader
            WeeklyGrid(weeks: weeks, cellHeight: cellHeight, width: resolvedWidth,
                       calendar: calendar, activeDate: activeDate, today: now, reduceMotion: reduceMotion,
                       unitName: unitName, singularUnitName: singularUnitName,
                       onHover: { date in if let date { cursor.hover(date) } else { cursor.endHover() } },
                       onActivate: { date in cursor.hover(date) })
                .anchorPreference(key: TranscriberCalendarHeatmapGridKey.self, value: .bounds) { $0 }
                .overlay(alignment: .topTrailing) {
                    if let activeDay {
                        tooltip(activeDay)
                            .padding(.top, TranscriberCalendarHeatmapMetrics.tooltipPaddingVertical)
                    }
                }
            if showsLegend {
                // A card taller than the weeks puts the spare height here, so the key rests on the
                // bottom while the weeks stay under their weekdays.
                VStack(alignment: .leading, spacing: 0) {
                    Spacer(minLength: 0)
                    // Twice the cell gap above the key, so it reads apart from the last week.
                    TranscriberCalendarHeatmapLegend(unitName: unitName)
                        .frame(height: legendHeight)
                        .padding(.top, TranscriberCalendarHeatmapMetrics.legendGap)
                }
            }
        }
        .frame(width: resolvedWidth, alignment: .leading)
        .contentShape(Rectangle())
        .focusable()
        .focused($focused)
        .onKeyPress(.leftArrow) { moveFocus(by: -1); return .handled }
        .onKeyPress(.rightArrow) { moveFocus(by: 1); return .handled }
        .onKeyPress(.upArrow) { moveFocus(by: -7); return .handled }
        .onKeyPress(.downArrow) { moveFocus(by: 7); return .handled }
        .onChange(of: days) { _, _ in
            setPageIndex(pageState.defaultIndex)
            cursor = TranscriberChartCursor()
        }
        .onChange(of: focused) { _, focused in
            if !focused { cursor.endFocus() }
        }
        .onAppear { setPageIndex(state.defaultIndex) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(activeDay.map { TranscriberCalendarHeatmapLogic.accessibilityValue(
            for: $0, calendar: calendar, unitName: unitName, singularUnitName: singularUnitName) } ?? "No day selected")
        .accessibilityHint("Use the arrow keys to read daily counts")
    }

    private var weekdayHeader: some View {
        HStack(spacing: TranscriberCalendarHeatmapMetrics.gap) {
            ForEach(TranscriberCalendarHeatmapLogic.weekdayLabels, id: \.self) { label in
                Text(label)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: cellWidth, alignment: .center)
            }
        }
        .accessibilityHidden(true)
    }

    private var cellWidth: CGFloat {
        (resolvedWidth - TranscriberCalendarHeatmapMetrics.gap * CGFloat(TranscriberCalendarHeatmapLogic.columnCount - 1)) / CGFloat(TranscriberCalendarHeatmapLogic.columnCount)
    }

    private func pager(state: (pages: [TranscriberCalendarHeatmapPage], defaultIndex: Int)) -> some View {
        let shown = min(max(pageIndex?.wrappedValue ?? storedPageIndex, 0), max(state.pages.count - 1, 0))
        return TranscriberHeatmapPager(pages: state.pages, pageIndex: Binding(
            get: { shown },
            set: { setPageIndex($0) }
        ))
    }

    private func tooltip(_ day: TranscriberCalendarHeatmapDay) -> some View {
        Text(TranscriberCalendarHeatmapLogic.tooltipText(for: day, calendar: calendar,
                                                    unitName: unitName, singularUnitName: singularUnitName))
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .padding(.horizontal, TranscriberCalendarHeatmapMetrics.tooltipPaddingHorizontal)
            .padding(.vertical, TranscriberCalendarHeatmapMetrics.tooltipPaddingVertical)
            .background(TranscriberTheme.backgroundBase, in: RoundedRectangle(cornerRadius: TranscriberChartMetrics.tooltipCornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberChartMetrics.tooltipCornerRadius)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
            }
            .fixedSize()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func moveFocus(by offset: Int) {
        let pageDays = (currentPage?.days ?? days).sorted { $0.date < $1.date }
        guard !pageDays.isEmpty else { return }
        let current = cursor.origin.flatMap { date in pageDays.firstIndex { calendar.isDate($0.date, inSameDayAs: date) } }
        let next: Int
        if let current {
            next = min(max(current + offset, 0), pageDays.count - 1)
        } else {
            next = offset < 0 ? pageDays.count - 1 : 0
        }
        cursor.focus(pageDays[next].date)
    }
}

// MARK: - 6. WEEK GRID
private struct WeeklyGrid: View {
    let weeks: [[TranscriberCalendarHeatmapDay?]]
    let cellHeight: CGFloat
    let width: CGFloat
    let calendar: Calendar
    let activeDate: Date?
    let today: Date
    let reduceMotion: Bool
    let unitName: String
    let singularUnitName: String
    let onHover: (Date?) -> Void
    let onActivate: (Date) -> Void

    private var gap: CGFloat { TranscriberCalendarHeatmapMetrics.gap }
    private var cellWidth: CGFloat {
        (width - gap * CGFloat(TranscriberCalendarHeatmapLogic.columnCount - 1)) / CGFloat(TranscriberCalendarHeatmapLogic.columnCount)
    }

    var body: some View {
        VStack(spacing: gap) {
            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                HStack(spacing: gap) {
                    ForEach(0..<TranscriberCalendarHeatmapLogic.columnCount, id: \.self) { column in
                        if let day = week[column] {
                            HeatmapCell(day: day, level: TranscriberCalendarHeatmapLogic.levelIndex(value: day.value),
                                        isToday: calendar.isDate(day.date, inSameDayAs: today),
                                        isDimmed: activeDate != nil && !calendar.isDate(day.date, inSameDayAs: activeDate ?? today),
                                        column: column, width: cellWidth, height: cellHeight,
                                        reduceMotion: reduceMotion, calendar: calendar,
                                        unitName: unitName, singularUnitName: singularUnitName,
                                        onHover: { hovering in onHover(hovering ? day.date : nil) },
                                        onActivate: { onActivate(day.date) })
                        } else {
                            Color.clear
                                .frame(width: cellWidth, height: cellHeight)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
        .frame(width: width, alignment: .leading)
    }
}

// MARK: - 7. HEATMAP CELL
private struct HeatmapCell: View {
    let day: TranscriberCalendarHeatmapDay
    let level: Int
    let isToday: Bool
    let isDimmed: Bool
    let column: Int
    let width: CGFloat
    let height: CGFloat
    let reduceMotion: Bool
    let calendar: Calendar
    let unitName: String
    let singularUnitName: String
    let onHover: (Bool) -> Void
    let onActivate: () -> Void
    @State private var settled = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotionSetting

    var body: some View {
        RoundedRectangle(cornerRadius: TranscriberCalendarHeatmapMetrics.radius)
            .fill(TranscriberCalendarHeatmapLogic.color(level: level)
                .opacity(isDimmed ? TranscriberChartMetrics.dimmedOpacity : 1))
            .frame(width: width, height: height)
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: TranscriberCalendarHeatmapMetrics.radius)
                        .stroke(TranscriberTheme.textPrimary, lineWidth: TranscriberCalendarHeatmapMetrics.todayOutlineWidth)
                        .padding(TranscriberCalendarHeatmapMetrics.todayOutlineInset)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                Text("\(calendar.component(.day, from: day.date))")
                    .font(TranscriberTheme.metadata())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberCalendarHeatmapLogic.ink(level: level, isDimmed: isDimmed))
            }
            .scaleEffect(settled ? 1 : 0.6)
            .opacity(settled ? 1 : 0)
            .onAppear {
                if reduceMotion || reduceMotionSetting {
                    settled = true
                } else {
                    withAnimation(TranscriberChartMotion.cellAnimation(column: column, columns: TranscriberCalendarHeatmapLogic.columnCount, reduceMotion: false)) {
                        settled = true
                    }
                }
            }
            .onHover { onHover($0) }
            .onTapGesture { onActivate() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TranscriberCalendarHeatmapLogic.accessibilityValue(
                for: day, calendar: calendar, unitName: unitName, singularUnitName: singularUnitName))
            .accessibilityAddTraits(.isButton)
    }
}

// MARK: - 7b. MONTH PAGER
/// The previous and next month arrows with their month label kept together in one row, for a
/// card that places them at the right of its title and for the calendar's own page row.
struct TranscriberHeatmapPager: View {
    let pages: [TranscriberCalendarHeatmapPage]
    @Binding var pageIndex: Int

    private var shownIndex: Int {
        min(max(pageIndex, 0), max(pages.count - 1, 0))
    }

    private var title: String {
        guard pages.indices.contains(shownIndex), let month = pages[shownIndex].monthStart else { return "" }
        return month.formatted(.dateTime.month(.wide).year())
    }

    var body: some View {
        HStack(spacing: TranscriberCalendarHeatmapMetrics.gap) {
            pagerButton("Previous month", symbol: .caretLeft, enabled: shownIndex > 0) {
                pageIndex = max(0, shownIndex - 1)
            }
            Text(title)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
            pagerButton("Next month", symbol: .caretRight, enabled: shownIndex < pages.count - 1) {
                pageIndex = min(pages.count - 1, shownIndex + 1)
            }
        }
        .fixedSize()
    }

    private func pagerButton(_ label: String, symbol: TranscriberPhosphorName, enabled: Bool,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberIcon(symbol, size: TranscriberCalendarHeatmapMetrics.pagerIconSize)
                .foregroundStyle(enabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                .contentShape(Rectangle())
        }
        // A disabled arrow stays bare, like its working twin.
        .buttonStyle(.transcriber(.quiet, disabledPlate: false))
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

// MARK: - 8. HEATMAP LEGEND
/// The sequential scale key: Fewer words, the five steps from the empty neutral to the peak, More.
struct TranscriberCalendarHeatmapLegend: View {
    var unitName: String = "words"

    var body: some View {
        HStack(spacing: TranscriberCalendarHeatmapMetrics.legendGap) {
            Text("Fewer \(unitName)")
            ForEach(0..<5, id: \.self) { step in
                RoundedRectangle(cornerRadius: TranscriberCalendarHeatmapMetrics.swatchRadius)
                    .fill(TranscriberCalendarHeatmapLogic.color(level: step))
                    .frame(width: TranscriberCalendarHeatmapMetrics.swatchSize, height: TranscriberCalendarHeatmapMetrics.swatchSize)
            }
            Text("More")
        }
        .font(TranscriberTheme.metadata())
        .foregroundStyle(TranscriberTheme.textTertiary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fewer \(unitName) to more \(unitName), five steps")
    }
}
