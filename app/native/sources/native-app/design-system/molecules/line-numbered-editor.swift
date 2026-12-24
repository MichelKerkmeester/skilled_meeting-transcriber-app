// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Line Numbered Editor
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared line-numbered text editor: a gutter with line numbers, a monospaced text area
// and an optional error line band marked in the destructive ink, so an invalid line can be
// named and jumped to beside the field that holds it. An owner that names the placeholders of
// its text sets them apart from the fixed words.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. LOGIC
/// The line arithmetic behind the line-numbered editor: character offsets from a validator map
/// to one-based lines and line text, so a diagnostic range can highlight the exact line.
enum TranscriberLineNumberedEditorLogic {
    /// The one-based line that holds a character offset, or nil when the offset is outside the
    /// text.
    static func line(forCharacterOffset offset: Int, in text: String) -> Int? {
        guard offset >= 0, offset <= text.count else { return nil }
        let end = text.index(text.startIndex, offsetBy: offset)
        // A Windows line break is one character of the text, and it ends a line like any other.
        return text[..<end].reduce(1) { $0 + ($1 == "\n" || $1 == "\r\n" ? 1 : 0) }
    }

    /// The line each part of a text starts on, counted from one, where the parts follow `prefix`
    /// with a gap after each. A layout drawn as a document numbers its blocks by it.
    static func startLines(prefix: String, parts: [String], gaps: [String]) -> [Int] {
        // Counted in scalars, so the two of a Windows line break end one line and not none.
        func breaks(_ text: String) -> Int { text.unicodeScalars.reduce(0) { $0 + ($1 == "\n" ? 1 : 0) } }
        var line = 1 + breaks(prefix)
        return parts.indices.map { index in
            let start = line
            line += breaks(parts[index]) + (index < gaps.count ? breaks(gaps[index]) : 0)
            return start
        }
    }

    /// The number of lines, counting a trailing newline as starting one more line.
    static func lineCount(in text: String) -> Int {
        text.components(separatedBy: "\n").count
    }

    /// The text of one one-based line, or nil when the line is outside the text.
    static func line(at line: Int, in text: String) -> String? {
        let lines = text.components(separatedBy: "\n")
        guard line >= 1, line <= lines.count else { return nil }
        return lines[line - 1]
    }

    /// The one replacement that turns `old` into `new`: what lies between their common start and
    /// common end. The range counts UTF-16 units, as a text view does, and never splits a
    /// character.
    static func replacement(from old: String, to new: String) -> (range: NSRange, text: String) {
        let before = Array(old), after = Array(new)
        var start = 0
        while start < min(before.count, after.count), before[start] == after[start] { start += 1 }
        var end = 0
        while end < min(before.count, after.count) - start,
              before[before.count - 1 - end] == after[after.count - 1 - end] { end += 1 }
        let range = NSRange(location: String(before[..<start]).utf16.count,
                            length: String(before[start..<(before.count - end)]).utf16.count)
        return (range, String(after[start..<(after.count - end)]))
    }

    /// The lines of a read-only copy, the literal words in `literal` and each run in its own ink.
    /// An empty line keeps one space so it keeps its height.
    static func inkedLines(_ text: String, runs: [TranscriberEditorInkRun], literal: Color) -> [AttributedString] {
        var start = 0
        return text.components(separatedBy: "\n").map { line in
            var styled = AttributedString(line.isEmpty ? " " : line)
            styled.foregroundColor = literal
            let bounds = NSRange(location: start, length: line.utf16.count)
            for run in runs {
                let overlap = NSIntersectionRange(run.range, bounds)
                guard overlap.length > 0,
                      let range = Range(NSRange(location: overlap.location - start, length: overlap.length),
                                        in: styled) else { continue }
                styled[range].foregroundColor = run.ink.color
            }
            start += line.utf16.count + 1
            return styled
        }
    }

