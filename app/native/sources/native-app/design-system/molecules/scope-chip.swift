// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Scope Chip
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The label of a scope menu in a search bar: Raycast's dropdown accessory, "All meetings ▾".
struct TranscriberScopeChipLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
    }
}

extension View {
    /// A pull-down trigger drawn as the small scope chip on the right of a search bar: a raised
    /// fill, a Slate edge, a 6 point radius and a small down chevron.
    func transcriberScopeChip() -> some View {
        self
            .fixedSize()
            .padding(.leading, TranscriberTheme.spacing8)
            .padding(.trailing, TranscriberTheme.spacing20)
            .frame(minHeight: rem(22))
            .overlay(alignment: .trailing) {
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.trailing, TranscriberTheme.spacing8)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }

    /// The scope chip around a plain label, as a `TranscriberPanelButton` draws it. A borderless
    /// Menu insets its label by three points on each side, so a plain label takes the same
    /// inset and both kinds of chip keep one size and one gap before the chevron.
    func transcriberPanelChip() -> some View {
        padding(.horizontal, rem(3)).transcriberScopeChip()
    }
}
