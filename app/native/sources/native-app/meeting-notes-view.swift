// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notes View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct MeetingNotesView: View {
    let markdown: String
    /// The cited passage, tinted on its block with the citation role. It never imitates a search match.
    var citationRange: NSRange? = nil
    /// The words a notes search landed on, drawn through the shared search highlight on the text.
    var searchTerms: [String] = []
    /// A search range that scrolls its block into view without tinting it as a citation.
    var searchScrollRange: NSRange? = nil
    var footer: AnyView? = nil
    var onToggleCheckbox: ((Int) -> Void)? = nil
    /// A source-time control in the notes asks the page to seek its transcript turn.
    var onSeekTime: ((String) -> Void)? = nil
    /// On a meeting page the notes run the page's reading surface: section headings at 15 point
    /// semibold, body at 16 by 25, prose capped at 720 points, and decisions and action items
    /// through their shared rows. Elsewhere, such as inside a bordered box, they keep an inset,
    /// the reading measure and the reading type, and center.
    var alignsToPageEdge = false
    /// A narrow pane, such as the Meetings list detail pane, keeps the page type but pulls lists
    /// in to a small indent so they fit its width.
    var compact = false
    /// The room above and below the document; nil keeps the 16 point default.
    var verticalInset: CGFloat? = nil

    /// The reading surface of the meeting page, as opposed to a compact preview pane.
    private var usesReadingSurface: Bool { alignsToPageEdge && !compact }

    private var bodyFont: Font {
        if usesReadingSurface { return TranscriberTheme.font(size: MeetingPageMetrics.bodySize) }
        return alignsToPageEdge ? TranscriberTheme.callout() : TranscriberTheme.reading()
    }
    private var strongBodyFont: Font {
        if usesReadingSurface { return TranscriberTheme.font(size: MeetingPageMetrics.bodySize, weight: .semibold) }
        return TranscriberTheme.font(size: alignsToPageEdge ? 13 : 16, weight: .semibold)
    }
    /// Code keeps the system monospaced face one step under the body text.
    private var codeFont: Font {
        TranscriberTheme.font(size: alignsToPageEdge && !usesReadingSurface ? 12 : 14, design: .monospaced)
    }
    private var bodyInk: Color {
        if usesReadingSurface { return TranscriberTheme.textSecondary }
        return alignsToPageEdge ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary
    }
    private var bodyLineSpacing: CGFloat {
        if usesReadingSurface { return rem(MeetingPageMetrics.bodyLineSpacing) }
        return alignsToPageEdge ? rem(MeetingNotesRhythm.wrappedLineSpacing) : rem(5)
    }
    private var stackSpacing: CGFloat {
        usesReadingSurface ? rem(TranscriberTheme.spacing8) : (alignsToPageEdge ? rem(MeetingNotesRhythm.stackSpacing) : TranscriberTheme.spacing4)
    }
    /// Where a list row's text starts: 40 points in on a page, as a document's list does.
    private var listLeadingInset: CGFloat {
        guard alignsToPageEdge else { return 0 }
        return rem(compact ? MeetingNotesRhythm.compactListLeadingInset : MeetingNotesRhythm.listLeadingInset)
    }
    private var listMarkerSpacing: CGFloat { alignsToPageEdge ? rem(MeetingNotesRhythm.listMarkerSpacing) : TranscriberTheme.spacing8 }
    /// Where the text of a list item at `depth` starts. A number's text starts there too.
    private func listTextColumn(depth: Int) -> CGFloat {
        CGFloat(min(depth, TranscriberMarkdownLayout.maxIndentDepth)) * TranscriberTheme.spacing20 + listLeadingInset
            + rem(MeetingNotesRhythm.markerColumnWidth) + listMarkerSpacing
    }
    /// A narrow pane drops the document margin in front of a number too, as it does for a bullet.
    private var numberedLeadingInset: CGFloat {
        alignsToPageEdge && !compact ? rem(MeetingNotesRhythm.numberedLeadingInset) : 0
    }
    private var numberedMarkerSpacing: CGFloat { compact ? listMarkerSpacing : TranscriberTheme.spacing8 }
    /// The narrowest a number column is, sized in each layout so a number's text starts where a
    /// bullet's text does. Off the page edge it is the bullet's own column.
    private var numberColumnWidth: CGFloat {
        guard alignsToPageEdge else { return rem(MeetingNotesRhythm.markerColumnWidth) }
        return rem(compact ? MeetingNotesRhythm.compactNumberColumnWidth : MeetingNotesRhythm.numberColumnWidth)
    }
    /// The widest a table column grows before its text wraps, so one long cell cannot push the
    /// other columns out of a narrow pane.
    private var tableColumnMaxWidth: CGFloat {
        rem(compact ? MeetingNotesRhythm.compactTableCellMaxWidth : MeetingNotesRhythm.tableCellMaxWidth)
            + 2 * Self.tableCellHorizontalPadding(compact: compact)
    }

    var body: some View {
        let document = MeetingNotesDocument.cached(markdown)
        let structure = MeetingNotesStructure.parse(markdown)
        let scrollBlock = scrollTargetBlock(in: document)
        let citedBlock = citationBlock(in: document)
        ScrollViewReader { proxy in
        ScrollView {
            LazyVStack(alignment: .leading, spacing: usesReadingSurface ? 0 : stackSpacing) {
                // Off the page edge the blank lines inside a loose item are left out, so an item's
                // second paragraph sits as close to its item as two items sit. On a page the
                // rhythm already gives blank lines no room.
                ForEach(alignsToPageEdge ? document.allIndices : document.lists.drawnIndices(count: document.blocks.count),
                        id: \.self) { index in
                    if document.chapterLines.contains(index) {
                        EmptyView()
                    } else {
                        let located = document.blocks[index]
                        let spacing = usesReadingSurface
                            ? MeetingNotesRhythm.readingSpacing(at: index, kinds: document.kinds)
                            : document.spacings[index]
                        block(located, index: index, quietBlank: document.quietBlanks.contains(index),
                              widestNumber: document.lists.numberColumns[index], structure: structure)
                            // A loose item that the next item follows straight after keeps a blank
                            // line's room below it, so it ends before the next item starts.
                            .padding(.bottom, !alignsToPageEdge && document.lists.heldEnds.contains(index)
                                     ? TranscriberTheme.spacing8 + stackSpacing : 0)
                            .modifier(PageRhythm(isActive: alignsToPageEdge, spacing: spacing))
                            // The quote bar runs over the block's whole rhythm and on through the gap
                            // to a quoted block below, so a quote of several blocks reads as one bar.
                            .modifier(TranscriberMarkdownQuoteBars(
                                depth: located.quoteDepth, nextDepth: document.quoteDepth(after: index),
                                barWidth: rem(MeetingNotesRhythm.quoteBarWidth), inset: rem(MeetingNotesRhythm.quoteTextInset),
                                gap: stackSpacing, color: TranscriberTheme.borderStrong))
                            // A block an item holds, such as its second paragraph or its code, starts
                            // at the item's text column, so the item reads as one piece.
                            .modifier(HeldIndent(located: located, widestNumber: document.lists.numberColumns[index],
                                                 textColumn: listTextColumn, numberLeading: { numberedLeading(depth: $0) },
                                                 numberColumnWidth: numberColumnWidth, numberSpacing: numberedMarkerSpacing,
                                                 font: bodyFont))
                            // A citation keeps its own block tint, never a search match treatment.
                            .background(index == citedBlock ? TranscriberTheme.surfaceSelected : Color.clear)
                            .id(index)
                    }
                }
                if let footer { footer.padding(.top, TranscriberTheme.spacing24) }
            }
            .frame(maxWidth: usesReadingSurface ? rem(MeetingPageMetrics.readingMaxWidth)
                   : (alignsToPageEdge ? .infinity : TranscriberTheme.readingWidth), alignment: .leading)
            .padding(.horizontal, alignsToPageEdge ? 0 : TranscriberTheme.spacing24)
            .padding(.vertical, verticalInset.map { rem($0) } ?? TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, alignment: alignsToPageEdge ? .leading : .center)
            .textSelection(.enabled)
            // Links take the accent text on every surface the notes sit on, whatever the parent's tint.
            .tint(TranscriberTheme.accentText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear { if let scrollBlock { proxy.scrollTo(scrollBlock, anchor: .center) } }
        .onChange(of: citationRange) { _, _ in
            if let block = citationBlock(in: MeetingNotesDocument.cached(markdown)) { proxy.scrollTo(block, anchor: .center) }
        }
        .onChange(of: searchScrollRange) { _, _ in
            if let block = searchBlock(in: MeetingNotesDocument.cached(markdown)) { proxy.scrollTo(block, anchor: .center) }
        }
        }
    }

    /// The block that holds the start of a text range, or nil when the range is absent or outside the text.
    private func blockIndex(for range: NSRange?, in document: MeetingNotesDocument) -> Int? {
        guard let range, range.location >= 0, range.location <= (markdown as NSString).length else { return nil }
        let line = (markdown as NSString).substring(to: range.location).components(separatedBy: "\n").count - 1
        return document.blockIndex(containing: line)
    }

    private func citationBlock(in document: MeetingNotesDocument) -> Int? {
        blockIndex(for: citationRange, in: document)
    }

    private func searchBlock(in document: MeetingNotesDocument) -> Int? {
        blockIndex(for: searchScrollRange, in: document)
    }

    private func scrollTargetBlock(in document: MeetingNotesDocument) -> Int? {
        citationBlock(in: document) ?? searchBlock(in: document)
    }

    /// - Parameter quietBlank: Whether a blank line sits beside a rule, code or a table, which
    ///   keep their own margin, so the blank adds no height and every box keeps the same gap.
    @ViewBuilder
    private func block(_ located: TranscriberMarkdownLocatedBlock, index: Int, quietBlank: Bool, widestNumber: String?,
                       structure: MeetingNotesStructure) -> some View {
        switch located.block {
        case .blank:
            Color.clear
                .frame(height: alignsToPageEdge || quietBlank ? 0 : TranscriberTheme.spacing8)
        case .heading(let level, let text):
            heading(text, level: level, structure: structure)
        case .paragraph(let text):
            Text(highlightedInline(text))
                .font(bodyFont)
                .foregroundStyle(bodyInk)
                .lineSpacing(bodyLineSpacing)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .quote(let text):
            Text(highlightedInline(text))
                .font(bodyFont)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineSpacing(bodyLineSpacing)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .listItem(let item):
            if located.quoteDepth == 0, let decision = structure.decision(forLine: located.lines.lowerBound) {
                decisionRow(decision)
            } else if located.quoteDepth == 0, let action = structure.action(forLine: located.lines.lowerBound) {
                actionRow(action)
            } else {
                // A checkbox inside a quote is quoted text, so it is drawn but not ticked.
                listItem(item, lineIndex: located.quoteDepth == 0 ? located.lines.lowerBound : nil,
                         ink: located.quoteDepth > 0 ? TranscriberTheme.textSecondary : bodyInk, widestNumber: widestNumber)
            }
        case .rule:
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(maxWidth: .infinity)
                .frame(height: 1)
                .padding(.vertical, alignsToPageEdge ? 0 : TranscriberTheme.spacing8)
        case .code(_, let text):
            codeBlock(text)
        case .table(let table):
            tableBlock(table)
        }
    }

    private func decisionRow(_ decision: MeetingNotesStructure.Decision) -> some View {
        let time = decision.time
        let seek: (() -> Void)? = time.flatMap { value in
            guard let onSeekTime else { return nil }
            return { onSeekTime(value) }
        }
        return TranscriberDecisionRow(
            index: decision.indexLabel,
            text: decision.text,
            time: time,
            highlightTerms: searchTerms,
            onSeek: seek
        )
    }

    private func actionRow(_ action: MeetingNotesStructure.ActionItem) -> some View {
        let line = action.line
        let toggle: (() -> Void)? = onToggleCheckbox.map { toggle in { toggle(line) } }
        return TranscriberActionItemRow(
            text: action.text,
            isDone: action.isDone,
            owner: action.owner,
            due: action.due,
            highlightTerms: searchTerms,
            onToggle: toggle
        )
    }

    @ViewBuilder
    private func heading(_ text: String, level: Int, structure: MeetingNotesStructure) -> some View {
        let parsed = MeetingNotesStructure.trailingTime(in: text)
        let step = usesReadingSurface
            ? MeetingNotesHeadingScale.readingStep(level: level)
            : MeetingNotesHeadingScale.step(level: level, onPage: alignsToPageEdge)
        let topPadding = switch level {
        case 1: TranscriberTheme.spacing8
        case 2: TranscriberTheme.spacing12
        default: TranscriberTheme.spacing4
        }
        let completion = usesReadingSurface
            ? MeetingNotesStructure.actionItemsCompletionForHeading(parsed.text, in: structure)
            : nil
        HStack(alignment: .center, spacing: rem(MeetingPageMetrics.completionMeterGap)) {
            Text(highlightedInline(parsed.text))
                .font(TranscriberTheme.font(size: step.size, weight: step.weight))
                .foregroundStyle(step.secondaryInk ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
            if let time = parsed.time {
                TranscriberTimeLink(time: time, verb: .seek, action: { onSeekTime?(time) })
            }
            Spacer(minLength: 0)
            if let completion {
                Text(completion)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.completionCountSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                completionMeter(structure.completionFraction)
            }
        }
        .padding(.top, alignsToPageEdge ? 0 : topPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func completionMeter(_ fraction: Double) -> some View {
        let width = MeetingPageMetrics.completionMeterWidth
        let clamped = CGFloat(min(max(fraction, 0), 1))
        let filled = clamped > 0 ? max(width * clamped, MeetingPageMetrics.completionMeterHeight) : 0
        return ZStack(alignment: .leading) {
            Capsule()
                .fill(TranscriberTheme.surfacePrimary)
            Capsule()
                .fill(TranscriberTheme.success)
                .frame(width: rem(filled))
        }
        .frame(width: rem(width), height: rem(MeetingPageMetrics.completionMeterHeight))
        .accessibilityHidden(true)
    }

    /// Inline markdown rendered with the shared search highlight applied to the given terms.
    private func highlightedInline(_ text: String) -> AttributedString {
        let attributed = Self.inline(text)
        guard !searchTerms.isEmpty else { return attributed }
        return TranscriberSearchHighlightLogic.highlighted(attributed, terms: searchTerms)
    }

    @ViewBuilder
    /// - Parameters:
    ///   - ink: The text's ink: the body ink, or inside a quote the quote's ink, so every block
    ///     of one quote reads in one ink.
    ///   - widestNumber: The widest number of a numbered item's list, which sets its number column.
    private func listItem(_ item: TranscriberMarkdownListItem, lineIndex: Int?, ink: Color, widestNumber: String?) -> some View {
        // A deep list keeps stepping in only so far, so a narrow pane keeps room for its text.
        let depth = min(item.depth, TranscriberMarkdownLayout.maxIndentDepth)
        switch item.marker {
        case .bullet:
            listRow(text: item.text, depth: depth, ink: ink)
        case .task(let checked):
            listRow(text: item.text, depth: depth, ink: ink,
                    systemImage: checked ? "checkmark.square" : "square",
                    iconColor: checked ? TranscriberTheme.successText : TranscriberTheme.textTertiary,
                    lineIndex: lineIndex, checked: checked)
        case .ordered(let marker):
            HStack(alignment: .firstTextBaseline, spacing: numberedMarkerSpacing) {
                TranscriberMarkdownNumberMark(marker, widest: widestNumber, minWidth: numberColumnWidth)
                    .font(bodyFont)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(highlightedInline(item.text))
                    .font(bodyFont)
                    .foregroundStyle(ink)
                    .lineSpacing(bodyLineSpacing)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, numberedLeading(depth: depth))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Where the number column of a numbered item at `depth` starts.
    private func numberedLeading(depth: Int) -> CGFloat {
        CGFloat(min(depth, TranscriberMarkdownLayout.maxIndentDepth)) * TranscriberTheme.spacing20 + numberedLeadingInset
    }

    @ViewBuilder
    private func listRow(
        text: String,
        depth: Int,
        ink: Color,
        systemImage: String? = nil,
        iconColor: Color = TranscriberTheme.textTertiary,
        lineIndex: Int? = nil,
        checked: Bool = false
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: listMarkerSpacing) {
            if let systemImage {
                if let toggle = onToggleCheckbox, let lineIndex {
                    // The glyph alone is the click target, so a drag across the row text still
                    // selects text instead of ticking a box on the way past.
                    Button {
                        toggle(lineIndex)
                    } label: {
                        TranscriberStoredIcon(symbol: systemImage, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(iconColor)
                            .frame(minWidth: rem(28), minHeight: rem(28))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(width: rem(MeetingNotesRhythm.markerColumnWidth), height: rem(MeetingNotesRhythm.markerColumnWidth))
                    .help(checked ? "Mark as not done" : "Mark as done")
                    .accessibilityLabel(checked ? "Mark as not done" : "Mark as done")
                } else {
                    TranscriberStoredIcon(symbol: systemImage, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(iconColor)
                        .frame(width: rem(MeetingNotesRhythm.markerColumnWidth), alignment: .center)
                }
            } else {
                TranscriberMarkdownBulletMark(depth: depth, style: TranscriberTheme.textTertiary, dotSize: rem(4), ringSize: rem(5))
                    .offset(y: rem(-2))
                    .frame(width: rem(MeetingNotesRhythm.markerColumnWidth), alignment: .center)
            }
            // An empty item keeps a line of its own, so its row is as tall as the rows beside it
            // and its marker finds the text baseline.
            Text(highlightedInline(text.isEmpty ? "\u{00A0}" : text))
                .font(bodyFont)
                .foregroundStyle(ink)
                .lineSpacing(bodyLineSpacing)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, CGFloat(depth) * TranscriberTheme.spacing20 + listLeadingInset)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Code as written, never inline parsed and never wrapped. A long line scrolls sideways
    /// inside its box instead of widening the notes.
    private func codeBlock(_ code: String) -> some View {
        TranscriberMarkdownBox(surface: TranscriberTheme.backgroundRaised, edge: TranscriberTheme.listHairline,
                      cornerRadius: TranscriberTheme.cornerMedium, fadeWidth: rem(MeetingNotesRhythm.boxFadeWidth), fillsWidth: true) {
            Text(verbatim: code)
                .font(codeFont)
                .foregroundStyle(bodyInk)
                .lineSpacing(bodyLineSpacing)
                .fixedSize()
                .padding(.horizontal, TranscriberTheme.spacing12)
                .padding(.vertical, MeetingNotesViewMetrics.codeBlockVerticalInset)
        }
    }

    /// A table on the raised surface: a semibold header row, hairlines between the rows and each
    /// column aligned as its delimiter row says. The columns narrow to fit the pane, and a table
    /// that does not fit even at their narrowest scrolls sideways.
    private func tableBlock(_ table: TranscriberMarkdownTable) -> some View {
        let columns = table.header.count
        let cells = table.header.map { (text: $0, isHeader: true) } + table.rows.flatMap { $0.map { (text: $0, isHeader: false) } }
        return TranscriberMarkdownBox(surface: TranscriberTheme.backgroundRaised, edge: TranscriberTheme.listHairline,
                             cornerRadius: TranscriberTheme.cornerMedium, fadeWidth: rem(MeetingNotesRhythm.boxFadeWidth), fillsWidth: false) {
            TranscriberMarkdownTableLayout(columns: columns, maxColumnWidth: tableColumnMaxWidth,
                                  minColumnWidth: Self.tableColumnMinWidth(compact: compact)) {
                ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                    tableCell(cell.text, alignment: table.alignments[index % columns], isHeader: cell.isHeader)
                }
                // One hidden probe of words per column, so a column never narrows past its widest word.
                ForEach(Array(table.probeWords.enumerated()), id: \.offset) { _, words in
                    Self.tableWordProbe(words, onPage: alignsToPageEdge, compact: compact)
                }
            }
        }
    }

    /// The narrowest a table column gets before the table scrolls. A narrow pane lets the
    /// longest word of each column set its floor, so a four column table of short words fits.
    static func tableColumnMinWidth(compact: Bool) -> CGFloat {
        rem(compact ? MeetingNotesRhythm.compactTableColumnMinWidth : MeetingNotesRhythm.tableColumnMinWidth)
    }

    static func tableCellHorizontalPadding(compact: Bool) -> CGFloat {
        rem(compact ? MeetingNotesRhythm.compactTableCellHorizontalPadding : MeetingNotesRhythm.tableCellHorizontalPadding)
    }

    /// A column's words, one to a line and hidden, in the header's font and the cell padding,
    /// so the table layout reads the widest word as drawn as the column's floor.
    static func tableWordProbe(_ words: String, onPage: Bool, compact: Bool) -> some View {
        Text(verbatim: words)
            .font(TranscriberTheme.font(size: onPage ? 13 : 16, weight: .semibold))
            .padding(.horizontal, tableCellHorizontalPadding(compact: compact))
            .hidden()
            .accessibilityHidden(true)
    }

    private func tableCell(_ text: String, alignment: TranscriberMarkdownTable.Alignment, isHeader: Bool) -> some View {
        Text(highlightedInline(text))
            .font(isHeader ? strongBodyFont : bodyFont)
            .foregroundStyle(isHeader ? TranscriberTheme.textPrimary : bodyInk)
            .lineSpacing(bodyLineSpacing)
            .multilineTextAlignment(alignment.textAlignment)
            .padding(.horizontal, Self.tableCellHorizontalPadding(compact: compact))
            .padding(.vertical, TranscriberTheme.spacing6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Alignment(horizontal: alignment.horizontalAlignment, vertical: .top))
            .overlay(alignment: .top) {
                if !isHeader { Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1) }
            }
    }

    /// Renders inline markdown, such as bold, italic, strikethrough, code and links, within one
    /// block of text.
    ///
    /// Block structure (headings, lists, checkboxes) is read by `TranscriberMarkdownBlock`, so parsing
    /// here is inline-only: a stray `#` or `-` in body text stays literal instead of being
    /// re-read as a block marker. Text that fails to parse falls back to itself, so notes always
    /// render. An image reads as its alt text, and no remote picture is loaded. A link is
    /// underlined, so it reads as a link without a hue of its own.
    static func inline(_ text: String) -> AttributedString {
        var attributed = MarkdownInlineParser.parse(text)
        for run in Array(attributed.runs) where run.link != nil {
            attributed[run.range].underlineStyle = Text.LineStyle.single
        }
        return attributed
    }
}

/// Where a block an item holds starts: at the text column of a bulleted item, or past a hidden
/// number column as wide as its numbered item's list draws, so it lines up with the item's text.
private struct HeldIndent: ViewModifier {
    let located: TranscriberMarkdownLocatedBlock
    let widestNumber: String?
    let textColumn: (Int) -> CGFloat
    let numberLeading: (Int) -> CGFloat
    let numberColumnWidth: CGFloat
    let numberSpacing: CGFloat
    let font: Font

    func body(content: Content) -> some View {
        if let depth = located.listDepth, let widestNumber {
            content.modifier(TranscriberMarkdownNumberIndent(widest: widestNumber, font: font, leading: numberLeading(depth),
                                                    minWidth: numberColumnWidth, spacing: numberSpacing))
        } else {
            content.padding(.leading, located.listDepth.map(textColumn) ?? 0)
        }
    }
}

/// The six heading levels of notes, each a step of its own from sizes and inks the theme
/// already has, so every level reads apart from the one above and below it.
///
/// On a page the notes body is 13 point secondary text, so the scale runs from 16 point down to
/// 12 point and lets the lower levels share the body's quieter ink. In the reading type the body
/// is 16 point primary text, so no heading drops below it: the title sizes lead, and from the
/// fourth level down the steps mirror the page scale, the secondary ink at the body size and one
/// size under it, so no heading matches the body in both size and ink. Chat answers read at the
/// reading size and take the reading scale and its inks too.
enum MeetingNotesHeadingScale {
    struct Step: Hashable {
        var size: CGFloat
        var weight: Font.Weight
        var secondaryInk: Bool
    }

    /// The reading surface scale of the approved meeting page: section headings at 15 point
    /// semibold, then smaller steps that stay apart by size and ink.
    static func readingStep(level: Int) -> Step {
        let level = min(max(level, 1), 6)
        switch level {
        case 1: return Step(size: MeetingPageMetrics.readingHeading1Size, weight: .medium, secondaryInk: false)
        case 2: return Step(size: MeetingPageMetrics.sectionHeadingSize, weight: .semibold, secondaryInk: false)
        case 3: return Step(size: MeetingPageMetrics.readingHeading3Size, weight: .semibold, secondaryInk: false)
        case 4: return Step(size: MeetingPageMetrics.readingHeading4Size, weight: .semibold, secondaryInk: true)
        case 5: return Step(size: MeetingPageMetrics.readingHeading5Size, weight: .semibold, secondaryInk: true)
        default: return Step(size: MeetingPageMetrics.readingHeading6Size, weight: .medium, secondaryInk: true)
        }
    }

    /// The step of heading `level`, one to six. A level past six reads as six.
    static func step(level: Int, onPage: Bool) -> Step {
        let level = min(max(level, 1), 6)
        if onPage {
            switch level {
            case 1: return Step(size: 16, weight: .semibold, secondaryInk: false)
            case 2: return Step(size: 14, weight: .semibold, secondaryInk: false)
            case 3: return Step(size: 13, weight: .semibold, secondaryInk: false)
            case 4: return Step(size: 13, weight: .semibold, secondaryInk: true)
            case 5: return Step(size: 12, weight: .semibold, secondaryInk: true)
            default: return Step(size: 12, weight: .medium, secondaryInk: true)
            }
        }
        switch level {
        // The title one and title three sizes of the theme.
        case 1: return Step(size: 24, weight: .medium, secondaryInk: false)
        case 2: return Step(size: 18, weight: .medium, secondaryInk: false)
        case 3: return Step(size: 16, weight: .semibold, secondaryInk: false)
        case 4: return Step(size: 16, weight: .semibold, secondaryInk: true)
        case 5: return Step(size: 14, weight: .semibold, secondaryInk: true)
        default: return Step(size: 14, weight: .medium, secondaryInk: true)
        }
    }
}

/// The parsed blocks of one notes document and the page rhythm around each, kept for the few
/// documents on screen, so a view update that leaves the notes alone does not parse them again.
struct MeetingNotesDocument {
    let blocks: [TranscriberMarkdownLocatedBlock]
    let spacings: [(top: CGFloat, bottom: CGFloat)]
    /// The blank lines that sit beside a rule, code or a table, past any other blank lines.
    let quietBlanks: Set<Int>
    /// The loose items and number columns of the lists, read once with the blocks.
    let lists: TranscriberMarkdownListLayout
    /// Every block index, in order, as a page draws them.
    let allIndices: [Int]
    /// Each block's kind after chapter markers become blank, for the page rhythm.
    let kinds: [MeetingNotesRhythm.Kind]
    /// Blocks that are chapter marker lines from the notes: the rail reads them as the outline
    /// and the reading surface hides them from the prose.
    let chapterLines: Set<Int>

    init(markdown: String) {
        blocks = TranscriberMarkdownBlock.parseLocated(markdown)
        lists = TranscriberMarkdownListLayout(blocks)
        allIndices = Array(blocks.indices)
        let markerSourceLines = Self.chapterSourceLines(in: markdown)
        var chapterBlocks = Set<Int>()
        for (index, located) in blocks.enumerated() where markerSourceLines.contains(located.lines.lowerBound) {
            switch located.block {
            case .paragraph, .heading:
                chapterBlocks.insert(index)
            default:
                break
            }
        }
        chapterLines = chapterBlocks
        let plain = blocks.map(\.block)
        let kinds = blocks.enumerated().map { index, located in
            chapterBlocks.contains(index) ? MeetingNotesRhythm.Kind.blank : MeetingNotesRhythm.kind(located)
        }
        self.kinds = kinds
        var spacings = kinds.indices.map { MeetingNotesRhythm.spacing(at: $0, kinds: kinds) }
        let held = blocks.map { $0.listDepth != nil }
        for index in plain.indices where MeetingNotesRhythm.startsSeparateList(at: index, blocks: plain, held: held) {
            spacings[index].top += MeetingNotesRhythm.listBlockTop
        }
        self.spacings = spacings
        quietBlanks = Self.blanksBesideBoxes(kinds)
    }

    /// Source line indices that hold a chapter marker, skipping fenced code so a code sample is
    /// never mistaken for the outline.
    static func chapterSourceLines(in markdown: String) -> Set<Int> {
        let normalized = markdown.replacingOccurrences(of: "\r\n", with: "\n")
        var result = Set<Int>()
        var inFence = false
        for (index, rawLine) in normalized.components(separatedBy: "\n").enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("```") || line.hasPrefix("~~~") {
                inFence.toggle()
                continue
            }
            guard !inFence, !line.isEmpty else { continue }
            if ContextRailModel.chapter(inLine: line) != nil {
                result.insert(index)
            }
        }
        return result
    }

    /// One walk over each run of blank lines: the run is quiet when the block before it or the
    /// block after it is a box.
    static func blanksBesideBoxes(_ kinds: [MeetingNotesRhythm.Kind]) -> Set<Int> {
        var quiet = Set<Int>()
        var start = 0
        while start < kinds.count {
            guard kinds[start] == .blank else { start += 1; continue }
            var end = start
            while end < kinds.count, kinds[end] == .blank { end += 1 }
            let before = start > 0 ? kinds[start - 1] : nil
            let after = end < kinds.count ? kinds[end] : nil
            if before?.isBox == true || after?.isBox == true { quiet.formUnion(start..<end) }
            start = end
        }
        return quiet
    }

    /// How many quotes hold the block after `index`, so a quote bar bridges the gap to it.
    func quoteDepth(after index: Int) -> Int {
        blocks.indices.contains(index + 1) ? blocks[index + 1].quoteDepth : 0
    }

    /// Whether the block after `index` sits in a quote too, so the bar bridges the gap between them.
    func continuesQuote(after index: Int) -> Bool {
        quoteDepth(after: index) > 0
    }

    /// The block drawn from source line `line`, found by halving, since blocks run in line order.
    func blockIndex(containing line: Int) -> Int? {
        var low = 0
        var high = blocks.count - 1
        while low <= high {
            let middle = (low + high) / 2
            let lines = blocks[middle].lines
            if line < lines.lowerBound { high = middle - 1 } else if line >= lines.upperBound { low = middle + 1 } else { return middle }
        }
        return nil
    }

    /// The list pane, a meeting page and a recording's notes can be on screen at once, so a few
    /// documents are kept, newest first.
    @MainActor private static var recent: [(markdown: String, document: MeetingNotesDocument)] = []
    private static let recentLimit = 4

    @MainActor static func cached(_ markdown: String) -> MeetingNotesDocument {
        if let hit = recent.firstIndex(where: { $0.markdown == markdown }) {
            let entry = recent.remove(at: hit)
            recent.insert(entry, at: 0)
            return entry.document
        }
        let document = MeetingNotesDocument(markdown: markdown)
        recent.insert((markdown, document), at: 0)
        if recent.count > recentLimit { recent.removeLast() }
        return document
    }
}

/// The checkbox line rules for stored notes, kept out of the view so a click can
/// flip one line of the saved text without re-parsing the rendered document.
enum MeetingNotesCheckbox {
    /// The markdown with the checkbox on line `index` flipped, or nil when that
    /// line is not a checkbox line or the index is out of range. A checkbox line is
    /// a `-`, `*` or `+` bullet whose text starts with `[ ]`, `[x]` or `[X]`, as the
    /// notes renderer reads it.
    static func toggled(_ markdown: String, line index: Int) -> String? {
        var lines = markdown.components(separatedBy: "\n")
        guard lines.indices.contains(index) else { return nil }
        let line = lines[index]
        // A document written on Windows carries a carriage return on every line, so
        // the line ending is lifted off before the marker is read and put back after.
        let carriageReturn = line.hasSuffix("\r") ? "\r" : ""
        var characters = Array(carriageReturn.isEmpty ? line : String(line.dropLast()))
        var position = 0
        while position < characters.count, characters[position] == " " || characters[position] == "\t" { position += 1 }
        guard position < characters.count, "-*+".contains(characters[position]) else { return nil }
        position += 1
        let gap = position
        while position < characters.count, characters[position] == " " || characters[position] == "\t" { position += 1 }
        guard position > gap, position + 2 < characters.count,
              characters[position] == "[", characters[position + 2] == "]",
              position + 3 == characters.count || characters[position + 3] == " " || characters[position + 3] == "\t"
        else { return nil }
        switch characters[position + 1] {
        case " ": characters[position + 1] = "x"
        case "x", "X": characters[position + 1] = " "
        default: return nil
        }
        lines[index] = String(characters) + carriageReturn
        return lines.joined(separator: "\n")
    }
}

// MARK: - PAGE RHYTHM
/// The vertical rhythm of notes on a meeting page, in unzoomed points, after the mockup's
/// document: 13 point lines on a 20 point line box, a heading close to what it introduces and
/// set well apart from what came before, and a list block with a margin above and below.
enum MeetingNotesRhythm {
    /// `box` is a block drawn as a shape of its own: a rule, a code block or a table.
    /// `listBox` is such a box held by a list item, which keeps a box's margins but leaves the
    /// list around it one list block.
    enum Kind: Equatable {
        case blank, heading, minorHeading, list, body, box, listBox

        var isBox: Bool { self == .box || self == .listBox }
        /// Whether the block is part of a list block: an item, or a block an item holds.
        var inList: Bool { self == .list || self == .listBox }
    }

    static let stackSpacing: CGFloat = 2
    /// Lifts a 13 point line's natural 16 point box to the document's 20.
    static let lineBoxPadding: CGFloat = 2
    static let wrappedLineSpacing: CGFloat = 4
    static let headingTop: CGFloat = 13
    static let headingBottom: CGFloat = 4
    static let minorHeadingTop: CGFloat = 9
    static let minorHeadingBottom: CGFloat = 4
    static let listBlockTop: CGFloat = 9
    static let listBlockBottom: CGFloat = 11
    /// The margin a rule, a code block or a table keeps from the text around it.
    static let boxMargin: CGFloat = 10
    static let listLeadingInset: CGFloat = 22
    static let listMarkerSpacing: CGFloat = 4
    /// The column a bullet or a checkbox sits in.
    static let markerColumnWidth: CGFloat = 14
    static let numberedLeadingInset: CGFloat = 10
    /// The column a number sits in, at its narrowest. A wider number pushes its text along.
    static let numberColumnWidth: CGFloat = 22
    /// A narrow pane's list indent: the marker column alone, with no document margin.
    static let compactListLeadingInset: CGFloat = 2
    /// A narrow pane's number column, sized so a number's text starts where a bullet's does.
    static let compactNumberColumnWidth: CGFloat = 16
    /// A quote is a 2 point bar with its text 12 points in, as a document's blockquote.
    static let quoteBarWidth: CGFloat = 2
    static let quoteTextInset: CGFloat = 12
    /// The widest a table cell grows before it wraps, on a page and in a narrow pane.
    static let tableCellMaxWidth: CGFloat = 280
    static let compactTableCellMaxWidth: CGFloat = 180
    static let tableCellHorizontalPadding: CGFloat = 10
    /// A narrow pane's cell padding, so four columns of short words fit its 294 point text width.
    static let compactTableCellHorizontalPadding: CGFloat = 8
    /// The narrowest a table column gets on a page before the table scrolls instead. A column
    /// whose longest word is wider keeps that word's width.
    static let tableColumnMinWidth: CGFloat = 72
    /// A narrow pane's floor, low enough that each column's longest word sets its width.
    static let compactTableColumnMinWidth: CGFloat = 40
    /// The fade at the trailing edge of a code block or table that scrolls sideways.
    static let boxFadeWidth: CGFloat = 24

    static func kind(_ block: TranscriberMarkdownBlock) -> Kind {
        switch block {
        case .blank: return .blank
        case .heading(let level, _): return level <= 2 ? .heading : .minorHeading
        case .listItem: return .list
        case .paragraph, .quote: return .body
        case .rule, .code, .table: return .box
        }
    }

    /// The kind of a located block. A block a list item holds, such as the item's second
    /// paragraph, a heading or a quote under it, reads as part of the list, so a loose list keeps
    /// one list block margin instead of reading as two lists with a stray paragraph between.
    static func kind(_ located: TranscriberMarkdownLocatedBlock) -> Kind {
        let plain = kind(located.block)
        guard located.listDepth != nil else { return plain }
        switch plain {
        case .blank, .list: return plain
        case .box, .listBox: return .listBox
        case .heading, .minorHeading, .body: return .list
        }
    }

    /// Whether the top-level list item at `index` starts a list of another kind after a blank
    /// line, such as numbered steps after a checklist. That list takes a list block's margin
    /// above it, so two lists read apart instead of as one.
    /// - Parameter held: Whether each block is held by a list item, so the walk back passes over
    ///   it as part of the previous list. Empty means no block is held.
    static func startsSeparateList(at index: Int, blocks: [TranscriberMarkdownBlock], held: [Bool] = []) -> Bool {
        guard blocks.indices.contains(index), case .listItem(let item) = blocks[index], item.depth == 0 else { return false }
        var position = index - 1
        var sawBlank = false
        while position >= 0, blocks[position] == .blank {
            sawBlank = true
            position -= 1
        }
        guard sawBlank else { return false }
        // Walk back over the previous list's nested items and blank lines to its last top-level item.
        while position >= 0 {
            if case .listItem(let previous) = blocks[position] {
                if previous.depth == 0 { return previous.marker.isNumbered != item.marker.isNumbered }
            } else if blocks[position] != .blank, !(held.indices.contains(position) && held[position]) {
                return false
            }
            position -= 1
        }
        return false
    }

    /// The spacing of the approved page reading surface: a flat list of 42 point rows with
    /// hairlines, 24 point section gaps, 10 point heading-to-prose gaps and 8 point
    /// heading-to-list gaps. Blank lines are already represented by the block rhythm.
    static func readingSpacing(at index: Int, kinds: [Kind]) -> (top: CGFloat, bottom: CGFloat) {
        guard kinds.indices.contains(index) else { return (0, 0) }
        let kind = kinds[index]
        let previous = kinds[..<index].last { $0 != .blank }
        let next = kinds[(index + 1)...].first { $0 != .blank }
        switch kind {
        case .blank:
            return (0, 0)
        case .heading:
            let top: CGFloat = previous == nil ? 0 : MeetingPageMetrics.readingHeadingTopGap
            let bottom: CGFloat
            switch next {
            case .body: bottom = MeetingPageMetrics.readingHeadingBottomGap
            case .list: bottom = MeetingPageMetrics.readingHeadingListGap
            case .minorHeading: bottom = MeetingPageMetrics.readingHeadingListGap
            case nil: bottom = 0
            default: bottom = MeetingPageMetrics.readingHeadingBottomGap
            }
            return (top, bottom)
        case .minorHeading:
            return (previous == nil ? 0 : MeetingPageMetrics.readingMinorHeadingTopGap,
                    MeetingPageMetrics.readingMinorHeadingBottomGap)
        case .list:
            let top: CGFloat = previous == nil || previous?.inList == true || previous == .heading
                ? 0 : MeetingPageMetrics.readingListTopGap
            return (top, 0)
        case .body:
            let top: CGFloat = previous == nil || previous == .heading || previous == .minorHeading
                ? 0 : MeetingPageMetrics.readingBodyTopGap
            return (top, 0)
        case .box, .listBox:
            return (previous == nil ? 0 : MeetingPageMetrics.readingBoxGap,
                    next == nil ? 0 : MeetingPageMetrics.readingBoxGap)
        }
    }

    /// The extra room above and below the block at `index`. Blank lines take none, so the
    /// gaps come from the kinds around them alone. A heading keeps its room above it even as
    /// the first block, as the document's first heading keeps its top margin.
    static func spacing(at index: Int, kinds: [Kind]) -> (top: CGFloat, bottom: CGFloat) {
        guard kinds.indices.contains(index) else { return (0, 0) }
        let previous = kinds[..<index].last { $0 != .blank }
        let next = kinds[(index + 1)...].first { $0 != .blank }
        switch kinds[index] {
        case .blank:
            return (0, 0)
        case .heading:
            return (headingTop, headingBottom)
        case .minorHeading:
            return (minorHeadingTop, minorHeadingBottom)
        case .list:
            let top = previous != nil && previous?.inList != true ? listBlockTop : 0
            let bottom = next == .body ? listBlockBottom : 0
            return (top + lineBoxPadding, bottom + lineBoxPadding)
        case .box, .listBox:
            // A heading above or below keeps its own gap, as it does beside a list.
            let top = previous != nil ? boxMargin : 0
            let bottom = next == .body || next?.inList == true ? boxMargin : 0
            return (top, bottom)
        case .body:
            return (lineBoxPadding, lineBoxPadding)
        }
    }
}

private struct PageRhythm: ViewModifier {
    let isActive: Bool
    let spacing: (top: CGFloat, bottom: CGFloat)

    func body(content: Content) -> some View {
        if isActive {
            content.padding(.top, rem(spacing.top)).padding(.bottom, rem(spacing.bottom))
        } else {
            content
        }
    }
}

// MARK: - MEETING NOTES VIEW METRICS
/// Local inset for a code block's text. The theme applies the window zoom when it reads a
/// length.
private enum MeetingNotesViewMetrics {
    static var codeBlockVerticalInset: CGFloat { rem(10) }
}
