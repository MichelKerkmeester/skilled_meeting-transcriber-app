// ───────────────────────────────────────────────────────────────
// MODULE: AI Response
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The space above a heading of each level. A parent heading takes more room than a child, so
/// hierarchy is carried by space before shrinking another heading's type. Levels past six read as six.
/// The values are design sizes in points, scaled through the host theme's metric so spacing follows
/// the same zoom as the surrounding padding.
public enum AIMarkdownHeadingSpacing {
    public static func topPadding(level: Int, metric: (CGFloat) -> CGFloat = { $0 }) -> CGFloat {
        let clamped = min(max(level, 1), 6)
        let designSize: CGFloat
        switch clamped {
        case 1: designSize = 16
        case 2: designSize = 14
        case 3: designSize = 12
        case 4: designSize = 10
        case 5: designSize = 8
        default: designSize = 6
        }
        return metric(designSize)
    }
}

/// Native Markdown responses with headings, nested and task lists, quotes that hold any block,
/// rules, code, and GFM-style tables with aligned columns.
public struct AIResponse: View {
    private let markdown: String
    private let inlineContent: ((String) -> AttributedString)?
    @Environment(\.aiElementsTheme) private var theme

    /// Supply inlineContent to enforce host-specific link policies or render citations.
    /// Link activation follows SwiftUI's openURL environment. This view loads no remote media.
    public init(_ markdown: String, inlineContent: ((String) -> AttributedString)? = nil) {
        self.markdown = markdown
        self.inlineContent = inlineContent
    }

