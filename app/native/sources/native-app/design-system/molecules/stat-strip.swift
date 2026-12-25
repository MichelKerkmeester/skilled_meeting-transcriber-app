// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Stat Strip
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. STAT ITEM
/// One figure of a stat strip: a leading glyph with a label, the large value and its caption.
struct TranscriberStatStripItem: Identifiable, Equatable {
    let id: String
    let symbol: TranscriberPhosphorName
    let label: String
    let value: String
    let caption: String
    /// The optional daily trend drawn as a sparkline beside the figure, and its chart colour.
    let trend: [TranscriberSparklinePoint]
    let trendColor: Color

    init(id: String, symbol: TranscriberPhosphorName, label: String, value: String, caption: String,
         trend: [TranscriberSparklinePoint] = [], trendColor: Color = TranscriberTheme.chartSeries) {
        self.id = id
        self.symbol = symbol
        self.label = label
        self.value = value
        self.caption = caption
        self.trend = trend
        self.trendColor = trendColor
    }

    /// A sparkline needs two samples to draw a line.
    var showsTrend: Bool { trend.count > 1 }
}

/// The columns the strip chose for its cells, for a caller that draws shapes over a hidden strip.
struct TranscriberStatStripColumnsKey: PreferenceKey {
    static let defaultValue = 1
    static func reduce(value: inout Int, nextValue: () -> Int) {
        value = max(value, nextValue())
    }
}

// MARK: - 2. STAT STRIP METRICS
/// The geometry of the stat strip at actual size: one raised card whose cells share the width
/// above a hairline divider, or one card that names the span above its figures.
enum TranscriberStatStripMetrics {
    static var radius: CGFloat { TranscriberTheme.cornerLarge }
    /// Label, figure and caption between two card insets.
    static var cellsHeight: CGFloat { rem(116) }
    static var compactCellsHeight: CGFloat { cellsHeight }
    static var regularGap: CGFloat { TranscriberTheme.spacing8 }
    static var compactGap: CGFloat { TranscriberTheme.spacing6 }
    static var inlineItemGap: CGFloat { TranscriberTheme.spacing8 }
    /// The one card inset, on every side of a cell and of the inline card.
    static var cardPadding: CGFloat { TranscriberTheme.spacing20 }
    static var dividerWidth: CGFloat { rem(1) }
    static let valueTracking: CGFloat = -0.8
}

// MARK: - 3. STAT STRIP
/// The period or lifetime totals of a page: one card of equal cells in the cells layout, or one
/// inline row that names the span and lists its figures. Tier 1, a single component. Follows
/// Untitled UI's metric cards for the label, large value and caption rhythm and its inline
/// summary row.
struct TranscriberStatStrip: View {
    enum Size: Equatable {
        case regular, compact
    }

    enum Layout: Equatable {
        case cells, inline
    }

    let items: [TranscriberStatStripItem]
    var size: Size = .regular
    var layout: Layout = .cells
    /// The span name of the inline layout, such as All time, with its optional leading glyph.
    var title: String? = nil
    var titleSymbol: TranscriberPhosphorName? = nil
    var accessibilityLabel: String = "Totals"
    /// The trend sample a reference render shows as hovered: the item and its sample index.
    var restingTrend: (id: String, index: Int)? = nil

    var body: some View {
        switch layout {
        case .cells: cellsBody
        case .inline: inlineBody
        }
    }

    /// A strip shows its icons in every cell or in none. They stand only where the whole strip
    /// draws no sparkline, so a cell without a trend of its own gets no icon beside lines.
    static func showsIcons(sparklineWidth: CGFloat?) -> Bool {
        sparklineWidth == nil
    }

