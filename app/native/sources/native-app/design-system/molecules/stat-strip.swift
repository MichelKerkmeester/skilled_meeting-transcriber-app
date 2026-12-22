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

    init(id: String, symbol: TranscriberPhosphorName, label: String, value: String, caption: String) {
        self.id = id
        self.symbol = symbol
        self.label = label
        self.value = value
        self.caption = caption
    }
}

// MARK: - 2. STAT STRIP METRICS
/// The geometry of the stat strip at actual size: one raised card whose cells share the width
/// above a hairline divider, or one inline row that names the span and lists its figures.
enum TranscriberStatStripMetrics {
    static var radius: CGFloat { TranscriberTheme.cornerMedium }
    static var cellsHeight: CGFloat { rem(136) }
    static var compactCellsHeight: CGFloat { rem(112) }
    static var regularGap: CGFloat { rem(8) }
    static var compactGap: CGFloat { rem(6) }
    static var regularLeading: CGFloat { rem(24) }
    static var compactLeading: CGFloat { rem(12) }
    static var regularLabelSize: CGFloat { rem(13) }
    static var compactLabelSize: CGFloat { rem(12) }
    static var regularValueSize: CGFloat { rem(32) }
    static var compactValueSize: CGFloat { rem(24) }
    static var regularCaptionSize: CGFloat { rem(12) }
    static var compactCaptionSize: CGFloat { rem(11) }
    static var inlineValueSize: CGFloat { rem(15) }
    static var inlineLabelSize: CGFloat { rem(12) }
    static var inlineTitleSize: CGFloat { rem(15) }
    static var inlineGap: CGFloat { rem(16) }
    static var inlineItemGap: CGFloat { rem(8) }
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

    var body: some View {
        switch layout {
        case .cells: cellsBody
        case .inline: inlineBody
        }
    }

    // MARK: - 3a. CELLS
    private var cellsBody: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                cell(item)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .leading) {
                        if index > 0 {
                            Rectangle()
                                .fill(TranscriberTheme.listBorder)
                                .frame(width: TranscriberStatStripMetrics.dividerWidth)
                                .accessibilityHidden(true)
                        }
                    }
            }
        }
        .frame(height: size == .compact ? TranscriberStatStripMetrics.compactCellsHeight : TranscriberStatStripMetrics.cellsHeight)
        .background(card)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func cell(_ item: TranscriberStatStripItem) -> some View {
        let compact = size == .compact
        return VStack(alignment: .leading, spacing: compact ? TranscriberStatStripMetrics.compactGap : TranscriberStatStripMetrics.regularGap) {
            HStack(spacing: TranscriberStatStripMetrics.inlineItemGap) {
                if !compact {
                    TranscriberIcon(item.symbol, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                Text(item.label)
                    .font(TranscriberTheme.font(size: compact ? TranscriberStatStripMetrics.compactLabelSize : TranscriberStatStripMetrics.regularLabelSize,
                                          weight: .medium))
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            Text(item.value)
                .font(TranscriberTheme.font(size: compact ? TranscriberStatStripMetrics.compactValueSize : TranscriberStatStripMetrics.regularValueSize,
                                      weight: .semibold))
                .tracking(TranscriberStatStripMetrics.valueTracking)
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(item.caption)
                .font(TranscriberTheme.font(size: compact ? TranscriberStatStripMetrics.compactCaptionSize : TranscriberStatStripMetrics.regularCaptionSize,
                                      weight: .medium))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .lineLimit(1)
        }
        .padding(.leading, compact ? TranscriberStatStripMetrics.compactLeading : TranscriberStatStripMetrics.regularLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.label), \(item.value), \(item.caption)")
    }

    // MARK: - 3b. INLINE
    private var inlineBody: some View {
        ViewThatFits(in: .horizontal) {
            inlineRow
            VStack(alignment: .leading, spacing: TranscriberStatStripMetrics.regularGap) {
                titleBlock
                HStack(alignment: .firstTextBaseline, spacing: TranscriberStatStripMetrics.inlineGap) {
                    ForEach(items) { item in
                        inlineItem(item)
                    }
                }
            }
        }
        .padding(TranscriberStatStripMetrics.cardPadding)
        .background(card)
        .accessibilityElement(children: .combine)
    }

    private var inlineRow: some View {
        HStack(spacing: TranscriberStatStripMetrics.inlineGap) {
            titleBlock
            ForEach(items) { item in
                inlineItem(item)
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
                    .font(TranscriberTheme.font(size: TranscriberStatStripMetrics.inlineTitleSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
        }
        .fixedSize()
    }

    private func inlineItem(_ item: TranscriberStatStripItem) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberStatStripMetrics.inlineItemGap) {
            Text(item.value)
                .font(TranscriberTheme.font(size: TranscriberStatStripMetrics.inlineValueSize, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text(item.caption.isEmpty ? item.label : item.caption)
                .font(TranscriberTheme.font(size: TranscriberStatStripMetrics.inlineLabelSize, weight: .medium))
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
