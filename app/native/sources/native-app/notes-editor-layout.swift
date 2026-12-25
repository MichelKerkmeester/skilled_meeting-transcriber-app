// ───────────────────────────────────────────────────────────────
// MODULE: Notes Editor Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Where things stand on the notes page: the room around each block, the place of the task chips,
// the handle and the floating bar, and the numbers of a list. Every function is pure, takes the
// scale it works in and returns scaled points, so each rule is checked without a window. None of
// them reads or changes how a note is stored.
import AppKit

enum NotesEditorLayout {
    /// The room above and below a block's text. The line spacing that the text system adds over the
    /// first line of a paragraph comes on top of `before`.
    struct Room: Equatable {
        var before: CGFloat = 0
        var after: CGFloat = 0
    }

    // MARK: - 1. ROOM AROUND A BLOCK

    /// Tasks and decisions are rows of a list: one height, and a rule under each.
    static func isRow(_ kind: NotesBlockKind) -> Bool {
        kind == .task || kind == .numberedList
    }

    /// The height the text system gives one line in a font: both halves rounded up to whole points.
    static func lineHeight(of font: NSFont) -> CGFloat {
        ceil(font.ascender) + ceil(-font.descender)
    }

    /// The space between a row's text and its edges. The capitals of a one-line row stand in its
    /// middle, level with its tick, its number and its chips.
    static func rowPadding(_ kind: NotesBlockKind, font: NSFont, metrics m: TranscriberMetrics = .live) -> (above: CGFloat, below: CGFloat) {
        let half = m.rem(kind == .task ? NotesEditorMetrics.taskRowHeight : NotesEditorMetrics.decisionRowHeight) / 2
        let underMiddle = ceil(-font.descender) + font.capHeight / 2
        return (above: half - (lineHeight(of: font) - underMiddle), below: half - underMiddle)
    }

    /// The room below a block that is no row.
    private static func trailing(_ kind: NotesBlockKind) -> CGFloat {
        switch kind {
        case .heading:
            return NotesEditorMetrics.headingGapAfter - NotesEditorMetrics.bodyLineSpacing
        case .bulletedList, .toggle:
            return NotesEditorMetrics.listGap
        case .opaque:
            return NotesEditorMetrics.sourceGap
        case .paragraph, .quote, .callout, .codeBlock, .divider:
            return NotesEditorMetrics.blockGap
        case .task, .numberedList:
            return 0
        }
    }

    /// The room of a block below the block before it. The gap before a heading counts the room the
    /// block above already leaves, so it is the same after a paragraph and after a list.
    static func room(for kind: NotesBlockKind, after previous: NotesBlockKind?, font: NSFont,
                     metrics m: TranscriberMetrics = .live) -> Room {
        if isRow(kind) {
            let padding = rowPadding(kind, font: font, metrics: m)
            return Room(before: max(padding.above - m.rem(NotesEditorMetrics.bodyLineSpacing), 0), after: padding.below)
        }
        var before: CGFloat = 0
        if let previous {
            if case .heading = kind {
                before = max(NotesEditorMetrics.headingGapBefore - trailing(previous), 0)
            } else if isRow(previous) {
                // A nested list under a task belongs to that task, so it keeps no room of its own
                // above it and the rows stand as one list.
                if !(previous == .task && kind == .opaque(.nestedList)) {
                    before = NotesEditorMetrics.blockGap
                }
            }
        }
        return Room(before: m.rem(before), after: m.rem(trailing(kind)))
    }

