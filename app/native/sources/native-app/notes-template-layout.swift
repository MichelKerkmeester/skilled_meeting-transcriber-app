// ───────────────────────────────────────────────────────────────
// MODULE: Notes Template Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// What the notes block editor does differently when it edits the output layout of a meeting
// template. The stored text stays exactly as it is. A placeholder such as `{{summary}}` is only
// drawn as a chip with a readable name over its own characters, so no edit, mark or Markdown rule
// ever rewrites it. The chip is one thing to the caret: it is stepped over and deleted whole.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

extension NSAttributedString.Key {
    static let notesTemplateToken = NSAttributedString.Key("com.skilled.notes.templateToken")
    static let notesTemplateBroken = NSAttributedString.Key("com.skilled.notes.templateBroken")
}

// MARK: - 2. DOCUMENT OPTIONS
/// Tells the block editor that it edits a template layout and not the notes of a meeting.
struct NotesLayoutDocument: Equatable {
    /// A starter is read and never edited.
    var isReadOnly = false
    var accessibilityLabel = "Output layout"
    /// The line an empty layout shows where its first line will stand.
    var emptyHint: String
    /// The part of the window the menus of the editor stay inside, in global points. Nil is the window.
    var menuArea: CGRect? = nil
}

extension MeetingTemplatePlaceholder {
    /// The name a chip and a menu row show for the placeholder.
    var readableName: String {
        switch self {
        case .title: return "Title"
        case .date: return "Date"
        case .attendees: return "Attendees"
        case .summary: return "Summary"
        case .action_items: return "Action items"
        case .decisions: return "Decisions"
        }
    }
}

// MARK: - 3. LOGIC
/// The pure rules of a layout document, checked without a window.
enum TemplateLayoutText {
    /// A pair of braces in a line, with the placeholder it names, or nil when it is broken.
    struct Token: Equatable {
        let range: NSRange
        let placeholder: MeetingTemplatePlaceholder?
    }

    /// Whether the editor can hold `text` and save it back byte for byte. A text it cannot is edited
    /// as plain text only, so it is never rewritten. A lone carriage return and mixed line endings
    /// count, because an edit writes one kind of line ending.
    static func canEditAsDocument(_ text: String) -> Bool {
        var carriageReturns = 0, lineFeeds = 0, pairs = 0
        var former: Unicode.Scalar = " "
        for scalar in text.unicodeScalars {
            if scalar == "\0" { return false }
            if scalar == "\r" { carriageReturns += 1 }
            if scalar == "\n" {
                lineFeeds += 1
                if former == "\r" { pairs += 1 }
            }
            former = scalar
        }
        guard carriageReturns == pairs, pairs == 0 || pairs == lineFeeds else { return false }
        return NotesBlockDocument.parse(text).serialized().utf8.elementsEqual(text.utf8)
    }

    /// The braces of every line, in places the text view counts in. It reads them as the parser of
    /// the layout does, one line at a time, so a broken one never takes in the lines after it.
    static func tokens(in text: String) -> [Token] {
        var tokens: [Token] = []
        var location = 0
        for line in text.components(separatedBy: "\n") {
            for run in MeetingTemplatesPageLogic.placeholderInks(line) {
                var placeholder: MeetingTemplatePlaceholder?
                if run.ink == .placeholder {
                    let token = (line as NSString).substring(with: run.range)
                    placeholder = MeetingTemplatePlaceholder(rawValue: String(token.dropFirst(2).dropLast(2)))
                }
                tokens.append(Token(range: NSRange(location: location + run.range.location, length: run.range.length),
                                    placeholder: placeholder))
            }
            location += line.utf16.count + 1
        }
        return tokens
    }

    /// The selection with no end inside a chip. An end that moved forward goes behind the chip and
    /// one that moved back goes before it, so the arrows step over a chip in one press.
    static func snapped(_ new: NSRange, from old: NSRange, around chips: [NSRange]) -> NSRange {
        func place(_ position: Int, former: Int) -> Int {
            guard let chip = chips.first(where: { $0.location < position && position < NSMaxRange($0) }) else {
                return position
            }
            if position > former { return NSMaxRange(chip) }
            if position < former { return chip.location }
            return position - chip.location < NSMaxRange(chip) - position ? chip.location : NSMaxRange(chip)
        }
        if new.length == 0 {
            return NSRange(location: place(new.location, former: old.location), length: 0)
        }
        let lower = place(new.location, former: old.location)
        let upper = place(NSMaxRange(new), former: NSMaxRange(old))
        return NSRange(location: lower, length: max(upper - lower, 0))
    }