    // MARK: - 3a. CELLS
    /// Every cell takes one trend width, the widest the narrowest cell has room for, so the lines
    /// match across the strip. Where no line fits beside a whole figure, the label takes a line of
    /// its own and the narrow trend stands beside the value alone. A strip too narrow even for that
    /// drops the lines together before a label truncates, then takes fewer columns, down to one.
    private var cellsBody: some View {
        let columns = isGrid ? 2 : max(1, items.count)
        let hasTrend = items.contains(where: \.showsTrend)
        return ViewThatFits(in: .horizontal) {
            if hasTrend {
                cells(columns: columns, sparklineWidth: TranscriberChartMetrics.sparklineWidth)
                cells(columns: columns, sparklineWidth: TranscriberChartMetrics.sparklineWidthNarrow)
                cells(columns: columns, sparklineWidth: TranscriberChartMetrics.sparklineWidthNarrow, labelSpans: true)
            }
            cells(columns: columns, sparklineWidth: nil)
            if columns > 2 {
                cells(columns: 2, sparklineWidth: nil)
            }
            if hasTrend {
                cells(columns: 1, sparklineWidth: TranscriberChartMetrics.sparklineWidthNarrow)
            }
            cells(columns: 1, sparklineWidth: nil)
        }
        .frame(maxWidth: .infinity)
        .background(card)
        .coordinateSpace(.named(TranscriberChartTooltip.bounds))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    /// The compact layout with trends takes two rows of two cells, so each sparkline keeps room
    /// beside its figure in a narrow window.
    private var isGrid: Bool {
        size == .compact && items.count == 4 && items.contains(where: \.showsTrend)
    }

    @ViewBuilder
    private func cells(columns: Int, sparklineWidth: CGFloat?, labelSpans: Bool = false) -> some View {
        let isStacked = columns < items.count
        let layout = EqualCells(columns: columns, columnSpacing: 0, rowSpacing: TranscriberTheme.spacing16) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                cell(item, sparklineWidth: sparklineWidth, labelSpans: labelSpans)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .overlay(alignment: .leading) {
                        if !index.isMultiple(of: columns) {
                            Rectangle()
                                .fill(TranscriberTheme.listBorder)
                                .frame(width: TranscriberStatStripMetrics.dividerWidth)
                                // A grid's row gap already parts its rules.
                                .padding(.vertical, isStacked ? 0 : TranscriberStatStripMetrics.cardPadding)
                                .accessibilityHidden(true)
                        }
                    }
            }
        }
        Group {
            if isStacked {
                layout.padding(.vertical, TranscriberStatStripMetrics.cardPadding)
            } else {
                layout.frame(height: size == .compact ? TranscriberStatStripMetrics.compactCellsHeight : TranscriberStatStripMetrics.cellsHeight)
            }
        }
        .preference(key: TranscriberStatStripColumnsKey.self, value: columns)
    }

    @ViewBuilder
    private func cell(_ item: TranscriberStatStripItem, sparklineWidth: CGFloat?, labelSpans: Bool) -> some View {
        if let sparklineWidth, labelSpans {
            spanningFigure(item, sparklineWidth: sparklineWidth)
                .padding(.trailing, TranscriberStatStripMetrics.cardPadding)
        } else if let sparklineWidth, item.showsTrend {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                figure(item, showsIcon: false)
                Spacer(minLength: 0)
                sparkline(item, width: sparklineWidth)
            }
            .padding(.trailing, TranscriberStatStripMetrics.cardPadding)
        } else {
            figure(item, showsIcon: Self.showsIcons(sparklineWidth: sparklineWidth))
                .padding(.trailing, TranscriberStatStripMetrics.cardPadding)
        }
    }

    private func sparkline(_ item: TranscriberStatStripItem, width: CGFloat) -> some View {
        TranscriberSparkline(points: item.trend, color: item.trendColor, accessibilityLabel: "\(item.label) trend",
                             restingIndex: restingTrend?.id == item.id ? restingTrend?.index : nil, width: width,
                             // Above, it would cover the label of its own cell.
                             tooltipSide: .below)
    }

    private var figureGap: CGFloat {
        size == .compact ? TranscriberStatStripMetrics.compactGap : TranscriberStatStripMetrics.regularGap
    }

    private func figure(_ item: TranscriberStatStripItem, showsIcon: Bool) -> some View {
        VStack(alignment: .leading, spacing: figureGap) {
            HStack(spacing: TranscriberStatStripMetrics.inlineItemGap) {
                if size == .regular && showsIcon {
                    TranscriberIcon(item.symbol, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                label(item)
            }
            value(item)
                // A grid keeps one row height whether its lines fit or not, so the page stays put
                // when longer figures replace the loading ones.
                .frame(minHeight: isGrid ? TranscriberChartMetrics.sparklineHeight : nil)
            caption(item)
        }
        .padding(.leading, TranscriberStatStripMetrics.cardPadding)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenFigure(item))
    }

    /// The label over the whole cell and the trend beside the value only. Every cell holds the
    /// height of a trend there, so the captions of a strip stay level. The label speaks for the
    /// figure, which leaves the trend an element of its own.
    private func spanningFigure(_ item: TranscriberStatStripItem, sparklineWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: figureGap) {
            label(item)
                .accessibilityLabel(spokenFigure(item))
            HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                value(item)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                if item.showsTrend {
                    sparkline(item, width: sparklineWidth)
                }
            }
            .frame(minHeight: TranscriberChartMetrics.sparklineHeight)
            // The caption follows this row, and the trend's tooltip has to draw over it.
            .zIndex(1)
            caption(item)
                .accessibilityHidden(true)
        }
        .padding(.leading, TranscriberStatStripMetrics.cardPadding)
    }

    private func spokenFigure(_ item: TranscriberStatStripItem) -> String {
        "\(item.label), \(item.value), \(item.caption)"
    }

    private func label(_ item: TranscriberStatStripItem) -> some View {
        Text(item.label)
            .font(TranscriberTheme.calloutMedium())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
    }

    private func value(_ item: TranscriberStatStripItem) -> some View {
        Text(item.value)
            .font(TranscriberTheme.title1())
            .tracking(TranscriberStatStripMetrics.valueTracking)
            .monospacedDigit()
            .contentTransition(.numericText())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func caption(_ item: TranscriberStatStripItem) -> some View {
        Text(item.caption)
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .lineLimit(1)
    }

    // MARK: - 3b. INLINE
    /// The span's name on its own line, then the figures in the columns of the cells layout above,
    /// so both strips share their text lines. A compact strip takes two columns, and puts each
    /// figure over its words before it gives up the second column the strip above still holds.
    private var inlineBody: some View {
        VStack(alignment: .leading, spacing: TranscriberStatStripMetrics.regularGap) {
            titleBlock
                .padding(.leading, TranscriberStatStripMetrics.cardPadding)
            ViewThatFits(in: .horizontal) {
                if size == .regular { inlineCells(columns: max(1, items.count)) }
                inlineCells(columns: 2)
                inlineCells(columns: 2, isStacked: true)
                inlineCells(columns: 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, TranscriberStatStripMetrics.cardPadding)
        .background(card)
        .accessibilityElement(children: .combine)
    }

    private func inlineCells(columns: Int, isStacked: Bool = false) -> some View {
        EqualCells(columns: columns, columnSpacing: 0, rowSpacing: TranscriberStatStripMetrics.regularGap) {
            ForEach(items) { item in
                inlineItem(item, isStacked: isStacked)
                    .padding(.horizontal, TranscriberStatStripMetrics.cardPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var titleBlock: some View {
        HStack(spacing: TranscriberStatStripMetrics.inlineItemGap) {
            if let titleSymbol {
                TranscriberIcon(titleSymbol, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            if let title {
                Text(title)
                    .font(TranscriberTheme.paneTitle())
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
        }
        .fixedSize()
    }

    private func inlineItem(_ item: TranscriberStatStripItem, isStacked: Bool) -> some View {
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: TranscriberStatStripMetrics.inlineItemGap))
        return layout {
            Text(item.value)
                .font(TranscriberTheme.bodyMedium())
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .fixedSize()
            Text(item.caption.isEmpty ? item.label : item.caption)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.label), \(item.value) \(item.caption)")
    }

    private var card: some View {
        RoundedRectangle(cornerRadius: TranscriberStatStripMetrics.radius)
            .fill(TranscriberTheme.backgroundRaised)
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberStatStripMetrics.radius)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - 4. EQUAL CELLS
/// Rows of equally wide cells whose ideal width is the widest cell times the columns, so a fit
/// test sees the room the tightest cell needs rather than the sum of uneven ones.
struct EqualCells: Layout {
    let columns: Int
    let columnSpacing: CGFloat
    let rowSpacing: CGFloat

    private func cellWidth(_ width: CGFloat) -> CGFloat {
        max(0, (width - columnSpacing * CGFloat(columns - 1)) / CGFloat(columns))
    }

    private func rowHeights(width: CGFloat, subviews: Subviews) -> [CGFloat] {
        stride(from: 0, to: subviews.count, by: columns).map { start in
            subviews[start..<min(start + columns, subviews.count)]
                .map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }.max() ?? 0
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideal = (subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0) * CGFloat(columns) + columnSpacing * CGFloat(columns - 1)
        let width = proposal.width.map { $0.isFinite ? $0 : ideal } ?? ideal
        let rows = rowHeights(width: cellWidth(width), subviews: subviews)
        let height = rows.reduce(0, +) + rowSpacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: width, height: rows.count == 1 ? max(height, proposal.height ?? 0) : height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let width = cellWidth(bounds.width)
        var rows = rowHeights(width: width, subviews: subviews)
        if rows.count == 1 { rows[0] = bounds.height }
        var y = bounds.minY
        for (row, height) in rows.enumerated() {
            for column in 0..<columns where row * columns + column < subviews.count {
                subviews[row * columns + column].place(at: CGPoint(x: bounds.minX + CGFloat(column) * (width + columnSpacing), y: y),
                                                       proposal: ProposedViewSize(width: width, height: height))
            }
            y += height + rowSpacing
        }
    }
}
