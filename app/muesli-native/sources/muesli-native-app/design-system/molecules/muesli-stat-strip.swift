// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Stat Strip
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
import SwiftUI

// MARK: - 1. STAT ITEM
/// One figure of a stat strip: a leading glyph with a label, the large value and its caption.
struct MuesliStatStripItem: Identifiable, Equatable {
    let id: String
    let symbol: AIIconName
    let label: String
    let value: String
    let caption: String

    init(id: String, symbol: AIIconName, label: String, value: String, caption: String) {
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
enum MuesliStatStripMetrics {
    static var radius: CGFloat { MuesliTheme.cornerMedium }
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
    static var cardPadding: CGFloat { MuesliTheme.spacing20 }
    static var dividerWidth: CGFloat { rem(1) }
    static let valueTracking: CGFloat = -0.8
}

// MARK: - 3. STAT STRIP
/// The period or lifetime totals of a page: one card of equal cells in the cells layout, or one
/// inline row that names the span and lists its figures. Tier 1, a single component. Follows
/// Untitled UI's metric cards for the label, large value and caption rhythm and its inline
/// summary row.
struct MuesliStatStrip: View {
    enum Size: Equatable {
        case regular, compact
    }

    enum Layout: Equatable {
        case cells, inline
    }

    let items: [MuesliStatStripItem]
    var size: Size = .regular
    var layout: Layout = .cells
    /// The span name of the inline layout, such as All time, with its optional leading glyph.
    var title: String? = nil
    var titleSymbol: AIIconName? = nil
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
                                .fill(MuesliTheme.listBorder)
                                .frame(width: MuesliStatStripMetrics.dividerWidth)
                                .accessibilityHidden(true)
                        }
                    }
            }
        }
        .frame(height: size == .compact ? MuesliStatStripMetrics.compactCellsHeight : MuesliStatStripMetrics.cellsHeight)
        .background(card)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func cell(_ item: MuesliStatStripItem) -> some View {
        let compact = size == .compact
        return VStack(alignment: .leading, spacing: compact ? MuesliStatStripMetrics.compactGap : MuesliStatStripMetrics.regularGap) {
            HStack(spacing: MuesliStatStripMetrics.inlineItemGap) {
                if !compact {
                    MuesliIcon(item.symbol, size: MuesliTheme.glyphSmall)
                        .foregroundStyle(MuesliTheme.textSecondary)
                }
                Text(item.label)
                    .font(MuesliTheme.font(size: compact ? MuesliStatStripMetrics.compactLabelSize : MuesliStatStripMetrics.regularLabelSize,
                                          weight: .medium))
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            Text(item.value)
                .font(MuesliTheme.font(size: compact ? MuesliStatStripMetrics.compactValueSize : MuesliStatStripMetrics.regularValueSize,
                                      weight: .semibold))
                .tracking(MuesliStatStripMetrics.valueTracking)
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(item.caption)
                .font(MuesliTheme.font(size: compact ? MuesliStatStripMetrics.compactCaptionSize : MuesliStatStripMetrics.regularCaptionSize,
                                      weight: .medium))
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
        }
        .padding(.leading, compact ? MuesliStatStripMetrics.compactLeading : MuesliStatStripMetrics.regularLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.label), \(item.value), \(item.caption)")
    }

    // MARK: - 3b. INLINE
    private var inlineBody: some View {
        ViewThatFits(in: .horizontal) {
            inlineRow
            VStack(alignment: .leading, spacing: MuesliStatStripMetrics.regularGap) {
                titleBlock
                HStack(alignment: .firstTextBaseline, spacing: MuesliStatStripMetrics.inlineGap) {
                    ForEach(items) { item in
                        inlineItem(item)
                    }
                }
            }
        }
        .padding(MuesliStatStripMetrics.cardPadding)
        .background(card)
        .accessibilityElement(children: .combine)
    }

    private var inlineRow: some View {
        HStack(spacing: MuesliStatStripMetrics.inlineGap) {
            titleBlock
            ForEach(items) { item in
                inlineItem(item)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var titleBlock: some View {
        HStack(spacing: MuesliStatStripMetrics.inlineItemGap) {
            if let titleSymbol {
                MuesliIcon(titleSymbol, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            if let title {
                Text(title)
                    .font(MuesliTheme.font(size: MuesliStatStripMetrics.inlineTitleSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
            }
        }
        .fixedSize()
    }

    private func inlineItem(_ item: MuesliStatStripItem) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliStatStripMetrics.inlineItemGap) {
            Text(item.value)
                .font(MuesliTheme.font(size: MuesliStatStripMetrics.inlineValueSize, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(MuesliTheme.textPrimary)
            Text(item.caption.isEmpty ? item.label : item.caption)
                .font(MuesliTheme.font(size: MuesliStatStripMetrics.inlineLabelSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.label), \(item.value) \(item.caption)")
    }

    private var card: some View {
        RoundedRectangle(cornerRadius: MuesliStatStripMetrics.radius)
            .fill(MuesliTheme.backgroundRaised)
            .overlay {
                RoundedRectangle(cornerRadius: MuesliStatStripMetrics.radius)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                    .allowsHitTesting(false)
            }
    }
}
