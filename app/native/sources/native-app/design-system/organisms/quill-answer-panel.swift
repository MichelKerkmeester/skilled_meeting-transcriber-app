// ───────────────────────────────────────────────────────────────
// MODULE: Quill Answer Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The hardware black Quill answer surface under the notch and its layout model: 16 point bottom corners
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
    /// Runs from the New conversation button. The notch owns the close button.
    let onNewConversation: () -> Void
    /// The indicator's color, which inks the panel's edge.
    let accent: Color
    /// Where the answer sits in its viewport, so a cut answer can say that it goes on.
    @State private var answerFrame = CGRect.zero

    init(answer: String, question: String?, contentHeight: CGFloat, accent: Color = TranscriberTheme.accent,
         onFollowUp: @escaping () -> Void, onDismiss onNewConversation: @escaping () -> Void) {
        self.answer = answer
        self.question = question
        self.contentHeight = contentHeight
        self.accent = accent
        self.onFollowUp = onFollowUp
        self.onNewConversation = onNewConversation
    }

    var body: some View {
        VStack(alignment: .leading, spacing: QuillAssistantLayout.spacing) {
            ScrollView {
                QuillAssistantContent(answer: answer, question: question)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .scrollView) } action: { answerFrame = $0 }
            }
            .frame(height: contentHeight)
            .overlay(alignment: .bottom) {
                if SidebarScrollFadeLogic.hidden(content: answerFrame, viewportHeight: contentHeight).below {
                    LinearGradient(colors: [TranscriberTheme.hardwareBlack, TranscriberTheme.hardwareBlack.opacity(0)],
                                   startPoint: .bottom, endPoint: .top)
                        .frame(height: QuillAssistantLayout.moreFadeHeight)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            QuillAssistantFooter(answer: answer, onNewConversation: onNewConversation, onFollowUp: onFollowUp)
        }
        .padding(QuillAssistantLayout.padding)
        .foregroundStyle(TranscriberTheme.textPrimary)
        .background(TranscriberTheme.hardwareBlack)
        .notchPanel(radius: QuillAssistantLayout.cornerRadius, accent: accent)
        .preferredColorScheme(.dark)
        // The buttons and glyphs inside read this to stay at actual size, as the panel does.
        .environment(\.transcriberZoomExempt, true)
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
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(3).help(question)
            }
            TranscriberMarkdownResponse(answer).font(TranscriberTheme.fixed.body())
                .lineSpacing(QuillAssistantLayout.answerLineExtra)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
        .chatTheme(QuillAssistantLayout.chatElements)
        .environment(\.transcriberZoomExempt, true)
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
    /// The fade over the lower edge of an answer that goes on under the footer.
    static let moreFadeHeight = TranscriberTheme.fixed.spacing24
    /// The air a quiet footer action keeps beside its words inside its hover plate.
    static let quietActionPadding = TranscriberTheme.fixed.spacing8
    static var chromeHeight: CGFloat { padding * 2 + footerHeight + spacing }

    /// The answer's Markdown tokens at actual size. `chatElements` maps spacing through the live
    /// zoom at every scale, so the panel keeps plain points.
    static var chatElements: TranscriberChatTheme {
        var theme = TranscriberTheme.fixed.chatElements
        theme.metric = { $0 }
        return theme
    }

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
/// bordered Follow up capsule with its microphone glyph. Copy and New conversation draw no plate
/// at rest. Their side padding reaches out over the inset and the gap, so the words stay in
/// place and the hover plate has room around them.
struct QuillAssistantFooter: View {
    let answer: String
    let onNewConversation: () -> Void
    let onFollowUp: () -> Void
    @State private var copied = false

    var body: some View {
        HStack(spacing: QuillAssistantLayout.footerActionGap) {
            Button {
                NSPasteboard.general.clearContents()
                copied = NSPasteboard.general.setString(answer, forType: .string)
                if copied { ProductAnalytics.event(.quill, .result_action, fields: [.action: .copy]) }
            } label: {
                label(copied ? "Copied" : "Copy", glyph: copied ? .check : .copy,
                      padding: QuillAssistantLayout.quietActionPadding)
            }
            .buttonStyle(.transcriber(.quiet, size: .compact, shape: .capsule))
            .padding(.leading, -QuillAssistantLayout.quietActionPadding)
            .accessibilityLabel(copied ? "Copied" : "Copy")
            Spacer(minLength: QuillAssistantLayout.footerActionGap)
            Button(action: onNewConversation) {
                label("New conversation", glyph: .notePencil, padding: QuillAssistantLayout.quietActionPadding)
            }
            .buttonStyle(.transcriber(.quiet, size: .compact, shape: .capsule))
            .padding(.trailing, -QuillAssistantLayout.quietActionPadding)
            .accessibilityLabel("New conversation")
            .help("New conversation")
            Button(action: onFollowUp) {
                label("Follow up", glyph: .microphone, padding: TranscriberTheme.fixed.spacing10)
            }
            .buttonStyle(.transcriber(.secondary, size: .compact, shape: .capsule))
            .accessibilityLabel("Follow up")
        }
        .foregroundStyle(TranscriberTheme.textSecondary)
        .frame(height: QuillAssistantLayout.footerHeight)
        .onChange(of: answer) { _, _ in copied = false }
    }

    private func label(_ title: String, glyph: TranscriberPhosphorName, padding: CGFloat) -> some View {
        HStack(spacing: QuillAssistantLayout.footerActionGlyphGap) {
            TranscriberIcon(glyph, size: TranscriberTheme.fixed.glyphMedium)
            Text(title)
        }
        .font(TranscriberTheme.fixed.caption())
        .padding(.horizontal, padding)
    }
}
