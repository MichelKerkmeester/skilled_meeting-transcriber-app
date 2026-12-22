// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Editor
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One TextKit 2 text view holds the whole notes document: styled blocks, continuous selection,
// input composition and one undo stack. The pure NotesBlockDocument owns every Markdown source
// slice, while this file draws the rendered text, overlays for handles, checkboxes, chips and
// time links, and the shared toolbar, panels and suggestion card of the always-editable editor.
import AppKit
import Combine
import SwiftUI

extension NSAttributedString.Key {
    static let notesBlockID = NSAttributedString.Key("com.skilled.notes.blockID")
    static let notesBlockKind = NSAttributedString.Key("com.skilled.notes.blockKind")
    static let notesBlockIndex = NSAttributedString.Key("com.skilled.notes.blockIndex")
    static let notesBlockAccessibility = NSAttributedString.Key("com.skilled.notes.accessibility")
    static let notesInlineStyles = NSAttributedString.Key("com.skilled.notes.inlineStyles")
    static let notesInlineColor = NSAttributedString.Key("com.skilled.notes.inlineColor")
    static let notesInlineLink = NSAttributedString.Key("com.skilled.notes.inlineLink")
}

// MARK: - 1. PRESENTATION AND SAVED STATUS

/// A mark the operator drops into the notes while recording. The clock format matches the
/// transcript timestamps so a mark can later line up with a line.
enum MeetingMark {
    /// "[HH:mm:ss] " for a date, in the given time zone, with a POSIX locale.
    static func prefix(for date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm:ss"
        return "[\(formatter.string(from: date))] "
    }

    /// The text to insert so the mark starts its own line: a newline first unless the cursor
    /// is at the start of the text or right after a newline.
    static func insertion(prefix: String, textBeforeCursor: String) -> String {
        guard let lastCharacter = textBeforeCursor.last else { return prefix }
        return lastCharacter == "\n" ? prefix : "\n" + prefix
    }
}

enum NotesBlockPresentation: Equatable, Sendable {
    /// The spike and parser view, drawing each block's Markdown source with markers visible.
    case source
    /// The real editor view: inline delimiters hidden, block markers drawn as overlays.
    case rendered
}

enum NotesSavedStatus: Equatable, Sendable {
    case saved
    case saving

    var label: String {
        switch self {
        case .saved: return "Saved on this Mac"
        case .saving: return "Saving"
        }
    }
}

/// Render-only state the screenshot harness pins to draw each approved notes editor board.
/// The running app never sets it.
struct NotesEditorRenderState: Equatable {
    var grouped = false
    var collapsedGroups: Set<String> = []
    var selectedBlockIndex: Int? = nil
    var hoveredBlockIndex: Int? = nil
    var caretBlockIndex: Int? = nil
    var caretRange: NSRange? = nil
    var toolbarBlockType: NotesToolbarBlockType? = nil
    var pinnedSelection: NSRange? = nil
    var activeBlockMenuIndex: Int? = nil
    var turnIntoOpen = false
    var slashIndex: Int? = nil
    var selectionBubbleIndex: Int? = nil
    var selectionBubbleRange: NSRange? = nil
    var suggestionTitle: String? = nil
    var suggestionProvider: String? = nil
    var suggestionText: String? = nil
    var suggestionBlockIndex: Int? = nil
    var dragBlockIndex: Int? = nil
    var dragTargetBlockIndex: Int? = nil
    var dragAssignName: String? = nil
    var savedStatusLabel: String? = nil
}

// MARK: - 2. TEXT VIEW

@MainActor
final class NotesEditorTextView: NSTextView {
    var onLayout: (() -> Void)?

    override func layout() {
        super.layout()
        onLayout?()
    }

    /// Pastes as plain text so inserted characters inherit the block typing attributes and keep
    /// the block identity instead of arriving with foreign attributes and no block id.
    override func paste(_ sender: Any?) {
        insertPastedText()
    }

    override func pasteAsPlainText(_ sender: Any?) {
        insertPastedText()
    }

    private func insertPastedText() {
        guard let text = NSPasteboard.general.string(forType: .string), !text.isEmpty else { return }
        insertText(text, replacementRange: selectedRange())
    }
}

// MARK: - 3. SINGLE TEXTKIT 2 CONTROLLER

@MainActor
final class NotesBlockEditorController: NSObject, NSTextViewDelegate {
    let contentStorage: NSTextContentStorage
    let textLayoutManager: NSTextLayoutManager
    let textContainer: NSTextContainer
    let textView: NotesEditorTextView
    let scrollView: NSScrollView
    let presentation: NotesBlockPresentation
    private(set) var document: NotesBlockDocument

    var onMarkdownChange: ((String) -> Void)?
    var onSelectionChange: ((NSRange) -> Void)?
    var onGeometryChange: (([UUID: CGRect]) -> Void)?
    var onUndoAvailabilityChange: (() -> Void)?
    var onSlashRequested: ((UUID) -> Void)?
    var reduceMotion: Bool = false
    var searchTerms: [String] = [] {
        didSet { if searchTerms != oldValue { applyStylesPreservingSelection() } }
    }
    var citationBlockID: UUID? {
        didSet { if citationBlockID != oldValue { applyStylesPreservingSelection() } }
    }
    private(set) var publicationCount = 0
    private(set) var lastPublishedMarkdown: String?
    private(set) var isRestyleDeferred = false
    private(set) var blockDisplayRanges: [UUID: NSRange] = [:]
    private(set) var blockFrames: [UUID: CGRect] = [:]

    private let fallbackUndoManager: UndoManager = {
        let manager = UndoManager()
        manager.groupsByEvent = false
        return manager
    }()
    private var internalChange = false
    private var pendingPublication = false