    /// The height of every line as a text view laid it out, from its top to the top of the next
    /// one. A line that wraps is as high as all its rows, so the number beside the line after it
    /// moves down with it. `pitch` is the height of a line on one row, which the empty last line
    /// takes because the layout holds no row for it.
    @MainActor
    static func lineHeights(of textView: NSTextView, pitch: CGFloat) -> [CGFloat] {
        guard let manager = textView.layoutManager, let container = textView.textContainer else { return [] }
        manager.ensureLayout(for: container)
        let source = textView.string as NSString
        var tops: [CGFloat] = []
        var bottom: CGFloat = 0
        var start = 0
        while true {
            guard start < source.length else {
                tops.append(bottom)
                bottom += pitch
                break
            }
            let rest = NSRange(location: start, length: source.length - start)
            let lineBreak = source.range(of: "\n", options: .literal, range: rest)
            let end = lineBreak.location == NSNotFound ? source.length : NSMaxRange(lineBreak)
            let glyphs = manager.glyphRange(forCharacterRange: NSRange(location: start, length: end - start),
                                            actualCharacterRange: nil)
            tops.append(bottom)
            // A line the layout holds no glyph for still keeps its row, so its number has a place.
            if glyphs.length == 0 { bottom += pitch }
            var glyph = glyphs.location
            while glyph < NSMaxRange(glyphs) {
                var row = NSRange(location: glyph, length: 0)
                let rect = manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: &row)
                bottom = max(bottom, rect.minY + max(rect.height, pitch))
                glyph = max(NSMaxRange(row), glyph + 1)
            }
            if lineBreak.location == NSNotFound { break }
            start = end
        }
        return tops.indices.map { ($0 + 1 < tops.count ? tops[$0 + 1] : bottom) - tops[$0] }
    }

    /// The line range of a character range, one-based and inclusive of both ends.
    static func lines(for range: Range<Int>, in text: String) -> ClosedRange<Int>? {
        guard let first = line(forCharacterOffset: range.lowerBound, in: text) else { return nil }
        let upperOffset = max(range.lowerBound, range.upperBound - 1)
        guard let last = line(forCharacterOffset: upperOffset, in: text) else { return nil }
        return first...max(first, last)
    }
}

// MARK: - 2b. INKS
/// How a marked run of the text reads beside the fixed words.
enum TranscriberEditorInk: Equatable {
    case placeholder, unknown

    var color: Color {
        switch self {
        case .placeholder: return TranscriberTheme.textPrimary
        case .unknown: return TranscriberTheme.destructiveText
        }
    }
}

/// One marked run, counted in UTF-16 units as a text view counts.
struct TranscriberEditorInkRun: Equatable {
    let range: NSRange
    let ink: TranscriberEditorInk
}

// MARK: - 3. VIEW
/// A line-numbered editor: a trailing-aligned gutter of line numbers, a hairline rule and a
/// native text view in the monospaced type, with an optional tinted band on the offending line.
/// A long line wraps, its number stays on its first row, and the well is as high as its text.
/// The editor keeps typing, dictation, input methods and undo as any native field does. A
/// read-only copy shows the same frame and numbers with selectable text.
struct TranscriberLineNumberedEditor: View {
    @Binding var text: String
    /// False draws the text as selectable read-only content, as a starter's layout reads.
    var isEditable = true
    /// The one-based line the error band marks, when the content is invalid.
    var highlightedLine: Int? = nil
    var minHeight: CGFloat = 0
    var placeholder: String? = nil
    var accessibilityLabel: String = "Line-numbered editor"
    /// Incremented by the owner to put the keyboard in the editor, as Go to error does.
    var focusRequest: Int = 0
    /// Names the document the text belongs to, so undo never crosses into another one.
    var documentID: String? = nil
    /// The marked runs of the text. With it the fixed words are drawn softer than the runs.
    var placeholderInks: ((String) -> [TranscriberEditorInkRun])? = nil
    @State private var isFocused = false
    /// The heights the native text view measured, one for each line.
    @State private var measuredHeights: [CGFloat] = []

    private var literalInk: Color {
        placeholderInks == nil ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary
    }

