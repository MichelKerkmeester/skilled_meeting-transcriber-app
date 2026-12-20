// ───────────────────────────────────────────────────────────────
// MODULE: Chat Markdown Answer Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
import AIElementsSwift
@testable import MuesliCore
@testable import MuesliNativeApp

private enum ChatMarkdownTestSources {
    static func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }

    static func packageSource(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("ai-elements-swift/sources/ai-elements-swift/" + name)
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
        let answer = MeetingChatView.attributedAnswer("See [[S1]] and run `muesli-cli meetings list`.", citations: [source])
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
        let response = try ChatMarkdownTestSources.packageSource("ai-response.swift")
        #expect(response.contains("result[run.range].underlineStyle = .single"))
        #expect(response.contains("result[run.range].foregroundColor = theme.accent"))
        #expect(response.contains("result[run.range].font = theme.codeFont(14)"))
        #expect(response.contains("private func taskMark(checked: Bool)"))
        #expect(response.contains(".accessibilityLabel(checked ? \"Done\" : \"Not done\")"))
        #expect(response.contains(".accessibilityAddTraits(.isStaticText)"))
        #expect(!response.contains("AIIcon(checked ? .checkSquare : .square"))
        #expect(!response.contains(".accessibilityAddTraits(.isButton)"))
        let view = try ChatMarkdownTestSources.source("meeting-chat-response-view.swift")
        #expect(view.contains("MuesliSearchHighlightLogic.highlighted"))
        #expect(view.contains("attributed[run.range].font = MuesliTheme.inlineCode()"))
        #expect(!view.contains(".system(size: 14, design: .monospaced)"))
    }

    @Test("parent headings get extra space before any smaller heading and all six levels stay distinct")
    func markdownHeadingSpacing() throws {
        let metrics = MuesliMetrics.fixed
        let padding = (1...6).map { metrics.markdownHeadingTop(level: $0) }
        #expect(padding == padding.sorted(by: >))
        #expect(Set(padding).count == 6)
        #expect(metrics.markdownHeadingTop(level: 0) == padding[0])
        #expect(metrics.markdownHeadingTop(level: 9) == padding[5])
        #expect((1...6).map { MuesliMetrics(factor: 2).markdownHeadingTop(level: $0) } == padding.map { $0 * 2 })
        let theme = metrics.chatElements
        #expect((1...6).map { theme.headingSpacing($0) } == padding)
        #expect(theme.blockSpacing == metrics.markdownBlockSpacing)
        #expect(theme.blankHeight == metrics.markdownBlankHeight)
        #expect(metrics.markdownBlockSpacing == 6)
        #expect(metrics.markdownBlankHeight == 4)
        let steps = (1...6).map { MeetingNotesHeadingScale.step(level: $0, onPage: false) }
        let signatures = steps.map { "\($0.size)|\($0.weight)|\($0.secondaryInk)" }
        #expect(Set(signatures).count == 6)
        let response = try ChatMarkdownTestSources.packageSource("ai-response.swift")
        #expect(!response.contains("AIMarkdownHeadingSpacing"))
        #expect(response.contains(".padding(.top, theme.headingSpacing(level))"))
        #expect(response.contains("spacing: theme.blockSpacing"))
        #expect(response.contains("frame(height: theme.blankHeight)"))
    }

    @Test("long commands and wide tables wrap or scroll at the actual 420 point pane width")
    func markdownWrapsAt420() throws {
        let natural: [CGFloat] = [260, 260, 260, 260]
        let words: [CGFloat] = [90, 80, 70, 60]
        let widths = AIMarkdownTableLayout.columnWidths(natural: natural, longestWords: words,
                                                        minColumnWidth: 72, offered: 420)
        #expect(abs(widths.reduce(0, +) - 420) < 0.001)
        #expect(widths.allSatisfy { $0 >= 72 })
        let narrow = AIMarkdownTableLayout.columnWidths(natural: natural, longestWords: words,
                                                        minColumnWidth: 72, offered: 300)
        #expect(narrow.allSatisfy { $0 >= 72 })
        #expect(narrow.reduce(0, +) > 300)
        let layout = try ChatMarkdownTestSources.packageSource("ai-markdown-layout.swift")
        #expect(layout.contains("public struct AIMarkdownBox"))
        #expect(layout.contains("ScrollView(.horizontal)"))
        #expect(layout.contains("public struct AIMarkdownTableLayout"))
        let response = try ChatMarkdownTestSources.packageSource("ai-response.swift")
        #expect(response.contains("fillsWidth: true"))
        #expect(response.contains("maxColumnWidth: theme.metric(260)"))
        #expect(response.contains(".textSelection(.enabled)"))
    }

    @Test("selecting answer text exposes Copy through Actions and the keyboard and the gaps tighten before type shrinks")
    func markdownSelectionExposesCopy() throws {
        let view = try ChatMarkdownTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("MeetingChatCopyButton(text: MeetingChatExporter.clipboardText(turn: turn))"))
        #expect(view.contains("private struct HoverMessageActions"))
        #expect(view.contains(".focused($focused)"))
        #expect(view.contains("NSPasteboard.general.clearContents()"))
        #expect(view.contains("spacing: MuesliTheme.spacing12"))
        #expect(!view.contains("selectionAware"))
        #expect(!view.contains("firstResponder"))
        let copyStart = view.range(of: "private struct MeetingChatCopyButton")?.upperBound ?? view.startIndex
        let copyButton = String(view[copyStart...])
        #expect(copyButton.contains("NSPasteboard.general.setString(text, forType: .string)"))
        let responseView = try ChatMarkdownTestSources.source("meeting-chat-response-view.swift")
        #expect(!responseView.contains("MeetingChatAnswerSelection"))
        let response = try ChatMarkdownTestSources.packageSource("ai-response.swift")
        #expect(!response.contains("private static let blockSpacing"))
        #expect(!response.contains("private static let blankHeight"))
        #expect(response.contains("theme.blockSpacing"))
        #expect(response.contains("theme.blankHeight"))
    }
}