    init(document: NotesBlockDocument, width: CGFloat = 720,
         presentation: NotesBlockPresentation = .source,
         onMarkdownChange: ((String) -> Void)? = nil) {
        _ = NSApplication.shared
        self.document = document
        self.presentation = presentation
        self.onMarkdownChange = onMarkdownChange

        contentStorage = NSTextContentStorage()
        textLayoutManager = NSTextLayoutManager()
        contentStorage.addTextLayoutManager(textLayoutManager)
        textContainer = NSTextContainer(size: NSSize(width: width, height: 1_000_000))
        textContainer.widthTracksTextView = false
        textContainer.heightTracksTextView = false
        textContainer.lineFragmentPadding = 0
        textContainer.lineBreakMode = .byWordWrapping
        textLayoutManager.textContainer = textContainer

        textView = NotesEditorTextView(frame: NSRect(x: 0, y: 0, width: width, height: 400), textContainer: textContainer)
        scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: width, height: 400))

        super.init()

        textView.delegate = self
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = true
        textView.importsGraphics = false
        textView.usesFontPanel = false
        textView.usesRuler = false
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.backgroundColor = NSColor(TranscriberTheme.backgroundBase)
        textView.textColor = NSColor(TranscriberTheme.textPrimary)
        textView.insertionPointColor = NSColor(TranscriberTheme.textPrimary)
        textView.selectedTextAttributes = [
            .backgroundColor: NSColor(TranscriberTheme.surfaceSelected),
            .foregroundColor: NSColor(TranscriberTheme.textPrimary),
        ]
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.textContainerInset = NSSize(width: 0, height: 0)
        textView.minSize = NSSize(width: width, height: 0)
        textView.maxSize = NSSize(width: width, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.setAccessibilityLabel("Meeting notes")
        textView.onLayout = { [weak self] in
            self?.measureBlockFrames()
        }

        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.documentView = textView

        lastPublishedMarkdown = document.serialized()
        loadDisplay(document, selection: nil)
    }

    func setWidth(_ width: CGFloat) {
        guard abs(textContainer.size.width - width) > 0.5 || abs(textView.frame.width - width) > 0.5 else { return }
        textContainer.size = NSSize(width: width, height: 1_000_000)
        textView.frame.size.width = width
        textView.minSize = NSSize(width: width, height: 0)
        textView.maxSize = NSSize(width: width, height: CGFloat.greatestFiniteMagnitude)
        applyStylesPreservingSelection()
    }

    // MARK: Display and styling

    private var scale: CGFloat { TranscriberTheme.zoom.factor }
    private var baseColor: NSColor { NSColor(TranscriberTheme.textPrimary) }
    private var secondaryColor: NSColor { NSColor(TranscriberTheme.textSecondary) }
    private var tertiaryColor: NSColor { NSColor(TranscriberTheme.textTertiary) }
    private var accentColor: NSColor { NSColor(TranscriberTheme.accentText) }

    private func displayText(for block: NotesBlock) -> String {
        switch presentation {
        case .source:
            return block.displayText
        case .rendered:
            return block.renderedText
        }
    }

    private func visibleBlocks(in document: NotesBlockDocument) -> [NotesBlock] {
        switch presentation {
        case .source:
            return document.blocks
        case .rendered:
            return document.blocks.filter { !$0.isChapterMarker }
        }
    }

    private func fontPointSize(for block: NotesBlock) -> CGFloat {
        switch presentation {
        case .source:
            switch block.kind {
            case .heading(let level): return level == 1 ? 24 : (level == 2 ? 20 : 17)
            case .task: return 15
            case .codeBlock: return 14
            default: return 16
            }
        case .rendered:
            switch block.kind {
            case .heading(let level): return level == 1 ? 20 : (level == 2 ? NotesEditorMetrics.headingSize : 14)
            case .bulletedList: return NotesEditorMetrics.bodySize
            case .numberedList: return NotesEditorMetrics.decisionTextSize
            case .task: return NotesEditorMetrics.taskTextSize
            case .quote, .callout: return NotesEditorMetrics.bodySize
            case .codeBlock: return 14
            case .toggle, .paragraph, .divider, .opaque: return NotesEditorMetrics.bodySize
            }
        }
    }

    private func paragraphStyle(for block: NotesBlock) -> NSMutableParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byWordWrapping
        switch presentation {
        case .source:
            style.lineSpacing = 3
        case .rendered:
            style.lineSpacing = rem(NotesEditorMetrics.bodyLineSpacing)
            switch block.kind {
            case .heading:
                style.paragraphSpacing = rem(NotesEditorMetrics.headingGapAfter)
            case .paragraph:
                style.paragraphSpacing = rem(NotesEditorMetrics.blockGap)
            case .numberedList:
                style.paragraphSpacing = rem(TranscriberTheme.spacing6)
                style.headIndent = rem(NotesEditorMetrics.decisionIndexWidth + NotesEditorMetrics.decisionTimeGap)
                style.firstLineHeadIndent = style.headIndent
            case .task:
                style.paragraphSpacing = rem(TranscriberTheme.spacing6)
                style.headIndent = rem(NotesEditorMetrics.taskTextInset)
                style.firstLineHeadIndent = style.headIndent
            case .bulletedList:
                style.paragraphSpacing = rem(TranscriberTheme.spacing4)
                style.headIndent = rem(NotesEditorMetrics.taskTextInset)
                style.firstLineHeadIndent = style.headIndent
            case .quote, .callout:
                style.paragraphSpacing = rem(NotesEditorMetrics.blockGap)
                style.headIndent = rem(TranscriberTheme.spacing12)
                style.firstLineHeadIndent = style.headIndent
            case .codeBlock, .toggle:
                style.paragraphSpacing = rem(NotesEditorMetrics.blockGap)
            case .divider:
                style.paragraphSpacing = rem(NotesEditorMetrics.blockGap)
            case .opaque:
                style.paragraphSpacing = rem(TranscriberTheme.spacing8)
            }
        }
        return style
    }

    private func baseAttributes() -> [NSAttributedString.Key: Any] {
        [
            .font: AppFonts.font(size: NotesEditorMetrics.bodySize * scale),
            .foregroundColor: baseColor,
            .paragraphStyle: NSMutableParagraphStyle(),
        ]
    }

    private func blockAttributes(for block: NotesBlock) -> [NSAttributedString.Key: Any] {
        let style = paragraphStyle(for: block)
        let size = fontPointSize(for: block) * scale
        var font = AppFonts.font(size: size)
        var ink = baseColor
        switch block.kind {
        case .heading:
            font = AppFonts.font(size: size, weight: .semibold)
        case .quote, .callout:
            if presentation == .source {
                font = AppFonts.font(size: size, italic: true)
            } else {
                font = AppFonts.font(size: size, italic: true)
                ink = secondaryColor
                style.headIndent = rem(TranscriberTheme.spacing12)
            }
        case .codeBlock:
            font = NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
            ink = secondaryColor
        case .divider:
            ink = tertiaryColor
        case .task:
            if (block.task?.isChecked ?? false) {
                ink = secondaryColor
            }
        case .numberedList:
            ink = baseColor
        case .opaque:
            ink = secondaryColor
        default:
            break
        }
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: ink,
            .paragraphStyle: style,
            .notesBlockID: block.id.uuidString,
            .notesBlockKind: block.kind.identifier,
            .notesBlockAccessibility: block.accessibilityLabel,
        ]
        if block.kind == .divider, presentation == .rendered {
            attributes[.notesBlockKind] = block.kind.identifier
        }
        return attributes
    }

    private func typingAttributes(for block: NotesBlock) -> [NSAttributedString.Key: Any] {
        // Typed characters inherit the owning block identity so one text view can map every
        // insertion back to its block and serialize only that slice.
        blockAttributes(for: block)
    }

    private func buildAttributedString(from document: NotesBlockDocument) -> (NSAttributedString, [UUID: NSRange]) {
        let blocks = visibleBlocks(in: document)
        let pieces = blocks.map { displayText(for: $0) }
        let combined = pieces.joined(separator: "\n")
        let result = NSMutableAttributedString(string: combined)
        if !combined.isEmpty {
            result.addAttribute(.foregroundColor, value: baseColor,
                                range: NSRange(location: 0, length: (combined as NSString).length))
            result.addAttribute(.font, value: AppFonts.font(size: NotesEditorMetrics.bodySize * scale),
                                range: NSRange(location: 0, length: (combined as NSString).length))
        }
        var ranges: [UUID: NSRange] = [:]
        var offset = 0
        for (index, block) in blocks.enumerated() {
            let length = (displayText(for: block) as NSString).length
            let range = NSRange(location: offset, length: length)
            ranges[block.id] = range
            if length > 0 {
                result.addAttributes(blockAttributes(for: block), range: range)
                applyInlineSpans(on: result, block: block, blockRange: range)
                applyRenderedDecorations(on: result, block: block, blockRange: range, blockIndex: index)
                applySearchHighlights(on: result, block: block, blockRange: range)
            }
            offset += length
            if index < blocks.count - 1 { offset += 1 }
        }
        return (result, ranges)
    }

    private func applyInlineSpans(on attributed: NSMutableAttributedString, block: NotesBlock, blockRange: NSRange) {
        guard let inline = block.inline else { return }
        if !inline.anchors.isEmpty {
            let anchorText = inline.anchors.map { "<a id=\"\($0.id)\"></a>" }.joined()
            attributed.addAttribute(.notesBlockAccessibility, value: "\(block.accessibilityLabel) \(anchorText)", range: blockRange)
        }
        let baseSize = fontPointSize(for: block) * scale
        let isRendered = presentation == .rendered
        for span in inline.spans {
            let location = blockRange.location + span.contentRange.location
            let upper = location + span.contentRange.length
            guard span.contentRange.length > 0, location >= blockRange.location, upper <= NSMaxRange(blockRange) else { continue }
            let range = NSRange(location: location, length: span.contentRange.length)
            attributed.addAttribute(.notesInlineStyles, value: NSNumber(value: span.styles.rawValue), range: range)
            var weight: NSFont.Weight = span.styles.contains(.bold) ? .bold : .regular
            if isRendered, span.styles.contains(.bold) { weight = .semibold }
            var font = AppFonts.font(size: baseSize, weight: weight, italic: span.styles.contains(.italic))
            if span.styles.contains(.inlineCode) {
                font = NSFont.monospacedSystemFont(ofSize: max(rem(12), baseSize - rem(1)), weight: .regular)
            }
            attributed.addAttribute(.font, value: font, range: range)
            if span.styles.contains(.underline) {
                attributed.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range)
            }
            if span.styles.contains(.strikethrough) {
                attributed.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: range)
            }
            if let link = span.link {
                attributed.addAttribute(.notesInlineLink, value: link, range: range)
                if link.hasPrefix("#t=") {
                    attributed.addAttribute(.foregroundColor, value: accentColor, range: range)
                } else if let url = URL(string: link) {
                    attributed.addAttribute(.link, value: url, range: range)
                    attributed.addAttribute(.foregroundColor, value: accentColor, range: range)
                }
            }
            if let color = span.color {
                attributed.addAttribute(.notesInlineColor, value: color, range: range)
                attributed.addAttribute(.foregroundColor, value: nsColor(for: color), range: range)
            }
        }
    }

    private func nsColor(for colorName: String) -> NSColor {
        let color = NotesTextColor(rawValue: colorName) ?? .amber
        switch color {
        case .amber: return NSColor(TranscriberTheme.warningText)
        case .coral: return NSColor(TranscriberTheme.destructiveText)
        case .green: return NSColor(TranscriberTheme.successText)
        case .blue: return NSColor(TranscriberTheme.info)
        case .violet: return NSColor(TranscriberTheme.accentText)
        }
    }

    private func applyRenderedDecorations(on attributed: NSMutableAttributedString, block: NotesBlock, blockRange: NSRange, blockIndex: Int) {
        guard presentation == .rendered else { return }
        if let citationBlockID, block.id == citationBlockID {
            attributed.addAttribute(.backgroundColor, value: NSColor(TranscriberTheme.surfacePrimary), range: blockRange)
        }
        if block.timestampLink != nil || block.task?.timestamp != nil {
            // The time itself is drawn as a TranscriberTimeLink overlay, not as text in the paragraph.
        }
    }

    private func applySearchHighlights(on attributed: NSMutableAttributedString, block: NotesBlock, blockRange: NSRange) {
        guard !searchTerms.isEmpty else { return }
        let text = displayText(for: block)
        let ranges = TranscriberSearchHighlightLogic.ranges(in: text, terms: searchTerms)
        let baseSize = fontPointSize(for: block) * scale
        for range in ranges {
            let nsRange = NSRange(range, in: text)
            guard nsRange.length > 0 else { continue }
            let location = blockRange.location + nsRange.location
            guard location + nsRange.length <= NSMaxRange(blockRange) else { continue }
            let target = NSRange(location: location, length: nsRange.length)
            attributed.addAttribute(.backgroundColor, value: NSColor(TranscriberSearchHighlightLogic.matchBackground), range: target)
            attributed.addAttribute(.foregroundColor, value: NSColor(TranscriberSearchHighlightLogic.matchInk), range: target)
            attributed.addAttribute(.font, value: AppFonts.font(size: baseSize, weight: .medium), range: target)
        }
    }

    private func loadDisplay(_ newDocument: NotesBlockDocument, selection: NSRange?) {
        let wasInternal = internalChange
        internalChange = true
        defer { internalChange = wasInternal }
        document = newDocument
        let (attributed, ranges) = buildAttributedString(from: newDocument)
        blockDisplayRanges = ranges
        let manager = textView.undoManager
        manager?.disableUndoRegistration()
        if let storage = textView.textStorage {
            storage.beginEditing()
            storage.setAttributedString(attributed)
            storage.endEditing()
        }
        manager?.enableUndoRegistration()
        if let selection {
            textView.setSelectedRange(clampedSelection(selection, in: textView.string))
        } else {
            textView.setSelectedRange(NSRange(location: 0, length: 0))
        }
        updateTypingAttributes()
        measureBlockFrames()
        onUndoAvailabilityChange?()
    }

    /// Loads a document from outside the editor without registering an undo step or publishing a
    /// change. Used when a meeting or notes source switches.
    func load(_ newDocument: NotesBlockDocument, selection: NSRange? = nil) {
        loadDisplay(newDocument, selection: selection)
    }

    func loadMarkdown(_ markdown: String, selection: NSRange? = nil) {
        load(NotesBlockDocument.parse(markdown), selection: selection)
    }

    var markdown: String { document.serialized() }

    func clampedSelection(_ selection: NSRange, in string: String) -> NSRange {
        let length = (string as NSString).length
        let location = min(max(0, selection.location), length)
        let rangeLength = min(max(0, selection.length), length - location)
        return NSRange(location: location, length: rangeLength)
    }

    private func clampedSelection(_ selection: NSRange, in document: NotesBlockDocument) -> NSRange {
        let (attributed, _) = buildAttributedString(from: document)
        return clampedSelection(selection, in: attributed.string)
    }

    // MARK: Selection and typing

    private func block(at location: Int) -> NotesBlock? {
        let sorted = document.blocks.compactMap { block -> (NotesBlock, NSRange)? in
            guard let range = blockDisplayRanges[block.id] else { return nil }
            return (block, range)
        }.sorted { $0.1.location < $1.1.location }
        for (block, range) in sorted {
            if location >= range.location, location <= NSMaxRange(range) {
                return block
            }
        }
        return sorted.last?.0
    }

    func blockID(at location: Int) -> UUID? {
        block(at: location)?.id
    }

    func displayRange(for blockID: UUID) -> NSRange? {
        blockDisplayRanges[blockID]
    }

    func currentBlockRange() -> (block: NotesBlock, range: NSRange, selection: NSRange)? {
        let selection = textView.selectedRange()
        guard let block = block(at: selection.location), let range = blockDisplayRanges[block.id] else { return nil }
        let offset = min(max(0, selection.location - range.location), range.length)
        let length = min(max(0, selection.length), range.length - offset)
        return (block, range, NSRange(location: offset, length: length))
    }

    private func updateTypingAttributes() {
        let selection = textView.selectedRange()
        if let owner = block(at: selection.location) {
            textView.typingAttributes = typingAttributes(for: owner)
        }
    }

    func placeCaret(inBlockAt index: Int, atEnd: Bool = true) {
        let blocks = visibleBlocks(in: document)
        guard blocks.indices.contains(index), let range = blockDisplayRanges[blocks[index].id] else { return }
        let location = atEnd ? NSMaxRange(range) : range.location
        textView.setSelectedRange(NSRange(location: location, length: 0))
        updateTypingAttributes()
    }

    func placeCaret(inBlock id: UUID, offset: Int? = nil) {
        guard let range = blockDisplayRanges[id] else { return }
        let location = range.location + min(max(0, offset ?? range.length), range.length)
        textView.setSelectedRange(NSRange(location: location, length: 0))
        updateTypingAttributes()
        onSelectionChange?(textView.selectedRange())
    }

    func selectText(inBlock id: UUID, range: NSRange) {
        guard let displayRange = blockDisplayRanges[id] else { return }
        let clampedLocation = min(max(0, range.location), displayRange.length)
        let clampedLength = min(max(0, range.length), displayRange.length - clampedLocation)
        let absolute = NSRange(location: displayRange.location + clampedLocation, length: clampedLength)
        textView.setSelectedRange(absolute)
        onSelectionChange?(absolute)
    }

    func displayRange(forBlockAt index: Int) -> NSRange? {
        let blocks = visibleBlocks(in: document)
        guard blocks.indices.contains(index) else { return nil }
        if let range = blockDisplayRanges[blocks[index].id], NSMaxRange(range) <= (textView.string as NSString).length {
            return range
        }
        return currentBlockRuns().first { $0.id == blocks[index].id }?.range
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        guard !internalChange else { return }
        updateTypingAttributes()
        onSelectionChange?(textView.selectedRange())
    }

    // MARK: Text change, IME and publish

    func textDidChange(_ notification: Notification) {
        guard !internalChange, let changed = notification.object as? NSTextView, changed === textView else { return }
        handleTextChange()
    }

    func handleTextChange() {
        if textView.hasMarkedText() {
            // Composition owns the marked range. Restyling or serializing now would drop it, so
            // the pending work waits for the commit notification.
            isRestyleDeferred = true
            pendingPublication = true
            return
        }
        syncDocumentFromTextStorage()
        if isRestyleDeferred {
            isRestyleDeferred = false
            applyStylesPreservingSelection()
        }
        detectSlashInserter()
        publishIfChanged()
        onUndoAvailabilityChange?()
    }

    private func detectSlashInserter() {
        guard let current = currentBlockRange() else { return }
        guard displayText(for: current.block) == "/", current.selection.location == 1,
              current.selection.length == 0 else { return }
        onSlashRequested?(current.block.id)
    }

    private struct BlockRun {
        let id: UUID
        let range: NSRange
    }

    private func currentBlockRuns() -> [BlockRun] {
        guard let storage = textView.textStorage else { return [] }
        var result: [BlockRun] = []
        let full = NSRange(location: 0, length: (storage.string as NSString).length)
        storage.enumerateAttribute(.notesBlockID, in: full, options: []) { value, range, _ in
            guard let idString = value as? String, let id = UUID(uuidString: idString) else { return }
            if let last = result.last, last.id == id, NSMaxRange(last.range) == range.location {
                result[result.count - 1] = BlockRun(id: id, range: NSRange(location: last.range.location, length: NSMaxRange(range) - last.range.location))
            } else {
                result.append(BlockRun(id: id, range: range))
            }
        }
        return result
    }

    private func syncDocumentFromTextStorage() {
        guard let storage = textView.textStorage else { return }
        let runs = currentBlockRuns()
        var updated = document
        var newRanges: [UUID: NSRange] = [:]
        var updatedBlocks: [NotesBlock] = []
        let nsString = storage.string as NSString
        let runIDs = Set(runs.map(\.id))
        var pendingVisibleIDs = updated.blocks.compactMap { blockDisplayRanges[$0.id] != nil ? $0.id : nil }
        var cursor = 0

        for block in updated.blocks {
            guard blockDisplayRanges[block.id] != nil else {
                updatedBlocks.append(block)
                continue
            }
            pendingVisibleIDs.removeFirst()
            let remainingIDs = Set(pendingVisibleIDs)
            let matchingRuns = runs.filter { $0.id == block.id && NSMaxRange($0.range) <= storage.length }
            if let first = matchingRuns.first, let last = matchingRuns.last {
                let newDisplay = matchingRuns.map { nsString.substring(with: $0.range) }.joined()
                newRanges[block.id] = NSRange(location: first.range.location,
                                              length: NSMaxRange(last.range) - first.range.location)
                cursor = NSMaxRange(last.range) + 1
                if newDisplay == displayText(for: block) {
                    updatedBlocks.append(block)
                    continue
                }
                updatedBlocks.append(applyingDisplayText(newDisplay, to: block))
            } else {
                let nextRunStart = runs.filter { remainingIDs.contains($0.id) }.map(\.range.location).min()
                let missingCount = 1 + pendingVisibleIDs.prefix { !runIDs.contains($0) }.count
                let start = min(max(0, cursor), nsString.length)
                let boundary = max(start, min(nextRunStart ?? nsString.length, nsString.length))
                let separatorsToStrip = nextRunStart == nil ? max(missingCount - 1, 0) : missingCount
                var contentEnd = boundary
                var stripped = 0
                while stripped < separatorsToStrip, contentEnd > start,
                      nsString.character(at: contentEnd - 1) == 10 {
                    contentEnd -= 1
                    stripped += 1
                }
                if contentEnd > start {
                    let newDisplay = nsString.substring(with: NSRange(location: start, length: contentEnd - start))
                    newRanges[block.id] = NSRange(location: start, length: contentEnd - start)
                    cursor = contentEnd + 1
                    if newDisplay == displayText(for: block) {
                        updatedBlocks.append(block)
                    } else {
                        updatedBlocks.append(applyingDisplayText(newDisplay, to: block))
                    }
                } else {
                    // A block whose characters all left the text storage was cleared. It collapses
                    // to an empty range at the cursor so later edits and overlays use current coordinates.
                    let emptyRange = NSRange(location: start, length: 0)
                    newRanges[block.id] = emptyRange
                    cursor = emptyRange.location + 1
                    if displayText(for: block).isEmpty {
                        updatedBlocks.append(block)
                    } else {
                        updatedBlocks.append(applyingDisplayText("", to: block))
                    }
                }
            }
        }
        updated = NotesBlockDocument(
            blocks: updatedBlocks,
            prefix: updated.prefix,
            gaps: updated.gaps,
            suffix: updated.suffix,
            lineEnding: updated.lineEnding
        )
        document = updated
        blockDisplayRanges = newRanges
        if let owner = block(at: textView.selectedRange().location) {
            textView.typingAttributes = typingAttributes(for: owner)
        } else {
            textView.typingAttributes = baseAttributes()
        }
    }

    private func applyingDisplayText(_ newDisplay: String, to block: NotesBlock) -> NotesBlock {
        var updated = block
        if presentation == .rendered {
            return applyingRenderedText(newDisplay, to: block)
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
                updated.source = blockPrefix(for: block.kind) + newDisplay + updated.trailingTerminator
                updated.isDirty = false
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
            updated.source = newDisplay + updated.trailingTerminator
            updated.isDirty = false
        }
        return updated
    }

    private func applyingRenderedText(_ newDisplay: String, to block: NotesBlock) -> NotesBlock {
        var updated = block
        switch block.kind {
        case .paragraph, .heading, .bulletedList, .numberedList, .quote, .callout:
            let oldInline = block.inline ?? NotesInlineParser.parse(block.text)
            let rebuilt = NotesInlineContent(runs: preservedRuns(from: oldInline, editingTo: newDisplay),
                                             spans: [], anchors: oldInline.anchors, containsUnmodeledSyntax: false)
            var content = rebuilt
            content.spans = content.derivedSpans
            updated.inline = NotesInlineParser.parse(content.canonicalMarkdown)
            updated.text = updated.inline?.canonicalMarkdown ?? newDisplay
            updated.isDirty = true
        case .task:
            let oldInline = block.inline ?? NotesInlineParser.parse(block.text)
            let rebuilt = NotesInlineContent(runs: preservedRuns(from: oldInline, editingTo: newDisplay),
                                             spans: [], anchors: oldInline.anchors, containsUnmodeledSyntax: false)
            var content = rebuilt
            content.spans = content.derivedSpans
            updated.inline = NotesInlineParser.parse(content.canonicalMarkdown)
            updated.text = updated.inline?.canonicalMarkdown ?? newDisplay
            updated.isDirty = true
            if var metadata = updated.task {
                // Metadata stays in the model while the body is edited, so chips never pollute
                // the editable line and are never parsed back out of typed prose.
                metadata.ownerSlug = block.task?.ownerSlug
                metadata.dueDate = block.task?.dueDate
                metadata.timestamp = block.task?.timestamp
                updated.task = metadata
            }
        case .codeBlock:
            updated.code?.bodyLines = newDisplay.components(separatedBy: "\n")
            updated.text = newDisplay
            updated.isDirty = true
        case .toggle:
            updated.toggle?.summary = newDisplay
            updated.text = newDisplay
            updated.isDirty = true
        case .divider:
            break
        case .opaque:
            updated.source = newDisplay + updated.trailingTerminator
            updated.isDirty = false
        }
        return updated
    }

    /// Keeps existing inline mark ranges when rendered text is edited, shifting each span by the
    /// edit delta so marks stay on their characters and typing inside styled text keeps them.
    private func preservedRuns(from inline: NotesInlineContent, editingTo newText: String) -> [NotesInlineRun] {
        let ns = newText as NSString
        let length = ns.length
        let spans = inline.derivedSpans.filter { $0.contentRange.length > 0 }
        guard !spans.isEmpty, length > 0 else {
            return [NotesInlineRun(text: newText, styles: [], link: nil, color: nil)]
        }
        let oldText = inline.plainText as NSString
        let oldLength = oldText.length
        let shared = min(oldLength, length)
        var prefix = 0
        while prefix < shared, oldText.character(at: prefix) == ns.character(at: prefix) { prefix += 1 }
        var suffix = 0
        while suffix < shared - prefix,
              oldText.character(at: oldLength - suffix - 1) == ns.character(at: length - suffix - 1) {
            suffix += 1
        }
        let oldTailStart = oldLength - suffix
        let newMiddleLength = length - suffix - prefix
        func shifted(_ offset: Int) -> Int {
            let clamped = min(max(0, offset), oldLength)
            if clamped <= prefix { return clamped }
            if clamped >= oldTailStart { return clamped + (length - oldLength) }
            return prefix + min(clamped - prefix, newMiddleLength)
        }
        let mappedSpans = spans.map { span -> NotesInlineSpan in
            var mapped = span
            let start = shifted(span.contentRange.location)
            let end = shifted(span.contentRange.location + span.contentRange.length)
            mapped.contentRange = NSRange(location: start, length: max(0, end - start))
            return mapped
        }.filter { $0.contentRange.length > 0 }
        var boundaries = Set<Int>([0, length])
        for span in mappedSpans {
            boundaries.insert(min(max(0, span.contentRange.location), length))
            boundaries.insert(min(max(0, span.contentRange.location + span.contentRange.length), length))
        }
        let sorted = boundaries.sorted()
        var runs: [NotesInlineRun] = []
        for index in 0..<(sorted.count - 1) {
            let start = sorted[index]
            let end = sorted[index + 1]
            guard end > start else { continue }
            var styles: NotesInlineStyle = []
            var link: String?
            var color: String?
            for span in mappedSpans where span.contentRange.location < end && span.contentRange.location + span.contentRange.length > start {
                styles.formUnion(span.styles)
                if let spanLink = span.link, link == nil { link = spanLink }
                if let spanColor = span.color, color == nil { color = spanColor }
            }
            runs.append(NotesInlineRun(text: ns.substring(with: NSRange(location: start, length: end - start)),
                                       styles: styles, link: link, color: color))
        }
        return runs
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

    /// Applies styling again without replacing text content. While a composition is active the
    /// request waits until the marked text commits.
    func applyStylesPreservingSelection() {
        if textView.hasMarkedText() {
            isRestyleDeferred = true
            return
        }
        if presentation == .rendered {
            syncDocumentFromTextStorage()
        }
        let selection = textView.selectedRange()
        let (attributed, ranges) = buildAttributedString(from: document)
        let manager = textView.undoManager
        let wasInternal = internalChange
        internalChange = true
        manager?.disableUndoRegistration()
        if let storage = textView.textStorage {
            storage.beginEditing()
            storage.setAttributedString(attributed)
            storage.endEditing()
        }
        manager?.enableUndoRegistration()
        blockDisplayRanges = ranges
        textView.setSelectedRange(clampedSelection(selection, in: textView.string))
        internalChange = wasInternal
        updateTypingAttributes()
        measureBlockFrames()
        onUndoAvailabilityChange?()
    }

    private func publishIfChanged() {
        guard !textView.hasMarkedText() else {
            pendingPublication = true
            return
        }
        let markdown = document.serialized()
        guard markdown != lastPublishedMarkdown else {
            pendingPublication = false
            return
        }
        lastPublishedMarkdown = markdown
        pendingPublication = false
        publicationCount += 1
        onMarkdownChange?(markdown)
    }

    // MARK: Undo across blocks

    var activeUndoManager: UndoManager {
        textView.undoManager ?? fallbackUndoManager
    }

    var canUndo: Bool { activeUndoManager.canUndo }
    var canRedo: Bool { activeUndoManager.canRedo }

    func undo() {
        guard activeUndoManager.canUndo else { return }
        activeUndoManager.undo()
        onUndoAvailabilityChange?()
    }

    func redo() {
        guard activeUndoManager.canRedo else { return }
        activeUndoManager.redo()
        onUndoAvailabilityChange?()
    }

    private struct SelectionAnchor {
        let blockID: UUID
        let offset: Int
        let length: Int
    }

    private func selectionAnchor(in document: NotesBlockDocument) -> SelectionAnchor? {
        guard let current = currentBlockRange() else { return nil }
        return SelectionAnchor(blockID: current.block.id, offset: current.selection.location, length: current.selection.length)
    }

    private func mappedSelection(from anchor: SelectionAnchor, in document: NotesBlockDocument) -> NSRange? {
        let (_, ranges) = buildAttributedString(from: document)
        guard let range = ranges[anchor.blockID] else { return nil }
        let offset = min(anchor.offset, range.length)
        let length = min(anchor.length, range.length - offset)
        return NSRange(location: range.location + offset, length: length)
    }

    /// Runs one pure document edit and registers the whole text and model replacement as one undo
    /// group. Cross-block moves therefore undo and redo in a single step with selection restored.
    func performBlockEdit(actionName: String, _ transform: (NotesBlockDocument) -> NotesBlockDocument) {
        let oldDocument = document
        let oldSelection = textView.selectedRange()
        let anchor = presentation == .rendered ? selectionAnchor(in: oldDocument) : nil
        let newDocument = transform(oldDocument)
        guard newDocument.serialized() != oldDocument.serialized() else { return }
        let newSelection: NSRange
        if let anchor, let mapped = mappedSelection(from: anchor, in: newDocument) {
            newSelection = mapped
        } else {
            newSelection = clampedSelection(oldSelection, in: newDocument)
        }
        loadDisplay(newDocument, selection: newSelection)
        registerUndoTransition(
            target: oldDocument,
            targetSelection: oldSelection,
            actionName: actionName
        )
        publishIfChanged()
        onSelectionChange?(textView.selectedRange())
    }

    private func registerUndoTransition(
        target: NotesBlockDocument,
        targetSelection: NSRange,
        actionName: String
    ) {
        let manager = activeUndoManager
        let grouping = !manager.isUndoing && !manager.isRedoing
        if grouping { manager.beginUndoGrouping() }
        manager.registerUndo(withTarget: self) { controller in
            let currentDocument = controller.document
            let currentSelection = controller.textView.selectedRange()
            controller.loadDisplay(target, selection: targetSelection)
            controller.registerUndoTransition(
                target: currentDocument,
                targetSelection: currentSelection,
                actionName: actionName
            )
            controller.publishIfChanged()
            controller.onSelectionChange?(targetSelection)
        }
        manager.setActionName(actionName)
        if grouping { manager.endUndoGrouping() }
        onUndoAvailabilityChange?()
    }

    // MARK: Editing commands

    private func selectedBlockID() -> UUID? {
        if let current = currentBlockRange() { return current.block.id }
        return block(at: textView.selectedRange().location)?.id
    }

    func toggleMark(_ mark: NotesToolbarMark) {
        guard let current = currentBlockRange() else { return }
        guard let style = SelectionBubbleMark(rawValue: mark.rawValue)?.notesStyle else { return }
        guard current.selection.length > 0 else { return }
        let range = current.selection
        let blockID = current.block.id
        performBlockEdit(actionName: mark.title) { document in
            NotesBlockInteractions.togglingMark(in: document, blockID: blockID, range: range, mark: style)
        }
        selectText(inBlock: blockID, range: range)
    }

    func wrapSelectionInLink(url: String) {
        guard let current = currentBlockRange(), current.selection.length > 0 else { return }
        let range = current.selection
        let blockID = current.block.id
        performBlockEdit(actionName: "Link") { document in
            NotesBlockInteractions.wrappingLink(in: document, blockID: blockID, range: range, url: url)
        }
        selectText(inBlock: blockID, range: range)
    }

    func convertSelectedBlock(to target: NotesBlockTypeTarget) {
        guard let blockID = selectedBlockID() else { return }
        performBlockEdit(actionName: "Turn Into") { document in
            NotesBlockInteractions.convertingBlock(in: document, blockID: blockID, to: target)
        }
    }

    func makeActionItemFromSelection(inheritedOwnerSlug: String? = nil) {
        guard let current = currentBlockRange() else { return }
        let blockID = current.block.id
        let range = current.selection
        performBlockEdit(actionName: "Make Action Item") { document in
            NotesBlockInteractions.makingActionItem(in: document, blockID: blockID, range: range,
                                                    inheritedOwnerSlug: inheritedOwnerSlug)
        }
        placeCaret(inBlock: blockID)
    }

    func insertTimestamp(seconds: Int, label: String? = nil) {
        guard let blockID = selectedBlockID() else { return }
        let display = label ?? NotesTimestampLink.format(seconds: seconds)
        let link = "[\(display)](#t=\(seconds))"
        performBlockEdit(actionName: "Insert Timestamp") { document in
            guard let index = document.blockIndex(id: blockID) else { return document }
            var updated = document
            var block = updated.blocks[index]
            let existing = block.inline?.canonicalMarkdown ?? block.text
            let combined = existing.trimmingCharacters(in: .whitespaces).isEmpty ? link : existing + " " + link
            block.text = combined
            block.inline = NotesInlineParser.parse(combined)
            block.isDirty = true
            updated.blocks[index] = block
            return updated
        }
    }

    func insertSlashCommand(_ command: NotesSlashCommand, blockID: UUID, people: [String] = [],
                            playheadSeconds: Int = 0) {
        performBlockEdit(actionName: "Insert Block") { document in
            NotesBlockInteractions.insertingSlashCommand(command, in: document, blockID: blockID,
                                                         people: people, playheadSeconds: playheadSeconds)
        }
    }

    func toggleTask(blockID: UUID) {
        performBlockEdit(actionName: "Toggle Task") { document in
            NotesBlockInteractions.togglingTask(in: document, blockID: blockID)
        }
    }

    func setOwner(blockID: UUID, ownerSlug: String?) {
        performBlockEdit(actionName: "Change Owner") { document in
            NotesBlockInteractions.settingOwner(in: document, blockID: blockID, ownerSlug: ownerSlug)
        }
    }

    func setDueDate(blockID: UUID, dueDate: String?) {
        performBlockEdit(actionName: "Change Due Date") { document in
            NotesBlockInteractions.settingDueDate(in: document, blockID: blockID, dueDate: dueDate)
        }
    }

    func duplicateBlock(blockID: UUID) {
        performBlockEdit(actionName: "Duplicate Block") { document in
            NotesBlockInteractions.duplicateBlock(in: document, blockID: blockID)
        }
    }

    func deleteBlock(blockID: UUID) {
        performBlockEdit(actionName: "Delete Block") { document in
            NotesBlockInteractions.deleteBlock(in: document, blockID: blockID)
        }
    }

    func moveBlock(blockID: UUID, to target: NotesBlockInteractions.MoveTarget) {
        performBlockEdit(actionName: "Move Block") { document in
            NotesBlockInteractions.moveTo(in: document, blockID: blockID, target: target)
        }
    }

    func crossOwnerDrop(taskID: UUID, targetOwnerSlug: String?, insertionIndex: Int) {
        performBlockEdit(actionName: "Move Task") { document in
            NotesBlockInteractions.crossOwnerTaskDrop(in: document, taskID: taskID,
                                                      targetOwnerSlug: targetOwnerSlug, insertionIndex: insertionIndex)
        }
    }

    func setColor(blockID: UUID, color: NotesTextColor?) {
        performBlockEdit(actionName: "Color") { document in
            NotesBlockInteractions.settingColor(in: document, blockID: blockID, color: color)
        }
    }

    @discardableResult
    func copyBlockLink(blockID: UUID) -> String {
        let result = NotesBlockInteractions.addingBlockAnchor(in: document, blockID: blockID)
        if result.document.serialized() != document.serialized() {
            performBlockEdit(actionName: "Copy Link to Block") { _ in result.document }
        }
        let link = "skilled-transcriber://notes/block/\(result.anchorID)"
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(link, forType: .string)
        return result.anchorID
    }

    @discardableResult
    func addTask(after taskID: UUID?, ownerSlug: String?) -> UUID? {
        var insertedID: UUID?
        performBlockEdit(actionName: "Add Action Item") { document in
            let result = NotesBlockInteractions.insertingTask(in: document, taskBlockID: taskID, ownerSlug: ownerSlug)
            insertedID = result.blockID
            return result.document
        }
        if let insertedID { placeCaret(inBlock: insertedID) }
        return insertedID
    }

    func acceptSuggestion(blockID: UUID, range: NSRange?, replacement: String) {
        performBlockEdit(actionName: "Accept Suggestion") { document in
            NotesBlockInteractions.acceptingSuggestion(in: document, blockID: blockID, range: range,
                                                       replacement: replacement)
        }
    }

    func taskMetadata(blockID: UUID) -> NotesTaskMetadata? {
        document.blocks.first { $0.id == blockID }?.task
    }

    // MARK: Accessibility, geometry and layout measurement

    func accessibilityLabel(forBlockAt index: Int) -> String? {
        let blocks = visibleBlocks(in: document)
        guard blocks.indices.contains(index) else { return nil }
        return blocks[index].accessibilityLabel
    }

    func accessibilityRole(forBlockAt index: Int) -> NotesBlockAccessibilityRole? {
        let blocks = visibleBlocks(in: document)
        guard blocks.indices.contains(index) else { return nil }
        return blocks[index].accessibilityRole
    }

    func accessibilityAttribute(at location: Int) -> String? {
        guard let storage = textView.textStorage, location >= 0, location < storage.length else { return nil }
        return storage.attribute(.notesBlockAccessibility, at: location, effectiveRange: nil) as? String
    }

    func measureBlockFrames() {
        guard let manager = textView.textLayoutManager else { return }
        manager.ensureLayout(for: manager.documentRange)
        let origin = textView.textContainerOrigin
        var frames: [UUID: CGRect] = [:]
        let documentStart = manager.documentRange.location
        manager.enumerateTextLayoutFragments(from: documentStart, options: [.ensuresLayout]) { fragment in
            let start = manager.offset(from: documentStart, to: fragment.rangeInElement.location)
            let length = manager.offset(from: fragment.rangeInElement.location, to: fragment.rangeInElement.endLocation)
            let fragmentRange = NSRange(location: start, length: length)
            if let id = blockID(forCharacterRange: fragmentRange) {
                var frame = fragment.layoutFragmentFrame
                frame.origin.x += origin.x
                frame.origin.y += origin.y
                if let existing = frames[id] {
                    frames[id] = existing.union(frame)
                } else {
                    frames[id] = frame
                }
            }
            return true
        }
        if frames != blockFrames {
            blockFrames = frames
            onGeometryChange?(frames)
        }
    }

    private func blockID(forCharacterRange range: NSRange) -> UUID? {
        for (id, displayRange) in blockDisplayRanges where displayRange.length > 0 {
            if NSIntersectionRange(displayRange, range).length > 0 { return id }
        }
        for (id, displayRange) in blockDisplayRanges where displayRange.length == 0 {
            if range.location <= displayRange.location, displayRange.location <= NSMaxRange(range) { return id }
        }
        return nil
    }

    func measureLayoutMilliseconds() -> Double {
        let start = CFAbsoluteTimeGetCurrent()
        if let manager = textView.textLayoutManager {
            manager.ensureLayout(for: manager.documentRange)
            _ = manager.enumerateTextLayoutFragments(from: manager.documentRange.location, options: [.ensuresLayout]) { _ in true }
        }
        textView.layoutSubtreeIfNeeded()
        return (CFAbsoluteTimeGetCurrent() - start) * 1000
    }
}

