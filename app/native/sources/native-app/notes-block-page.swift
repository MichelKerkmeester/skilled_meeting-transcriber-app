// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Page
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

enum NotesBlockPresentation: Equatable, Sendable {
    /// The spike and parser view, drawing each block's Markdown source with markers visible.
    case source
    /// The real editor view: inline delimiters hidden, block markers drawn as overlays.
    case rendered
}

/// One replacement in the text of the page. Several of them count each in the text the ones before
/// it left.
struct NotesTextChange: Equatable, Sendable {
    let range: NSRange
    let insertedText: String
}

/// What the notes editor holds, without a view: the document, the text the page shows and the place
/// of each block in it. Typing and commands both change the notes through this one value, so the
/// rules that keep every word are checked without a window. The text view only draws it.
struct NotesBlockPage: Equatable, Sendable {
    private(set) var document: NotesBlockDocument
    let presentation: NotesBlockPresentation
    /// The text the block ranges are measured in, which the next edit is read against.
    private(set) var shownText = ""
    private(set) var blockRanges: [UUID: NSRange] = [:]
    /// The chapter lines the last outside load held. Only these can stay out of the text, so a line
    /// typed or pasted with a leading clock never vanishes while it is being edited.
    private let loadedChapterIDs: Set<UUID>
    /// Whether those lines stay out of the text. That is right only where the context rail lists
    /// them. Anywhere else the line would be out of sight and out of reach.
    private(set) var hidesChapterLines: Bool
    /// Whether the first text in an empty document keeps the bytes it brought. A layout is stored
    /// text a model follows, so an edit there adds no line ending the text did not bring.
    var firstTextKeepsItsOwnEnding = false

    init(document: NotesBlockDocument, presentation: NotesBlockPresentation, hidesChapterLines: Bool = true) {
        self.document = document
        self.presentation = presentation
        self.hidesChapterLines = hidesChapterLines
        loadedChapterIDs = Set(document.blocks.filter(\.isChapterMarker).map(\.id))
        show(document)
    }

    // MARK: - 1. WHAT THE PAGE SHOWS

    /// Takes a document as the notes and measures the text the page shows for it.
    mutating func show(_ newDocument: NotesBlockDocument) {
        document = newDocument
        blockRanges = [:]
        var pieces: [String] = []
        var location = 0
        for block in visibleBlocks {
            let piece = displayText(for: block)
            blockRanges[block.id] = NSRange(location: location, length: piece.utf16.count)
            location += piece.utf16.count + 1
            pieces.append(piece)
        }
        shownText = pieces.joined(separator: "\n")
    }

    /// The blocks the page shows, in order.
    var visibleBlocks: [NotesBlock] {
        switch presentation {
        case .source: return document.blocks
        case .rendered: return document.blocks.filter { !isHidden($0) }
        }
    }

    /// A chapter line that was changed while it was in view, and is none any more, stays in view.
    private func isHidden(_ block: NotesBlock) -> Bool {
        // A chapter line with more lines below it holds typed text, which must stay in sight.
        hidesChapterLines && loadedChapterIDs.contains(block.id) && block.isChapterMarker && !block.renderedText.contains("\n")
    }

    /// Whether the text on the page is no longer the text the document draws. Typing that completes a
    /// mark or joins two blocks leaves the two apart, and the page has to be shown again then.
    private var isOutOfDate: Bool {
        presentation == .rendered && !visibleBlocks.map { displayText(for: $0) }.joined(separator: "\n").isIdentical(to: shownText)
    }

    func displayText(for block: NotesBlock) -> String {
        switch presentation {
        case .source:
            return block.displayText
        case .rendered:
            return block.kind == .divider ? block.displayText : block.renderedText
        }
    }

    func block(at location: Int) -> NotesBlock? {
        let sorted = document.blocks.compactMap { block -> (NotesBlock, NSRange)? in
            guard let range = blockRanges[block.id] else { return nil }
            return (block, range)
        }.sorted { $0.1.location < $1.1.location }
        for (block, range) in sorted {
            if location >= range.location, location <= NSMaxRange(range) {
                return block
            }
        }
        return sorted.last?.0
    }

    /// The block a selection starts in and the part of the block it covers.
    func selectedPart(_ selection: NSRange) -> (block: NotesBlock, range: NSRange, selection: NSRange)? {
        guard let block = block(at: selection.location), let range = blockRanges[block.id] else { return nil }
        let offset = min(max(0, selection.location - range.location), range.length)
        let length = min(max(0, selection.length), range.length - offset)
        return (block, range, NSRange(location: offset, length: length))
    }

    /// The selection inside the text, with its ends beside whole characters, so the next key never
    /// lands in the middle of an emoji.
    func clamped(_ selection: NSRange) -> NSRange {
        let text = shownText as NSString
        func place(_ location: Int) -> Int {
            let place = min(max(0, location), text.length)
            return place < text.length ? text.rangeOfComposedCharacterSequence(at: place).location : place
        }
        let start = place(selection.location)
        return NSRange(location: start, length: max(0, place(selection.location + max(0, selection.length)) - start))
    }

    /// The place behind the last character of a block.
    private func end(ofBlock id: UUID) -> NSRange? {
        blockRanges[id].map { NSRange(location: NSMaxRange($0), length: 0) }
    }

    /// The place behind the last character of a line, counted from the first line of a block.
    private func end(ofLine line: Int, inBlock id: UUID) -> NSRange? {
        guard var place = blockRanges[id]?.location else { return nil }
        let text = shownText as NSString
        func lineBreak() -> NSRange { text.range(of: "\n", options: .literal, range: NSRange(location: place, length: text.length - place)) }
        for _ in 0..<line {
            let next = lineBreak()
            guard next.location != NSNotFound else { break }
            place = NSMaxRange(next)
        }
        let end = lineBreak().location
        return NSRange(location: end == NSNotFound ? text.length : end, length: 0)
    }

    /// A place in the text, held by its block so it survives a redraw that changes characters.
    struct TextPosition: Equatable {
        let blockID: UUID
        /// The block's text on each side of the place, as it stood before the redraw.
        let before: String
        let after: String
    }

    func textPosition(at location: Int) -> TextPosition? {
        guard let block = block(at: location), let range = blockRanges[block.id] else { return nil }
        let string = shownText as NSString
        let end = min(NSMaxRange(range), string.length)
        let split = min(max(location, range.location), end)
        return TextPosition(blockID: block.id,
                            before: string.substring(with: NSRange(location: min(range.location, end), length: split - min(range.location, end))),
                            after: string.substring(with: NSRange(location: split, length: end - split)))
    }

    /// Where a place sits in the text on screen now. The text before it holds the place when it
    /// still shows as it was. Otherwise the signs of a mark left the page, and the place is behind
    /// as much of the text before it as still shows. When other text joined the block as well, the
    /// text after the place is matched from the block's end.
    func location(of position: TextPosition) -> Int? {
        guard let range = blockRanges[position.blockID] else { return nil }
        let drawn = Array((shownText as NSString).substring(with: range).utf16)
        let before = Array(position.before.utf16)
        guard !drawn.starts(with: before) else { return range.location + before.count }
        var shown = 0
        for unit in before where shown < drawn.count && drawn[shown] == unit { shown += 1 }
        var end = shown
        for unit in position.after.utf16 where end < drawn.count && drawn[end] == unit { end += 1 }
        if end == drawn.count { return range.location + shown }
        var offset = drawn.count
        for unit in position.after.utf16.reversed() where offset > 0 && drawn[offset - 1] == unit { offset -= 1 }
        return range.location + offset
    }

