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
    /// The x-axis tick label, set only on the bars that carry a tick.
    let tickLabel: String?

    init(id: String, date: Date, value: Double, dateLabel: String = "", tickLabel: String? = nil) {
        self.id = id
        self.date = date
        self.value = value
        self.dateLabel = dateLabel
        self.tickLabel = tickLabel
    }
}

/// The y domain of a chart: its top value and its evenly spaced tick values.
struct TranscriberBarChartDomain: Equatable {
    let maximum: Double
    let ticks: [Double]
}

enum TranscriberBarChartLogic {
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

    /// The opacity of a bar while another bar is hovered or focused.
    static func barOpacity(index: Int, activeIndex: Int?) -> Double {
        guard let activeIndex else { return 1 }
        return index == activeIndex ? 1 : TranscriberChartMetrics.dimmedOpacity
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
    static var axisLabelSize: CGFloat { TranscriberChartMetrics.axisLabelSize }
    static var axisLabelGap: CGFloat { TranscriberChartMetrics.axisLabelGap }
    static var axisLabelOffset: CGFloat { rem(5) }
    static var axisLabelWidth: CGFloat { rem(34) }
    static var cornerRadius: CGFloat { TranscriberChartMetrics.barCornerRadius }
    static var zeroHeight: CGFloat { TranscriberChartMetrics.zeroBarHeight }
    static var dashOn: CGFloat { TranscriberChartMetrics.gridDashOn }
    static var dashOff: CGFloat { TranscriberChartMetrics.gridDashOff }
    static var tooltipPaddingHorizontal: CGFloat { TranscriberTheme.spacing8 }
    static var tooltipPaddingVertical: CGFloat { TranscriberTheme.spacing6 }
    static var tooltipSize: CGFloat { rem(12) }
    static var tooltipCornerRadius: CGFloat { TranscriberChartMetrics.tooltipCornerRadius }
    static var crosshairWidth: CGFloat { rem(1) }
    static var dotSize: CGFloat { rem(8) }
    static var datePillOffset: CGFloat { rem(8) }
    static var datePillVerticalOffset: CGFloat { rem(8) }
    static var datePillClamp: CGFloat { rem(40) }
    static var tooltipOffset: CGFloat { rem(10) }
    static var tooltipClamp: CGFloat { rem(80) }
    static var tooltipVerticalInset: CGFloat { rem(18) }
    static var tooltipCornerOffset: CGFloat { rem(8) }
    static var emptyLineWidth: CGFloat { rem(1) }
    static var emptyMessageSize: CGFloat { rem(12) }
}

// MARK: - 3. BAR CHART
/// The shared vertical bar chart: one bar per day, week or month, a dashed horizontal grid, axis
/// labels, a peak bar in the primary ink, a hover or keyboard crosshair, dot, date pill and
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
    /// A bar the render harness shows hovered, since a screenshot cannot move the pointer.
    var restingIndex: Int? = nil

