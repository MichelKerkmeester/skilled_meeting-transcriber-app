// ───────────────────────────────────────────────────────────────
// MODULE: Chat Markdown Answer Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

private enum ChatMarkdownTestSources {
    static func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }

}

@Suite("Chat answer markdown")
struct ChatAnswerMarkdownTests {
    @Test("markdown links are underlined and task glyphs stay read-only, out of the tab order and spoken as text")
    func markdownLinkFocusAndTaskListAccessibility() throws {
        let source = MeetingChatCitation(
            sourceKey: "S1", meetingID: 1, title: "Planning", startDate: .distantPast,
            kind: .transcript, excerpt: "Ship Friday", range: .init(location: 0, length: 11), revision: "r1")
        let answer = MeetingChatView.attributedAnswer("See [[S1]] and run `transcriber-cli meetings list`.", citations: [source])
        var underlined = 0
        var inlineCode = 0
        typealias FontAttribute = AttributeScopes.SwiftUIAttributes.FontAttribute
        for run in answer.runs {
            if run.link != nil, let style = answer[run.range].underlineStyle {
                #expect(style == .single)
                underlined += 1
            }
            if run.inlinePresentationIntent?.contains(.code) == true {
                inlineCode += 1
                #expect(run[FontAttribute.self] != nil)
            }
        }
        #expect(underlined == 1)
        #expect(inlineCode == 1)
        let response = try ChatMarkdownTestSources.source("design-system/organisms/markdown-response.swift")
        #expect(response.contains("result[run.range].underlineStyle = .single"))
        #expect(response.contains("result[run.range].foregroundColor = theme.accent"))
        #expect(response.contains("result[run.range].font = theme.codeFont(14)"))
        #expect(response.contains("private func taskMark(checked: Bool)"))
        // Guards an open task drawn as the same ring a nested bullet has.
        #expect(response.contains("RoundedRectangle(cornerRadius: theme.cornerTask)"))
        #expect(response.contains("TranscriberTheme.borderStrong"))
        #expect(!response.contains("Circle()"))
        #expect(response.contains(".accessibilityLabel(checked ? \"Done\" : \"Not done\")"))
        #expect(response.contains(".accessibilityAddTraits(.isStaticText)"))
        #expect(!response.contains("TranscriberPhosphorIcon(checked ? .checkSquare : .square"))
        #expect(!response.contains(".accessibilityAddTraits(.isButton)"))
        let view = try ChatMarkdownTestSources.source("meeting-chat-response-view.swift")
        #expect(view.contains("TranscriberSearchHighlightLogic.highlighted"))
        #expect(view.contains("attributed[run.range].font = TranscriberTheme.inlineCode()"))
        #expect(!view.contains(".system(size: 14, design: .monospaced)"))
    }

    /// Guards task text starting further right than bulleted text once the window is zoomed.
    @Test("the list's columns scale once with the zoom and hold the task box")
    func listColumnsFollowTheZoom() throws {
        for factor in [1, 1.5, 2] as [CGFloat] {
            let columns = TranscriberMarkdownListColumns { $0 * factor }
            #expect(columns.marker == 14 * factor)
            #expect(columns.textColumn(depth: 1) == (16 + 14 + 8) * factor)
            #expect(11 * factor <= columns.marker)
        }
        let response = try ChatMarkdownTestSources.source("design-system/organisms/markdown-response.swift")
        // The bullet, the number, the task box and the held blocks take the same column.
        #expect(response.components(separatedBy: "minWidth: listColumns.marker").count == 4)
        #expect(response.contains("minWidth: columns.marker, spacing: columns.spacing"))
    }

    /// Guards a numbered item whose text starts a point or two right of the bulleted one above it.
    @Test("one digit numbers keep the mark column and longer lists widen it together")
    func numbersKeepTheMarkColumn() {
        #expect(TranscriberMarkdownNumberMark.keepsMarkColumn(widest: "1."))
        #expect(TranscriberMarkdownNumberMark.keepsMarkColumn(widest: "9."))
        #expect(!TranscriberMarkdownNumberMark.keepsMarkColumn(widest: "10."))
    }

    @Test("parent headings get extra space before any smaller heading and all six levels stay distinct")
    func markdownHeadingSpacing() throws {
        let metrics = TranscriberMetrics.fixed
        let padding = (1...6).map { metrics.markdownHeadingTop(level: $0) }
        #expect(padding == padding.sorted(by: >))
        #expect(Set(padding).count == 6)
        #expect(metrics.markdownHeadingTop(level: 0) == padding[0])
        #expect(metrics.markdownHeadingTop(level: 9) == padding[5])
        #expect((1...6).map { TranscriberMetrics(factor: 2).markdownHeadingTop(level: $0) } == padding.map { $0 * 2 })
        let theme = metrics.chatElements
        #expect((1...6).map { theme.headingSpacing($0) } == padding)
        #expect(theme.blockSpacing == metrics.markdownBlockSpacing)
        #expect(theme.blankHeight == metrics.markdownBlankHeight)
        #expect(metrics.markdownBlockSpacing == 6)
        #expect(metrics.markdownBlankHeight == 4)
        let steps = (1...6).map { MeetingNotesHeadingScale.step(level: $0, onPage: false) }
        let signatures = steps.map { "\($0.size)|\($0.weight)|\($0.secondaryInk)" }
        #expect(Set(signatures).count == 6)
        let response = try ChatMarkdownTestSources.source("design-system/organisms/markdown-response.swift")
        #expect(!response.contains("AIMarkdownHeadingSpacing"))
        #expect(response.contains(".padding(.top, theme.headingSpacing(level))"))
        #expect(response.contains("spacing: theme.blockSpacing"))
        #expect(response.contains("frame(height: theme.blankHeight)"))
    }