    /// Shows a document in place of the text and returns where the selection sits now, by block and
    /// characters rather than by position.
    mutating func redraw(_ newDocument: NotesBlockDocument, keeping selection: NSRange) -> NSRange {
        let start = textPosition(at: selection.location)
        let end = selection.length > 0 ? textPosition(at: NSMaxRange(selection)) : nil
        show(newDocument)
        guard let start, let lower = location(of: start) else { return clamped(selection) }
        let upper = end.flatMap { location(of: $0) } ?? lower
        return clamped(NSRange(location: lower, length: max(0, upper - lower)))
    }

    /// Takes the chapter lines out of the text or puts them back, and returns where the selection
    /// sits now. The notes stay as they are.
    mutating func setHidesChapterLines(_ hides: Bool, keeping selection: NSRange) -> NSRange {
        guard hides != hidesChapterLines else { return selection }
        hidesChapterLines = hides
        return redraw(document, keeping: selection)
    }

    // MARK: - 2. COMMANDS

    /// Runs one command as one edit. Returns nil, with the page as it was, when it changes nothing
    /// that is saved. Otherwise the selection after it, and the block it added if it added one.
    mutating func perform(_ command: NotesBlockCommand, selection: NSRange) -> (selection: NSRange, addedID: UUID?)? {
        if let target = command.lineTarget { return performOnLines(command, target: target, selection: selection).map { ($0, nil) } }
        let shown = shownText
        let known = Set(document.blocks.map(\.id))
        let parts = selectedParts(selection)
        // Typing goes on behind an inserted time, at the end of the line that got it.
        var timeLine: (id: UUID, line: Int)?
        if case .insertTimestamp(let id, _, let caret) = command, let block = document.blocks.first(where: { $0.id == id }), block.isText {
            timeLine = (id, block.line(at: caret))
        }
        let caretID = selection.length == 0 ? block(at: selection.location)?.id : nil
        guard let moved = edit(selection: selection, { command.applied(to: $0, selectedParts: parts) }) else { return nil }
        let addedID = document.blocks.first { !known.contains($0.id) }?.id
        switch command {
        // A divider holds no text. A letter typed behind its dashes would undo it, so typing goes on below.
        case .insertBlock(.block(.divider), let id, _, _):
            return (goBelowDivider(addedID ?? id) ?? moved, addedID)
        case .turnInto(let id, .divider) where id == caretID:
            return (goBelowDivider(id) ?? moved, addedID)
        // Marks change no text on the page, so the same places are still selected.
        case .mark, .link: return (shownText == shown ? selection : moved, nil)
        // A choice on an empty line fills that line and adds no block, so typing goes on behind it too.
        case .insertBlock(_, let id, _, _), .addLine(let id, _): return (end(ofBlock: addedID ?? id) ?? moved, addedID)
        case .addTask: return (addedID.flatMap { end(ofBlock: $0) } ?? moved, addedID)
        case .insertTimestamp:
            let end = timeLine.map { self.end(ofLine: $0.line, inBlock: $0.id) } ?? addedID.flatMap { self.end(ofBlock: $0) }
            return (end ?? moved, nil)
        case .turnSelectionInto, .makeActionItem, .turnInto, .toggleTask, .setOwner, .setDueDate, .duplicate, .delete, .move, .dropTask,
             .color, .addAnchor, .acceptSuggestion, .editText:
            return (moved, nil)
        }
    }

    /// Runs a command on the lines the selection touches, as one edit. Nil, with the page as it was, when
    /// it changes nothing that is saved.
    private mutating func performOnLines(_ command: NotesBlockCommand, target: NotesBlockTypeTarget, selection: NSRange) -> NSRange? {
        var next = self
        let ids = next.takeLines(at: selection, for: target)
        let start = next.textPosition(at: selection.location)
        let end = next.textPosition(at: NSMaxRange(selection))
        let parts = ids.map { (id: $0, range: NSRange(location: 0, length: 0)) }
        guard let moved = next.edit(selection: selection, { command.applied(to: $0, selectedParts: parts) }) else { return nil }
        let isSameText = next.shownText.isIdentical(to: shownText)
        self = next
        if case .makeActionItem = command, let last = ids.last.flatMap({ self.end(ofBlock: $0) }) { return last }
        // A divider holds no text, so typing goes on below one that took the line with the caret.
        if target == .divider, selection.length == 0, let below = ids.last.flatMap({ goBelowDivider($0) }) { return below }
        if isSameText { return selection }
        guard let lower = start.flatMap({ location(of: $0) }), let upper = end.flatMap({ location(of: $0) }) else { return moved }
        return clamped(NSRange(location: lower, length: max(0, upper - lower)))
    }

    /// The blocks that hold the lines a selection touches, or the line with the caret. Lines that share
    /// a block with others come to stand alone first, so a command changes them and nothing else. The
    /// text on the page stays the same. In a selection of several blocks, tables, code, toggles and
    /// dividers stay what they are.
    private mutating func takeLines(at selection: NSRange, for target: NotesBlockTypeTarget) -> [UUID] {
        guard let first = block(at: selection.location) else { return [] }
        let touched = visibleBlocks.filter { !touchedLines(of: $0, by: selection).isEmpty }
        var chosen = touched.count > 1 ? touched.filter(\.isText) : touched
        if chosen.isEmpty { chosen = [touched.first ?? first] }
        // One divider goes below all of the lines.
        if target == .divider { chosen = chosen.suffix(1) }
        return chosen.flatMap { splittingOffLines(of: $0, at: selection, for: target) }
    }

    /// The lines of a block with text that is selected, counted from its first line.
    private func touchedLines(of block: NotesBlock, by selection: NSRange) -> [Int] {
        guard var location = blockRanges[block.id]?.location else { return [] }
        return displayText(for: block).components(separatedBy: "\n").enumerated().compactMap { index, line in
            let range = NSRange(location: location, length: line.utf16.count)
            location += range.length + 1
            return !line.isBlankText && NSIntersectionRange(range, selection).length > 0 ? index : nil
        }
    }