    /// The chip a Delete key takes whole: the one the caret stands behind for Delete, or before for
    /// forward Delete.
    static func chipToDelete(caret: Int, forward: Bool, in chips: [NSRange]) -> NSRange? {
        chips.first { forward ? $0.location == caret : NSMaxRange($0) == caret }
    }

    // MARK: Replaced and drawn text

    /// Where a caret stands after the whole text was replaced: the same column of the same line, the
    /// nearest such line when there are several, and nil when that line is gone.
    static func keptPlace(_ location: Int, from old: String, to new: String) -> Int? {
        let lines = old.components(separatedBy: "\n")
        var start = 0, found: (line: Int, column: Int)?
        for (index, line) in lines.enumerated() {
            if location <= start + line.utf16.count {
                found = (index, max(location - start, 0))
                break
            }
            start += line.utf16.count + 1
        }
        guard let found else { return nil }
        var offset = 0, nearest = Int.max, place: Int?
        for (index, line) in new.components(separatedBy: "\n").enumerated() {
            if line == lines[found.line], abs(index - found.line) < nearest {
                nearest = abs(index - found.line)
                place = offset + found.column
            }
            offset += line.utf16.count + 1
        }
        return place
    }

    /// The words of a drawn block, such as a table cell, with each placeholder as its chip and a
    /// broken one marked. Only what is drawn changes, never the text of the block.
    static func chipped(_ content: AttributedString) -> AttributedString {
        var result = content
        let plain = String(result.characters)
        for token in tokens(in: plain).reversed() {
            guard let found = Range(token.range, in: plain) else { continue }
            let lower = result.characters.index(result.startIndex,
                                                offsetBy: plain.distance(from: plain.startIndex, to: found.lowerBound))
            let upper = result.characters.index(lower, offsetBy: plain.distance(from: found.lowerBound,
                                                                               to: found.upperBound))
            guard let placeholder = token.placeholder else {
                result[lower..<upper].foregroundColor = TranscriberTheme.destructiveText
                result[lower..<upper].backgroundColor = TranscriberTheme.destructiveText
                    .opacity(TranscriberTheme.destructiveTintRest)
                continue
            }
            var chip = AttributedString("\u{00A0}\(placeholder.readableName)\u{00A0}",
                                        attributes: result[lower..<upper].runs.first?.attributes ?? AttributeContainer())
            chip.foregroundColor = TranscriberTheme.textPrimary
            chip.backgroundColor = TranscriberTheme.surfacePrimary
            result.replaceSubrange(lower..<upper, with: chip)
        }
        return result
    }

    // MARK: Menus

    private static let slashPrefix = "slash-placeholder-"

    static func placeholder(forSlashID id: String) -> MeetingTemplatePlaceholder? {
        guard id.hasPrefix(slashPrefix) else { return nil }
        return MeetingTemplatePlaceholder(rawValue: String(id.dropFirst(slashPrefix.count)))
    }

    /// Every placeholder as one list, the app's own fields before the model's, each found by its
    /// name, its written form or what it fills.
    static func placeholderSection(id: String, title: String? = nil, idPrefix: String,
                                   perform: @escaping (MeetingTemplatePlaceholder) -> Void) -> TranscriberActionSection {
        let placeholders = MeetingTemplatePlaceholder.appFilled + MeetingTemplatePlaceholder.modelFilled
        return TranscriberActionSection(id: id, title: title, actions: placeholders.map { placeholder in
            var action = TranscriberAction(id: idPrefix + placeholder.rawValue, title: placeholder.readableName,
                                           symbol: "") { perform(placeholder) }
            action.searchTerms = "\(placeholder.token) \(placeholder.legendDescription ?? "")"
            return action
        })
    }

    /// The insert menu of a layout: the placeholders where the notes offer their meeting rows.
    static func slashColumns(query: String) -> [[TranscriberActionSection]] {
        let text = TranscriberSlashInserterModel.leftSections(timeLabel: "", people: [])
            .filter { $0.id == "slash.text" }
        let placeholders = placeholderSection(id: "slash.placeholders", title: "Placeholders",
                                              idPrefix: slashPrefix) { _ in }
        return [TranscriberActionPanelLogic.filtered([placeholders] + text, query: query),
                TranscriberActionPanelLogic.filtered(TranscriberSlashInserterModel.rightSections(), query: query)]
    }

