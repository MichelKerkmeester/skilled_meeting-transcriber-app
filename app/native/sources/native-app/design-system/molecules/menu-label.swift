// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Menu Label
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The shared label of a menu trigger: a one-line title in the medium label role and an optional
/// trailing chevron, in the compact chip chrome or as an inline label inside a button.
struct TranscriberMenuLabel: ViewModifier {
    enum Variant: Equatable {
        /// The chip label that opens the floating Menu panel, in the chip trigger face.
        case chip
        /// A title inside a pull-down or menu button with its own chrome.
        case inline
    }

    typealias Size = TranscriberControlSize

    /// A menu label stays a step under a button's text, so the control reads as a value.
    private var textSize: CGFloat {
        switch size ?? .regular {
        case .compact, .regular: return 12
        case .large: return 13
        }
    }

    /// The size of the chevron the label tucks after its title.
    private static let pullDownIndicatorSize: CGFloat = 8
    private static let chipIndicatorSize: CGFloat = 12
    var variant: Variant = .inline
    /// Nil takes the regular height. A chip in a dense panel or row passes compact.
    var size: Size? = nil
    var showsChevron = true
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    @ViewBuilder
    func body(content: Content) -> some View {
        let label = HStack(spacing: variant == .chip ? TranscriberTheme.spacing6 : TranscriberTheme.spacing4) {
            content
                .font(TranscriberTheme.font(size: textSize, weight: .medium))
                .lineLimit(1)
            if showsChevron {
                TranscriberIcon(.caretDown, size: rem(variant == .chip ? Self.chipIndicatorSize : Self.pullDownIndicatorSize))
                    .foregroundStyle(variant == .chip && isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        if variant == .chip {
            label
                .foregroundStyle(isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                .padding(.horizontal, TranscriberTheme.spacing10)
                .transcriberTriggerChrome(.chip, size: size)
        } else {
            label
                .frame(minHeight: rem((size ?? .regular).height))
        }
    }
}

extension View {
    /// The shared menu trigger label. Use it on every menu label in the main window so the text
    /// role, the caret and the minimum height stay one decision.
    func transcriberMenuLabel(variant: TranscriberMenuLabel.Variant = .inline,
                         size: TranscriberMenuLabel.Size? = nil,
                         showsChevron: Bool = true) -> some View {
        modifier(TranscriberMenuLabel(variant: variant, size: size, showsChevron: showsChevron))
    }
}