    /// Puts the touched lines of a block in blocks of their own and returns those. A heading, a list item
    /// and a to-do hold one line, so each line gets its own block, also out of a quote or code. Other
    /// kinds take the lines of plain text together, and change a quote or code as a whole.
    private mutating func splittingOffLines(of block: NotesBlock, at selection: NSRange, for target: NotesBlockTypeTarget) -> [UUID] {
        switch block.kind {
        case .paragraph, .opaque(.unmodeledInline): if target == .text { return [block.id] }
        case .quote, .callout, .codeBlock: if !target.holdsOneLine { return [block.id] }
        case .heading, .bulletedList, .numberedList, .task, .toggle, .divider, .opaque: return [block.id]
        }
        guard presentation == .rendered, let range = blockRanges[block.id], let index = document.blockIndex(id: block.id) else { return [block.id] }
        let display = displayText(for: block)
        let lines = display.components(separatedBy: "\n")
        var touched = touchedLines(of: block, by: selection)
        if touched.isEmpty { touched = [min(block.line(at: selection.location - range.location), lines.count - 1)] }
        let first = touched[0], last = touched[touched.count - 1]
        let groups: [ClosedRange<Int>]
        if target.holdsOneLine {
            groups = touched.map { $0...$0 }
        } else if target == .divider, !lines[last].isBlankText {
            groups = [0...last]
        } else {
            groups = [first...last]
        }
        // Every group and every run of lines beside one becomes a block.
        var runs: [(lines: ClosedRange<Int>, isTouched: Bool)] = []
        var next = 0
        for group in groups {
            if next < group.lowerBound { runs.append((next...(group.lowerBound - 1), false)) }
            runs.append((group, true))
            next = group.upperBound + 1
        }
        if next < lines.count { runs.append((next...(lines.count - 1), false)) }
        guard runs.count > 1 else { return [block.id] }
        var location = 0
        let segments = runs.map { run -> (range: NSRange, isDivider: Bool) in
            let length = lines[run.lines].joined(separator: "\n").utf16.count
            defer { location += length + 1 }
            return (NSRange(location: location, length: length), false)
        }
        let pieces = splitting(block, showing: display, content: marks(of: block), into: segments).map(\.block)
        var split = document
        split.blocks.replaceSubrange(index...index, with: pieces)
        split.gaps.insert(contentsOf: Array(repeating: "", count: pieces.count - 1), at: index)
        let whole = self
        show(split)
        guard shownText.isIdentical(to: whole.shownText) else {
            self = whole
            return [block.id]
        }
        return zip(pieces, runs).filter(\.1.isTouched).map(\.0.id)
    }

    /// The empty line below a divider, made in the way Return makes one when the next line is not empty.
    /// Nil for a block that is no divider.
    private mutating func goBelowDivider(_ id: UUID) -> NSRange? {
        guard document.blocks.first(where: { $0.id == id })?.kind == .divider, let end = end(ofBlock: id) else { return nil }
        let below = NSRange(location: end.location + 1, length: 0)
        if visibleBlocks.contains(where: { blockRanges[$0.id] == below && $0.kind == .paragraph }) { return below }
        let text = (shownText as NSString).replacingCharacters(in: end, with: "\n")
        return takeEdit(text, changes: [NotesTextChange(range: end, insertedText: "\n")], selection: below).selection
    }

    /// The last block, when a new line in it would be more of its own text. A line for text that has to
    /// stand below the notes needs a block of its own then.
    var lastBlockKeepingLines: UUID? {
        guard let last = document.blocks.last else { return nil }
        switch last.kind {
        case .quote, .callout, .codeBlock, .toggle, .opaque: return last.id
        case .paragraph, .heading, .bulletedList, .numberedList, .task, .divider: return nil
        }
    }

    /// Runs one edit of the whole document. Every command goes through here, and `settled` brings what
    /// it changed into the form that saves and loads back as itself.
    mutating func edit(selection: NSRange, _ transform: (NotesBlockDocument) -> NotesBlockDocument) -> NSRange? {
        let old = document
        let anchor = presentation == .rendered ? selectedPart(selection) : nil
        let (new, pieces) = transform(old).settled(from: old)
        guard new.serialized() != old.serialized() else { return nil }
        show(new)
        // The selection stays at its characters, counted from the first block the old one became.
        guard let anchor, let first = blockRanges[anchor.block.id] else { return clamped(selection) }
        let end = (pieces[anchor.block.id] ?? []).compactMap { blockRanges[$0].map(NSMaxRange) }.max() ?? NSMaxRange(first)
        let start = min(first.location + anchor.selection.location, end)
        return clamped(NSRange(location: start, length: min(anchor.selection.length, end - start)))
    }

    /// The part of each block a selection covers, in places of the block's full text.
    private func selectedParts(_ selection: NSRange) -> [(id: UUID, range: NSRange)] {
        visibleBlocks.compactMap { block in
            guard let range = blockRanges[block.id] else { return nil }
            let selected = NSIntersectionRange(range, selection)
            guard selected.length > 0 else { return nil }
            return (block.id, block.plainRange(forDrawn: NSRange(location: selected.location - range.location, length: selected.length)))
        }
    }

    /// Whether all of the selected text has a mark, so the bar shows what a press would take off.
    func hasMark(_ mark: NotesInlineStyle, selection: NSRange) -> Bool {
        NotesBlockInteractions.hasMark(mark, in: document, parts: selectedParts(selection))
    }

    // MARK: - 3. TEXT EDITS

    /// The page's text uses line feeds alone, and the document writes its own line ending back. Null
    /// characters stay out of the notes, whichever way the text comes in.
    static func normalizedLineEndings(_ text: String) -> String {
        text.droppingNullCharacters.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
    }

    /// Takes what an edit left in the text view into the notes. Returns where the selection sits now,
    /// and whether the text view has to draw the page again, because the edit changed which blocks
    /// there are, their kinds or the text they show. `slashBlockID` is the line that asks for the
    /// slash menu, if the edit typed a slash there. One that a deletion leaves behind asks for nothing.
    mutating func takeEdit(_ newText: String, changes: [NotesTextChange]?,
                           selection: NSRange) -> (selection: NSRange, needsDrawing: Bool, slashBlockID: UUID?) {
        let isSlashTyped = changes?.last.map { $0.insertedText.hasSuffix("/") } ?? (newText.utf16.count > shownText.utf16.count)
        var (start, needsDrawing) = takeWholeText(newText, changes: changes, selection: selection)
        let blockCount = document.blocks.count
        let slashBlockID = isSlashTyped ? takeSlashLine(at: start) : nil
        if document.blocks.count != blockCount { needsDrawing = true }
        return (start, needsDrawing, slashBlockID)
    }

    private mutating func takeWholeText(_ newText: String, changes: [NotesTextChange]?,
                                        selection: NSRange) -> (selection: NSRange, needsDrawing: Bool) {
        let previous = document.blocks
        var text = newText
        text.makeContiguousUTF8()
        let start = takeText(text, changes: changes, selection: selection)
        let blocksChanged = previous.map(\.id) != document.blocks.map(\.id) || previous.map(\.kind) != document.blocks.map(\.kind)
        if blocksChanged || isOutOfDate { return (redraw(document, keeping: start), true) }
        return (start, !shownText.isIdentical(to: text))
    }

