// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Editor
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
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

// MARK: - 1. SINGLE TEXTKIT 2 CONTROLLER

/// One TextKit 2 text view represents every block of a notes document. TextKit 2 holds the
/// attributed string, continuous selection, marked input text and one undo stack, while the pure
/// document model keeps the Markdown source slices and serializes only edited blocks.
@MainActor
final class NotesBlockEditorController: NSObject, NSTextViewDelegate {
    let contentStorage: NSTextContentStorage
    let textLayoutManager: NSTextLayoutManager
    let textContainer: NSTextContainer
    let textView: NSTextView
    let scrollView: NSScrollView
    private(set) var document: NotesBlockDocument

    var onMarkdownChange: ((String) -> Void)?
    var reduceMotion: Bool = false
    private(set) var publicationCount = 0
    private(set) var lastPublishedMarkdown: String?
    private(set) var isRestyleDeferred = false
    private(set) var blockDisplayRanges: [UUID: NSRange] = [:]

    private let fallbackUndoManager: UndoManager = {
        let manager = UndoManager()
        manager.groupsByEvent = false
        return manager
    }()
    private var internalChange = false
    private var pendingPublication = false

    init(document: NotesBlockDocument, width: CGFloat = 720, onMarkdownChange: ((String) -> Void)? = nil) {
        _ = NSApplication.shared
        self.document = document
        self.onMarkdownChange = onMarkdownChange

        contentStorage = NSTextContentStorage()
        textLayoutManager = NSTextLayoutManager()
        contentStorage.addTextLayoutManager(textLayoutManager)
        textContainer = NSTextContainer(size: NSSize(width: width, height: 1_000_000))
        textContainer.widthTracksTextView = false
        textContainer.heightTracksTextView = false
        textLayoutManager.textContainer = textContainer

        textView = NSTextView(frame: NSRect(x: 0, y: 0, width: width, height: 400), textContainer: textContainer)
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
        textView.drawsBackground = true
        textView.backgroundColor = MuesliTheme.backgroundDeepNSColor
        textView.textColor = NSColor(MuesliTheme.textPrimary)
        textView.insertionPointColor = NSColor(MuesliTheme.textPrimary)
        textView.minSize = NSSize(width: width, height: 0)
        textView.maxSize = NSSize(width: width, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.setAccessibilityLabel("Meeting notes")

        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.documentView = textView

        lastPublishedMarkdown = document.serialized()
        loadDisplay(document, selection: nil)
    }

    // MARK: Display and styling

    private var baseFont: NSFont { AppFonts.font(size: 16) }
    private var baseColor: NSColor { NSColor(MuesliTheme.textPrimary) }
    private var secondaryColor: NSColor { NSColor(MuesliTheme.textSecondary) }

    private func baseAttributes() -> [NSAttributedString.Key: Any] {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 3
        return [
            .font: baseFont,
            .foregroundColor: baseColor,
            .paragraphStyle: style,
        ]
    }

    private func blockAttributes(for block: NotesBlock) -> [NSAttributedString.Key: Any] {
        var attributes = baseAttributes()
        var pointSize: CGFloat = 16
        switch block.kind {
        case .heading(let level):
            pointSize = level == 1 ? 24 : (level == 2 ? 20 : 17)
            attributes[.font] = AppFonts.font(size: pointSize, weight: .semibold)
        case .quote, .callout:
            attributes[.font] = AppFonts.font(size: 16, italic: true)
            attributes[.foregroundColor] = secondaryColor
        case .codeBlock:
            attributes[.font] = NSFont.monospacedSystemFont(ofSize: 14, weight: .regular)
            attributes[.foregroundColor] = secondaryColor
        case .task:
            pointSize = 15
            attributes[.font] = AppFonts.font(size: pointSize)
        case .divider:
            attributes[.foregroundColor] = secondaryColor
        case .toggle, .opaque, .paragraph, .bulletedList, .numberedList:
            break
        }
        attributes[.notesBlockID] = block.id.uuidString
        attributes[.notesBlockKind] = block.kind.identifier
        attributes[.notesBlockAccessibility] = block.accessibilityLabel
        return attributes
    }

    private func typingAttributes(for block: NotesBlock) -> [NSAttributedString.Key: Any] {
        blockAttributes(for: block)
    }

    private func buildAttributedString(from document: NotesBlockDocument) -> (NSAttributedString, [UUID: NSRange]) {
        let pieces = document.blocks.map(\.displayText)
        let combined = pieces.joined(separator: "\n")
        let result = NSMutableAttributedString(string: combined, attributes: baseAttributes())
        var ranges: [UUID: NSRange] = [:]
        var offset = 0
        for (index, block) in document.blocks.enumerated() {
            let length = (block.displayText as NSString).length
            let range = NSRange(location: offset, length: length)
            ranges[block.id] = range
            if length > 0 {
                result.addAttributes(blockAttributes(for: block), range: range)
                applyInlineSpans(on: result, block: block, blockRange: range)
            }
            offset += length
            if index < document.blocks.count - 1 { offset += 1 }
        }
        return (result, ranges)
    }

    private func applyInlineSpans(on attributed: NSMutableAttributedString, block: NotesBlock, blockRange: NSRange) {
        guard let inline = block.inline else { return }
        if !inline.anchors.isEmpty {
            let anchorText = inline.anchors.map { "<a id=\"\($0.id)\"></a>" }.joined()
            attributed.addAttribute(.notesBlockAccessibility, value: "\(block.accessibilityLabel) \(anchorText)", range: blockRange)
        }
        var baseSize: CGFloat = 16
        switch block.kind {
        case .heading(let level): baseSize = level == 1 ? 24 : (level == 2 ? 20 : 17)
        case .task: baseSize = 15
        default: baseSize = 16
        }
        for span in inline.spans {
            let location = blockRange.location + span.contentRange.location
            let upper = location + span.contentRange.length
            guard span.contentRange.length > 0, location >= blockRange.location, upper <= NSMaxRange(blockRange) else { continue }
            let range = NSRange(location: location, length: span.contentRange.length)
            attributed.addAttribute(.notesInlineStyles, value: NSNumber(value: span.styles.rawValue), range: range)
            var font = AppFonts.font(size: baseSize, weight: span.styles.contains(.bold) ? .bold : .regular, italic: span.styles.contains(.italic))
            if span.styles.contains(.inlineCode) {
                font = NSFont.monospacedSystemFont(ofSize: max(12, baseSize - 2), weight: .regular)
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
                if let url = URL(string: link) {
                    attributed.addAttribute(.link, value: url, range: range)
                }
            }
            if let color = span.color {
                attributed.addAttribute(.notesInlineColor, value: color, range: range)
            }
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
    }

    /// Loads a document from outside the editor without registering an undo step or publishing a
    /// change. Used when a meeting or notes source switches.
    func load(_ newDocument: NotesBlockDocument, selection: NSRange? = nil) {
        loadDisplay(newDocument, selection: selection)
    }

    func clampedSelection(_ selection: NSRange, in string: String) -> NSRange {
        let length = (string as NSString).length
        let location = min(max(0, selection.location), length)
        let rangeLength = min(max(0, selection.length), length - location)
        return NSRange(location: location, length: rangeLength)
    }

    private func clampedSelection(_ selection: NSRange, in document: NotesBlockDocument) -> NSRange {
        let pieces = document.blocks.map(\.displayText)
        let combined = pieces.joined(separator: "\n")
        return clampedSelection(selection, in: combined)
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

    private func updateTypingAttributes() {
        let selection = textView.selectedRange()
        if let block = block(at: selection.location) {
            textView.typingAttributes = typingAttributes(for: block)
        }
    }

    func placeCaret(inBlockAt index: Int, atEnd: Bool = true) {
        guard document.blocks.indices.contains(index), let range = blockDisplayRanges[document.blocks[index].id] else { return }
        let location = atEnd ? NSMaxRange(range) : range.location
        textView.setSelectedRange(NSRange(location: location, length: 0))
        updateTypingAttributes()
    }

    func displayRange(forBlockAt index: Int) -> NSRange? {
        guard document.blocks.indices.contains(index) else { return nil }
        if let range = blockDisplayRanges[document.blocks[index].id], NSMaxRange(range) <= (textView.string as NSString).length {
            return range
        }
        return currentBlockRuns().first { $0.id == document.blocks[index].id }?.range
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        guard !internalChange else { return }
        updateTypingAttributes()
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
        publishIfChanged()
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

        for block in updated.blocks {
            guard let run = runs.first(where: { $0.id == block.id }), run.range.location < storage.length, NSMaxRange(run.range) <= storage.length else {
                updatedBlocks.append(block)
                continue
            }
            let newDisplay = nsString.substring(with: run.range)
            newRanges[block.id] = run.range
            if newDisplay == block.displayText {
                updatedBlocks.append(block)
                continue
            }
            updatedBlocks.append(applyingDisplayText(newDisplay, to: block))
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
        if let block = block(at: textView.selectedRange().location) {
            textView.typingAttributes = typingAttributes(for: block)
        } else {
            textView.typingAttributes = baseAttributes()
        }
    }

    private func applyingDisplayText(_ newDisplay: String, to block: NotesBlock) -> NotesBlock {
        var updated = block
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

    /// Runs one pure document edit and registers the whole text and model replacement as one undo
    /// group. Cross-block moves therefore undo and redo in a single step with selection restored.
    func performBlockEdit(actionName: String, _ transform: (NotesBlockDocument) -> NotesBlockDocument) {
        let oldDocument = document
        let oldSelection = textView.selectedRange()
        let newDocument = transform(oldDocument)
        guard newDocument.serialized() != oldDocument.serialized() else { return }
        let newSelection = clampedSelection(oldSelection, in: newDocument)
        loadDisplay(newDocument, selection: newSelection)
        registerUndoTransition(
            target: oldDocument,
            targetSelection: oldSelection,
            actionName: actionName
        )
        publishIfChanged()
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
        }
        manager.setActionName(actionName)
        if grouping { manager.endUndoGrouping() }
    }

    // MARK: Accessibility and layout measurement

    func accessibilityLabel(forBlockAt index: Int) -> String? {
        guard document.blocks.indices.contains(index) else { return nil }
        return document.blocks[index].accessibilityLabel
    }

    func accessibilityRole(forBlockAt index: Int) -> NotesBlockAccessibilityRole? {
        guard document.blocks.indices.contains(index) else { return nil }
        return document.blocks[index].accessibilityRole
    }

    func accessibilityAttribute(at location: Int) -> String? {
        guard let storage = textView.textStorage, location >= 0, location < storage.length else { return nil }
        return storage.attribute(.notesBlockAccessibility, at: location, effectiveRange: nil) as? String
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

// MARK: - 2. PROTOTYPE VIEW

/// A self-contained SwiftUI host for the single TextKit 2 view. Nothing in the app references it
/// yet, so it stays behind no UI entry point until the build adopts it.
@MainActor
struct NotesBlockEditor: NSViewRepresentable {
    var initialDocument: NotesBlockDocument
    var onMarkdownChange: (String) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(document: initialDocument, onMarkdownChange: onMarkdownChange)
    }

    func makeNSView(context: Context) -> NSScrollView {
        context.coordinator.controller.scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {}

    @MainActor
    final class Coordinator {
        let controller: NotesBlockEditorController

        init(document: NotesBlockDocument, onMarkdownChange: @escaping (String) -> Void) {
            controller = NotesBlockEditorController(document: document, onMarkdownChange: onMarkdownChange)
        }
    }
}