    static let editorFontSize: CGFloat = 13
    /// The leading added under every line, so a long layout reads as a list of lines.
    static let extraLineSpacing: CGFloat = 5
    /// The gutter keeps this width until the last line number needs more.
    private static let numberColumnMinimum: CGFloat = 20
    private static let textInsetVertical: CGFloat = 12

    private var lines: [String] { text.components(separatedBy: "\n") }

    /// The edge on the boundary of the well. An editable one rests or turns to the error ink as
    /// any boxed field does, and a read-only copy keeps the resting surface edge. The keyboard
    /// ring stands outside this edge, so the error ink stays in sight under it.
    static func edge(isEditable: Bool, isInvalid: Bool) -> (color: Color, width: CGFloat) {
        guard isEditable,
              let field = TranscriberFieldStyle.edge(chrome: .boxed, isFocused: false, isInvalid: isInvalid)
        else { return (TranscriberTheme.surfaceBorder, TranscriberTheme.hairline) }
        return field
    }

    /// The distance from one line to the next as the native text view lays it out: the font's
    /// own line height plus the added spacing. The gutter and the error band step by the same
    /// amount, so line 12 stays beside line 12 however long the layout runs.
    static var linePitch: CGFloat {
        let font = NSFont.monospacedSystemFont(ofSize: TranscriberTheme.textSize(editorFontSize), weight: .regular)
        return NSLayoutManager().defaultLineHeight(for: font) + rem(extraLineSpacing)
    }

    /// The height of each line. Until the text view has measured this text, every line counts as
    /// one row.
    private var lineHeights: [CGFloat] {
        let count = lines.count
        return measuredHeights.count == count ? measuredHeights : Array(repeating: Self.linePitch, count: count)
    }

    /// The width every line number takes: 20 points, or the digits of the last number.
    static func numberWidth(lineCount: Int) -> CGFloat {
        let digit = NSFont.monospacedSystemFont(ofSize: TranscriberTheme.textSize(editorFontSize), weight: .regular)
            .maximumAdvancement.width
        return max(rem(numberColumnMinimum), ceil(CGFloat(String(lineCount).count) * digit))
    }

    private var numberWidth: CGFloat { Self.numberWidth(lineCount: lines.count) }