    /// The block of a line that holds a slash alone, with the caret behind it. Below other text of
    /// one block the line becomes a paragraph of its own first, so a command replaces that line and
    /// nothing else. Nil when the notes would save as something else then. A quote, code and a
    /// toggle keep their lines, because a slash in them is their text.
    private mutating func takeSlashLine(at selection: NSRange) -> UUID? {
        guard selection.length == 0, let (block, _, place) = selectedPart(selection), place.location > 0 else { return nil }
        let display = displayText(for: block)
        if display == "/" { return block.showsSlash() ? block.id : nil }
        let text = display as NSString
        let line = NSRange(location: place.location - 1, length: 1)
        guard presentation == .rendered, text.character(at: line.location) == 47,
              line.location == 0 || text.character(at: line.location - 1) == 10,
              NSMaxRange(line) == text.length || text.character(at: NSMaxRange(line)) == 10 else { return nil }
        switch block.kind {
        case .paragraph, .opaque: break
        case .heading, .bulletedList, .numberedList, .task: if line.location == 0 { return nil }
        case .quote, .callout, .codeBlock, .toggle, .divider: return nil
        }
        let content = marks(of: block)
        // A slash that is a link or the target of a block link holds more than its sign.
        let own = Self.part(of: content ?? Self.plainContent(display), in: line)
        guard own.anchors.isEmpty, !own.runs.contains(where: { $0.link != nil }) else { return nil }
        var segments = [(range: line, isDivider: false)]
        if line.location > 0 { segments.insert((NSRange(location: 0, length: line.location - 1), false), at: 0) }
        if NSMaxRange(line) < text.length {
            segments.append((NSRange(location: NSMaxRange(line) + 1, length: text.length - NSMaxRange(line) - 1), false))
        }
        guard let index = document.blockIndex(id: block.id) else { return nil }
        let pieces = splitting(block, showing: display, content: content, into: segments).map(\.block)
        var split = self
        split.replaceBlocks(index...index, head: pieces, hidden: [], tail: [], isLineRemoved: false)
        split.show(split.document)
        guard split.shownText.isIdentical(to: shownText), split.document.serialized() == document.serialized() else { return nil }
        self = split
        return pieces[line.location > 0 ? 1 : 0].id
    }

    /// What was typed behind the text a block showed, while the caret stands behind it. Nil once the
    /// caret is anywhere else or that text changed. An open slash menu follows its line with this.
    func typedText(after opening: String, in blockID: UUID, selection: NSRange) -> String? {
        guard let range = blockRanges[blockID], selection == NSRange(location: NSMaxRange(range), length: 0) else { return nil }
        let text = (shownText as NSString).substring(with: range)
        return text.hasPrefix(opening) ? String(text.dropFirst(opening.count)) : nil
    }

    /// Reads what an edit did to the text into the blocks it touched. Every other block keeps its
    /// source, its kind and its metadata as they are.
    private mutating func takeText(_ newText: String, changes: [NotesTextChange]?, selection: NSRange) -> NSRange {
        var text = newText
        var selection = selection
        // Notes add a line ending to their first text; a layout keeps the bytes the text brought.
        let firstEnding = firstTextKeepsItsOwnEnding && !text.endsWithLineFeed ? "" : document.lineEnding
        addParagraphForFirstText(length: text.utf16.count, ending: firstEnding)
        if let changes, let last = changes.last, changes.count > 1, let placed = Self.placed(changes, from: shownText, to: text) {
            // The caret stands in or behind the change that was made last, and is held by the text
            // around it when the page shows other signs now.
            let offset = min(max(0, selection.location - last.range.location), last.insertedText.utf16.count)
            let length = min(selection.length, last.insertedText.utf16.count - offset)
            let ending = (text as NSString).length - last.range.location - offset
            takeChanges(placed.map { NotesTextChange(range: $0.range, insertedText: $0.insertedText.droppingNullCharacters) })
            if shownText.isIdentical(to: text) { return NSRange(location: last.range.location + offset, length: length) }
            return clamped(NSRange(location: max(0, shownText.utf16.count - ending), length: length))
        }
        if var edit = Self.textEdit(from: shownText as NSString, to: text as NSString, reported: changes?.last?.range) {
            let inserted = NSRange(location: edit.range.location, length: edit.insertedLength)
            let added = (text as NSString).substring(with: inserted)
            let clean = Self.normalizedLineEndings(added)
            if !clean.utf16.elementsEqual(added.utf16) {
                edit.insertedLength = clean.utf16.count
                text = (text as NSString).replacingCharacters(in: inserted, with: clean)
                selection = NSRange(location: inserted.location + edit.insertedLength, length: 0)
            }
            applyEdit(replacing: edit.range, insertedLength: edit.insertedLength, in: text as NSString)
        }
        shownText = text
        return selection
    }

    /// Takes several changes at once, given in places of the text before all of them, the last place
    /// first. A change can show or hide signs in its line, and all places still to come move with
    /// the characters they stand at.
    private mutating func takeChanges(_ changes: [NotesTextChange]) {
        if takeChangesInOneBlock(changes) { return }
        func endsRow(_ end: Int, in text: NSString) -> Bool { end >= text.length || text.character(at: end) == 10 }
        let beforeAll = shownText as NSString
        var waiting = changes.map { (change: $0, endedRow: endsRow(NSMaxRange($0.range), in: beforeAll)) }[...]
        while let (change, endedRow) = waiting.popFirst() {
            let range = change.range
            defer {
                if !waiting.isEmpty, isOutOfDate {
                    let old = shownText
                    show(document)
                    let kept = Self.keptPlaces(from: old, to: shownText)
                    waiting = waiting.flatMap { next in Self.moved(next.change, by: kept).map { ($0, next.endedRow) } }[...]
                }
            }
            // The text behind a range can have turned into a detail of its row, such as a time. A row
            // emptied from above loses its details, so its last character goes in a step of its own.
            let lastCharacter = range.length > 1 ? (shownText as NSString).rangeOfComposedCharacterSequence(at: NSMaxRange(range) - 1) : range
            if change.insertedText.isEmpty, lastCharacter.location > range.location, endsRow(NSMaxRange(range), in: shownText as NSString),
               !endedRow, (shownText as NSString).character(at: lastCharacter.location) != 10 {
                replaceShownText(NSRange(location: range.location, length: lastCharacter.location - range.location), with: "")
                replaceShownText(NSRange(location: range.location, length: lastCharacter.length), with: "")
            } else {
                replaceShownText(range, with: change.insertedText)
            }
        }
    }

    /// Where each character of one text stands in another one, for those that are still there. Both
    /// sides count in places of the text, and the characters come in order.
    private static func keptPlaces(from old: String, to new: String) -> [(old: NSRange, new: Int)] {
        let before = Array(old.unicodeScalars), after = Array(new.unicodeScalars)
        let difference = after.difference(from: before)
        var removed = Set<Int>(), inserted = Set<Int>()
        for change in difference {
            switch change {
            case .remove(let offset, _, _): removed.insert(offset)
            case .insert(let offset, _, _): inserted.insert(offset)
            }
        }
        var result: [(old: NSRange, new: Int)] = []
        var place = 0
        var index = 0
        func passInserted() {
            while inserted.contains(index) {
                place += UTF16.width(after[index])
                index += 1
            }
        }
        var start = 0
        for (offset, scalar) in before.enumerated() {
            let width = UTF16.width(scalar)
            if !removed.contains(offset) {
                passInserted()
                result.append((NSRange(location: start, length: width), place))
                place += width
                index += 1
            }
            start += width
        }
        return result
    }

    /// A change at the places its characters stand now, the last place first. Never more goes than
    /// the text that was asked for, so signs that show up between its characters stay.
    private static func moved(_ change: NotesTextChange, by kept: [(old: NSRange, new: Int)]) -> [NotesTextChange] {
        var ranges: [NSRange] = []
        for character in kept where NSLocationInRange(character.old.location, change.range) {
            if let last = ranges.last, NSMaxRange(last) == character.new {
                ranges[ranges.count - 1].length += character.old.length
            } else {
                ranges.append(NSRange(location: character.new, length: character.old.length))
            }
        }
        if ranges.isEmpty {
            guard !change.insertedText.isEmpty else { return [] }
            let above = kept.last { $0.old.location < change.range.location }
            ranges = [NSRange(location: above.map { $0.new + $0.old.length } ?? 0, length: 0)]
        }
        return ranges.enumerated().reversed().map { index, range in
            NotesTextChange(range: range, insertedText: index == 0 ? change.insertedText : "")
        }
    }

