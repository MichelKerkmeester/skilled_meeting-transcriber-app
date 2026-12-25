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
import TranscriberCore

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
    /// is at the start of the text or right after a newline. This is the mark alone, never the notes.
    static func insertion(prefix: String, textBeforeCursor: String) -> String {
        guard let lastCharacter = textBeforeCursor.last else { return prefix }
        return lastCharacter.isNewline ? prefix : "\n" + prefix
    }
}

/// How the page around the editor reaches the notes on screen. It holds no editor while none is shown.
@MainActor
final class NotesEditorHandle {
    weak var session: NotesBlockEditorSession?
    /// Whether a mark was made with no editor on screen. The one that then appears takes the keyboard
    /// behind the mark, as an editor on screen does.
    private(set) var hasNewMark = false
    /// The editor that held the keyboard when the meeting went on to another status, and its notes then.
    private var leaving: (session: NotesBlockEditorSession, notes: String, isInUse: Bool)?
    private var page: (meetingID: Int64, status: MeetingStatus)?

    /// Called while the page is built. A stop, the end of the processing and a resume each draw another page,
    /// whose own editor takes the place of the one on screen. That one still holds the keyboard here, so the
    /// next one can go on with its text, its caret and the keyboard.
    func prepare(for meetingID: Int64, status: MeetingStatus) {
        let former = page
        page = (meetingID, status)
        guard let former else { return }
        if former.meetingID != meetingID {
            leaving = nil
        } else if former.status != status, let session, let window = session.controller.textView.window,
                  window.firstResponder === session.controller.textView {
            leaving = (session, session.controller.markdown, window.isKeyWindow)
        }
    }

    /// Whether the person was writing in these notes when their editor left, in the window they work in.
    var isWriting: Bool { leaving?.isInUse == true }

    /// Whether the next editor gets the keyboard, for a new mark or from the editor that left. It has to
    /// open in the order of the note then, because by owner the note stands out of sight.
    var bringsKeyboard: Bool { hasNewMark || leaving != nil }

    func forgetKeyboard() { leaving = nil }

    /// Puts a mark on its own line below the notes. An editor on screen takes it as an edit of its own
    /// and saves it as one. Without an editor the whole notes with the mark come back, to be saved.
    func addMark(_ prefix: String, to notes: String) -> String? {
        guard let session else {
            hasNewMark = true
            return notes + MeetingMark.insertion(prefix: prefix, textBeforeCursor: notes)
        }
        session.addMark(prefix)
        return nil
    }

    /// Takes an editor that comes on screen.
    func show(_ session: NotesBlockEditorSession) {
        self.session = session
        let former = leaving
        let atEnd = hasNewMark
        leaving = nil
        hasNewMark = false
        guard former != nil || atEnd else { return }
        // The text view stands in its window only after this pass.
        DispatchQueue.main.async {
            // The order may have changed since. Keys must never reach text nobody can see.
            session.showTasks(byOwner: false)
            if let former { session.goOn(from: former.session, notes: former.notes) }
            if atEnd { session.controller.takeKeyboardAtEnd() }
        }
    }

    /// Forgets a mark no editor came for, when the page goes to other notes.
    func forgetNewMark() { hasNewMark = false }
}

extension NotesBlockTypeTarget {
    init(_ type: NotesToolbarBlockType) {
        switch type {
        case .text: self = .text
        case .heading1: self = .heading1
        case .heading2: self = .heading2
        case .heading3: self = .heading3
        case .bulletedList: self = .bulletedList
        case .numberedList: self = .numberedList
        case .todo: self = .todo
        case .quote: self = .quote
        case .callout: self = .callout
        case .codeBlock: self = .codeBlock
        case .toggle: self = .toggle
        case .divider: self = .divider
        }
    }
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
    /// The card while the model writes, and after it failed with this reason.
    var suggestionWaits = false
    var suggestionFailure: String? = nil
    var ownerMenuIndex: Int? = nil
    var dueMenuIndex: Int? = nil
    /// Opens the link field over the selected words with this address in it.
    var linkURL: String? = nil
    /// Opens More formatting under the bar of the selected words.
    var overflowOpen = false
    /// The task whose words are typed in its row by owner.
    var groupedEditIndex: Int? = nil
    var scrollsToEnd = false
    /// A block that is scrolled to the top when it stands below the fold, for a picture of its state.
    var revealsBlockIndex: Int? = nil
    /// Opens the due menu with Remove date marked, so the menu scrolls to it.
    var dueMenuMarksRemoval = false
    /// The blocks whose tick, chips and row controls draw as under the pointer or with the keyboard,
    /// which a picture cannot do by itself.
    var forcedControlIndices: Set<Int> = []
    var forcedControlState: TranscriberPictureState? = nil
    /// The drawn wide table scrolled sideways by this many unzoomed points, for a picture.
    var tableScrollIndex: Int? = nil
    var tableScrollOffset: CGFloat = 0
}

// MARK: - 2. TEXT VIEW

@MainActor
final class NotesEditorTextView: NSTextView {
    var onLayout: (() -> Void)?
    /// Where pasted text comes from and block links go. Tests use a board of their own, so a run
    /// never touches what someone copied.
    var clipboard = NSPasteboard.general

    var onUndo: (() -> Void)?
    var onRedo: (() -> Void)?
    var canUndo: () -> Bool = { false }
    var canRedo: () -> Bool = { false }
    /// Runs a mark whose keys were pressed, as the bar does.
    var onMark: ((NotesToolbarMark) -> Void)?

    // A text view that records no steps of its own reports no undo manager, and the Edit menu
    // asks the focused view for one. The view answers the menu itself with the editor's steps.
    @objc func undo(_ sender: Any?) { onUndo?() }
    @objc func redo(_ sender: Any?) { onRedo?() }

    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(undo(_:)): return canUndo()
        case #selector(redo(_:)): return canRedo()
        default: return super.validateUserInterfaceItem(item)
        }
    }

    override func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(undo(_:)), #selector(redo(_:)): return validateUserInterfaceItem(menuItem)
        default: return super.validateMenuItem(menuItem)
        }
    }

    /// Whether the selection holds source that is only drawn. Its text attributes keep it out of
    /// sight, so a rich copy would carry invisible words, and the copy is plain Markdown then.
    var copiesPlainText: () -> Bool = { false }

    override var writablePasteboardTypes: [NSPasteboard.PasteboardType] {
        copiesPlainText() ? [.string] : super.writablePasteboardTypes
    }

    /// What a copy of a selection holds where the stored text differs from the one on screen. Only a
    /// template layout sets it.
    var copiedSource: ((NSRange) -> String?)?
    /// What a cut of a selection removes where the stored text differs from the one on screen. Only
    /// a template layout sets it. It answers true when it removed the stored range itself, and the
    /// rendered deletion must not run on top of it.
    var cutSource: ((NSRange) -> Bool)?
    /// Scrolls the page around a template layout after the caret. Only a template layout sets it.
    var followsInPage: ((NSRange) -> Void)?

    override func copy(_ sender: Any?) {
        guard let source = copiedSource?(selectedRange()) else { return super.copy(sender) }
        clipboard.clearContents()
        clipboard.setString(source, forType: .string)
    }

    override func cut(_ sender: Any?) {
        guard copiedSource != nil else { return super.cut(sender) }
        guard isEditable, selectedRange().length > 0 else { return }
        let range = selectedRange()
        copy(sender)
        if cutSource?(range) == true { return }
        delete(sender)
    }

    override func scrollRangeToVisible(_ range: NSRange) {
        super.scrollRangeToVisible(range)
        if window?.firstResponder === self { followsInPage?(range) }
    }

    /// Takes a sideways wheel delta over a drawn block, in the visible space the block frames are
    /// measured in, and says whether the point stood over a drawn table.
    var onSidewaysScroll: ((NSPoint, CGFloat) -> Bool)?

    /// The place of a wheel event in the visible space the block frames are measured in: the
    /// view's own point, shifted up by the part of the page scrolled past the top edge.
    func visiblePoint(for locationInWindow: NSPoint) -> NSPoint {
        let location = convert(locationInWindow, from: nil)
        return NSPoint(x: location.x, y: location.y - scrolledPast)
    }

    /// How far the text is scrolled inside its own scroll view. The visible rectangle would also
    /// count what a page around the editor hides, which moves no line in it. The top inset of the
    /// scroll view takes this below zero at rest, while the room above the first line stands
    /// inside the scroll view, so frames keep the place the text has on screen.
    var scrolledPast: CGFloat {
        enclosingScrollView?.contentView.bounds.minY ?? 0
    }

    /// A wide drawn table takes the sideways part of the wheel over its rows. The event still
    /// goes to super, so the vertical part scrolls the page as it does over every other block,
    /// and the text, the caret and the selection never move.
    override func scrollWheel(with event: NSEvent) {
        if event.scrollingDeltaX != 0 {
            let deltaX = NotesEditorTableScrollLogic.points(deltaX: event.scrollingDeltaX,
                                                            hasPreciseScrollingDeltas: event.hasPreciseScrollingDeltas,
                                                            lineHeight: rem(NotesEditorMetrics.bodyLineHeight))
            _ = onSidewaysScroll?(visiblePoint(for: event.locationInWindow), deltaX)
        }
        super.scrollWheel(with: event)
    }

    override func layout() {
        super.layout()
        onLayout?()
    }

    /// Hears when the notes take or give up the keyboard, for the handle beside the caret.
    var onKeyboardChange: ((Bool) -> Void)?

    override func becomeFirstResponder() -> Bool {
        let takes = super.becomeFirstResponder()
        if takes { onKeyboardChange?(true) }
        return takes
    }

    override func resignFirstResponder() -> Bool {
        let gives = super.resignFirstResponder()
        if gives { onKeyboardChange?(false) }
        return gives
    }

    /// Runs a key the block menu shows on the block with the caret, and says whether it did.
    var onBlockKey: ((NotesBlockKey) -> Bool)?

    /// The keys the bar names for its marks work on selected text, as the bar does, and the keys of
    /// the block menu work on the block with the caret.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard window?.firstResponder === self else { return super.performKeyEquivalent(with: event) }
        if selectedRange().length > 0, let onMark, let mark = NotesToolbarMark(keysOf: event) {
            onMark(mark)
            return true
        }
        if let key = NotesBlockKey(keysOf: event), onBlockKey?(key) == true { return true }
        return super.performKeyEquivalent(with: event)
    }

    /// Text dragged in or sent by a service comes as plain text too, for the same reason as a paste.
    override var readablePasteboardTypes: [NSPasteboard.PasteboardType] { [.string] }

    override func insertText(_ string: Any, replacementRange: NSRange) {
        if let styled = string as? NSAttributedString {
            super.insertText(styled.string, replacementRange: replacementRange)
        } else {
            super.insertText(string, replacementRange: replacementRange)
        }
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
        guard isEditable, let text = clipboard.string(forType: .string), !text.isEmpty else { return }
        insertText(NotesBlockPage.normalizedLineEndings(text), replacementRange: selectedRange())
    }
}

// MARK: - 3. SINGLE TEXTKIT 2 CONTROLLER

/// The baseline of a block's first text line and the middle of its capitals, in the editor's view.
struct NotesBlockFirstLine: Equatable {
    let baseline: CGFloat
    let middle: CGFloat
}

@MainActor
final class NotesBlockEditorController: NSObject, NSTextViewDelegate {
    let contentStorage: NSTextContentStorage
    let textLayoutManager: NSTextLayoutManager
    let textContainer: NSTextContainer
    let textView: NotesEditorTextView
    let scrollView: NSScrollView
    /// The unzoomed room above the first line. It stands as the top inset of the scroll view, so
    /// scrolled text passes under the page bar instead of being sliced at the edge of the pane.
    let topGap: CGFloat
    /// The notes, the text they show and the place of each block in it. Every edit and command goes
    /// through this value, and this class only draws it and keeps its former states for undo.
    private(set) var page: NotesBlockPage
    var document: NotesBlockDocument { page.document }
    private var presentation: NotesBlockPresentation { page.presentation }
    /// Keeps the counts of one editor apart from those of others in the same process.
    var counterScope: String { "notes editor \(ObjectIdentifier(self).hashValue)" }
    /// The block lookup is rebuilt with the page, so overlay geometry never searches the document
    /// once for every row.
    private var blocksByID: [UUID: NotesBlock] = [:]

    var onMarkdownChange: ((String) -> Void)?
    var onSelectionChange: ((NSRange) -> Void)?
    /// Hands over the frames and width already measured, because a page that settles before its
    /// owner starts listening measures the same geometry again and would never report it.
    var onGeometryChange: ((NotesEditorGeometry) -> Void)? {
        didSet { if let lastPublishedGeometry { onGeometryChange?(lastPublishedGeometry) } }
    }
    var onUndoAvailabilityChange: (() -> Void)?
    var onSlashRequested: ((UUID) -> Void)?
    /// Takes a key command such as Return before the text does, and says whether it did.
    var onKeyCommand: ((Selector) -> Bool)?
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
    private(set) var blockFrames: [UUID: CGRect] = [:]
    private var lastPublishedGeometry: NotesEditorGeometry?
    /// Where the first text line of each block sits. The block frame also holds the line and
    /// paragraph spacing, unevenly, so a marker placed by the frame drifts off its text.
    private(set) var blockFirstLines: [UUID: NotesBlockFirstLine] = [:]
    /// For a block whose words take exactly two lines, the height halfway between the middles of
    /// their capitals.
    private var blockPairMiddles: [UUID: CGFloat] = [:]
    /// The lines of text of each block, without the room around them. Rules, chips and cards stand
    /// on these, because the frame of the last block leaves out the room below it.
    private(set) var blockTextBoxes: [UUID: CGRect] = [:]
    /// How the drawn page is laid out: the room around each block and the place of the task chips.
    private var rooms: [UUID: NotesEditorLayout.Room] = [:]
    private(set) var chipPlacement = NotesEditorLayout.ChipPlacement.trailing
    /// Whether any task of the note has a time, so the chips of all of them keep a column for it.
    private(set) var tasksHaveTime = false
    private(set) var taskHeadingID: UUID?
    /// Whether the switch, count and meter of that heading stand on a line under it.
    private(set) var taskHeadingAccessoryBelow = false
    /// The block with the row that adds an action item under it.
    private(set) var addRowBlockID: UUID?
    private var styledScale = TranscriberTheme.zoom.factor
    /// Blocks shown as drawn Markdown over their source, and the height each one takes.
    private(set) var drawnBlockIDs: Set<UUID> = []
    private var drawnHeights: [UUID: CGFloat] = [:]
    /// The source block the caret stands in, which shows its source while it does.
    private var enteredBlockID: UUID?
    /// Whether anyone put the caret on this page yet. A page that just opened has it at the start,
    /// which says nothing, and its first block stays drawn.
    private(set) var caretIsPlaced = false
    private var restyleIsScheduled = false
    /// True for the editor of a template layout, which has placeholder chips and none of the meeting tools.
    var isLayoutDocument = false
    /// True while the page around the notes scrolls as a whole. The editor is then as high as its
    /// text, scrolls nothing of its own and has the page follow the caret.
    var scrollsWithPage = false {
        didSet { if scrollsWithPage != oldValue { followScrollsWithPage() } }
    }
    /// Draws the chips of a template layout over the text.
    var chipView: NSView?
    /// Room kept free under one block for the suggestion card.
    private(set) var cardRoom: CardRoom?
    /// A block that comes into view with its card, once the card was measured.
    private var blockToReveal: UUID?

    struct CardRoom: Equatable {
        let blockID: UUID
        let height: CGFloat
    }

    /// The history of these notes alone. The window's own history also holds the moves of meetings
    /// and folders, and Undo in the notes would take one of those back without a word.
    let notesUndoManager: UndoManager = {
        let manager = UndoManager()
        manager.groupsByEvent = false
        return manager
    }()
    private var internalChange = false
    private var pendingPublication = false

    /// What the text view is about to do to its text, read before it does it. A drag inside the
    /// page and a selection of columns change several places in one go. Each change is written in
    /// places of the text the changes before it left.
    private struct PendingEdit {
        let selection: NSRange
        var changes: [NotesTextChange]
        let isComposition: Bool
    }

    private var pendingEdit: PendingEdit?

    private var typingRun: NotesTypingRun?