    var body: some View {
        let inset = rem(Self.textInsetVertical)
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
        let edge = Self.edge(isEditable: isEditable, isInvalid: highlightedLine != nil)
        Group {
            if isEditable {
                editableLines
            } else {
                readOnlyLines
            }
        }
        .overlay(alignment: .topLeading) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(width: TranscriberTheme.hairline)
                .padding(.vertical, TranscriberTheme.spacing4 - inset)
                .padding(.leading, numberWidth + TranscriberTheme.spacing10)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, TranscriberTheme.spacing12)
        .padding(.vertical, inset)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        // The well is as high as its text. A parent that offers less would otherwise cut a row.
        .fixedSize(horizontal: false, vertical: true)
        .background(TranscriberTheme.backgroundDeep, in: shape)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(edge.color, lineWidth: edge.width)
                .allowsHitTesting(false)
        }
        // The ring is for the keyboard. After a click the caret alone says where typing goes.
        .transcriberFocusRing(shape, isFocused: isEditable && isFocused)
    }

    /// The gutter and the native text view, both stepping by the measured line heights.
    private var editableLines: some View {
        let heights = lineHeights
        let room = max(minHeight - rem(Self.textInsetVertical) * 2, 0)
        return HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .trailing, spacing: 0) {
                ForEach(Array(heights.enumerated()), id: \.offset) { index, height in
                    number(index + 1)
                        .frame(height: height, alignment: .topTrailing)
                }
            }
            .padding(.trailing, TranscriberTheme.spacing10)
            .accessibilityHidden(true)
            ZStack(alignment: .topLeading) {
                if text.isEmpty, let placeholder {
                    Text(placeholder)
                        .font(TranscriberTheme.font(size: Self.editorFontSize, design: .monospaced))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, TranscriberTheme.spacing4)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                TranscriberCodeEditor(
                    text: $text,
                    documentID: documentID,
                    fontSize: TranscriberTheme.textSize(Self.editorFontSize),
                    lineSpacing: rem(Self.extraLineSpacing),
                    pitch: Self.linePitch,
                    literalInk: literalInk,
                    inks: placeholderInks,
                    focusRequest: focusRequest,
                    accessibilityLabel: accessibilityLabel,
                    onFocusChange: { isFocused = $0 },
                    onLineHeights: { measuredHeights = $0 }
                )
                .frame(maxWidth: .infinity)
                .frame(height: max(heights.reduce(0, +), room))
            }
        }
        .background(alignment: .topLeading) {
            if let highlightedLine, heights.indices.contains(highlightedLine - 1) {
                errorBand
                    .frame(height: heights[highlightedLine - 1])
                    .offset(y: heights[..<(highlightedLine - 1)].reduce(0, +) - Self.bandLift)
            }
        }
    }

    /// The read-only copy: each number shares a row with its line, so the two stay together
    /// however the line wraps. The numbers are left out of what VoiceOver reads.
    private var readOnlyLines: some View {
        let inked = TranscriberLineNumberedEditorLogic.inkedLines(
            text, runs: placeholderInks?(text) ?? [], literal: literalInk)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(inked.enumerated()), id: \.offset) { index, line in
                HStack(alignment: .top, spacing: 0) {
                    number(index + 1)
                        .padding(.trailing, TranscriberTheme.spacing10)
                    Text(line)
                        .font(TranscriberTheme.font(size: Self.editorFontSize, design: .monospaced))
                        .lineSpacing(rem(Self.extraLineSpacing))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, rem(Self.extraLineSpacing))
                        .frame(maxWidth: .infinity, minHeight: Self.linePitch, alignment: .topLeading)
                        .padding(.leading, TranscriberTheme.spacing12 + TranscriberTheme.spacing4)
                }
                .background {
                    if highlightedLine == index + 1 { errorBand.offset(y: -Self.bandLift) }
                }
            }
        }
        .textSelection(.enabled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(text)
    }

    /// Half the space added under a line, which centres the band on the words.
    private static var bandLift: CGFloat { rem(extraLineSpacing) / 2 }

    /// The tint behind the offending line, over the full width of the well.
    private var errorBand: some View {
        Rectangle()
            .fill(TranscriberTheme.destructiveText.opacity(TranscriberTheme.destructiveTintRest))
            .padding(.horizontal, -TranscriberTheme.spacing12)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func number(_ line: Int) -> some View {
        TranscriberLineNumber(line: line, width: numberWidth, isError: highlightedLine == line)
    }
}

// MARK: - 3b. LINE NUMBER
/// One number of a gutter, the same beside the plain text and beside the drawn document.
struct TranscriberLineNumber: View {
    let line: Int
    let width: CGFloat
    var isError = false

    var body: some View {
        Text("\(line)")
            .font(TranscriberTheme.font(size: TranscriberLineNumberedEditor.editorFontSize, design: .monospaced))
            .monospacedDigit()
            .lineLimit(1)
            .foregroundStyle(isError ? TranscriberTheme.destructiveText : TranscriberTheme.textTertiary)
            .frame(width: width, alignment: .trailing)
            .textSelection(.disabled)
    }
}

