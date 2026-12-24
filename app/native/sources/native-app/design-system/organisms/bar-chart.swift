// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Bar Chart
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. CHART DATA
/// One daily sample fed to the chart before aggregation.
struct TranscriberBarChartSample: Equatable {
    let date: Date
    let value: Double

    init(date: Date, value: Double) {
        self.date = date
        self.value = value
    }
}

/// How a daily series is bucketed for the bars.
enum TranscriberBarChartAggregation: Equatable {
    case daily, weekly, monthly
}

/// One bar of the chart: its date, value and optional x-axis tick label.
struct TranscriberBarChartPoint: Identifiable, Equatable {
    let id: String
    let date: Date
    let value: Double
    /// The short date shown in the tooltip and date pill for every bar, such as "9 Dec".
    let dateLabel: String
    /// The tooltip line's date with its weekday, such as "Wed, 9 Dec".
    let weekdayLabel: String?
    /// The x-axis tick label, set only on the bars that carry a tick.
    let tickLabel: String?
    /// The sequential step the bar draws in, when the caller owns a scale another chart shares.
    /// Nil takes the step from the bar's share of the plot.
    let level: Int?

    init(id: String, date: Date, value: Double, dateLabel: String = "", weekdayLabel: String? = nil,
         tickLabel: String? = nil, level: Int? = nil) {
        self.id = id
        self.date = date
        self.value = value
        self.dateLabel = dateLabel
        self.weekdayLabel = weekdayLabel
        self.tickLabel = tickLabel
        self.level = level
    }
}

/// The y domain of a chart: its top value and its evenly spaced tick values.
struct TranscriberBarChartDomain: Equatable {
    let maximum: Double
    let ticks: [Double]
}

/// The hues a series climbs through from its quiet bars to its busy ones, so two series on the
/// same plot never read as one.
enum TranscriberBarChartRamp: Equatable {
    /// Deep teal, teal, green and lime.
    case heat
    /// Blue, then violet.
    case cool
}

/// Where a chart's reader is: the pointer or the arrow keys, whichever spoke last, so neither
/// hides the other nor a pinned day behind a stale position.
struct TranscriberChartCursor<Position: Equatable>: Equatable {
    private(set) var hovered: Position?
    private(set) var focused: Position?
    /// The last place either of them stood, which the arrow keys go on from.
    private(set) var origin: Position?

    var active: Position? { hovered ?? focused }

    mutating func hover(_ position: Position) {
        hovered = position
        focused = nil
        origin = position
    }

    mutating func endHover() { hovered = nil }

    mutating func focus(_ position: Position) {
        focused = position
        hovered = nil
        origin = position
    }

    /// A press hands the chart to whatever it pinned.
    mutating func press(_ position: Position) {
        focused = nil
        origin = position
    }

    mutating func endFocus() { focused = nil }
}

enum TranscriberBarChartLogic {
    /// The heat step a bar draws in, from its share of the chart's own peak: deep teal for the
    /// quietest quarter, then teal, green and lime for the busiest bars. A changing hue, not
    /// only a changing height, keeps a busy day apart from a quiet one at a glance.
    static func barColor(fraction: Double, ramp: TranscriberBarChartRamp = .heat) -> Color {
        if ramp == .cool { return fraction < 0.5 ? TranscriberTheme.chartCategory1 : TranscriberTheme.chartCategory5 }
        switch fraction {
        case ..<0.25: return TranscriberTheme.chartSequential2
        case ..<0.5: return TranscriberTheme.chartSequential3
        case ..<0.8: return TranscriberTheme.chartSequential4
        default: return TranscriberTheme.chartSequential5
        }
    }

    /// The colour of one bar: the caller's shared step when it carries one, else its share.
    static func barColor(_ point: TranscriberBarChartPoint, fraction: Double, ramp: TranscriberBarChartRamp) -> Color {
        guard ramp == .heat, let level = point.level else { return barColor(fraction: fraction, ramp: ramp) }
        return TranscriberCalendarHeatmapLogic.color(level: level)
    }