    @Test("a short column keeps its header whole where the pane holds it, and the long column takes the rest")
    func headersStayWhole() {
        // Area, Owner, a Status of long text and Crash rate, whose header is wider than its words.
        let natural: [CGFloat] = [111, 58, 260, 83]
        let words: [CGFloat] = [88, 58, 70, 52]
        let headers: [CGFloat] = [48, 58, 58, 83]
        func widths(_ offered: CGFloat?) -> [CGFloat] {
            TranscriberMarkdownTableLayout.columnWidths(natural: natural, longestWords: words, headers: headers,
                                                        minColumnWidth: 40, offered: offered)
        }
        let roomy = widths(330)
        #expect(roomy[1] == 58 && roomy[3] == 83)
        #expect(roomy[2] > roomy[0])
        #expect(abs(roomy.reduce(0, +) - 330) < 0.001)
        // Without room for the header it wraps, and the table still stays inside the pane.
        let tight = widths(294)
        #expect(tight[3] < 83)
        #expect(zip(tight, words).allSatisfy { $0 >= $1 })
        #expect(abs(tight.reduce(0, +) - 294) < 0.001)
        #expect(widths(nil) == words)
    }

    @Test("long commands and wide tables wrap or scroll at the actual 420 point pane width")
    func markdownWrapsAt420() throws {
        let natural: [CGFloat] = [260, 260, 260, 260]
        let words: [CGFloat] = [90, 80, 70, 60]
        let widths = TranscriberMarkdownTableLayout.columnWidths(natural: natural, longestWords: words,
                                                        minColumnWidth: 72, offered: 420)
        #expect(abs(widths.reduce(0, +) - 420) < 0.001)
        #expect(widths.allSatisfy { $0 >= 72 })
        let narrow = TranscriberMarkdownTableLayout.columnWidths(natural: natural, longestWords: words,
                                                        minColumnWidth: 72, offered: 300)
        #expect(narrow.allSatisfy { $0 >= 72 })
        #expect(narrow.reduce(0, +) > 300)
        let layout = try ChatMarkdownTestSources.source("design-system/organisms/markdown-layout.swift")
        #expect(layout.contains("public struct TranscriberMarkdownBox"))
        #expect(layout.contains("ScrollView(.horizontal)"))
        #expect(layout.contains("public struct TranscriberMarkdownTableLayout"))
        let response = try ChatMarkdownTestSources.source("design-system/organisms/markdown-response.swift")
        #expect(response.contains("fillsWidth: true"))
        #expect(response.contains("maximumColumnWidth: CGFloat = 260"))
        #expect(response.contains("maxColumnWidth: theme.metric(Self.maximumColumnWidth)"))
        #expect(response.contains(".textSelection(.enabled)"))
    }

    @Test("selecting answer text exposes Copy through Actions and the keyboard and the gaps tighten before type shrinks")
    func markdownSelectionExposesCopy() throws {
        let view = try ChatMarkdownTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("MeetingChatCopyButton(text: MeetingChatExporter.clipboardText(turn: turn))"))
        #expect(view.contains("private struct HoverMessageActions"))
        // Each action takes the focus itself, and the row shows them once one holds it.
        #expect(view.contains(".focused(focus, equals: .copy)"))
        #expect(view.contains("focusedAction != nil"))
        // Guards a newest answer that ends in an empty gap until the pointer finds Copy and Export.
        #expect(view.contains("isPinned: isNewest && !turn.state.isPending"))
        #expect(view.contains("NSPasteboard.general.clearContents()"))
        #expect(view.contains("spacing: TranscriberTheme.spacing12"))
        #expect(!view.contains("selectionAware"))
        #expect(!view.contains("firstResponder"))
        let copyStart = view.range(of: "private struct MeetingChatCopyButton")?.upperBound ?? view.startIndex
        let copyButton = String(view[copyStart...])
        #expect(copyButton.contains("NSPasteboard.general.setString(text, forType: .string)"))
        let responseView = try ChatMarkdownTestSources.source("meeting-chat-response-view.swift")
        #expect(!responseView.contains("MeetingChatAnswerSelection"))
        let response = try ChatMarkdownTestSources.source("design-system/organisms/markdown-response.swift")
        #expect(!response.contains("private static let blockSpacing"))
        #expect(!response.contains("private static let blankHeight"))
        #expect(response.contains("theme.blockSpacing"))
        #expect(response.contains("theme.blankHeight"))
    }
}
