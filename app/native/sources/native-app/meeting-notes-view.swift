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
    /// A narrow pane, such as the Meetings list detail pane, keeps the page type and tightens its
    /// tables and action rows so they fit its width.
    var compact = false
    /// The room above and below the document; nil keeps the 16 point default.
    var verticalInset: CGFloat? = nil
    /// False when a parent scroll view already carries the document, so the notes do not scroll twice.
    var scrolls = true
    @Environment(\.transcriberPageWidth) private var pageWidth

    /// The reading surface of the meeting page, as opposed to a compact preview pane.
    private var usesReadingSurface: Bool { alignsToPageEdge && !compact }

    private var bodyFont: Font {
        if usesReadingSurface { return TranscriberTheme.font(size: MeetingPageMetrics.bodySize) }
        return alignsToPageEdge ? TranscriberTheme.callout() : TranscriberTheme.reading()
    }
    private var strongBodyFont: Font {
        if usesReadingSurface { return TranscriberTheme.font(size: MeetingPageMetrics.bodySize, weight: .semibold) }
        return alignsToPageEdge ? TranscriberTheme.calloutSemibold()
            : TranscriberTheme.font(size: MeetingNotesRhythm.readingSize, weight: .semibold)
    }
    /// Code keeps the system monospaced face one step under the body text.
    private var codeFont: Font {
        TranscriberTheme.font(size: alignsToPageEdge && !usesReadingSurface
            ? MeetingNotesRhythm.compactCodeSize : MeetingNotesRhythm.codeSize, design: .monospaced)
    }
    private var bodyInk: Color {
        if usesReadingSurface { return TranscriberTheme.textSecondary }
        return alignsToPageEdge ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary
    }
    private var bodyLineSpacing: CGFloat {
        if usesReadingSurface { return rem(MeetingPageMetrics.bodyLineSpacing) }
        return rem(alignsToPageEdge ? MeetingNotesRhythm.wrappedLineSpacing : MeetingNotesRhythm.readingLineSpacing)
    }
    private var stackSpacing: CGFloat {
        usesReadingSurface ? TranscriberTheme.spacing8 : (alignsToPageEdge ? rem(MeetingNotesRhythm.stackSpacing) : TranscriberTheme.spacing4)
    }
    /// Where the text of a list item at `depth` starts: one marker column in for each level, as in the
    /// editor, so bullets, numbers and tasks share one text line.
    private func listTextColumn(depth: Int) -> CGFloat {
        listIndent(depth: depth) + NotesListSign.column
    }
    /// Where the marker column of an item at `depth` starts. A deep list keeps stepping in only so far,
    /// so a narrow pane keeps room for its text.
    private func listIndent(depth: Int) -> CGFloat {
        CGFloat(min(depth, TranscriberMarkdownLayout.maxIndentDepth)) * NotesListSign.column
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
        if scrolls {
            scrolling(document: document, structure: structure)
        } else {
            stacked(document: document, structure: structure)
        }
    }

    private func scrolling(document: MeetingNotesDocument, structure: MeetingNotesStructure) -> some View {
        let scrollBlock = scrollTargetBlock(in: document)
        return ScrollViewReader { proxy in
        ScrollView {
            stacked(document: document, structure: structure)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear { if let scrollBlock { proxy.scrollTo(scrollBlock, anchor: .center) } }
        .onChange(of: citationRange) { _, _ in
            if let block = citationBlock(in: document) { proxy.scrollTo(block, anchor: .center) }
        }
        .onChange(of: searchScrollRange) { _, _ in
            if let block = searchBlock(in: document) { proxy.scrollTo(block, anchor: .center) }
        }
        }
    }

    private func stacked(document: MeetingNotesDocument, structure: MeetingNotesStructure) -> some View {
        let citedBlock = citationBlock(in: document)
        return LazyVStack(alignment: .leading, spacing: usesReadingSurface ? 0 : stackSpacing) {
                // Off the page edge the blank lines inside a loose item are left out, so an item's
                // second paragraph sits as close to its item as two items sit. On a page the
                // rhythm already gives blank lines no room.
                ForEach(alignsToPageEdge ? document.allIndices : document.lists.drawnIndices(count: document.blocks.count),
                        id: \.self) { index in
                    if document.chapterLines.contains(index) {
                        EmptyView()
                    } else {
                        let located = document.blocks[index]
                        let followsDecision = !usesReadingSurface && drawsDecision(at: index, document, structure)
                            && drawsDecision(at: index - 1, document, structure)
                        let leadsDecision = !usesReadingSurface && drawsDecision(at: index, document, structure)
                            && drawsDecision(at: index + 1, document, structure)
                        let baseSpacing = usesReadingSurface
                            ? MeetingNotesRhythm.readingSpacing(at: index, kinds: document.kinds)
                            : MeetingNotesRhythm.joiningRows(document.spacings[index], follows: followsDecision,
                                                             leads: leadsDecision)
                        // A list straight under a heading keeps no list block margin above it in
                        // the compact preview, so it stands with the heading that names it.
                        let spacing = compact && document.kinds[index] == .list
                            && MeetingNotesRhythm.followsHeading(document.kinds, at: index)
                            ? (top: baseSpacing.top - MeetingNotesRhythm.listBlockTop, bottom: baseSpacing.bottom)
                            : baseSpacing
                        // In the compact preview a first decision or task row stands close under its
                        // heading, nearer its own words than the section above them.
                        let pullsUp = compact && MeetingNotesRhythm.followsHeading(document.kinds, at: index)
                            && (drawsDecision(at: index, document, structure)
                                || drawsTask(at: index, document, structure))
                        block(located, index: index, quietBlank: document.quietBlanks.contains(index),
                              structure: structure, document: document)
                            // A loose item that the next item follows straight after keeps a blank
                            // line's room below it, so it ends before the next item starts.
                            .padding(.bottom, !alignsToPageEdge && document.lists.heldEnds.contains(index)
                                     ? TranscriberTheme.spacing8 + stackSpacing : 0)
                            .modifier(PageRhythm(isActive: alignsToPageEdge, spacing: spacing))
                            // The stack's own gap goes too, so a row's words stand as far below
                            // the hairline over them as above the one under them.
                            .padding(.top, (followsDecision ? -stackSpacing : 0)
                                     + (pullsUp ? -TranscriberTheme.spacing8 : 0))
                            // The quote bar runs over the block's whole rhythm and on through the gap
                            // to a quoted block below, so a quote of several blocks reads as one bar.
                            .modifier(TranscriberMarkdownQuoteBars(
                                depth: located.quoteDepth, nextDepth: document.quoteDepth(after: index),
                                barWidth: rem(MeetingNotesRhythm.quoteBarWidth), inset: rem(MeetingNotesRhythm.quoteTextInset),
                                gap: stackSpacing, color: TranscriberTheme.borderStrong))
                            // A block an item holds, such as its second paragraph or its code, starts
                            // at the item's text column, so the item reads as one piece.
                            .padding(.leading, located.listDepth.map { listTextColumn(depth: $0) } ?? 0)
                            // A citation keeps its own block tint, never a search match treatment.
                            .background(index == citedBlock ? TranscriberTheme.surfaceSelected : Color.clear)
                            .id(index)
                    }
                }
                if let footer { footer.padding(.top, TranscriberTheme.spacing24) }
            }
            .frame(maxWidth: usesReadingSurface ? rem(MeetingPageMetrics.readingMaxWidth)
                   : (alignsToPageEdge ? .infinity : TranscriberTheme.readingWidth), alignment: .leading)
            .padding(.horizontal, alignsToPageEdge ? 0 : TranscriberFluidLength.pageGutter.points(width: pageWidth))
            .padding(.vertical, verticalInset.map { rem($0) } ?? TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, alignment: alignsToPageEdge ? .leading : .center)
            .textSelection(.enabled)
            // Links take the accent text on every surface the notes sit on, whatever the parent's tint.
            .tint(TranscriberTheme.accentText)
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
    private func block(_ located: TranscriberMarkdownLocatedBlock, index: Int, quietBlank: Bool,
                       structure: MeetingNotesStructure, document: MeetingNotesDocument) -> some View {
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
                decisionRow(decision, item: item)
            } else if located.quoteDepth == 0, let action = structure.action(forLine: located.lines.lowerBound) {
                actionRow(action, keepsEmptyColumns: Self.keepsEmptyColumns(in: structure))
                    .padding(.leading, listIndent(depth: item.depth))
            } else {
                // A checkbox inside a quote is quoted text, so it is drawn but not ticked.
                listItem(item, lineIndex: located.quoteDepth == 0 ? located.lines.lowerBound : nil,
                         ink: located.quoteDepth > 0 ? TranscriberTheme.textSecondary : bodyInk)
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

    private func drawsDecision(at index: Int, _ document: MeetingNotesDocument,
                               _ structure: MeetingNotesStructure) -> Bool {
        guard document.blocks.indices.contains(index) else { return false }
        let located = document.blocks[index]
        guard case .listItem = located.block, located.quoteDepth == 0 else { return false }
        return structure.decision(forLine: located.lines.lowerBound) != nil
    }

    private func drawsTask(at index: Int, _ document: MeetingNotesDocument,
                           _ structure: MeetingNotesStructure) -> Bool {
        guard document.blocks.indices.contains(index) else { return false }
        let located = document.blocks[index]
        guard case .listItem = located.block, located.quoteDepth == 0 else { return false }
        return structure.action(forLine: located.lines.lowerBound) != nil
    }

    /// Whether the task columns stand at all. They go only when no task in the document carries
    /// an owner or a date, so a mixed list keeps its rows aligned in their columns.
    static func keepsEmptyColumns(in structure: MeetingNotesStructure) -> Bool {
        structure.actions.contains { $0.owner != nil || $0.due != nil }
    }

    /// A decision keeps the mark its line is written with: a numbered one its number, as the editor
    /// counts it, and a bulleted one its bullet.
    private func decisionRow(_ decision: MeetingNotesStructure.Decision, item: TranscriberMarkdownListItem) -> some View {
        let time = decision.time
        let seek: (() -> Void)? = time.flatMap { value in
            guard let onSeekTime else { return nil }
            return { onSeekTime(value) }
        }
        return TranscriberDecisionRow(
            index: NotesListSign.label(Self.listMark(item.marker)),
            text: decision.text,
            time: time,
            highlightTerms: searchTerms,
            onSeek: seek
        )
        .padding(.leading, listIndent(depth: item.depth))
    }

    /// The sign an item is drawn with. A number is the one the parser counted on from the first.
    static func listMark(_ marker: TranscriberMarkdownListItem.Marker) -> NotesListSign.Mark {
        guard case .ordered(let written) = marker else { return .bullet }
        return .number(Int(written.prefix(while: \.isNumber)) ?? 1)
    }

    private func actionRow(_ action: MeetingNotesStructure.ActionItem, keepsEmptyColumns: Bool) -> some View {
        let line = action.line
        let toggle: (() -> Void)? = onToggleCheckbox.map { toggle in { toggle(line) } }
        return TranscriberActionItemRow(
            text: action.text,
            isDone: action.isDone,
            owner: action.owner,
            due: action.due,
            highlightTerms: searchTerms,
            onToggle: toggle,
            layout: compact ? .stacked : .columns,
            keepsEmptyColumns: keepsEmptyColumns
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

    /// - Parameter ink: The text's ink: the body ink, or inside a quote the quote's ink, so every block
    ///   of one quote reads in one ink.
    private func listItem(_ item: TranscriberMarkdownListItem, lineIndex: Int?, ink: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if case .task(let checked) = item.marker {
                // The box the editor draws, so a note's tick never wears a second face.
                if let toggle = onToggleCheckbox, let lineIndex {
                    // The glyph alone is the click target, so a drag across the row text still
                    // selects text instead of ticking a box on the way past.
                    Button {
                        toggle(lineIndex)
                    } label: {
                        NotesTickFace(isOn: checked)
                            .frame(minWidth: TranscriberTheme.controlHeight, minHeight: TranscriberTheme.controlHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(width: rem(NotesEditorMetrics.taskCheckboxSize), height: rem(NotesEditorMetrics.taskCheckboxSize))
                    .frame(width: NotesListSign.column, alignment: .leading)
                    .help(checked ? "Mark as not done" : "Mark as done")
                    .accessibilityLabel(checked ? "Mark as not done" : "Mark as done")
                } else {
                    NotesTickFace(isOn: checked)
                        .frame(width: NotesListSign.column, alignment: .leading)
                }
            } else {
                NotesListSign(mark: Self.listMark(item.marker))
            }
            // An empty item keeps a line of its own, so its row is as tall as the rows beside it
            // and its marker finds the text baseline.
            Text(highlightedInline(item.text.isEmpty ? "\u{00A0}" : item.text))
                .font(bodyFont)
                .foregroundStyle(ink)
                .lineSpacing(bodyLineSpacing)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, listIndent(depth: item.depth))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Code as written, never inline parsed. A long line scrolls sideways inside its box instead of
    /// widening the notes. The narrow preview pane scrolls no way but down, so there it wraps.
    private func codeBlock(_ code: String) -> some View {
        TranscriberMarkdownBox(surface: TranscriberTheme.backgroundRaised, edge: TranscriberTheme.listHairline,
                      cornerRadius: TranscriberTheme.cornerMedium, fadeWidth: rem(MeetingNotesRhythm.boxFadeWidth), fillsWidth: true) {
            Text(verbatim: code)
                .font(codeFont)
                .foregroundStyle(bodyInk)
                .lineSpacing(bodyLineSpacing)
                .fixedSize(horizontal: !compact, vertical: true)
                .padding(.horizontal, TranscriberTheme.spacing12)
                .padding(.vertical, MeetingNotesViewMetrics.codeBlockVerticalInset)
                // The box takes its scrolling copy when the ideal width does not fit, and the ideal
                // width of wrapping text is still its longest line, so a wrapping block asks for none.
                .frame(idealWidth: compact ? 0 : nil, maxWidth: compact ? .infinity : nil, alignment: .leading)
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
                                  minColumnWidth: Self.tableColumnMinWidth(compact: compact),
                                  longColumnFloor: compact ? rem(MeetingNotesRhythm.compactTableLongColumnFloor) : 0) {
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
            .font(onPage ? TranscriberTheme.calloutSemibold()
                  : TranscriberTheme.font(size: MeetingNotesRhythm.readingSize, weight: .semibold))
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
    /// The reading type, and the two steps of code under it and under the body of a narrow pane.
    static let readingSize: CGFloat = 16
    static let codeSize: CGFloat = 14
    static let compactCodeSize: CGFloat = 12
    static let readingLineSpacing: CGFloat = 5
    /// A quote is a 2 point bar with its text 12 points in, as a document's blockquote.
    static let quoteBarWidth: CGFloat = 2
    static let quoteTextInset: CGFloat = 12
    /// The widest a table cell grows before it wraps, on a page and in a narrow pane.
    static let tableCellMaxWidth: CGFloat = 280
    static let compactTableCellMaxWidth: CGFloat = 180
    static let tableCellHorizontalPadding: CGFloat = 10
    /// A narrow pane's cell padding, so four columns of short words fit its 294 point text width.
    static let compactTableCellHorizontalPadding: CGFloat = 6
    /// The narrowest a table column gets on a page before the table scrolls instead. A column
    /// whose longest word is wider keeps that word's width.
    static let tableColumnMinWidth: CGFloat = 72
    /// A narrow pane's floor, low enough that each column's longest word sets its width.
    static let compactTableColumnMinWidth: CGFloat = 40
    /// The least a narrow pane leaves the column of long text while a short column can give more.
    static let compactTableLongColumnFloor: CGFloat = 90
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

    /// Whether the block at `index` stands straight under a heading, past any blank lines.
    static func followsHeading(_ kinds: [Kind], at index: Int) -> Bool {
        guard kinds.indices.contains(index) else { return false }
        let previous = kinds[..<index].last { $0 != .blank }
        return previous == .heading || previous == .minorHeading
    }

    /// The room of a row that draws its own hairline, without the side that faces another such
    /// row, so only the row's own padding stands between its words and the line.
    static func joiningRows(_ spacing: (top: CGFloat, bottom: CGFloat), follows: Bool,
                            leads: Bool) -> (top: CGFloat, bottom: CGFloat) {
        (follows ? 0 : spacing.top, leads ? 0 : spacing.bottom)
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
