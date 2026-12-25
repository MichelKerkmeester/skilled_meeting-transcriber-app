// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Donut Chart
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. DONUT SLICE
/// One slice of a donut: its label, count, share and categorical colour.
struct TranscriberDonutSlice: Identifiable, Equatable {
    let id: String
    let label: String
    let value: Int
    let color: Color

    init(id: String, label: String, value: Int, color: Color) {
        self.id = id
        self.label = label
        self.value = value
        self.color = color
    }
}

// MARK: - 2. DONUT LOGIC
/// The pure donut rules: slice angles, the slice under the pointer, shares and the dimming.
enum TranscriberDonutLogic {
    /// Each slice's start and end as fractions of the full turn, clockwise from twelve o'clock,
    /// with the shared gap taken out of both ends of every slice.
    static func spans(_ values: [Int], gap: Double = TranscriberChartMetrics.donutSliceGap) -> [(start: Double, end: Double)] {
        let total = Double(values.reduce(0) { $0 + max(0, $1) })
        guard total > 0 else { return values.map { _ in (0, 0) } }
        var cursor = 0.0
        return values.map { value in
            let share = Double(max(0, value)) / total
            let start = cursor
            cursor += share
            let inset = values.count > 1 ? min(gap, share / 4) : 0
            return (start + inset, max(start + inset, cursor - inset))
        }
    }

    /// The slice index at a point, given the donut's centre and radii, or nil off the ring.
    static func sliceIndex(at point: CGPoint, center: CGPoint, outer: CGFloat, inner: CGFloat, spans: [(start: Double, end: Double)]) -> Int? {
        let dx = point.x - center.x, dy = point.y - center.y
        let distance = (dx * dx + dy * dy).squareRoot()
        guard distance >= inner, distance <= outer else { return nil }
        var turn = atan2(dx, -dy) / (2 * .pi)
        if turn < 0 { turn += 1 }
        return spans.firstIndex { turn >= $0.start && turn <= $0.end }
    }

    /// A share as a whole percentage of the total.
    static func percent(_ value: Int, of total: Int) -> Int {
        guard total > 0 else { return 0 }
        return Int((Double(value) / Double(total) * 100).rounded())
    }

    /// Full opacity with no highlight or on the highlighted item, the chart's dimmed opacity
    /// on every other slice and legend row.
    static func opacity(id: String, highlighted: String?) -> Double {
        guard let highlighted, highlighted != id else { return 1 }
        return TranscriberChartMetrics.dimmedOpacity
    }
}

/// The widest the legend draws, so a figure never stands far from its name in a wide card.
private enum TranscriberDonutLegendMetrics {
    static var maxWidth: CGFloat { rem(300) }
}

// MARK: - 3. ENVIRONMENT
private struct TranscriberDonutLegendRowHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

extension EnvironmentValues {
    /// The height of one legend row, in points as drawn, where the legend stands beside a ranked
    /// list and its rows have to end with that list's rows. Nil keeps the chart's own pitch.
    var transcriberDonutLegendRowHeight: CGFloat? {
        get { self[TranscriberDonutLegendRowHeightKey.self] }
        set { self[TranscriberDonutLegendRowHeightKey.self] = newValue }
    }
}

// MARK: - 4. DONUT CHART
/// A donut with its legend, after bklit's pie chart. The slices sweep in clockwise on first
/// show inside a fine tick ring. Hovering a slice or its legend row grows that slice, dims the
/// other slices and legend rows, and names the slice in the centre. Reduce Motion shows the
/// slices at once and skips the growth.
struct TranscriberDonutChart<Footer: View>: View {
    let slices: [TranscriberDonutSlice]
    /// The centre caption at rest, such as "Meetings".
    let caption: String
    var narrow: Bool
    /// The legend under the donut, for a card too tight to hold them side by side.
    var stacked: Bool
    /// A slice shown as hovered without a pointer, for a reference render of the highlight.
    var restingHighlight: String?
    /// An action that belongs to the chart. Beside the legend it stands under the ring and ends on
    /// the line of the legend's last row, so it adds no row to a card. Stacked, it follows the legend.
    let footer: Footer?

    init(slices: [TranscriberDonutSlice], caption: String, narrow: Bool = false, stacked: Bool = false,
         restingHighlight: String? = nil, footer: Footer?) {
        self.slices = slices
        self.caption = caption
        self.narrow = narrow
        self.stacked = stacked
        self.restingHighlight = restingHighlight
        self.footer = footer
    }