    /// The block menu without the rows that need a meeting. A link to a block would write an anchor
    /// into the text the model gets.
    static func blockMenu(_ sections: [TranscriberActionSection]) -> [TranscriberActionSection] {
        let meetingOnly: Set<String> = [TranscriberBlockActionMenu.copyLinkID, TranscriberBlockActionMenu.askID,
                                        TranscriberBlockActionMenu.improveID]
        return sections.compactMap { section in
            var section = section
            section.actions.removeAll { meetingOnly.contains($0.id) }
            return section.actions.isEmpty ? nil : section
        }
    }

    // MARK: Chips

    static func chipFont(factor: CGFloat) -> NSFont {
        AppFonts.font(size: TranscriberTheme.textSize(NotesEditorMetrics.timestampChipFontSize, factor: factor), weight: .medium)
    }

    static func chipWidth(_ placeholder: MeetingTemplatePlaceholder) -> CGFloat {
        let font = chipFont(factor: TranscriberTheme.zoom.factor)
        return ceil((placeholder.readableName as NSString).size(withAttributes: [.font: font]).width)
            + 2 * rem(NotesEditorMetrics.timestampChipPaddingX)
    }

    /// Makes room for the chips of one drawn block and marks its broken braces. The characters stay.
    /// The first and last of a placeholder keep their size, so the line keeps its height and the
    /// caret beside a chip keeps its own, and the last one is spread to the width of the chip.
    static func style(_ text: NSMutableAttributedString, block range: NSRange) {
        for token in tokens(in: text.mutableString.substring(with: range)) {
            let place = NSRange(location: range.location + token.range.location, length: token.range.length)
            guard let placeholder = token.placeholder else {
                text.addAttribute(.foregroundColor, value: NSColor(TranscriberTheme.destructiveText), range: place)
                text.addAttribute(.notesTemplateBroken, value: NSNumber(value: place.location), range: place)
                continue
            }
            let first = NSRange(location: place.location, length: 1)
            let last = NSRange(location: NSMaxRange(place) - 1, length: 1)
            let edges = text.attributedSubstring(from: first).size().width
                + text.attributedSubstring(from: last).size().width
            text.addAttribute(.foregroundColor, value: NSColor(Color.clear), range: place)
            text.addAttribute(.font, value: NSFont.systemFont(ofSize: 0.1),
                              range: NSRange(location: place.location + 1, length: place.length - 2))
            text.addAttribute(.kern, value: max(chipWidth(placeholder) - edges, 0), range: last)
            text.addAttribute(.notesTemplateToken, value: NSNumber(value: place.location), range: place)
        }
    }
}

// MARK: - 4. CONTROLLER
extension NotesBlockEditorController {
    /// Turns this editor into the editor of a template layout.
    func editAsLayout(isReadOnly: Bool, accessibilityLabel: String) {
        isLayoutDocument = true
        let chips = NotesTemplateChipView(controller: self)
        chips.frame = textView.bounds
        chips.autoresizingMask = [.width, .height]
        textView.addSubview(chips)
        chipView = chips
        textView.setAccessibilityLabel(accessibilityLabel)
        textView.isEditable = !isReadOnly
        // A rich copy would carry the words a chip hides, so a layout copies as it is written.
        textView.copiesPlainText = { true }
        textView.copiedSource = { [weak self] in $0.length > 0 ? self?.source(of: $0) : nil }
        textView.cutSource = { [weak self] in self?.cutStoredSource(of: $0) ?? false }
        textView.followsInPage = { [weak self] in self?.revealInPage($0) }
        // The page around the editor scrolls, and the editor is as high as its text.
        scrollView.hasVerticalScroller = false
        (scrollView as? NotesEditorScrollView)?.passesScrollOn = true
        applyStylesPreservingSelection()
    }

