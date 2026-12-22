// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Menu Label
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The shared label of a menu trigger: a one-line title in the medium label role and an optional
/// trailing chevron, in the compact chip chrome or as an inline label inside a button.
struct TranscriberMenuLabel: ViewModifier {
    enum Variant: Equatable {
        /// The compact chip label that opens the floating Menu panel.
        case chip
        /// A title inside a pull-down or menu button with its own chrome.
        case inline
    }

    enum Size: Equatable {
        case compact, regular

        var height: CGFloat {
            switch self {
            case .compact: return 22
            case .regular: return 28
            }
        }
    }

    /// The size of the chevron the label tucks after its title.
    private static let pullDownIndicatorSize: CGFloat = 8
    var variant: Variant = .inline
    var size: Size = .regular
    var showsChevron = true

    func body(content: Content) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            content
                .font(TranscriberTheme.font(size: size == .compact ? 11 : 12, weight: .medium))
                .lineLimit(1)
            if showsChevron {
                TranscriberIcon(.caretDown, size: rem(Self.pullDownIndicatorSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, variant == .chip ? rem(10) : 0)
        .frame(minHeight: rem(size.height))
    }
}

extension View {
    /// The shared menu trigger label. Use it on every menu label in the main window so the text
    /// role, the caret and the minimum height stay one decision.
    func transcriberMenuLabel(variant: TranscriberMenuLabel.Variant = .inline,
                         size: TranscriberMenuLabel.Size = .regular,
                         showsChevron: Bool = true) -> some View {
        modifier(TranscriberMenuLabel(variant: variant, size: size, showsChevron: showsChevron))
    }
}
