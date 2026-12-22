// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Sheet Footer
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. SHEET FOOTER
/// The fixed footer bar of a sheet: a raised surface, a list hairline along its top edge and the
/// row of leading status and trailing actions it holds. The height and inset are given in
/// unzoomed points so each sheet keeps its own density while the bar scales with the window zoom.
struct TranscriberSheetFooter<Content: View>: View {
    let height: CGFloat
    let horizontalPadding: CGFloat
    private let content: Content

    init(height: CGFloat, horizontalPadding: CGFloat = TranscriberTheme.spacing24,
         @ViewBuilder content: () -> Content) {
        self.height = height
        self.horizontalPadding = horizontalPadding
        self.content = content()
    }

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            content
        }
        .padding(.horizontal, horizontalPadding)
        .frame(height: rem(height))
        .frame(maxWidth: .infinity)
        .background(TranscriberTheme.backgroundRaised)
        .overlay(alignment: .top) {
            TranscriberDivider(tone: .list)
        }
    }
}
