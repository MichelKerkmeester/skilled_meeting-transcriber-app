// ───────────────────────────────────────────────────────────────
// MODULE: Quill Answer Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The black Quill answer surface under the notch and its layout model: 16 point bottom corners
// and inset, a 12 point question, the answer on a 21 point line height, a 10 point question gap,
// a 12 point footer gap and the footer actions pinned below the scrolling answer. The layout
// stays at actual size under the main window zoom, so lengths are plain points and theme sizes
// come from `TranscriberTheme.fixed`.
import AppKit
import SwiftUI

struct QuillAssistantView: View {
    let answer: String
    let question: String?
    let contentHeight: CGFloat
    let onFollowUp: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: QuillAssistantLayout.spacing) {
            ScrollView {
                QuillAssistantContent(answer: answer, question: question)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: contentHeight)
            QuillAssistantFooter(answer: answer, onFollowUp: onFollowUp, onDismiss: onDismiss)
        }
        .padding(QuillAssistantLayout.padding)
        .foregroundStyle(TranscriberTheme.textPrimary)
        .background(TranscriberTheme.backgroundDeep)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: QuillAssistantLayout.cornerRadius,
                                          bottomTrailingRadius: QuillAssistantLayout.cornerRadius))
        .preferredColorScheme(.dark)
    }
}

/// The same content is measured and rendered, so Markdown and wrapped text size
/// the panel naturally. Only long answers scroll; the notch owns title/dismissal.
struct QuillAssistantContent: View {
    let answer: String
    let question: String?

    var body: some View {
        VStack(alignment: .leading, spacing: QuillAssistantLayout.questionGap) {
            if let question, !question.isEmpty {
                Text(question).font(TranscriberTheme.fixed.caption())
                    .foregroundStyle(.white.opacity(TranscriberTheme.opacityStrong))
                    .lineLimit(3).help(question)
            }
            TranscriberMarkdownResponse(answer).font(TranscriberTheme.fixed.body())
                .lineSpacing(QuillAssistantLayout.answerLineExtra)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
        .chatTheme(TranscriberTheme.fixed.chatElements)
    }
}

@MainActor
enum QuillAssistantLayout {
    static let padding: CGFloat = 16
    static let footerHeight: CGFloat = 26
    static let footerActionGap: CGFloat = 12
    static let spacing: CGFloat = 12
    static let questionGap: CGFloat = 10
    static let answerLineExtra: CGFloat = 4
    static let minimumHeight: CGFloat = 96
    static let maximumHeight: CGFloat = 420
    static let cornerRadius: CGFloat = 16
    static let footerActionGlyphGap: CGFloat = 5
    static var chromeHeight: CGFloat { padding * 2 + footerHeight + spacing }

    static func contentHeight(answer: String, question: String?, width: CGFloat) -> CGFloat {
        let measure = NSHostingView(rootView: QuillAssistantContent(answer: answer, question: question)
            .frame(width: max(1, width - padding * 2))
            .fixedSize(horizontal: false, vertical: true))
        return ceil(measure.fittingSize.height)
    }

    /// The panel height stays within 96 and 420 points: a short or two-line answer fits its
    /// content with the board gaps, and a long answer scrolls under a fixed footer.
    static func height(contentHeight: CGFloat, maximumHeight: CGFloat = maximumHeight) -> CGFloat {
        let limit = min(max(minimumHeight, maximumHeight), QuillAssistantLayout.maximumHeight)
        return min(limit, max(minimumHeight, contentHeight + chromeHeight))
    }
}

/// The footer row of the answer panel: Copy on the left with inline Copied feedback, then the
/// labelled New conversation control with its pencil glyph, grouped apart by a gap from the
/// bordered Follow up capsule with its microphone glyph.
struct QuillAssistantFooter: View {
    let answer: String
    let onFollowUp: () -> Void
    let onDismiss: () -> Void
    @State private var copied = false

    var body: some View {
        HStack(spacing: QuillAssistantLayout.footerActionGap) {
            Button {
                NSPasteboard.general.clearContents()
                copied = NSPasteboard.general.setString(answer, forType: .string)
                if copied { ProductAnalytics.event(.quill, .result_action, fields: [.action: .copy]) }
            } label: {
                HStack(spacing: QuillAssistantLayout.footerActionGlyphGap) {
                    TranscriberIcon(copied ? .check : .copy)
                    Text(copied ? "Copied" : "Copy")
                }
            }
            .accessibilityLabel(copied ? "Copied" : "Copy")
            Spacer(minLength: QuillAssistantLayout.footerActionGap)
            Button(action: onDismiss) {
                HStack(spacing: QuillAssistantLayout.footerActionGlyphGap) {
                    TranscriberIcon(.notePencil)
                    Text("New conversation")
                }
            }
            .accessibilityLabel("New conversation")
            .help("New conversation")
            Button(action: onFollowUp) {
                HStack(spacing: QuillAssistantLayout.footerActionGlyphGap) {
                    TranscriberIcon(.microphone)
                    Text("Follow up")
                }
            }
            .buttonStyle(.transcriber(.secondary, size: .compact, shape: .capsule))
            .accessibilityLabel("Follow up")
        }
        .font(TranscriberTheme.fixed.caption())
        .foregroundStyle(.white.opacity(TranscriberTheme.opacityStrong))
        .buttonStyle(.plain)
        .frame(height: QuillAssistantLayout.footerHeight)
        .onChange(of: answer) { _, _ in copied = false }
    }
}
