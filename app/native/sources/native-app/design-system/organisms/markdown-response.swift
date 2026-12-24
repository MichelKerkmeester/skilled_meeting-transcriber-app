// ───────────────────────────────────────────────────────────────
// MODULE: Markdown Response
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Native Markdown responses with headings, nested and task lists, quotes that hold any block,
/// rules, code, and GFM-style tables with aligned columns.
public struct TranscriberMarkdownResponse: View {
    private let markdown: String
    private let inlineContent: ((String) -> AttributedString)?
    @Environment(\.chatTheme) private var theme

    /// Supply inlineContent to enforce host-specific link policies or render citations.
    /// Link activation follows SwiftUI's openURL environment. This view loads no remote media.
    public init(_ markdown: String, inlineContent: ((String) -> AttributedString)? = nil) {
        self.markdown = markdown
        self.inlineContent = inlineContent
    }

    private func attributed(_ text: String) -> AttributedString {
        Self.attributedText(text, inlineContent: inlineContent, theme: theme)
    }

    /// The inline Markdown of a block or a cell under the theme: the host's own inline content
    /// when it has one, else parsed Markdown with links underlined in the accent and code in the
    /// code font. A host that draws single blocks, such as a table, reads the same words.
    static func attributedText(_ text: String, inlineContent: ((String) -> AttributedString)?,
                               theme: TranscriberChatTheme) -> AttributedString {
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
        let document = TranscriberMarkdownLayout.cachedDocument(markdown)
        let blocks = document.blocks
        // The blank lines inside a loose item are left out, so an item's second paragraph sits as
        // close to its item as two items sit.
        VStack(alignment: .leading, spacing: theme.blockSpacing) {
            ForEach(document.lists.drawnIndices(count: blocks.count), id: \.self) { index in
                let located = blocks[index]
                blockView(located, widestNumber: document.lists.numberColumns[index])
                    // A loose item that the next item follows straight after keeps a blank line's
                    // room below it, so it ends before the next item starts.
                    .padding(.bottom, document.lists.heldEnds.contains(index) ? theme.blankHeight + theme.blockSpacing : 0)
                    .modifier(TranscriberMarkdownQuoteBars(
                        depth: located.quoteDepth,
                        nextDepth: blocks.indices.contains(index + 1) ? blocks[index + 1].quoteDepth : 0,
                        barWidth: theme.metric(Self.quoteBarWidth), inset: theme.metric(Self.quoteInset),
                        gap: theme.blockSpacing, color: theme.border))
                    // A block an item holds, such as its second paragraph or its code, starts at
                    // the item's text column, so the item reads as one piece.
                    .modifier(HeldIndent(located: located, widestNumber: document.lists.numberColumns[index],
                                         columns: listColumns))
            }
        }.lineSpacing(theme.metric(Self.lineSpacing)).textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var listColumns: TranscriberMarkdownListColumns { .init(metric: theme.metric) }
    /// The task mark's box and its check, in unzoomed points.
    private static let taskBoxSide: CGFloat = 11
    private static let taskCheckSide: CGFloat = 8
    /// The bullet's dot and ring, in unzoomed points.
    private static let bulletDotSide: CGFloat = 5
    private static let bulletRingSide: CGFloat = 6
    /// The room between the lines of an answer.
    private static let lineSpacing: CGFloat = 4
    /// A quote's bar, and how far each level of quote steps in.
    private static let quoteBarWidth: CGFloat = 3
    private static let quoteInset: CGFloat = 13
    /// The room above and below a quote, a rule and a table.
    private static let blockInset: CGFloat = 4
    /// The fade at the cut edge of a code or table box.
    private static let boxFade: CGFloat = 24

    /// Where a block an item holds starts: at the text column of a bulleted item, or past a
    /// hidden number column as wide as its numbered item's list draws.
    private struct HeldIndent: ViewModifier {
        let located: TranscriberMarkdownLocatedBlock
        let widestNumber: String?
        let columns: TranscriberMarkdownListColumns

        func body(content: Content) -> some View {
            if let depth = located.listDepth, let widestNumber {
                content.modifier(TranscriberMarkdownNumberIndent(
                    widest: widestNumber, font: nil, leading: columns.indent(depth: depth),
                    minWidth: columns.marker, spacing: columns.spacing))
            } else {
                content.padding(.leading, located.listDepth.map(columns.textColumn) ?? 0)
            }
        }
    }

    @ViewBuilder private func blockView(_ located: TranscriberMarkdownLocatedBlock, widestNumber: String?) -> some View {
        switch located.block {
        case .blank:
            Color.clear.frame(height: theme.blankHeight)
        case .heading(let level, let text):
            Text(attributed(text))
                .font(theme.headingFont(level))
                // The lower levels read as quieter labels where the theme says, as in the host's notes.
                .foregroundStyle(theme.headingIsSecondary(level) ? AnyShapeStyle(theme.muted) : AnyShapeStyle(HierarchicalShapeStyle.primary))
                .padding(.top, theme.headingSpacing(level))
        case .paragraph(let text):
            Text(attributed(text)).frame(maxWidth: .infinity, alignment: .leading)
        case .listItem(let item):
            HStack(alignment: .firstTextBaseline, spacing: listColumns.spacing) {
                listMarker(item.marker, depth: item.depth, widestNumber: widestNumber)
                Text(attributed(item.text))
                    // An item inside a quote takes the quote's ink, so one quote reads in one ink.
                    .foregroundStyle(located.quoteDepth > 0 ? AnyShapeStyle(theme.muted) : AnyShapeStyle(HierarchicalShapeStyle.primary))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.padding(.leading, listColumns.indent(depth: item.depth))
        case .quote(let text):
            // The quote takes the theme's muted ink, the ramp's quiet step, so it holds its
            // contrast on every surface instead of resolving against the host behind it.
            Text(attributed(text)).foregroundStyle(theme.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, theme.metric(Self.blockInset))
        case .rule:
            Rectangle().fill(theme.border).frame(height: 1).frame(maxWidth: .infinity)
                .padding(.vertical, theme.metric(Self.blockInset))
        case .code(_, let code):
            TranscriberMarkdownBox(surface: theme.surface, edge: theme.border, edgeWidth: 0.5,
                          cornerRadius: theme.cornerMedium, fadeWidth: theme.metric(Self.boxFade), fillsWidth: true) {
                Text(verbatim: code).font(theme.codeFont(14)).fixedSize().padding(theme.spacing12)
            }
        case .table(let table):
            tableView(table)
        }
    }

    @ViewBuilder private func listMarker(_ marker: TranscriberMarkdownListItem.Marker, depth: Int, widestNumber: String?) -> some View {
        switch marker {
        case .bullet:
            // The hidden dot gives the mark the text's baseline and line box, so the shape sits
            // where a typed bullet would, and it alternates with depth as the notes' bullets do.
            Text(verbatim: "•").hidden()
                .overlay { TranscriberMarkdownBulletMark(depth: depth, style: theme.muted,
                                                dotSize: theme.metric(Self.bulletDotSide),
                                                ringSize: theme.metric(Self.bulletRingSide)) }
                .frame(minWidth: listColumns.marker, alignment: .trailing)
                .accessibilityHidden(true)
        case .ordered(let number):
            TranscriberMarkdownNumberMark(number, widest: widestNumber, minWidth: listColumns.marker).foregroundStyle(theme.muted)
        case .task(let checked):
            taskMark(checked: checked)
        }
    }

    /// A read-only task mark in the face of the app's check box: a small square with a strong
    /// edge, filled with a check when done, so a task never reads as a nested bullet's ring. It
    /// is not an editable checkbox: its state is exposed as text to VoiceOver and it has no place
    /// in the tab order.
    private func taskMark(checked: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: theme.cornerTask)
        return shape.fill(checked ? TranscriberTheme.accent : TranscriberTheme.backgroundBase)
            .overlay(shape.strokeBorder(checked ? TranscriberTheme.accent : TranscriberTheme.borderStrong,
                                        lineWidth: TranscriberTheme.hairline))
            .overlay {
                if checked {
                    TranscriberPhosphorIcon(.check, size: theme.metric(Self.taskCheckSide))
                        .foregroundStyle(TranscriberTheme.onAccent)
                }
            }
            .frame(width: theme.metric(Self.taskBoxSide), height: theme.metric(Self.taskBoxSide))
            .frame(minWidth: listColumns.marker, alignment: .trailing)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(checked ? "Done" : "Not done")
            .accessibilityAddTraits(.isStaticText)
    }

    /// The table on the theme surface: a semibold header row, a border line between rows and each
    /// column aligned as its delimiter row says. A long cell wraps at 240 points, the columns
    /// narrow to fit the answer down to their longest word, and a table that still does not fit
    /// scrolls sideways.
    private func tableView(_ table: TranscriberMarkdownTable) -> some View {
        TranscriberMarkdownBox(surface: theme.surface, edge: theme.border, edgeWidth: 0.5,
                             cornerRadius: theme.cornerMedium, fadeWidth: theme.metric(Self.boxFade),
                             fillsWidth: false) {
            TranscriberMarkdownTableContent(table, inlineContent: inlineContent)
        }.padding(.vertical, theme.metric(Self.blockInset))
    }
}

/// The cells and word probes of a table under the chat theme, for a host that frames the table
/// itself instead of leaving the box to fit and scroll it. A host that scrolls a wide table
/// sideways passes `prefersNaturalWidth`, and the layout then reports the readable column widths
/// when no width is offered, so the scroller reveals whole columns.
public struct TranscriberMarkdownTableContent: View {
    /// A long cell wraps at this width, a column never narrows below the floor.
    private static let maximumColumnWidth: CGFloat = 260
    private static let minimumColumnWidth: CGFloat = 72

