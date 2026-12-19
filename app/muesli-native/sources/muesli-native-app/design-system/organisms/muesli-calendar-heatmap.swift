// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Calendar Heatmap
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
import SwiftUI

// MARK: - 1. HEATMAP DAY
/// One numbered day of the calendar: its date and the value it counts.
struct MuesliCalendarHeatmapDay: Identifiable, Equatable {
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
struct MuesliCalendarHeatmapPage: Identifiable, Equatable {
    let id: String
    let monthStart: Date?
    let days: [MuesliCalendarHeatmapDay]
}

// MARK: - 3. HEATMAP LOGIC
/// The pure calendar rules: Monday-first columns, week rows padded with empty cells, the
/// five-step sequential level, month paging for long ranges, focus text and streak counts.
enum MuesliCalendarHeatmapLogic {
    static let weekdayLabels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    static let columnCount = 7
    /// Ranges longer than this page by month instead of showing every week at once.
    static let monthPagingThresholdDays = 62

    /// The week rows of one page, each row holding seven columns Monday to Sunday with an empty
    /// slot for a day outside the data.
    static func weeks(from days: [MuesliCalendarHeatmapDay], calendar: Calendar) -> [[MuesliCalendarHeatmapDay?]] {
        let sorted = days.sorted { $0.date < $1.date }
        guard let first = sorted.first, let last = sorted.last else { return [] }
        let byDay = Dictionary(uniqueKeysWithValues: sorted.map { (calendar.startOfDay(for: $0.date), $0) })
        let firstDay = calendar.startOfDay(for: first.date)
        let lastDay = calendar.startOfDay(for: last.date)
        let startOffset = MuesliDateFormatting.columnIndex(for: firstDay, calendar: calendar)
        guard let firstWeek = calendar.date(byAdding: .day, value: -startOffset, to: firstDay) else { return [] }
        var rows: [[MuesliCalendarHeatmapDay?]] = []
        var weekStart = firstWeek
        while weekStart <= lastDay {
            var row: [MuesliCalendarHeatmapDay?] = []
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
    static func pages(from days: [MuesliCalendarHeatmapDay], now: Date, calendar: Calendar) -> (pages: [MuesliCalendarHeatmapPage], defaultIndex: Int) {
        let sorted = days.sorted { $0.date < $1.date }
        guard let first = sorted.first, let last = sorted.last else { return ([], 0) }
        let span = calendar.dateComponents([.day], from: calendar.startOfDay(for: first.date), to: calendar.startOfDay(for: last.date)).day ?? 0
        guard span > monthPagingThresholdDays else {
            return ([MuesliCalendarHeatmapPage(id: "all", monthStart: nil, days: sorted)], 0)
        }
        var grouped: [Date: [MuesliCalendarHeatmapDay]] = [:]
        for day in sorted {
            let parts = calendar.dateComponents([.year, .month], from: day.date)
            let monthStart = calendar.date(from: DateComponents(year: parts.year, month: parts.month, day: 1)) ?? day.date
            grouped[monthStart, default: []].append(day)
        }
        let ordered = grouped.keys.sorted()
        let pages = ordered.map { monthStart in
            MuesliCalendarHeatmapPage(id: "\(monthStart.timeIntervalSince1970)", monthStart: monthStart,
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
        case 0: return MuesliTheme.chartSequential1
        case 1: return MuesliTheme.chartSequential2
        case 2: return MuesliTheme.chartSequential3
        case 3: return MuesliTheme.chartSequential4
        default: return MuesliTheme.chartSequential5
        }
    }

    /// The text ink that keeps the day number legible on its step.
    static func ink(level: Int) -> Color {
        switch level {
        case 0: return MuesliTheme.textTertiary
        case 1, 2: return MuesliTheme.textPrimary
        default: return MuesliTheme.backgroundBase
        }
    }

    /// The in-surface tooltip line for a day, such as "9 Dec · 1,320 words".
    static func tooltipText(for day: MuesliCalendarHeatmapDay, calendar: Calendar = .current,
                            unitName: String = "words", singularUnitName: String = "word") -> String {
        "\(MuesliDateFormatting.shortDate(day.date, calendar: calendar)) · \(valueText(day.value, unitName: unitName, singularUnitName: singularUnitName))"
    }

    /// The VoiceOver value for a day, naming the date and the count in words.
    static func accessibilityValue(for day: MuesliCalendarHeatmapDay, calendar: Calendar = .current,
                                   unitName: String = "words", singularUnitName: String = "word") -> String {
        let date = day.date.formatted(.dateTime.day().month(.abbreviated).year())
        return "\(date), \(valueText(day.value, unitName: unitName, singularUnitName: singularUnitName))"
    }

    static func valueText(_ value: Int, unitName: String = "words", singularUnitName: String = "word") -> String {
        value == 1 ? "1 \(singularUnitName)" : "\(value.formatted()) \(unitName)"
    }

    /// Current and longest runs of active days, counting today for the current streak only while
    /// today itself has activity.
    static func streaks(days: [MuesliCalendarHeatmapDay], now: Date, calendar: Calendar = .current) -> (current: Int, longest: Int) {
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

// MARK: - 4. HEATMAP METRICS
enum MuesliCalendarHeatmapMetrics {
    static var gap: CGFloat { MuesliChartMetrics.cellGap }
    static var radius: CGFloat { MuesliChartMetrics.cellCornerRadius }
    static var regularCellHeight: CGFloat { MuesliChartMetrics.cellHeight }
    static var compactCellHeight: CGFloat { MuesliChartMetrics.cellHeightNarrow }
    static var regularWidth: CGFloat { MuesliChartMetrics.heatmapWidth }
    static var compactWidth: CGFloat { MuesliChartMetrics.heatmapWidthNarrow }
    static var weekdayLabelSize: CGFloat { rem(11) }
    static var dayNumberSize: CGFloat { rem(11) }
    static var todayOutlineWidth: CGFloat { rem(1) }
    static var todayOutlineInset: CGFloat { rem(-2) }
    static var tooltipPaddingHorizontal: CGFloat { MuesliTheme.spacing8 }
    static var tooltipPaddingVertical: CGFloat { MuesliTheme.spacing4 }
    static var pagerIconSize: CGFloat { MuesliTheme.glyphSmall }
    static var pagerTitleSize: CGFloat { rem(12) }
    static var legendTextSize: CGFloat { rem(11) }
    static var swatchSize: CGFloat { MuesliChartMetrics.legendSwatchSize }
    static var swatchRadius: CGFloat { MuesliChartMetrics.legendSwatchRadius }
    static var legendGap: CGFloat { MuesliChartMetrics.legendGap }
}

// MARK: - 5. CALENDAR HEATMAP
/// A numbered calendar of daily counts: Monday to Sunday columns, week rows, five sequential
/// steps, today outlined, a hover or focus tooltip and other cells dimmed while a day is active.
/// Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's calendar patterns
/// for the weekday grid and bklit's heatmap for the sweep, dimming and sequential scale.
struct MuesliCalendarHeatmap: View {
    enum Size: Equatable {
        case regular, compact
    }

    let days: [MuesliCalendarHeatmapDay]
    var now: Date
    var calendar: Calendar = .current
    var size: Size = .regular
    var showsLegend = true
    var width: CGFloat? = nil
    /// Resting day for the gallery and screenshot harness, since a render cannot hover.
    var restingDate: Date? = nil
    /// VoiceOver label for the calendar grid.
    var accessibilityLabel: String = "Dictation calendar"
    /// Plural count unit named in tooltips, accessibility values and the legend.
    var unitName: String = "words"
    /// Singular count unit used when a day holds exactly one.
    var singularUnitName: String = "word"
    @State private var hoveredDate: Date?
    @State private var focusedDate: Date?
    @State private var pageIndex = 0
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var resolvedWidth: CGFloat {
        width ?? (size == .compact ? MuesliCalendarHeatmapMetrics.compactWidth : MuesliCalendarHeatmapMetrics.regularWidth)
    }

    private var cellHeight: CGFloat {
        size == .compact ? MuesliCalendarHeatmapMetrics.compactCellHeight : MuesliCalendarHeatmapMetrics.regularCellHeight
    }

    private var pageState: (pages: [MuesliCalendarHeatmapPage], defaultIndex: Int) {
        MuesliCalendarHeatmapLogic.pages(from: days, now: now, calendar: calendar)
    }

    private var currentPage: MuesliCalendarHeatmapPage? {
        let state = pageState
        guard !state.pages.isEmpty else { return nil }
        return state.pages[min(max(pageIndex, 0), state.pages.count - 1)]
    }

    private var activeDate: Date? {
        hoveredDate ?? focusedDate ?? restingDate
    }

    var body: some View {
        let state = pageState
        let page = currentPage
        let weeks = page.map { MuesliCalendarHeatmapLogic.weeks(from: $0.days, calendar: calendar) } ?? []
        let activeDay = activeDate.flatMap { date in days.first { calendar.isDate($0.date, inSameDayAs: date) } }
        return VStack(alignment: .leading, spacing: MuesliCalendarHeatmapMetrics.gap) {
            if state.pages.count > 1 {
                pager(state: state)
            }
            weekdayHeader
            WeeklyGrid(weeks: weeks, cellHeight: cellHeight, width: resolvedWidth,
                       calendar: calendar, activeDate: activeDate, today: now, reduceMotion: reduceMotion,
                       unitName: unitName, singularUnitName: singularUnitName,
                       onHover: { date in hoveredDate = date },
                       onActivate: { date in hoveredDate = date })
                .overlay(alignment: .topTrailing) {
                    if let activeDay {
                        tooltip(activeDay)
                            .padding(.top, MuesliCalendarHeatmapMetrics.tooltipPaddingVertical)
                    }
                }
            if showsLegend {
                MuesliCalendarHeatmapLegend(unitName: unitName)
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
            pageIndex = pageState.defaultIndex
            hoveredDate = nil
            focusedDate = nil
        }
        .onAppear { pageIndex = state.defaultIndex }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(activeDay.map { MuesliCalendarHeatmapLogic.accessibilityValue(
            for: $0, calendar: calendar, unitName: unitName, singularUnitName: singularUnitName) } ?? "No day selected")
        .accessibilityHint("Use the arrow keys to read daily counts")
    }

    private var weekdayHeader: some View {
        HStack(spacing: MuesliCalendarHeatmapMetrics.gap) {
            ForEach(MuesliCalendarHeatmapLogic.weekdayLabels, id: \.self) { label in
                Text(label)
                    .font(MuesliTheme.font(size: MuesliCalendarHeatmapMetrics.weekdayLabelSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .frame(width: cellWidth, alignment: .center)
            }
        }
        .accessibilityHidden(true)
    }

    private var cellWidth: CGFloat {
        (resolvedWidth - MuesliCalendarHeatmapMetrics.gap * CGFloat(MuesliCalendarHeatmapLogic.columnCount - 1)) / CGFloat(MuesliCalendarHeatmapLogic.columnCount)
    }

    private func pager(state: (pages: [MuesliCalendarHeatmapPage], defaultIndex: Int)) -> some View {
        HStack(spacing: MuesliCalendarHeatmapMetrics.gap) {
            pagerButton("Previous month", symbol: .caretLeft, enabled: pageIndex > 0) {
                pageIndex = max(0, pageIndex - 1)
            }
            Text(pageTitle(currentPage))
                .font(MuesliTheme.font(size: MuesliCalendarHeatmapMetrics.pagerTitleSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            pagerButton("Next month", symbol: .caretRight, enabled: pageIndex < state.pages.count - 1) {
                pageIndex = min(state.pages.count - 1, pageIndex + 1)
            }
        }
    }

    private func pageTitle(_ page: MuesliCalendarHeatmapPage?) -> String {
        guard let month = page?.monthStart else { return "" }
        return month.formatted(.dateTime.month(.wide).year())
    }

    private func pagerButton(_ label: String, symbol: AIIconName, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MuesliIcon(symbol, size: MuesliCalendarHeatmapMetrics.pagerIconSize)
                .foregroundStyle(enabled ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
                .frame(width: MuesliTheme.controlHeight, height: MuesliTheme.controlHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private func tooltip(_ day: MuesliCalendarHeatmapDay) -> some View {
        Text(MuesliCalendarHeatmapLogic.tooltipText(for: day, calendar: calendar,
                                                    unitName: unitName, singularUnitName: singularUnitName))
            .font(MuesliTheme.font(size: MuesliCalendarHeatmapMetrics.pagerTitleSize, weight: .medium))
            .foregroundStyle(MuesliTheme.textPrimary)
            .padding(.horizontal, MuesliCalendarHeatmapMetrics.tooltipPaddingHorizontal)
            .padding(.vertical, MuesliCalendarHeatmapMetrics.tooltipPaddingVertical)
            .background(MuesliTheme.backgroundBase, in: RoundedRectangle(cornerRadius: MuesliChartMetrics.tooltipCornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliChartMetrics.tooltipCornerRadius)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
            }
            .fixedSize()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func moveFocus(by offset: Int) {
        let pageDays = (currentPage?.days ?? days).sorted { $0.date < $1.date }
        guard !pageDays.isEmpty else { return }
        let current = focusedDate.flatMap { date in pageDays.firstIndex { calendar.isDate($0.date, inSameDayAs: date) } }
        let next: Int
        if let current {
            next = min(max(current + offset, 0), pageDays.count - 1)
        } else {
            next = offset < 0 ? pageDays.count - 1 : 0
        }
        focusedDate = pageDays[next].date
    }
}

// MARK: - 6. WEEK GRID
private struct WeeklyGrid: View {
    let weeks: [[MuesliCalendarHeatmapDay?]]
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

    private var gap: CGFloat { MuesliCalendarHeatmapMetrics.gap }
    private var cellWidth: CGFloat {
        (width - gap * CGFloat(MuesliCalendarHeatmapLogic.columnCount - 1)) / CGFloat(MuesliCalendarHeatmapLogic.columnCount)
    }

    var body: some View {
        VStack(spacing: gap) {
            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                HStack(spacing: gap) {
                    ForEach(0..<MuesliCalendarHeatmapLogic.columnCount, id: \.self) { column in
                        if let day = week[column] {
                            HeatmapCell(day: day, level: MuesliCalendarHeatmapLogic.levelIndex(value: day.value),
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
    let day: MuesliCalendarHeatmapDay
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
        RoundedRectangle(cornerRadius: MuesliCalendarHeatmapMetrics.radius)
            .fill(MuesliCalendarHeatmapLogic.color(level: level))
            .frame(width: width, height: height)
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: MuesliCalendarHeatmapMetrics.radius)
                        .stroke(MuesliTheme.textPrimary, lineWidth: MuesliCalendarHeatmapMetrics.todayOutlineWidth)
                        .padding(MuesliCalendarHeatmapMetrics.todayOutlineInset)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                Text("\(calendar.component(.day, from: day.date))")
                    .font(MuesliTheme.font(size: MuesliCalendarHeatmapMetrics.dayNumberSize, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(MuesliCalendarHeatmapLogic.ink(level: level))
            }
            .opacity(isDimmed ? MuesliChartMetrics.dimmedOpacity : 1)
            .scaleEffect(settled ? 1 : 0.6)
            .opacity(settled ? 1 : 0)
            .onAppear {
                if reduceMotion || reduceMotionSetting {
                    settled = true
                } else {
                    withAnimation(MuesliChartMotion.cellAnimation(column: column, columns: MuesliCalendarHeatmapLogic.columnCount, reduceMotion: false)) {
                        settled = true
                    }
                }
            }
            .onHover { onHover($0) }
            .onTapGesture { onActivate() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(MuesliCalendarHeatmapLogic.accessibilityValue(
                for: day, calendar: calendar, unitName: unitName, singularUnitName: singularUnitName))
            .accessibilityAddTraits(.isButton)
    }
}

// MARK: - 8. HEATMAP LEGEND
/// The sequential scale key: Fewer words, the five steps from the empty neutral to the peak, More.
struct MuesliCalendarHeatmapLegend: View {
    var unitName: String = "words"

    var body: some View {
        HStack(spacing: MuesliCalendarHeatmapMetrics.legendGap) {
            Text("Fewer \(unitName)")
            ForEach(0..<5, id: \.self) { step in
                RoundedRectangle(cornerRadius: MuesliCalendarHeatmapMetrics.swatchRadius)
                    .fill(MuesliCalendarHeatmapLogic.color(level: step))
                    .frame(width: MuesliCalendarHeatmapMetrics.swatchSize, height: MuesliCalendarHeatmapMetrics.swatchSize)
            }
            Text("More")
        }
        .font(MuesliTheme.font(size: MuesliCalendarHeatmapMetrics.legendTextSize, weight: .medium))
        .foregroundStyle(MuesliTheme.textTertiary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fewer \(unitName) to more \(unitName), five steps")
    }
}
