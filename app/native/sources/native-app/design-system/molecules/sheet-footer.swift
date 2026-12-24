// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Sheet Footer
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. SHEET FOOTER
/// The fixed footer bar of a sheet: a raised surface, a list hairline along its top edge and the
/// row of leading status and trailing actions it holds. The height is given in
/// unzoomed points and scales here with the window zoom. The inset is a theme spacing, which is
/// already scaled.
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

// MARK: - 2. SHEET ACTION LABEL
/// The label of a button in a sheet: one text size, padding and height, so the buttons of every
/// sheet have one shape. The button keeps its `.transcriber(...)` style, which draws fill and edge.
struct TranscriberSheetActionLabel: View {
    let title: String
    var symbol: TranscriberPhosphorName? = nil

    init(_ title: String, symbol: TranscriberPhosphorName? = nil) {
        self.title = title
        self.symbol = symbol
    }

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if let symbol {
                TranscriberIcon(symbol, size: TranscriberTheme.glyphSmall)
                    .accessibilityHidden(true)
            }
            Text(title)
                .lineLimit(1)
        }
        .font(TranscriberTheme.captionMedium())
        .padding(.horizontal, TranscriberTheme.spacing10)
        .frame(minHeight: TranscriberTheme.controlHeight)
    }
}
