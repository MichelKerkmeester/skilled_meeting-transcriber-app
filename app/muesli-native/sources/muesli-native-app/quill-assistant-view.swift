// ───────────────────────────────────────────────────────────────
// MODULE: Quill Assistant View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `MuesliTheme.fixed`. The content, layout metrics and footer live here; the panel
// shell is the shared design-system organism.
import AppKit
import SwiftUI
import AIElementsSwift

/// The same content is measured and rendered, so Markdown and wrapped text size
/// the panel naturally. Only long answers scroll; the notch owns title/dismissal.
struct QuillAssistantContent: View {
    let answer: String
    let question: String?

    var body: some View {
        VStack(alignment: .leading, spacing: QuillAssistantLayout.questionGap) {
            if let question, !question.isEmpty {
                Text(question).font(MuesliTheme.fixed.caption())
                    .foregroundStyle(.white.opacity(MuesliTheme.opacityStrong))
                    .lineLimit(3).help(question)
            }
            AIResponse(answer).font(MuesliTheme.fixed.body())
                .lineSpacing(QuillAssistantLayout.answerLineExtra)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
        .aiElementsTheme(MuesliTheme.fixed.chatElements)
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
    static let minimumContentHeight: CGFloat = 96
    static let maximumContentHeight: CGFloat = 420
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
    static func height(contentHeight: CGFloat, maximumHeight: CGFloat = maximumContentHeight) -> CGFloat {
        let ceiling = min(maximumHeight, maximumContentHeight)
        let floor = min(minimumHeight, ceiling)
        return min(ceiling, max(floor, contentHeight + chromeHeight))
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
                    MuesliIcon(copied ? .check : .copy)
                    Text(copied ? "Copied" : "Copy")
                }
            }
            .accessibilityLabel(copied ? "Copied" : "Copy")
            Spacer(minLength: QuillAssistantLayout.footerActionGap)
            Button(action: onDismiss) {
                HStack(spacing: QuillAssistantLayout.footerActionGlyphGap) {
                    MuesliIcon(.notePencil)
                    Text("New conversation")
                }
            }
            .accessibilityLabel("New conversation")
            .help("New conversation")
            Button(action: onFollowUp) {
                HStack(spacing: QuillAssistantLayout.footerActionGlyphGap) {
                    MuesliIcon(.microphone)
                    Text("Follow up")
                }
            }
            .buttonStyle(.muesli(.secondary, size: .compact, shape: .capsule))
            .accessibilityLabel("Follow up")
        }
        .font(MuesliTheme.fixed.caption())
        .foregroundStyle(.white.opacity(MuesliTheme.opacityStrong))
        .buttonStyle(.plain)
        .frame(height: QuillAssistantLayout.footerHeight)
        .onChange(of: answer) { _, _ in copied = false }
    }
}