    /// The braces the page draws, leaving out the blocks that show as drawn Markdown.
    var layoutTokens: [TemplateLayoutText.Token] {
        let text = textView.string as NSString
        return visibleBlocks.flatMap { block -> [TemplateLayoutText.Token] in
            guard !drawnBlockIDs.contains(block.id), let range = displayRange(for: block.id),
                  NSMaxRange(range) <= text.length else { return [] }
            return TemplateLayoutText.tokens(in: text.substring(with: range)).map {
                TemplateLayoutText.Token(range: NSRange(location: range.location + $0.range.location,
                                                        length: $0.range.length),
                                         placeholder: $0.placeholder)
            }
        }
    }

    var chipRanges: [NSRange] { layoutTokens.filter { $0.placeholder != nil }.map(\.range) }

    /// Where every line that holds a broken pair of braces stands in the text view, with all the
    /// rows it wraps over. A line with two broken pairs counts once.
    var brokenLineFrames: [CGRect] {
        let text = textView.string as NSString
        var seen: Set<Int> = []
        return layoutTokens.filter { $0.placeholder == nil }.compactMap { token in
            var start = 0, contentsEnd = 0
            text.getLineStart(&start, end: nil, contentsEnd: &contentsEnd, for: token.range)
            guard seen.insert(start).inserted else { return nil }
            return frame(of: NSRange(location: start, length: contentsEnd - start), allRows: true)
        }
    }

    /// Whether typing completed or broke a pair of braces since the page was last styled.
    var needsChipRestyle: Bool {
        guard let storage = textView.textStorage else { return false }
        func styled(_ key: NSAttributedString.Key) -> [NSRange] {
            var found: [NSRange] = []
            storage.enumerateAttribute(key, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
                if value != nil { found.append(range) }
            }
            return found
        }
        let tokens = layoutTokens
        return styled(.notesTemplateToken) != tokens.filter { $0.placeholder != nil }.map(\.range)
            || styled(.notesTemplateBroken) != tokens.filter { $0.placeholder == nil }.map(\.range)
    }

