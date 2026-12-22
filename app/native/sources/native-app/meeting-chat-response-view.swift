// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Response View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

/// Transcriber owns source validation and link policy; the design system owns Markdown layout.
/// The answer reaches the block parser as written, so fenced code stays verbatim and a `<br>`
/// can break a table cell's line. The link and tag policy runs on each run of inline text.
struct MeetingChatAnswerView: View {
    let answer: String
    let citations: [MeetingChatCitation]
    /// Find in chat's words, marked in the answer as they are in the question. Empty marks none.
    var highlightTerms: [String] = []

    var body: some View {
        TranscriberMarkdownResponse(answer) { text in
            TranscriberSearchHighlightLogic.highlighted(
                MeetingChatView.attributedAnswer(text, citations: citations), terms: highlightTerms)
        }
        .font(TranscriberTheme.reading())
    }
}

// Preserve the app's parser-facing tests while keeping implementation in the reusable package.
typealias MeetingChatMarkdownBlock = TranscriberMarkdownBlock

extension TranscriberMetrics {
    /// The AI Elements tokens every Chat surface draws answers with at this scale: the raised
    /// surface, the hairline edge, the accent text, the notes' reading heading scale and its
    /// inks, the exported Markdown heading and block spacing roles, and the theme's monospaced
    /// face for code, so code follows the zoom as the text beside it does.
    var chatElements: TranscriberChatTheme {
        TranscriberChatTheme(surface: TranscriberTheme.backgroundRaised, border: TranscriberTheme.surfaceBorder,
                        accent: TranscriberTheme.accentText, focus: TranscriberTheme.accentText, muted: TranscriberTheme.textSecondary,
                        textFont: { font(size: $0, weight: $1) },
                        heading: title3(), subheading: headline(),
                        headingFont: { level in
                            let step = MeetingNotesHeadingScale.step(level: level, onPage: false)
                            return font(size: step.size, weight: step.weight)
                        },
                        headingIsSecondary: { MeetingNotesHeadingScale.step(level: $0, onPage: false).secondaryInk },
                        codeFont: { font(size: $0, design: .monospaced) },
                        metric: { rem($0) },
                        headingSpacing: { level in markdownHeadingTop(level: level) },
                        blockSpacing: markdownBlockSpacing,
                        blankHeight: markdownBlankHeight)
    }
}

extension MeetingChatView {
    /// A link to a chat source, in the current scheme or the one earlier builds rendered.
    static func isCitation(_ url: URL) -> Bool {
        url.scheme == "transcriber-citation" || url.scheme == LegacyIdentityTable.citationScheme
    }

    static func attributedAnswer(_ raw: String, citations: [MeetingChatCitation]) -> AttributedString {
        var markdown = MeetingChatClient.displayText(raw)
        for (index, source) in citations.enumerated() { markdown = markdown.replacingOccurrences(of: "[[\(source.sourceKey)]]", with: "[[\(index + 1)]](transcriber-citation:///\(source.sourceKey))") }
        var attributed = (try? AttributedString(markdown: markdown, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(markdown)
        for run in Array(attributed.runs) {
            if let link = run.link, !Self.isCitation(link) || !citations.contains(where: { String(link.path.dropFirst()) == $0.sourceKey }) { attributed[run.range].link = nil }
        }
        for run in Array(attributed.runs) where run.link != nil {
            attributed[run.range].underlineStyle = .single
        }
        for run in Array(attributed.runs) where run.inlinePresentationIntent?.contains(.code) == true {
            attributed[run.range].font = TranscriberTheme.inlineCode()
        }
        return attributed
    }
}