    private func attributed(_ text: String) -> AttributedString {
        if let inlineContent { return inlineContent(text) }
        var result = (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(text)
        for run in Array(result.runs) {
            if run.link != nil {
                result[run.range].underlineStyle = .single
                result[run.range].foregroundColor = theme.accent
            }
            if run.inlinePresentationIntent?.contains(.code) == true {
                result[run.range].font = theme.codeFont(14)
            }
        }
        return result
    }

    public var body: some View {
        let document = AIMarkdownLayout.cachedDocument(markdown)
        let blocks = document.blocks
        // The blank lines inside a loose item are left out, so an item's second paragraph sits as
        // close to its item as two items sit.
        VStack(alignment: .leading, spacing: Self.blockSpacing) {
            ForEach(document.lists.drawnIndices(count: blocks.count), id: \.self) { index in
                let located = blocks[index]
                blockView(located, widestNumber: document.lists.numberColumns[index])
                    // A loose item that the next item follows straight after keeps a blank line's
                    // room below it, so it ends before the next item starts.
                    .padding(.bottom, document.lists.heldEnds.contains(index) ? Self.blankHeight + Self.blockSpacing : 0)
                    .modifier(AIMarkdownQuoteBars(
                        depth: located.quoteDepth,
                        nextDepth: blocks.indices.contains(index + 1) ? blocks[index + 1].quoteDepth : 0,
                        barWidth: 3, inset: 13, gap: Self.blockSpacing, color: theme.border))
                    // A block an item holds, such as its second paragraph or its code, starts at
                    // the item's text column, so the item reads as one piece.
                    .modifier(HeldIndent(located: located, widestNumber: document.lists.numberColumns[index]))
            }
        }.lineSpacing(4).textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static let blockSpacing: CGFloat = 6
    private static let blankHeight: CGFloat = 4
    private static let listIndentStep: CGFloat = 16
    private static let markerColumnWidth: CGFloat = 14
    private static let markerSpacing: CGFloat = 8

    /// Where the text of a list item at `depth` starts.
    private static func listTextColumn(depth: Int) -> CGFloat {
        CGFloat(min(depth, AIMarkdownLayout.maxIndentDepth)) * listIndentStep + markerColumnWidth + markerSpacing
    }

    /// Where a block an item holds starts: at the text column of a bulleted item, or past a
    /// hidden number column as wide as its numbered item's list draws.
    private struct HeldIndent: ViewModifier {
        let located: AIMarkdownLocatedBlock
        let widestNumber: String?

        func body(content: Content) -> some View {
            if let depth = located.listDepth, let widestNumber {
                content.modifier(AIMarkdownNumberIndent(
                    widest: widestNumber, font: nil, leading: CGFloat(min(depth, AIMarkdownLayout.maxIndentDepth)) * AIResponse.listIndentStep,
                    minWidth: AIResponse.markerColumnWidth, spacing: AIResponse.markerSpacing))
            } else {
                content.padding(.leading, located.listDepth.map(AIResponse.listTextColumn) ?? 0)
            }
        }
    }

    @ViewBuilder private func blockView(_ located: AIMarkdownLocatedBlock, widestNumber: String?) -> some View {
        switch located.block {
        case .blank:
            Color.clear.frame(height: Self.blankHeight)
        case .heading(let level, let text):
            Text(attributed(text))
                .font(theme.headingFont(level))
                // The lower levels read as quieter labels where the theme says, as in the host's notes.
                .foregroundStyle(theme.headingIsSecondary(level) ? HierarchicalShapeStyle.secondary : HierarchicalShapeStyle.primary)
                .padding(.top, AIMarkdownHeadingSpacing.topPadding(level: level, metric: theme.metric))
        case .paragraph(let text):
            Text(attributed(text)).frame(maxWidth: .infinity, alignment: .leading)
        case .listItem(let item):
            HStack(alignment: .firstTextBaseline, spacing: Self.markerSpacing) {
                listMarker(item.marker, depth: item.depth, widestNumber: widestNumber)
                Text(attributed(item.text))
                    // An item inside a quote takes the quote's ink, so one quote reads in one ink.
                    .foregroundStyle(located.quoteDepth > 0 ? HierarchicalShapeStyle.secondary : HierarchicalShapeStyle.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.padding(.leading, CGFloat(min(item.depth, AIMarkdownLayout.maxIndentDepth)) * Self.listIndentStep)
        case .quote(let text):
            Text(attributed(text)).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
        case .rule:
            Rectangle().fill(theme.border).frame(height: 1).frame(maxWidth: .infinity).padding(.vertical, 4)
        case .code(_, let code):
            AIMarkdownBox(surface: theme.surface, edge: theme.border, edgeWidth: 0.5, cornerRadius: theme.metric(8),
                          fadeWidth: theme.metric(24), fillsWidth: true) {
                Text(verbatim: code).font(theme.codeFont(14)).fixedSize().padding(theme.metric(12))
            }
        case .table(let table):
            tableView(table)
        }
    }

    @ViewBuilder private func listMarker(_ marker: AIMarkdownListItem.Marker, depth: Int, widestNumber: String?) -> some View {
        switch marker {
        case .bullet:
            // The hidden dot gives the mark the text's baseline and line box, so the shape sits
            // where a typed bullet would, and it alternates with depth as the notes' bullets do.
            Text(verbatim: "•").hidden()
                .overlay { AIMarkdownBulletMark(depth: depth, style: HierarchicalShapeStyle.secondary,
                                                dotSize: theme.metric(5), ringSize: theme.metric(6)) }
                .frame(minWidth: Self.markerColumnWidth, alignment: .trailing)
                .accessibilityHidden(true)
        case .ordered(let number):
            AIMarkdownNumberMark(number, widest: widestNumber, minWidth: Self.markerColumnWidth).foregroundStyle(.secondary)
        case .task(let checked):
            taskMark(checked: checked)
        }
    }

    /// A read-only task mark: a small check or open ring rather than an editable checkbox, with
    /// its state exposed as text to VoiceOver and no place in the tab order.
    @ViewBuilder
    private func taskMark(checked: Bool) -> some View {
        Group {
            if checked {
                Image(systemName: "checkmark")
                    .font(.caption.weight(.semibold))
            } else {
                Circle()
                    .strokeBorder(theme.muted, lineWidth: 1)
                    .frame(width: 8, height: 8)
            }
        }
        .foregroundStyle(theme.muted)
        .frame(minWidth: Self.markerColumnWidth, alignment: .trailing)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(checked ? "Done" : "Not done")
        .accessibilityAddTraits(.isStaticText)
    }

    /// The table on the theme surface: a semibold header row, a border line between rows and each
    /// column aligned as its delimiter row says. A long cell wraps at 240 points, the columns
    /// narrow to fit the answer down to their longest word, and a table that still does not fit
    /// scrolls sideways.
    private func tableView(_ table: AIMarkdownTable) -> some View {
        let cells = table.header.map { (cell: $0, isHeader: true) }
            + table.rows.flatMap { $0.map { (cell: $0, isHeader: false) } }
        let columns = table.header.count
        return AIMarkdownBox(surface: theme.surface, edge: theme.border, edgeWidth: 0.5, cornerRadius: theme.metric(8),
                             fadeWidth: theme.metric(24), fillsWidth: false) {
            AIMarkdownTableLayout(columns: columns, maxColumnWidth: theme.metric(260), minColumnWidth: theme.metric(72)) {
                ForEach(Array(cells.enumerated()), id: \.offset) { index, entry in
                    tableCell(entry.cell, alignment: table.alignments[index % columns], isHeader: entry.isHeader)
                }
                // One hidden probe of words per column, so a column never narrows past its widest word.
                ForEach(Array(table.probeWords.enumerated()), id: \.offset) { _, words in
                    Text(verbatim: words).fontWeight(.semibold).padding(.horizontal, theme.metric(10))
                        .hidden().accessibilityHidden(true)
                }
            }
        }.padding(.vertical, 4)
    }

    private func tableCell(_ text: String, alignment: AIMarkdownTable.Alignment, isHeader: Bool) -> some View {
        Text(attributed(text))
            // The answer's own font, so a table reads at the size of the text around it.
            .fontWeight(isHeader ? .semibold : nil)
            .multilineTextAlignment(alignment.textAlignment)
            .padding(theme.metric(10))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Alignment(horizontal: alignment.horizontalAlignment, vertical: .top))
            .overlay(alignment: .top) {
                if !isHeader { Rectangle().fill(theme.border).frame(height: 1) }
            }
    }
}