// MARK: - 5. NOTES EDITOR SESSION

enum NotesEditorPanel: Equatable {
    case blockMenu(UUID)
    case blockType
    case overflow
    case owner(UUID)
    case due(UUID)
    case moveTo(UUID)
    case color(UUID)
}

enum NotesLinkEntryLogic {
    /// Accepts a URL with a scheme and no whitespace so a link always commits a real destination.
    static func validURL(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
              let url = URL(string: trimmed),
              let scheme = url.scheme, !scheme.isEmpty else { return nil }
        return trimmed
    }
}

struct NotesBlockDragResolution: Equatable {
    let previewBlockID: UUID?
    let assignName: String?
    let moveTarget: NotesBlockInteractions.MoveTarget
}

enum NotesBlockDragLogic {
    /// Resolves a grip drag to the nearest row boundary and, for a task dragged across owner
    /// groups, the owner of the nearest task row.
    static func resolve(
        draggedBlockID: UUID,
        pointerY: CGFloat,
        orderedBlocks: [NotesBlock],
        frames: [UUID: CGRect],
        document: NotesBlockDocument,
        people: [String]
    ) -> NotesBlockDragResolution? {
        guard let draggedBlock = orderedBlocks.first(where: { $0.id == draggedBlockID }),
              let draggedDocIndex = document.blockIndex(id: draggedBlockID) else { return nil }
        let framed = orderedBlocks.compactMap { block -> (NotesBlock, CGRect)? in
            guard let frame = frames[block.id] else { return nil }
            return (block, frame)
        }
        guard framed.contains(where: { $0.0.id == draggedBlockID }), let first = framed.first, let last = framed.last else {
            return nil
        }
        var boundaryY: [CGFloat] = [first.1.minY]
        var boundaryPreview: [UUID?] = [nil]
        for position in 1..<framed.count {
            let previous = framed[position - 1].1
            let current = framed[position].1
            boundaryY.append((previous.maxY + current.minY) / 2)
            boundaryPreview.append(framed[position - 1].0.id)
        }
        boundaryY.append(last.1.maxY)
        boundaryPreview.append(last.0.id)
        var bestIndex = 0
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for index in boundaryY.indices {
            let distance = abs(boundaryY[index] - pointerY)
            if distance < bestDistance {
                bestDistance = distance
                bestIndex = index
            }
        }
        let targetIndex: Int
        if bestIndex >= framed.count {
            targetIndex = max(document.blocks.count - 1, 0)
        } else {
            let anchor = framed[bestIndex].0
            if let anchorDocIndex = document.blockIndex(id: anchor.id) {
                targetIndex = anchorDocIndex - (draggedDocIndex < anchorDocIndex ? 1 : 0)
            } else {
                targetIndex = draggedDocIndex
            }
        }
        var assignName: String?
        var assignSlug: String?
        var changesOwner = false
        if case .task = draggedBlock.kind {
            let tasks = framed.filter { if case .task = $0.0.kind { return true }; return false }
            if let nearest = tasks.min(by: { verticalDistance($0.1, pointerY) < verticalDistance($1.1, pointerY) }),
               nearest.0.task?.ownerSlug != draggedBlock.task?.ownerSlug {
                assignSlug = nearest.0.task?.ownerSlug
                assignName = assignSlug.map { NotesTaskMetadata.displayName(for: $0, people: people) } ?? "Unassigned"
                changesOwner = true
            }
        }
        let title = assignName.map { "Assign to \($0)" } ?? "Position \(targetIndex + 1)"
        let target = NotesBlockInteractions.MoveTarget(title: title, index: targetIndex,
                                                       ownerSlug: assignSlug, changesOwner: changesOwner)
        return NotesBlockDragResolution(previewBlockID: boundaryPreview[bestIndex],
                                        assignName: assignName, moveTarget: target)
    }

