// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Sparkline
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. SPARKLINE POINT
/// One sample of a sparkline: its value and the line the tooltip shows for it.
struct TranscriberSparklinePoint: Equatable {
    let value: Double
    /// The tooltip text, such as "13 Dec · 750 words".
    let label: String

    init(value: Double, label: String) {
        self.value = value
        self.label = label
    }
}

/// The side of the line a sparkline's tooltip opens on.
enum TranscriberSparklineTooltipSide: Equatable {
    case above, below
}

// MARK: - 2. SPARKLINE LOGIC
/// The pure sparkline rules: the normalised line positions and the sample under the pointer.
enum TranscriberSparklineLogic {
    /// Each point as a fraction of the plot, x from 0 to 1 left to right and y from 0 at the
    /// lowest value to 1 at the highest. A flat series sits in the middle.
    static func positions(_ values: [Double]) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let low = values.min() ?? 0
        let high = values.max() ?? 0
        let span = high - low
        let step = values.count > 1 ? 1 / Double(values.count - 1) : 0
        return values.enumerated().map { index, value in
            CGPoint(x: values.count > 1 ? Double(index) * step : 0.5,
                    y: span > 0 ? (value - low) / span : 0.5)
        }
    }

    /// The trend of a series: each sample averaged with its neighbours, nearer ones counting
    /// more. A month of single days drawn sample by sample at this size is a saw, not a trend, so
    /// a month averages about a week, which also levels its weekends. A week draws as it is.
    static func trend(_ values: [Double]) -> [Double] {
        let radius = values.count / 8
        guard radius > 0 else { return values }
        return values.indices.map { index in
            var sum = 0.0, weights = 0.0
            for offset in -radius...radius where values.indices.contains(index + offset) {
                let weight = Double(radius + 1 - abs(offset))
                sum += values[index + offset] * weight
                weights += weight
            }
            return sum / weights
        }
    }

    /// The Bezier handles between each pair of points of a monotone curve, which rounds the line
    /// without ever rising above a peak or dipping below a low the samples do not have.
    static func handles(_ points: [CGPoint]) -> [(first: CGPoint, second: CGPoint)] {
        guard points.count > 1 else { return [] }
        let slopes = zip(points, points.dropFirst()).map { a, b in b.x > a.x ? (b.y - a.y) / (b.x - a.x) : 0 }
        let tangents = points.indices.map { index -> CGFloat in
            guard index > 0, index < slopes.count else { return slopes[min(index, slopes.count - 1)] }
            let before = slopes[index - 1], after = slopes[index]
            guard before * after > 0 else { return 0 }
            return 2 * before * after / (before + after)
        }
        return slopes.indices.map { index in
            let a = points[index], b = points[index + 1], third = (b.x - a.x) / 3
            return (CGPoint(x: a.x + third, y: a.y + tangents[index] * third),
                    CGPoint(x: b.x - third, y: b.y - tangents[index + 1] * third))
        }
    }

    /// What the smoothed line reads under a sample, such as "7-day trend 1,540", or nil when the
    /// series is short enough to draw as it is.
    static func trendLine(_ values: [Double], at index: Int) -> String? {
        let radius = values.count / 8
        guard radius > 0, values.indices.contains(index) else { return nil }
        return "\(radius * 2 + 1)-day trend \(Int(trend(values)[index].rounded()).formatted())"
    }

    /// The centre of the tooltip, measured from the top of the plot. A tooltip with a trend line is
    /// taller, so above the plot it stands a step higher. Below, the floor kept free under the line
    /// takes its upper part, so it covers no sample.
    static func tooltipY(_ side: TranscriberSparklineTooltipSide, plotHeight: CGFloat, hasTrendLine: Bool) -> CGFloat {
        switch side {
        case .above: return hasTrendLine ? -TranscriberTheme.spacing20 : -TranscriberTheme.spacing16
        case .below: return plotHeight + TranscriberTheme.spacing8
        }
    }

    /// The centre of a tooltip of the given width, measured from the leading edge of the plot.
    /// It stays inside the card. Below the line the text of the figure stands before the plot, so
    /// there the tooltip also starts no further left than the plot does. The card's edge wins
    /// where the tooltip is wider than the room from the plot to that edge.
    static func tooltipX(_ side: TranscriberSparklineTooltipSide, x: CGFloat, width: CGFloat,
                         within card: ClosedRange<CGFloat>) -> CGFloat {
        let centre = TranscriberChartTooltipLayout.centre(x: x, width: width, within: card)
        guard side == .below else { return centre }
        return max(centre, min(width / 2, card.upperBound - width / 2))
    }

    /// The nearest sample to a pointer x inside a plot of the given width.
    static func hoverIndex(x: CGFloat, width: CGFloat, count: Int) -> Int? {
        guard count > 0, width > 0 else { return nil }
        guard count > 1 else { return 0 }
        let fraction = min(max(x / width, 0), 1)
        return Int((fraction * CGFloat(count - 1)).rounded())
    }
}