// MARK: - 4. NATIVE TEXT VIEW
/// The text view behind the editable copy. The marked runs are coloured through temporary
/// layout attributes, which leave the text itself alone, so undo, dictation and input methods
/// work as in any field.
private struct TranscriberCodeEditor: NSViewRepresentable {
    @Binding var text: String
    let documentID: String?
    let fontSize: CGFloat
    let lineSpacing: CGFloat
    let pitch: CGFloat
    let literalInk: Color
    let inks: ((String) -> [TranscriberEditorInkRun])?
    let focusRequest: Int
    let accessibilityLabel: String
    let onFocusChange: (Bool) -> Void
    let onLineHeights: ([CGFloat]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> TranscriberCodeHostView {
        let frame = NSRect(x: 0, y: 0, width: 100, height: 100)
        let textView = TranscriberCodeTextView(frame: frame)
        // Temporary attributes live on the layout manager, which this also selects.
        _ = textView.layoutManager
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.isVerticallyResizable = false
        textView.isHorizontallyResizable = false
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainerInset = .zero
        textView.string = text
        context.coordinator.documentID = documentID
        textView.onFocusChange = { [weak coordinator = context.coordinator] focused in
            // Focus can move while SwiftUI is updating this view, so the state changes after it.
            DispatchQueue.main.async { coordinator?.parent.onFocusChange(focused) }
        }
        textView.onWidthChange = { [weak coordinator = context.coordinator, weak textView] in
            // SwiftUI is placing the view, so the heights follow after it.
            guard let textView else { return }
            coordinator?.reportLines(of: textView, now: false)
        }

        style(textView)
        return TranscriberCodeHostView(textView: textView)
    }

    func updateNSView(_ host: TranscriberCodeHostView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        let textView = host.textView
        coordinator.show(text, of: documentID, in: textView)
        style(textView)
        coordinator.reportLines(of: textView, now: false)
        if focusRequest != coordinator.focusRequest {
            coordinator.focusRequest = focusRequest
            // An owner that sets the count back to none asks for nothing.
            if focusRequest > 0 { textView.takeKeyboard() }
        }
    }

    private func style(_ textView: NSTextView) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = lineSpacing
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular),
            .foregroundColor: NSColor(literalInk),
            .paragraphStyle: paragraph,
        ]
        textView.typingAttributes = attributes
        textView.insertionPointColor = NSColor(TranscriberTheme.textPrimary)
        textView.setAccessibilityLabel(accessibilityLabel)
        // An input method owns the attributes of the text it is composing.
        if !textView.hasMarkedText(), let storage = textView.textStorage {
            storage.setAttributes(attributes, range: NSRange(location: 0, length: storage.length))
        }
        colour(textView)
    }

    fileprivate func colour(_ textView: NSTextView) {
        guard let layoutManager = textView.layoutManager else { return }
        let length = (textView.string as NSString).length
        layoutManager.removeTemporaryAttribute(.foregroundColor,
                                               forCharacterRange: NSRange(location: 0, length: length))
        for run in inks?(textView.string) ?? [] where NSMaxRange(run.range) <= length {
            layoutManager.addTemporaryAttribute(.foregroundColor, value: NSColor(run.ink.color),
                                                forCharacterRange: run.range)
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: TranscriberCodeEditor
        var documentID: String?
        var focusRequest = 0
        private let history = UndoManager()
        private var isApplying = false
        private var lineHeights: [CGFloat] = []

        init(_ parent: TranscriberCodeEditor) {
            self.parent = parent
        }

        /// Puts text that changed outside the view into it. Within one document the change can
        /// be undone, as a typed one can. Another document starts with an empty history.
        func show(_ text: String, of id: String?, in textView: TranscriberCodeTextView) {
            // Composition owns the marked range. Outside text waits for the commit, so a render
            // pass never rewrites the words an input method is still writing.
            guard !textView.hasMarkedText() else { return }
            let previous = documentID
            documentID = id
            // Saving a new draft names its document without changing it, so history stays.
            let isOtherDocument = previous != id && (previous != nil || textView.string != text)
            guard textView.string != text else {
                if isOtherDocument { history.removeAllActions() }
                return
            }
            isApplying = true
            defer { isApplying = false }
            // A selection change during this write is the shift the write caused, not a move
            // the person made, so owners reading the caret can tell the two apart.
            textView.appliesOutsideText = true
            defer { textView.appliesOutsideText = false }
            if isOtherDocument {
                textView.string = text
                history.removeAllActions()
                return
            }
            let change = TranscriberLineNumberedEditorLogic.replacement(from: textView.string, to: text)
            textView.breakUndoCoalescing()
            if textView.shouldChangeText(in: change.range, replacementString: change.text) {
                textView.textStorage?.replaceCharacters(in: change.range, with: change.text)
                textView.didChangeText()
            }
            textView.breakUndoCoalescing()
        }

        /// Hands the line heights to the gutter when they changed: at once while the operator
        /// types, so the well grows with the key, and after the pass while SwiftUI updates.
        @MainActor
        fileprivate func reportLines(of textView: NSTextView, now: Bool) {
            guard (textView as? TranscriberCodeTextView)?.hasItsWidth == true else { return }
            let heights = TranscriberLineNumberedEditorLogic.lineHeights(of: textView, pitch: parent.pitch)
            guard heights != lineHeights else { return }
            lineHeights = heights
            if now {
                parent.onLineHeights(heights)
            } else {
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.parent.onLineHeights(self.lineHeights)
                }
            }
        }

        func undoManager(for view: NSTextView) -> UndoManager? { history }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.colour(textView)
            if !isApplying { parent.text = textView.string }
            reportLines(of: textView, now: !isApplying)
        }
    }
}