    private mutating func replaceShownText(_ range: NSRange, with inserted: String) {
        let text = (shownText as NSString).replacingCharacters(in: range, with: inserted)
        applyEdit(replacing: range, insertedLength: inserted.utf16.count, in: text as NSString, isWholeEdit: false)
        shownText = text
    }

    /// Takes several changes in the text of one block. The block is read once, after all of them, so
    /// a sign that one change adds never hides the place of the next.
    private mutating func takeChangesInOneBlock(_ changes: [NotesTextChange]) -> Bool {
        guard let index = document.blocks.firstIndex(where: { block in
            blockRanges[block.id].map { range in
                changes.allSatisfy { $0.range.location >= range.location && NSMaxRange($0.range) <= NSMaxRange(range) }
            } ?? false
        }), let range = blockRanges[document.blocks[index].id] else { return false }
        let last = document.blocks[index].trailingTerminator
        let block = document.blocks[index]
        var display = displayText(for: block) as NSString
        var content = marks(of: block)
        for change in changes {
            let own = NSRange(location: change.range.location - range.location, length: change.range.length)
            let kept = NotesKeptText(start: own.location, end: display.length - NSMaxRange(own))
            display = display.replacingCharacters(in: own, with: change.insertedText) as NSString
            content = content?.edited(to: display as String, keeping: kept)
        }
        var pieces = reading(block, showing: display as String, content: content)
        guard let end = pieces.popLast() else { return false }
        pieces = pieces.map { EditedBlock(block: $0.block.ending(with: $0.block.trailingTerminator.isEmpty ? document.lineEnding : $0.block.trailingTerminator), length: $0.length) }
        pieces.append(EditedBlock(block: end.block.ending(with: last), length: end.length))
        shownText = (shownText as NSString).replacingCharacters(in: range, with: display as String)
        replaceBlocks(index...index, head: pieces.map(\.block), hidden: [], tail: [], isLineRemoved: false)
        show(document)
        return true
    }

    static func emptyParagraph(id: UUID, terminator: String) -> NotesBlock {
        NotesBlock(id: id, kind: .paragraph, source: "", trailingTerminator: terminator,
                   text: "", inline: NotesInlineContent(), isDirty: true)
    }

    /// A block an edit left behind and how many characters of the edited text on screen it covers.
    private struct EditedBlock {
        var block: NotesBlock
        var length: Int
    }

    /// The blocks a block becomes when its text on screen changes. Every divider line in it gets a
    /// divider block of its own, so a typed or pasted run reads the same as it does after a load.
    private func editing(_ block: NotesBlock, to display: String, keepingStart start: Int = 0, end: Int = 0) -> [EditedBlock] {
        // An unchanged block stays whole, so an edit elsewhere never splits or rewrites it.
        guard !display.isIdentical(to: displayText(for: block)) else { return [EditedBlock(block: block, length: display.utf16.count)] }
        return reading(block, showing: display, content: marks(of: block)?.edited(to: display, keeping: NotesKeptText(start: start, end: end)))
    }

    private func reading(_ block: NotesBlock, showing display: String, content: NotesInlineContent?) -> [EditedBlock] {
        let edited = dividingLines(of: block, display: display, content: content)
            ?? [EditedBlock(block: applyingDisplayText(display, to: block, content: content), length: display.utf16.count)]
        return edited.flatMap { asLoaded($0) }
    }

    /// The text on the page with its marks, for a block that can hold them.
    private func marks(of block: NotesBlock) -> NotesInlineContent? {
        presentation == .rendered && block.takesMarks ? block.drawnInline : nil
    }

    /// The blocks a load makes of an edited block, when the page shows the same text for them. A
    /// second line typed in a list item is a line of its own from the first key on, so a command
    /// on it never reaches the item. A code fence that opens takes its form at once, because left
    /// open it would take in every block below it.
    private func asLoaded(_ piece: EditedBlock) -> [EditedBlock] {
        guard presentation == .rendered else { return [piece] }
        switch piece.block.kind {
        case .paragraph, .heading, .bulletedList, .numberedList, .task, .opaque: break
        case .quote, .callout, .codeBlock, .toggle, .divider: return [piece]
        }
        let loaded = NotesBlockDocument.parse(piece.block.serializedSource(lineEnding: document.lineEnding))
        let display = displayText(for: piece.block)
        if let last = loaded.blocks.last, last.code != nil, last.code?.closingFenceLine == nil {
            return closingFence(of: piece, loaded: loaded)
        }
        guard loaded.blocks.count > 1, loaded.prefix.isEmpty, loaded.suffix.isEmpty, loaded.gaps.allSatisfy(\.isEmpty),
              !loaded.blocks.contains(where: { $0.kind == .opaque(.setextHeading) }),
              loaded.blocks.map({ displayText(for: $0) }).joined(separator: "\n").isIdentical(to: display) else { return [piece] }
        return loaded.blocks.enumerated().map { index, block in
            EditedBlock(block: index == 0 ? block.identified(as: piece.block.id) : block,
                        length: (displayText(for: block) as NSString).length)
        }
    }

    /// The lines above an opened fence and the code block below it, with the fence closed. Every
    /// piece covers the lines on the page it came from, until the page is drawn again.
    private func closingFence(of piece: EditedBlock, loaded: NotesBlockDocument) -> [EditedBlock] {
        let lines = displayText(for: piece.block).components(separatedBy: "\n")
        var result: [EditedBlock] = []
        var next = 0
        func add(_ block: NotesBlock, lineCount: Int) {
            let covered = lines[min(next, lines.count)..<min(next + lineCount, lines.count)].joined(separator: "\n")
            result.append(EditedBlock(block: result.isEmpty ? block.identified(as: piece.block.id) : block,
                                      length: (covered as NSString).length))
            next += lineCount
        }
        func addBlankLines(_ gap: String) {
            for _ in 0..<gap.utf16.filter({ $0 == 10 }).count {
                add(Self.emptyParagraph(id: UUID(), terminator: document.lineEnding), lineCount: 1)
            }
        }
        addBlankLines(loaded.prefix)
        for (index, original) in loaded.blocks.enumerated() {
            var block = original
            let isLast = index == loaded.blocks.count - 1
            let lineCount = block.sourceLines.components(separatedBy: "\n").count
            if isLast {
                block.code?.closeAroundText()
                block.text = block.code?.bodyText ?? block.text
                block.isDirty = true
            }
            add(block, lineCount: isLast ? lines.count : lineCount)
            if !isLast { addBlankLines(loaded.gaps[index]) }
        }
        return result
    }

