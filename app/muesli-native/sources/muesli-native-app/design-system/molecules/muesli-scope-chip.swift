// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Scope Chip
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The label of a scope menu in a search bar: Raycast's dropdown accessory, "All meetings ▾".
struct MuesliScopeChipLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(MuesliTheme.caption())
            .foregroundStyle(MuesliTheme.textSecondary)
            .lineLimit(1)
    }
}

extension View {
    /// A pull-down trigger drawn as the small scope chip on the right of a search bar: a raised
    /// fill, a Slate edge, a 6 point radius and a small down chevron.
    func muesliScopeChip() -> some View {
        self
            .fixedSize()
            .padding(.leading, MuesliTheme.spacing8)
            .padding(.trailing, MuesliTheme.spacing20)
            .frame(minHeight: rem(22))
            .overlay(alignment: .trailing) {
                MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .padding(.trailing, MuesliTheme.spacing8)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }

    /// The scope chip around a plain label, as a `MuesliPanelButton` draws it. A borderless
    /// Menu insets its label by three points on each side, so a plain label takes the same
    /// inset and both kinds of chip keep one size and one gap before the chevron.
    func muesliPanelChip() -> some View {
        padding(.horizontal, rem(3)).muesliScopeChip()
    }
}