    /// Groups daily samples into bars: daily keeps each day, weekly sums a Monday-first week and
    /// monthly sums a calendar month.
    static func group(samples: [TranscriberBarChartSample], by aggregation: TranscriberBarChartAggregation,
                      calendar: Calendar = .current) -> [TranscriberBarChartSample] {
        guard aggregation != .daily else { return samples.sorted { $0.date < $1.date } }
        var buckets: [Date: Double] = [:]
        for sample in samples {
            let day = calendar.startOfDay(for: sample.date)
            let key: Date
            switch aggregation {
            case .daily:
                key = day
            case .weekly:
                let offset = TranscriberDateFormatting.columnIndex(for: day, calendar: calendar)
                key = calendar.date(byAdding: .day, value: -offset, to: day) ?? day
            case .monthly:
                let parts = calendar.dateComponents([.year, .month], from: day)
                key = calendar.date(from: DateComponents(year: parts.year, month: parts.month, day: 1)) ?? day
            }
            buckets[key, default: 0] += sample.value
        }
        return buckets.keys.sorted().map { TranscriberBarChartSample(date: $0, value: buckets[$0] ?? 0) }
    }

    /// The y domain: three even rows above zero with a 1, 2 or 5 step, because those steps give
    /// round tick labels, such as 0, 500, 1,000 and 1,500 for a peak near 1,320.
    static func domain(for values: [Double], intervals: Int = 3) -> TranscriberBarChartDomain {
        let peak = values.max() ?? 0
        guard peak > 0 else { return TranscriberBarChartDomain(maximum: 1, ticks: [0, 1]) }
        let raw = peak / Double(max(1, intervals))
        let magnitude = pow(10, floor(log10(raw)))
        let normalized = raw / magnitude
        let step: Double
        if normalized <= 1 { step = 1 }
        else if normalized <= 2 { step = 2 }
        else if normalized <= 5 { step = 5 }
        else { step = 10 }
        let niceStep = step * magnitude
        let top = niceStep * Double(max(1, intervals))
        let ticks = (0...max(1, intervals)).map { Double($0) * niceStep }
        return TranscriberBarChartDomain(maximum: top, ticks: ticks)
    }

    /// The bar's height fraction inside a domain, from zero to one.
    static func fraction(value: Double, domain: TranscriberBarChartDomain) -> Double {
        guard domain.maximum > 0 else { return 0 }
        return min(1, max(0, value / domain.maximum))
    }

    /// The index of the peak bar, the first one when two share the top.
    static func peakIndex(values: [Double]) -> Int? {
        guard let peak = values.max(), peak > 0 else { return nil }
        return values.firstIndex(of: peak)
    }

    /// The bar under a pointer at `x` in the plot width, or nil outside the plot.
    static func hoverIndex(x: CGFloat, width: CGFloat, count: Int) -> Int? {
        guard count > 0, width > 0, x >= 0, x <= width else { return nil }
        return min(count - 1, max(0, Int(x / (width / CGFloat(count)))))
    }

    /// The bar a pinned day sits on, or nil once that day left the plot.
    static func pinnedIndex(_ date: Date?, points: [TranscriberBarChartPoint]) -> Int? {
        date.flatMap { date in points.firstIndex { $0.date == date } }
    }

    /// The pin after a press on a bar: the pressed day, or none when it was already pinned.
    static func pin(afterPressing index: Int, points: [TranscriberBarChartPoint], pinned: Date?) -> Date? {
        guard points.indices.contains(index) else { return pinned }
        return points[index].date == pinned ? nil : points[index].date
    }

    /// A count with its unit, singular for one, such as "980 words" and "1 meeting".
    static func valueText(_ value: String, unitName: String) -> String {
        value == "1" && unitName.hasSuffix("s") ? "1 \(unitName.dropLast())" : "\(value) \(unitName)"
    }

    /// The opacity of a bar while another bar is hovered or focused.
    static func barOpacity(index: Int, activeIndex: Int?) -> Double {
        guard let activeIndex else { return 1 }
        return index == activeIndex ? 1 : TranscriberChartMetrics.dimmedOpacity
    }

