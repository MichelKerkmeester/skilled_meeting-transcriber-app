// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Scope Chip
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The label of a scope menu in a search bar: Raycast's dropdown accessory, "All meetings ▾".
struct TranscriberScopeChipLabel: View {
    let title: String
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    var body: some View {
        Text(title)
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
            .lineLimit(1)
    }
}

/// The inset and the down caret of a chip trigger inside the shared chip face, which draws fill,
/// edge, hover, open, keyboard ring and the height.
private struct TranscriberScopeChipModifier: ViewModifier {
    /// The 12 point caret of a chip, in plain points.
    static let caretSize: CGFloat = 12
    let size: TranscriberControlSize
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .fixedSize()
            .padding(.leading, TranscriberTheme.spacing10)
            // The chevron sits in this padding, so it holds the edge inset, the glyph and the gap
            // that keeps the label clear of it.
            .padding(.trailing, TranscriberTheme.spacing10 + rem(Self.caretSize) + TranscriberTheme.spacing6)
            .overlay(alignment: .trailing) {
                TranscriberIcon(.caretDown, size: rem(Self.caretSize))
                    .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                    .padding(.trailing, TranscriberTheme.spacing10)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .transcriberTriggerChrome(.chip, size: size)
    }
}

extension View {
    /// A pull-down trigger drawn as the scope chip on the right of a search bar: the chip face of
    /// the shared trigger chrome and a down chevron. Put it on the trigger's label. A dense panel or
    /// row passes the compact size.
    func transcriberScopeChip(size: TranscriberControlSize = .regular) -> some View {
        modifier(TranscriberScopeChipModifier(size: size))
    }

    /// The scope chip around a plain label, as a `TranscriberPanelButton` draws it.
    func transcriberPanelChip() -> some View {
        transcriberScopeChip()
    }
}