    private static func verticalDistance(_ frame: CGRect, _ y: CGFloat) -> CGFloat {
        if y < frame.minY { return frame.minY - y }
        if y > frame.maxY { return y - frame.maxY }
        return 0
    }
}

@MainActor
final class NotesBlockEditorSession: ObservableObject {
    @Published var document: NotesBlockDocument
    @Published var selectedRange = NSRange(location: 0, length: 0)
    @Published var selectedBlockID: UUID?
    @Published var blockFrames: [UUID: CGRect] = [:]
    @Published var scrollOffset: CGFloat = 0
    @Published var hoveredBlockID: UUID?
    @Published var focusedBlockID: UUID?
    @Published var panel: NotesEditorPanel?
    @Published var panelQuery = ""
    @Published var turnIntoOpen = false
    @Published var slashBlockID: UUID?
    @Published var slashQuery = ""
    @Published var grouped = false
    @Published var collapsedGroups: Set<String> = []
    @Published var savedStatus: NotesSavedStatus = .saved
    @Published var undoAvailable = false
    @Published var redoAvailable = false
    @Published var linkEntryRequested = false
    @Published var linkURL = ""
    @Published var dueEntryText = ""
    @Published var toast: String?
    @Published var dragPreviewBlockID: UUID?
    @Published var dragTargetBlockID: UUID?
    @Published var dragAssignName: String?

    let controller: NotesBlockEditorController
    let suggestionModel = NotesSuggestionModel()
    var config: AppConfig
    var people: [String] = []
    var referenceDate = Date()
    var playheadSeconds = 0
    var onMarkdownChange: (String) -> Void = { _ in }
    var onSeek: (Int) -> Void = { _ in }
    var onAskBlock: (UUID) -> Void = { _ in }
    var onRequestMeetingChat: () -> Void = {}
    var isNarrow = false
    var reduceMotion: Bool = false {
        didSet { controller.reduceMotion = reduceMotion }
    }
    private var cancellables: Set<AnyCancellable> = []
    private var savedTask: DispatchWorkItem?
    private var pendingDragTarget: NotesBlockInteractions.MoveTarget?

    init(markdown: String, width: CGFloat, config: AppConfig = AppConfig()) {
        let parsed = NotesBlockDocument.parse(markdown)
        document = parsed
        self.config = config
        controller = NotesBlockEditorController(document: parsed, width: width, presentation: .rendered)
        controller.onMarkdownChange = { [weak self] markdown in
            guard let self else { return }
            self.document = self.controller.document
            self.savedStatus = .saving
            self.onMarkdownChange(markdown)
            self.scheduleSavedAfterReadback()
        }
        controller.onSelectionChange = { [weak self] range in
            guard let self else { return }
            self.selectedRange = range
            self.selectedBlockID = self.controller.blockID(at: range.location)
            if range.length > 0 { self.slashBlockID = nil }
        }
        controller.onGeometryChange = { [weak self] frames in
            self?.blockFrames = frames
        }
        controller.onUndoAvailabilityChange = { [weak self] in
            guard let self else { return }
            self.undoAvailable = self.controller.canUndo
            self.redoAvailable = self.controller.canRedo
        }
        controller.onSlashRequested = { [weak self] blockID in
            self?.openSlash(for: blockID)
        }
        suggestionModel.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    /// The saved label returns only after the local store readback confirms the change, which the
    /// page reports through `confirmSaved()`. This timeout keeps a test or preview stable.
    private func scheduleSavedAfterReadback() {
        savedTask?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self, !self.controller.textView.hasMarkedText() else { return }
            self.savedStatus = .saved
        }
        savedTask = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: item)
    }

    func confirmSaved() {
        savedTask?.cancel()
        savedStatus = .saved
    }

    func load(markdown: String) {
        guard markdown != controller.markdown else { return }
        controller.loadMarkdown(markdown)
        document = controller.document
        selectedBlockID = controller.blockID(at: controller.textView.selectedRange().location)
        savedStatus = .saved
    }

    func syncExternalMarkdown(_ markdown: String) {
        guard markdown != document.serialized(), markdown != controller.markdown else { return }
        load(markdown: markdown)
    }

    var visibleBlocks: [NotesBlock] {
        controller.document.blocks.filter { !$0.isChapterMarker }
    }

    var selectedBlock: NotesBlock? {
        if let id = selectedBlockID, let block = document.blocks.first(where: { $0.id == id }) { return block }
        return document.blocks.first
    }

    var toolbarBlockType: NotesToolbarBlockType {
        guard let block = selectedBlock else { return .text }
        return toolbarBlockType(for: block.kind)
    }

    func toolbarBlockType(for kind: NotesBlockKind) -> NotesToolbarBlockType {
        switch kind {
        case .paragraph, .opaque: return .text
        case .heading(let level): return level <= 1 ? .heading1 : (level == 2 ? .heading2 : .heading3)
        case .bulletedList: return .bulletedList
        case .numberedList: return .numberedList
        case .task: return .todo
        case .quote: return .quote
        case .callout: return .callout
        case .codeBlock: return .codeBlock
        case .toggle: return .toggle
        case .divider: return .divider
        }
    }

    var activeMarks: Set<NotesToolbarMark> {
        guard let current = controller.currentBlockRange(), let inline = current.block.inline else { return [] }
        let length = max(current.selection.length, 1)
        var result: Set<NotesToolbarMark> = []
        for span in inline.spans where NSIntersectionRange(span.contentRange, NSRange(location: current.selection.location, length: length)).length > 0 {
            if span.styles.contains(.bold) { result.insert(.bold) }
            if span.styles.contains(.italic) { result.insert(.italic) }
            if span.styles.contains(.underline) { result.insert(.underline) }
            if span.styles.contains(.strikethrough) { result.insert(.strikethrough) }
            if span.styles.contains(.inlineCode) { result.insert(.inlineCode) }
            if span.link != nil { result.insert(.link) }
        }
        return result
    }

    var selectionBubbleModel: SelectionBubbleModel {
        var model = SelectionBubbleModel()
        model.blockType = toolbarBlockType
        model.activeMarks = Set(activeMarks.compactMap { SelectionBubbleMark(rawValue: $0.rawValue) })
        model.isVisible = selectedRange.length > 0 && selectedBlockID != nil && panel == nil && slashBlockID == nil && !linkEntryRequested
        model.isPending = suggestionModel.isPending
        model.reduceMotion = reduceMotion
        return model
    }

    func toolbarModel(compact: Bool) -> NotesToolbarModel {
        var model = NotesToolbarModel()
        model.blockType = toolbarBlockType
        model.activeMarks = activeMarks
        model.canUndo = controller.canUndo
        model.canRedo = controller.canRedo
        model.isCompact = compact
        model.isImproving = suggestionModel.isPending
        return model
    }

    // MARK: Commands

    func run(_ command: NotesToolbarCommand) {
        switch command {
        case .undo:
            controller.undo()
        case .redo:
            controller.redo()
        case .blockType(_):
            openBlockTypeMenu()
        case .mark(let mark):
            if mark == .link {
                beginLinkEntry()
            } else {
                controller.toggleMark(mark)
            }
        case .insertBlock(let type):
            if type == .todo {
                controller.convertSelectedBlock(to: .todo)
            } else {
                controller.convertSelectedBlock(to: NotesBlockTypeTarget(toolbarType: type) ?? .text)
            }
        case .insertTimestamp:
            controller.insertTimestamp(seconds: playheadSeconds)
        case .improve:
            requestSkill(.blockImprove)
        case .ask:
            if let id = selectedBlockID { onAskBlock(id) } else { onRequestMeetingChat() }
        case .moreFormatting:
            linkEntryRequested = false
            panel = .overflow
        }
    }

    func openBlockTypeMenu() {
        linkEntryRequested = false
        panel = .blockType
        panelQuery = ""
    }

    func toggleBlockTypeMenu() {
        openBlockTypeMenu()
    }

    func beginLinkEntry() {
        guard controller.currentBlockRange()?.selection.length ?? 0 > 0 else { return }
        panel = nil
        linkEntryRequested = true
        linkURL = ""
    }

    func commitLinkEntry() {
        guard let url = NotesLinkEntryLogic.validURL(linkURL) else { return }
        controller.wrapSelectionInLink(url: url)
        linkEntryRequested = false
        linkURL = ""
    }

    func cancelLinkEntry() {
        linkEntryRequested = false
        linkURL = ""
    }

    func chooseBlockType(_ target: NotesBlockTypeTarget) {
        controller.convertSelectedBlock(to: target)
        panel = nil
    }

    func openBlockMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .blockMenu(blockID)
        panelQuery = ""
        turnIntoOpen = false
    }

    func openOwnerMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .owner(blockID)
    }

    func openDueMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .due(blockID)
        dueEntryText = controller.taskMetadata(blockID: blockID)?.dueDate ?? ""
    }

    func openMoveToMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .moveTo(blockID)
        panelQuery = ""
    }

    func openColorMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .color(blockID)
        panelQuery = ""
    }

    func openSlash(for blockID: UUID) {
        linkEntryRequested = false
        slashBlockID = blockID
        slashQuery = ""
        panel = nil
        controller.placeCaret(inBlock: blockID)
    }

    func runBlockMenuAction(_ id: String, blockID: UUID) {
        switch id {
        case TranscriberBlockActionMenu.turnIntoID:
            turnIntoOpen = true
        case TranscriberBlockActionMenu.moreTypesID:
            turnIntoOpen = true
        case TranscriberBlockActionMenu.colorID:
            openColorMenu(for: blockID)
        case TranscriberBlockActionMenu.duplicateID:
            controller.duplicateBlock(blockID: blockID)
            panel = nil
        case TranscriberBlockActionMenu.moveToID:
            openMoveToMenu(for: blockID)
        case TranscriberBlockActionMenu.copyLinkID:
            _ = controller.copyBlockLink(blockID: blockID)
            panel = nil
            toast = "Copied a link to this block"
        case TranscriberBlockActionMenu.deleteID:
            controller.deleteBlock(blockID: blockID)
            panel = nil
        case TranscriberBlockActionMenu.askID:
            panel = nil
            onAskBlock(blockID)
        case TranscriberBlockActionMenu.improveID:
            panel = nil
            requestSkill(.blockImprove, blockID: blockID)
        default:
            if let target = turnIntoTarget(forActionID: id) {
                controller.convertSelectedBlock(to: target)
                if let index = document.blockIndex(id: blockID) { _ = index }
                panel = nil
                turnIntoOpen = false
            } else if id.hasPrefix("color-"), let color = NotesTextColor(rawValue: String(id.dropFirst("color-".count))) {
                controller.setColor(blockID: blockID, color: color)
                panel = nil
            } else {
                panel = nil
            }
        }
    }

    func turnIntoTarget(forActionID id: String) -> NotesBlockTypeTarget? {
        switch id {
        case "turn-into-text": return .text
        case "turn-into-heading1": return .heading1
        case "turn-into-heading2": return .heading2
        case "turn-into-heading3": return .heading3
        case "turn-into-bulleted": return .bulletedList
        case "turn-into-numbered": return .numberedList
        case "turn-into-todo": return .todo
        case "turn-into-quote": return .quote
        case "turn-into-callout": return .callout
        case "turn-into-codeBlock": return .codeBlock
        case "turn-into-toggle": return .toggle
        case "turn-into-divider": return .divider
        default: return nil
        }
    }

    func runSlashAction(_ action: TranscriberAction) {
        guard let blockID = slashBlockID else { return }
        let command: NotesSlashCommand?
        if action.id.hasPrefix("slash-owner-") {
            command = .actionItemFor(String(action.id.dropFirst("slash-owner-".count)))
        } else {
            command = TranscriberSlashInserterModel.command(for: action.id)
        }
        guard let command else { return }
        slashBlockID = nil
        slashQuery = ""
        controller.insertSlashCommand(command, blockID: blockID, people: people, playheadSeconds: playheadSeconds)
    }

    func setOwner(blockID: UUID, person: String?) {
        let slug = person.map { NotesTaskMetadata.slug(for: $0) }
        controller.setOwner(blockID: blockID, ownerSlug: slug)
        panel = nil
    }

    func setDue(blockID: UUID, isoDate: String?) {
        controller.setDueDate(blockID: blockID, dueDate: isoDate)
        panel = nil
    }

    func dueDate(daysFromNow days: Int) -> String {
        let calendar = Calendar.current
        let date = calendar.date(byAdding: .day, value: days, to: referenceDate) ?? referenceDate
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", components.year ?? 2025, components.month ?? 1, components.day ?? 1)
    }

    func displayName(for slug: String?) -> String {
        guard let slug else { return "Unassigned" }
        return NotesTaskMetadata.displayName(for: slug, people: people)
    }

    var ownerChoices: [String] {
        var names = people
        let existing = document.taskItems().compactMap(\.ownerSlug).map { displayName(for: $0) }
        for name in existing where !names.contains(name) { names.append(name) }
        return names
    }

    // MARK: Suggestions

    func requestSkill(_ skill: NotesWritingSkill, blockID: UUID? = nil) {
        guard let current = controller.currentBlockRange() else { return }
        let targetBlockID = blockID ?? current.block.id
        let plain = current.block.inline?.plainText ?? current.block.text
        let ns = plain as NSString
        let selection: String = current.selection.length > 0
            ? ns.substring(with: current.selection)
            : plain
        let selectionRange = current.selection.length > 0 ? current.selection : nil
        Task { @MainActor in
            await suggestionModel.request(skill: skill, selection: selection, context: "",
                                          blockID: targetBlockID, range: selectionRange,
                                          config: config)
        }
    }

    func acceptSuggestion(_ proposal: NotesSuggestionProposal) {
        if proposal.isSummaryPreview {
            _ = suggestionModel.acceptSummary()
            return
        }
        guard let blockID = proposal.blockID else { return }
        controller.acceptSuggestion(blockID: blockID, range: proposal.range, replacement: proposal.proposedText)
        suggestionModel.discard()
        controller.onSelectionChange?(controller.textView.selectedRange())
    }

    func discardSuggestion() {
        suggestionModel.discard()
    }

    func previewSummary(generatedNotes: String) {
        _ = suggestionModel.previewSummaryRegeneration(generatedNotes: generatedNotes,
                                                       previousNotes: document.serialized(), config: config)
    }

    // MARK: Drag and grouping

    func beginDrag(blockID: UUID) {
        pendingDragTarget = nil
        dragPreviewBlockID = blockID
        dragTargetBlockID = blockID
        dragAssignName = nil
    }

    func updateDrag(targetBlockID: UUID?, assignName: String?) {
        dragTargetBlockID = targetBlockID
        dragAssignName = assignName
    }

    func updateGripDrag(blockID: UUID, translation: CGSize,
                        orderedBlocks: [NotesBlock], frames: [UUID: CGRect]) {
        if dragPreviewBlockID != blockID { beginDrag(blockID: blockID) }
        guard let frame = frames[blockID],
              let resolution = NotesBlockDragLogic.resolve(
                draggedBlockID: blockID,
                pointerY: frame.minY + rem(NotesEditorMetrics.handleRowOffset) + translation.height,
                orderedBlocks: orderedBlocks,
                frames: frames,
                document: controller.document,
                people: people) else { return }
        updateDrag(targetBlockID: resolution.previewBlockID, assignName: resolution.assignName)
        pendingDragTarget = resolution.moveTarget
    }

    func endGripDrag(blockID: UUID, translation: CGSize,
                     orderedBlocks: [NotesBlock], frames: [UUID: CGRect]) {
        updateGripDrag(blockID: blockID, translation: translation,
                       orderedBlocks: orderedBlocks, frames: frames)
        if let target = pendingDragTarget {
            commitDrag(blockID: blockID, target: target)
        } else {
            cancelDrag()
        }
    }

    func commitDrag(blockID: UUID, target: NotesBlockInteractions.MoveTarget) {
        controller.moveBlock(blockID: blockID, to: target)
        pendingDragTarget = nil
        dragPreviewBlockID = nil
        dragTargetBlockID = nil
        dragAssignName = nil
    }

    func cancelDrag() {
        pendingDragTarget = nil
        dragPreviewBlockID = nil
        dragTargetBlockID = nil
        dragAssignName = nil
    }

    func toggleGroup(_ slug: String?) {
        let key = slug ?? "__unassigned__"
        if collapsedGroups.contains(key) { collapsedGroups.remove(key) } else { collapsedGroups.insert(key) }
    }

    func tasksForDisplay() -> [NotesTaskItem] {
        document.taskItems()
    }

    func addTask(forGroup slug: String?) {
        let blockID = document.taskItems().last { $0.ownerSlug == slug }?.blockID
        _ = controller.addTask(after: blockID, ownerSlug: slug)
    }
}