    /// Makes a Delete key beside a chip take the whole chip, by selecting it before the text view
    /// runs the key.
    func selectWholeChip(for command: Selector) {
        let backward = [#selector(NSResponder.deleteBackward(_:)), #selector(NSResponder.deleteWordBackward(_:))]
        let forward = [#selector(NSResponder.deleteForward(_:)), #selector(NSResponder.deleteWordForward(_:))]
        let selection = textView.selectedRange()
        guard textView.isEditable, selection.length == 0, backward.contains(command) || forward.contains(command),
              let chip = TemplateLayoutText.chipToDelete(caret: selection.location,
                                                         forward: forward.contains(command), in: chipRanges)
        else { return }
        textView.setSelectedRange(chip)
    }

    @objc func textView(_ textView: NSTextView, willChangeSelectionFromCharacterRange old: NSRange,
                        toCharacterRange new: NSRange) -> NSRange {
        guard isLayoutDocument, !textView.hasMarkedText() else { return new }
        return TemplateLayoutText.snapped(new, from: old, around: chipRanges)
    }

    /// The height of the whole text, so the page around the editor can hold all of it.
    var documentHeight: CGFloat {
        textLayoutManager.ensureLayout(for: textLayoutManager.documentRange)
        let used = textLayoutManager.usageBoundsForTextContainer.maxY + textView.textContainerOrigin.y
        let framed = (blockFrames.values.map(\.maxY).max() ?? 0) + textView.scrolledPast
        let line = rem(NotesEditorMetrics.bodyLineHeight + NotesEditorMetrics.bodyLineSpacing)
        // The caret on an empty last line needs its room before that line has any text.
        return ceil(max(used, framed + (textView.string.hasSuffix("\n") ? line : 0), line))
    }

    /// Whether words are selected in the layout while it has the keyboard, so a mark can go on them.
    var holdsSelectedText: Bool {
        textView.isEditable && textView.window?.firstResponder === textView && textView.selectedRange().length > 0
    }

    /// Selects the first broken pair of braces and brings it into view in the page around. One in a
    /// drawn block, such as a table, opens that block as written. With no broken pair, a diagnostic
    /// that names no token still moves the caret to the place it counts and scrolls there.
    func selectFirstBrokenPlaceholder(fallback: NSRange? = nil) {
        if let broken = TemplateLayoutText.tokens(in: textView.string).first(where: { $0.placeholder == nil })?.range {
            takeKeyboard(at: broken)
            revealInPageAfterDraw()
            return
        }
        guard let fallback else {
            takeKeyboard()
            return
        }
        let length = (textView.string as NSString).length
        takeKeyboard(at: NSRange(location: min(max(fallback.location, 0), length), length: 0))
        revealInPageAfterDraw()
    }

    /// Scrolls the page to the caret once a drawn block has opened and changed the height.
    private func revealInPageAfterDraw() {
        // A drawn block that opens changes height a turn later, and the page follows after that.
        DispatchQueue.main.async {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                revealInPage(textView.selectedRange())
            }
        }
    }

    /// Scrolls the page around the editor to a place in the text. The editor is as high as its text,
    /// so it has nothing of its own to scroll.
    func revealInPage(_ range: NSRange) {
        let length = textView.string.utf16.count
        guard let page = scrollView.superview, length > 0 else { return }
        let place = range.length > 0 ? range
            : NSRange(location: min(max(range.location - 1, 0), length - 1), length: 1)
        guard let found = frame(of: place) else { return }
        page.scrollToVisible(textView.convert(found.insetBy(dx: 0, dy: -TranscriberTheme.spacing24), to: page))
    }

    /// Where a range of the page stands in the text view: its first row, or all its rows.
    func frame(of range: NSRange, allRows: Bool = false) -> CGRect? {
        let storage = contentStorage
        guard let from = storage.location(storage.documentRange.location, offsetBy: range.location),
              let to = storage.location(from, offsetBy: range.length),
              let textRange = NSTextRange(location: from, end: to) else { return nil }
        var found: CGRect?
        textLayoutManager.enumerateTextSegments(in: textRange, type: .standard, options: []) { _, rect, _, _ in
            found = found.map { $0.union(rect) } ?? rect
            return allRows
        }
        let origin = textView.textContainerOrigin
        return found?.offsetBy(dx: origin.x, dy: origin.y)
    }

    /// The stored Markdown of what is selected: whole blocks with their marks and the blank lines
    /// between them, and the words alone of a block selected in part.
    func source(of selection: NSRange) -> String {
        let text = page.shownText as NSString
        if selection.location == 0, selection.length >= text.length { return document.serialized() }
        let end = NSMaxRange(selection)
        var result = ""
        var former: Int?
        for (index, block) in document.blocks.enumerated() {
            guard let range = page.blockRanges[block.id], range.location <= end,
                  NSMaxRange(range) >= selection.location else { continue }
            if let former {
                result += document.blocks[former].trailingTerminator
                if former < document.gaps.count { result += document.gaps[former] }
            }
            former = index
            let lower = max(selection.location, range.location), upper = min(end, NSMaxRange(range))
            if lower == range.location, upper == NSMaxRange(range), range.length > 0 {
                result += String(block.serializedSource(lineEnding: document.lineEnding)
                    .dropLast(block.trailingTerminator.count))
            } else {
                result += text.substring(with: NSRange(location: lower, length: max(upper - lower, 0)))
            }
        }
        return result
    }

    /// Cuts the stored text a copy of the selection would write, so what Cut takes out of the
    /// layout is what it puts on the pasteboard. Whole blocks go with their marker and one
    /// separator beside them, and a cut of the whole page clears the blank lines around the text
    /// too. A selection that ends inside a block keeps the rendered deletion. Answers true when
    /// the stored text was cut, as one undo step.
    func cutStoredSource(of selection: NSRange) -> Bool {
        let shown = page.shownText as NSString
        let wholePage = selection.location == 0 && selection.length >= shown.length
        // The blocks the selection touches, with whether it covers each one whole.
        var touched: [(index: Int, whole: Bool)] = []
        for (index, block) in document.blocks.enumerated() {
            guard let range = page.blockRanges[block.id], range.location <= NSMaxRange(selection),
                  NSMaxRange(range) >= selection.location else { continue }
            let lower = max(selection.location, range.location)
            let upper = min(NSMaxRange(selection), NSMaxRange(range))
            touched.append((index, range.length > 0 && lower == range.location && upper == NSMaxRange(range)))
        }
        guard !touched.isEmpty, wholePage || touched.allSatisfy({ $0.whole }) else { return false }
        if wholePage {
            // The copy holds the whole stored text, the blank lines around it included, so the
            // cut clears all of it.
            replaceSource("")
            return true
        }
        // Where each block's stored source starts in the serialized text.
        var starts: [Int] = []
        var offset = document.prefix.utf16.count
        for (index, block) in document.blocks.enumerated() {
            starts.append(offset)
            offset += block.serializedSource(lineEnding: document.lineEnding).utf16.count
            if index < document.gaps.count { offset += document.gaps[index].utf16.count }
        }
        let first = touched[0].index, last = touched[touched.count - 1].index
        // The stored range the copy maps: the touched blocks with their markers, without the last
        // one's line ending.
        var lower = starts[first]
        var upper = starts[last] + document.blocks[last].serializedSource(lineEnding: document.lineEnding).utf16.count
            - document.blocks[last].trailingTerminator.utf16.count
        // One separator beside the cut blocks goes with them, so no empty marker or blank line is
        // left behind: the one after them, or the one before when they are the last blocks.
        if last + 1 < document.blocks.count {
            upper = starts[last + 1]
        } else if first > 0 {
            let before = document.blocks[first - 1]
            lower = starts[first - 1] + before.serializedSource(lineEnding: document.lineEnding).utf16.count
                - before.trailingTerminator.utf16.count
        }
        let stored = document.serialized() as NSString
        replaceSource(stored.replacingCharacters(in: NSRange(location: lower, length: upper - lower), with: ""))
        return true
    }
}

// MARK: - 5. SESSION
extension NotesBlockEditorSession {
    func editAsLayout(_ layout: NotesLayoutDocument) {
        self.layout = layout
        controller.editAsLayout(isReadOnly: layout.isReadOnly, accessibilityLabel: layout.accessibilityLabel)
        let menuKeys = controller.onKeyCommand
        controller.onKeyCommand = { [weak controller] command in
            controller?.selectWholeChip(for: command)
            return menuKeys?(command) ?? false
        }
        // The formatting keys change the document without the text view, so it cannot refuse them.
        if layout.isReadOnly { controller.textView.onMark = nil }
    }