/// The frame around the text view, which is as high as its text. It is no scroll view: a clip
/// view can be moved by the text view to keep its caret in sight, and then every number stands
/// beside the wrong words. The wheel goes on to the page.
private final class TranscriberCodeHostView: NSView {
    let textView: TranscriberCodeTextView

    init(textView: TranscriberCodeTextView) {
        self.textView = textView
        super.init(frame: textView.frame)
        addSubview(textView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        fillWithText()
    }

    override func layout() {
        super.layout()
        fillWithText()
    }

    private func fillWithText() {
        textView.setFrameOrigin(.zero)
        textView.setFrameSize(bounds.size)
    }
}

/// A text view that reports when a selection change came from text applied from outside, so an
/// owner does not read the caret that write moved as a caret the person moved.
protocol TranscriberOutsideTextReporting: AnyObject {
    /// True while text from outside is being applied, so a selection change now is that write's.
    var appliesOutsideText: Bool { get set }
}

private final class TranscriberCodeTextView: NSTextView, TranscriberOutsideTextReporting {
    var onFocusChange: ((Bool) -> Void)?
    /// Called when the text got another width to wrap in.
    var onWidthChange: (() -> Void)?
    var appliesOutsideText = false
    /// False until the view stands in its place. The width it is built with says nothing about
    /// where a line wraps.
    private(set) var hasItsWidth = false
    private var wantsKeyboard = false

    /// The frame around this view is as high as its text, so only the page around it can follow
    /// the caret.
    override func scrollRangeToVisible(_ range: NSRange) {
        guard let layoutManager, let textContainer, let page = superview?.superview else { return }
        let glyphs = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        var rect = layoutManager.boundingRect(forGlyphRange: glyphs, in: textContainer)
            .offsetBy(dx: textContainerOrigin.x, dy: textContainerOrigin.y)
        if glyphs.location >= layoutManager.numberOfGlyphs { rect = layoutManager.extraLineFragmentRect }
        rect.size = NSSize(width: max(rect.width, 1), height: max(rect.height, font?.boundingRectForFont.height ?? 1))
        page.scrollToVisible(convert(rect, to: page))
    }

    /// Takes the keyboard now, or once the view stands in a window. A view that was just built
    /// has none yet and cannot hold it.
    func takeKeyboard() {
        wantsKeyboard = window == nil
        window?.makeFirstResponder(self)
    }

    override func setFrameSize(_ newSize: NSSize) {
        let changes = newSize.width != frame.width
        super.setFrameSize(newSize)
        guard changes else { return }
        hasItsWidth = true
        onWidthChange?()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard wantsKeyboard, window != nil else { return }
        // The window is still putting the view in place, so the keyboard moves after it.
        DispatchQueue.main.async { [weak self] in self?.takeKeyboard() }
    }

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted { onFocusChange?(true) }
        return accepted
    }

    override func resignFirstResponder() -> Bool {
        let accepted = super.resignFirstResponder()
        if accepted { onFocusChange?(false) }
        return accepted
    }
}