    public let table: TranscriberMarkdownTable
    public let inlineContent: ((String) -> AttributedString)?
    public let prefersNaturalWidth: Bool
    @Environment(\.chatTheme) private var theme

    public init(_ table: TranscriberMarkdownTable, inlineContent: ((String) -> AttributedString)? = nil,
                prefersNaturalWidth: Bool = false) {
        self.table = table
        self.inlineContent = inlineContent
        self.prefersNaturalWidth = prefersNaturalWidth
    }

    public var body: some View {
        let cells = table.header.map { (cell: $0, isHeader: true) }
            + table.rows.flatMap { $0.map { (cell: $0, isHeader: false) } }
        let columns = table.header.count
        TranscriberMarkdownTableLayout(columns: columns, maxColumnWidth: theme.metric(Self.maximumColumnWidth),
                                       minColumnWidth: theme.metric(Self.minimumColumnWidth),
                                       prefersNaturalWidth: prefersNaturalWidth) {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, entry in
                tableCell(entry.cell, alignment: table.alignments[index % columns], isHeader: entry.isHeader)
            }
            // One hidden probe of words per column, so a column never narrows past its widest word.
            ForEach(Array(table.probeWords.enumerated()), id: \.offset) { _, words in
                Text(verbatim: words).fontWeight(.semibold).padding(.horizontal, theme.spacing10)
                    .hidden().accessibilityHidden(true)
            }
        }
    }