    /// Types a placeholder where the caret is, as one undo step, and gives the editor the keyboard.
    /// With no caret set yet it goes on a line of its own at the end, never onto the last heading.
    func insertPlaceholder(_ placeholder: MeetingTemplatePlaceholder) {
        if controller.caretIsPlaced {
            // An end of the selection inside a chip would cut the placeholder in two.
            let chosen = controller.textView.selectedRange()
            let place = TemplateLayoutText.snapped(chosen, from: chosen, around: controller.chipRanges)
            controller.insertOwnStep(placeholder.token, replacing: place)
            controller.takeKeyboard()
        } else if controller.textView.string.isEmpty {
            controller.insertOwnStep(placeholder.token, replacing: NSRange(location: 0, length: 0))
            controller.takeKeyboard()
        } else {
            controller.addMark(placeholder.token)
        }
    }

    /// A placeholder chosen in the insert menu. A typed slash and its letters give way to it, and
    /// the menu of the plus fills an empty line or starts one below.
    func insertSlashPlaceholder(_ placeholder: MeetingTemplatePlaceholder, in blockID: UUID, typed: Bool,
                                letters: String) {
        let text = controller.textView.string as NSString
        if typed {
            let length = letters.utf16.count + 1
            let range = NSRange(location: controller.textView.selectedRange().location - length, length: length)
            guard range.location >= 0, NSMaxRange(range) <= text.length,
                  text.substring(with: range) == "/" + letters else { return }
            controller.insertOwnStep(placeholder.token, replacing: range)
        } else if let place = controller.displayRange(for: blockID), place.length == 0 {
            controller.insertOwnStep(placeholder.token, replacing: place)
        } else {
            controller.perform(.addLine(below: blockID, placeholder.token))
        }
    }

    /// Other text for the whole layout, as one step Undo takes back.
    func replaceLayout(with text: String) {
        controller.replaceSource(text)
        document = controller.document
    }

    /// The layout as the draft holds it after it was edited elsewhere. The change is one undo step.
    func showLayout(_ text: String) {
        guard !text.isIdentical(to: controller.markdown) else { return }
        replaceLayout(with: text)
    }

    /// The text as the store kept it, which may have lost blank lines around it. The caret and the
    /// undo steps stay.
    func adoptSavedLayout(_ text: String) {
        controller.adoptSource(text)
        document = controller.document
    }
}

// MARK: - 6. SCROLL VIEW
/// The scroll view of the editor. A page that scrolls around the editor gets the wheel.
final class NotesEditorScrollView: NSScrollView {
    var passesScrollOn = false
    /// True while the page around the editor scrolls, so the text never stays taller than the view.
    var holdsWholeText = false {
        didSet { if holdsWholeText { fitText() } }
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        if holdsWholeText { fitText() }
    }