    /// The room a block takes once the page is planned. An empty paragraph is a line to type on, not
    /// a paragraph of its own: it keeps no room of its own, so blank lines between lines add one
    /// line each and never stack the gap of the blocks around them.
    static func plannedRoom(for block: NotesBlock, after previous: NotesBlockKind?, font: NSFont,
                            metrics m: TranscriberMetrics = .live) -> Room {
        if case .paragraph = block.kind,
           block.renderedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return Room(before: 0, after: 0)
        }
        return room(for: block.kind, after: previous, font: font, metrics: m)
    }

    // MARK: - 2. CHIPS OF A ROW

    /// Chips stand at the right of the text, or on a line of their own below it when the column
    /// leaves too little room for the words.
    enum ChipPlacement: Equatable { case trailing, below }

    static func textWidth(_ text: String, size: CGFloat, weight: NSFont.Weight = .medium,
                          metrics m: TranscriberMetrics = .live) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: AppFonts.font(size: TranscriberTheme.textSize(size, factor: m.factor), weight: weight)]).width)
    }

    static func timeChipWidth(_ time: String, metrics m: TranscriberMetrics = .live) -> CGFloat {
        m.rem(NotesEditorMetrics.timestampChipGlyphSize + 2 * NotesEditorMetrics.timestampChipPaddingX) + m.spacing4
            + textWidth(time, size: NotesEditorMetrics.timestampChipFontSize, metrics: m)
    }

    /// The width of a task's owner, due and time chips with the gaps between them. The time keeps
    /// its column when a task has a shorter one or none, as `TranscriberTaskChips` draws it. A list
    /// in which no task has a time passes `reservesTime` false, and its dates end on the edge.
    static func taskChipsWidth(time: String?, reservesTime: Bool = true, metrics m: TranscriberMetrics = .live) -> CGFloat {
        let gap = m.rem(NotesEditorMetrics.taskRowGap)
        let fixed = m.rem(NotesEditorMetrics.taskOwnerChipWidth + NotesEditorMetrics.taskDueChipWidth) + gap
        guard reservesTime || time != nil else { return fixed }
        let kept = timeChipWidth(TranscriberActionItemRowLogic.widestTime, metrics: m)
        return fixed + gap + max(kept, time.map { timeChipWidth($0, metrics: m) } ?? 0)
    }

    /// One place for the chips of every task, decided by the widest group, so the rows of a list
    /// never disagree.
    static func chipPlacement(columnWidth: CGFloat, times: [String?], metrics m: TranscriberMetrics = .live) -> ChipPlacement {
        let reservesTime = times.contains { $0 != nil }
        let widest = times.map { taskChipsWidth(time: $0, reservesTime: reservesTime, metrics: m) }.max() ?? 0
        let left = columnWidth - m.rem(NotesEditorMetrics.taskTextInset) - widest - m.spacing12
        return left < m.rem(NotesEditorMetrics.taskTextMinimumWidth) ? .below : .trailing
    }

    /// The height a line of chips below the text adds to its row.
    static func chipLineHeight(metrics m: TranscriberMetrics = .live) -> CGFloat {
        m.rem(NotesEditorMetrics.chipHeight) + m.spacing8
    }

    // MARK: - 3. HEADING AND NUMBERS

    static let taskHeadingTitle = "Action items"

    private static func isHeading(_ block: NotesBlock) -> Bool {
        if case .heading = block.kind { return true }
        return false
    }

    /// The heading that carries the count and the owner switch: the one named Action items above a
    /// task, or else the last heading before the first task.
    static func taskHeadingID(in blocks: [NotesBlock]) -> UUID? {
        guard let firstTask = blocks.firstIndex(where: { $0.kind == .task }) else { return nil }
        let named = blocks.indices.first { index in
            isHeading(blocks[index])
                && blocks[index].renderedText.trimmingCharacters(in: .whitespacesAndNewlines)
                    .caseInsensitiveCompare(taskHeadingTitle) == .orderedSame
                && blocks[(index + 1)...].prefix(while: { !isHeading($0) }).contains { $0.kind == .task }
        }
        return (named ?? blocks[..<firstTask].lastIndex(where: isHeading)).map { blocks[$0].id }
    }

    /// The block that the row for a new action item stands under: the last task below the heading
    /// that carries the count, up to the next heading. Lines indented under that task belong to it,
    /// so the row, and the item it adds, go below them.
    static func addRowBlockID(in blocks: [NotesBlock]) -> UUID? {
        let heading = taskHeadingID(in: blocks)
        guard let start = blocks.firstIndex(where: { $0.id == heading }).map({ $0 + 1 })
                ?? blocks.firstIndex(where: { $0.kind == .task }) else { return nil }
        let list = blocks[start...].prefix { !isHeading($0) }
        guard let last = list.lastIndex(where: { $0.kind == .task }) else { return nil }
        return (list[(last + 1)...].prefix(while: isIndentedSource).last ?? list[last]).id
    }

    /// Whether a block is source that is indented under the list item above it.
    private static func isIndentedSource(_ block: NotesBlock) -> Bool {
        guard case .opaque = block.kind else { return false }
        return block.source.first == " " || block.source.first == "\t"
    }

    /// Whether a block continues the numbered item above it: its source is indented under that
    /// item. A nested list is no continuation, because it stands as rows of its own.
    static func isContinuation(_ block: NotesBlock) -> Bool {
        guard block.source.first == " " || block.source.first == "\t" else { return false }
        if case .opaque(.nestedList) = block.kind { return false }
        return true
    }

    /// Where the rule of a numbered row stands, per numbered item: under the last indented
    /// continuation below it where it has one, and under the item itself where it has none. A
    /// rule under the item alone would cut it from the lines that belong to it.
    static func ruleTargets(in blocks: [NotesBlock]) -> [UUID: UUID] {
        var result: [UUID: UUID] = [:]
        for (index, block) in blocks.enumerated() where block.kind == .numberedList {
            result[block.id] = blocks[(index + 1)...].prefix(while: isContinuation).last?.id ?? block.id
        }
        return result
    }

    /// The width of the owner switch. It holds the longer of its two words, so a click moves nothing.
    static func taskOrderButtonWidth(metrics m: TranscriberMetrics = .live) -> CGFloat {
        let words = [NotesTaskOrder.byOwnerTitle, NotesTaskOrder.inOrderTitle]
        return (words.map { textWidth($0, size: NotesEditorMetrics.completionCountSize, metrics: m) }.max() ?? 0) + 2 * m.spacing8
    }

    /// The room the owner switch, the count and the meter take at the right of their heading.
    static func taskHeadingAccessoryWidth(progress: String, metrics m: TranscriberMetrics = .live) -> CGFloat {
        taskOrderButtonWidth(metrics: m) + m.spacing8
            + textWidth(progress, size: NotesEditorMetrics.completionCountSize, metrics: m)
            + m.spacing8 + m.rem(NotesEditorMetrics.completionMeterWidth)
    }

    /// Whether the switch, count and meter take a line of their own under their heading, because
    /// beside it they would leave the title too little room to stay on one line.
    static func taskHeadingAccessoryStandsBelow(columnWidth: CGFloat, progress: String,
                                                metrics m: TranscriberMetrics = .live) -> Bool {
        columnWidth - taskHeadingAccessoryWidth(progress: progress, metrics: m) - m.spacing4
            < m.rem(NotesEditorMetrics.taskTextMinimumWidth)
    }

    /// The number each numbered line shows. A list counts on from its first number, as a reader of
    /// Markdown sees it, also when every line is written as 1. Indented lines between two items
    /// belong to the item above and do not end the list.
    static func numbers(in blocks: [NotesBlock]) -> [UUID: Int] {
        var result: [UUID: Int] = [:]
        var next: Int?
        var sign: Character?
        for block in blocks {
            switch block.kind {
            case .numberedList:
                var own = 1
                var delimiter: Character = "."
                if case .numbered(let value, let mark) = block.listMarker { (own, delimiter) = (value, mark) }
                let number = delimiter == sign ? (next ?? own) : own
                result[block.id] = number
                (next, sign) = (number + 1, delimiter)
            case .opaque where isIndentedSource(block):
                break
            default:
                (next, sign) = (nil, nil)
            }
        }
        return result
    }

    /// The blocks of the note without its action items and their heading, above and below them. They
    /// are only read, the document stays as it is.
    static func blocksAroundTasks(shown: [NotesBlock]) -> (above: [NotesBlock], below: [NotesBlock]) {
        let heading = taskHeadingID(in: shown)
        let split = shown.firstIndex { $0.id == heading } ?? shown.firstIndex { $0.kind == .task } ?? shown.endIndex
        func rest(_ blocks: ArraySlice<NotesBlock>) -> [NotesBlock] {
            blocks.filter { $0.kind != .task && $0.id != heading }
        }
        return (rest(shown[..<split]), rest(shown[split...]))
    }

    // MARK: - 4. BLOCKS SHOWN AS MARKDOWN

    /// Whether a block the editor keeps as its source is shown drawn while the caret is elsewhere.
    /// Raw HTML stays as it is written, because nothing in the app draws it.
    static func isDrawn(_ block: NotesBlock) -> Bool {
        guard case .opaque(let reason) = block.kind, reason != .rawHTML else { return false }
        return !block.sourceLines.isBlankText
    }

    /// The height a drawn block takes before it was measured.
    static func drawnHeightEstimate(lineCount: Int, metrics m: TranscriberMetrics = .live) -> CGFloat {
        CGFloat(max(lineCount, 1)) * m.rem(NotesEditorMetrics.bodyLineHeight)
    }

    // MARK: - 5. HANDLE, BAR AND CARD

    /// The columns the slash menu draws in a panel `panelWidth` unzoomed points wide: both where each
    /// holds its longest label whole, else one list in the same order.
    static func slashColumns(_ columns: [[TranscriberActionSection]], panelWidth: CGFloat) -> [[TranscriberActionSection]] {
        let marked = columns.map { $0.map(markingText) }
        return panelWidth >= NotesEditorMetrics.slashTwoColumnWidth ? marked : [marked.flatMap { $0 }]
    }

    /// The Text row wears the icon it wears under Turn into, so its word stands on the same line as
    /// the words of the other icon rows. A heading has its mark in its title.
    private static func markingText(_ section: TranscriberActionSection) -> TranscriberActionSection {
        var section = section
        section.actions = section.actions.map { row in
            var row = row
            if row.id == "slash-text" { row.symbol = NotesToolbarBlockType.text.symbol ?? "" }
            return row
        }
        return section
    }

    /// Whether the margin holds the whole handle. Below that only the grip is drawn, and the block
    /// menu starts with Insert below.
    static func showsInsertHandle(margin: CGFloat, metrics m: TranscriberMetrics = .live) -> Bool {
        margin >= m.rem(NotesEditorMetrics.handleFullMargin)
    }

    /// The block under the pointer: the frame that holds its height, or the nearest frame while the
    /// pointer crosses the room between two blocks, so the handle stays on the line under the
    /// pointer on the way from the text into the margin. Above the first frame and below the last
    /// there is no block, and no frames means no block either. A tie goes to the upper block.
    static func blockUnderPointer(_ y: CGFloat, over frames: [UUID: CGRect]) -> UUID? {
        guard let lowest = frames.values.map(\.minY).min(), let highest = frames.values.map(\.maxY).max(),
              y >= lowest, y <= highest else { return nil }
        if let inside = frames.first(where: { $0.value.minY <= y && y <= $0.value.maxY }) {
            return inside.key
        }
        func distance(_ frame: CGRect) -> CGFloat {
            y < frame.minY ? frame.minY - y : y - frame.maxY
        }
        return frames.min { lhs, rhs in
            let dl = distance(lhs.value), dr = distance(rhs.value)
            return dl == dr ? lhs.value.minY < rhs.value.minY : dl < dr
        }?.key
    }

    /// The block that holds the line of words right under a selection: the block of the selection when
    /// more of its lines follow, else the next one. Nil where no words end that close.
    static func lineUnder(_ selection: CGRect, blocks: [CGRect], metrics m: TranscriberMetrics = .live) -> CGRect? {
        let start = selection.maxY + m.rem(NotesEditorMetrics.barLineSlack)
        return blocks.filter { $0.maxY > start }
            .min { $0.maxY < $1.maxY }
            .flatMap { $0.maxY - selection.maxY <= m.rem(NotesEditorMetrics.barClearReach) ? $0 : nil }
    }

    /// The top of the floating bar: above the selection as long as it stays under the page's top
    /// edge, which lies one top gap above the first line, and else below it. Below, it also clears
    /// `nextRow`, the line of words right under the selection, so it hides none.
    static func barTop(selection: CGRect, topGap: CGFloat = NotesEditorMetrics.documentTopGap,
                       height: CGFloat = NotesEditorMetrics.toolbarHeight, pageHeight: CGFloat? = nil,
                       nextRow: CGRect? = nil, metrics m: TranscriberMetrics = .live) -> CGFloat {
        let gap = m.rem(NotesEditorMetrics.toolbarSelectionGap)
        let above = selection.minY - m.rem(height) - gap
        if above >= -m.rem(topGap) { return above }
        let below = max(selection.maxY, nextRow?.maxY ?? selection.maxY) + gap
        // A selection taller than the page has no room on either side, and the bar then stays in sight.
        return pageHeight.map { max(min(below, $0 - m.rem(height)), -m.rem(topGap)) } ?? below
    }

    /// Whether the column holds the bar with its row of writing skills. In a narrower one the bar has
    /// one row, and the skills lead its More formatting panel.
    static func showsSkillRow(columnWidth: CGFloat, metrics m: TranscriberMetrics = .live) -> Bool {
        columnWidth >= m.rem(NotesEditorMetrics.selectionBubbleWidth)
    }

    /// The card of a suggestion ends on the right edge of the column and starts one step in.
    static func suggestionCardWidth(columnWidth: CGFloat, metrics m: TranscriberMetrics = .live) -> CGFloat {
        max(columnWidth - m.rem(NotesEditorMetrics.suggestionCardInset), 0)
    }

    /// The card of a lifted block starts one step in and runs to the right edge of the column, so no
    /// chip of the row beneath shows beside it.
    static func dragCardWidth(columnWidth: CGFloat, metrics m: TranscriberMetrics = .live) -> CGFloat {
        max(columnWidth - m.rem(NotesEditorMetrics.dragPreviewInset), 0)
    }

    /// How far before the right edge of the column a line of running text ends.
    static func proseTail(columnWidth: CGFloat, metrics m: TranscriberMetrics = .live) -> CGFloat {
        max(columnWidth - m.rem(NotesEditorMetrics.proseWidth), 0)
    }

    /// A positive tail indent counts from the leading edge. At the prose width it keeps the same
    /// line ends when the column grows, and a narrower column keeps its full width.
    static func proseTailIndent(columnWidth: CGFloat, metrics m: TranscriberMetrics = .live) -> CGFloat {
        let proseWidth = m.rem(NotesEditorMetrics.proseWidth)
        return columnWidth > proseWidth ? proseWidth : 0
    }
}

/// Whether the action items of a note stand in their own order or by owner, kept on this Mac.
enum NotesTaskOrder {
    static let storageKey = "notes.groupsTasksByOwner"
    static let byOwnerTitle = "By owner"
    static let inOrderTitle = "In order"

    /// Whether a note opens by owner. A note opened from a search or a citation shows its own order,
    /// because only that one marks the words that were found.
    static func opensByOwner(remembered: Bool, hasTasks: Bool, searchTerms: [String], citationBlockID: UUID?) -> Bool {
        remembered && hasTasks && searchTerms.isEmpty && citationBlockID == nil
    }
}