    init(document: NotesBlockDocument, width: CGFloat = 720,
         presentation: NotesBlockPresentation = .source, hidesChapterLines: Bool = true,
         topGap: CGFloat = NotesEditorMetrics.documentTopGap,
         onMarkdownChange: ((String) -> Void)? = nil) {
        _ = NSApplication.shared
        page = NotesBlockPage(document: document, presentation: presentation, hidesChapterLines: hidesChapterLines)
        self.topGap = topGap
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
        scrollView = NotesEditorScrollView(frame: NSRect(x: 0, y: 0, width: width, height: 400))

        super.init()

        textView.delegate = self
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = true
        textView.importsGraphics = false
        textView.usesFontPanel = false
        textView.usesRuler = false
        // The text view replays character ranges on undo, and those stop matching once the page
        // redraws. The controller records whole documents instead, so typing, pastes and block
        // edits share one undo stack that always restores what was on screen.
        textView.allowsUndo = false
        textView.drawsBackground = false
        textView.backgroundColor = NSColor(TranscriberTheme.backgroundBase)
        textView.textColor = NSColor(TranscriberTheme.textPrimary)
        textView.insertionPointColor = NSColor(TranscriberTheme.textPrimary)
        textView.selectedTextAttributes = [
            .backgroundColor: NSColor(TranscriberTheme.textSelection),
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
        textView.onUndo = { [weak self] in self?.undo() }
        textView.onRedo = { [weak self] in self?.redo() }
        textView.canUndo = { [weak self] in self?.canUndo ?? false }
        textView.canRedo = { [weak self] in self?.canRedo ?? false }
        textView.copiesPlainText = { [weak self] in
            guard let self else { return false }
            let selection = textView.selectedRange()
            return drawnBlockIDs.contains { id in
                self.page.blockRanges[id].map { NSIntersectionRange($0, selection).length > 0 } ?? false
            }
        }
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
        scrollView.automaticallyAdjustsContentInsets = false

        lastPublishedMarkdown = document.serialized()
        drawPage(selection: NSRange(location: 0, length: 0))
    }

    func setWidth(_ width: CGFloat) {
        // Exact, because the overlay is drawn at the width of the last measure.
        guard textContainer.size.width != width || abs(textView.frame.width - width) > 0.5
            || styledScale != scale else { return }
        let needsRestyle = widthDependentStyleChanged(for: width)
        textContainer.size = NSSize(width: width, height: 1_000_000)
        textView.frame.size.width = width
        textView.minSize = NSSize(width: width, height: 0)
        textView.maxSize = NSSize(width: width, height: CGFloat.greatestFiniteMagnitude)
        if textView.hasMarkedText() {
            // Composition owns the marked range until it commits. The commit draws at this width.
            // The ticks and chips follow the new width now.
            isRestyleDeferred = true
            fitRoomBelowLastBlock()
            measureBlockFrames()
            return
        }
        if needsRestyle {
            PerformanceCounters.count(.notesEditorRestyles, scope: counterScope)
            applyStylesPreservingSelection()
        } else {
            // The attributed text keeps its styles when only the container changes. TextKit still
            // lays out the new width, and the overlay receives the width with the resulting frames.
            fitRoomBelowLastBlock()
            measureBlockFrames()
        }
    }

    /// Whether the new width changes a value embedded in the attributed string. Drawn blocks are
    /// compared by identity here. Their own view reports a new height when its width changes it.
    private func widthDependentStyleChanged(for width: CGFloat) -> Bool {
        let newScale = scale
        if newScale != styledScale { return true }
        guard presentation == .rendered else { return false }
        let oldMetrics = TranscriberMetrics(factor: styledScale)
        let newMetrics = TranscriberMetrics(factor: newScale)
        let oldProseTail = NotesEditorLayout.proseTailIndent(
            columnWidth: textContainer.size.width, metrics: oldMetrics)
        let newProseTail = NotesEditorLayout.proseTailIndent(columnWidth: width, metrics: newMetrics)
        if oldProseTail != newProseTail { return true }
        let blocks = page.visibleBlocks
        let times = blocks.filter { $0.kind == .task }.map { $0.task?.timestamp?.display }
        let newChipPlacement = NotesEditorLayout.chipPlacement(
            columnWidth: width, times: times, metrics: newMetrics)
        if newChipPlacement != chipPlacement { return true }
        let newAccessoryBelow = taskHeadingID != nil && NotesEditorLayout.taskHeadingAccessoryStandsBelow(
            columnWidth: width, progress: document.taskProgress().label, metrics: newMetrics)
        if newAccessoryBelow != taskHeadingAccessoryBelow { return true }
        return plannedDrawnBlockIDs(in: blocks) != drawnBlockIDs
    }

    // MARK: Display and styling

    private var scale: CGFloat { TranscriberTheme.zoom.factor }
    private func textSize(_ points: CGFloat) -> CGFloat { TranscriberTheme.textSize(points, factor: scale) }
    private var baseColor: NSColor { NSColor(TranscriberTheme.textPrimary) }
    private var readingColor: NSColor { NSColor(TranscriberTheme.textReading) }
    private var rowColor: NSColor { NSColor(TranscriberTheme.textRow) }
    private var secondaryColor: NSColor { NSColor(TranscriberTheme.textSecondary) }
    private var tertiaryColor: NSColor { NSColor(TranscriberTheme.textTertiary) }
    private var accentColor: NSColor { NSColor(TranscriberTheme.accentText) }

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
            // Rows take the whole column. Running text ends earlier, where a line is still easy to read.
            let proseTail = NotesEditorLayout.proseTailIndent(columnWidth: textContainer.size.width)
            let room = rooms[block.id] ?? NotesEditorLayout.Room()
            style.paragraphSpacingBefore = room.before
            style.paragraphSpacing = room.after
            switch block.kind {
            case .numberedList:
                style.headIndent = rem(NotesEditorMetrics.decisionIndexWidth + NotesEditorMetrics.decisionTimeGap)
                style.tailIndent = block.chipTime.map { -(NotesEditorLayout.timeChipWidth($0.display) + TranscriberTheme.spacing12) } ?? 0
            case .task:
                style.headIndent = rem(NotesEditorMetrics.taskTextInset)
                if chipPlacement == .trailing {
                    style.tailIndent = -(NotesEditorLayout.taskChipsWidth(time: block.task?.timestamp?.display, reservesTime: tasksHaveTime)
                        + TranscriberTheme.spacing12)
                }
            case .bulletedList, .toggle:
                style.headIndent = rem(NotesEditorMetrics.taskTextInset)
                style.tailIndent = proseTail
            case .quote, .callout:
                style.headIndent = TranscriberTheme.spacing12
                style.tailIndent = proseTail
            case .heading:
                if block.id == taskHeadingID, !taskHeadingAccessoryBelow {
                    style.tailIndent = -(NotesEditorLayout.taskHeadingAccessoryWidth(
                        progress: document.taskProgress().label) + TranscriberTheme.spacing4)
                }
            case .paragraph, .codeBlock:
                style.tailIndent = proseTail
            case .divider, .opaque:
                break
            }
            style.firstLineHeadIndent = style.headIndent
            if NotesEditorLayout.isRow(block.kind) {
                style.minimumLineHeight = NotesEditorLayout.lineHeight(of: AppFonts.font(size: textSize(fontPointSize(for: block))))
            }
        }
        return style
    }

    private func baseAttributes() -> [NSAttributedString.Key: Any] {
        [
            .font: AppFonts.font(size: textSize(NotesEditorMetrics.bodySize)),
            .foregroundColor: baseColor,
            .paragraphStyle: NSMutableParagraphStyle(),
        ]
    }

    private func blockAttributes(for block: NotesBlock) -> [NSAttributedString.Key: Any] {
        let style = paragraphStyle(for: block)
        let size = textSize(fontPointSize(for: block))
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
            }
        case .codeBlock:
            font = NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
            ink = secondaryColor
        case .divider:
            ink = tertiaryColor
        case .task:
            if (block.task?.isChecked ?? false) {
                ink = secondaryColor
            } else if presentation == .rendered {
                ink = rowColor
            }
        case .numberedList:
            if presentation == .rendered { ink = rowColor }
        case .paragraph, .bulletedList, .toggle:
            if presentation == .rendered { ink = readingColor }
        case .opaque:
            ink = secondaryColor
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
            // The raw marker stays in the text so copies keep it, drawn invisible under the rule.
            attributes[.foregroundColor] = tertiaryColor.withAlphaComponent(0)
        }
        if block.kind == .task, block.task?.isChecked == true, presentation == .rendered {
            // Only drawn. The model reads its marks from its own runs, never from this attribute.
            attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
            attributes[.strikethroughColor] = secondaryColor
        }
        return attributes
    }

    private func typingAttributes(for block: NotesBlock) -> [NSAttributedString.Key: Any] {
        // Typed characters inherit the owning block identity so one text view can map every
        // insertion back to its block and serialize only that slice.
        blockAttributes(for: block)
    }

    private func attributedPage() -> NSAttributedString {
        let blocks = page.visibleBlocks
        if presentation == .rendered {
            planLayout(of: blocks)
        } else {
            styledScale = scale
        }
        let result = NSMutableAttributedString(string: page.shownText)
        let whole = NSRange(location: 0, length: result.length)
        result.addAttribute(.foregroundColor, value: baseColor, range: whole)
        result.addAttribute(.font, value: AppFonts.font(size: textSize(NotesEditorMetrics.bodySize)), range: whole)
        for (index, block) in blocks.enumerated() {
            guard let range = page.blockRanges[block.id] else { continue }
            guard range.length > 0 else {
                if presentation == .rendered, index < blocks.count - 1 {
                    // An empty block has only its line break to carry its room.
                    let attributes = blockAttributes(for: block)
                    result.addAttributes([.font: attributes[.font] as Any, .paragraphStyle: attributes[.paragraphStyle] as Any],
                                         range: NSRange(location: range.location, length: 1))
                }
                continue
            }
            result.addAttributes(blockAttributes(for: block), range: range)
            applyInlineSpans(on: result, block: block, blockRange: range)
            applyRenderedDecorations(on: result, block: block, blockRange: range, blockIndex: index)
            applySearchHighlights(on: result, block: block, blockRange: range)
            applyRoom(on: result, block: block, blockRange: range)
            if isLayoutDocument, !drawnBlockIDs.contains(block.id) { TemplateLayoutText.style(result, block: range) }
        }
        return result
    }

    /// Works out everything the paragraph styles below read, from the blocks about to be drawn.
    private func planLayout(of blocks: [NotesBlock]) {
        rooms = [:]
        var previous: NotesBlockKind?
        for block in blocks {
            let font = AppFonts.font(size: textSize(fontPointSize(for: block)))
            rooms[block.id] = NotesEditorLayout.plannedRoom(for: block, after: previous, font: font)
            previous = block.kind
        }
        tasksHaveTime = blocks.contains { $0.kind == .task && $0.task?.timestamp != nil }
        chipPlacement = NotesEditorLayout.chipPlacement(
            columnWidth: textContainer.size.width,
            times: blocks.filter { $0.kind == .task }.map { $0.task?.timestamp?.display })
        if chipPlacement == .below {
            for block in blocks where block.kind == .task { rooms[block.id]?.after += NotesEditorLayout.chipLineHeight() }
        }
        taskHeadingID = isLayoutDocument ? nil : NotesEditorLayout.taskHeadingID(in: blocks)
        addRowBlockID = isLayoutDocument ? nil : NotesEditorLayout.addRowBlockID(in: blocks)
        taskHeadingAccessoryBelow = taskHeadingID != nil && NotesEditorLayout.taskHeadingAccessoryStandsBelow(
            columnWidth: textContainer.size.width, progress: document.taskProgress().label)
        if taskHeadingAccessoryBelow, let taskHeadingID { rooms[taskHeadingID]?.after += NotesEditorLayout.chipLineHeight() }
        if let addRowBlockID { rooms[addRowBlockID]?.after += addRowHeight }
        drawnBlockIDs = plannedDrawnBlockIDs(in: blocks)
        styledScale = scale
    }

    private func plannedDrawnBlockIDs(in blocks: [NotesBlock]) -> Set<UUID> {
        Set(blocks.filter { block in
            NotesEditorLayout.isDrawn(block) && block.id != enteredBlockID
                && (searchTerms.isEmpty || TranscriberSearchHighlightLogic.ranges(in: page.displayText(for: block), terms: searchTerms).isEmpty)
        }.map(\.id))
    }

    private func rebuildBlockIndex() {
        blocksByID = Dictionary(document.blocks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func block(for id: UUID) -> NotesBlock? { blocksByID[id] }

    /// Gives the room of a block to its first and last line alone, so a block of several lines
    /// stays one piece, and adds the room of the suggestion card under its last line.
    private func applyRoom(on attributed: NSMutableAttributedString, block: NotesBlock, blockRange: NSRange) {
        guard presentation == .rendered else { return }
        let card = cardRoom.map { $0.blockID == block.id ? $0.height : 0 } ?? 0
        let text = attributed.mutableString
        let isDrawn = drawnBlockIDs.contains(block.id)
        let isSeveral = text.range(of: "\n", options: [], range: blockRange).location != NSNotFound
        guard card > 0 || isDrawn || isSeveral else { return }
        let room = rooms[block.id] ?? NotesEditorLayout.Room()
        let lineCount = isSeveral ? text.substring(with: blockRange).components(separatedBy: "\n").count : 1
        var location = blockRange.location
        for line in 0..<lineCount {
            let rest = NSRange(location: location, length: NSMaxRange(blockRange) - location)
            let found = text.range(of: "\n", options: [], range: rest)
            let end = found.location == NSNotFound ? NSMaxRange(blockRange) : NSMaxRange(found)
            let style = paragraphStyle(for: block)
            if line > 0 { style.paragraphSpacingBefore = 0 }
            style.paragraphSpacing = line == lineCount - 1 ? room.after + card : 0
            if isDrawn {
                // The source keeps its place in the text and takes exactly the height of what is
                // drawn over it: one line each, too small to read, also inside a selection.
                let height = drawnHeights[block.id] ?? NotesEditorLayout.drawnHeightEstimate(lineCount: lineCount)
                style.lineSpacing = 0
                style.lineBreakMode = .byClipping
                style.minimumLineHeight = max(height / CGFloat(lineCount), 0.5)
                style.maximumLineHeight = style.minimumLineHeight
                if line == 0 { style.paragraphSpacingBefore += rem(NotesEditorMetrics.bodyLineSpacing) }
            }
            if end > location {
                attributed.addAttribute(.paragraphStyle, value: style, range: NSRange(location: location, length: end - location))
            }
            location = end
        }
        if isDrawn {
            attributed.addAttributes([.font: NSFont.systemFont(ofSize: 0.1), .foregroundColor: NSColor(Color.clear)], range: blockRange)
            attributed.removeAttribute(.link, range: blockRange)
        }
    }

    /// The text system leaves out the room below the last line of the page, and a card or a line of
    /// chips can stand there. The page then scrolls that much further, but only as far as the
    /// pane being shorter than the text needs, so a short note in a tall pane keeps its first
    /// line in place. The room above the first line stands as an inset of the scroll view.
    func fitRoomBelowLastBlock() {
        let top = rem(topGap)
        if scrollView.contentInsets.top != top {
            let clip = scrollView.contentView
            let place = clip.bounds.minY
            let wasAtRest = place <= 0.5 - scrollView.contentInsets.top
            scrollView.contentInsets.top = top
            if wasAtRest {
                scrollToRest()
            } else if clip.bounds.minY != place {
                // A changed inset moves the page by itself. A note that is being read stays put.
                clip.scroll(to: NSPoint(x: 0, y: place))
                scrollView.reflectScrolledClipView(clip)
            }
        }
        guard presentation == .rendered else { return }
        // A layout and an editor on a page that scrolls are as high as their text, so they keep no
        // room to scroll into.
        let room = isLayoutDocument || scrollsWithPage ? 0 : roomBelowLastBlock
        let baseBelow = max(0, min(room, documentHeight + room - scrollView.bounds.height))
        let below = baseBelow + endRestExtraRoom(baseBelow: baseBelow)
        if scrollView.contentInsets.bottom != below { scrollView.contentInsets.bottom = below }
    }

    /// The room that lets a list row cut at the top edge at the end of the note leave whole.
    /// Block heights vary, so the room comes from the measured frames of the row that stands
    /// cut at the maximum offset, and it is never more than that row. It is taken only while
    /// the pane already rests at that maximum, so a note being read or typed in elsewhere
    /// keeps its place and its room. A note shorter than the pane has no maximum past the
    /// rest offset and never takes this room.
    private func endRestExtraRoom(baseBelow: CGFloat) -> CGFloat {
        guard !isLayoutDocument, !scrollsWithPage, presentation == .rendered else { return 0 }
        let paneHeight = scrollView.bounds.height
        // The text view is never lower than its pane, so its own height cannot tell a short note.
        guard paneHeight > 0, rem(topGap) + documentHeight + baseBelow > paneHeight + 0.5 else { return 0 }
        // The maximum the clip view can take, from the document view frame it constrains
        // against, which is not the text height when a trailing line stays empty.
        let maxWithoutExtra = textView.frame.maxY + baseBelow - paneHeight
        guard maxWithoutExtra > -rem(topGap) + 0.5 else { return 0 }
        let current = scrollView.contentView.bounds.minY
        let effectiveMax = textView.frame.maxY + scrollView.contentInsets.bottom - paneHeight
        guard abs(current - maxWithoutExtra) <= 0.5 || abs(current - effectiveMax) <= 0.5 else { return 0 }
        // The frames stand in the space of the offset they were measured at. Measure again so
        // the row at the top edge is read where the pane stands now.
        measureBlockFrames()
        let shift = current - maxWithoutExtra
        for block in page.visibleBlocks where NotesEditorLayout.isRow(block.kind) {
            guard let top = (rowFrame(block.id)?.minY ?? blockFrames[block.id]?.minY).map({ $0 + shift }),
                  let bottom = blockBottom(block.id).map({ $0 + shift }) else { continue }
            if top < -0.5, bottom > 0.5 { return min(bottom, bottom - top) }
            if top >= -0.5 { break }
        }
        return 0
    }

    /// The start of the note, with the room above its first line in view. That room is an inset, so
    /// the start stands above zero.
    func scrollToRest() {
        let clip = scrollView.contentView
        let rest = -scrollView.contentInsets.top
        guard clip.bounds.minY != rest else { return }
        clip.scroll(to: NSPoint(x: 0, y: rest))
        scrollView.reflectScrolledClipView(clip)
    }

    /// Keeps `height` free under a block, or gives the room back.
    func setCardRoom(_ room: CardRoom?) {
        guard room != cardRoom else { return }
        cardRoom = room
        applyStylesPreservingSelection()
        // Under the last block no text moves, but the row that stands below the card does.
        publishGeometry(frames: blockFrames, force: true)
        guard let room, room.blockID == blockToReveal else { return }
        blockToReveal = nil
        // The height arrives during a layout pass, and the page cannot be laid out again inside it.
        DispatchQueue.main.async { [weak self] in self?.scrollToTop(of: room.blockID) }
    }

    /// Brings a block and the card that opens below it into view. The page is only long enough for
    /// the card once its height is known, so it scrolls again then.
    func revealWithCard(_ blockID: UUID) {
        blockToReveal = blockID
        scrollToTop(of: blockID)
    }

    private func followScrollsWithPage() {
        guard !isLayoutDocument else { return }
        scrollView.hasVerticalScroller = !scrollsWithPage
        // The editor takes its height a layout pass after a key, so the page follows a turn later.
        textView.followsInPage = scrollsWithPage ? { [weak self] range in
            DispatchQueue.main.async { self?.revealInPage(range) }
        } : nil
        fitRoomBelowLastBlock()
        (scrollView as? NotesEditorScrollView)?.holdsWholeText = scrollsWithPage
        if scrollsWithPage {
            scrollToRest()
        } else {
            // The text keeps the height it had as a whole page until it is asked to fit again.
            textView.sizeToFit()
            // The caret stays in sight where the editor scrolls for itself again.
            DispatchQueue.main.async { [weak self] in
                guard let self, textView.window?.firstResponder === textView, !textView.hasMarkedText() else { return }
                textView.scrollRangeToVisible(textView.selectedRange())
            }
        }
        measureBlockFrames()
    }

    /// The room a card, a line of chips or the foot takes below the last line.
    private var roomBelowLastBlock: CGFloat {
        let last = page.visibleBlocks.last
        let card = cardRoom.map { $0.blockID == last?.id ? $0.height : 0 } ?? 0
        return (last.flatMap { rooms[$0.id]?.after } ?? 0) + card + rem(NotesEditorMetrics.documentBottomGap)
    }

    /// The height of the whole note with its foot, for a page that scrolls around the editor.
    var wholePageHeight: CGFloat { documentHeight + roomBelowLastBlock }

    /// Scrolls to the foot of the page, where the last row stands free above the edge.
    func scrollToEnd() {
        if scrollsWithPage, let around = MeetingPageScroll.page(around: scrollView) {
            MeetingPageScroll.scrollToEnd(around)
            return
        }
        textView.layoutSubtreeIfNeeded()
        scrollView.tile()
        measureBlockFrames()
        scrollToMaximumOffset()
        // Standing at the maximum is the one place the room below may grow, by the cut row at
        // the top edge alone. Scrolling to the new maximum then lands the end on a whole row.
        fitRoomBelowLastBlock()
        scrollToMaximumOffset()
        measureBlockFrames()
    }

    /// Scrolls as far as the content insets allow, clamped by the clip view itself. A note that fits
    /// its pane has no end to go to. Its text view still fills the pane, so the clip view would let
    /// the room above the first line scroll away.
    private func scrollToMaximumOffset() {
        guard rem(topGap) + documentHeight + scrollView.contentInsets.bottom > scrollView.bounds.height + 0.5 else {
            scrollToRest()
            return
        }
        let clip = scrollView.contentView
        let past = NSPoint(x: clip.bounds.minX, y: textView.frame.maxY + scrollView.contentInsets.bottom)
        clip.scroll(to: clip.constrainBoundsRect(NSRect(origin: past, size: clip.bounds.size)).origin)
        scrollView.reflectScrolledClipView(clip)
    }

    /// Scrolls a block to the top of the view, or as near to it as the page reaches.
    private func scrollToTop(of blockID: UUID) {
        // The text view takes the height of its text in a layout pass, and the scroll ends there.
        textView.layoutSubtreeIfNeeded()
        // The room a card takes below the last line is scrollable once the scroll view has tiled it.
        scrollView.tile()
        measureBlockFrames()
        guard let row = rowFrame(blockID) else { return }
        if scrollsWithPage, let around = MeetingPageScroll.page(around: scrollView) {
            MeetingPageScroll.bring(row.offsetBy(dx: 0, dy: textView.scrolledPast), of: textView, centred: false, in: around)
            measureBlockFrames()
            return
        }
        let clip = scrollView.contentView
        let wanted = NSRect(origin: NSPoint(x: clip.bounds.minX, y: row.minY + textView.scrolledPast), size: clip.bounds.size)
        clip.scroll(to: clip.constrainBoundsRect(wanted).origin)
        scrollView.reflectScrolledClipView(clip)
        // The frames stand in the visible space, so they are measured again at the new scroll.
        measureBlockFrames()
    }

    /// Takes the measured height of a block's drawn Markdown.
    func setDrawnHeight(_ height: CGFloat, for blockID: UUID) {
        guard height > 0, abs((drawnHeights[blockID] ?? 0) - height) > 0.5 else { return }
        drawnHeights[blockID] = height
        if drawnBlockIDs.contains(blockID) { restyleSoon() }
    }

    /// Styles the page once after the running edit or layout pass, however many blocks ask for it.
    private func restyleSoon() {
        guard !restyleIsScheduled else { return }
        restyleIsScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            restyleIsScheduled = false
            applyStylesPreservingSelection()
        }
    }

    /// Shows the source of the block the caret went into and draws the one it left. The text is
    /// styled after the running edit is done, so the edit is read in the text it was made in.
    private func followCaret() {
        guard presentation == .rendered else { return }
        let entered = sourceBlockID(at: textView.selectedRange().location)
        guard entered != enteredBlockID else { return }
        restyleSoon()
        guard entered != nil else { return }
        // Drawn and written form differ in height, so the caret is brought back into view after it.
        DispatchQueue.main.async { [weak self] in
            guard let self, !textView.hasMarkedText() else { return }
            textView.scrollRangeToVisible(textView.selectedRange())
        }
    }

    /// The block at a place in the text, when it is one that shows drawn without the caret.
    private func sourceBlockID(at location: Int) -> UUID? {
        page.block(at: location).flatMap { NotesEditorLayout.isDrawn($0) ? $0.id : nil }
    }

    private func applyInlineSpans(on attributed: NSMutableAttributedString, block: NotesBlock, blockRange: NSRange) {
        guard let inline = block.inline else { return }
        if !inline.anchors.isEmpty {
            let anchorText = inline.anchors.map { "<a id=\"\($0.id)\"></a>" }.joined()
            attributed.addAttribute(.notesBlockAccessibility, value: "\(block.accessibilityLabel) \(anchorText)", range: blockRange)
        }
        let baseSize = textSize(fontPointSize(for: block))
        let isRendered = presentation == .rendered
        for span in (isRendered ? block.drawnInline.derivedSpans : inline.spans) {
            let location = blockRange.location + span.contentRange.location
            let upper = location + span.contentRange.length
            guard span.contentRange.length > 0, location >= blockRange.location, upper <= NSMaxRange(blockRange) else { continue }
            let range = NSRange(location: location, length: span.contentRange.length)
            attributed.addAttribute(.notesInlineStyles, value: NSNumber(value: span.styles.rawValue), range: range)
            var weight: NSFont.Weight = span.styles.contains(.bold) ? .bold : .regular
            if isRendered, span.styles.contains(.bold) { weight = .semibold }
            var font = AppFonts.font(size: baseSize, weight: weight, italic: span.styles.contains(.italic))
            if span.styles.contains(.inlineCode) {
                let smallest = textSize(NotesEditorMetrics.inlineCodeSmallestSize)
                font = NSFont.monospacedSystemFont(ofSize: max(smallest, baseSize - rem(1)), weight: .regular)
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
    }

    private func applySearchHighlights(on attributed: NSMutableAttributedString, block: NotesBlock, blockRange: NSRange) {
        guard !searchTerms.isEmpty else { return }
        let text = page.displayText(for: block)
        let ranges = TranscriberSearchHighlightLogic.ranges(in: text, terms: searchTerms)
        let baseSize = textSize(fontPointSize(for: block))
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

    /// Draws the page into the text view and puts the selection where the page says it is.
    private func drawPage(selection: NSRange) {
        rebuildBlockIndex()
        let wasInternal = internalChange
        internalChange = true
        defer { internalChange = wasInternal }
        if caretIsPlaced {
            // A key can turn the block under the caret into Markdown that is shown drawn, and a
            // command can move the caret into one. Its words stay in sight in both cases.
            enteredBlockID = sourceBlockID(at: page.clamped(selection).location)
        }
        if let storage = textView.textStorage {
            storage.beginEditing()
            storage.setAttributedString(attributedPage())
            storage.endEditing()
        }
        textView.setSelectedRange(page.clamped(selection))
        updateTypingAttributes()
        fitRoomBelowLastBlock()
        measureBlockFrames()
        onUndoAvailabilityChange?()
    }

    /// Loads a document from outside the editor without registering an undo step or publishing a
    /// change. Used when a meeting or notes source switches.
    func load(_ newDocument: NotesBlockDocument, selection: NSRange? = nil) {
        // The recorded steps hold the notes that were here before. Undoing into them would save
        // them over the notes that just arrived.
        forgetUndoSteps()
        caretIsPlaced = false
        enteredBlockID = nil
        page = NotesBlockPage(document: newDocument, presentation: presentation, hidesChapterLines: page.hidesChapterLines)
        // An edit back to the notes that were here before is a change to the ones that are here now.
        lastPublishedMarkdown = document.serialized()
        drawPage(selection: selection ?? NSRange(location: 0, length: 0))
    }

    func loadMarkdown(_ markdown: String, selection: NSRange? = nil) {
        load(NotesBlockDocument.parse(markdown), selection: selection)
    }

    var markdown: String { document.serialized() }

    /// Shows or hides the chapter lines without a change to the notes or their undo steps.
    func setHidesChapterLines(_ hides: Bool) {
        guard hides != page.hidesChapterLines else { return }
        commitComposition()
        if !textView.string.isIdentical(to: page.shownText) { handleTextChange() }
        drawPage(selection: page.setHidesChapterLines(hides, keeping: textView.selectedRange()))
        typingRun = nil
        onSelectionChange?(textView.selectedRange())
    }

    /// Puts a mark on its own line below the notes, as one undo step, with the caret behind it.
    func addMark(_ prefix: String) {
        commitComposition()
        if let last = page.lastBlockKeepingLines {
            perform(.addLine(below: last, prefix))
        } else {
            let end = NSRange(location: textView.string.utf16.count, length: 0)
            textView.setSelectedRange(end)
            typingRun = nil
            textView.insertText(MeetingMark.insertion(prefix: prefix, textBeforeCursor: textView.string), replacementRange: end)
            typingRun = nil
        }
        textView.scrollRangeToVisible(textView.selectedRange())
        takeKeyboard()
    }

    // MARK: Text from the page around

    /// Puts text in place of a range as one undo step of its own, apart from the typing around it.
    func insertOwnStep(_ text: String, replacing range: NSRange) {
        commitComposition()
        typingRun = nil
        textView.insertText(text, replacementRange: range)
        typingRun = nil
    }

    /// Puts other text in place of the whole page as one undo step, and publishes it.
    func replaceSource(_ markdown: String) {
        commitComposition()
        let previous = page
        let selection = textView.selectedRange()
        page = NotesBlockPage(document: NotesBlockDocument.parse(markdown), presentation: presentation,
                              hidesChapterLines: page.hidesChapterLines)
        // The new text has other places, so the caret follows its line. Without that line it counts
        // as not placed, and the next placeholder goes on a line of its own.
        let kept = caretIsPlaced
            ? TemplateLayoutText.keptPlace(selection.location, from: previous.shownText, to: page.shownText) : nil
        caretIsPlaced = kept != nil
        enteredBlockID = nil
        drawPage(selection: NSRange(location: kept ?? 0, length: 0))
        typingRun = nil
        pendingEdit = nil
        registerUndoTransition(target: previous, targetSelection: selection, actionName: "Edit Layout")
        publishIfChanged()
        onSelectionChange?(textView.selectedRange())
    }

    /// Takes the text its owner saved, which may differ by the blank lines around it. The caret and
    /// the undo steps stay, and nothing is published.
    func adoptSource(_ markdown: String) {
        guard !markdown.isIdentical(to: document.serialized()) else { return }
        var selection = textView.selectedRange()
        let former = textView.string as NSString
        page = NotesBlockPage(document: NotesBlockDocument.parse(markdown), presentation: presentation,
                              hidesChapterLines: page.hidesChapterLines)
        lastPublishedMarkdown = markdown
        // Blank lines taken away above the text move the caret back with it.
        let start = former.range(of: page.shownText, options: .literal).location
        if start != NSNotFound { selection.location = max(selection.location - start, 0) }
        // A save ends the run of typing, so Undo after it never goes back past the saved text unasked.
        typingRun = nil
        pendingEdit = nil
        drawPage(selection: selection)
    }

    // MARK: Selection and typing

    /// The blocks the text view draws, in order.
    var visibleBlocks: [NotesBlock] { page.visibleBlocks }

    func blockID(at location: Int) -> UUID? {
        page.block(at: location)?.id
    }

    func displayRange(for blockID: UUID) -> NSRange? {
        page.blockRanges[blockID]
    }

    func currentBlockRange() -> (block: NotesBlock, range: NSRange, selection: NSRange)? {
        page.selectedPart(textView.selectedRange())
    }

    private func updateTypingAttributes() {
        let selection = textView.selectedRange()
        if let owner = page.block(at: selection.location) {
            textView.typingAttributes = typingAttributes(for: owner)
        } else {
            textView.typingAttributes = baseAttributes()
        }
    }

    func placeCaret(inBlockAt index: Int, atEnd: Bool = true) {
        let blocks = visibleBlocks
        guard blocks.indices.contains(index), let range = page.blockRanges[blocks[index].id] else { return }
        let location = atEnd ? NSMaxRange(range) : range.location
        textView.setSelectedRange(NSRange(location: location, length: 0))
        updateTypingAttributes()
    }

    func placeCaret(inBlock id: UUID, offset: Int? = nil) {
        guard let range = page.blockRanges[id] else { return }
        let location = range.location + min(max(0, offset ?? range.length), range.length)
        textView.setSelectedRange(NSRange(location: location, length: 0))
        updateTypingAttributes()
        onSelectionChange?(textView.selectedRange())
    }

    func selectText(inBlock id: UUID, range: NSRange) {
        guard let displayRange = page.blockRanges[id] else { return }
        let clampedLocation = min(max(0, range.location), displayRange.length)
        let clampedLength = min(max(0, range.length), displayRange.length - clampedLocation)
        let absolute = NSRange(location: displayRange.location + clampedLocation, length: clampedLength)
        textView.setSelectedRange(absolute)
        onSelectionChange?(absolute)
    }

    func displayRange(forBlockAt index: Int) -> NSRange? {
        let blocks = visibleBlocks
        guard blocks.indices.contains(index) else { return nil }
        return page.blockRanges[blocks[index].id]
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        guard !internalChange else { return }
        caretIsPlaced = true
        updateTypingAttributes()
        followCaret()
        chipView?.needsDisplay = true
        onSelectionChange?(textView.selectedRange())
    }

    func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        onKeyCommand?(commandSelector) ?? false
    }

    /// Gives the keyboard back to the notes, after a menu or a field had it.
    func takeKeyboard() {
        textView.window?.makeFirstResponder(textView)
    }

    /// Takes the keyboard with the caret behind the last character, to type on below notes.
    func takeKeyboardAtEnd() {
        textView.setSelectedRange(NSRange(location: textView.string.utf16.count, length: 0))
        textView.scrollRangeToVisible(textView.selectedRange())
        takeKeyboard()
    }

    /// Takes the keyboard with the caret or the selection at a place, to type on there.
    func takeKeyboard(at selection: NSRange) {
        textView.setSelectedRange(page.clamped(selection))
        updateTypingAttributes()
        textView.scrollRangeToVisible(textView.selectedRange())
        takeKeyboard()
        onSelectionChange?(textView.selectedRange())
    }

    /// Takes in everything the text view holds, a composition included, and tells the owner, for an editor
    /// that left the screen.
    func takeRemainingText() {
        commitComposition()
        if !textView.string.isIdentical(to: page.shownText) { handleTextChange() }
    }

    /// Whether the text view holds text the page has yet to take in, so places in the two differ.
    var holdsNewText: Bool { textView.hasMarkedText() || !textView.string.isIdentical(to: page.shownText) }

    // MARK: Text change, IME and publish

    func textView(_ textView: NSTextView, shouldChangeTextInRanges affectedRanges: [NSValue],
                  replacementStrings: [String]?) -> Bool {
        guard !internalChange, let replacementStrings else { return true }
        // A composition rewrites its marked text many times before it commits. The first change
        // holds the state an undo returns to.
        if textView.hasMarkedText(), let first = pendingEdit {
            pendingEdit = PendingEdit(selection: first.selection, changes: Array(first.changes.prefix(1)), isComposition: true)
            return true
        }
        // The ranges all count in the text as it is now, so the last one goes first.
        let changes = zip(affectedRanges.map(\.rangeValue), replacementStrings)
            .map { NotesTextChange(range: $0, insertedText: $1) }
            .sorted { $0.range.location > $1.range.location }
        pendingEdit = PendingEdit(selection: pendingEdit?.selection ?? textView.selectedRange(),
                                  changes: (pendingEdit?.changes ?? []) + changes, isComposition: false)
        return true
    }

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
        let previous = page
        let edit = pendingEdit
        pendingEdit = nil
        let (wasRedrawn, slashBlockID) = takeEdit(edit)
        isRestyleDeferred = false
        if previous.document.blocks != document.blocks { recordUndo(of: edit, from: previous, wasRedrawn: wasRedrawn) }
        if let slashBlockID { onSlashRequested?(slashBlockID) }
        publishIfChanged()
        onUndoAvailabilityChange?()
    }

    /// Hands the text on screen to the page, and draws the page again when the edit changed more
    /// than that text or a composition put off its styling. Returns whether the page changed more,
    /// and the line that asks for the slash menu.
    private func takeEdit(_ edit: PendingEdit?) -> (wasRedrawn: Bool, slashBlockID: UUID?) {
        // A layout is stored text a model follows, so its edits add no byte the text did not bring.
        page.firstTextKeepsItsOwnEnding = isLayoutDocument
        let taken = page.takeEdit(textView.string, changes: edit?.changes, selection: textView.selectedRange())
        rebuildBlockIndex()
        if taken.needsDrawing || isRestyleDeferred || (isLayoutDocument && needsChipRestyle) {
            drawPage(selection: taken.selection)
        } else {
            updateTypingAttributes()
        }
        if taken.needsDrawing { onSelectionChange?(textView.selectedRange()) }
        return (taken.needsDrawing, taken.slashBlockID)
    }

    /// Records a text edit, and any split, join or redraw it caused, as one step that restores the
    /// whole page from before it. Keys that follow on from each other share the step they started.
    private func recordUndo(of edit: PendingEdit?, from previous: NotesBlockPage, wasRedrawn: Bool) {
        let run = NotesTypingRun.following(typingRun, changes: edit?.changes ?? [], isComposition: edit?.isComposition ?? false,
                                           wasRedrawn: wasRedrawn, caret: textView.selectedRange().location)
        typingRun = run.next
        guard !run.continues else { return }
        registerUndoTransition(target: previous, targetSelection: edit?.selection ?? textView.selectedRange(), actionName: "Typing")
    }

    /// Applies styling again without replacing text content. While a composition is active the
    /// request waits until the marked text commits.
    func applyStylesPreservingSelection() {
        if textView.hasMarkedText() {
            isRestyleDeferred = true
            return
        }
        // Text the page has not taken in yet would be drawn over.
        if !textView.string.isIdentical(to: page.shownText) { handleTextChange() }
        drawPage(selection: textView.selectedRange())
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

    /// Drops every step this editor recorded, for notes that are replaced or leave the page.
    func forgetUndoSteps() {
        notesUndoManager.removeAllActions()
        pendingEdit = nil
        typingRun = nil
    }

    var canUndo: Bool { notesUndoManager.canUndo }
    var canRedo: Bool { notesUndoManager.canRedo }

    func undo() {
        guard notesUndoManager.canUndo else { return }
        notesUndoManager.undo()
        onUndoAvailabilityChange?()
    }

    func redo() {
        guard notesUndoManager.canRedo else { return }
        notesUndoManager.redo()
        onUndoAvailabilityChange?()
    }

    /// Text still in composition is on the page but not in the document, so a command takes it in
    /// before it replaces the page.
    private func commitComposition() {
        guard textView.hasMarkedText() else { return }
        textView.unmarkText()
        handleTextChange()
    }

    /// Runs one command as one undo step and returns the block it added, if it added one. The page
    /// changes the notes and tells where the selection goes, so every command saves and loads back
    /// as it is shown.
    /// `continuesStep` leaves out the undo step for a change that goes on with the one before it, as
    /// the next letter in a row by owner does.
    @discardableResult
    func perform(_ command: NotesBlockCommand, continuesStep: Bool = false) -> UUID? {
        commitComposition()
        let previous = page
        let selection = textView.selectedRange()
        guard let done = page.perform(command, selection: selection) else { return nil }
        drawPage(selection: done.selection)
        typingRun = nil
        pendingEdit = nil
        if !continuesStep {
            registerUndoTransition(target: previous, targetSelection: selection, actionName: command.actionName)
        }
        publishIfChanged()
        onSelectionChange?(textView.selectedRange())
        return done.addedID
    }

    private func registerUndoTransition(
        target: NotesBlockPage,
        targetSelection: NSRange,
        actionName: String
    ) {
        let manager = notesUndoManager
        let grouping = !manager.isUndoing && !manager.isRedoing
        if grouping { manager.beginUndoGrouping() }
        manager.registerUndo(withTarget: self) { controller in
            // A composition still open is part of what is on screen, so it joins the state to
            // come back to.
            if controller.textView.hasMarkedText() {
                controller.textView.unmarkText()
                _ = controller.takeEdit(controller.pendingEdit)
            }
            controller.pendingEdit = nil
            controller.typingRun = nil
            let current = controller.page
            let currentSelection = controller.textView.selectedRange()
            // The rail can have come or gone since that step, and the page shows chapter lines by it.
            var restored = target
            let restoredSelection = restored.setHidesChapterLines(current.hidesChapterLines, keeping: targetSelection)
            controller.page = restored
            controller.drawPage(selection: restoredSelection)
            controller.registerUndoTransition(
                target: current,
                targetSelection: currentSelection,
                actionName: actionName
            )
            controller.publishIfChanged()
            controller.onSelectionChange?(restoredSelection)
        }
        manager.setActionName(actionName)
        if grouping { manager.endUndoGrouping() }
        onUndoAvailabilityChange?()
    }

    // MARK: Editing commands

    func toggleMark(_ mark: NotesToolbarMark) {
        guard let style = SelectionBubbleMark(rawValue: mark.rawValue)?.notesStyle, !style.isEmpty else { return }
        perform(.mark(style))
    }

    func wrapSelectionInLink(url: String) {
        perform(.link(url))
    }

    /// Turns the lines the selection touches into another kind. The other lines of their block stay.
    func convertSelectedBlock(to target: NotesBlockTypeTarget) {
        perform(.turnSelectionInto(target))
    }

    /// Turns the whole block a menu stands beside into another kind.
    func convertBlock(blockID: UUID, to target: NotesBlockTypeTarget) {
        perform(.turnInto(blockID, target))
    }

    func makeActionItemFromSelection(inheritedOwnerSlug: String? = nil) {
        perform(.makeActionItem(inheritedOwnerSlug: inheritedOwnerSlug))
    }

    func insertTimestamp(seconds: Int, label: String? = nil) {
        commitComposition()
        guard let current = currentBlockRange() else { return }
        let time = NotesTimestampLink(seconds: seconds, display: label ?? NotesTimestampLink.format(seconds: seconds))
        perform(.insertTimestamp(current.block.id, time, caret: NSMaxRange(current.selection)))
    }

    /// `letters` stand behind the slash in the notes and go away with it.
    func insertSlashCommand(_ command: NotesSlashCommand, blockID: UUID, letters: String = "", playheadSeconds: Int = 0) {
        perform(.insertBlock(command, blockID, playheadSeconds: playheadSeconds, letters: letters))
    }

    func toggleTask(blockID: UUID) { perform(.toggleTask(blockID)) }

    func setOwner(blockID: UUID, ownerSlug: String?) { perform(.setOwner(blockID, ownerSlug)) }

    func setDueDate(blockID: UUID, dueDate: String?) { perform(.setDueDate(blockID, dueDate)) }

    func duplicateBlock(blockID: UUID) { perform(.duplicate(blockID)) }

    func deleteBlock(blockID: UUID) { perform(.delete(blockID)) }

    func moveBlock(blockID: UUID, to target: NotesBlockInteractions.MoveTarget) { perform(.move(blockID, target)) }

    func crossOwnerDrop(taskID: UUID, targetOwnerSlug: String?, insertionIndex: Int) {
        perform(.dropTask(taskID, ownerSlug: targetOwnerSlug, index: insertionIndex))
    }

    func setColor(blockID: UUID, color: NotesTextColor?) { perform(.color(blockID, color)) }

    @discardableResult
    func copyBlockLink(blockID: UUID) -> String {
        commitComposition()
        let anchorID = NotesBlockInteractions.addingBlockAnchor(in: document, blockID: blockID).anchorID
        perform(.addAnchor(blockID))
        textView.clipboard.clearContents()
        textView.clipboard.setString("skilled-transcriber://notes/block/\(anchorID)", forType: .string)
        return anchorID
    }

    @discardableResult
    func addTask(after taskID: UUID?, ownerSlug: String?) -> UUID? {
        perform(.addTask(after: taskID, ownerSlug: ownerSlug))
    }

    func acceptSuggestion(blockID: UUID, range: NSRange?, replacement: String, original: String? = nil) {
        perform(.acceptSuggestion(blockID, range: range, replacement: replacement, original: original))
    }

    func taskMetadata(blockID: UUID) -> NotesTaskMetadata? {
        blocksByID[blockID]?.task
    }

    // MARK: Accessibility, geometry and layout measurement

    func accessibilityLabel(forBlockAt index: Int) -> String? {
        let blocks = visibleBlocks
        guard blocks.indices.contains(index) else { return nil }
        return blocks[index].accessibilityLabel
    }

    func accessibilityRole(forBlockAt index: Int) -> NotesBlockAccessibilityRole? {
        let blocks = visibleBlocks
        guard blocks.indices.contains(index) else { return nil }
        return blocks[index].accessibilityRole
    }

    func accessibilityAttribute(at location: Int) -> String? {
        guard let storage = textView.textStorage, location >= 0, location < storage.length else { return nil }
        return storage.attribute(.notesBlockAccessibility, at: location, effectiveRange: nil) as? String
    }

    /// The selected characters as the page shows them, across every block they reach.
    var selectedText: String? {
        let range = textView.selectedRange()
        let text = textView.string as NSString
        guard range.length > 0, NSMaxRange(range) <= text.length else { return nil }
        let selected = text.substring(with: range)
        return selected.isBlankText ? nil : selected
    }

    /// The place of the selected words on the page, from their first line to their last.
    var selectionRect: CGRect? {
        let selection = textView.selectedRange()
        guard let window = textView.window, selection.length > 0 else { return nil }
        func place(_ range: NSRange) -> CGRect? {
            let rect = textView.firstRect(forCharacterRange: range, actualRange: nil)
            guard rect.height > 0 else { return nil }
            return textView.convert(window.convertFromScreen(rect), from: nil)
                .offsetBy(dx: 0, dy: -textView.scrolledPast)
        }
        guard let first = place(selection) else { return nil }
        guard let last = place(NSRange(location: NSMaxRange(selection) - 1, length: 1)), last.maxY > first.maxY else { return first }
        return CGRect(x: first.minX, y: first.minY, width: first.width, height: last.maxY - first.minY)
    }

    /// The bottom of the text at the last measure, in the text view's own space.
    private var drawnTextBottom: CGFloat = 0

    func measureBlockFrames() {
        guard let manager = textView.textLayoutManager else { return }
        manager.ensureLayout(for: manager.documentRange)
        let origin = textView.textContainerOrigin
        var frames: [UUID: CGRect] = [:]
        var firstLines: [UUID: NotesBlockFirstLine] = [:]
        var textBoxes: [UUID: CGRect] = [:]
        var lineMiddles: [UUID: [CGFloat]] = [:]
        var laidOut: CGFloat = 0
        let documentStart = manager.documentRange.location
        manager.enumerateTextLayoutFragments(from: documentStart, options: [.ensuresLayout]) { fragment in
            laidOut = max(laidOut, fragment.layoutFragmentFrame.maxY)
            let start = manager.offset(from: documentStart, to: fragment.rangeInElement.location)
            let length = manager.offset(from: fragment.rangeInElement.location, to: fragment.rangeInElement.endLocation)
            let fragmentRange = NSRange(location: start, length: length)
            if let id = blockID(forCharacterRange: fragmentRange) {
                var frame = fragment.layoutFragmentFrame
                frame.origin.x += origin.x
                frame.origin.y += origin.y - textView.scrolledPast
                let written = fragment.textLineFragments.filter { $0.characterRange.length > 0 }
                for line in written.isEmpty ? Array(fragment.textLineFragments.prefix(1)) : written {
                    let box = line.typographicBounds.offsetBy(dx: frame.minX, dy: frame.minY)
                    textBoxes[id] = textBoxes[id]?.union(box) ?? box
                }
                let font = start < (textView.textStorage?.length ?? 0)
                    ? textView.textStorage?.attribute(.font, at: start, effectiveRange: nil) as? NSFont : nil
                let underCapitals = (font ?? AppFonts.font(size: textSize(NotesEditorMetrics.bodySize))).capHeight / 2
                lineMiddles[id, default: []] += written.map {
                    frame.minY + $0.typographicBounds.minY + $0.glyphOrigin.y - underCapitals
                }
                if let existing = frames[id] {
                    frames[id] = existing.union(frame)
                } else {
                    frames[id] = frame
                    if let line = fragment.textLineFragments.first {
                        let baseline = frame.minY + line.typographicBounds.minY + line.glyphOrigin.y
                        firstLines[id] = NotesBlockFirstLine(baseline: baseline, middle: baseline - underCapitals)
                    }
                }
            }
            return true
        }
        addEmptyLastLine(to: &frames, firstLines: &firstLines, textBoxes: &textBoxes)
        let textBottom = max(laidOut + origin.y, (textBoxes.values.map(\.maxY).max() ?? 0) + textView.scrolledPast)
        // Drawn and written form of a block can take the same room, and its text can move inside a
        // frame that stays. The overlay has to follow in both cases. Width and scale are part of
        // the same publication, including when the frames themselves did not move.
        blockFirstLines = firstLines
        blockPairMiddles = lineMiddles.compactMapValues { $0.count == 2 ? ($0[0] + $0[1]) / 2 : nil }
        blockTextBoxes = textBoxes
        blockFrames = frames
        publishGeometry(frames: frames)
        chipView?.needsDisplay = true
        let hasNewHeight = abs(textBottom - drawnTextBottom) > 0.5
        drawnTextBottom = textBottom
        // Last, because a new height can move the scroll, which measures again.
        fitHeight(to: textBottom)
        // The text view keeps the lines it placed for its former height, so lines that moved down
        // past that height stay unpainted until it places its lines again.
        if hasNewHeight, presentation == .rendered { manager.textViewportLayoutController.layoutViewport() }
    }

    /// Publishes one complete snapshot, and only when one of its values changed. In particular a
    /// width change with equal frames still reaches the overlay.
    private func publishGeometry(frames: [UUID: CGRect], force: Bool = false) {
        var bottoms: [UUID: CGFloat] = [:]
        for block in page.visibleBlocks {
            if let bottom = blockBottom(block.id) { bottoms[block.id] = bottom }
        }
        let geometry = NotesEditorGeometry(
            frames: frames,
            width: textContainer.size.width,
            scale: scale,
            firstLines: blockFirstLines,
            textBoxes: blockTextBoxes,
            pairMiddles: blockPairMiddles,
            blockBottoms: bottoms,
            addRowTop: addRowTop,
            drawnBlockIDs: drawnBlockIDs,
            chipPlacement: chipPlacement,
            tasksHaveTime: tasksHaveTime,
            taskHeadingID: taskHeadingID,
            taskHeadingAccessoryBelow: taskHeadingAccessoryBelow,
            addRowBlockID: addRowBlockID)
        guard force || geometry != lastPublishedGeometry else { return }
        lastPublishedGeometry = geometry
        onGeometryChange?(geometry)
    }

    /// The text view draws only the lines inside its frame, and after room was added under a block,
    /// such as for the suggestion card, it can keep its former height. The last rows then showed their
    /// ticks and chips without words, so its smallest height is the height of the laid out text. A
    /// template layout takes its height from the page around it and keeps no smallest one.
    private func fitHeight(to textBottom: CGFloat) {
        guard presentation == .rendered else { return }
        guard !isLayoutDocument else {
            // The page was drawn once before it was known to be a layout.
            textView.minSize.height = 0
            return
        }
        let height = ceil(textBottom)
        guard abs(textView.minSize.height - height) > 0.5 || textView.frame.height < height - 0.5 else { return }
        textView.minSize.height = height
        textView.frame.size.height = max(height, scrollView.contentSize.height)
    }

    /// The text system makes no fragment for an empty line at the end of the page, so a new task there
    /// had no tick until its first letter. Its place follows from the block above it.
    private func addEmptyLastLine(to frames: inout [UUID: CGRect], firstLines: inout [UUID: NotesBlockFirstLine],
                                  textBoxes: inout [UUID: CGRect]) {
        let blocks = page.visibleBlocks
        guard presentation == .rendered, let last = blocks.last, frames[last.id] == nil,
              page.blockRanges[last.id]?.length == 0 else { return }
        let font = AppFonts.font(size: textSize(fontPointSize(for: last)))
        let room = rooms[last.id] ?? NotesEditorLayout.Room()
        let above = blocks.dropLast().last.flatMap { block in
            textBoxes[block.id].map { box in
                box.maxY + (rooms[block.id]?.after ?? 0) + (cardRoom.map { $0.blockID == block.id ? $0.height : 0 } ?? 0)
            }
        }
        let top = above.map { $0 + room.before + rem(NotesEditorMetrics.bodyLineSpacing) }
            ?? textView.textContainerOrigin.y - textView.scrolledPast
        let box = CGRect(x: paragraphStyle(for: last).headIndent, y: top, width: 0, height: NotesEditorLayout.lineHeight(of: font))
        let baseline = top + ceil(font.ascender)
        frames[last.id] = CGRect(x: 0, y: top - room.before, width: textContainer.size.width, height: room.before + box.height)
        textBoxes[last.id] = box
        firstLines[last.id] = NotesBlockFirstLine(baseline: baseline, middle: baseline - font.capHeight / 2)
    }

    /// Where the tick and the chips of a task stand: between its two lines when the words take
    /// exactly two, else on the first line.
    func taskControlMiddle(_ id: UUID) -> CGFloat? {
        blockPairMiddles[id] ?? blockFirstLines[id]?.middle
    }

    /// The middle of a block's first line, for the handle. Under drawn Markdown the text itself is
    /// squeezed, so its line says nothing about what the reader sees.
    func firstLineMiddle(_ id: UUID) -> CGFloat? {
        guard drawnBlockIDs.contains(id), let box = blockTextBoxes[id] else { return blockFirstLines[id]?.middle }
        return box.minY + min(box.height, rem(NotesEditorMetrics.bodyLineHeight)) / 2
    }

    /// The bottom of a block as a reader sees it: the rule under a row, or the last line of text.
    /// The room kept for a card and for the row that adds an action item lies below it.
    func blockBottom(_ id: UUID) -> CGFloat? {
        guard let box = blockTextBoxes[id], let block = blocksByID[id] else { return nil }
        guard NotesEditorLayout.isRow(block.kind) else { return box.maxY }
        return box.maxY + (rooms[id]?.after ?? 0) - (id == addRowBlockID ? addRowHeight : 0)
    }

    /// The font of a block's own words, for a row drawn beside this page.
    func font(for block: NotesBlock) -> NSFont { AppFonts.font(size: textSize(fontPointSize(for: block))) }

    /// The words of a block as the page draws them, with their marks, links and inks.
    func readableText(of id: UUID) -> AttributedString {
        var result = AttributedString()
        guard let range = page.blockRanges[id], let storage = textView.textStorage,
              NSMaxRange(range) <= storage.length else { return result }
        storage.enumerateAttributes(in: range) { attributes, part, _ in
            var piece = AttributedString((storage.string as NSString).substring(with: part))
            if let font = attributes[.font] as? NSFont { piece.swiftUI.font = Font(font as CTFont) }
            if let ink = attributes[.foregroundColor] as? NSColor { piece.swiftUI.foregroundColor = Color(nsColor: ink) }
            if attributes[.underlineStyle] != nil { piece.swiftUI.underlineStyle = Text.LineStyle.single }
            if attributes[.strikethroughStyle] != nil { piece.swiftUI.strikethroughStyle = Text.LineStyle.single }
            result += piece
        }
        return result
    }

    private var addRowHeight: CGFloat { rem(NotesEditorMetrics.groupAddRowHeight) }

    /// The top of the row that adds an action item: under its block, and under a card that is open
    /// there.
    var addRowTop: CGFloat? {
        guard let addRowBlockID, let bottom = blockBottom(addRowBlockID) else { return nil }
        return bottom + (cardRoom.map { $0.blockID == addRowBlockID ? $0.height : 0 } ?? 0)
    }

    /// The whole row of a task or decision, for the plate behind it.
    func rowFrame(_ id: UUID) -> CGRect? {
        guard let box = blockTextBoxes[id], let bottom = blockBottom(id),
              let block = blocksByID[id] else { return nil }
        let font = AppFonts.font(size: textSize(fontPointSize(for: block)))
        let above = NotesEditorLayout.isRow(block.kind)
            ? NotesEditorLayout.rowPadding(block.kind, font: font).above
            : TranscriberTheme.spacing4
        let below = NotesEditorLayout.isRow(block.kind) ? 0 : TranscriberTheme.spacing4
        return CGRect(x: 0, y: box.minY - above, width: textContainer.size.width, height: bottom + below - box.minY + above)
    }

    private func blockID(forCharacterRange range: NSRange) -> UUID? {
        for (id, displayRange) in page.blockRanges where displayRange.length > 0 {
            if NSIntersectionRange(displayRange, range).length > 0 { return id }
        }
        for (id, displayRange) in page.blockRanges where displayRange.length == 0 {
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

    /// The row the menu belongs to, which stands on a plate while the menu is open.
    var blockID: UUID? {
        switch self {
        case .blockMenu(let id), .owner(let id), .due(let id): return id
        case .blockType, .overflow: return nil
        }
    }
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

/// The sideways scroll of a wide drawn table. The table keeps its readable columns and slides
/// under a clip at the column width, so the offset is a drawing place only and never a change to
/// the text.
enum NotesEditorTableScrollLogic {
    /// The furthest the table scrolls: its natural width past the column width, never below zero,
    /// so a table that fits does not scroll at all.
    static func maxOffset(naturalWidth: CGFloat, columnWidth: CGFloat) -> CGFloat {
        max(0, naturalWidth - columnWidth)
    }

    /// An offset kept inside its reach, so the table never scrolls past its first or last column.
    static func clampedOffset(_ offset: CGFloat, reach: CGFloat) -> CGFloat {
        min(max(offset, 0), reach)
    }

    /// A wheel delta in points. A precise trackpad delta is points already; a coarse wheel delta
    /// counts lines and takes the line height, as AppKit asks of a view that scrolls itself.
    static func points(deltaX: CGFloat, hasPreciseScrollingDeltas: Bool, lineHeight: CGFloat) -> CGFloat {
        hasPreciseScrollingDeltas ? deltaX : deltaX * lineHeight
    }
}

@MainActor
final class NotesBlockEditorSession: ObservableObject {
    @Published var document: NotesBlockDocument
    @Published var selectedRange = NSRange(location: 0, length: 0)
    @Published var selectedBlockID: UUID?
    /// Frames and width arrive together. Readers of the overlay use this value rather than a
    /// GeometryReader width that can be one pass ahead of the text layout.
    @Published private(set) var editorGeometry = NotesEditorGeometry()
    var blockFrames: [UUID: CGRect] { editorGeometry.frames }
    var editorWidth: CGFloat { editorGeometry.width }
    @Published var scrollOffset: CGFloat = 0
    @Published var hoveredBlockID: UUID?
    @Published var focusedBlockID: UUID?
    /// The search field of a panel holds the keyboard, which goes back to the notes when it closes.
    @Published var panel: NotesEditorPanel? {
        didSet {
            if panel != nil {
                menu.open()
            } else if oldValue != nil {
                menu.close()
                returnKeyboard()
            }
        }
    }
    /// The open page, the filter and the marked row of the menu, for every menu of the note. Whatever
    /// closes the list closes the menu.
    @Published var menu = TranscriberActionPanelState() {
        didSet { if oldValue.isOpen, !menu.isOpen, panel != nil { panel = nil } }
    }
    static let turnIntoTitle = "Turn into"
    /// Whether the notes hold the keyboard, so the block with the caret shows its handle.
    @Published private(set) var holdsKeyboard = false
    /// The action item whose words are typed in its row by owner.
    @Published private(set) var groupedEditID: UUID?
    @Published var slashBlockID: UUID?
    /// What narrows the slash menu: the letters behind the slash, or the text of its search field.
    @Published var slashQuery = "" {
        didSet { slashSelectedID = TranscriberActionPanelLogic.firstEnabledID(in: slashColumns.flatMap { $0 }) }
    }
    @Published private(set) var slashSelectedID: String?
    /// Whether a typed slash opened the menu. The keyboard then stays in the notes. The plus beside a
    /// block opens the same menu with the keyboard in its search field.
    private(set) var isSlashTyped = false
    /// The letters behind the slash in the notes, which a choice takes away with it.
    private(set) var slashLetters = ""
    private var slashOpening = ""
    @Published var grouped = false
    @Published var collapsedGroups: Set<String> = []
    @Published var savedStatus: NotesSavedStatus = .saved
    @Published var undoAvailable = false
    @Published var redoAvailable = false
    @Published var linkEntryRequested = false
    @Published var linkURL = ""
    /// Says something short in the page's bar, such as that a link was copied.
    var onMessage: (String) -> Void = { _ in }
    @Published var dragPreviewBlockID: UUID?
    @Published var dragTargetBlockID: UUID?
    @Published var dragAssignName: String?
    /// The sideways scroll of each drawn wide table, in points. The wheel over a drawn table
    /// moves this offset, so scrolling draws the table elsewhere and never changes the text.
    @Published private(set) var tableScrollOffsets: [UUID: CGFloat] = [:]
    /// The natural width each drawn table reported, for the reach of its offset.
    private var tableNaturalWidths: [UUID: CGFloat] = [:]

    let controller: NotesBlockEditorController
    let suggestionModel: NotesSuggestionModel
    var config: AppConfig
    var people: [String] = []
    var referenceDate = Date()
    /// The time now. It is asked at the press, because the page is not drawn again each second.
    var playheadSeconds: () -> Int = { 0 }
    var onMarkdownChange: (String) -> Void = { _ in }
    var onSeek: (Int) -> Void = { _ in }
    var onAskBlock: (NotesAskQuote) -> Void = { _ in }
    var onRequestMeetingChat: () -> Void = {}
    var isNarrow = false
    /// Set when the editor edits a template layout.
    var layout: NotesLayoutDocument?
    var reduceMotion: Bool = false {
        didSet { controller.reduceMotion = reduceMotion }
    }
    private var cancellables: Set<AnyCancellable> = []
    private var savedTask: DispatchWorkItem?
    private var suggestionTask: Task<Void, Never>?
    private var pendingDragTarget: NotesBlockInteractions.MoveTarget?

    init(markdown: String, width: CGFloat, hidesChapterLines: Bool = true, config: AppConfig = AppConfig(),
         topGap: CGFloat = NotesEditorMetrics.documentTopGap,
         suggestionModel: NotesSuggestionModel? = nil) {
        let parsed = NotesBlockDocument.parse(markdown)
        document = parsed
        self.config = config
        let suggestionModel = suggestionModel ?? NotesSuggestionModel()
        self.suggestionModel = suggestionModel
        controller = NotesBlockEditorController(document: parsed, width: width, presentation: .rendered,
                                                hidesChapterLines: hidesChapterLines, topGap: topGap)
        controller.onMarkdownChange = { [weak self] markdown in
            guard let self else { return }
            self.document = self.controller.document
            self.savedStatus = .saving
            self.followSlash()
            self.onMarkdownChange(markdown)
            self.scheduleSavedAfterReadback()
        }
        controller.onSelectionChange = { [weak self] range in
            guard let self else { return }
            self.selectedRange = range
            self.selectedBlockID = self.controller.blockID(at: range.location)
            self.followSlash()
        }
        controller.onGeometryChange = { [weak self] geometry in
            self?.editorGeometry = geometry
        }
        controller.onUndoAvailabilityChange = { [weak self] in
            guard let self else { return }
            self.undoAvailable = self.controller.canUndo
            self.redoAvailable = self.controller.canRedo
        }
        controller.onSlashRequested = { [weak self] blockID in
            self?.openSlash(for: blockID, isTyped: true)
        }
        controller.onKeyCommand = { [weak self] in self?.runSlashKey($0) ?? false }
        controller.textView.onMark = { [weak self] in self?.run(.mark($0)) }
        controller.textView.onBlockKey = { [weak self] in self?.runBlockKey($0) ?? false }
        controller.textView.onSidewaysScroll = { [weak self] point, deltaX in
            self?.scrollTable(at: point, deltaX: deltaX) ?? false
        }
        controller.textView.onKeyboardChange = { [weak self] holds in
            // The keyboard can move while the page is being drawn, which may not publish then.
            DispatchQueue.main.async {
                guard let self, self.holdsKeyboard != holds else { return }
                self.holdsKeyboard = holds
            }
        }
        suggestionModel.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                if suggestionModel.anchorBlockID == nil { controller.setCardRoom(nil) }
                objectWillChange.send()
            }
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

    /// The natural width a drawn table reported, and the offset brought back inside the reach it
    /// gives, once the layout pass that measured the width is over.
    func setTableNaturalWidth(_ width: CGFloat, for blockID: UUID) {
        guard abs((tableNaturalWidths[blockID] ?? -1) - width) > 0.5 else { return }
        tableNaturalWidths[blockID] = width
        let reach = NotesEditorTableScrollLogic.maxOffset(naturalWidth: width,
                                                          columnWidth: controller.textContainer.size.width)
        guard let offset = tableScrollOffsets[blockID], offset > reach else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let current = self.tableScrollOffsets[blockID] ?? 0
            let clamped = NotesEditorTableScrollLogic.clampedOffset(current, reach: reach)
            if clamped != current { self.tableScrollOffsets[blockID] = clamped }
        }
    }

    /// The natural width a drawn table reported, for the reach of its scroll offset.
    func tableNaturalWidth(for blockID: UUID) -> CGFloat? {
        tableNaturalWidths[blockID]
    }

    /// Sets the sideways offset of a drawn table, for a picture, kept inside its reach once the
    /// natural width is known.
    func setTableScrollOffset(_ offset: CGFloat, for blockID: UUID) {
        let reach = tableNaturalWidths[blockID].map {
            NotesEditorTableScrollLogic.maxOffset(naturalWidth: $0, columnWidth: controller.textContainer.size.width)
        } ?? .infinity
        tableScrollOffsets[blockID] = NotesEditorTableScrollLogic.clampedOffset(offset, reach: reach)
    }

    /// Moves the drawn table under the point sideways by a wheel delta in points, and says
    /// whether the point stood over a drawn table. The point lies in the visible space the block
    /// frames are measured in. Scrolling draws the table elsewhere and never changes the text.
    @discardableResult
    func scrollTable(at point: NSPoint, deltaX: CGFloat) -> Bool {
        guard let blockID = NotesEditorLayout.blockUnderPointer(point.y, over: controller.blockFrames),
              controller.drawnBlockIDs.contains(blockID),
              let block = controller.document.blocks.first(where: { $0.id == blockID }),
              block.kind == .opaque(.table),
              let naturalWidth = tableNaturalWidths[blockID] else { return false }
        guard deltaX != 0 else { return true }
        let reach = NotesEditorTableScrollLogic.maxOffset(naturalWidth: naturalWidth,
                                                          columnWidth: controller.textContainer.size.width)
        let current = tableScrollOffsets[blockID] ?? 0
        let moved = NotesEditorTableScrollLogic.clampedOffset(current + deltaX, reach: reach)
        if moved != current { tableScrollOffsets[blockID] = moved }
        return true
    }

    func load(markdown: String) {
        guard markdown != controller.markdown else { return }
        // A reload from outside, such as a live meeting reading its notes again while the transcript
        // arrives, builds new blocks with new identities. The drag in flight is remembered by the
        // place and the words of its blocks, so it goes on on the same lines.
        let drag = dragPlacesForReload()
        controller.loadMarkdown(markdown)
        document = controller.document
        selectedBlockID = controller.blockID(at: controller.textView.selectedRange().location)
        followSlash()
        closeMenuOfMissingBlock()
        restoreDragAfterReload(drag)
        savedStatus = .saved
    }

    /// The place and the words of the blocks a drag in flight stands on, before a reload.
    private func dragPlacesForReload() -> (preview: (index: Int, source: String)?, target: (index: Int, source: String)?) {
        func place(_ id: UUID?) -> (index: Int, source: String)? {
            guard let id, let index = visibleBlocks.firstIndex(where: { $0.id == id }) else { return nil }
            return (index, visibleBlocks[index].source)
        }
        return (place(dragPreviewBlockID), place(dragTargetBlockID))
    }

    /// Puts a drag back on the blocks a reload built for the same lines. A dragged line that is gone
    /// or changed cancels the drag cleanly, so no drop line and no handle stay on a block that is
    /// not there. The drop target is resolved again from the pointer on the next move.
    private func restoreDragAfterReload(_ drag: (preview: (index: Int, source: String)?, target: (index: Int, source: String)?)) {
        guard drag.preview != nil || drag.target != nil else { return }
        func block(at place: (index: Int, source: String)?) -> UUID? {
            guard let place, visibleBlocks.indices.contains(place.index),
                  visibleBlocks[place.index].source == place.source else { return nil }
            return visibleBlocks[place.index].id
        }
        guard let preview = block(at: drag.preview) else {
            cancelDrag()
            return
        }
        pendingDragTarget = nil
        dragPreviewBlockID = preview
        dragTargetBlockID = block(at: drag.target) ?? preview
    }

    /// Shows or hides the chapter lines, and closes the menu of a line that goes.
    func setHidesChapterLines(_ hides: Bool) {
        controller.setHidesChapterLines(hides)
        closeMenuOfMissingBlock()
    }

    /// Notes that were read again have new blocks, and a chapter line can leave the page. A menu of a
    /// block that is gone would have no place to draw, keep the keys, and its next choice would do nothing.
    private func closeMenuOfMissingBlock() {
        guard let id = slashBlockID ?? panel?.blockID, !controller.visibleBlocks.contains(where: { $0.id == id }) else { return }
        if slashBlockID != nil { closeSlash() }
        panel = nil
    }

    /// Goes on where another editor of the same notes left off. The document comes along, because the stored
    /// text has no place for the empty line a person just made. Notes that were changed elsewhere stay as
    /// they are, and only the caret comes along.
    func goOn(from former: NotesBlockEditorSession, notes: String) {
        former.controller.takeRemainingText()
        let selection = former.controller.textView.selectedRange()
        let known = [notes, former.controller.markdown].map { NotesBlockDocument.parse($0).serialized() }
        if known.contains(NotesBlockDocument.parse(controller.markdown).serialized()) {
            controller.load(former.controller.document, selection: selection)
            document = controller.document
        }
        controller.takeKeyboard(at: selection)
    }

    func syncExternalMarkdown(_ markdown: String) {
        guard markdown != document.serialized(), markdown != controller.markdown else { return }
        load(markdown: markdown)
    }

    var visibleBlocks: [NotesBlock] {
        controller.visibleBlocks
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

    /// The marks the bar draws as on. Over selected text these are the ones a press takes off, so a mark
    /// on a part of it is off.
    var activeMarks: Set<NotesToolbarMark> {
        guard let current = controller.currentBlockRange() else { return [] }
        let selection = controller.textView.selectedRange()
        let touched = NSRange(location: current.selection.location, length: max(current.selection.length, 1))
        let spans = current.block.drawnInline.derivedSpans.filter { NSIntersectionRange($0.contentRange, touched).length > 0 }
        return Set(NotesToolbarMark.allCases.filter { mark in
            guard let style = SelectionBubbleMark(rawValue: mark.rawValue)?.notesStyle, !style.isEmpty else {
                return spans.contains { $0.link != nil }
            }
            return selection.length > 0 ? controller.page.hasMark(style, selection: selection) : spans.contains { $0.styles.contains(style) }
        })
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
        model.showsMeetingActions = layout == nil
        return model
    }

    // MARK: Commands

    /// The toolbar row the last More press came from, so the panel lists what that row hides.
    var overflowModel: NotesToolbarModel?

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
            controller.convertSelectedBlock(to: NotesBlockTypeTarget(type))
        case .insertTimestamp:
            controller.insertTimestamp(seconds: playheadSeconds())
        case .improve:
            requestSkill(.improveWriting)
        case .skill(let skill):
            run(skill)
        case .ask:
            if let quote = askQuote() { onAskBlock(quote) } else { onRequestMeetingChat() }
        case .moreFormatting:
            linkEntryRequested = false
            panel = .overflow
        }
    }

    /// Runs a writing skill, or makes action items of the selected lines.
    func run(_ skill: SelectionBubbleSkill) {
        if let writing = skill.writingSkill {
            requestSkill(writing)
        } else {
            controller.makeActionItemFromSelection()
        }
    }

    func openBlockTypeMenu() {
        linkEntryRequested = false
        panel = .blockType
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
        cancelLinkEntry()
    }

    func cancelLinkEntry() {
        linkEntryRequested = false
        linkURL = ""
        returnKeyboard()
    }

    func chooseBlockType(_ target: NotesBlockTypeTarget) {
        controller.convertSelectedBlock(to: target)
        panel = nil
    }

    func openBlockMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .blockMenu(blockID)
    }

    func openOwnerMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .owner(blockID)
    }

    func openDueMenu(for blockID: UUID) {
        linkEntryRequested = false
        panel = .due(blockID)
    }

    /// The rows of a block's menu with their second pages. `insertsBelow` adds the first row a margin
    /// without the plus needs.
    func blockMenuSections(for blockID: UUID, insertsBelow: Bool) -> [TranscriberActionSection] {
        let perform: (String) -> Void = { [weak self] in self?.runBlockMenuAction($0, blockID: blockID) }
        let targets = NotesBlockInteractions.moveTargets(in: document, blockID: blockID, people: people)
        let moves = TranscriberBlockActionMenu.moveToSection(targets: targets) { [weak self] id in
            guard let index = Int(id.dropFirst("move-".count)), targets.indices.contains(index) else { return }
            self?.commitDrag(blockID: blockID, target: targets[index])
            self?.panel = nil
        }
        let insert = TranscriberActionSection(id: "block.insert", actions: [
            TranscriberAction(id: Self.insertBelowID, title: "Insert below", symbol: "plus") { perform(Self.insertBelowID) },
        ])
        let rows = TranscriberBlockActionMenu.rootSections(moveTo: [moves], perform: perform)
        return (insertsBelow ? [insert] : []) + (layout == nil ? rows : TemplateLayoutText.blockMenu(rows))
    }

    /// Opens a page of the block menu at once, as a press on its row does.
    private func openBlockMenuPage(_ id: String, blockID: UUID) {
        if panel != .blockMenu(blockID) { openBlockMenu(for: blockID) }
        let rows = TranscriberActionPanelLogic.flattened(blockMenuSections(for: blockID, insertsBelow: false))
        guard let row = rows.first(where: { $0.id == id }), let pages = row.children else { return }
        menu.openPage(title: row.title, sections: pages, filtersPage: row.filtersPage)
    }

    func openColorMenu(for blockID: UUID) {
        openBlockMenuPage(TranscriberBlockActionMenu.colorID, blockID: blockID)
    }

    /// Escape in a menu closes it and changes nothing.
    func closeMenus() {
        if slashBlockID != nil { closeSlash() }
        if linkEntryRequested { cancelLinkEntry() }
        panel = nil
    }

    // MARK: Slash menu

    func openSlash(for blockID: UUID, isTyped: Bool = false) {
        linkEntryRequested = false
        panel = nil
        controller.placeCaret(inBlock: blockID)
        isSlashTyped = isTyped
        slashOpening = controller.visibleBlocks.first { $0.id == blockID }.map { controller.page.displayText(for: $0) } ?? ""
        slashLetters = ""
        slashBlockID = blockID
        slashQuery = ""
    }

    /// Closes the menu and gives the keyboard back to the notes. A typed slash stays in them.
    func closeSlash() {
        slashBlockID = nil
        slashLetters = ""
        slashQuery = ""
        returnKeyboard()
    }

    /// Gives the keyboard back to the notes when a menu closes. By owner the note stands out of sight
    /// behind the items, and keys must never reach text nobody can see.
    private func returnKeyboard() {
        if !grouped { controller.takeKeyboard() }
    }

    /// Letters typed behind the slash narrow the menu. It closes when the caret leaves the end of its
    /// line, when a new line starts, when the text before them changes and when no block matches, so
    /// it is never in the way of the notes.
    private func followSlash() {
        guard let blockID = slashBlockID, !controller.holdsNewText else { return }
        guard let letters = controller.page.typedText(after: slashOpening, in: blockID, selection: controller.textView.selectedRange()),
              letters.isEmpty || isSlashTyped else {
            slashBlockID = nil
            return
        }
        guard letters != slashLetters else { return }
        slashLetters = letters
        slashQuery = letters
        if letters.first?.isWhitespace == true || letters.contains(where: \.isNewline) || slashSelectedID == nil { slashBlockID = nil }
    }

    /// The rows of the menu, narrowed by what was typed.
    var slashColumns: [[TranscriberActionSection]] {
        if layout != nil { return TemplateLayoutText.slashColumns(query: slashQuery) }
        return TranscriberSlashInserterModel.columns(timeLabel: NotesTimestampLink.format(seconds: playheadSeconds()), people: people, query: slashQuery)
    }

    /// The keys of the menu while the keyboard is in the notes.
    private func runSlashKey(_ command: Selector) -> Bool {
        guard slashBlockID != nil, isSlashTyped else { return false }
        switch command {
        case #selector(NSResponder.moveUp(_:)): moveSlashSelection(by: -1)
        case #selector(NSResponder.moveDown(_:)): moveSlashSelection(by: 1)
        case #selector(NSResponder.insertNewline(_:)): runSelectedSlashAction()
        case #selector(NSResponder.cancelOperation(_:)): closeSlash()
        default: return false
        }
        return true
    }

    /// The row under the pointer is the marked one, so the pointer and the keys share one mark.
    func markSlashRow(_ id: String) { slashSelectedID = id }

    func moveSlashSelection(by offset: Int) {
        slashSelectedID = TranscriberActionPanelLogic.movedWrapping(slashSelectedID, in: slashColumns.flatMap { $0 }, by: offset)
    }

    func runSelectedSlashAction() {
        let actions = TranscriberActionPanelLogic.flattened(slashColumns.flatMap { $0 })
        if let action = actions.first(where: { $0.id == slashSelectedID }) { runSlashAction(action) }
    }

    func runSlashAction(_ action: TranscriberAction) {
        if let blockID = slashBlockID, let placeholder = TemplateLayoutText.placeholder(forSlashID: action.id) {
            let typed = isSlashTyped, letters = slashLetters
            closeSlash()
            insertSlashPlaceholder(placeholder, in: blockID, typed: typed, letters: letters)
            return
        }
        guard let blockID = slashBlockID, let command = TranscriberSlashInserterModel.command(for: action.id) else { return }
        let letters = slashLetters
        // The new block is typed in the note itself, as a new action item by owner is.
        let wasGrouped = grouped
        showTasks(byOwner: false)
        closeSlash()
        defer { if wasGrouped { controller.textView.scrollRangeToVisible(controller.textView.selectedRange()) } }
        controller.insertSlashCommand(command, blockID: blockID, letters: letters, playheadSeconds: playheadSeconds())
    }

    // MARK: Block menus

    /// The first row of the block menu where the margin holds the grip alone.
    static let insertBelowID = "block.insertBelow"

    func runBlockMenuAction(_ id: String, blockID: UUID) {
        switch id {
        case Self.insertBelowID:
            openSlash(for: blockID)
        case TranscriberBlockActionMenu.turnIntoID, TranscriberBlockActionMenu.colorID, TranscriberBlockActionMenu.moveToID:
            openBlockMenuPage(id, blockID: blockID)
        case TranscriberBlockActionMenu.moreTypesID:
            break
        case TranscriberBlockActionMenu.duplicateID:
            controller.duplicateBlock(blockID: blockID)
            panel = nil
        case TranscriberBlockActionMenu.copyLinkID:
            _ = controller.copyBlockLink(blockID: blockID)
            panel = nil
            onMessage("Copied a link to this block")
        case TranscriberBlockActionMenu.deleteID:
            controller.deleteBlock(blockID: blockID)
            panel = nil
        case TranscriberBlockActionMenu.askID:
            panel = nil
            if let quote = askQuote(blockID: blockID) { onAskBlock(quote) } else { onRequestMeetingChat() }
        case TranscriberBlockActionMenu.improveID:
            panel = nil
            requestSkill(.improveWriting, blockID: blockID)
        default:
            if let target = turnIntoTarget(forActionID: id) {
                controller.convertBlock(blockID: blockID, to: target)
                panel = nil
            } else if id.hasPrefix("color-"), let color = NotesTextColor(rawValue: String(id.dropFirst("color-".count))) {
                controller.setColor(blockID: blockID, color: color)
                panel = nil
            } else {
                panel = nil
            }
        }
    }

    /// A template layout leaves these keys to its page, where Command-D duplicates the template.
    func runBlockKey(_ key: NotesBlockKey) -> Bool {
        guard layout == nil, controller.textView.isEditable,
              let blockID = controller.currentBlockRange()?.block.id else { return false }
        runBlockMenuAction(key.actionID, blockID: blockID)
        return true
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
        Self.isoDay(Calendar.current.date(byAdding: .day, value: days, to: referenceDate) ?? referenceDate)
    }

    /// A day as the notes save it.
    static func isoDay(_ date: Date) -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", components.year ?? 2025, components.month ?? 1, components.day ?? 1)
    }

    func displayName(for slug: String?) -> String {
        guard let slug else { return "Unassigned" }
        return NotesTaskMetadata.displayName(for: slug, people: people)
    }

    /// Reads the time when the control is pressed, so a reused decoration never seeks to an old value.
    func seekTime(for blockID: UUID) {
        guard let block = controller.block(for: blockID) else { return }
        let seconds = block.task?.timestamp?.seconds ?? block.chipTime?.seconds
        if let seconds { onSeek(seconds) }
    }

    var ownerChoices: [String] {
        var names = people
        let existing = document.taskItems().compactMap(\.ownerSlug).map { displayName(for: $0) }
        for name in existing where !names.contains(name) { names.append(name) }
        return names
    }

    // MARK: Ask

    /// What Ask is about: the selected text exactly as it stands on the page, or the text of a
    /// block. Nil where there is nothing to quote, and Ask then opens without a quote.
    func askQuote(blockID: UUID? = nil) -> NotesAskQuote? {
        let id = blockID ?? selectedBlockID
        guard let block = controller.document.blocks.first(where: { $0.id == id }) else { return nil }
        // The menu of a block asks about the words selected in it. A selection that goes on into the
        // next block is not what that menu stands beside.
        let isSelectedInside = controller.displayRange(for: block.id).map { range in
            let selection = controller.textView.selectedRange()
            return selection.length > 0 && selection.location >= range.location && NSMaxRange(selection) <= NSMaxRange(range)
        } ?? false
        let text = blockID == nil || isSelectedInside ? controller.selectedText ?? block.renderedText : block.renderedText
        guard !text.isBlankText else { return nil }
        let time = block.kind == .task ? block.task?.timestamp : block.chipTime
        return NotesAskQuote(text: text, time: time.map { TimeInterval($0.seconds) })
    }

    // MARK: Suggestions

    /// The text a writing skill works on: the selection, or all of a block's text on the page. The
    /// menu of a block can be open while the caret stands in another one.
    func suggestionTarget(blockID: UUID? = nil) -> (blockID: UUID, text: String, range: NSRange?)? {
        let current = controller.currentBlockRange()
        guard let id = blockID ?? current?.block.id,
              let block = controller.document.blocks.first(where: { $0.id == id }), block.kind != .divider else { return nil }
        if let current, current.block.id == id, current.selection.length > 0 {
            return (id, (block.renderedText as NSString).substring(with: current.selection), current.selection)
        }
        return (id, block.renderedText, nil)
    }

    func requestSkill(_ skill: NotesWritingSkill, blockID: UUID? = nil) {
        guard let target = suggestionTarget(blockID: blockID), !target.text.isBlankText else { return }
        // The suggestion stands under its text, which only the note in order shows. That note is
        // still where it was last read, so it goes to the text first.
        let wasGrouped = grouped
        showTasks(byOwner: false)
        if wasGrouped { controller.revealWithCard(target.blockID) }
        suggestionTask?.cancel()
        suggestionTask = Task { @MainActor in
            await suggestionModel.request(skill: skill, selection: target.text, context: "",
                                          blockID: target.blockID, range: target.range,
                                          config: config)
        }
    }

    func retrySuggestion() {
        suggestionTask?.cancel()
        suggestionTask = Task { @MainActor in await suggestionModel.retry() }
    }

    func acceptSuggestion(_ proposal: NotesSuggestionProposal) {
        if proposal.isSummaryPreview {
            _ = suggestionModel.acceptSummary()
            return
        }
        guard let blockID = proposal.blockID else { return }
        controller.acceptSuggestion(blockID: blockID, range: proposal.range, replacement: proposal.proposedText,
                                    original: proposal.originalText)
        suggestionModel.discard()
        controller.onSelectionChange?(controller.textView.selectedRange())
    }

    /// Closes the card. While the model still writes this stops it.
    func discardSuggestion() {
        suggestionModel.discard()
        suggestionTask?.cancel()
        suggestionTask = nil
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

    /// `grabY` is the middle of the grip, which stands on the first line of the dragged block.
    func updateGripDrag(blockID: UUID, translation: CGSize,
                        orderedBlocks: [NotesBlock], frames: [UUID: CGRect], grabY: CGFloat? = nil) {
        if dragPreviewBlockID != blockID { beginDrag(blockID: blockID) }
        guard let frame = frames[blockID],
              let resolution = NotesBlockDragLogic.resolve(
                draggedBlockID: blockID,
                pointerY: (grabY ?? frame.minY + rem(NotesEditorMetrics.handleRowOffset)) + translation.height,
                orderedBlocks: orderedBlocks,
                frames: frames,
                document: controller.document,
                people: people) else { return }
        updateDrag(targetBlockID: resolution.previewBlockID, assignName: resolution.assignName)
        pendingDragTarget = resolution.moveTarget
    }

    func endGripDrag(blockID: UUID, translation: CGSize,
                     orderedBlocks: [NotesBlock], frames: [UUID: CGRect], grabY: CGFloat? = nil) {
        updateGripDrag(blockID: blockID, translation: translation,
                       orderedBlocks: orderedBlocks, frames: frames, grabY: grabY)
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

    /// Switches between the note in its own order and its action items by owner.
    func showTasks(byOwner: Bool) {
        guard grouped != byOwner else { return }
        grouped = byOwner
        panel = nil
        groupedEditID = nil
        slashBlockID = nil
        hoveredBlockID = nil
        linkEntryRequested = false
        // The note stays in the window behind the grouped items, so its undo steps live on. It may
        // not go on taking the keys of a person who no longer sees it.
        let view = controller.textView
        if byOwner, view.window?.firstResponder === view { view.window?.makeFirstResponder(nil) }
    }

    /// Goes from the grouped items to a place in the note itself, ready to type.
    func editInOrder(_ blockID: UUID) {
        showTasks(byOwner: false)
        controller.textView.window?.makeFirstResponder(controller.textView)
        controller.placeCaret(inBlock: blockID)
        controller.textView.scrollRangeToVisible(controller.textView.selectedRange())
    }

    /// Puts a mark below the notes and the caret behind it, in the note where both can be seen.
    func addMark(_ prefix: String) {
        showTasks(byOwner: false)
        controller.addMark(prefix)
    }

    func toggleGroup(_ slug: String?) {
        let key = slug ?? "__unassigned__"
        if collapsedGroups.contains(key) { collapsedGroups.remove(key) } else { collapsedGroups.insert(key) }
    }

    func tasksForDisplay() -> [NotesTaskItem] {
        document.taskItems()
    }

    /// Adds an action item for one owner. By owner it opens in the group of that person, right below
    /// `taskID` or at the end, and the view stays.
    func addTask(forGroup slug: String?, after taskID: UUID? = nil) {
        let blockID = taskID ?? document.taskItems().last { $0.ownerSlug == slug }?.blockID
        guard let added = controller.addTask(after: blockID, ownerSlug: slug) else { return }
        guard grouped else { return editInOrder(added) }
        collapsedGroups.remove(slug ?? "__unassigned__")
        groupedEditID = added
    }

    // MARK: Typing by owner

    func editInGroup(_ taskID: UUID) {
        guard grouped else { return editInOrder(taskID) }
        groupedEditID = taskID
    }

    /// Ends the typing in a row, unless another row has it already.
    func leaveGroupEdit(_ taskID: UUID) {
        if groupedEditID == taskID { groupedEditID = nil }
    }

    /// Takes what stands in the row into the note. Everything typed in one visit is one undo step.
    func editTask(_ taskID: UUID, to text: String, continuesStep: Bool) {
        controller.perform(.editText(taskID, text), continuesStep: continuesStep)
    }

    /// Adds an action item at the end of the list and puts the caret in it.
    func addTaskToList() {
        guard let last = controller.addRowBlockID,
              let added = controller.addTask(after: last, ownerSlug: nil) else { return }
        editInOrder(added)
    }
}

// MARK: - 6. SWIFTUI HOST, TOOLBAR AND OVERLAYS

struct NotesBlockEditor: View {
    let markdown: String
    /// The width the page gives the editor, in window points. The zoom is already in it, so no
    /// length made from it goes through `rem` again.
    let columnWidth: CGFloat
    /// Whether the context rail beside the editor lists the chapter lines of these notes. Only then
    /// may they stay out of the text.
    let hidesChapterLines: Bool
    var handle: NotesEditorHandle?
    var people: [String] = []
    var referenceDate: Date = Date()
    var playheadSeconds: () -> Int = { 0 }
    var searchTerms: [String] = []
    var citationBlockID: UUID? = nil
    var savedStatus: NotesSavedStatus = .saved
    var isCompact: Bool = false
    /// Whether a time chip plays its source turn. False seeks it and draws no play glyph,
    /// for a page whose recording is missing and has nothing to play.
    var playsTimes = true
    /// The unzoomed room the page keeps free at the left of this column, for the block handle.
    var leadingRoom: CGFloat = NotesEditorMetrics.narrowInset
    /// The unzoomed room above the first line.
    var topGap: CGFloat = NotesEditorMetrics.documentTopGap
    var renderState: NotesEditorRenderState? = nil
    /// Set for a template layout, which the editor then shows whole, as high as its text.
    var layout: NotesLayoutDocument? = nil
    /// True while the page around the editor scrolls as a whole, and the editor shows all of its text.
    var scrollsWithPage = false
    var config: AppConfig = AppConfig()
    var onMarkdownChange: (String) -> Void = { _ in }
    var onSeek: (Int) -> Void = { _ in }
    var onAskBlock: (NotesAskQuote) -> Void = { _ in }
    var onRequestMeetingChat: () -> Void = {}
    var onOpenChat: () -> Void = {}
    /// A short word for the page's bar, such as that a link was copied.
    var onMessage: (String) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var session: NotesBlockEditorSession
    @State private var didApplyRender = false
    @State private var floatingBarWidth: CGFloat = 0
    @State private var groupedTaskFrames: [UUID: CGRect] = [:]
    /// The height of the words of each task by owner, which says how many lines they take.
    @State private var groupedTextHeights: [UUID: CGFloat] = [:]
    @State private var groupedContentHeight: CGFloat = 0
    @AppStorage(NotesTaskOrder.storageKey) private var groupsTasksByOwner = false

    init(markdown: String, columnWidth: CGFloat, hidesChapterLines: Bool, handle: NotesEditorHandle? = nil,
         people: [String] = [], referenceDate: Date = Date(),
         playheadSeconds: @escaping () -> Int = { 0 }, searchTerms: [String] = [], citationBlockID: UUID? = nil,
         savedStatus: NotesSavedStatus = .saved, topGap: CGFloat = NotesEditorMetrics.documentTopGap,
         leadingRoom: CGFloat = NotesEditorMetrics.narrowInset, isCompact: Bool = false,
         playsTimes: Bool = true,
         renderState: NotesEditorRenderState? = nil,
         layout: NotesLayoutDocument? = nil,
         scrollsWithPage: Bool = false,
         config: AppConfig = AppConfig(),
         onMarkdownChange: @escaping (String) -> Void = { _ in },
         onSeek: @escaping (Int) -> Void = { _ in },
         onAskBlock: @escaping (NotesAskQuote) -> Void = { _ in },
         onRequestMeetingChat: @escaping () -> Void = {},
         onOpenChat: @escaping () -> Void = {},
         onMessage: @escaping (String) -> Void = { _ in }) {
        self.markdown = markdown
        self.columnWidth = columnWidth
        self.hidesChapterLines = hidesChapterLines
        self.handle = handle
        self.people = people
        self.referenceDate = referenceDate
        self.playheadSeconds = playheadSeconds
        self.searchTerms = searchTerms
        self.citationBlockID = citationBlockID
        self.savedStatus = savedStatus
        self.topGap = topGap
        self.leadingRoom = leadingRoom
        self.isCompact = isCompact
        self.playsTimes = playsTimes
        self.renderState = renderState
        self.layout = layout
        self.scrollsWithPage = scrollsWithPage
        self.config = config
        self.onMarkdownChange = onMarkdownChange
        self.onSeek = onSeek
        self.onAskBlock = onAskBlock
        self.onRequestMeetingChat = onRequestMeetingChat
        self.onOpenChat = onOpenChat
        self.onMessage = onMessage
        _session = StateObject(wrappedValue: Self.makeSession(
            markdown: markdown,
            width: min(rem(NotesEditorMetrics.contentWidth), columnWidth),
            hidesChapterLines: hidesChapterLines,
            config: config,
            topGap: topGap,
            layout: layout))
    }

    private static func makeSession(markdown: String, width: CGFloat, hidesChapterLines: Bool, config: AppConfig,
                                    topGap: CGFloat, layout: NotesLayoutDocument?) -> NotesBlockEditorSession {
        let session = NotesBlockEditorSession(markdown: markdown, width: width,
                                              hidesChapterLines: hidesChapterLines, config: config, topGap: topGap)
        if let layout { session.editAsLayout(layout) }
        return session
    }

    private var compact: Bool { isCompact || columnWidth <= rem(NotesEditorMetrics.narrowContentWidth) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                editorArea
                    .frame(height: layout == nil ? nil : rem(topGap) + session.controller.documentHeight)
                    .opacity(showsGrouped ? 0 : 1)
                    .allowsHitTesting(!showsGrouped)
                    .accessibilityHidden(showsGrouped)
                    .frame(minHeight: scrollsWithPage ? rem(topGap) + session.controller.wholePageHeight : nil, alignment: .top)
                if showsGrouped { groupedTasksArea }
            }
            .frame(minHeight: scrollsWithPage && showsGrouped ? groupedContentHeight : nil, alignment: .top)
        }
        .frame(width: columnWidth, alignment: .leading)
        .overlay(alignment: .topLeading) { menus }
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
            session.onMessage = onMessage
            session.controller.searchTerms = searchTerms
            session.controller.citationBlockID = citationBlockID
            session.isNarrow = compact
            session.setHidesChapterLines(hidesChapterLines)
            // An editor that gets the keyboard is typed on in the note itself. Asked before the handle
            // passes the keyboard on, because it forgets it then.
            let takesKeyboard = handle?.bringsKeyboard == true
            handle?.show(session)
            if renderState == nil, !takesKeyboard, layout == nil {
                session.showTasks(byOwner: NotesTaskOrder.opensByOwner(
                    remembered: groupsTasksByOwner, hasTasks: !session.document.taskItems().isEmpty,
                    searchTerms: searchTerms, citationBlockID: citationBlockID))
            }
            applyRenderStateIfNeeded()
        }
        .onChange(of: scrollsWithPage, initial: true) { _, scrolls in
            session.controller.scrollsWithPage = scrolls
        }
        .onDisappear {
            // Text an input method is still composing belongs to the layout that is leaving.
            if layout != nil { session.controller.takeRemainingText() }
            if handle?.session === session { handle?.session = nil }
        }
        .onChange(of: hidesChapterLines) { _, newValue in
            session.setHidesChapterLines(newValue)
            // A pinned state counts the blocks in sight, and the page learns only after its first
            // layout whether the rail lists the chapters.
            if let renderState { apply(renderState) }
        }
        .onChange(of: markdown) { _, newValue in
            session.syncExternalMarkdown(newValue)
        }
        .onChange(of: session.document.taskItems().isEmpty) { _, isEmpty in
            // Without this a first new task would pull the note away from under the caret.
            if isEmpty { session.showTasks(byOwner: false) }
        }
        .onChange(of: people) { _, newValue in session.people = newValue }
        .onChange(of: searchTerms) { _, newValue in
            session.controller.searchTerms = newValue
            // Only the note in its own order marks what was found. The kept choice stays as it is.
            if !newValue.isEmpty { session.showTasks(byOwner: false) }
        }
        .onChange(of: citationBlockID) { _, newValue in
            session.controller.citationBlockID = newValue
            if newValue != nil { session.showTasks(byOwner: false) }
        }
        .onChange(of: config) { _, newValue in session.config = newValue }
        .onChange(of: reduceMotion) { _, newValue in session.reduceMotion = newValue }
        .onChange(of: columnWidth) { _, _ in
            session.isNarrow = compact
        }
        .onChange(of: TranscriberTheme.zoom.factor) { _, _ in
            session.controller.setWidth(session.controller.textContainer.size.width)
        }
    }

    /// Without an action item there is nothing to group, so the note itself shows.
    private var showsGrouped: Bool { session.grouped && !session.document.taskItems().isEmpty }

    /// What the owner switch does. The choice holds for every note this person opens.
    private func chooseTaskOrder(byOwner: Bool) {
        session.showTasks(byOwner: byOwner)
        if renderState == nil { groupsTasksByOwner = byOwner }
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
        apply(renderState)
    }

    private func apply(_ renderState: NotesEditorRenderState) {
        if renderState.grouped { chooseTaskOrder(byOwner: true) }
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
        }
        if let index = renderState.hoveredBlockIndex, visible.indices.contains(index) {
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
            if renderState.turnIntoOpen {
                session.runBlockMenuAction(TranscriberBlockActionMenu.turnIntoID, blockID: visible[index].id)
            }
        }
        if let index = renderState.ownerMenuIndex, visible.indices.contains(index) {
            session.openOwnerMenu(for: visible[index].id)
        }
        if let index = renderState.dueMenuIndex, visible.indices.contains(index) {
            session.openDueMenu(for: visible[index].id)
            if renderState.dueMenuMarksRemoval { session.menu.selection = NotesDueMenu.removalActionID }
        }
        if let index = renderState.groupedEditIndex, visible.indices.contains(index) {
            session.editInGroup(visible[index].id)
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
            if let url = renderState.linkURL {
                session.beginLinkEntry()
                session.linkURL = url
            }
            if renderState.overflowOpen {
                // As the bar itself does when its row of writing skills stands in the column, so
                // the panel does not repeat what the bar already shows.
                if NotesEditorLayout.showsSkillRow(columnWidth: textColumnWidth(columnWidth)) {
                    var model = toolbarModel
                    model.listsSkillsInMore = false
                    session.overflowModel = model
                }
                session.run(.moreFormatting)
            }
        }
        if let title = renderState.suggestionTitle,
           let provider = renderState.suggestionProvider {
            let blockID = renderState.suggestionBlockIndex.flatMap { visible.indices.contains($0) ? visible[$0].id : nil }
            if renderState.suggestionWaits {
                session.suggestionModel.setRenderState(.pending(skillTitle: title, providerLabel: provider), blockID: blockID)
            } else if let reason = renderState.suggestionFailure {
                session.suggestionModel.setRenderState(.failed(skillTitle: title, providerLabel: provider, message: reason), blockID: blockID)
            } else if let text = renderState.suggestionText {
                session.suggestionModel.setRenderProposal(NotesSuggestionProposal(
                    skillTitle: title, providerLabel: provider, originalText: "", proposedText: text,
                    blockID: blockID, range: nil, isSummaryPreview: false, previousNotes: nil))
            }
        }
        if renderState.scrollsToEnd {
            DispatchQueue.main.async { session.controller.scrollToEnd() }
            // Once more when the page around has given the editor its final height.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { session.controller.scrollToEnd() }
        }
        if let index = renderState.revealsBlockIndex, visible.indices.contains(index) {
            let id = visible[index].id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                // A block that is in sight with a row under it stays where the page has it.
                // An editor on a page that scrolls shows all of its rows, so only the page knows the fold.
                guard let row = session.controller.rowFrame(id), session.controller.scrollsWithPage
                    || row.maxY + rem(NotesEditorMetrics.taskRowHeight)
                        > session.controller.scrollView.contentSize.height else { return }
                session.controller.revealWithCard(id)
            }
        }
        if let index = renderState.dragBlockIndex, visible.indices.contains(index) {
            session.dragPreviewBlockID = visible[index].id
            if let targetIndex = renderState.dragTargetBlockIndex, visible.indices.contains(targetIndex) {
                session.dragTargetBlockID = visible[targetIndex].id
            }
            session.dragAssignName = renderState.dragAssignName
        }
        if let index = renderState.tableScrollIndex, visible.indices.contains(index) {
            session.setTableScrollOffset(rem(renderState.tableScrollOffset), for: visible[index].id)
        }
    }

    // MARK: Editor area

    /// The width of rows, rules and chips. The column starts on the left edge of the title.
    private func textColumnWidth(_ available: CGFloat) -> CGFloat {
        min(rem(NotesEditorMetrics.contentWidth), available)
    }

    /// The room at the left of the text for the block handle.
    private var handleMargin: CGFloat { rem(leadingRoom) }

    /// Whether the margin holds the whole handle, the same rule blockHandle draws by.
    private var showsInsertInMargin: Bool { NotesEditorLayout.showsInsertHandle(margin: handleMargin) }

    /// How far the drawn handle strip reaches left of the text.
    private var handleStripRoom: CGFloat {
        rem(showsInsertInMargin ? NotesEditorMetrics.handleOffset : NotesEditorMetrics.handleGripWidth)
    }

    private var editorArea: some View {
        GeometryReader { proxy in
            let width = textColumnWidth(proxy.size.width)
            ZStack(alignment: .topLeading) {
                if let id = session.panel?.blockID, let row = session.controller.rowFrame(id) {
                    TranscriberSelectionPlate(isSelected: true, radius: rem(NotesEditorMetrics.bubbleButtonCorner))
                        .frame(width: width, height: row.height)
                        .offset(y: row.minY)
                        .frame(width: width, height: proxy.size.height, alignment: .topLeading)
                        .clipped()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if let id = quietPlateBlockID, let row = session.controller.rowFrame(id) {
                    TranscriberSelectionPlate(isSelected: false, isHovering: true,
                                              radius: rem(NotesEditorMetrics.bubbleButtonCorner))
                        .frame(width: width, height: row.height)
                        .offset(y: row.minY)
                        .frame(width: width, height: proxy.size.height, alignment: .topLeading)
                        .clipped()
                        .accessibilityHidden(true)
                }
                NotesBlockEditorRepresentable(session: session, width: width)
                    .frame(width: width)
                if session.controller.textView.string.isEmpty, session.slashBlockID == nil {
                    // The hint stands where typed text starts. The room above the first line is
                    // the top inset of the scroll view, and the text column starts one handle
                    // margin in, so the hint takes the same frame instead of the pane corner.
                    Text(layout?.emptyHint ?? "Write a note, or type / for a list")
                        .font(TranscriberTheme.reading())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(x: handleMargin, y: rem(topGap))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                editorOverlay(width: width, height: proxy.size.height)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            // The pointer stays on its block while it goes to the handle in the margin, over the
            // whole strip that is drawn, so it never loses the block on the way to the plus.
            .contentShape(NotesPageOutset(leading: max(handleMargin, handleStripRoom)))
            .onContinuousHover { followPointer($0, over: session.blockFrames) }
        }
    }

    /// Finds the block under the pointer, also while the pointer is in the margin beside it and
    /// while it crosses the room between two blocks, where no frame holds its height.
    private func followPointer(_ phase: HoverPhase, over frames: [UUID: CGRect]) {
        guard renderState == nil, session.panel == nil, session.dragPreviewBlockID == nil else { return }
        let hovered: UUID?
        switch phase {
        case .active(let point): hovered = NotesEditorLayout.blockUnderPointer(point.y, over: frames)
        case .ended: hovered = nil
        }
        if session.hoveredBlockID != hovered { session.hoveredBlockID = hovered }
    }

    /// The block frames without the room kept below a block, so a menu opens right under its text.
    private func blockFramesToTheReader(_ geometry: NotesEditorGeometry) -> [UUID: CGRect] {
        Dictionary(uniqueKeysWithValues: geometry.frames.map { id, frame in
            let bottom = geometry.blockBottoms[id] ?? frame.maxY
            return (id, CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: max(bottom - frame.minY, 0)))
        })
    }

    /// The frames a drag draws on. The row that adds an action item belongs to no block, so a line
    /// for the drop stands above it.
    private func dragFrames(_ geometry: NotesEditorGeometry) -> [UUID: CGRect] {
        let frames = geometry.frames
        guard let id = geometry.addRowBlockID, let frame = blockFramesToTheReader(geometry)[id] else { return frames }
        return frames.merging([id: frame]) { $1 }
    }

    /// The block that shows its handle: the one whose menu is open or that is dragged, the one under
    /// the pointer, and else the one with the caret.
    private var handleBlockID: UUID? {
        if isReadOnly { return nil }
        return session.panel?.blockID ?? session.slashBlockID ?? session.dragPreviewBlockID ?? session.hoveredBlockID ?? caretBlockID
    }

    private var isReadOnly: Bool { layout?.isReadOnly == true }

    private var caretBlockID: UUID? {
        if showsGrouped { return session.groupedEditID }
        let isPinned = renderState?.selectedBlockIndex != nil || renderState?.caretBlockIndex != nil
        return (session.holdsKeyboard || isPinned) && session.selectedRange.length == 0 ? session.selectedBlockID : nil
    }

    /// The row that carries the quiet plate, the one the handle stands beside. A menu draws its own
    /// plate, and a lifted block fades its row.
    private var quietPlateBlockID: UUID? {
        guard !isReadOnly, session.panel == nil, session.slashBlockID == nil, session.dragPreviewBlockID == nil,
              session.suggestionModel.anchorBlockID == nil else { return nil }
        return session.hoveredBlockID ?? caretBlockID
    }

    /// The handle on the first line of a block. A margin too narrow for the whole strip holds the
    /// grip alone, as the last resort.
    private func blockHandle(_ block: NotesBlock, middle: CGFloat,
                             blocks: [NotesBlock], frames: [UUID: CGRect]) -> some View {
        let showsInsert = showsInsertInMargin
        let isActive = session.panel == .blockMenu(block.id) || session.dragPreviewBlockID == block.id
        return TranscriberBlockHandle(
            blockName: blockAccessibilityName(block),
            isVisible: true,
            isActive: isActive,
            showsInsert: showsInsert,
            isQuiet: !isActive && session.hoveredBlockID != block.id,
            onInsert: { session.openSlash(for: block.id) },
            onActions: { session.openBlockMenu(for: block.id) },
            onGripDragChanged: { translation in
                session.updateGripDrag(blockID: block.id, translation: translation,
                                       orderedBlocks: blocks, frames: frames, grabY: middle)
            },
            onGripDragEnded: { translation in
                session.endGripDrag(blockID: block.id, translation: translation,
                                    orderedBlocks: blocks, frames: frames, grabY: middle)
            },
            reduceMotion: reduceMotion
        )
        .offset(x: -rem(showsInsert ? NotesEditorMetrics.handleOffset : NotesEditorMetrics.handleGripWidth),
                y: middle - rem(NotesEditorMetrics.handleControlSize / 2 + NotesEditorMetrics.handlePaddingY))
    }

    private func editorOverlay(width proposedWidth: CGFloat, height: CGFloat) -> some View {
        let geometry = session.editorGeometry
        // A GeometryReader can announce a width before the text controller has measured it. Keep
        // the last complete snapshot until the controller publishes the frames made at that width.
        let width = geometry.width > 0 ? geometry.width : proposedWidth
        let blocks = session.visibleBlocks
        let frames = geometry.frames
        let numbers = NotesEditorLayout.numbers(in: blocks)
        let ruleTargets = NotesEditorLayout.ruleTargets(in: blocks)
        return ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                ForEach(blocks, id: \.id) { block in
                    if let frame = frames[block.id] {
                        blockDecorations(block: block, ruleUnder: ruleTargets[block.id] ?? block.id, number: numbers[block.id], frame: frame, width: width, clipHeight: height, geometry: geometry)
                            .transcriberPictureState(forcedControlState(of: block.id))
                            .allowsHitTesting(!isReadOnly)
                    }
                }
                if let shown = handleBlockID, let frame = frames[shown], let block = blocks.first(where: { $0.id == shown }) {
                    blockHandle(block, middle: geometry.firstLineMiddle(shown) ?? frame.midY, blocks: blocks, frames: frames)
                }
                if let top = geometry.addRowTop {
                    Button { session.addTaskToList() } label: { addTaskLabel("Add action item") }
                        .buttonStyle(.transcriber(.quiet))
                        .accessibilityLabel("Add action item")
                        .accessibilityIdentifier("notes-add-task")
                        .offset(y: top)
                }
                if let anchor = session.suggestionModel.anchorBlockID, let bottom = geometry.blockBottoms[anchor] {
                    let cardWidth = NotesEditorLayout.suggestionCardWidth(columnWidth: width)
                    suggestionCard(width: cardWidth)
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { height in
                            session.controller.setCardRoom(NotesBlockEditorController.CardRoom(blockID: anchor, height: height + 2 * TranscriberTheme.spacing8))
                        }
                        .id(anchor)
                        .offset(x: width - cardWidth, y: bottom + TranscriberTheme.spacing8)
                }
                if let dragID = session.dragPreviewBlockID, let block = blocks.first(where: { $0.id == dragID }) {
                    let toTheReader = dragFrames(geometry)
                    dragLayer(block: block, number: numbers[dragID], blocks: blocks, frames: toTheReader, width: width)
                }
            }
            .frame(width: width, height: height, alignment: .topLeading)
            // Ticks, chips and rules leave the page where its text does, and never lie over the tabs.
            // The leading room covers the whole handle strip, so no part of it is cut.
            .clipShape(NotesPageOutset(leading: max(handleMargin, handleStripRoom) + TranscriberTheme.spacing4,
                                       top: TranscriberTheme.spacing4,
                                       trailing: TranscriberTheme.spacing24))
            if let bar = floatingBarFrame(width: width, height: height) {
                floatingBar(width: width)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { floatingBarWidth = $0 }
                    // The page column can be wider than the text. The bar takes a form that fits the text.
                    .frame(width: width, alignment: .leading)
                    .offset(x: bar.minX, y: bar.minY)
                    // The bar stays in the hierarchy so the geometry change still fires, but it
                    // draws nothing until its width is measured. With a zero width the x clamp
                    // would sit it at the right edge of the prose column for its first frame.
                    .opacity(floatingBarWidth > 0 ? 1 : 0)
                    .transition(.opacity)
            }
        }
    }

    private func forcedControlState(of blockID: UUID) -> TranscriberPictureState? {
        guard let renderState, let index = session.visibleBlocks.firstIndex(where: { $0.id == blockID }),
              renderState.forcedControlIndices.contains(index) else { return nil }
        return renderState.forcedControlState
    }

    /// The bar with its row of writing skills where the column holds it, and else the bar of one row.
    @ViewBuilder
    private func floatingBar(width: CGFloat) -> some View {
        if layout == nil, NotesEditorLayout.showsSkillRow(columnWidth: width) {
            TranscriberSelectionBubble(
                model: bubbleModel,
                onBlockType: { session.openBlockTypeMenu() },
                onMark: { mark in
                    if let mark = NotesToolbarMark(rawValue: mark.rawValue) { session.run(.mark(mark)) }
                },
                onAsk: { session.run(.ask) },
                onSkill: { session.run($0) },
                onList: { session.run(.insertBlock($0)) },
                onMore: {
                    var model = toolbarModel
                    model.listsSkillsInMore = false
                    session.overflowModel = model
                    session.run(.moreFormatting)
                })
        } else {
            TranscriberNotesToolbar(model: toolbarModel, onMore: { session.overflowModel = $0 }, onCommand: session.run)
        }
    }

    private var bubbleModel: SelectionBubbleModel {
        var model = session.selectionBubbleModel
        model.isVisible = true
        if let pinned = renderState?.toolbarBlockType { model.blockType = pinned }
        return model
    }

    /// Where the floating formatting bar sits: just above the selection, or just below it when the
    /// page's top edge leaves no room, and never past either side of the text column. Nil while
    /// no text is selected, so a caret alone or empty notes draw no bar at all.
    private func floatingBarFrame(width: CGFloat, height: CGFloat) -> CGRect? {
        guard !isReadOnly, let anchor = selectionFrame, session.slashBlockID == nil,
              !session.linkEntryRequested else { return nil }
        switch session.panel {
        case nil, .overflow?, .blockType?: break
        default: return nil
        }
        let barHeight = layout == nil && NotesEditorLayout.showsSkillRow(columnWidth: width)
            ? NotesEditorMetrics.selectionBubbleHeight : NotesEditorMetrics.toolbarHeight
        let x = min(max(anchor.minX, 0), max(width - floatingBarWidth, 0))
        // A template layout is only as high as its text and clips nothing, so its bar may reach past it.
        // The room above the first line stands inside the scroll view now, so the top of the pane
        // is the edge the bar stays under and no gap is kept above it.
        let y = NotesEditorLayout.barTop(selection: anchor, topGap: 0, height: barHeight,
                                         pageHeight: layout == nil ? height : nil, nextRow: lineUnder(anchor))
        return CGRect(x: x, y: y, width: floatingBarWidth, height: rem(barHeight))
    }

    private func lineUnder(_ selection: CGRect) -> CGRect? {
        let written = session.visibleBlocks.filter { !$0.renderedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return NotesEditorLayout.lineUnder(selection, blocks: written.compactMap { session.blockFrames[$0.id] })
    }

    /// The selected words on the page, or their block before the text view stands in a window.
    private var selectionFrame: CGRect? {
        guard session.selectedRange.length > 0, let selected = session.selectedBlockID else { return nil }
        return session.controller.selectionRect ?? session.blockFrames[selected]
    }

    /// The one suggestion card, waiting, failed or with its proposal. The page keeps its room free.
    @ViewBuilder
    private func suggestionCard(width: CGFloat) -> some View {
        switch session.suggestionModel.state {
        case .proposed(let proposal):
            NotesSuggestionCard(skillTitle: proposal.skillTitle, providerLabel: proposal.providerLabel,
                                proposedText: proposal.proposedText, width: width,
                                onAccept: { session.acceptSuggestion(proposal) },
                                onDiscard: { session.discardSuggestion() })
        case .pending(let title, let provider):
            NotesSuggestionCard(skillTitle: title, providerLabel: provider, isPending: true, width: width,
                                onAccept: {}, onDiscard: { session.discardSuggestion() })
        case .failed(let title, let provider, let message):
            NotesSuggestionCard(skillTitle: title, providerLabel: provider, errorMessage: message, width: width,
                                onAccept: {}, onDiscard: { session.discardSuggestion() },
                                onRetry: { session.retrySuggestion() })
        case .idle:
            EmptyView()
        }
    }

    private func decorationInput(for block: NotesBlock, number: Int?,
                                 geometry: NotesEditorGeometry) -> NotesBlockDecorationInput {
        let metadata = block.task
        let timestamp = block.kind == .task ? metadata?.timestamp : block.chipTime
        return NotesBlockDecorationInput(
            blockID: block.id,
            kind: block.kind,
            task: metadata,
            number: number,
            isChecked: metadata?.isChecked ?? false,
            ownerDisplayName: metadata?.ownerSlug.map { session.displayName(for: $0) },
            dueLabel: TranscriberActionItemRowLogic.dueLabel(
                isoDate: metadata?.dueDate, reference: session.referenceDate),
            timestamp: timestamp,
            reservesTime: geometry.tasksHaveTime,
            playsTimes: playsTimes,
            isReadOnly: isReadOnly,
            forcedPictureState: forcedControlState(of: block.id),
            zoomFactor: geometry.scale)
    }

    private var decorationActions: NotesBlockDecorationActions {
        let session = self.session
        return NotesBlockDecorationActions(
            toggleTask: { id in session.controller.toggleTask(blockID: id) },
            openOwner: { id in session.openOwnerMenu(for: id) },
            openDue: { id in session.openDueMenu(for: id) },
            seek: { id in session.seekTime(for: id) })
    }

    @ViewBuilder
    private func blockDecorations(block: NotesBlock, ruleUnder: UUID, number: Int?, frame: CGRect, width: CGFloat,
                                  clipHeight: CGFloat, geometry: NotesEditorGeometry) -> some View {
        let line = geometry.firstLines[block.id]
        let middle = line?.middle ?? frame.midY
        let text = geometry.textBoxes[block.id] ?? frame
        let input = decorationInput(for: block, number: number, geometry: geometry)
        let actions = decorationActions
        if case .task = block.kind, let metadata = block.task {
            let controlMiddle = geometry.pairMiddles[block.id] ?? middle
            NotesBlockDecorationView(part: .taskCheckbox, input: input, actions: actions)
                .equatable()
                .offset(x: -rem(NotesEditorMetrics.taskCheckboxTapSize - NotesEditorMetrics.taskCheckboxSize) / 2,
                        y: controlMiddle - rem(NotesEditorMetrics.taskCheckboxTapSize) / 2)
            // A task of a template has no owner or date to assign, so its empty chips stay away.
            if layout != nil, metadata.ownerSlug == nil, metadata.dueDate == nil, metadata.timestamp == nil {
                EmptyView()
            } else if geometry.chipPlacement == .trailing {
                NotesBlockDecorationView(part: .taskChips, input: input, actions: actions)
                    .equatable()
                    .frame(width: width, alignment: .trailing)
                    .offset(y: controlMiddle - rem(NotesEditorMetrics.chipHeight) / 2)
            } else {
                NotesBlockDecorationView(part: .taskChips, input: input, actions: actions)
                    .equatable()
                    .frame(width: max(width - rem(NotesEditorMetrics.taskTextInset), 0), alignment: .leading)
                    .offset(x: rem(NotesEditorMetrics.taskTextInset), y: text.maxY + TranscriberTheme.spacing8)
            }
            rowRule(under: block.id, width: width, clipHeight: clipHeight, geometry: geometry, input: input, actions: actions)
        } else if case .bulletedList = block.kind {
            NotesBlockDecorationView(part: .bullet, input: input, actions: actions)
                .equatable()
                .offset(y: line.map { $0.baseline - AppFonts.font(size: TranscriberTheme.textSize(NotesEditorMetrics.bodySize)).ascender } ?? frame.minY)
                .allowsHitTesting(false)
        } else if case .numberedList = block.kind {
            NotesBlockDecorationView(part: .decisionNumber, input: input, actions: actions)
                .equatable()
                .offset(y: middle - rem(NotesEditorMetrics.taskCheckboxSize) / 2)
                .allowsHitTesting(false)
            if input.timestamp != nil {
                NotesBlockDecorationView(part: .decisionTime, input: input, actions: actions)
                    .equatable()
                    .frame(width: width, alignment: .trailing)
                    .offset(y: middle - rem(NotesEditorMetrics.chipHeight) / 2)
            }
            // Lines indented under the item belong to it, so its rule stands under the last of them.
            rowRule(under: ruleUnder, width: width, clipHeight: clipHeight, geometry: geometry, input: input, actions: actions)
        } else if case .heading = block.kind {
            if block.id == geometry.taskHeadingID {
                let isBelow = geometry.taskHeadingAccessoryBelow
                taskHeadingAccessory(isGrouped: false)
                    .frame(width: width, height: rem(NotesEditorMetrics.chipHeight), alignment: isBelow ? .leading : .trailing)
                    .offset(y: isBelow ? text.maxY + TranscriberTheme.spacing8 : middle - rem(NotesEditorMetrics.chipHeight) / 2)
            }
        } else if block.kind == .divider {
            NotesBlockDecorationView(part: .divider, input: input, actions: actions)
                .equatable()
                .frame(width: width, height: TranscriberTheme.hairline)
                .offset(x: 0, y: text.midY)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else if block.kind == .toggle {
            // The body always shows below the summary, so the caret points down.
            TranscriberIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .offset(x: 0, y: middle - rem(NotesEditorMetrics.dueChipGlyphSize) / 2)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else if geometry.drawnBlockIDs.contains(block.id) {
            drawnBlock(block, width: width)
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { height in
                    session.controller.setDrawnHeight(height, for: block.id)
                }
                .frame(width: width, alignment: .topLeading)
                .offset(y: text.minY)
                // The source lies under it with the same height, so a click, a drag and the scroll
                // wheel go to the line they point at, as in any other block.
                .allowsHitTesting(false)
                // VoiceOver reads the same words in the text of the page.
                .accessibilityHidden(true)
        }
    }

    /// The tick of a task, centred on `middle`. The box itself starts at the text column's left edge,
    /// the click area reaches past it.
    private func taskCheckbox(blockID: UUID, isChecked: Bool, middle: CGFloat) -> some View {
        Button {
            session.controller.toggleTask(blockID: blockID)
        } label: {
            NotesTickFace(isOn: isChecked)
                .frame(width: rem(NotesEditorMetrics.taskCheckboxTapSize),
                       height: rem(NotesEditorMetrics.taskCheckboxTapSize))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help(isChecked ? "Mark as not done" : "Mark as done")
        .accessibilityLabel(isChecked ? "Mark as not done" : "Mark as done")
        .offset(x: -rem(NotesEditorMetrics.taskCheckboxTapSize - NotesEditorMetrics.taskCheckboxSize) / 2,
                y: middle - rem(NotesEditorMetrics.taskCheckboxTapSize) / 2)
    }

    /// The number of a decision, in the column where the tasks have their tick.
    private func decisionNumber(_ number: Int?, middle: CGFloat) -> some View {
        NotesListSign(mark: .number(number ?? 1))
            .frame(height: rem(NotesEditorMetrics.taskCheckboxSize))
            .offset(y: middle - rem(NotesEditorMetrics.taskCheckboxSize) / 2)
            .allowsHitTesting(false)
    }

    /// The quiet row that adds an action item, in the note's own order and under each owner. Its plus
    /// stands in the column of the ticks, and its words on their text line.
    private func addTaskLabel(_ title: String) -> some View {
        HStack(spacing: 0) {
            TranscriberIcon(.plus, size: rem(NotesEditorMetrics.taskCheckboxSize))
                .offset(x: -rem(NotesEditorMetrics.tickGlyphInset))
                .frame(width: rem(NotesEditorMetrics.taskTextInset), alignment: .leading)
            Text(title)
                .font(TranscriberTheme.font(size: NotesEditorMetrics.groupAddRowFontSize))
        }
        .padding(.trailing, TranscriberTheme.spacing8)
        .foregroundStyle(TranscriberTheme.textTertiary)
        .frame(height: rem(NotesEditorMetrics.groupAddRowHeight))
        .contentShape(Rectangle())
    }

    /// Whether the rule under a row stands in the visible clip. A row scrolled out at the top
    /// keeps no rule in the pane, or its hairline would stand alone above the next row while
    /// its tick, words and chips are out of sight. A row drawn in the clip keeps its rule.
    static func rowRuleIsVisible(frame: CGRect?, bottom: CGFloat?, clipHeight: CGFloat) -> Bool {
        guard let bottom, bottom > 0 else { return false }
        guard frame.map({ $0.maxY > 0 && $0.minY < clipHeight }) ?? true else { return false }
        return bottom - TranscriberTheme.hairline < clipHeight
    }

    /// The rule under a task or a decision, across the whole text column. Its visibility and
    /// position remain outside the equatable content.
    @ViewBuilder
    private func rowRule(under blockID: UUID, width: CGFloat, clipHeight: CGFloat,
                         geometry: NotesEditorGeometry, input: NotesBlockDecorationInput,
                         actions: NotesBlockDecorationActions) -> some View {
        let bottom = geometry.blockBottoms[blockID]
        if Self.rowRuleIsVisible(frame: geometry.frames[blockID], bottom: bottom,
                                 clipHeight: clipHeight), let bottom {
            NotesBlockDecorationView(part: .rule, input: input, actions: actions)
                .equatable()
                .frame(width: width, height: TranscriberTheme.hairline)
                .offset(x: 0, y: bottom - TranscriberTheme.hairline)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            EmptyView()
        }
    }

    private func taskChips(block: NotesBlock, metadata: NotesTaskMetadata) -> some View {
        TranscriberTaskChips(owner: metadata.ownerSlug.map { session.displayName(for: $0) },
                             due: TranscriberActionItemRowLogic.dueLabel(isoDate: metadata.dueDate, reference: session.referenceDate),
                             timestamp: metadata.timestamp?.display,
                             isDone: metadata.isChecked,
                             onOwner: { session.openOwnerMenu(for: block.id) },
                             onDue: { session.openDueMenu(for: block.id) },
                             onTimestamp: { if let seconds = metadata.timestamp?.seconds { session.onSeek(seconds) } },
                             reservesTime: session.controller.tasksHaveTime,
                             playsTimes: playsTimes)
    }

    /// The switch between the note's own order and its owners, the done count and its meter, which
    /// ends on the right edge of the column. The switch keeps its width, so nothing moves on a click.
    private func taskHeadingAccessory(isGrouped: Bool) -> some View {
        let progress = session.document.taskProgress()
        return HStack(spacing: TranscriberTheme.spacing8) {
            Button { chooseTaskOrder(byOwner: !isGrouped) } label: {
                TranscriberButtonLabel(isGrouped ? NotesTaskOrder.inOrderTitle : NotesTaskOrder.byOwnerTitle, size: .compact)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: NotesEditorLayout.taskOrderButtonWidth())
                    .frame(minHeight: rem(NotesEditorMetrics.handleGripWidth))
            }
            .buttonStyle(.transcriber(.quiet, size: .compact))
            .help(isGrouped ? "Show the action items in the order of the note" : "Group the action items by owner")
            .accessibilityIdentifier("notes-task-order")
            Text(progress.label)
                .font(TranscriberTheme.font(size: NotesEditorMetrics.completionCountSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
            ProgressMeter(fraction: progress.fraction)
        }
        .fixedSize()
    }

    /// Markdown the editor does not edit in place, drawn as the rest of the app draws it.
    private func drawnMarkdown(_ markdown: String) -> some View {
        TranscriberMarkdownResponse(markdown, inlineContent: drawnPlaceholders)
            .font(TranscriberTheme.reading())
            .foregroundStyle(TranscriberTheme.textReading)
            .chatTheme(TranscriberTheme.metrics.chatElements)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// The table a drawn table block holds, parsed from its source as the shared renderer parses it.
    private func drawnTable(_ block: NotesBlock) -> TranscriberMarkdownTable? {
        for located in TranscriberMarkdownLayout.cachedBlocks(block.sourceLines) {
            if case .table(let table) = located.block { return table }
        }
        return nil
    }

    /// In a template layout a drawn block shows its placeholders as chips. Notes draw as they are.
    private var drawnPlaceholders: ((String) -> AttributedString)? {
        guard layout != nil else { return nil }
        return { TemplateLayoutText.chipped(MeetingNotesView.inline($0)) }
    }

    /// A drawn block at its own depth. A list indented under an item draws with the rows of the
    /// note, so a nested task has the square tick and the chips of every other task. It is only read
    /// here, and the caret shows its source.
    @ViewBuilder
    private func drawnBlock(_ block: NotesBlock, width: CGFloat) -> some View {
        if block.kind == .opaque(.table), let table = drawnTable(block) {
            NotesDrawnTableBlock(table: table, width: width,
                                 offset: session.tableScrollOffsets[block.id] ?? 0,
                                 inlineContent: drawnPlaceholders,
                                 onNaturalWidth: { session.setTableNaturalWidth($0, for: block.id) })
                .font(TranscriberTheme.reading())
                .foregroundStyle(TranscriberTheme.textReading)
                .chatTheme(TranscriberTheme.metrics.chatElements)
        } else if block.kind == .opaque(.nestedList), let items = NotesNestedList.items(in: block.sourceLines) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    nestedRow(item, width: width)
                }
            }
        } else {
            let isIndented = block.source.first == " " || block.source.first == "\t"
            drawnMarkdown(block.sourceLines)
                .padding(.leading, isIndented ? rem(NotesEditorMetrics.taskTextInset) : 0)
        }
    }

    @ViewBuilder
    private func nestedRow(_ item: NotesNestedList.Item, width: CGFloat) -> some View {
        let column = NotesListSign.column
        let indent = CGFloat(item.depth) * column
        let words = Text(drawnPlaceholders?(item.text) ?? MeetingNotesView.inline(item.text))
            .lineSpacing(rem(NotesEditorMetrics.bodyLineSpacing))
        switch item.mark {
        case .bullet:
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                NotesListSign(mark: .bullet)
                words
                    .foregroundStyle(TranscriberTheme.textReading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(TranscriberTheme.reading())
            .padding(.leading, indent)
            .padding(.vertical, rem(NotesEditorMetrics.listGap) / 2)
        case .number, .task:
            let task: NotesTaskMetadata? = if case .task(let metadata) = item.mark { metadata } else { nil }
            let isDone = task?.isChecked == true
            let chips = task.map { metadata in
                TranscriberTaskChips(owner: metadata.ownerSlug.map { session.displayName(for: $0) },
                                     due: TranscriberActionItemRowLogic.dueLabel(isoDate: metadata.dueDate, reference: session.referenceDate),
                                     timestamp: metadata.timestamp?.display, isDone: metadata.isChecked,
                                     reservesTime: session.controller.tasksHaveTime,
                                     playsTimes: playsTimes)
            }
            let chipsBelow = task.map {
                NotesEditorLayout.chipPlacement(columnWidth: width - indent, times: [$0.timestamp?.display]) == .below
            } ?? false
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                HStack(spacing: 0) {
                    if case .number(let value) = item.mark {
                        NotesListSign(mark: .number(value))
                    } else {
                        NotesTickFace(isOn: isDone)
                            .frame(width: column, alignment: .leading)
                    }
                    words
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.taskTextSize))
                        .strikethrough(isDone, color: TranscriberTheme.textSecondary)
                        .foregroundStyle(isDone ? TranscriberTheme.textSecondary : TranscriberTheme.textRow)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let chips, !chipsBelow { chips.padding(.leading, TranscriberTheme.spacing12).layoutPriority(1) }
                }
                if let chips, chipsBelow { chips.padding(.leading, column) }
            }
            .padding(.leading, indent)
            .padding(.vertical, TranscriberTheme.spacing6)
            .frame(minHeight: rem(NotesEditorMetrics.taskRowHeight))
            .overlay(alignment: .bottom) { listRule }
        }
    }

    private func blockAccessibilityName(_ block: NotesBlock) -> String {
        let text = block.renderedText.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? block.kind.identifier : String(text.prefix(32))
    }

    /// A block on its way to another place: its row fades, a line with a dot shows where it lands, and
    /// the lifted card hangs tilted just under that line, inside the text column, so the whole line
    /// stays in sight. The card is painted on top of the rows below. In order and by owner look alike.
    private func dragLayer(block: NotesBlock, number: Int?, blocks: [NotesBlock], frames: [UUID: CGRect], width: CGFloat) -> some View {
        let source = frames[block.id] ?? .zero
        let target = session.dragTargetBlockID.flatMap { frames[$0]?.maxY }
            ?? blocks.lazy.compactMap { frames[$0.id]?.minY }.first ?? source.maxY
        let cardTop = target + rem(NotesEditorMetrics.dragPreviewDrop)
        let inset = rem(NotesEditorMetrics.dragPreviewInset)
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(TranscriberTheme.backgroundBase.opacity(1 - NotesEditorMetrics.dragSourceOpacity))
                .frame(width: width, height: source.height)
                .offset(y: source.minY)
            Rectangle()
                .fill(TranscriberTheme.textPrimary)
                .frame(width: width, height: rem(NotesEditorMetrics.dropIndicatorHeight))
                .offset(y: target)
            Circle()
                .fill(TranscriberTheme.textPrimary)
                .frame(width: rem(NotesEditorMetrics.dropDotSize), height: rem(NotesEditorMetrics.dropDotSize))
                .offset(x: -rem(NotesEditorMetrics.dropDotSize / 2),
                        y: target - rem((NotesEditorMetrics.dropDotSize - NotesEditorMetrics.dropIndicatorHeight) / 2))
            // One stack, so the label stands under the card at any height of it.
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                dragPreviewCard(block: block, number: number, width: NotesEditorLayout.dragCardWidth(columnWidth: width))
                    .rotationEffect(.degrees(-NotesBlockMotion.dragTilt(reduceMotion: reduceMotion)))
                if let name = session.dragAssignName { assignLabel(name) }
            }
            .offset(x: inset, y: cardTop)
        }
        .allowsHitTesting(false)
    }

    private func assignLabel(_ name: String) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            TranscriberStoredIcon(symbol: "arrow.turn.down.right", size: rem(NotesEditorMetrics.dueChipGlyphSize))
            Text("Assign to \(name)")
                .font(TranscriberTheme.font(size: NotesEditorMetrics.assignPillFontSize, weight: .medium))
                .lineLimit(1)
        }
        .foregroundStyle(TranscriberTheme.onAccent)
        .padding(.horizontal, rem(NotesEditorMetrics.assignPillPaddingX))
        .frame(height: rem(NotesEditorMetrics.assignPillHeight))
        .background(TranscriberTheme.accent, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.assignPillCorner)))
        .padding(.leading, TranscriberTheme.spacing8)
    }

    private func dragPreviewCard(block: NotesBlock, number: Int?, width: CGFloat) -> some View {
        HStack(spacing: 0) {
            dragSign(block, number: number)
            Text(block.renderedText)
                .font(TranscriberTheme.font(size: NotesEditorMetrics.taskTextSize))
                .foregroundStyle(block.task?.isChecked == true ? TranscriberTheme.textSecondary : TranscriberTheme.textRow)
                .strikethrough(block.task?.isChecked == true, color: TranscriberTheme.textSecondary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            // Where the chips stand below the words there is no room for them on the card either.
            if let metadata = block.task, session.controller.chipPlacement == .trailing,
               metadata.ownerSlug != nil || metadata.dueDate != nil || metadata.timestamp != nil || session.dragAssignName != nil {
                TranscriberTaskChips(owner: session.dragAssignName ?? metadata.ownerSlug.map { session.displayName(for: $0) },
                                     due: TranscriberActionItemRowLogic.dueLabel(isoDate: metadata.dueDate, reference: session.referenceDate),
                                     timestamp: metadata.timestamp?.display, isDone: metadata.isChecked,
                                     onTimestamp: {}, reservesTime: false, playsTimes: playsTimes)
                    .padding(.leading, TranscriberTheme.spacing12)
                    .layoutPriority(1)
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing12)
        .frame(width: width, height: rem(NotesEditorMetrics.taskRowHeight + NotesEditorMetrics.dragPreviewPaddingY))
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dragPreviewCorner)))
        .overlay {
            RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.dragPreviewCorner))
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .transcriberElevation(.floating)
    }

    /// The sign a block has in the note: its own tick, its number or its bullet. Running text has none.
    @ViewBuilder
    private func dragSign(_ block: NotesBlock, number: Int?) -> some View {
        switch block.kind {
        case .task:
            NotesTickFace(isOn: block.task?.isChecked == true)
                .frame(width: NotesListSign.column, alignment: .leading)
        case .numberedList:
            NotesListSign(mark: .number(number ?? 1))
        case .bulletedList:
            NotesListSign(mark: .bullet)
        default:
            EmptyView()
        }
    }

    // MARK: Menus

    /// Every menu of the note, drawn over the whole window and not inside the note, which is often
    /// lower than a menu. The shared panel finds the side with room, holds the keys and closes on a
    /// click outside.
    private var menus: some View {
        GeometryReader { editor in
            let surface = menuSurface(editor)
            let width = textColumnWidth(editor.size.width)
            menu(in: surface, width: width, height: editor.size.height)
                .frame(width: surface.width, height: surface.height, alignment: .topLeading)
                .offset(x: surface.minX, y: surface.minY)
        }
        .allowsHitTesting(session.panel != nil || session.slashBlockID != nil || session.linkEntryRequested)
    }

    /// The window around the editor, in the editor's own points. Before the editor stands in a window
    /// it is the editor itself.
    private func menuSurface(_ editor: GeometryProxy) -> CGRect {
        let own = editor.frame(in: .global)
        if let area = layout?.menuArea, !area.isEmpty { return area.offsetBy(dx: -own.minX, dy: -own.minY) }
        guard let window = session.controller.textView.window?.contentView?.bounds.size,
              window.width >= own.width, window.height >= own.height else { return CGRect(origin: .zero, size: editor.size) }
        return CGRect(x: -own.minX, y: -own.minY, width: window.width, height: window.height)
    }

    @ViewBuilder
    private func menu(in surface: CGRect, width: CGFloat, height: CGFloat) -> some View {
        // A place on the text page, as a place on the surface of the menus. The block frames already
        // stand in the page, with the room above the first line inside the scroll view.
        let placed: (CGRect) -> CGRect = { $0.offsetBy(dx: -surface.minX, dy: -surface.minY) }
        if let blockID = session.slashBlockID {
            if let row = menuRow(blockID, height: height) {
                slashMenu(blockID: blockID, anchor: placed(row), surfaceWidth: surface.width)
            }
        } else if session.linkEntryRequested, session.panel == nil {
            let anchor = selectionFrame ?? .zero
            linkMenu(anchor: placed(CGRect(x: min(anchor.minX, max(width - rem(NotesEditorMetrics.blockMenuWidth), 0)),
                                           y: anchor.minY, width: anchor.width, height: anchor.height)))
        } else {
            switch session.panel {
            case .blockMenu(let blockID)?:
                if let row = menuRow(blockID, height: height) {
                    let margin = min(handleMargin, TranscriberTheme.spacing24)
                    // From the handle to the end of the row, so a menu beside it covers no chip.
                    blockMenu(blockID: blockID, anchor: placed(CGRect(x: -margin, y: row.minY, width: row.width + margin, height: row.height)),
                              room: width + margin)
                }
            case .owner(let blockID)?:
                if let row = menuRow(blockID, height: height) {
                    ownerMenu(blockID: blockID, anchor: placed(chipFrame(isDue: false, row: row, width: width)))
                }
            case .due(let blockID)?:
                if let row = menuRow(blockID, height: height) {
                    dueMenu(blockID: blockID, anchor: placed(chipFrame(isDue: true, row: row, width: width)))
                }
            case .overflow?:
                overflowMenu(anchor: placed(barMenuAnchor(width: width, height: height)))
            case .blockType?:
                blockTypeMenu(anchor: placed(barMenuAnchor(width: width, height: height)))
            case nil:
                EmptyView()
            }
        }
    }

    /// The part of a row that is in sight, which its menu stands under or over.
    private func menuRow(_ blockID: UUID, height: CGFloat) -> CGRect? {
        guard let row = showsGrouped ? groupedTaskFrames[blockID] : session.controller.rowFrame(blockID) else { return nil }
        let top = min(max(row.minY, 0), height)
        return CGRect(x: 0, y: top, width: row.width, height: max(min(row.maxY, height) - top, 0))
    }

    /// The owner chip or the due chip of a task, over the height of its row.
    private func chipFrame(isDue: Bool, row: CGRect, width: CGFloat) -> CGRect {
        let controller = session.controller
        let start = controller.chipPlacement == .trailing
            ? width - NotesEditorLayout.taskChipsWidth(time: nil, reservesTime: controller.tasksHaveTime)
            : rem(NotesEditorMetrics.taskTextInset)
        let past = isDue ? rem(NotesEditorMetrics.taskOwnerChipWidth + NotesEditorMetrics.taskRowGap) : 0
        let chip = rem(isDue ? NotesEditorMetrics.taskDueChipWidth : NotesEditorMetrics.taskOwnerChipWidth)
        return CGRect(x: start + past, y: row.minY, width: chip, height: row.height)
    }

    /// The bar and the selected words together, so a menu of the bar covers neither. Without a
    /// selection the menu belongs to the block with the caret.
    private func barMenuAnchor(width: CGFloat, height: CGFloat) -> CGRect {
        guard let bar = floatingBarFrame(width: width, height: height), let selection = selectionFrame else {
            return session.selectedBlockID.flatMap { menuRow($0, height: height) } ?? .zero
        }
        let top = min(bar.minY, selection.minY)
        return CGRect(x: bar.minX, y: top, width: bar.width, height: min(max(bar.maxY, selection.maxY), max(height, bar.maxY)) - top)
    }

    /// Runs a row of the open menu. A row with a page opens it, and any other closes the menu first.
    private func choose(_ action: TranscriberAction, root: [TranscriberActionSection]) {
        var state = session.menu
        let section = state.visibleSections(root: root).first { section in section.actions.contains { $0.id == action.id } }
        let chosen = state.choose(action, in: section)
        session.menu = state
        chosen?.perform()
    }

    /// Gives a key to the open menu.
    private func answer(_ command: TranscriberListCommand, root: [TranscriberActionSection]) -> Bool {
        var state = session.menu
        let outcome = state.handle(command, root: root)
        session.menu = state
        switch outcome {
        case .ignored: return false
        case .used: return true
        case .run(let action): action.perform()
        case .alternate(let alternate): alternate.perform()
        }
        return true
    }

    /// The menu of a block. Turn into opens beside it where the column holds both, and in its place
    /// elsewhere.
    private func blockMenu(blockID: UUID, anchor: CGRect, room: CGFloat) -> some View {
        let root = session.blockMenuSections(for: blockID, insertsBelow: !showsInsertInMargin)
        let both = TranscriberBlockActionMenu.width + NotesEditorMetrics.bubbleGap + TranscriberBlockActionMenu.turnIntoPanelWidth
        let holdsBoth = room >= rem(both)
        let isBeside = holdsBoth && session.menu.pages.first?.title == NotesBlockEditorSession.turnIntoTitle
        let state = session.menu
        let step = TranscriberTheme.spacing24
        let wanted = TranscriberMenuPanelLayout.estimatedHeight(sections: root, variant: .listWithField, roomCap: TranscriberPagePanelLayout.tallest)
        let wantedBeside = TranscriberMenuPanelLayout.estimatedHeight(
            sections: [TranscriberBlockActionMenu.turnIntoSection()], variant: .list,
            pageTitle: NotesBlockEditorSession.turnIntoTitle, roomCap: TranscriberPagePanelLayout.tallest) + step / rem(1)
        return TranscriberPagePanel(
            anchor: anchor, width: isBeside ? both : TranscriberBlockActionMenu.width,
            wantedHeight: holdsBoth ? max(wanted, wantedBeside) : wanted,
            takesSideArrows: state.query.isEmpty, takesDelete: state.query.isEmpty && state.pages.isEmpty,
            keepsTriggerClear: true,
            onKey: { answer($0, root: root) }, onDismiss: { session.closeMenus() }
        ) { maximumHeight in
            HStack(alignment: .top, spacing: rem(NotesEditorMetrics.bubbleGap)) {
                TranscriberActionPanel(
                    pageTitle: isBeside ? nil : state.pageTitle,
                    sections: isBeside ? root : state.visibleSections(root: root),
                    selectedID: isBeside ? TranscriberBlockActionMenu.turnIntoID : state.selectedID(root: root),
                    query: $session.menu.query,
                    placeholder: TranscriberBlockActionMenu.searchPlaceholder,
                    pagePlaceholder: TranscriberBlockActionMenu.searchPlaceholder,
                    // Beside its submenu only the submenu row runs on Return, so only it wears the hint.
                    showsRowReturnHint: !isBeside,
                    width: TranscriberBlockActionMenu.width,
                    queryLabel: TranscriberBlockActionMenu.searchPlaceholder,
                    onBack: { session.menu.back() },
                    maximumHeight: maximumHeight,
                    onHover: { if !isBeside { session.menu.selection = $0 } },
                    listedSections: isBeside ? root : state.currentSections(root: root),
                    onRun: { action in
                        // A press on the first list leaves the page beside it.
                        if isBeside { session.menu.pages = [] }
                        choose(action, root: root)
                    })
                if isBeside {
                    TranscriberActionPanel(
                        pageTitle: state.pageTitle,
                        sections: state.visibleSections(root: root),
                        selectedID: state.selectedID(root: root),
                        query: .constant(""),
                        width: TranscriberBlockActionMenu.turnIntoPanelWidth,
                        queryLabel: NotesBlockEditorSession.turnIntoTitle,
                        emptyMessage: "No matching types",
                        showsFilterField: false,
                        onBack: { session.menu.back() },
                        maximumHeight: max(maximumHeight - step / rem(1), 0),
                        onHover: { session.menu.selection = $0 },
                        listedSections: state.currentSections(root: root),
                        onRun: { choose($0, root: root) })
                    .padding(.top, step)
                }
            }
        }
        .onChange(of: state.query) { _, _ in session.menu.selection = nil }
        .id(blockID)
    }

    private func slashMenu(blockID: UUID, anchor: CGRect, surfaceWidth: CGFloat) -> some View {
        // The menu lies over the window, not inside the note, so the window and not the text column
        // limits its width.
        let room = surfaceWidth / rem(1) - 2 * TranscriberPagePanelLayout.margin
        let panelWidth = min(TranscriberSlashInserterModel.width, room)
        let columns = NotesEditorLayout.slashColumns(session.slashColumns, panelWidth: panelWidth)
        let wanted = columns.map { column in
            TranscriberMenuPanelLayout.estimatedHeight(sections: column, variant: .listWithField, roomCap: TranscriberPagePanelLayout.tallest)
        }.max() ?? 0
        return TranscriberPagePanel(
            anchor: anchor, width: panelWidth, wantedHeight: wanted,
            hasField: !session.isSlashTyped, keepsTextFocus: session.isSlashTyped, keepsTriggerClear: true,
            onKey: { command in
                switch command {
                case .moveUp, .shortcut(.upArrow): session.moveSlashSelection(by: -1)
                case .moveDown, .shortcut(.downArrow): session.moveSlashSelection(by: 1)
                case .activate, .shortcut(.returnKey): session.runSelectedSlashAction()
                case .escape: session.closeSlash()
                default: return false
                }
                return true
            },
            onDismiss: { session.closeSlash() }
        ) { maximumHeight in
            TranscriberActionPanel(
                sections: [],
                selectedID: session.slashSelectedID,
                query: $session.slashQuery,
                placeholder: TranscriberSlashInserterModel.searchPlaceholder,
                width: panelWidth,
                queryLabel: "Search blocks",
                emptyMessage: "No matching blocks",
                focusesFilterField: !session.isSlashTyped,
                columnSections: columns,
                maximumHeight: maximumHeight,
                onHover: { session.markSlashRow($0) },
                onRun: { session.runSlashAction($0) }
            )
        }
        // A menu that opens for another line starts anew, with the keyboard where it belongs.
        .id("\(blockID) \(session.isSlashTyped)")
    }

    private func overflowMenu(anchor: CGRect) -> some View {
        let model = session.overflowModel ?? session.toolbarModel(compact: true)
        let sections = model.overflowSections.map { section in
            var section = section
            section.actions = section.actions.map { row in
                var row = row
                let command = model.overflowCommands.first { NotesToolbarModel.overflowID($0) == row.id }
                row.perform = { if let command { session.run(command) } }
                return row
            }
            return section
        }
        return TranscriberPageMenu(anchor: anchor, sections: sections, state: $session.menu,
                                   width: NotesEditorMetrics.formattingMenuWidth,
                                   queryLabel: "Search formatting", keepsTriggerClear: true)
    }

    private func blockTypeMenu(anchor: CGRect) -> some View {
        let model = session.toolbarModel(compact: false)
        let actions = model.blockTypeChoices.map { type in
            TranscriberAction(id: "block-type-\(type.rawValue)", title: type.menuTitle, symbol: type.symbol ?? "",
                              badges: type.badge.map { [TranscriberActionBadge(text: $0)] } ?? [],
                              mark: type == model.blockType ? .on : .none) {
                session.chooseBlockType(NotesBlockTypeTarget(type))
            }
        }
        return TranscriberPageMenu(anchor: anchor, sections: [TranscriberActionSection(id: "block-type", title: "Block type", actions: actions, kind: .radio)],
                                   state: $session.menu, width: NotesEditorMetrics.blockMenuWidth,
                                   placeholder: "Search block types", queryLabel: "Block type", emptyMessage: "No matching types")
    }

    private func linkMenu(anchor: CGRect) -> some View {
        let valid = NotesLinkEntryLogic.validURL(session.linkURL) != nil
        let sections = [TranscriberActionSection(id: "link-entry", actions: [
            TranscriberAction(id: "link-apply", title: "Apply link", symbol: "link", isEnabled: valid) { session.commitLinkEntry() },
            TranscriberAction(id: "link-cancel", title: "Cancel", symbol: "xmark") { session.cancelLinkEntry() },
        ])]
        // Return on an address that is no address yet does nothing, so nobody loses what they typed.
        let selected = valid ? "link-apply" : (session.linkURL.isEmpty ? "link-cancel" : nil)
        return TranscriberPagePanel(
            anchor: anchor, width: NotesEditorMetrics.blockMenuWidth,
            wantedHeight: TranscriberMenuPanelLayout.estimatedHeight(sections: sections, variant: .listWithField),
            onKey: { command in
                switch command {
                case .activate: TranscriberActionPanelLogic.flattened(sections).first { $0.id == selected }?.perform()
                case .escape: session.cancelLinkEntry()
                case .moveUp, .moveDown: break
                default: return false
                }
                return true
            },
            onDismiss: { session.cancelLinkEntry() }
        ) { maximumHeight in
            TranscriberActionPanel(
                sections: sections,
                selectedID: selected,
                query: .constant(""),
                width: NotesEditorMetrics.blockMenuWidth,
                header: AnyView(NotesLinkEntryField(
                    url: $session.linkURL,
                    isValid: valid,
                    onSubmit: { session.commitLinkEntry() },
                    onCancel: { session.cancelLinkEntry() }
                )),
                queryLabel: "Link URL",
                showsFilterField: false,
                maximumHeight: maximumHeight,
                onRun: { $0.perform() }
            )
        }
    }

    private func ownerMenu(blockID: UUID, anchor: CGRect) -> some View {
        let current = session.controller.taskMetadata(blockID: blockID)?.ownerSlug
        let nobody = TranscriberAction(id: "owner-none", title: "Unassigned", symbol: "person", mark: current == nil ? .on : .none) {
            session.setOwner(blockID: blockID, person: nil)
        }
        let people = session.ownerChoices.enumerated().map { index, person in
            TranscriberAction(id: "owner-\(index)", title: person, symbol: "person",
                              mark: current == NotesTaskMetadata.slug(for: person) ? .on : .none, avatarName: person) {
                session.setOwner(blockID: blockID, person: person)
            }
        }
        return TranscriberPageMenu(anchor: anchor, sections: [TranscriberActionSection(id: "owners", title: "Owner", actions: [nobody] + people, kind: .radio)],
                                   state: $session.menu, width: NotesEditorMetrics.ownerMenuWidth,
                                   placeholder: "Search people", queryLabel: "Owner", emptyMessage: "No matching people")
    }

    private func dueMenu(blockID: UUID, anchor: CGRect) -> some View {
        NotesDueMenu(anchor: anchor, dueDate: session.controller.taskMetadata(blockID: blockID)?.dueDate, reference: session.referenceDate,
                     choices: [("Today", session.dueDate(daysFromNow: 0)), ("Tomorrow", session.dueDate(daysFromNow: 1)),
                               ("Next week", session.dueDate(daysFromNow: 7))],
                     state: $session.menu,
                     onPick: { session.setDue(blockID: blockID, isoDate: $0) },
                     onClose: { session.closeMenus() })
            .id(blockID)
    }

    // MARK: Grouped tasks presentation

    private var groupedTasksArea: some View {
        let groups = session.document.ownerGroups(people: session.people)
        let blocks = session.visibleBlocks
        let rest = NotesEditorLayout.blocksAroundTasks(shown: blocks)
        let numbers = NotesEditorLayout.numbers(in: blocks)
        let heading = blocks.first { $0.id == session.controller.taskHeadingID }
        let orderedTaskBlocks = groups.flatMap(\.tasks).compactMap { task in
            blocks.first { $0.id == task.blockID }
        }
        return GeometryReader { proxy in
            let width = textColumnWidth(proxy.size.width)
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        restOfNote(rest.above, numbers: numbers, after: nil, width: width)
                        groupedHeading(heading, after: rest.above.last?.kind, width: width)
                            .id(Self.groupedHeadingID)
                        ForEach(groups) { group in
                            groupView(group, blocks: blocks, width: width)
                        }
                        restOfNote(rest.below, numbers: numbers, after: .task, width: width)
                    }
                    .padding(.top, rem(topGap))
                    .padding(.bottom, rem(NotesEditorMetrics.documentBottomGap))
                    .frame(width: width)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { groupedContentHeight = $0 }
                }
                .onAppear { scroll.scrollTo(Self.groupedHeadingID, anchor: groupedHeadingAnchor(height: proxy.size.height)) }
                // A picture of a drag shows the lifted card and its drop line, which at a larger zoom
                // stand below the fold. Where the page holds everything this moves nothing.
                .onChange(of: session.dragPreviewBlockID, initial: true) { _, id in
                    guard renderState != nil, let id else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { scroll.scrollTo(id, anchor: .top) }
                }
            }
            .frame(width: proxy.size.width)
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    if let handleID = handleBlockID, let frame = groupedTaskFrames[handleID],
                       let block = blocks.first(where: { $0.id == handleID }) {
                        // On the first line of the words.
                        blockHandle(block, middle: frame.minY + rem(NotesEditorMetrics.taskRowHeight) / 2,
                                    blocks: orderedTaskBlocks, frames: groupedTaskFrames)
                    }
                    if let dragID = session.dragPreviewBlockID, let block = blocks.first(where: { $0.id == dragID }) {
                        dragLayer(block: block, number: nil, blocks: orderedTaskBlocks, frames: groupedTaskFrames, width: width)
                    }
                }
                .frame(width: width, height: proxy.size.height, alignment: .topLeading)
                .clipShape(NotesPageOutset(leading: handleMargin + TranscriberTheme.spacing4, top: TranscriberTheme.spacing4,
                                           trailing: TranscriberTheme.spacing24))
            }
            .contentShape(NotesPageOutset(leading: handleMargin))
            .onContinuousHover { followPointer($0, over: groupedTaskFrames) }
        }
        .coordinateSpace(name: "notesGrouped")
        .onPreferenceChange(GroupedTaskFramePreference.self) { frames in
            if frames != groupedTaskFrames { groupedTaskFrames = frames }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private static let groupedHeadingID = "notes.groupedHeading"

    /// Keeps the heading of the action items where it stands in the note when the order changes. A
    /// heading out of sight there comes to the top.
    private func groupedHeadingAnchor(height: CGFloat) -> UnitPoint {
        guard let id = session.controller.taskHeadingID, let frame = session.blockFrames[id],
              frame.minY >= 0, frame.maxY <= height, height > frame.height else { return .top }
        return UnitPoint(x: 0, y: frame.minY / (height - frame.height))
    }

    /// The heading over the groups, with the type and the air it has in the note.
    private func groupedHeading(_ block: NotesBlock?, after previous: NotesBlockKind?, width: CGFloat) -> some View {
        let kind = block?.kind ?? .heading(level: 2)
        let font = block.map { session.controller.font(for: $0) } ?? TranscriberTheme.nativeFont(size: NotesEditorMetrics.headingSize, weight: .semibold)
        let room = NotesEditorLayout.room(for: kind, after: previous, font: font)
        let title = Group {
            if let block {
                Text(session.controller.readableText(of: block.id))
            } else {
                Text(NotesEditorLayout.taskHeadingTitle)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.headingSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
        }
        .lineLimit(1)
        // The title takes every point the controls leave. Where they would leave it too little, they
        // go to a line under it, as they do in the note.
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                title.frame(minWidth: rem(NotesEditorMetrics.taskTextMinimumWidth), maxWidth: .infinity, alignment: .leading)
                taskHeadingAccessory(isGrouped: true)
            }
            .frame(height: NotesEditorLayout.lineHeight(of: font))
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                title.frame(maxWidth: .infinity, alignment: .leading)
                taskHeadingAccessory(isGrouped: true)
            }
        }
        .frame(width: width, alignment: .leading)
        // The line spacing above belongs to a block before the heading. A heading that opens the
        // note has none, and adding it would move the heading when the order changes.
        .padding(.top, room.before + (previous == nil ? 0 : rem(NotesEditorMetrics.bodyLineSpacing)))
        .padding(.bottom, room.after + TranscriberTheme.spacing12)
    }

    /// The part of the note above or below the grouped items, with the rows, numbers and rules it has
    /// in the note. It is there to read. A click goes to that place in the note itself, so typing
    /// never needs a mode.
    private func restOfNote(_ blocks: [NotesBlock], numbers: [UUID: Int], after first: NotesBlockKind?, width: CGFloat) -> some View {
        let ruleTargets = Set(NotesEditorLayout.ruleTargets(in: blocks).values)
        return ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
            readableBlock(block, number: numbers[block.id], after: index == 0 ? first : blocks[index - 1].kind,
                          width: width, drawsRule: ruleTargets.contains(block.id))
                .frame(width: width, alignment: .topLeading)
                .contentShape(Rectangle())
                .onTapGesture { session.editInOrder(block.id) }
                .accessibilityAction(named: "Edit in the note") { session.editInOrder(block.id) }
        }
    }

    @ViewBuilder
    private func readableBlock(_ block: NotesBlock, number: Int?, after previous: NotesBlockKind?, width: CGFloat, drawsRule: Bool = false) -> some View {
        let font = session.controller.font(for: block)
        let room = NotesEditorLayout.room(for: block.kind, after: previous, font: font)
        // The line spacing above belongs to a block before this one. A block that opens the note has none.
        let above = room.before + (previous == nil ? 0 : rem(NotesEditorMetrics.bodyLineSpacing))
        // The middle of the capitals of the first line, which numbers, chips and signs stand on.
        let middle = above + ceil(font.ascender) - font.capHeight / 2
        let words = Text(session.controller.readableText(of: block.id))
            .lineSpacing(rem(NotesEditorMetrics.bodyLineSpacing))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        let tail = NotesEditorLayout.proseTail(columnWidth: width)
        let isDrawn = NotesEditorLayout.isDrawn(block)
        switch block.kind {
        case .numberedList:
            // The words take at least one full line, so a decision row here is as high as the
            // same row in the note and the page holds its height when the order changes.
            words
                .frame(minHeight: NotesEditorLayout.lineHeight(of: font), alignment: .topLeading)
                .padding(.leading, rem(NotesEditorMetrics.taskTextInset))
                .padding(.trailing, block.chipTime.map { NotesEditorLayout.timeChipWidth($0.display) + TranscriberTheme.spacing12 } ?? 0)
                .padding(.top, above)
                .padding(.bottom, room.after)
                .overlay(alignment: .topLeading) { decisionNumber(number, middle: middle) }
                .overlay(alignment: .topTrailing) {
                    if let time = block.chipTime {
                        TranscriberTimeLink(time: time.display, verb: playsTimes ? .play : .seek, showsGlyph: playsTimes, isChip: true, action: { session.onSeek(time.seconds) })
                            .offset(y: middle - rem(NotesEditorMetrics.chipHeight) / 2)
                    }
                }
                .overlay(alignment: .bottom) { Group { if drawsRule { listRule } } }
        case .bulletedList, .toggle:
            words
                .padding(.leading, rem(NotesEditorMetrics.taskTextInset))
                .padding(.trailing, tail)
                .overlay(alignment: .topLeading) {
                    Text("•")
                        .font(TranscriberTheme.reading())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .opacity(block.kind == .toggle ? 0 : 1)
                }
                .padding(.top, above)
                .padding(.bottom, room.after)
        case .divider:
            Rectangle()
                .fill(TranscriberTheme.listBorder)
                .frame(height: TranscriberTheme.hairline)
                .frame(height: NotesEditorLayout.lineHeight(of: font))
                .padding(.top, above)
                .padding(.bottom, room.after)
        case .opaque where isDrawn:
            drawnBlock(block, width: width)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(.top, above)
                .overlay(alignment: .bottom) { Group { if drawsRule { listRule } } }
                .padding(.bottom, room.after)
        default:
            words
                .padding(.leading, block.kind.isQuoted ? TranscriberTheme.spacing12 : 0)
                .padding(.trailing, tail)
                .padding(.top, above)
                .overlay(alignment: .bottom) { Group { if drawsRule { listRule } } }
                .padding(.bottom, room.after)
        }
    }

    /// The rule under a row that is drawn outside the text view.
    private var listRule: some View {
        Rectangle()
            .fill(TranscriberTheme.listHairline)
            .frame(height: TranscriberTheme.hairline)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func groupView(_ group: NotesOwnerGroup, blocks: [NotesBlock], width: CGFloat) -> some View {
        let key = group.slug ?? "__unassigned__"
        let collapsed = session.collapsedGroups.contains(key)
        VStack(alignment: .leading, spacing: 0) {
            Button {
                session.toggleGroup(group.slug)
            } label: {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(collapsed ? .caretRight : .caretDown, size: rem(NotesEditorMetrics.groupHeaderChevronSize))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    TranscriberAvatar(name: group.displayName, size: NotesEditorMetrics.groupHeaderAvatarSize,
                                 fontSize: NotesEditorMetrics.groupHeaderAvatarFontSize)
                    Text(group.displayName)
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.groupHeaderNameSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                    Text("\(group.tasks.count)")
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.groupHeaderCountSize))
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                .padding(.trailing, TranscriberTheme.spacing8)
                .frame(height: rem(NotesEditorMetrics.groupHeaderHeight))
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .accessibilityLabel("\(group.displayName), \(group.tasks.count) items")
            if !collapsed {
                ForEach(group.tasks) { task in
                    if let block = blocks.first(where: { $0.id == task.blockID }), let metadata = block.task {
                        groupedTaskRow(block: block, metadata: metadata, groupSlug: group.slug, width: width)
                            .id(block.id)
                    }
                }
                Button {
                    session.addTask(forGroup: group.slug)
                } label: {
                    addTaskLabel(group.slug == nil ? "Add action item" : "Add item for \(group.displayName.split(separator: " ").first.map(String.init) ?? group.displayName)")
                }
                .buttonStyle(.transcriber(.quiet))
                .accessibilityLabel(group.slug == nil ? "Add action item" : "Add item for \(group.displayName)")
            }
        }
        .padding(.bottom, TranscriberTheme.spacing6)
    }

    /// A task by owner, with the height, the text line, the chips and the rule of the same row in the
    /// note. A click puts the caret in its words, and the view stays.
    private func groupedTaskRow(block: NotesBlock, metadata: NotesTaskMetadata, groupSlug: String?, width: CGFloat) -> some View {
        let padding = NotesEditorLayout.rowPadding(.task, font: session.controller.font(for: block))
        let isBelow = session.controller.chipPlacement == .below
        let isEditing = session.groupedEditID == block.id
        let font = session.controller.font(for: block)
        let middle = rem(NotesEditorMetrics.taskRowHeight) / 2
            + NotesEditorLayout.twoLineDrop(textHeight: groupedTextHeights[block.id] ?? 0, font: font)
        let chipsWidth = NotesEditorLayout.taskChipsWidth(time: metadata.timestamp?.display, reservesTime: session.controller.tasksHaveTime)
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            Group {
                if isEditing {
                    NotesOwnerRowField(
                        text: block.renderedText,
                        window: { session.controller.textView.window },
                        onEdit: { session.editTask(block.id, to: $0, continuesStep: $1) },
                        onReturn: { session.addTask(forGroup: groupSlug, after: block.id) },
                        onLeave: { session.leaveGroupEdit(block.id) })
                } else {
                    Text(block.renderedText.isEmpty ? " " : block.renderedText)
                        .strikethrough(metadata.isChecked, color: TranscriberTheme.textSecondary)
                }
            }
            .font(TranscriberTheme.font(size: NotesEditorMetrics.taskTextSize))
            .foregroundStyle(metadata.isChecked ? TranscriberTheme.textSecondary : TranscriberTheme.textRow)
            .lineSpacing(rem(NotesEditorMetrics.bodyLineSpacing))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { groupedTextHeights[block.id] = $0 }
            .padding(.trailing, isBelow ? 0 : chipsWidth + TranscriberTheme.spacing12)
            if isBelow { taskChips(block: block, metadata: metadata) }
        }
        .padding(.top, padding.above)
        .padding(.bottom, padding.below)
        .padding(.leading, rem(NotesEditorMetrics.taskTextInset))
        .frame(width: width, alignment: .leading)
        .frame(minHeight: rem(NotesEditorMetrics.taskRowHeight))
        .contentShape(Rectangle())
        .onTapGesture { session.editInGroup(block.id) }
        .overlay(alignment: .topLeading) {
            taskCheckbox(blockID: block.id, isChecked: metadata.isChecked, middle: middle)
        }
        .overlay(alignment: .topTrailing) {
            if !isBelow {
                taskChips(block: block, metadata: metadata)
                    .offset(y: middle - rem(NotesEditorMetrics.chipHeight) / 2)
            }
        }
        .overlay(alignment: .bottom) { listRule }
        .background {
            if session.panel?.blockID == block.id {
                TranscriberSelectionPlate(isSelected: true, radius: rem(NotesEditorMetrics.bubbleButtonCorner))
            } else if isEditing {
                RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.bubbleButtonCorner)).fill(TranscriberTheme.backgroundHover)
            }
        }
        .background(GeometryReader { geometry in
            Color.clear.preference(key: GroupedTaskFramePreference.self,
                                   value: [block.id: geometry.frame(in: .named("notesGrouped"))])
        })
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Task, \(metadata.isChecked ? "checked" : "unchecked"), \(block.renderedText)")
        .accessibilityAction(named: "Edit") { session.editInGroup(block.id) }
    }
}