    /// The blocks an edited block becomes once each of its divider lines stands alone. Nil when
    /// there is nothing to split.
    private func dividingLines(of original: NotesBlock, display: String, content: NotesInlineContent?) -> [EditedBlock]? {
        guard presentation == .rendered else { return nil }
        let ownsFirstLine: Bool
        switch original.kind {
        case .paragraph, .divider, .opaque: ownsFirstLine = false
        // The first line of these kinds follows a Markdown marker, so it is never a divider line.
        case .heading, .bulletedList, .numberedList, .task: ownsFirstLine = true
        // A line of these kinds sits behind its own marker, fence or tag, so a load keeps it there too.
        case .quote, .callout, .codeBlock, .toggle: return nil
        }
        let lines = display.components(separatedBy: "\n")
        guard lines.count > 1 else { return nil }
        let marked = content ?? Self.plainContent(display)
        var segments: [(range: NSRange, isDivider: Bool)] = []
        var location = 0
        for (index, line) in lines.enumerated() {
            let length = (line as NSString).length
            // A divider has no place for the address of a link.
            let isDivider = NotesBlockDocument.isDividerLine(line) && !(index == 0 && ownsFirstLine)
                && !Self.part(of: marked, in: NSRange(location: location, length: length)).runs.contains { $0.link != nil }
            if !isDivider, let last = segments.last, !last.isDivider {
                segments[segments.count - 1].range.length = location + length - last.range.location
            } else {
                segments.append((NSRange(location: location, length: length), isDivider))
            }
            location += length + 1
        }
        return segments.count > 1 ? splitting(original, showing: display, content: content, into: segments) : nil
    }

    private static func plainContent(_ text: String) -> NotesInlineContent {
        NotesInlineContent(runs: [NotesInlineRun(text: text, styles: [], link: nil, color: nil)])
    }

    /// The marks and block links of a range of the text, in places of that range.
    private static func part(of content: NotesInlineContent, in range: NSRange) -> NotesInlineContent {
        let anchors = content.anchors.filter { $0.offset >= range.location && $0.offset <= NSMaxRange(range) }
        return inlineContent(runs: slicing(content.runs, to: range),
                             anchors: anchors.map { NotesInlineAnchor(offset: $0.offset - range.location, id: $0.id) })
    }

    /// The blocks a block becomes when each of these runs of whole lines stands alone. The first one
    /// stays the block it was, and every other one is a divider or a paragraph. A quote, a callout and
    /// code become more of the same kind.
    private func splitting(_ original: NotesBlock, showing display: String, content: NotesInlineContent?,
                           into segments: [(range: NSRange, isDivider: Bool)]) -> [EditedBlock] {
        let ns = display as NSString
        let marked = content ?? Self.plainContent(display)
        return segments.enumerated().map { index, segment -> EditedBlock in
            let text = ns.substring(with: segment.range)
            let ending = index == segments.count - 1 ? original.trailingTerminator : document.lineEnding
            let piece: NotesBlock
            if index == 0 {
                piece = applyingDisplayText(text, to: original, content: content == nil ? nil : Self.part(of: marked, in: segment.range)).ending(with: ending)
            } else if segment.isDivider {
                piece = NotesBlock(id: UUID(), kind: .divider, source: "", trailingTerminator: ending, text: text, isDirty: true)
            } else if [.quote, .callout, .codeBlock].contains(original.kind) {
                piece = applyingDisplayText(text, to: original, content: content == nil ? nil : Self.part(of: marked, in: segment.range))
                    .identified(as: UUID()).ending(with: ending)
            } else {
                piece = Self.paragraph(markdown: Self.part(of: marked, in: segment.range).closingMarksAtLineEnds.canonicalMarkdown, terminator: ending,
                                       lineEnding: document.lineEnding)
            }
            return EditedBlock(block: piece, length: segment.range.length)
        }
    }

    /// A paragraph with parsed marks, or its exact source when it holds syntax the editor does not
    /// model, which is how a load reads the same lines.
    private static func paragraph(markdown: String, terminator: String, lineEnding: String) -> NotesBlock {
        let parsed = NotesInlineParser.parse(markdown).closingMarksAtLineEnds
        if parsed.containsUnmodeledSyntax {
            return NotesBlock(id: UUID(), kind: .opaque(.unmodeledInline), source: markdown.withLineEnding(lineEnding) + terminator,
                              trailingTerminator: terminator, text: markdown)
        }
        return NotesBlock(id: UUID(), kind: .paragraph, source: "", trailingTerminator: terminator,
                          text: parsed.canonicalMarkdown, inline: parsed, isDirty: true)
    }

    private static func inlineContent(runs: [NotesInlineRun], anchors: [NotesInlineAnchor]) -> NotesInlineContent {
        var content = NotesInlineContent(runs: runs, spans: [], anchors: anchors, containsUnmodeledSyntax: false)
        content.spans = content.derivedSpans
        return content
    }

    /// The part of the runs inside a range of their joined text, each keeping its marks.
    private static func slicing(_ runs: [NotesInlineRun], to range: NSRange) -> [NotesInlineRun] {
        var location = 0
        return runs.compactMap { run in
            let text = run.text as NSString
            let overlap = NSIntersectionRange(NSRange(location: location, length: text.length), range)
            defer { location += text.length }
            guard overlap.length > 0 else { return nil }
            var sliced = run
            sliced.text = text.substring(with: NSRange(location: overlap.location - location, length: overlap.length))
            return sliced
        }
    }

    /// Several changes in places of the text before all of them, the last place first. Each comes in
    /// places of the text the ones before it left. Nil when they do not lead to the text that
    /// stands there now, or when one of them changes what another one put there.
    private static func placed(_ changes: [NotesTextChange], from old: String, to new: String) -> [NotesTextChange]? {
        var text = old as NSString
        var placed: [NotesTextChange] = []
        for change in changes {
            guard NSMaxRange(change.range) <= text.length, !change.insertedText.utf16.contains(13) else { return nil }
            text = text.replacingCharacters(in: change.range, with: change.insertedText) as NSString
            var range = change.range
            for earlier in placed.sorted(by: { $0.range.location < $1.range.location }) {
                // In front of this one everything has its old length, so the places compare directly.
                if range.location >= earlier.range.location + earlier.insertedText.utf16.count {
                    range.location -= earlier.insertedText.utf16.count - earlier.range.length
                } else if NSMaxRange(range) > earlier.range.location {
                    return nil
                }
            }
            placed.append(NotesTextChange(range: range, insertedText: change.insertedText))
        }
        return text.isEqual(to: new) ? placed.sorted { $0.range.location > $1.range.location } : nil
    }

    /// The range of the old text an edit replaced and the length of what stands there now. The
    /// range the text view reported wins when it explains the new text, because a comparison alone
    /// cannot tell which of two equal lines was deleted.
    private static func textEdit(from old: NSString, to new: NSString,
                                 reported: NSRange?) -> (range: NSRange, insertedLength: Int)? {
        guard !old.isEqual(to: new as String) else { return nil }
        if let range = reported, NSMaxRange(range) <= old.length {
            let insertedLength = new.length - old.length + range.length
            if insertedLength >= 0,
               old.substring(to: range.location).utf16.elementsEqual(new.substring(to: range.location).utf16),
               old.substring(from: NSMaxRange(range)).utf16
                .elementsEqual(new.substring(from: range.location + insertedLength).utf16) {
                return (range, insertedLength)
            }
        }
        let shared = min(old.length, new.length)
        var prefix = 0
        while prefix < shared, old.character(at: prefix) == new.character(at: prefix) { prefix += 1 }
        if prefix > 0, UTF16.isLeadSurrogate(old.character(at: prefix - 1)) { prefix -= 1 }
        var suffix = 0
        while suffix < shared - prefix,
              old.character(at: old.length - suffix - 1) == new.character(at: new.length - suffix - 1) { suffix += 1 }
        if suffix > 0, UTF16.isTrailSurrogate(old.character(at: old.length - suffix)) { suffix -= 1 }
        return (NSRange(location: prefix, length: old.length - prefix - suffix), new.length - prefix - suffix)
    }