// MARK: - 3. SPARKLINE
/// The container a sparkline's tooltip stays inside, named by the card that holds it.
enum TranscriberChartTooltip {
    static let bounds = "transcriber.chart.tooltip.bounds"
}

/// Centres one floating label on a point and slides it back inside its bounds by its own measured
/// width, so a long label near an edge is never cut off.
struct TranscriberChartTooltipLayout: Layout {
    let anchor: CGPoint
    let bounds: ClosedRange<CGFloat>
    var side: TranscriberSparklineTooltipSide = .above

    static func centre(x: CGFloat, width: CGFloat, within bounds: ClosedRange<CGFloat>) -> CGFloat {
        let half = width / 2
        guard bounds.upperBound - bounds.lowerBound > width else { return (bounds.lowerBound + bounds.upperBound) / 2 }
        return min(max(x, bounds.lowerBound + half), bounds.upperBound - half)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in rect: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            let width = subview.sizeThatFits(.unspecified).width
            let centre = TranscriberSparklineLogic.tooltipX(side, x: anchor.x, width: width, within: bounds)
            subview.place(at: CGPoint(x: rect.minX + centre, y: rect.minY + anchor.y), anchor: .center, proposal: .unspecified)
        }
    }
}

extension View {
    /// Places this label like `position`, kept inside `within` by its own width.
    func transcriberChartTooltip(x: CGFloat, y: CGFloat, within bounds: ClosedRange<CGFloat>,
                                 side: TranscriberSparklineTooltipSide = .above) -> some View {
        TranscriberChartTooltipLayout(anchor: CGPoint(x: x, y: y), bounds: bounds, side: side) { self }
    }
}

/// A small trend curve with a soft area fill in one chart colour, after bklit's sparkline. The
/// curve is the smoothed trend, and the tooltip names the day's own date and value. It
/// draws itself in from the left on first show, and hovering it pins a dot on the nearest
/// sample with a tooltip naming its date and value. Reduce Motion shows the line at once.
struct TranscriberSparkline: View {
    let points: [TranscriberSparklinePoint]
    let color: Color
    var accessibilityLabel: String = "Trend"
    /// A sample shown as hovered without a pointer, for a reference render of the tooltip.
    var restingIndex: Int? = nil
    /// The drawn width, the regular token unless a tight cell asks for the narrow one.
    var width: CGFloat = TranscriberChartMetrics.sparklineWidth
    /// Below, for a figure whose label stands right over the line.
    var tooltipSide: TranscriberSparklineTooltipSide = .above