    /// The opacity of a tick label while the date pill covers `pill` of the axis row. A label the
    /// pill touches fades whole, because half a date beside the pill reads as a broken one.
    static func tickOpacity(centre: CGFloat, width: CGFloat, pill: ClosedRange<CGFloat>?) -> Double {
        guard let pill else { return 1 }
        return centre + width / 2 >= pill.lowerBound && centre - width / 2 <= pill.upperBound ? 0 : 1
    }

    /// The ticks a row this narrow can hold without two labels touching. The last day keeps its
    /// label, and an earlier one gives way to the kept label after it. Beside the last day it
    /// takes a whole label's width of room, because the end of the period falls off the even
    /// step and a nearer date reads as one with it.
    static func clearTicks(_ labels: [(index: Int, centre: CGFloat, width: CGFloat)], gap: CGFloat) -> Set<Int> {
        var kept: Set<Int> = []
        var edge = CGFloat.greatestFiniteMagnitude
        for label in labels.sorted(by: { $0.centre > $1.centre }) {
            let room = kept.count == 1 ? max(gap, label.width) : gap
            guard label.centre + label.width / 2 + room <= edge else { continue }
            kept.insert(label.index)
            edge = label.centre - label.width / 2
        }
        return kept
    }

    /// The tick indices for the x axis: the first and last days plus evenly spaced days between,
    /// shifting a tick by a day when that lands on the first of a month so the month start shows.
    static func xTickIndices(dates: [Date], calendar: Calendar = .current) -> [Int] {
        let count = dates.count
        guard count > 1 else { return count == 1 ? [0] : [] }
        let step = max(1, Int((Double(count - 1) / 6.0).rounded()))
        let minimumGap = max(1, step / 2)
        var result = [0]
        var cursor = step
        while cursor < count - 1 {
            var index = cursor
            if index + 1 < count, calendar.component(.day, from: dates[index + 1]) == 1 {
                index += 1
            }
            if index < count - 1, index - (result.last ?? 0) >= minimumGap, count - 1 - index >= minimumGap {
                result.append(index)
            }
            cursor = index + step
        }
        if let last = result.last, last != count - 1 {
            if count - 1 - last < minimumGap, result.count > 1 { result.removeLast() }
            result.append(count - 1)
        }
        return result
    }

    /// The tween between an old and a new y domain over the morph progress, zero to one.
    static func interpolate(from old: TranscriberBarChartDomain, to new: TranscriberBarChartDomain, progress: Double) -> TranscriberBarChartDomain {
        let t = min(1, max(0, progress))
        let maximum = old.maximum + (new.maximum - old.maximum) * t
        let count = max(old.ticks.count, new.ticks.count)
        let ticks = (0..<count).map { index -> Double in
            let oldValue = index < old.ticks.count ? old.ticks[index] : (old.ticks.last ?? old.maximum)
            let newValue = index < new.ticks.count ? new.ticks[index] : (new.ticks.last ?? new.maximum)
            return oldValue + (newValue - oldValue) * t
        }
        return TranscriberBarChartDomain(maximum: maximum, ticks: ticks)
    }

    /// Which y labels fade out, which cascade in and each incoming label's delay over the morph.
    static func labelTransition(from old: TranscriberBarChartDomain, to new: TranscriberBarChartDomain)
        -> (fadingOut: [Double], cascadingIn: [(value: Double, delay: TimeInterval)]) {
        let fading = old.ticks.filter { value in !new.ticks.contains { abs($0 - value) < 0.0001 } }
        let count = max(1, new.ticks.count)
        let cascade = new.ticks.enumerated().map { index, value in
            (value: value, delay: TranscriberChartMotion.morph * Double(index) / Double(count))
        }
        return (fading, cascade)
    }

    /// The bar index one step from `current` by arrow keys, clamped to the bars.
    static func focusedIndex(from current: Int?, by offset: Int, count: Int) -> Int? {
        guard count > 0 else { return nil }
        guard let current else { return offset < 0 ? count - 1 : 0 }
        return min(count - 1, max(0, current + offset))
    }

    /// The bar that carries the peak treatment: the busiest day for a full range, or the single
    /// current bar of a first-dictation state.
    static func peakColors(peakIndex: Int?, count: Int) -> [Bool] {
        (0..<count).map { $0 == peakIndex }
    }
}