    /// Replaces the blocks an edit touched with what they became. The block the edit starts in
    /// takes the new text. The block it ends in stays a block of its own while a line break still
    /// stands before what is left of it, and otherwise joins the first. Blocks in between are gone.
    private mutating func applyEdit(replacing range: NSRange, insertedLength: Int, in text: NSString, isWholeEdit: Bool = true) {
        func touchedIndex(at location: Int) -> Int? {
            document.blocks.firstIndex { block in blockRanges[block.id].map { location <= NSMaxRange($0) } ?? false }
        }
        guard let firstIndex = touchedIndex(at: range.location), let lastIndex = touchedIndex(at: NSMaxRange(range)),
              let firstRange = blockRanges[document.blocks[firstIndex].id],
              let lastRange = blockRanges[document.blocks[lastIndex].id] else { return }
        let first = document.blocks[firstIndex]
        let last = document.blocks[lastIndex]
        let delta = insertedLength - range.length
        let start = firstRange.location
        let insertedEnd = range.location + insertedLength
        let lead = text.substring(with: NSRange(location: start, length: insertedEnd - start))
        let rest = text.substring(with: NSRange(location: insertedEnd, length: NSMaxRange(lastRange) + delta - insertedEnd))

        let keptStart = range.location - start
        var head: [EditedBlock]
        var tail: [EditedBlock] = []
        if firstIndex == lastIndex {
            if opensLinesAbove(first, lead: lead, rest: rest, isAtStart: range.location == start && range.length == 0) {
                head = editing(Self.emptyParagraph(id: UUID(), terminator: document.lineEnding), to: lead.droppingLineFeed)
                tail = [EditedBlock(block: last, length: lastRange.length)]
            } else {
                head = editing(first, to: lead + rest, keepingStart: keptStart, end: rest.utf16.count)
            }
        } else {
            if lead.endsWithLineFeed {
                head = editing(first, to: lead.droppingLineFeed, keepingStart: keptStart)
                tail = editing(last, to: rest, end: rest.utf16.count)
            } else if !lead.isEmpty {
                head = editing(first, to: lead, keepingStart: keptStart)
                let remainder = applyingDisplayText(rest, to: last,
                                                    content: marks(of: last)?.edited(to: rest, keeping: NotesKeptText(start: 0, end: rest.utf16.count)))
                let kept = EditedBlock(block: rest.isIdentical(to: displayText(for: last)) ? last : remainder, length: rest.utf16.count)
                var inline: NotesInlineContent?
                if presentation == .rendered, head.count == 1, head[0].block.kind == first.kind, first.takesMarks, kept.length > 0 {
                    // A block that stays one block is read once, with both parts in it. Read alone, the
                    // first part could end in something that is a task detail only there.
                    head[0].block = first
                    inline = first.drawnInline.edited(to: lead, keeping: NotesKeptText(start: keptStart, end: 0))
                }
                head = head.dropLast() + (head.last.map {
                    joining($0, kept, inline: inline, showing: text, endingAt: NSMaxRange(lastRange) + delta)
                } ?? [])
            } else if isWholeEdit, rest.isEmpty, firstRange.length > 0, firstRange.location == 0, NSMaxRange(lastRange) == (shownText as NSString).length {
                // Notes emptied in one go start over as plain text, not as the first line's kind.
                head = [EditedBlock(block: Self.emptyParagraph(id: first.id, terminator: first.trailingTerminator), length: 0)]
            } else if !rest.isEmpty || firstRange.length == 0 || (lastRange.length == 0 && (last.chipTime != nil || !(last.task?.suffix ?? "").isEmpty)) {
                // A row that shows only its owner, date or time is not empty, so the lines above it go alone.
                head = []
                tail = editing(last, to: rest, end: rest.utf16.count)
            } else {
                head = editing(first, to: "")
            }
        }

        // Lines the page hides were never part of the selection the reader saw, so they stay.
        let hidden = firstIndex == lastIndex ? [] : (firstIndex...lastIndex).filter { blockRanges[document.blocks[$0].id] == nil }
        let endsWithHead = tail.isEmpty && hidden.isEmpty
        if let piece = head.popLast() {
            let ending = first.trailingTerminator.isEmpty ? document.lineEnding : first.trailingTerminator
            head.append(EditedBlock(block: piece.block.ending(with: endsWithHead ? last.trailingTerminator : ending), length: piece.length))
        }
        replaceBlocks(firstIndex...lastIndex, head: head.map(\.block), hidden: hidden, tail: tail.map(\.block),
                      isLineRemoved: rest.isEmpty && insertedLength == 0)

        for (id, displayRange) in blockRanges where displayRange.location >= start {
            blockRanges[id] = displayRange.location > NSMaxRange(lastRange)
                ? NSRange(location: displayRange.location + delta, length: displayRange.length) : nil
        }
        var location = start
        for piece in head {
            blockRanges[piece.block.id] = NSRange(location: location, length: piece.length)
            location += piece.length + 1
        }
        location = insertedEnd
        for piece in tail {
            blockRanges[piece.block.id] = NSRange(location: location, length: piece.length)
            location += piece.length + 1
        }
    }

    /// Whether whole lines went in above a block whose marker belongs to its own text, such as a
    /// task. They become lines of their own, so the block keeps its marker, state and owner.
    private func opensLinesAbove(_ block: NotesBlock, lead: String, rest: String, isAtStart: Bool) -> Bool {
        guard presentation == .rendered, isAtStart, lead.endsWithLineFeed, !rest.isEmpty else { return false }
        switch block.kind {
        case .heading, .bulletedList, .numberedList, .task, .toggle: return true
        case .paragraph, .quote, .callout, .divider, .codeBlock, .opaque: return false
        }
    }

    /// Puts edited blocks in place of the ones they came from. A block that was there before keeps
    /// the blank lines above it.
    private mutating func replaceBlocks(_ indices: ClosedRange<Int>, head: [NotesBlock], hidden: [Int], tail: [NotesBlock],
                               isLineRemoved: Bool) {
        func gap(_ index: Int) -> String { document.gaps.indices.contains(index) ? document.gaps[index] : "" }
        func longer(_ one: String, _ other: String) -> String { other.count > one.count ? other : one }
        var blocks = head
        var gaps = Array(repeating: "", count: head.count)
        for index in hidden {
            blocks.append(document.blocks[index])
            gaps.append(gap(index - 1))
        }
        for (index, block) in tail.enumerated() {
            blocks.append(block)
            gaps.append(index == 0 && indices.count > 1 ? gap(indices.upperBound - 1) : "")
        }
        // When the lines above or below went away with their blank line, the neighbours that now
        // meet keep the longer of the two, so they still load as separate blocks.
        if indices.lowerBound > 0, head.isEmpty, let above = gaps.first {
            document.gaps[indices.lowerBound - 1] = longer(gap(indices.lowerBound - 1), above)
        }
        if tail.isEmpty, indices.count > 1, document.gaps.indices.contains(indices.upperBound) {
            let below = !hidden.isEmpty ? gap(indices.upperBound - 1) : (isLineRemoved ? gap(indices.lowerBound) : "")
            document.gaps[indices.upperBound] = longer(gap(indices.upperBound), below)
        }
        document.gaps.replaceSubrange(indices.lowerBound..<indices.upperBound, with: gaps.dropFirst())
        document.blocks.replaceSubrange(indices, with: blocks)
        document.separateMergingBlocks(in: max(0, indices.lowerBound - 1)..<(indices.lowerBound + blocks.count))
    }

