// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Line Numbered Editor
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared line-numbered text editor: a gutter with line numbers, a monospaced text area
// and an optional error line band marked in the warning ink, so an invalid line can be named
// and jumped to beside the field that holds it.
// MARK: - 1. IMPORTS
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
        return text[..<end].reduce(1) { $0 + ($1 == "\n" ? 1 : 0) }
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

    /// The line range of a character range, one-based and inclusive of both ends.
    static func lines(for range: Range<Int>, in text: String) -> ClosedRange<Int>? {
        guard let first = line(forCharacterOffset: range.lowerBound, in: text) else { return nil }
        let upperOffset = max(range.lowerBound, range.upperBound - 1)
        guard let last = line(forCharacterOffset: upperOffset, in: text) else { return nil }
        return first...max(first, last)
    }
}

// MARK: - 3. VIEW
/// A line-numbered editor: a trailing-aligned gutter of line numbers beside a native text editor
/// in the monospaced type, with an optional tinted band on the offending line. The editor keeps
/// typing, dictation, input methods and undo as any native field does.
struct TranscriberLineNumberedEditor: View {
    @Binding var text: String
    /// The one-based line the error band marks, when the content is invalid.
    var highlightedLine: Int? = nil
    var minHeight: CGFloat = 0
    var placeholder: String? = nil
    var accessibilityLabel: String = "Line-numbered editor"
    /// Incremented by the owner to put the keyboard in the editor, as Go to error does.
    var focusRequest: Int = 0
    @FocusState private var isFocused: Bool

    private static let editorFontSize: CGFloat = 12
    private static let lineHeight: CGFloat = 16
    private static let textInsetVertical: CGFloat = 8

    private var lines: [String] { text.components(separatedBy: "\n") }

    private var contentHeight: CGFloat {
        let needed = CGFloat(max(lines.count, 1)) * rem(Self.lineHeight) + rem(Self.textInsetVertical * 2)
        return max(needed, minHeight)
    }

    var body: some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
            gutter
            ZStack(alignment: .topLeading) {
                if let highlightedLine, highlightedLine >= 1, highlightedLine <= lines.count {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .fill(TranscriberTheme.destructiveText.opacity(TranscriberTheme.destructiveTintRest))
                        .frame(height: rem(Self.lineHeight))
                        .offset(y: rem(Self.textInsetVertical) + CGFloat(highlightedLine - 1) * rem(Self.lineHeight))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if text.isEmpty, let placeholder {
                    Text(placeholder)
                        .font(TranscriberTheme.font(size: Self.editorFontSize, design: .monospaced))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .padding(.top, rem(Self.textInsetVertical))
                        .padding(.leading, TranscriberTheme.spacing4)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                TextEditor(text: $text)
                    .font(TranscriberTheme.font(size: Self.editorFontSize, design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .focused($isFocused)
                    .accessibilityLabel(accessibilityLabel)
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing8)
        .padding(.vertical, TranscriberTheme.spacing6)
        .frame(maxWidth: .infinity, minHeight: contentHeight, alignment: .topLeading)
        .background(TranscriberTheme.backgroundBase, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(
                    highlightedLine == nil ? TranscriberTheme.surfaceBorder : TranscriberTheme.destructiveText,
                    lineWidth: TranscriberTheme.hairline
                )
                .allowsHitTesting(false)
        }
        .onChange(of: focusRequest) { _, _ in
            isFocused = true
        }
    }

    private var gutter: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach(Array(lines.enumerated()), id: \.offset) { index, _ in
                Text("\(index + 1)")
                    .font(TranscriberTheme.metadata())
                    .monospacedDigit()
                    .foregroundStyle(highlightedLine == index + 1 ? TranscriberTheme.destructiveText : TranscriberTheme.textTertiary)
                    .frame(height: rem(Self.lineHeight), alignment: .trailing)
            }
        }
        .padding(.top, rem(Self.textInsetVertical))
        .frame(minWidth: rem(22), alignment: .trailing)
        .accessibilityHidden(true)
    }
}