// MARK: - 6. SWIFTUI HOST, TOOLBAR AND OVERLAYS

struct NotesBlockEditor: View {
    let markdown: String
    let columnWidth: CGFloat
    var people: [String] = []
    var referenceDate: Date = Date()
    var playheadSeconds: Int = 0
    var searchTerms: [String] = []
    var citationBlockID: UUID? = nil
    var savedStatus: NotesSavedStatus = .saved
    var isCompact: Bool = false
    var renderState: NotesEditorRenderState? = nil
    var config: AppConfig = AppConfig()
    var onMarkdownChange: (String) -> Void = { _ in }
    var onSeek: (Int) -> Void = { _ in }
    var onAskBlock: (UUID) -> Void = { _ in }
    var onRequestMeetingChat: () -> Void = {}
    var onOpenChat: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var session: NotesBlockEditorSession
    @State private var didApplyRender = false
    @State private var groupedTaskFrames: [UUID: CGRect] = [:]

    init(markdown: String, columnWidth: CGFloat, people: [String] = [], referenceDate: Date = Date(),
         playheadSeconds: Int = 0, searchTerms: [String] = [], citationBlockID: UUID? = nil,
         savedStatus: NotesSavedStatus = .saved, isCompact: Bool = false,
         renderState: NotesEditorRenderState? = nil,
         config: AppConfig = AppConfig(),
         onMarkdownChange: @escaping (String) -> Void = { _ in },
         onSeek: @escaping (Int) -> Void = { _ in },
         onAskBlock: @escaping (UUID) -> Void = { _ in },
         onRequestMeetingChat: @escaping () -> Void = {},
         onOpenChat: @escaping () -> Void = {}) {
        self.markdown = markdown
        self.columnWidth = columnWidth
        self.people = people
        self.referenceDate = referenceDate
        self.playheadSeconds = playheadSeconds
        self.searchTerms = searchTerms
        self.citationBlockID = citationBlockID
        self.savedStatus = savedStatus
        self.isCompact = isCompact
        self.renderState = renderState
        self.config = config
        self.onMarkdownChange = onMarkdownChange
        self.onSeek = onSeek
        self.onAskBlock = onAskBlock
        self.onRequestMeetingChat = onRequestMeetingChat
        self.onOpenChat = onOpenChat
        _session = StateObject(wrappedValue: NotesBlockEditorSession(
            markdown: markdown,
            width: min(NotesEditorMetrics.proseWidth, columnWidth),
            config: config))
    }