private extension NotesBlockKind {
    /// A quote and a callout start one step in.
    var isQuoted: Bool {
        switch self {
        case .quote, .callout: return true
        default: return false
        }
    }
}

/// The lines of a list that is indented under another item, read for drawing only. The stored
/// text is never rewritten from them.
enum NotesNestedList {
    enum Mark: Equatable {
        case bullet
        case number(Int)
        case task(NotesTaskMetadata)
    }

    struct Item: Equatable {
        /// Steps in from the list above. The first indented level is 1.
        var depth: Int
        var mark: Mark
        var text: String
    }

    /// Nil when a line is no list item, such as a second paragraph or a fence. Such a block is then
    /// drawn as Markdown, so none of its words is left out.
    static func items(in source: String) -> [Item]? {
        let lines = source.split(whereSeparator: \.isNewline)
            .filter { !$0.allSatisfy(\.isWhitespace) }
        let indents = lines.map { line in
            line.prefix { $0 == " " || $0 == "\t" }.reduce(0) { $0 + ($1 == "\t" ? 4 : 1) }
        }
        let levels = Set(indents).sorted()
        var counters: [Int: Int] = [:]
        var result: [Item] = []
        for (line, indent) in zip(lines, indents) {
            let depth = (levels.firstIndex(of: indent) ?? 0) + 1
            let body = String(line.drop { $0 == " " || $0 == "\t" })
            counters = counters.filter { $0.key <= depth }
            // A rule of three or more marks is no list item, so the whole block draws as
            // Markdown and the rule keeps its own line instead of reading as a bullet.
            if isRuleLine(body) { return nil }
            if let marker = body.range(of: #"^[-*+][ \t]+"#, options: .regularExpression) {
                counters[depth] = nil
                let rest = String(body[marker.upperBound...])
                if let box = rest.range(of: #"^\[[ xX]\]([ \t]+|$)"#, options: .regularExpression) {
                    var parsed = NotesTaskMetadata.parseTaskContent(String(rest[box.upperBound...]))
                    parsed.metadata.isChecked = rest[box].lowercased().contains("x")
                    result.append(Item(depth: depth, mark: .task(parsed.metadata), text: parsed.body))
                } else {
                    result.append(Item(depth: depth, mark: .bullet, text: rest))
                }
            } else if let marker = body.range(of: #"^[0-9]{1,9}[.)][ \t]+"#, options: .regularExpression) {
                let written = Int(body[marker].prefix { $0.isNumber }) ?? 1
                let number = counters[depth].map { $0 + 1 } ?? written
                counters[depth] = number
                result.append(Item(depth: depth, mark: .number(number), text: String(body[marker.upperBound...])))
            } else {
                return nil
            }
        }
        return result.isEmpty ? nil : result
    }