    /// A text view keeps a former, larger height, which would leave it something to scroll.
    private func fitText() {
        guard let text = documentView as? NSTextView else { return }
        let height = max(text.minSize.height, contentSize.height)
        if text.frame.height > height + 0.5 { text.setFrameSize(NSSize(width: text.frame.width, height: height)) }
    }

    override func scrollWheel(with event: NSEvent) {
        guard passesScrollOn else {
            super.scrollWheel(with: event)
            return
        }
        nextResponder?.scrollWheel(with: event)
    }
}

// MARK: - 7. CHIPS
/// Draws the chips over their characters. It lies inside the text view, so it moves with the text,
/// and takes no click. When the broken lines move it has the band behind them drawn again.
final class NotesTemplateChipView: NSView {
    private weak var controller: NotesBlockEditorController?
    weak var band: NSView?
    private var bandedLines: [CGRect] = []

    init(controller: NotesBlockEditorController) {
        self.controller = controller
        super.init(frame: .zero)
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard let controller else { return }
        let brokenLines = controller.brokenLineFrames
        if brokenLines != bandedLines {
            bandedLines = brokenLines
            band?.needsDisplay = true
        }
        let selection = controller.textView.selectedRange()
        for token in controller.layoutTokens {
            guard let placeholder = token.placeholder,
                  let first = controller.frame(of: NSRange(location: token.range.location, length: 1))
            else { continue }
            let height = min(rem(NotesEditorMetrics.chipHeight), first.height)
            let chip = NSRect(x: first.minX, y: first.midY - height / 2,
                              width: TemplateLayoutText.chipWidth(placeholder), height: height)
                .insetBy(dx: TranscriberTheme.hairline, dy: 0)
            let isSelected = NSIntersectionRange(selection, token.range).length > 0
            let path = NSBezierPath(roundedRect: chip, xRadius: TranscriberTheme.cornerTiny,
                                    yRadius: TranscriberTheme.cornerTiny)
            NSColor(isSelected ? TranscriberTheme.textSelection : TranscriberTheme.surfacePrimary).setFill()
            path.fill()
            NSColor(TranscriberTheme.surfaceBorder).setStroke()
            path.lineWidth = TranscriberTheme.hairline
            path.stroke()
            let name = NSAttributedString(string: placeholder.readableName, attributes: [
                .font: TemplateLayoutText.chipFont(factor: TranscriberTheme.zoom.factor),
                .foregroundColor: NSColor(TranscriberTheme.textPrimary),
            ])
            let size = name.size()
            name.draw(at: NSPoint(x: chip.midX - size.width / 2, y: chip.midY - size.height / 2))
        }
    }
}

// MARK: - 8. BROKEN LINE BAND
/// The tint behind every line of a layout that holds a broken pair of braces. The well around the
/// editor draws it, because the text view of the editor stops short of the well on both sides and
/// the band runs from one edge of the well to the other.
struct NotesTemplateBrokenLineBand: NSViewRepresentable {
    let handle: NotesEditorHandle
    /// The text the editor shows, so that a change of it draws the band again.
    let text: String

    func makeNSView(context: Context) -> NotesTemplateBandView { NotesTemplateBandView(handle: handle) }

    func updateNSView(_ view: NotesTemplateBandView, context: Context) {
        view.needsDisplay = true
    }
}

final class NotesTemplateBandView: NSView {
    private let handle: NotesEditorHandle

    init(handle: NotesEditorHandle) {
        self.handle = handle
        super.init(frame: .zero)
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsDisplay = true
    }

    /// The bands in this view: the whole width, as high as each broken line.
    var bands: [NSRect] {
        guard let controller = handle.session?.controller else { return [] }
        (controller.chipView as? NotesTemplateChipView)?.band = self
        return controller.brokenLineFrames.map { line in
            let placed = convert(line, from: controller.textView)
            return NSRect(x: 0, y: placed.minY, width: bounds.width, height: placed.height)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(TranscriberTheme.destructiveText)
            .withAlphaComponent(TranscriberTheme.destructiveTintRest).setFill()
        for band in bands { NSBezierPath(rect: band).fill() }
    }
}