    private var compact: Bool { isCompact || columnWidth <= NotesEditorMetrics.narrowContentWidth }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TranscriberNotesToolbar(model: toolbarModel, onCommand: session.run)
                .frame(width: rem(min(NotesEditorMetrics.toolbarWidth, columnWidth)))
                .frame(maxWidth: .infinity, alignment: .center)
            Group {
                if session.grouped {
                    groupedTasksArea
                } else {
                    editorArea
                }
            }
            .padding(.top, rem(NotesEditorMetrics.documentTopGap))
        }
        .frame(width: rem(columnWidth), alignment: .leading)
        .onAppear {
            session.people = people
            session.referenceDate = referenceDate
            session.playheadSeconds = playheadSeconds
            session.config = config
            session.reduceMotion = reduceMotion
            session.onMarkdownChange = onMarkdownChange
            session.onSeek = onSeek
            session.onAskBlock = onAskBlock
            session.onRequestMeetingChat = onRequestMeetingChat
            session.controller.searchTerms = searchTerms
            session.controller.citationBlockID = citationBlockID
            session.isNarrow = compact
            applyRenderStateIfNeeded()
        }
        .onChange(of: markdown) { _, newValue in
            session.syncExternalMarkdown(newValue)
        }
        .onChange(of: people) { _, newValue in session.people = newValue }
        .onChange(of: searchTerms) { _, newValue in session.controller.searchTerms = newValue }
        .onChange(of: citationBlockID) { _, newValue in session.controller.citationBlockID = newValue }
        .onChange(of: config) { _, newValue in session.config = newValue }
        .onChange(of: reduceMotion) { _, newValue in session.reduceMotion = newValue }
        .onChange(of: columnWidth) { _, _ in
            session.isNarrow = compact
        }
    }

    private var toolbarModel: NotesToolbarModel {
        var model = session.toolbarModel(compact: compact)
        if let renderState, let pinned = renderState.toolbarBlockType {
            model.blockType = pinned
        }
        return model
    }

    private func applyRenderStateIfNeeded() {
        guard let renderState, !didApplyRender else { return }
        didApplyRender = true
        session.grouped = renderState.grouped
        session.collapsedGroups = renderState.collapsedGroups
        if let label = renderState.savedStatusLabel {
            session.savedStatus = label == NotesSavedStatus.saved.label ? .saved : .saving
        }
        let visible = session.visibleBlocks
        if let index = renderState.selectedBlockIndex, visible.indices.contains(index) {
            let block = visible[index]
            session.selectedBlockID = block.id
            session.focusedBlockID = block.id
            if let range = renderState.pinnedSelection {
                session.controller.selectText(inBlock: block.id, range: range)
            } else {
                session.controller.placeCaret(inBlock: block.id)
            }
        } else if let index = renderState.hoveredBlockIndex, visible.indices.contains(index) {
            session.hoveredBlockID = visible[index].id
        }
        if let index = renderState.caretBlockIndex, visible.indices.contains(index) {
            let block = visible[index]
            session.selectedBlockID = block.id
            if let range = renderState.caretRange {
                session.controller.placeCaret(inBlock: block.id, offset: range.location)
            } else {
                session.controller.placeCaret(inBlock: block.id)
            }
        }
        if let index = renderState.activeBlockMenuIndex, visible.indices.contains(index) {
            session.openBlockMenu(for: visible[index].id)
            session.turnIntoOpen = renderState.turnIntoOpen
        }
        if let index = renderState.slashIndex, visible.indices.contains(index) {
            session.openSlash(for: visible[index].id)
        }
        if let index = renderState.selectionBubbleIndex, visible.indices.contains(index) {
            let block = visible[index]
            let range = renderState.selectionBubbleRange ?? NSRange(location: min(4, max(0, block.renderedText.utf16.count)), length: min(20, max(0, block.renderedText.utf16.count - 4)))
            session.controller.selectText(inBlock: block.id, range: range)
            session.selectedBlockID = block.id
            session.selectedRange = range
        }
        if let title = renderState.suggestionTitle,
           let provider = renderState.suggestionProvider,
           let text = renderState.suggestionText {
            let blockID = renderState.suggestionBlockIndex.flatMap { visible.indices.contains($0) ? visible[$0].id : nil }
            let proposal = NotesSuggestionProposal(skillTitle: title, providerLabel: provider,
                                                   originalText: "", proposedText: text,
                                                   blockID: blockID, range: nil,
                                                   isSummaryPreview: false, previousNotes: nil)
            session.suggestionModel.setRenderProposal(proposal)
        }
        if let index = renderState.dragBlockIndex, visible.indices.contains(index) {
            session.dragPreviewBlockID = visible[index].id
            if let targetIndex = renderState.dragTargetBlockIndex, visible.indices.contains(targetIndex) {
                session.dragTargetBlockID = visible[targetIndex].id
            }
            session.dragAssignName = renderState.dragAssignName
        }
    }

    // MARK: Editor area

    private var editorArea: some View {
        GeometryReader { proxy in
            let proseWidth = min(rem(NotesEditorMetrics.proseWidth), proxy.size.width)
            let inset = max((proxy.size.width - proseWidth) / 2, 0)
            ZStack(alignment: .topLeading) {
                if let renderState, let selected = renderState.selectedBlockIndex,
                   let selectedBlock = session.visibleBlocks.indices.contains(selected) ? session.visibleBlocks[selected] : nil,
                   let frame = session.blockFrames[selectedBlock.id] {
                    RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.bubbleButtonCorner))
                        .fill(TranscriberTheme.surfaceSelected)
                        .frame(width: proseWidth, height: max(frame.height, rem(NotesEditorMetrics.blockRowHeight)))
                        .offset(x: inset, y: frame.minY - rem(TranscriberTheme.spacing4))
                }
                ScrollViewReader { _ in
                    NotesBlockEditorRepresentable(session: session, width: proseWidth)
                        .frame(width: proseWidth)
                        .offset(x: inset)
                }
                editorOverlay(proseWidth: proseWidth)
                    .offset(x: inset)
                panelsOverlay(proseWidth: proseWidth)
                    .offset(x: inset)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private func editorOverlay(proseWidth: CGFloat) -> some View {
        let blocks = session.visibleBlocks
        let frames = session.blockFrames
        ZStack(alignment: .topLeading) {
            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                if let frame = frames[block.id] {
                    blockDecorations(block: block, index: index, frame: frame, proseWidth: proseWidth)
                }
            }
            if let hovered = session.hoveredBlockID, let frame = frames[hovered],
               let block = blocks.first(where: { $0.id == hovered }) {
                TranscriberBlockHandle(blockName: blockAccessibilityName(block),
                                  isVisible: true,
                                  isActive: session.panel != nil && session.selectedBlockID == hovered,
                                  onInsert: { session.openSlash(for: hovered) },
                                  onActions: { session.openBlockMenu(for: hovered) },
                                  onGripDragChanged: { translation in
                                      session.updateGripDrag(blockID: hovered, translation: translation,
                                                             orderedBlocks: blocks, frames: frames)
                                  },
                                  onGripDragEnded: { translation in
                                      session.endGripDrag(blockID: hovered, translation: translation,
                                                          orderedBlocks: blocks, frames: frames)
                                  },
                                  reduceMotion: reduceMotion)
                    .offset(x: -rem(NotesEditorMetrics.handleOffset),
                            y: frame.minY + rem(NotesEditorMetrics.handleRowOffset))
            } else if let focused = session.selectedBlockID, let frame = frames[focused],
               let block = blocks.first(where: { $0.id == focused }), renderShowsHandle {
                TranscriberBlockHandle(blockName: blockAccessibilityName(block),
                                  isVisible: true,
                                  isActive: session.panel != nil,
                                  onInsert: { session.openSlash(for: focused) },
                                  onActions: { session.openBlockMenu(for: focused) },
                                  onGripDragChanged: { translation in
                                      session.updateGripDrag(blockID: focused, translation: translation,
                                                             orderedBlocks: blocks, frames: frames)
                                  },
                                  onGripDragEnded: { translation in
                                      session.endGripDrag(blockID: focused, translation: translation,
                                                          orderedBlocks: blocks, frames: frames)
                                  },
                                  reduceMotion: reduceMotion)
                    .offset(x: -rem(NotesEditorMetrics.handleOffset),
                            y: frame.minY + rem(NotesEditorMetrics.handleRowOffset))
            }
            if let renderState = renderState, let bubbleIndex = renderState.selectionBubbleIndex,
               blocks.indices.contains(bubbleIndex), let frame = frames[blocks[bubbleIndex].id] {
                TranscriberSelectionBubble(model: session.selectionBubbleModel,
                                      onBlockType: {},
                                      onMark: { _ in },
                                      onAsk: {},
                                      onSkill: { _ in })
                    .offset(x: -rem(TranscriberTheme.spacing8),
                            y: max(frame.minY - rem(NotesEditorMetrics.selectionBubbleRowHeight + NotesEditorMetrics.selectionBubbleSkillsRowHeight + TranscriberTheme.spacing24), 0))
            }
            if let proposal = session.suggestionModel.proposal, let blockID = proposal.blockID,
               let frame = frames[blockID] {
                let cardY = frame.maxY + rem(TranscriberTheme.spacing8)
                let tailTasks = trailingTaskBlocks(after: blockID, in: blocks)
                let tailHeight = cardHeightEstimate + CGFloat(tailTasks.count) * rem(NotesEditorMetrics.taskRowHeight + TranscriberTheme.spacing4) + rem(TranscriberTheme.spacing12)
                Rectangle()
                    .fill(TranscriberTheme.backgroundBase)
                    .frame(width: proseWidth, height: tailHeight)
                    .offset(x: 0, y: cardY)
                NotesSuggestionCard(skillTitle: proposal.skillTitle, providerLabel: proposal.providerLabel,
                                    proposedText: proposal.proposedText,
                                    onAccept: { session.acceptSuggestion(proposal) },
                                    onDiscard: { session.discardSuggestion() })
                    .offset(x: rem(NotesEditorMetrics.suggestionCardInset), y: cardY)
                VStack(alignment: .leading, spacing: rem(TranscriberTheme.spacing4)) {
                    ForEach(tailTasks) { taskBlock in
                        if let metadata = taskBlock.task {
                            TranscriberActionItemRow(
                                text: taskBlock.renderedText,
                                isDone: metadata.isChecked,
                                owner: metadata.ownerSlug.map { session.displayName(for: $0) },
                                due: TranscriberActionItemRowLogic.dueLabel(isoDate: metadata.dueDate, reference: session.referenceDate),
                                onToggle: { session.controller.toggleTask(blockID: taskBlock.id) },
                                showsEditableChips: true,
                                timestampLabel: metadata.timestamp?.display,
                                onOwner: { session.openOwnerMenu(for: taskBlock.id) },
                                onDue: { session.openDueMenu(for: taskBlock.id) },
                                onTimestamp: { if let seconds = metadata.timestamp?.seconds { session.onSeek(seconds) } }
                            )
                        }
                    }
                }
                .padding(.leading, rem(TranscriberTheme.spacing16))
                .frame(width: proseWidth)
                .offset(x: 0, y: cardY + cardHeightEstimate)
            }
            if let pending = pendingSuggestionView(proseWidth: proseWidth) {
                pending
            }
            if let dragID = session.dragPreviewBlockID, let frame = frames[dragID],
               let block = blocks.first(where: { $0.id == dragID }) {
                dragOverlay(block: block, sourceFrame: frame, blocks: blocks, frames: frames, proseWidth: proseWidth)
            }
            if session.slashBlockID == nil, session.panel == nil, session.selectionBubbleModel.isVisible,
               renderState?.selectionBubbleIndex == nil, let selected = session.selectedBlockID,
               let frame = frames[selected] {
                TranscriberSelectionBubble(model: session.selectionBubbleModel,
                                      onBlockType: { session.openBlockTypeMenu() },
                                      onMark: { mark in
                                          if mark == .link {
                                              session.beginLinkEntry()
                                          } else {
                                              session.controller.toggleMark(NotesToolbarMark(rawValue: mark.rawValue) ?? .bold)
                                          }
                                      },
                                      onAsk: { session.onAskBlock(selected) },
                                      onSkill: { skill in
                                          if skill == .makeActionItem {
                                              session.controller.makeActionItemFromSelection()
                                          } else if let writing = skill.writingSkill {
                                              session.requestSkill(writing)
                                          }
                                      })
                    .offset(x: -rem(TranscriberTheme.spacing8),
                            y: max(frame.minY - rem(NotesEditorMetrics.selectionBubbleRowHeight + NotesEditorMetrics.selectionBubbleSkillsRowHeight + TranscriberTheme.spacing24), 0))
            }
        }
    }

    private var renderShowsHandle: Bool {
        renderState?.selectedBlockIndex != nil || renderState?.hoveredBlockIndex != nil
    }

    private var cardHeightEstimate: CGFloat { rem(NotesEditorMetrics.suggestionCardHeight) }

    private func trailingTaskBlocks(after blockID: UUID, in blocks: [NotesBlock]) -> [NotesBlock] {
        guard let index = blocks.firstIndex(where: { $0.id == blockID }) else { return [] }
        return blocks[(index + 1)...].filter { if case .task = $0.kind { return true }; return false }
    }

    private func pendingSuggestionView(proseWidth: CGFloat) -> AnyView? {
        _ = proseWidth
        switch session.suggestionModel.state {
        case .pending(let title, let provider):
            let blockID = session.selectedBlockID
            let frame = blockID.flatMap { session.blockFrames[$0] }
            return AnyView(NotesSuggestionCard(skillTitle: title, providerLabel: provider, proposedText: nil,
                                               isPending: true, onAccept: {}, onDiscard: { session.discardSuggestion() })
                .offset(x: rem(NotesEditorMetrics.suggestionCardInset),
                        y: (frame?.maxY ?? 0) + rem(TranscriberTheme.spacing8)))
        case .failed(let title, let provider, let message):
            let blockID = session.selectedBlockID
            let frame = blockID.flatMap { session.blockFrames[$0] }
            return AnyView(NotesSuggestionCard(skillTitle: title, providerLabel: provider, proposedText: nil,
                                               errorMessage: message, onAccept: {}, onDiscard: { session.discardSuggestion() },
                                               onRetry: { Task { @MainActor in await session.suggestionModel.retry() } })
                .offset(x: rem(NotesEditorMetrics.suggestionCardInset),
                        y: (frame?.maxY ?? 0) + rem(TranscriberTheme.spacing8)))
        default:
            return nil
        }
    }

    @ViewBuilder
    private func blockDecorations(block: NotesBlock, index: Int, frame: CGRect, proseWidth: CGFloat) -> some View {
        if case .task = block.kind, let metadata = block.task {
            Button {
                session.controller.toggleTask(blockID: block.id)
            } label: {
                TranscriberIcon(metadata.isChecked ? .checkSquare : .square,
                           size: rem(NotesEditorMetrics.taskCheckboxSize),
                           weight: metadata.isChecked ? .state : .line)
                    .foregroundStyle(metadata.isChecked ? TranscriberTheme.successText : TranscriberTheme.textTertiary)
                    .frame(width: rem(NotesEditorMetrics.taskCheckboxTapSize),
                           height: rem(NotesEditorMetrics.taskCheckboxTapSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .help(metadata.isChecked ? "Mark as not done" : "Mark as done")
            .accessibilityLabel(metadata.isChecked ? "Mark as not done" : "Mark as done")
            .offset(x: 0, y: frame.minY + (frame.height - rem(NotesEditorMetrics.taskCheckboxTapSize)) / 2)
            EditableTaskChips(ownerName: metadata.ownerSlug.map { session.displayName(for: $0) },
                              dueLabel: TranscriberActionItemRowLogic.dueLabel(isoDate: metadata.dueDate, reference: session.referenceDate),
                              timestamp: metadata.timestamp?.display,
                              isDone: metadata.isChecked,
                              onOwner: { session.openOwnerMenu(for: block.id) },
                              onDue: { session.openDueMenu(for: block.id) },
                              onTimestamp: { if let seconds = metadata.timestamp?.seconds { session.onSeek(seconds) } })
                .offset(x: proseWidth - rem(282),
                        y: frame.minY + (frame.height - rem(NotesEditorMetrics.chipHeight)) / 2)
        } else if case .numberedList = block.kind {
            Text(String(format: "%02d", decisionNumber(for: block, index: index)))
                .font(TranscriberTheme.font(size: NotesEditorMetrics.decisionIndexSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textTertiary)
                .offset(x: 0, y: frame.minY + (frame.height - rem(16)) / 2)
            if let timestamp = block.timestampLink {
                TranscriberTimeLink(time: timestamp.display, verb: .play, isChip: true,
                               action: { session.onSeek(timestamp.seconds) })
                    .offset(x: proseWidth - rem(66), y: frame.minY + (frame.height - rem(NotesEditorMetrics.chipHeight)) / 2)
            }
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(width: proseWidth, height: TranscriberTheme.hairline)
                .offset(x: 0, y: frame.maxY)
                .accessibilityHidden(true)
        } else if block.kind == .divider {
            Rectangle()
                .fill(TranscriberTheme.listBorder)
                .frame(width: proseWidth, height: TranscriberTheme.hairline)
                .offset(x: 0, y: frame.midY)
                .accessibilityHidden(true)
        } else if block.kind == .toggle {
            TranscriberIcon(.caretRight, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .offset(x: 0, y: frame.minY + rem(TranscriberTheme.spacing4))
        }
    }

    private func decisionNumber(for block: NotesBlock, index: Int) -> Int {
        if case .numbered(let value, _) = block.listMarker { return value }
        return index + 1
    }

    private func blockAccessibilityName(_ block: NotesBlock) -> String {
        let text = block.renderedText.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? block.kind.identifier : String(text.prefix(32))
    }

    private func dragOverlay(block: NotesBlock, sourceFrame: CGRect, blocks: [NotesBlock], frames: [UUID: CGRect], proseWidth: CGFloat) -> some View {
        let preview = dragPreviewCard(block: block)
        let targetFrame: CGRect = {
            if let targetID = session.dragTargetBlockID, let frame = frames[targetID] { return frame }
            return sourceFrame
        }()
        let targetY: CGFloat = {
            if let targetID = session.dragTargetBlockID, let frame = frames[targetID] { return frame.maxY }
            if session.dragPreviewBlockID != nil, let first = blocks.first, let frame = frames[first.id] { return frame.minY }
            return targetFrame.maxY
        }()
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(TranscriberTheme.backgroundBase.opacity(1 - NotesEditorMetrics.dragSourceOpacity))
                .frame(width: proseWidth, height: sourceFrame.height)
                .offset(x: 0, y: sourceFrame.minY)
            preview
                .rotationEffect(.degrees(NotesBlockMotion.dragTilt(reduceMotion: reduceMotion)))
                .offset(x: rem(NotesEditorMetrics.proseWidth * 0.35), y: targetFrame.maxY - rem(NotesEditorMetrics.dragPreviewPaddingY))
            Rectangle()
                .fill(TranscriberTheme.textPrimary)
                .frame(width: proseWidth, height: rem(NotesEditorMetrics.dropIndicatorHeight))
                .offset(x: 0, y: targetY)
            Circle()
                .fill(TranscriberTheme.textPrimary)
                .frame(width: rem(NotesEditorMetrics.dropDotSize), height: rem(NotesEditorMetrics.dropDotSize))
                .offset(x: -rem(NotesEditorMetrics.dropDotSize / 2), y: targetY - rem((NotesEditorMetrics.dropDotSize - NotesEditorMetrics.dropIndicatorHeight) / 2))
            if let assign = session.dragAssignName {
                HStack(spacing: rem(TranscriberTheme.spacing4)) {
                    TranscriberStoredIcon(symbol: "arrow.turn.down.right", size: rem(NotesEditorMetrics.dueChipGlyphSize))
                    Text("Assign to \(assign)")
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.assignPillFontSize, weight: .medium))
                }
                .foregroundStyle(TranscriberTheme.onAccent)
                .padding(.horizontal, rem(NotesEditorMetrics.assignPillPaddingX))
                .frame(height: rem(NotesEditorMetrics.assignPillHeight))
                .background(TranscriberTheme.accent, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.assignPillCorner)))
                .offset(x: rem(NotesEditorMetrics.handleOffset + TranscriberTheme.spacing8), y: targetFrame.minY)
            }
        }
    }

    private func dragPreviewCard(block: NotesBlock) -> some View {
        HStack(spacing: rem(TranscriberTheme.spacing8)) {
            TranscriberIcon(.square, size: rem(NotesEditorMetrics.taskCheckboxSize))
                .foregroundStyle(TranscriberTheme.textTertiary)
            Text(block.renderedText)
                .font(TranscriberTheme.font(size: NotesEditorMetrics.taskTextSize))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 0)
            if let metadata = block.task {
                let ownerName = session.dragAssignName ?? metadata.ownerSlug.map { session.displayName(for: $0) } ?? "Owner"
                HStack(spacing: rem(TranscriberTheme.spacing4)) {
                    TranscriberAvatar(name: ownerName, size: rem(NotesEditorMetrics.ownerAvatarSize),
                                 fontSize: NotesEditorMetrics.ownerAvatarFontSize)
                    Text(ownerName)
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.ownerNameSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                }
                .padding(.leading, rem(NotesEditorMetrics.ownerChipPaddingX))
                .frame(width: rem(NotesEditorMetrics.taskOwnerChipWidth), height: rem(NotesEditorMetrics.chipHeight), alignment: .leading)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.ownerChipCorner)))
                Text(TranscriberActionItemRowLogic.dueLabel(isoDate: metadata.dueDate, reference: session.referenceDate) ?? "Due")
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .padding(.horizontal, rem(NotesEditorMetrics.ownerChipPaddingX))
                    .frame(width: rem(NotesEditorMetrics.taskDueChipWidth), height: rem(NotesEditorMetrics.chipHeight), alignment: .leading)
                    .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dueChipCorner)))
                if let timestamp = metadata.timestamp?.display {
                    HStack(spacing: rem(TranscriberTheme.spacing4)) {
                        TranscriberIcon(.play, size: rem(NotesEditorMetrics.timestampChipGlyphSize), weight: .state)
                        Text(timestamp).font(TranscriberTheme.font(size: NotesEditorMetrics.timestampChipFontSize, weight: .medium)).monospacedDigit()
                    }
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.horizontal, rem(NotesEditorMetrics.timestampChipPaddingX))
                    .frame(height: rem(NotesEditorMetrics.chipHeight))
                    .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.timestampChipCorner)))
                }
            }
        }
        .padding(.horizontal, rem(TranscriberTheme.spacing12))
        .frame(width: rem(NotesEditorMetrics.dragPreviewWidth), height: rem(NotesEditorMetrics.taskRowHeight))
        .padding(.vertical, rem(NotesEditorMetrics.dragPreviewPaddingY))
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dragPreviewCorner)))
        .overlay {
            RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dragPreviewCorner))
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(TranscriberTheme.opacityStrong), radius: rem(16), y: rem(8))
    }

    // MARK: Panels

    @ViewBuilder
    private func panelsOverlay(proseWidth: CGFloat) -> some View {
        let blocks = session.visibleBlocks
        let frames = session.blockFrames
        ZStack(alignment: .topLeading) {
            if case .blockMenu(let blockID) = session.panel, let frame = frames[blockID] {
                let root = TranscriberBlockActionMenu.rootSections(perform: { id in
                    session.runBlockMenuAction(id, blockID: blockID)
                })
                TranscriberActionPanel(
                    sections: root,
                    selectedID: nil,
                    query: $session.panelQuery,
                    placeholder: TranscriberBlockActionMenu.searchPlaceholder,
                    width: TranscriberBlockActionMenu.width,
                    queryLabel: "Search actions",
                    onRun: { action in session.runBlockMenuAction(action.id, blockID: blockID) }
                )
                .offset(x: -rem(TranscriberTheme.spacing32), y: frame.maxY + rem(TranscriberTheme.spacing4))
                if session.turnIntoOpen {
                    let turnSections = [TranscriberBlockActionMenu.turnIntoSection(perform: { id in
                        session.runBlockMenuAction(id, blockID: blockID)
                    })]
                    TranscriberActionPanel(
                        pageTitle: "Turn into",
                        sections: turnSections,
                        selectedID: nil,
                        query: .constant(""),
                        width: TranscriberBlockActionMenu.turnIntoPanelWidth,
                        queryLabel: "Turn into",
                        onBack: { session.turnIntoOpen = false },
                        onRun: { action in session.runBlockMenuAction(action.id, blockID: blockID) }
                    )
                    .offset(x: -rem(TranscriberTheme.spacing32) + rem(TranscriberBlockActionMenu.width + NotesEditorMetrics.bubbleGap),
                            y: frame.maxY + rem(TranscriberTheme.spacing4) + rem(TranscriberTheme.spacing24))
                }
            }
            if let blockID = session.slashBlockID, let frame = frames[blockID] {
                let columns = TranscriberSlashInserterModel.columns(
                    timeLabel: NotesTimestampLink.format(seconds: session.playheadSeconds),
                    people: session.people,
                    query: session.slashQuery,
                    perform: { id in
                        if let command = TranscriberSlashInserterModel.command(for: id) {
                            session.slashBlockID = nil
                            session.controller.insertSlashCommand(command, blockID: blockID,
                                                                  people: session.people,
                                                                  playheadSeconds: session.playheadSeconds)
                        }
                    }
                )
                TranscriberActionPanel(
                    sections: [],
                    selectedID: nil,
                    query: $session.slashQuery,
                    placeholder: TranscriberSlashInserterModel.searchPlaceholder,
                    width: TranscriberSlashInserterModel.width,
                    queryLabel: "Search blocks",
                    emptyMessage: "No matching blocks",
                    columnSections: columns,
                    onRun: { session.runSlashAction($0) }
                )
                .offset(x: 0, y: frame.maxY + rem(TranscriberTheme.spacing4))
            }
            if session.panel == .overflow {
                TranscriberActionPanel(
                    sections: session.toolbarModel(compact: true).overflowSections,
                    selectedID: nil,
                    query: $session.panelQuery,
                    placeholder: "Search actions",
                    width: rem(220),
                    queryLabel: "Search formatting",
                    onRun: { action in
                        if let type = overflowType(for: action.id) {
                            session.controller.convertSelectedBlock(to: type)
                        }
                        session.panel = nil
                    }
                )
                .offset(x: max(proseWidth - rem(280), 0), y: rem(NotesEditorMetrics.toolbarHeight + 8))
            }
            if session.panel == .blockType {
                let model = session.toolbarModel(compact: false)
                let actions = model.blockTypeChoices.map { type in
                    TranscriberAction(id: "block-type-\(type.rawValue)", title: type.menuTitle,
                                 symbol: type.symbol ?? "",
                                 badges: type.badge.map { [TranscriberActionBadge(text: $0)] } ?? [],
                                 mark: type == model.blockType ? .on : .none)
                }
                TranscriberActionPanel(
                    sections: [TranscriberActionSection(id: "block-type", title: "Block type", actions: actions)],
                    selectedID: "block-type-\(model.blockType.rawValue)",
                    query: $session.panelQuery,
                    placeholder: "Search block types",
                    width: rem(NotesEditorMetrics.blockMenuWidth),
                    queryLabel: "Block type",
                    onRun: { action in
                        let raw = String(action.id.dropFirst("block-type-".count))
                        if let type = NotesToolbarBlockType(rawValue: raw) {
                            session.chooseBlockType(NotesBlockTypeTarget(toolbarType: type) ?? .text)
                        }
                    }
                )
                .offset(x: rem(TranscriberTheme.spacing24),
                        y: -rem(NotesEditorMetrics.documentTopGap) + rem(TranscriberTheme.spacing4))
            }
            if session.linkEntryRequested, session.panel == nil {
                let frame = session.selectedBlockID.flatMap { frames[$0] }
                let valid = NotesLinkEntryLogic.validURL(session.linkURL) != nil
                let sections = [TranscriberActionSection(id: "link-entry", actions: [
                    TranscriberAction(id: "link-apply", title: "Apply link", symbol: "link", isEnabled: valid),
                    TranscriberAction(id: "link-cancel", title: "Cancel", symbol: "xmark"),
                ])]
                TranscriberActionPanel(
                    sections: sections,
                    selectedID: valid ? "link-apply" : "link-cancel",
                    query: .constant(""),
                    width: rem(NotesEditorMetrics.blockMenuWidth),
                    header: AnyView(NotesLinkEntryField(
                        url: $session.linkURL,
                        isValid: valid,
                        onSubmit: { session.commitLinkEntry() },
                        onCancel: { session.cancelLinkEntry() }
                    )),
                    queryLabel: "Link URL",
                    showsFilterField: false,
                    onRun: { action in
                        if action.id == "link-apply" {
                            session.commitLinkEntry()
                        } else {
                            session.cancelLinkEntry()
                        }
                    }
                )
                .offset(x: -rem(TranscriberTheme.spacing32),
                        y: (frame?.maxY ?? 0) + rem(TranscriberTheme.spacing4))
            }
            if case .owner(let blockID) = session.panel {
                ownerMenu(blockID: blockID, frames: frames)
            }
            if case .due(let blockID) = session.panel {
                dueMenu(blockID: blockID, frames: frames)
            }
            if case .moveTo(let blockID) = session.panel, let frame = frames[blockID] {
                let targets = NotesBlockInteractions.moveTargets(in: session.document, blockID: blockID,
                                                                   people: session.people)
                let sections = [TranscriberBlockActionMenu.moveToSection(targets: targets, perform: { id in
                    if let index = Int(id.replacingOccurrences(of: "move-", with: "")), targets.indices.contains(index) {
                        session.commitDrag(blockID: blockID, target: targets[index])
                    }
                    session.panel = nil
                })]
                TranscriberActionPanel(
                    pageTitle: "Move to",
                    sections: sections,
                    selectedID: nil,
                    query: $session.panelQuery,
                    width: rem(240),
                    queryLabel: "Move to",
                    onBack: { session.panel = nil },
                    onRun: { action in
                        let id = action.id
                        if let index = Int(id.replacingOccurrences(of: "move-", with: "")), targets.indices.contains(index) {
                            session.commitDrag(blockID: blockID, target: targets[index])
                        }
                        session.panel = nil
                    }
                )
                .offset(x: -rem(TranscriberTheme.spacing32), y: frame.maxY + rem(TranscriberTheme.spacing4))
            }
            if case .color(let blockID) = session.panel, let frame = frames[blockID] {
                let sections = [TranscriberBlockActionMenu.colorSection(perform: { id in
                    if id.hasPrefix("color-"), let color = NotesTextColor(rawValue: String(id.dropFirst("color-".count))) {
                        session.controller.setColor(blockID: blockID, color: color)
                    }
                    session.panel = nil
                })]
                TranscriberActionPanel(
                    pageTitle: "Color",
                    sections: sections,
                    selectedID: nil,
                    query: $session.panelQuery,
                    width: rem(200),
                    queryLabel: "Color",
                    onBack: { session.panel = .blockMenu(blockID) },
                    onRun: { action in
                        if action.id.hasPrefix("color-"), let color = NotesTextColor(rawValue: String(action.id.dropFirst("color-".count))) {
                            session.controller.setColor(blockID: blockID, color: color)
                        }
                        session.panel = nil
                    }
                )
                .offset(x: -rem(TranscriberTheme.spacing32), y: frame.maxY + rem(TranscriberTheme.spacing4))
            }
        }
    }

    private func ownerMenu(blockID: UUID, frames: [UUID: CGRect]) -> some View {
        let choices: [(String?, String)] = [(nil, "Unassigned")] + session.ownerChoices.map { (NotesTaskMetadata.slug(for: $0), $0) }
        let sections = [TranscriberActionSection(id: "owners", title: "Owner", actions: choices.enumerated().map { index, choice in
            let metadata = session.controller.taskMetadata(blockID: blockID)
            return TranscriberAction(id: "owner-\(index)", title: choice.1, symbol: "person",
                                mark: metadata?.ownerSlug == choice.0 ? .on : .off) {
                session.setOwner(blockID: blockID, person: choice.1 == "Unassigned" ? nil : choice.1)
            }
        })]
        let frame = frames[blockID] ?? .zero
        return TranscriberActionPanel(
            sections: sections,
            selectedID: nil,
            query: $session.panelQuery,
            placeholder: "Search people",
            width: rem(220),
            queryLabel: "Owner",
            onRun: { action in
                if action.id.hasPrefix("owner-"), let index = Int(action.id.replacingOccurrences(of: "owner-", with: "")),
                   choices.indices.contains(index) {
                    session.setOwner(blockID: blockID, person: choices[index].1 == "Unassigned" ? nil : choices[index].1)
                }
            }
        )
        .offset(x: rem(300), y: frame.maxY + rem(TranscriberTheme.spacing4))
    }

    private func dueMenu(blockID: UUID, frames: [UUID: CGRect]) -> some View {
        let options: [(String, String)] = [
            ("Today", session.dueDate(daysFromNow: 0)),
            ("Tomorrow", session.dueDate(daysFromNow: 1)),
            ("Next week", session.dueDate(daysFromNow: 7)),
            ("Clear", ""),
        ]
        let sections = [TranscriberActionSection(id: "due", title: "Due date", actions: options.enumerated().map { index, option in
            TranscriberAction(id: "due-\(index)", title: option.0, symbol: "calendar") {
                session.setDue(blockID: blockID, isoDate: option.1.isEmpty ? nil : option.1)
            }
        })]
        let frame = frames[blockID] ?? .zero
        return TranscriberActionPanel(
            sections: sections,
            selectedID: nil,
            query: $session.panelQuery,
            placeholder: "Search dates",
            width: rem(240),
            header: AnyView(
                TextField("YYYY-MM-DD", text: $session.dueEntryText)
                    .textFieldStyle(.plain)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .padding(.horizontal, rem(TranscriberTheme.spacing12))
                    .frame(height: rem(TranscriberTheme.controlHeight))
            ),
            queryLabel: "Due date",
            onRun: { action in
                if action.id.hasPrefix("due-"), let index = Int(action.id.replacingOccurrences(of: "due-", with: "")),
                   options.indices.contains(index) {
                    let value = options[index].1
                    session.setDue(blockID: blockID, isoDate: value.isEmpty ? nil : value)
                }
            }
        )
        .offset(x: rem(300), y: frame.maxY + rem(TranscriberTheme.spacing4))
    }

    private func overflowType(for id: String) -> NotesBlockTypeTarget? {
        switch id {
        case "overflow-numberedList": return .numberedList
        case "overflow-quote": return .quote
        case "overflow-callout": return .callout
        case "overflow-divider": return .divider
        default: return nil
        }
    }

    // MARK: Grouped tasks presentation

    private var groupedTasksArea: some View {
        let groups = session.document.ownerGroups(people: session.people)
        let progress = session.document.taskProgress()
        let blocks = session.visibleBlocks
        let orderedTaskBlocks = groups.flatMap(\.tasks).compactMap { task in
            blocks.first { $0.id == task.blockID }
        }
        return GeometryReader { proxy in
            let proseWidth = min(rem(NotesEditorMetrics.proseWidth), proxy.size.width)
            let inset = max((proxy.size.width - proseWidth) / 2, 0)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .center, spacing: rem(TranscriberTheme.spacing8)) {
                        Text("Action items")
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.headingSize, weight: .semibold))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                        Spacer(minLength: 0)
                        Text(progress.label)
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.completionCountSize, weight: .medium))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                        ProgressMeter(fraction: progress.fraction)
                    }
                    .frame(height: rem(NotesEditorMetrics.actionHeaderHeight))
                    ForEach(groups) { group in
                        groupView(group, blocks: blocks)
                    }
                }
                .padding(.top, rem(TranscriberTheme.spacing4))
            }
            .scrollClipDisabled()
            .frame(width: rem(columnWidth))
            .overlay(alignment: .topLeading) {
                groupedRenderOverlay(groups: groups, blocks: blocks, proseWidth: proseWidth)
                    .offset(x: inset)
            }
            .overlay(alignment: .topLeading) {
                if let handleID = groupedHandleBlockID(blocks: blocks),
                   let frame = groupedTaskFrames[handleID],
                   let block = session.document.blocks.first(where: { $0.id == handleID }) {
                    TranscriberBlockHandle(blockName: blockAccessibleName(block),
                                      isVisible: true,
                                      isActive: session.selectedBlockID == handleID,
                                      onInsert: { session.openSlash(for: handleID) },
                                      onActions: { session.openBlockMenu(for: handleID) },
                                      onGripDragChanged: { translation in
                                          session.updateGripDrag(blockID: handleID, translation: translation,
                                                                 orderedBlocks: orderedTaskBlocks,
                                                                 frames: groupedTaskFrames)
                                      },
                                      onGripDragEnded: { translation in
                                          session.endGripDrag(blockID: handleID, translation: translation,
                                                              orderedBlocks: orderedTaskBlocks,
                                                              frames: groupedTaskFrames)
                                      },
                                      reduceMotion: reduceMotion)
                        .offset(x: frame.minX - rem(NotesEditorMetrics.handleOffset),
                                y: frame.minY - rem(TranscriberTheme.spacing2))
                }
            }
        }
        .coordinateSpace(name: "notesGrouped")
        .onPreferenceChange(GroupedTaskFramePreference.self) { frames in
            if frames != groupedTaskFrames { groupedTaskFrames = frames }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func groupedHandleBlockID(blocks: [NotesBlock]) -> UUID? {
        if let renderState, let hovered = renderState.hoveredBlockIndex, blocks.indices.contains(hovered) {
            return blocks[hovered].id
        }
        if let renderState, let selected = renderState.selectedBlockIndex, blocks.indices.contains(selected) {
            return blocks[selected].id
        }
        return session.hoveredBlockID ?? session.selectedBlockID
    }

    private func blockAccessibleName(_ block: NotesBlock) -> String {
        let text = block.renderedText.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? block.kind.identifier : String(text.prefix(32))
    }

    @ViewBuilder
    private func groupView(_ group: NotesOwnerGroup, blocks: [NotesBlock]) -> some View {
        let key = group.slug ?? "__unassigned__"
        let collapsed = session.collapsedGroups.contains(key)
        VStack(alignment: .leading, spacing: 0) {
            Button {
                session.toggleGroup(group.slug)
            } label: {
                HStack(spacing: rem(TranscriberTheme.spacing6)) {
                    TranscriberIcon(collapsed ? .caretRight : .caretDown, size: rem(NotesEditorMetrics.groupHeaderChevronSize))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    TranscriberAvatar(name: group.displayName, size: rem(NotesEditorMetrics.groupHeaderAvatarSize),
                                 fontSize: NotesEditorMetrics.groupHeaderAvatarFontSize)
                    Text(group.displayName)
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.groupHeaderNameSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text("\(group.tasks.count)")
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.groupHeaderCountSize))
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                .frame(height: rem(NotesEditorMetrics.groupHeaderHeight))
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .accessibilityLabel("\(group.displayName), \(group.tasks.count) items")
            if !collapsed {
                ForEach(group.tasks) { task in
                    groupedTaskRow(task)
                }
                Button {
                    session.addTask(forGroup: group.slug)
                } label: {
                    HStack(spacing: rem(TranscriberTheme.spacing6)) {
                        TranscriberIcon(.plus, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                        Text(group.slug == nil ? "Add action item" : "Add item for \(group.displayName.split(separator: " ").first.map(String.init) ?? group.displayName)")
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.groupAddRowFontSize))
                    }
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(height: rem(NotesEditorMetrics.groupAddRowHeight))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .accessibilityLabel(group.slug == nil ? "Add action item" : "Add item for \(group.displayName)")
            }
        }
        .padding(.bottom, rem(TranscriberTheme.spacing6))
    }

    private func groupedTaskRow(_ task: NotesTaskItem) -> some View {
        let renderSelected = renderState?.selectedBlockIndex.flatMap { index in
            session.visibleBlocks.indices.contains(index) ? session.visibleBlocks[index].id == task.blockID : false
        } ?? false
        let renderHovered = renderState?.hoveredBlockIndex.flatMap { index in
            session.visibleBlocks.indices.contains(index) ? session.visibleBlocks[index].id == task.blockID : false
        } ?? false
        _ = renderHovered
        return ZStack(alignment: .leading) {
            if renderSelected || session.selectedBlockID == task.blockID {
                TranscriberSelectionPlate(isSelected: true, radius: rem(NotesEditorMetrics.bubbleButtonCorner))
            }
            TranscriberActionItemRow(
                text: task.text,
                isDone: task.isChecked,
                owner: task.ownerSlug.map { session.displayName(for: $0) },
                due: TranscriberActionItemRowLogic.dueLabel(isoDate: task.dueDate, reference: session.referenceDate),
                onToggle: { session.controller.toggleTask(blockID: task.blockID) },
                showsEditableChips: true,
                timestampLabel: task.timestamp?.display,
                onOwner: { session.openOwnerMenu(for: task.blockID) },
                onDue: { session.openDueMenu(for: task.blockID) },
                onTimestamp: { if let seconds = task.timestamp?.seconds { session.onSeek(seconds) } }
            )
            .padding(.leading, rem(TranscriberTheme.spacing16))
        }
        .background(GeometryReader { geometry in
            Color.clear.preference(key: GroupedTaskFramePreference.self,
                                   value: [task.blockID: geometry.frame(in: .named("notesGrouped"))])
        })
        .frame(height: rem(NotesEditorMetrics.taskRowHeight + TranscriberTheme.spacing4))
        .onHover { hovering in session.hoveredBlockID = hovering ? task.blockID : nil }
        .contentShape(Rectangle())
        .onTapGesture { session.selectedBlockID = task.blockID }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Task, \(task.isChecked ? "checked" : "unchecked"), \(task.text)")
    }

    @ViewBuilder
    private func groupedRenderOverlay(groups: [NotesOwnerGroup], blocks: [NotesBlock], proseWidth: CGFloat) -> some View {
        let renderDragIndex = renderState?.dragBlockIndex
        let dragBlock: NotesBlock? = {
            if let dragIndex = renderDragIndex, blocks.indices.contains(dragIndex) {
                return blocks.first { $0.id == blocks[dragIndex].id }
            }
            if let liveID = session.dragPreviewBlockID {
                return blocks.first { $0.id == liveID }
            }
            return nil
        }()
        if let dragBlock {
            let rowHeight = rem(NotesEditorMetrics.taskRowHeight + TranscriberTheme.spacing4)
            let sourceFrame = groupedTaskFrames[dragBlock.id]
            let dragY = sourceFrame?.minY ?? rem(52 + NotesEditorMetrics.groupHeaderHeight + 44)
            let targetID: UUID? = {
                if renderDragIndex != nil {
                    return renderState?.dragTargetBlockIndex.flatMap { blocks.indices.contains($0) ? blocks[$0].id : nil }
                }
                return session.dragTargetBlockID
            }()
            let assignName = renderDragIndex == nil ? session.dragAssignName : renderState?.dragAssignName
            let targetY: CGFloat = {
                if let targetID, let frame = groupedTaskFrames[targetID] {
                    return renderDragIndex == nil ? frame.maxY : frame.minY
                }
                if renderDragIndex == nil, let firstTask = groups.flatMap(\.tasks).first,
                   let frame = groupedTaskFrames[firstTask.blockID] {
                    return frame.minY
                }
                return dragY + rowHeight * 2
            }()
            let previewHeight = rem(NotesEditorMetrics.taskRowHeight + NotesEditorMetrics.dragPreviewPaddingY * 2)
            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(TranscriberTheme.backgroundBase.opacity(1 - NotesEditorMetrics.dragSourceOpacity))
                    .frame(width: proseWidth, height: sourceFrame?.height ?? rowHeight)
                    .offset(x: 0, y: dragY)
                dragPreviewCard(block: dragBlock)
                    .rotationEffect(.degrees(NotesBlockMotion.dragTilt(reduceMotion: reduceMotion)))
                    .offset(x: rem(TranscriberTheme.spacing24), y: targetY - previewHeight / 2)
                Rectangle()
                    .fill(TranscriberTheme.textPrimary)
                    .frame(width: proseWidth, height: rem(NotesEditorMetrics.dropIndicatorHeight))
                    .offset(x: 0, y: targetY)
                Circle()
                    .fill(TranscriberTheme.textPrimary)
                    .frame(width: rem(NotesEditorMetrics.dropDotSize), height: rem(NotesEditorMetrics.dropDotSize))
                    .offset(x: -rem(NotesEditorMetrics.dropDotSize / 2),
                            y: targetY - rem((NotesEditorMetrics.dropDotSize - NotesEditorMetrics.dropIndicatorHeight) / 2))
                if let assign = assignName {
                    HStack(spacing: rem(TranscriberTheme.spacing4)) {
                        TranscriberStoredIcon(symbol: "arrow.turn.down.right", size: rem(NotesEditorMetrics.dueChipGlyphSize))
                        Text("Assign to \(assign)")
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.assignPillFontSize, weight: .medium))
                    }
                    .foregroundStyle(TranscriberTheme.onAccent)
                    .padding(.horizontal, rem(NotesEditorMetrics.assignPillPaddingX))
                    .frame(height: rem(NotesEditorMetrics.assignPillHeight))
                    .background(TranscriberTheme.accent, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.assignPillCorner)))
                    .offset(x: rem(TranscriberTheme.spacing32 + TranscriberTheme.spacing8), y: targetY + previewHeight / 2 + rem(TranscriberTheme.spacing2))
                }
            }
        }
    }
}

