// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Icon Button
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// An icon-only control drawn by the shared button chrome with a square hit target. The label is
/// the glyph alone, so the button carries its own accessibility label and help text. Sizes follow
/// the Raycast control ladder and keep the square target a pointer and keyboard can reach.
struct TranscriberIconButtonStyle: ButtonStyle {
    enum Size: Equatable {
        case compact, regular, large

        var side: CGFloat {
            switch self {
            case .compact: return 22
            case .regular: return 28
            case .large: return 36
            }
        }

        var glyph: CGFloat {
            switch self {
            case .compact: return TranscriberTheme.glyphSmall
            case .regular: return TranscriberTheme.glyphMedium
            case .large: return TranscriberTheme.glyphLarge
            }
        }
    }

    enum Tone: Equatable {
        /// No resting chrome; hover and press add a neutral fill.
        case quiet
        /// A raised fill with an edge.
        case raised
        /// A neutral surface fill with a border.
        case secondary
        /// The accent fill, for a single primary icon action.
        case primary
    }

    var size: Size = .regular
    var tone: Tone = .quiet
    var shape: TranscriberControlShape = .rounded()

    private var kind: TranscriberButtonStyle.Kind {
        switch tone {
        case .quiet: return .quiet
        case .raised: return .raised
        case .secondary: return .secondary
        case .primary: return .primary
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        TranscriberButtonChrome(
            configuration: configuration,
            kind: TranscriberButtonStyle.resolvedKind(kind, role: configuration.role),
            size: nil,
            minimumSide: size.side,
            shape: shape,
            bordered: tone == .secondary || tone == .raised,
            compresses: tone == .primary || tone == .raised
        )
    }
}

extension ButtonStyle where Self == TranscriberIconButtonStyle {
    static func transcriberIcon(
        size: TranscriberIconButtonStyle.Size = .regular,
        tone: TranscriberIconButtonStyle.Tone = .quiet,
        shape: TranscriberControlShape = .rounded()
    ) -> TranscriberIconButtonStyle {
        TranscriberIconButtonStyle(size: size, tone: tone, shape: shape)
    }
}

/// The label of a leading-glyph control: the glyph in a fixed square and the title beside it,
/// both sized from one control size rather than from per-site padding. Follows Untitled UI's
/// button leading-icon slot.
struct TranscriberIconLabelStyle: LabelStyle {
    var size: TranscriberIconButtonStyle.Size = .regular
    var spacing: CGFloat? = nil
    var showsTitle = true

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: spacing ?? TranscriberTheme.spacing6) {
            configuration.icon
                .frame(width: size.glyph, height: size.glyph)
            if showsTitle {
                configuration.title
            }
        }
    }
}

extension LabelStyle where Self == TranscriberIconLabelStyle {
    static func transcriberIconLabel(
        size: TranscriberIconButtonStyle.Size = .regular,
        spacing: CGFloat? = nil,
        showsTitle: Bool = true
    ) -> TranscriberIconLabelStyle {
        TranscriberIconLabelStyle(size: size, spacing: spacing, showsTitle: showsTitle)
    }
}

/// The filled circular media control, in the primary treatment: an accent fill with the on-accent
/// glyph, shaded under the pointer and more while pressed, gray when there is nothing to play.
/// It keeps its circle and shade instead of the button depth lip, because it sits over a waveform.
struct TranscriberPlayerButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberForcedInteractionState) private var forced
    @State private var isHovering = false

    private var isActive: Bool { isEnabled && forced != .disabled }
    private var isPressed: Bool { forced == .pressed }
    private var isHovered: Bool { isHovering || forced == .hover || forced == .focused }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isActive ? TranscriberTheme.onAccent : TranscriberTheme.textTertiary)
            .background {
                Circle().fill(isActive ? TranscriberTheme.accent : TranscriberTheme.surfacePrimary)
                    .overlay {
                        if isActive {
                            Circle().fill(TranscriberTheme.accentStateShade.opacity(configuration.isPressed || isPressed
                                ? TranscriberTheme.accentShadePressed : (isHovered ? TranscriberTheme.accentShadeHover : 0)))
                        }
                    }
            }
            .overlay {
                if (isFocused || forced == .focused) && isActive {
                    Circle().strokeBorder(TranscriberTheme.accentText, lineWidth: rem(2))
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Circle())
            .onHover { isHovering = $0 }
    }
}