// MARK: - 2. BAR CHART METRICS
enum TranscriberBarChartMetrics {
    static var plotTop: CGFloat { TranscriberChartMetrics.plotTopMargin }
    static var plotLeading: CGFloat { TranscriberChartMetrics.plotLeadingMargin }
    static var plotTrailing: CGFloat { TranscriberChartMetrics.plotTrailingMargin }
    static var xLabelArea: CGFloat { rem(24) }
    static var axisLabelGap: CGFloat { TranscriberChartMetrics.axisLabelGap }
    static var axisLabelOffset: CGFloat { rem(5) }
    static var axisLabelWidth: CGFloat { rem(34) }
    static var cornerRadius: CGFloat { TranscriberChartMetrics.barCornerRadius }
    static var zeroHeight: CGFloat { TranscriberChartMetrics.zeroBarHeight }
    static var dashOn: CGFloat { TranscriberChartMetrics.gridDashOn }
    static var dashOff: CGFloat { TranscriberChartMetrics.gridDashOff }
    static var tooltipPaddingHorizontal: CGFloat { TranscriberTheme.spacing8 }
    static var tooltipPaddingVertical: CGFloat { TranscriberTheme.spacing6 }
    static var tooltipCornerRadius: CGFloat { TranscriberChartMetrics.tooltipCornerRadius }
    static var crosshairWidth: CGFloat { rem(1) }
    static var dotSize: CGFloat { rem(8) }
    static var datePillPaddingVertical: CGFloat { TranscriberTheme.spacing3 }
    static var tooltipOffset: CGFloat { rem(10) }
    static var tooltipVerticalInset: CGFloat { rem(18) }
    static var tooltipCornerOffset: CGFloat { rem(8) }
    static var emptyLineWidth: CGFloat { rem(1) }
}

// MARK: - 3. BAR CHART
/// The shared vertical bar chart: one bar per day, week or month, a dashed horizontal grid, axis
/// labels, bars that climb a hue ramp, a hover or keyboard crosshair, dot, date pill and
/// tooltip, other bars dimmed, the reveal stagger and the range morph. Tier 2, a behaviour model
/// and a Root with named slots. Follows Untitled UI's bar chart for the plot and bklit for the
/// chrome and motion.
struct TranscriberBarChart: View {
    let points: [TranscriberBarChartPoint]
    var plotHeight: CGFloat = TranscriberChartMetrics.plotHeight
    var intervals: Int = 3
    var accessibilityLabel: String = "Bar chart"
    var emptyMessage: String = "No activity in this period yet."
    var unitName: String = "words"
    var ramp: TranscriberBarChartRamp = .heat
    /// The day a press keeps open after the pointer leaves. Nil leaves the bars unpressable.
    var pinned: Binding<Date?>? = nil
    /// A bar the render harness shows hovered, since a screenshot cannot move the pointer.
    var restingIndex: Int? = nil

    @State private var cursor = TranscriberChartCursor<Int>()
    @State private var tooltipVisible = false
    @State private var hideTask: Task<Void, Never>?
    @State private var revealBars = false
    @State private var displayedDomain: TranscriberBarChartDomain?
    @FocusState private var isFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var values: [Double] { points.map(\.value) }
    private var domain: TranscriberBarChartDomain {
        TranscriberBarChartLogic.domain(for: values, intervals: intervals)
    }
    private var activeIndex: Int? {
        cursor.active ?? pinnedIndex ?? restingIndex
    }
    /// The bar that shows its crosshair, date pill and tooltip.
    private var calloutIndex: Int? {
        guard let activeIndex, points.indices.contains(activeIndex),
              tooltipVisible || restingIndex != nil || cursor.focused != nil || activeIndex == pinnedIndex else { return nil }
        return activeIndex
    }
    private var pinnedIndex: Int? {
        TranscriberBarChartLogic.pinnedIndex(pinned?.wrappedValue, points: points)
    }
    private var hasData: Bool {
        points.contains { $0.value > 0 }
    }