    /// A line of three or more -, * or _ with only spaces and tabs between the marks, as the
    /// Markdown parser reads a rule. Such a line ends a nested list instead of opening an item.
    private static func isRuleLine(_ body: String) -> Bool {
        guard let first = body.first, first == "-" || first == "*" || first == "_" else { return false }
        var count = 0
        for character in body {
            if character == first { count += 1 } else if character != " " && character != "\t" { return false }
        }
        return count >= 3
    }
}

extension NotesEditorLayout {
    /// How far under the middle of its first line the tick and the chips of a task by owner stand:
    /// half a line step when the words take exactly two lines, so both stand between the two.
    static func twoLineDrop(textHeight: CGFloat, font: NSFont, metrics m: TranscriberMetrics = .live) -> CGFloat {
        let spacing = m.rem(NotesEditorMetrics.bodyLineSpacing)
        let step = lineHeight(of: font) + spacing
        return ((textHeight + spacing) / step).rounded() == 2 ? step / 2 : 0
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
            if session.controller.blockFrames.isEmpty { session.controller.measureBlockFrames() }
            // A template opens on its name, so an empty layout takes no keyboard by itself.
            if session.layout == nil,
               session.controller.markdown.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let view = session.controller.textView
                view.window?.makeFirstResponder(view)
            }
        }
        return session.controller.scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        session.controller.setWidth(width)
        context.coordinator.observe(session: session)
        // A layout shows all of its text, so a caret that scrolled it while it grew is put back.
        if session.layout != nil { session.controller.scrollToRest() }
    }

    static func dismantleNSView(_ nsView: NSScrollView, coordinator: Coordinator) {
        coordinator.session.controller.forgetUndoSteps()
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
                    // The pane can gain or lose height while the note stands, and the room below
                    // the last block is fitted to the height the pane has now.
                    self.session.controller.fitRoomBelowLastBlock()
                    self.session.controller.measureBlockFrames()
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

/// The sign before a list item, in the column where a task has its tick, so the words of a bullet, a
/// number and a task start on one line. The editor and the reading view both draw it.
struct NotesListSign: View {
    enum Mark: Equatable {
        case bullet
        case number(Int)
    }

    let mark: Mark

    static func label(_ mark: Mark) -> String {
        switch mark {
        case .bullet: return "•"
        case .number(let value): return String(format: "%02d", value)
        }
    }

    /// From the left edge of a list to the first letter of its words, and the step of one level.
    static var column: CGFloat { rem(NotesEditorMetrics.taskTextInset) }

    var body: some View {
        sign
            .fixedSize()
            .frame(minWidth: Self.column, alignment: .leading)
    }

    @ViewBuilder
    private var sign: some View {
        switch mark {
        case .bullet:
            Text(Self.label(mark))
                .font(TranscriberTheme.reading())
                .foregroundStyle(TranscriberTheme.textSecondary)
        case .number:
            Text(Self.label(mark))
                .font(TranscriberTheme.font(size: NotesEditorMetrics.decisionIndexSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textTertiary)
        }
    }
}

/// The tick of a task in the notes. A finished one is green with a white check, as the board draws
/// it, and an open one is the shared square box.
struct NotesTickFace: View {
    let isOn: Bool

    static var doneFill: Color { TranscriberTheme.success }

    var body: some View {
        if isOn {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny)
                .fill(Self.doneFill)
                .overlay {
                    TranscriberIcon(.check, size: rem(NotesEditorMetrics.taskCheckGlyphSize), weight: .line)
                        .foregroundStyle(TranscriberTheme.textPrimary)
                }
                .frame(width: rem(NotesEditorMetrics.taskCheckboxSize), height: rem(NotesEditorMetrics.taskCheckboxSize))
        } else {
            ZoomedCheckboxStyle.Face(isOn: false)
        }
    }
}

/// A drawn table block. A table that fits draws as it always did. A wider one keeps its readable
/// columns and scrolls sideways under the wheel instead of squeezing them: the natural-width
/// table slides under a clip at the column width, with the tab fade over a cut edge where more
/// follows. The offset comes from the session, so scrolling draws the table elsewhere and never
/// touches the text under it, and the block stays out of hit testing, so the caret, the selection
/// and the handle keep working over it.
private struct NotesDrawnTableBlock: View {
    let table: TranscriberMarkdownTable
    /// The column width the wide table is clipped to.
    let width: CGFloat
    let offset: CGFloat
    let inlineContent: ((String) -> AttributedString)?
    let onNaturalWidth: (CGFloat) -> Void
    @State private var naturalWidth: CGFloat = 0
    @Environment(\.chatTheme) private var theme

    var body: some View {
        ViewThatFits(in: .horizontal) {
            box
                .fixedSize(horizontal: true, vertical: false)
            box
                .fixedSize(horizontal: true, vertical: false)
                .offset(x: -offset)
                .frame(width: width, alignment: .leading)
                .clipped()
                .overlay(alignment: .leading) {
                    if TranscriberTabStripLogic.showsLeading(contentMinX: -offset) {
                        NotesTableEdgeFade(isLeading: true)
                    }
                }
                .overlay(alignment: .trailing) {
                    if TranscriberTabStripLogic.showsTrailing(contentMaxX: naturalWidth - offset,
                                                             viewportWidth: width) {
                        NotesTableEdgeFade(isLeading: false)
                    }
                }
        }
        .padding(.vertical, TranscriberTheme.spacing4)
    }

    /// The table on its raised surface with its hairline edge, as the shared renderer draws it.
    /// Asked with no width offered, the layout reports the natural column widths, so the first
    /// copy fits only when the whole table fits and the second copy can scroll the rest.
    private var box: some View {
        TranscriberMarkdownTableContent(table, inlineContent: inlineContent, prefersNaturalWidth: true)
            .lineSpacing(4)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { measured in
                guard abs(measured - naturalWidth) > 0.5 else { return }
                naturalWidth = measured
                onNaturalWidth(measured)
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.metric(NotesEditorMetrics.drawnTableCorner)))
            .clipShape(RoundedRectangle(cornerRadius: theme.metric(NotesEditorMetrics.drawnTableCorner)))
            .overlay {
                RoundedRectangle(cornerRadius: theme.metric(NotesEditorMetrics.drawnTableCorner))
                    .strokeBorder(theme.border, lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

/// The fade over a cut edge of a wide drawn table where more columns follow: the same fade the
/// tab strip draws, so a cut side reads as more to come and never as a hard stop.
private struct NotesTableEdgeFade: View {
    let isLeading: Bool

    var body: some View {
        LinearGradient(colors: [TranscriberTheme.backgroundBase,
                                TranscriberTheme.backgroundBase.opacity(0)],
                       startPoint: isLeading ? .leading : .trailing,
                       endPoint: isLeading ? .trailing : .leading)
            .frame(width: rem(TranscriberTabStripLogic.fadeLength))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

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

/// The page with its margins, for what may stand beside the text and for what the pointer reaches.
private struct NotesPageOutset: Shape {
    var leading: CGFloat = 0
    var top: CGFloat = 0
    var trailing: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX - leading, y: rect.minY - top,
                    width: rect.width + leading + trailing, height: rect.height + top))
    }
}

/// The words of an action item while someone types them in its row by owner. Every letter goes to the
/// note at once. Return starts the next item of the same person, and Escape or a click elsewhere leaves.
private struct NotesOwnerRowField: View {
    /// The words as the note holds them.
    let text: String
    let window: () -> NSWindow?
    /// The new words, and whether they go on with the undo step of the letter before.
    let onEdit: (String, Bool) -> Void
    let onReturn: () -> Void
    let onLeave: () -> Void
    @State private var draft: String
    @State private var continuesStep = false
    @FocusState private var isFocused: Bool

    init(text: String, window: @escaping () -> NSWindow?, onEdit: @escaping (String, Bool) -> Void,
         onReturn: @escaping () -> Void, onLeave: @escaping () -> Void) {
        self.text = text
        self.window = window
        self.onEdit = onEdit
        self.onReturn = onReturn
        self.onLeave = onLeave
        _draft = State(initialValue: text)
    }

    private static func words(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        TextField("", text: $draft, axis: .vertical)
            .textFieldStyle(.plain)
            .focused($isFocused)
            .onSubmit {
                if Self.words(draft).isEmpty { onLeave() } else { onReturn() }
            }
            .onExitCommand { onLeave() }
            .onAppear {
                isFocused = true
                // A field that takes the keyboard selects its words, and the next letter would replace them.
                DispatchQueue.main.async {
                    guard let editor = window()?.firstResponder as? NSTextView, editor.isFieldEditor else { return }
                    editor.setSelectedRange(NSRange(location: editor.string.utf16.count, length: 0))
                }
            }
            .onChange(of: draft) { _, new in
                let line = new.replacingOccurrences(of: "\n", with: " ")
                guard line == new else {
                    draft = line
                    return
                }
                guard new != text else { return }
                onEdit(new, continuesStep)
                continuesStep = true
            }
            .onChange(of: text) { _, new in
                // The note can drop a space at the end that the next word still needs.
                guard Self.words(new) != Self.words(draft) else { return }
                draft = new
                continuesStep = false
            }
            .onChange(of: isFocused) { _, focused in if !focused { onLeave() } }
            .accessibilityLabel("Action item")
            .accessibilityIdentifier("notes-owner-row-field")
    }
}

/// The due date of a task: three short choices, the shared month grid with its typed date, and a row
/// that takes the date away. Up and down go through the rows, and left and right go into the month.
private struct NotesDueMenu: View {
    let anchor: CGRect
    let hasDate: Bool
    let choices: [(title: String, isoDate: String)]
    @Binding var state: TranscriberActionPanelState
    let onPick: (String?) -> Void
    let onClose: () -> Void
    @State private var month: TranscriberDatePickerModel
    /// Whether the arrows move the day in the month instead of the marked row.
    @State private var picksDay = false
    /// True while the window cuts the menu, so it can say so over Remove date.
    @State private var hasRowsBelow = false
    /// True while rows stand above the drawn part, so the cut at the top says so too.
    @State private var hasRowsAbove = false
    /// The row the pointer marked last. The keys mark any other one.
    @State private var pointedRow: String?

    init(anchor: CGRect, dueDate: String?, reference: Date, choices: [(title: String, isoDate: String)],
         state: Binding<TranscriberActionPanelState>, onPick: @escaping (String?) -> Void, onClose: @escaping () -> Void) {
        self.anchor = anchor
        hasDate = dueDate != nil
        self.choices = choices
        _state = state
        self.onPick = onPick
        self.onClose = onClose
        let calendar = TranscriberCalendarLogic.localeCalendar(.autoupdatingCurrent)
        let day = dueDate.flatMap { TranscriberCalendarLogic.parse($0, calendar: calendar, locale: .autoupdatingCurrent) }
        _month = State(initialValue: TranscriberDatePickerModel(selection: day ?? reference, now: { reference }))
    }

    private var shortChoices: TranscriberActionSection {
        TranscriberActionSection(id: "due-choices", actions: choices.enumerated().map { index, choice in
            TranscriberAction(id: "due-\(index)", title: choice.title, symbol: "calendar") { onPick(choice.isoDate) }
        })
    }

    static let removalActionID = "due-none"
    private static let removalBlockID = "due-removal"

    private var removal: TranscriberActionSection {
        TranscriberActionSection(id: "due-remove", actions: [
            TranscriberAction(id: Self.removalActionID, title: "Remove date", symbol: "xmark") { onPick(nil) },
        ])
    }

    /// Brings a marked row into view. Remove date is the last one, so its whole block goes to the
    /// foot, and the short choices are the first ones, so the list goes back to its top: a row left
    /// just at an edge would stay under the fade and its cue.
    private func reveal(_ id: String, in scroll: ScrollViewProxy) {
        if id == Self.removalActionID {
            scroll.scrollTo(Self.removalBlockID, anchor: .bottom)
        } else {
            scroll.scrollTo("due-0", anchor: .top)
        }
    }

    private var sections: [TranscriberActionSection] { hasDate ? [shortChoices, removal] : [shortChoices] }

    /// A menu without a date draws no Remove date block, so it asks for that much less and still
    /// stands whole on a page that is just too low for the longer one.
    static func wantedHeight(hasDate: Bool) -> CGFloat {
        let removal = TranscriberListMetrics.actionPanelRowHeight + 2 * NotesEditorMetrics.panelPadding
            + TranscriberListMetrics.actionPanelHairline
        return NotesEditorMetrics.dueMenuHeight - (hasDate ? 0 : removal)
    }

    var body: some View {
        TranscriberPagePanel(
            anchor: anchor, width: NotesEditorMetrics.dueMenuWidth, wantedHeight: Self.wantedHeight(hasDate: hasDate),
            alignsTrailing: true, hasField: false, takesSideArrows: true,
            onKey: answer, onDismiss: onClose
        ) { maximumHeight in
            let viewport = maximumHeight - (hasRowsBelow ? TranscriberListMetrics.actionPanelMoreHeight : 0)
            VStack(spacing: 0) {
                ScrollViewReader { scroll in
                    ScrollView {
                        VStack(spacing: 0) {
                            rows(shortChoices)
                            rule
                            TranscriberCalendarPanelView(model: month, drawsSurface: false)
                            if hasDate {
                                VStack(spacing: 0) {
                                    rule
                                    rows(removal)
                                }
                                .id(Self.removalBlockID)
                            }
                        }
                        .onGeometryChange(for: Bool.self) { content in
                            guard let visible = content.bounds(of: .scrollView) else { return false }
                            return TranscriberActionPanelLogic.hasRowsBelow(contentHeight: content.size.height,
                                                                            visibleBottom: visible.maxY)
                        } action: { hasRowsBelow = $0 }
                        .onGeometryChange(for: Bool.self) { content in
                            (content.bounds(of: .scrollView)?.minY ?? 0) > 1
                        } action: { hasRowsAbove = $0 }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(maxHeight: rem(viewport))
                    .fixedSize(horizontal: false, vertical: true)
                    // A row the keys mark below the edge comes into view.
                    .onChange(of: state.selection) { _, id in
                        // A row under the pointer is in view, and the list must not move away from it.
                        guard let id, id != pointedRow else { return }
                        pointedRow = nil
                        reveal(id, in: scroll)
                    }
                    // A row that was marked before the menu drew, once the menu knows how high it may be.
                    .onAppear {
                        guard let id = state.selection else { return }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { reveal(id, in: scroll) }
                    }
                }
                // Laid over the list and not above it: a line that took room of its own would push the
                // last row out of view the moment the list stands at its end.
                .overlay(alignment: .top) {
                    if hasRowsAbove {
                        VStack(spacing: 0) {
                            TranscriberActionPanelMore(edge: .top).background(TranscriberTheme.backgroundRaised)
                            LinearGradient(colors: [TranscriberTheme.backgroundRaised, TranscriberTheme.backgroundRaised.opacity(0)],
                                           startPoint: .top, endPoint: .bottom)
                                .frame(height: rem(TranscriberListMetrics.actionPanelFadeHeight))
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .overlay(alignment: .bottom) {
                    if hasRowsBelow {
                        LinearGradient(colors: [TranscriberTheme.backgroundRaised.opacity(0), TranscriberTheme.backgroundRaised],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(height: rem(TranscriberListMetrics.actionPanelFadeHeight))
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                if hasRowsBelow { TranscriberActionPanelMore() }
            }
            .frame(width: rem(NotesEditorMetrics.dueMenuWidth))
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                    .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
            .transcriberElevation(.overlay)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Due date")
        }
        .onAppear { month.onSelect = { onPick(NotesBlockEditorSession.isoDay($0)) } }
    }

    private var rule: some View {
        Rectangle()
            .fill(TranscriberTheme.listHairline)
            .frame(height: TranscriberTheme.hairline)
            .accessibilityHidden(true)
    }

    private func rows(_ section: TranscriberActionSection) -> some View {
        VStack(spacing: 0) {
            ForEach(section.actions) { action in
                TranscriberActionRow(action: action, isSelected: !picksDay && state.selectedID(root: sections) == action.id,
                                     onHover: {
                                         picksDay = false
                                         pointedRow = action.id
                                         state.selection = action.id
                                     }, onRun: action.perform)
                    .id(action.id)
            }
        }
        .padding(rem(NotesEditorMetrics.panelPadding))
    }

    private var typesDate: Bool {
        (NSApp.keyWindow?.firstResponder as? NSTextView)?.isFieldEditor == true
    }

    private func answer(_ command: TranscriberListCommand) -> Bool {
        switch command {
        case .escape:
            if picksDay { picksDay = false } else { onClose() }
        case .activate, .shortcut(TranscriberShortcut(" ")):
            if typesDate {
                _ = month.commitTyped()
            } else if picksDay {
                month.commitSelection()
            } else {
                TranscriberActionPanelLogic.flattened(sections).first { $0.id == state.selectedID(root: sections) }?.perform()
            }
        case .moveUp:
            if picksDay { month.moveSelection(byDays: -7) } else { state.move(by: -1, root: sections) }
        case .moveDown:
            if picksDay { month.moveSelection(byDays: 7) } else { state.move(by: 1, root: sections) }
        case .shortcut(.leftArrow), .shortcut(.rightArrow):
            // In the typed date the arrows move its caret.
            guard !typesDate else { return false }
            picksDay = true
            month.moveSelection(byDays: command == .shortcut(.leftArrow) ? -1 : 1)
        case .itemMenu, .shortcut:
            return false
        }
        return true
    }
}

private struct GroupedTaskFramePreference: PreferenceKey {
    static let defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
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