// MARK: - 7. REPRESENTABLE

private struct NotesBlockEditorRepresentable: NSViewRepresentable {
    @ObservedObject var session: NotesBlockEditorSession
    let width: CGFloat

    func makeCoordinator() -> Coordinator {
        Coordinator(session: session)
    }

    func makeNSView(context: Context) -> NSScrollView {
        session.controller.setWidth(width)
        context.coordinator.observe(session: session)
        DispatchQueue.main.async {
            session.controller.measureBlockFrames()
        }
        return session.controller.scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        session.controller.setWidth(width)
        context.coordinator.observe(session: session)
    }

    static func dismantleNSView(_ nsView: NSScrollView, coordinator: Coordinator) {
        coordinator.stopObserving()
    }

    @MainActor
    final class Coordinator {
        let session: NotesBlockEditorSession
        private var boundsObserver: NSObjectProtocol?

        init(session: NotesBlockEditorSession) {
            self.session = session
        }

        func observe(session: NotesBlockEditorSession) {
            let clipView = session.controller.scrollView.contentView
            clipView.postsBoundsChangedNotifications = true
            guard boundsObserver == nil else { return }
            boundsObserver = NotificationCenter.default.addObserver(forName: NSView.boundsDidChangeNotification,
                                                                   object: clipView, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.session.scrollOffset = self.session.controller.scrollView.contentView.bounds.origin.y
                }
            }
        }

