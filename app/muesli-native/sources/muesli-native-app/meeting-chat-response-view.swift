// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Response View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import MuesliCore
import AIElementsSwift

/// Muesli owns source validation and link policy; the shared library owns Markdown layout.
/// The answer reaches the block parser as written, so fenced code stays verbatim and a `<br>`
/// can break a table cell's line. The link and tag policy runs on each run of inline text.
struct MeetingChatAnswerView: View {
    let answer: String
    let citations: [MeetingChatCitation]
    /// Find in chat's words, marked in the answer as they are in the question. Empty marks none.
    var highlightTerms: [String] = []

    var body: some View {
        AIResponse(answer) { text in
            MuesliSearchHighlightLogic.highlighted(
                MeetingChatView.attributedAnswer(text, citations: citations), terms: highlightTerms)
        }
        .font(MuesliTheme.reading())
    }
}

/// The text the Copy action takes from an answer: the selected answer text when there is a
/// selection, otherwise the whole answer.
enum MeetingChatAnswerSelection {
    static func clipboardText(whole: String, selected: String?) -> String {
        guard let selected, !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return whole }
        return selected
    }

    static func hasSelection(_ selected: String?) -> Bool {
        guard let selected else { return false }
        return !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

// Preserve the app's parser-facing tests while keeping implementation in the reusable package.
typealias MeetingChatMarkdownBlock = AIMarkdownBlock

extension MuesliMetrics {
    /// The AI Elements tokens every Chat surface draws answers with at this scale: the raised
    /// surface, the hairline edge, the accent text, the notes' reading heading scale and its
    /// inks, so a heading of each level reads as it does in notes off the page edge, and the theme's
    /// monospaced face for code, so code follows the zoom as the text beside it does.
    var chatElements: AIElementsTheme {
        AIElementsTheme(surface: MuesliTheme.backgroundRaised, border: MuesliTheme.surfaceBorder,
                        accent: MuesliTheme.accentText, focus: MuesliTheme.accentText, muted: MuesliTheme.textSecondary,
                        textFont: { font(size: $0, weight: $1) },
                        heading: title3(), subheading: headline(),
                        headingFont: { level in
                            let step = MeetingNotesHeadingScale.step(level: level, onPage: false)
                            return font(size: step.size, weight: step.weight)
                        },
                        headingIsSecondary: { MeetingNotesHeadingScale.step(level: $0, onPage: false).secondaryInk },
                        codeFont: { font(size: $0, design: .monospaced) },
                        metric: { rem($0) })
    }
}

extension MeetingChatView {
    static func attributedAnswer(_ raw: String, citations: [MeetingChatCitation]) -> AttributedString {
        var markdown = MeetingChatClient.displayText(raw)
        for (index, source) in citations.enumerated() { markdown = markdown.replacingOccurrences(of: "[[\(source.sourceKey)]]", with: "[[\(index + 1)]](muesli-citation:///\(source.sourceKey))") }
        var attributed = (try? AttributedString(markdown: markdown, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(markdown)
        for run in Array(attributed.runs) {
            if let link = run.link, link.scheme != "muesli-citation" || !citations.contains(where: { String(link.path.dropFirst()) == $0.sourceKey }) { attributed[run.range].link = nil }
        }
        for run in Array(attributed.runs) where run.link != nil {
            attributed[run.range].underlineStyle = .single
        }
        for run in Array(attributed.runs) where run.inlinePresentationIntent?.contains(.code) == true {
            attributed[run.range].font = .system(size: 14, design: .monospaced)
        }
        return attributed
    }
}