    /// Notes with no block to show take their first text into a new paragraph, because text that
    /// belongs to no block would never be saved. The paragraph takes the ending the caller reads
    /// from the text, so the stored bytes are the ones the edit brought.
    private mutating func addParagraphForFirstText(length: Int, ending: String) {
        guard length > 0, visibleBlocks.isEmpty else { return }
        let paragraph = Self.emptyParagraph(id: UUID(), terminator: ending)
        if let last = document.blocks.indices.last {
            if document.blocks[last].trailingTerminator.isEmpty {
                document.blocks[last].trailingTerminator = document.lineEnding
                document.blocks[last].source += document.lineEnding
            }
            document.gaps.append(document.lineEnding)
        } else if !document.prefix.endsWithLineFeed {
            // Spaces alone on the only line would stand before the new text and change what it is.
            document.prefix = ""
        }
        document.blocks.append(paragraph)
        blockRanges[paragraph.id] = NSRange(location: 0, length: 0)
    }

    /// Joins two blocks whose line break is gone, so the notes that save are the ones on screen. The
    /// line they now share can be a divider neither of them held.
    private func joining(_ first: EditedBlock, _ second: EditedBlock, inline: NotesInlineContent?, showing text: NSString, endingAt end: Int) -> [EditedBlock] {
        let block = joining(first.block, second.block, inline: inline, isSecondEmpty: second.length == 0)
        let length = first.length + second.length
        let shown = text.substring(with: NSRange(location: end - length, length: length))
        guard presentation == .rendered else { return [EditedBlock(block: block, length: length)] }
        // A mark or a task detail can show its text here. The page is drawn again then.
        guard displayText(for: block).isIdentical(to: shown) else { return asLoaded(EditedBlock(block: block, length: length)) }
        if block.kind == .paragraph, NotesBlockDocument.isDividerLine(shown) {
            return [EditedBlock(block: applyingDisplayText(shown, to: block), length: length)]
        }
        return (dividingLines(of: block, display: shown, content: marks(of: block)) ?? [EditedBlock(block: block, length: length)]).flatMap { asLoaded($0) }
    }

    /// The first block with the second block's text at its end. A block with no text gives way to
    /// the other, so deleting an empty line keeps the kind of the line beside it. The details of an
    /// emptied row go with it. Text that only just became such a detail stays. `inline` is the first
    /// block's text when that was not read back yet.
    private func joining(_ first: NotesBlock, _ second: NotesBlock, inline: NotesInlineContent?, isSecondEmpty: Bool) -> NotesBlock {
        if inline == nil, displayText(for: first).isEmpty, (first.task?.suffix ?? "").isEmpty, first.chipTime == nil { return second }
        if isSecondEmpty, displayText(for: second).isEmpty { return first.ending(with: second.trailingTerminator) }
        if presentation == .source {
            return applyingDisplayText(displayText(for: first) + displayText(for: second), to: first)
                .ending(with: second.trailingTerminator)
        }
        let addition = second.contentMarkdown
        var joined = first
        if first.takesMarks {
            let drawn = inline ?? first.drawnInline
            let added = NotesInlineParser.parse(addition)
            let runs = first.restoringChipTime(to: drawn.runs + added.runs)
            let anchors = drawn.anchors + added.anchors.map { NotesInlineAnchor(offset: $0.offset + drawn.plainUTF16Length, id: $0.id) }
            joined.setInline(Self.inlineContent(runs: runs, anchors: anchors))
        } else {
            joined = first.settingRenderedText(displayText(for: first) + addition, lineEnding: document.lineEnding)
        }
        return joined.ending(with: second.trailingTerminator)
    }

    private func applyingDisplayText(_ newDisplay: String, to block: NotesBlock, content: NotesInlineContent? = nil) -> NotesBlock {
        var updated = block
        if presentation == .rendered {
            return block.settingRenderedText(newDisplay, lineEnding: document.lineEnding, edited: content)
        }
        switch block.kind {
        case .paragraph, .heading, .bulletedList, .numberedList:
            updated.text = newDisplay
            let inline = NotesInlineParser.parse(newDisplay)
            updated.inline = inline
            if inline.containsUnmodeledSyntax {
                // A newly typed unmodeled construct keeps the raw edited slice instead of letting
                // the canonical inline renderer decide how its syntax should read.
                updated.kind = .opaque(.unmodeledInline)
                updated.setSourceLines(blockPrefix(for: block.kind) + newDisplay, lineEnding: document.lineEnding)
            } else {
                updated.isDirty = true
            }
        case .task:
            let parsed = NotesTaskMetadata.parseTaskContent(newDisplay)
            var metadata = parsed.metadata
            metadata.isChecked = block.task?.isChecked ?? false
            updated.text = parsed.body
            updated.inline = NotesInlineParser.parse(parsed.body)
            updated.task = metadata
            updated.isDirty = true
        case .quote, .callout:
            updated.text = newDisplay
            updated.isDirty = true
        case .codeBlock:
            updated.code?.bodyLines = newDisplay.components(separatedBy: "\n")
            updated.text = newDisplay
            updated.isDirty = true
        case .divider:
            updated.text = newDisplay
            updated.isDirty = true
        case .toggle, .opaque:
            updated.setSourceLines(newDisplay, lineEnding: document.lineEnding)
        }
        return updated
    }

    private func blockPrefix(for kind: NotesBlockKind) -> String {
        switch kind {
        case .heading(let level):
            return String(repeating: "#", count: max(1, min(level, 3))) + " "
        case .bulletedList:
            return "- "
        case .numberedList:
            return "1. "
        default:
            return ""
        }
    }
}

/// The run of typing the newest undo step covers, which the next key extends when it follows on.
struct NotesTypingRun: Equatable, Sendable {
    let isInserting: Bool
    let caret: Int

    /// Whether an edit belongs to the undo step before it, and the run the next key can extend.
    static func following(_ run: NotesTypingRun?, changes: [NotesTextChange], isComposition: Bool, wasRedrawn: Bool,
                          caret: Int) -> (continues: Bool, next: NotesTypingRun?) {
        guard !isComposition, changes.count == 1, let edit = changes.first else { return (false, nil) }
        let isDeleting = edit.insertedText.isEmpty && edit.range.length > 0
        // A Windows line ending is one character that is not "\n", so ask for any line break.
        let isInserting = !edit.insertedText.isEmpty && !edit.insertedText.contains(where: \.isNewline) && edit.range.length == 0
        var continues = false
        if let run {
            continues = (isInserting && run.isInserting && edit.range.location == run.caret)
                || (isDeleting && !run.isInserting && (NSMaxRange(edit.range) == run.caret || edit.range.location == run.caret))
        }
        // A redraw or a change of blocks closes the step, so undo stops there.
        guard isInserting || isDeleting, !wasRedrawn else { return (continues, nil) }
        return (continues, NotesTypingRun(isInserting: isInserting, caret: caret))
    }
}