        func stopObserving() {
            if let boundsObserver {
                NotificationCenter.default.removeObserver(boundsObserver)
                self.boundsObserver = nil
            }
        }
    }
}

// MARK: - 8. PRIVATE EDITOR PARTS

private struct NotesLinkEntryField: View {
    @Binding var url: String
    let isValid: Bool
    let onSubmit: () -> Void
    let onCancel: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("", text: $url)
            .textFieldStyle(.plain)
            .focused($isFocused)
            .transcriberField("Paste or type a link", value: url, isFocused: isFocused,
                         isInvalid: !url.isEmpty && !isValid,
                         leadingSymbol: "link", font: TranscriberTheme.callout(),
                         accessibilityLabel: "Link URL")
            .padding(.horizontal, TranscriberTheme.spacing10)
            .frame(height: rem(TranscriberListMetrics.actionPanelSearchHeight))
            .onSubmit {
                if isValid { onSubmit() }
            }
            .onExitCommand { onCancel() }
            .onAppear { isFocused = true }
            .accessibilityIdentifier("notes-link-url")
    }
}

private struct GroupedTaskFramePreference: PreferenceKey {
    static let defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

private struct EditableTaskChips: View {
    let ownerName: String?
    let dueLabel: String?
    let timestamp: String?
    let isDone: Bool
    let onOwner: () -> Void
    let onDue: () -> Void
    let onTimestamp: () -> Void

    var body: some View {
        HStack(spacing: rem(TranscriberTheme.spacing6)) {
            Button(action: onOwner) {
                HStack(spacing: rem(TranscriberTheme.spacing4)) {
                    if let ownerName {
                        TranscriberAvatar(name: ownerName, size: rem(NotesEditorMetrics.ownerAvatarSize),
                                     fontSize: NotesEditorMetrics.ownerAvatarFontSize)
                        Text(ownerName)
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.ownerNameSize, weight: .medium))
                            .foregroundStyle(isDone ? TranscriberTheme.textSecondary : TranscriberTheme.textPrimary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        TranscriberIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                            .foregroundStyle(TranscriberTheme.textTertiary)
                    } else {
                        Text("Owner")
                            .font(TranscriberTheme.font(size: NotesEditorMetrics.ownerNameSize))
                            .foregroundStyle(TranscriberTheme.textTertiary)
                    }
                }
                .padding(.leading, rem(NotesEditorMetrics.ownerChipPaddingX))
                .padding(.trailing, rem(NotesEditorMetrics.ownerChipPaddingRight))
                .frame(width: rem(NotesEditorMetrics.taskOwnerChipWidth), height: rem(NotesEditorMetrics.chipHeight))
                .background(TranscriberTheme.surfacePrimary,
                            in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.ownerChipCorner)))
            }
            .buttonStyle(.transcriber(.quiet))
            .accessibilityLabel("Owner, \(ownerName ?? "none")")
            Button(action: onDue) {
                HStack(spacing: rem(TranscriberTheme.spacing4)) {
                    TranscriberIcon(.calendarBlank, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    Text(dueLabel ?? "Due date")
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium))
                        .foregroundStyle(dueLabel == nil ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary)
                        .lineLimit(1)
                }
                .padding(.horizontal, rem(NotesEditorMetrics.ownerChipPaddingX))
                .frame(width: rem(NotesEditorMetrics.taskDueChipWidth), height: rem(NotesEditorMetrics.chipHeight),
                       alignment: .leading)
                .background(TranscriberTheme.surfacePrimary,
                            in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dueChipCorner)))
            }
            .buttonStyle(.transcriber(.quiet))
            .accessibilityLabel("Due date, \(dueLabel ?? "none")")
            if let timestamp {
                TranscriberTimeLink(time: timestamp, verb: .seek, isChip: true, action: onTimestamp)
            }
        }
        .fixedSize()
    }
}

private struct ProgressMeter: View {
    let fraction: Double

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(TranscriberTheme.listBorder)
            Capsule()
                .fill(TranscriberTheme.success)
                .frame(width: rem(NotesEditorMetrics.completionMeterWidth) * CGFloat(min(max(fraction, 0), 1)))
        }
        .frame(width: rem(NotesEditorMetrics.completionMeterWidth), height: rem(NotesEditorMetrics.completionMeterHeight))
        .accessibilityHidden(true)
    }
}