    @State private var drawn = false
    @State private var hoveredIndex: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let positions = TranscriberSparklineLogic.positions(TranscriberSparklineLogic.trend(points.map(\.value)))
            // The lowest sample stays above the floor, so the area under it still shows.
            let rise = size.height * (1 - TranscriberChartMetrics.sparklineFloor)
            let mapped = positions.map { CGPoint(x: $0.x * size.width, y: (1 - $0.y) * rise) }
            ZStack(alignment: .topLeading) {
                area(mapped, size: size)
                    .fill(LinearGradient(colors: [color.opacity(TranscriberChartMetrics.sparklineFillOpacity), color.opacity(0)],
                                         startPoint: .top, endPoint: .bottom))
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: size.width * (drawn ? 1 : 0))
                    }
                line(mapped)
                    .trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(color, style: StrokeStyle(lineWidth: TranscriberChartMetrics.sparklineLineWidth, lineCap: .round, lineJoin: .round))
                if let activeIndex = hoveredIndex ?? restingIndex, mapped.indices.contains(activeIndex) {
                    let point = mapped[activeIndex]
                    Rectangle()
                        .fill(TranscriberTheme.chartCrosshair.opacity(TranscriberTheme.opacityMedium))
                        .frame(width: TranscriberTheme.hairline, height: size.height)
                        .position(x: point.x, y: size.height / 2)
                    Circle()
                        .fill(color)
                        .overlay(Circle().strokeBorder(TranscriberTheme.backgroundRaised, lineWidth: TranscriberTheme.hairline))
                        .frame(width: TranscriberChartMetrics.sparklineDotSize, height: TranscriberChartMetrics.sparklineDotSize)
                        .position(point)
                    let card = proxy.bounds(of: .named(TranscriberChartTooltip.bounds))
                    let frame = card?.insetBy(dx: TranscriberTheme.spacing8, dy: 0) ?? CGRect(origin: .zero, size: size)
                    let trendLine = TranscriberSparklineLogic.trendLine(points.map(\.value), at: activeIndex)
                    tooltip(points[activeIndex].label, trend: trendLine)
                        .transcriberChartTooltip(
                            x: point.x,
                            y: TranscriberSparklineLogic.tooltipY(tooltipSide, plotHeight: size.height, hasTrendLine: trendLine != nil),
                            within: frame.minX...max(frame.minX, frame.maxX),
                            side: tooltipSide)
                        .transition(.opacity)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    let index = TranscriberSparklineLogic.hoverIndex(x: location.x, width: size.width, count: points.count)
                    withAnimation(TranscriberChartMotion.crosshairAnimation(reduceMotion: reduceMotion)) { hoveredIndex = index }
                case .ended:
                    withAnimation(TranscriberChartMotion.tooltipAnimation(reduceMotion: reduceMotion)) { hoveredIndex = nil }
                }
            }
        }
        .frame(width: width, height: TranscriberChartMetrics.sparklineHeight)
        .zIndex(hoveredIndex == nil && restingIndex == nil ? 0 : 1)
        .onAppear {
            guard !drawn else { return }
            if reduceMotion { drawn = true; return }
            withAnimation(TranscriberChartMotion.curve(duration: TranscriberChartMotion.sparklineDraw)) { drawn = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(points.last?.label ?? "")
    }

    private func line(_ mapped: [CGPoint]) -> Path {
        Path { path in
            guard let first = mapped.first else { return }
            path.move(to: first)
            addCurve(mapped, to: &path)
        }
    }

    private func addCurve(_ mapped: [CGPoint], to path: inout Path) {
        for (point, handle) in zip(mapped.dropFirst(), TranscriberSparklineLogic.handles(mapped)) {
            path.addCurve(to: point, control1: handle.first, control2: handle.second)
        }
    }

    private func area(_ mapped: [CGPoint], size: CGSize) -> Path {
        Path { path in
            guard let first = mapped.first, let last = mapped.last else { return }
            path.move(to: CGPoint(x: first.x, y: size.height))
            path.addLine(to: first)
            addCurve(mapped, to: &path)
            path.addLine(to: CGPoint(x: last.x, y: size.height))
            path.closeSubpath()
        }
    }

    private func tooltip(_ text: String, trend: String?) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
            Text(text)
                .foregroundStyle(TranscriberTheme.textPrimary)
            if let trend {
                Text(trend)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
            .font(TranscriberTheme.sectionHeading())
            .monospacedDigit()
            .padding(.horizontal, TranscriberTheme.spacing8)
            .padding(.vertical, TranscriberTheme.spacing4)
            .background(TranscriberTheme.backgroundBase, in: RoundedRectangle(cornerRadius: TranscriberChartMetrics.tooltipCornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberChartMetrics.tooltipCornerRadius)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
            }
            .fixedSize()
            .allowsHitTesting(false)
    }
}