    @State private var hoveredIndex: Int?
    @State private var focusedIndex: Int?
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
        hoveredIndex ?? focusedIndex ?? restingIndex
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
                    activeOverlay(plotWidth: plotWidth, plotWidthTotal: width)
                    xLabels(plotWidth: plotWidth, width: width)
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
        }
        .frame(height: TranscriberBarChartMetrics.plotTop + plotHeight + TranscriberBarChartMetrics.xLabelArea)
        .focusable()
        .focused($isFocused)
        .onKeyPress(.leftArrow) { moveFocus(by: -1); return .handled }
        .onKeyPress(.rightArrow) { moveFocus(by: 1); return .handled }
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
                    .font(TranscriberTheme.font(size: TranscriberBarChartMetrics.axisLabelSize, weight: .medium))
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
                BarView(height: barHeight, isPeak: isPeak, fraction: fraction, domainMaximum: evaluationDomain.maximum,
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
        return ZStack(alignment: .topLeading) {
            ForEach(indices, id: \.self) { index in
                if points.indices.contains(index), let label = points[index].tickLabel {
                    Text(label)
                        .font(TranscriberTheme.font(size: TranscriberBarChartMetrics.axisLabelSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.chartAxisLabel)
                        .fixedSize()
                        .position(x: TranscriberBarChartMetrics.plotLeading + (CGFloat(index) + 0.5) * slotWidth,
                                  y: TranscriberBarChartMetrics.plotTop + plotHeight + TranscriberBarChartMetrics.axisLabelGap + TranscriberBarChartMetrics.axisLabelOffset)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(width: width, height: TranscriberBarChartMetrics.plotTop + plotHeight + TranscriberBarChartMetrics.xLabelArea, alignment: .topLeading)
    }

    private func activeOverlay(plotWidth: CGFloat, plotWidthTotal: CGFloat) -> some View {
        let slotWidth = plotWidth / CGFloat(max(1, points.count))
        let index = activeIndex
        let top = TranscriberBarChartMetrics.plotTop
        return ZStack(alignment: .topLeading) {
            if let index, points.indices.contains(index) {
                let point = points[index]
                let x = TranscriberBarChartMetrics.plotLeading + (CGFloat(index) + 0.5) * slotWidth
                let fraction = TranscriberBarChartLogic.fraction(value: point.value, domain: domain)
                let barHeight = max(TranscriberBarChartMetrics.zeroHeight, CGFloat(fraction) * plotHeight)
                let barTop = top + plotHeight - barHeight
                if tooltipVisible || restingIndex != nil || focusedIndex != nil {
                    Rectangle()
                        .fill(TranscriberTheme.chartCrosshair)
                        .frame(width: TranscriberBarChartMetrics.crosshairWidth, height: plotHeight)
                        .position(x: x, y: top + plotHeight / 2)
                        .accessibilityHidden(true)
                    Circle()
                        .fill(TranscriberTheme.chartSeries)
                        .frame(width: TranscriberBarChartMetrics.dotSize, height: TranscriberBarChartMetrics.dotSize)
                        .position(x: x, y: barTop)
                        .accessibilityHidden(true)
                    Text(point.dateLabel.isEmpty ? (point.tickLabel ?? "") : point.dateLabel)
                        .font(TranscriberTheme.font(size: TranscriberBarChartMetrics.axisLabelSize, weight: .semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .padding(.horizontal, TranscriberBarChartMetrics.tooltipPaddingHorizontal)
                        .padding(.vertical, TranscriberBarChartMetrics.tooltipPaddingVertical)
                        .background(TranscriberTheme.surfaceSelected, in: RoundedRectangle(cornerRadius: TranscriberBarChartMetrics.tooltipCornerRadius))
                        .fixedSize()
                        .position(x: min(max(x, TranscriberBarChartMetrics.datePillClamp), plotWidthTotal - TranscriberBarChartMetrics.datePillClamp),
                                  y: top + plotHeight + TranscriberBarChartMetrics.datePillOffset + TranscriberBarChartMetrics.datePillVerticalOffset)
                        .accessibilityHidden(true)
                    tooltip(point)
                        .position(x: min(max(x, TranscriberBarChartMetrics.tooltipClamp), plotWidthTotal - TranscriberBarChartMetrics.tooltipClamp),
                                  y: max(TranscriberBarChartMetrics.tooltipVerticalInset, barTop - TranscriberBarChartMetrics.tooltipOffset - TranscriberBarChartMetrics.tooltipVerticalInset))
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(width: plotWidthTotal, height: top + plotHeight + TranscriberBarChartMetrics.xLabelArea, alignment: .topLeading)
        .animation(TranscriberChartMotion.tooltipAnimation(reduceMotion: reduceMotion), value: index)
        .allowsHitTesting(false)
    }

    private func tooltip(_ point: TranscriberBarChartPoint) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
            Text(Self.axisText(point.value))
                .font(TranscriberTheme.font(size: TranscriberBarChartMetrics.tooltipSize, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text(point.dateLabel.isEmpty ? (point.tickLabel ?? "") : point.dateLabel)
                .font(TranscriberTheme.font(size: TranscriberBarChartMetrics.tooltipSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.textSecondary)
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
                .font(TranscriberTheme.font(size: TranscriberBarChartMetrics.emptyMessageSize, weight: .medium))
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
        let date = point.dateLabel.isEmpty ? (point.tickLabel ?? "") : point.dateLabel
        return "\(date) \(Self.axisText(point.value)) \(unitName)"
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
        hoveredIndex = index
        if !tooltipVisible {
            withAnimation(TranscriberMotion.animation(.easeOut(duration: TranscriberChartMotion.tooltipFadeIn), reduceMotion: reduceMotion)) {
                tooltipVisible = true
            }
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
            hoveredIndex = nil
        }
    }

    private func moveFocus(by offset: Int) {
        guard hasData else { return }
        focusedIndex = TranscriberBarChartLogic.focusedIndex(from: focusedIndex, by: offset, count: points.count)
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
    let isPeak: Bool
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
            .fill(isPeak ? TranscriberTheme.textPrimary : TranscriberTheme.chartSeries)
            .frame(height: max(1, height * (revealed ? 1 : 0)))
            .frame(maxHeight: .infinity, alignment: .bottom)
            .animation(TranscriberChartMotion.barAnimation(index: index, count: count, reduceMotion: reduceMotion), value: revealed)
            .animation(TranscriberChartMotion.morphAnimation(reduceMotion: reduceMotion), value: fraction)
            .animation(TranscriberChartMotion.morphAnimation(reduceMotion: reduceMotion), value: domainMaximum)
    }
}
