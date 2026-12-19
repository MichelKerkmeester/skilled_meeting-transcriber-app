// ───────────────────────────────────────────────────────────────
// MODULE: Quill Answer Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The black Quill answer surface under the notch: 16 point bottom corners and inset, a 12
// point question, the answer on a 21 point line height, a 10 point question gap, a 12 point
// footer gap and the footer actions pinned below the scrolling answer.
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
        .foregroundStyle(MuesliTheme.textPrimary)
        .background(MuesliTheme.backgroundDeep)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: QuillAssistantLayout.cornerRadius,
                                          bottomTrailingRadius: QuillAssistantLayout.cornerRadius))
        .preferredColorScheme(.dark)
    }
}