    private func tableCell(_ text: String, alignment: TranscriberMarkdownTable.Alignment, isHeader: Bool) -> some View {
        Text(TranscriberMarkdownResponse.attributedText(text, inlineContent: inlineContent, theme: theme))
            // The answer's own font, so a table reads at the size of the text around it.
            .fontWeight(isHeader ? .semibold : nil)
            .multilineTextAlignment(alignment.textAlignment)
            .padding(theme.spacing10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Alignment(horizontal: alignment.horizontalAlignment, vertical: .top))
            .overlay(alignment: .top) {
                if !isHeader { Rectangle().fill(theme.border).frame(height: 1) }
            }
    }
}

/// The measures of a list in an answer at the host's zoom. A mark, its column and the blocks an
/// item holds all read them here, so bulleted, numbered and task text start in one column.
struct TranscriberMarkdownListColumns {
    let indentStep: CGFloat
    let marker: CGFloat
    let spacing: CGFloat

    /// The step of one level, the mark's column and its gap to the text, in unzoomed points.
    private static let step: CGFloat = 16
    private static let markColumn: CGFloat = 14
    private static let markGap: CGFloat = 8

    init(metric: (CGFloat) -> CGFloat) {
        indentStep = metric(Self.step)
        marker = metric(Self.markColumn)
        spacing = metric(Self.markGap)
    }

    /// Where the mark of an item at `depth` starts.
    func indent(depth: Int) -> CGFloat {
        CGFloat(min(depth, TranscriberMarkdownLayout.maxIndentDepth)) * indentStep
    }

    /// Where the text of an item at `depth` starts.
    func textColumn(depth: Int) -> CGFloat { indent(depth: depth) + marker + spacing }
}