    @State private var hovered: String?
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.transcriberDonutLegendRowHeight) private var rowHeight

    private var highlighted: String? { hovered ?? restingHighlight }
    private var total: Int { slices.reduce(0) { $0 + $1.value } }
    private var size: CGFloat { narrow ? TranscriberChartMetrics.donutSizeNarrow : TranscriberChartMetrics.donutSize }
    /// A footer under the ring makes its column the taller one, and a legend at its own pitch then
    /// spreads its rows to end with it. A paired legend keeps the pitch of its list.
    private var stretchesRows: Bool { !stacked && footer != nil && rowHeight == nil }

    var body: some View {
        let layout = stacked
            ? AnyLayout(VStackLayout(spacing: TranscriberTheme.spacing16))
            // Rows that pair with a list start where it starts, however few they are.
            : AnyLayout(HStackLayout(alignment: rowHeight == nil && footer == nil ? .center : .top,
                                     spacing: TranscriberTheme.spacing24))
        return layout {
            VStack(alignment: .leading, spacing: 0) {
                donut
                if !stacked, let footer {
                    Spacer(minLength: 0)
                    footer
                }
            }
            legend
            if stacked, let footer {
                footer.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        // With a footer, the ring's column and the legend take the height of the taller one.
        .fixedSize(horizontal: false, vertical: !stacked && footer != nil)
        .onAppear {
            guard !revealed else { return }
            if reduceMotion { revealed = true; return }
            withAnimation(TranscriberChartMotion.curve(duration: TranscriberChartMotion.pieTick)) { revealed = true }
        }
    }

    // MARK: - 4a. Donut
    private var donut: some View {
        let spans = TranscriberDonutLogic.spans(slices.map(\.value))
        let thickness = TranscriberChartMetrics.donutThickness
        let ringInset = TranscriberChartMetrics.donutHoverGrowth + TranscriberTheme.spacing4
        return ZStack {
            Circle()
                .stroke(TranscriberTheme.chartGrid, style: StrokeStyle(lineWidth: TranscriberChartMetrics.donutHoverGrowth,
                                                                       dash: [TranscriberTheme.hairline, TranscriberChartMetrics.gridDashOn]))
                .accessibilityHidden(true)
            ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                let span = spans[index]
                let isHighlighted = highlighted == slice.id
                Circle()
                    .trim(from: span.start * (revealed ? 1 : 0), to: span.end * (revealed ? 1 : 0))
                    .stroke(slice.color, style: StrokeStyle(lineWidth: thickness + (isHighlighted && !reduceMotion ? TranscriberChartMetrics.donutHoverGrowth : 0),
                                                            lineCap: .butt))
                    .rotationEffect(.degrees(-90))
                    .padding(ringInset + thickness / 2)
                    .opacity(TranscriberDonutLogic.opacity(id: slice.id, highlighted: highlighted))
                    .animation(TranscriberChartMotion.crosshairAnimation(reduceMotion: reduceMotion), value: highlighted)
            }
            centre
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                let center = CGPoint(x: size / 2, y: size / 2)
                let outer = size / 2 - ringInset + TranscriberChartMetrics.donutHoverGrowth
                let index = TranscriberDonutLogic.sliceIndex(at: location, center: center, outer: outer,
                                                             inner: outer - thickness - TranscriberChartMetrics.donutHoverGrowth * 2, spans: spans)
                hovered = index.map { slices[$0].id }
            case .ended:
                hovered = nil
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
        .accessibilityValue(slices.map { "\($0.label) \($0.value)" }.joined(separator: ", "))
    }

    private var centre: some View {
        let slice = slices.first { $0.id == highlighted }
        return VStack(spacing: TranscriberTheme.spacing2) {
            Text((slice?.value ?? total).formatted())
                .font(TranscriberTheme.title1())
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text(slice?.label ?? caption)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: size - (TranscriberChartMetrics.donutThickness + TranscriberChartMetrics.donutHoverGrowth) * 2 - TranscriberTheme.spacing16)
        .animation(TranscriberChartMotion.morphAnimation(reduceMotion: reduceMotion), value: highlighted)
    }

    // MARK: - 4b. Legend
    private var legend: some View {
        VStack(alignment: .leading, spacing: rowHeight == nil ? TranscriberTheme.spacing4 : 0) {
            ForEach(slices) { slice in
                HStack(spacing: TranscriberTheme.spacing8) {
                    Circle()
                        .fill(slice.color)
                        .frame(width: TranscriberChartMetrics.legendDotSize, height: TranscriberChartMetrics.legendDotSize)
                    Text(slice.label)
                        .font(TranscriberTheme.calloutMedium())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    Text(slice.value.formatted())
                        .font(TranscriberTheme.calloutMedium())
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text("\(TranscriberDonutLogic.percent(slice.value, of: total))%")
                        .font(TranscriberTheme.metadata())
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .frame(width: TranscriberTheme.spacing32, alignment: .trailing)
                }
                .frame(minHeight: rowHeight ?? TranscriberTheme.controlHeight,
                       maxHeight: stretchesRows ? .infinity : nil)
                .contentShape(Rectangle())
                .opacity(TranscriberDonutLogic.opacity(id: slice.id, highlighted: highlighted))
                .animation(TranscriberChartMotion.crosshairAnimation(reduceMotion: reduceMotion), value: highlighted)
                .onHover { inside in
                    if inside { hovered = slice.id } else if hovered == slice.id { hovered = nil }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(slice.label), \(slice.value), \(TranscriberDonutLogic.percent(slice.value, of: total)) percent")
            }
        }
        .frame(maxWidth: TranscriberDonutLegendMetrics.maxWidth, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension TranscriberDonutChart where Footer == EmptyView {
    init(slices: [TranscriberDonutSlice], caption: String, narrow: Bool = false, stacked: Bool = false,
         restingHighlight: String? = nil) {
        self.init(slices: slices, caption: caption, narrow: narrow, stacked: stacked,
                  restingHighlight: restingHighlight, footer: nil)
    }
}