    var body: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width)
            let plotWidth = max(1, width - TranscriberBarChartMetrics.plotLeading - TranscriberBarChartMetrics.plotTrailing)
            ZStack(alignment: .topLeading) {
                if points.isEmpty || !hasData {
                    emptyBody(width: width)
                } else {
                    grid(width: width, plotWidth: plotWidth)
                    bars(plotWidth: plotWidth)
                    xLabels(plotWidth: plotWidth, width: width)
                    // Above the axis, so the date pill covers the tick label it stands on.
                    activeOverlay(plotWidth: plotWidth, plotWidthTotal: width)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                guard points.count > 0, hasData else { return }
                switch phase {
                case .active(let location):
                    let plotX = location.x - TranscriberBarChartMetrics.plotLeading
                    if let index = TranscriberBarChartLogic.hoverIndex(x: plotX, width: plotWidth, count: points.count) {
                        show(index: index)
                    }
                case .ended:
                    scheduleHide()
                }
            }
            .simultaneousGesture(SpatialTapGesture().onEnded { tap in
                guard hasData, let index = TranscriberBarChartLogic.hoverIndex(
                    x: tap.location.x - TranscriberBarChartMetrics.plotLeading, width: plotWidth, count: points.count) else { return }
                cursor.press(index)
                togglePin(index)
            })
        }
        .frame(height: TranscriberBarChartMetrics.plotTop + plotHeight + TranscriberBarChartMetrics.xLabelArea)
        .focusable()
        .focused($isFocused)
        .onKeyPress(.leftArrow) { moveFocus(by: -1); return .handled }
        .onKeyPress(.rightArrow) { moveFocus(by: 1); return .handled }
        .onKeyPress(keys: [.return, .space]) { _ in
            guard pinned != nil, let index = activeIndex else { return .ignored }
            togglePin(index)
            return .handled
        }
        .onKeyPress(.escape) {
            guard pinned?.wrappedValue != nil else { return .ignored }
            pinned?.wrappedValue = nil
            return .handled
        }
        .onChange(of: isFocused) { _, focused in
            if !focused { cursor.endFocus() }
        }
        .onChange(of: pinned?.wrappedValue) { _, day in
            if day == nil { cursor.endFocus() }
        }
        .onChange(of: points.map(\.date)) { _, _ in cursor = TranscriberChartCursor() }
        .onChange(of: domain) { previous, next in
            guard previous != next else { displayedDomain = next; return }
            withAnimation(TranscriberChartMotion.morphAnimation(reduceMotion: reduceMotion)) {
                displayedDomain = next
            }
        }
        .onAppear {
            if displayedDomain == nil { displayedDomain = domain }
            revealBars = true
        }
        .onDisappear { hideTask?.cancel() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: moveFocus(by: 1)
            case .decrement: moveFocus(by: -1)
            @unknown default: break
            }
        }
        .accessibilityAction {
            if let index = activeIndex { togglePin(index) }
        }
    }

    // MARK: - Plot pieces

    private func grid(width: CGFloat, plotWidth: CGFloat) -> some View {
        let ticks = (displayedDomain ?? domain).ticks
        let top = TranscriberBarChartMetrics.plotTop
        return ZStack(alignment: .topLeading) {
            ForEach(Array(ticks.enumerated()), id: \.offset) { index, value in
                let y = top + plotHeight - yPosition(value, domain: displayedDomain ?? domain)
                let isBaseline = index == 0
                Path { path in
                    path.move(to: CGPoint(x: TranscriberBarChartMetrics.plotLeading, y: y))
                    path.addLine(to: CGPoint(x: TranscriberBarChartMetrics.plotLeading + plotWidth, y: y))
                }
                .stroke(isBaseline ? TranscriberTheme.chartAxisLabel : TranscriberTheme.chartGrid,
                        style: StrokeStyle(lineWidth: TranscriberTheme.hairline, dash: isBaseline ? [] : [TranscriberBarChartMetrics.dashOn, TranscriberBarChartMetrics.dashOff]))
                Text(Self.axisText(value))
                    .font(TranscriberTheme.metadata())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.chartAxisLabel)
                    .contentTransition(.numericText())
                    .fixedSize()
                    .frame(width: TranscriberBarChartMetrics.axisLabelWidth, alignment: .trailing)
                    .position(x: TranscriberBarChartMetrics.axisLabelWidth / 2, y: y)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: width, height: top + plotHeight + 1, alignment: .topLeading)
    }

    private func yPosition(_ value: Double, domain: TranscriberBarChartDomain) -> CGFloat {
        let fraction = TranscriberBarChartLogic.fraction(value: value, domain: domain)
        return CGFloat(fraction) * plotHeight
    }

    private func bars(plotWidth: CGFloat) -> some View {
        let evaluationDomain = displayedDomain ?? domain
        let peak = TranscriberBarChartLogic.peakIndex(values: values)
        let slotWidth = plotWidth / CGFloat(max(1, points.count))
        return HStack(spacing: 0) {
            ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                let fraction = TranscriberBarChartLogic.fraction(value: point.value, domain: domain)
                let barHeight = point.value <= 0 ? TranscriberBarChartMetrics.zeroHeight : max(TranscriberBarChartMetrics.zeroHeight, CGFloat(fraction) * plotHeight)
                let isPeak = index == peak && peak != nil
                BarView(height: barHeight, color: TranscriberBarChartLogic.barColor(point, fraction: isPeak ? 1 : fraction, ramp: ramp),
                        fraction: fraction, domainMaximum: evaluationDomain.maximum,
                        index: index, count: points.count, reduceMotion: reduceMotion,
                        revealed: revealBars)
                    .frame(width: slotWidth * CGFloat(1 - 2 * TranscriberChartMetrics.barSlotInset), height: barHeight)
                    .frame(width: slotWidth, height: plotHeight, alignment: .bottom)
                    .opacity(TranscriberBarChartLogic.barOpacity(index: index, activeIndex: activeIndex))
                    .animation(TranscriberChartMotion.crosshairAnimation(reduceMotion: reduceMotion), value: activeIndex)
            }
        }
        .frame(width: plotWidth, height: plotHeight, alignment: .bottomLeading)
        .offset(x: TranscriberBarChartMetrics.plotLeading, y: TranscriberBarChartMetrics.plotTop)
    }

    private func xLabels(plotWidth: CGFloat, width: CGFloat) -> some View {
        let indices = TranscriberBarChartLogic.xTickIndices(dates: points.map(\.date))
        let slotWidth = plotWidth / CGFloat(max(1, points.count))
        let pill = calloutIndex.map { index in
            let pillWidth = Self.axisTextWidth(pillText(points[index]), weight: .semibold) + 2 * TranscriberBarChartMetrics.tooltipPaddingHorizontal
            let centre = TranscriberChartTooltipLayout.centre(
                x: TranscriberBarChartMetrics.plotLeading + (CGFloat(index) + 0.5) * slotWidth, width: pillWidth, within: 0...width)
            return (centre - pillWidth / 2)...(centre + pillWidth / 2)
        }
        let clear = TranscriberBarChartLogic.clearTicks(indices.compactMap { index in
            guard points.indices.contains(index), let label = points[index].tickLabel else { return nil }
            return (index, TranscriberBarChartMetrics.plotLeading + (CGFloat(index) + 0.5) * slotWidth,
                    Self.axisTextWidth(label, weight: .medium))
        }, gap: TranscriberTheme.spacing4)
        return ZStack(alignment: .topLeading) {
            ForEach(indices.filter(clear.contains), id: \.self) { index in
                if points.indices.contains(index), let label = points[index].tickLabel {
                    let centre = TranscriberBarChartMetrics.plotLeading + (CGFloat(index) + 0.5) * slotWidth
                    Text(label)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.chartAxisLabel)
                        .fixedSize()
                        .opacity(TranscriberBarChartLogic.tickOpacity(
                            centre: centre, width: Self.axisTextWidth(label, weight: .medium), pill: pill))
                        .position(x: centre,
                                  y: TranscriberBarChartMetrics.plotTop + plotHeight + TranscriberBarChartMetrics.axisLabelGap + TranscriberBarChartMetrics.axisLabelOffset)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(width: width, height: TranscriberBarChartMetrics.plotTop + plotHeight + TranscriberBarChartMetrics.xLabelArea, alignment: .topLeading)
        .animation(TranscriberChartMotion.crosshairAnimation(reduceMotion: reduceMotion), value: calloutIndex)
    }

    /// The width a label takes on the axis row, from the same face its text draws in.
    private static func axisTextWidth(_ text: String, weight: Font.Weight) -> CGFloat {
        let font = TranscriberTheme.nativeFont(size: TranscriberChartMetrics.axisLabelSize, weight: weight)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    private func pillText(_ point: TranscriberBarChartPoint) -> String {
        point.dateLabel.isEmpty ? (point.tickLabel ?? "") : point.dateLabel
    }

    private func activeOverlay(plotWidth: CGFloat, plotWidthTotal: CGFloat) -> some View {
        let slotWidth = plotWidth / CGFloat(max(1, points.count))
        let index = calloutIndex
        let top = TranscriberBarChartMetrics.plotTop
        return ZStack(alignment: .topLeading) {
            if let index {
                let point = points[index]
                let x = TranscriberBarChartMetrics.plotLeading + (CGFloat(index) + 0.5) * slotWidth
                let fraction = TranscriberBarChartLogic.fraction(value: point.value, domain: domain)
                let barHeight = max(TranscriberBarChartMetrics.zeroHeight, CGFloat(fraction) * plotHeight)
                let barTop = top + plotHeight - barHeight
                Group {
                    Rectangle()
                        .fill(TranscriberTheme.chartCrosshair)
                        .frame(width: TranscriberBarChartMetrics.crosshairWidth, height: plotHeight)
                        .position(x: x, y: top + plotHeight / 2)
                        .accessibilityHidden(true)
                    Circle()
                        .fill(TranscriberBarChartLogic.barColor(point, fraction: fraction, ramp: ramp))
                        .frame(width: TranscriberBarChartMetrics.dotSize, height: TranscriberBarChartMetrics.dotSize)
                        .position(x: x, y: barTop)
                        .accessibilityHidden(true)
                    Text(pillText(point))
                        .font(TranscriberTheme.sectionHeading())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .padding(.horizontal, TranscriberBarChartMetrics.tooltipPaddingHorizontal)
                        .padding(.vertical, TranscriberBarChartMetrics.datePillPaddingVertical)
                        .background(TranscriberTheme.surfaceSelected, in: RoundedRectangle(cornerRadius: TranscriberBarChartMetrics.tooltipCornerRadius))
                        .fixedSize()
                        // Centred in the axis row, so the pill never reaches the footer under it.
                        .transcriberChartTooltip(x: x, y: top + plotHeight + TranscriberBarChartMetrics.xLabelArea / 2,
                                                 within: 0...plotWidthTotal)
                        .accessibilityHidden(true)
                    tooltip(point, isPinned: index == pinnedIndex)
                        .transcriberChartTooltip(x: x, y: max(TranscriberBarChartMetrics.tooltipVerticalInset, barTop - TranscriberBarChartMetrics.tooltipOffset - TranscriberBarChartMetrics.tooltipVerticalInset),
                                                 within: 0...plotWidthTotal)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(width: plotWidthTotal, height: top + plotHeight + TranscriberBarChartMetrics.xLabelArea, alignment: .topLeading)
        .animation(TranscriberChartMotion.tooltipAnimation(reduceMotion: reduceMotion), value: index)
        .allowsHitTesting(false)
    }

    private func tooltip(_ point: TranscriberBarChartPoint, isPinned: Bool) -> some View {
        let date = point.weekdayLabel ?? (point.dateLabel.isEmpty ? (point.tickLabel ?? "") : point.dateLabel)
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
            Text(isPinned ? "\(date) · Pinned" : date)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
            Text(TranscriberBarChartLogic.valueText(Self.axisText(point.value), unitName: unitName))
                .font(TranscriberTheme.captionSemibold())
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textPrimary)
        }
        .padding(.horizontal, TranscriberBarChartMetrics.tooltipPaddingHorizontal)
        .padding(.vertical, TranscriberBarChartMetrics.tooltipPaddingVertical)
        .background(TranscriberTheme.backgroundBase, in: RoundedRectangle(cornerRadius: TranscriberBarChartMetrics.tooltipCornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberBarChartMetrics.tooltipCornerRadius)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
        }
        .fixedSize()
    }

    private func emptyBody(width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(TranscriberTheme.chartGrid)
                .frame(width: max(1, width - TranscriberBarChartMetrics.plotLeading - TranscriberBarChartMetrics.plotTrailing),
                       height: TranscriberBarChartMetrics.emptyLineWidth)
                .offset(x: TranscriberBarChartMetrics.plotLeading, y: TranscriberBarChartMetrics.plotTop + plotHeight)
            Text(emptyMessage)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .offset(y: TranscriberBarChartMetrics.plotTop + plotHeight / 2)
        }
        .frame(width: width, height: TranscriberBarChartMetrics.plotTop + plotHeight + TranscriberBarChartMetrics.xLabelArea, alignment: .topLeading)
    }

    // MARK: - Interaction

    private var tooltipDate: String {
        guard let index = activeIndex, points.indices.contains(index) else { return "" }
        let point = points[index]
        let date = point.weekdayLabel ?? (point.dateLabel.isEmpty ? (point.tickLabel ?? "") : point.dateLabel)
        let text = "\(date) \(TranscriberBarChartLogic.valueText(Self.axisText(point.value), unitName: unitName))"
        return index == pinnedIndex ? "\(text), pinned" : text
    }

    private var accessibilityValue: String {
        guard hasData else { return emptyMessage }
        if let index = activeIndex, points.indices.contains(index) {
            return tooltipDate
        }
        return "\(Self.axisText(values.reduce(0, +))) \(unitName) total"
    }

    private func show(index: Int) {
        hideTask?.cancel()
        cursor.hover(index)
        if !tooltipVisible {
            withAnimation(TranscriberMotion.animation(.easeOut(duration: TranscriberChartMotion.tooltipFadeIn), reduceMotion: reduceMotion)) {
                tooltipVisible = true
            }
        }
    }

    private func togglePin(_ index: Int) {
        guard let pinned else { return }
        withAnimation(TranscriberChartMotion.crosshairAnimation(reduceMotion: reduceMotion)) {
            pinned.wrappedValue = TranscriberBarChartLogic.pin(afterPressing: index, points: points, pinned: pinned.wrappedValue)
        }
    }

    private func scheduleHide() {
        hideTask?.cancel()
        hideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(TranscriberChartMotion.tooltipFadeOutDelay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            withAnimation(TranscriberMotion.animation(.easeOut(duration: TranscriberChartMotion.tooltipFadeOut), reduceMotion: reduceMotion)) {
                tooltipVisible = false
            }
            cursor.endHover()
        }
    }

    private func moveFocus(by offset: Int) {
        guard hasData else { return }
        guard let next = TranscriberBarChartLogic.focusedIndex(from: cursor.origin ?? pinnedIndex, by: offset, count: points.count) else { return }
        cursor.focus(next)
        tooltipVisible = true
    }

    static func axisText(_ value: Double) -> String {
        let rounded = value.rounded()
        if abs(value - rounded) < 0.05 {
            return Int(rounded).formatted()
        }
        return value.formatted(.number.precision(.fractionLength(1)))
    }
}

// MARK: - 4. BAR
private struct BarView: View {
    let height: CGFloat
    let color: Color
    let fraction: Double
    let domainMaximum: Double
    let index: Int
    let count: Int
    let reduceMotion: Bool
    let revealed: Bool

    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: TranscriberBarChartMetrics.cornerRadius,
                               bottomLeadingRadius: 0, bottomTrailingRadius: 0,
                               topTrailingRadius: TranscriberBarChartMetrics.cornerRadius)
            .fill(LinearGradient(colors: [color, color.opacity(TranscriberChartMetrics.barGradientFloor)],
                                 startPoint: .top, endPoint: .bottom))
            .frame(height: max(1, height * (revealed ? 1 : 0)))
            .frame(maxHeight: .infinity, alignment: .bottom)
            .animation(TranscriberChartMotion.barAnimation(index: index, count: count, reduceMotion: reduceMotion), value: revealed)
            .animation(TranscriberChartMotion.morphAnimation(reduceMotion: reduceMotion), value: fraction)
            .animation(TranscriberChartMotion.morphAnimation(reduceMotion: reduceMotion), value: domainMaximum)
    }
}
