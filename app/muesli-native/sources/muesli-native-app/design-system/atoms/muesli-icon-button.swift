// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Icon Button
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// An icon-only control drawn by the shared button chrome with a square hit target. The label is
/// the glyph alone, so the button carries its own accessibility label and help text. Sizes follow
/// the Raycast control ladder and keep the square target a pointer and keyboard can reach.
struct MuesliIconButtonStyle: ButtonStyle {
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
            case .compact: return MuesliTheme.glyphSmall
            case .regular: return MuesliTheme.glyphMedium
            case .large: return MuesliTheme.glyphLarge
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
    var shape: MuesliControlShape = .rounded()

    private var kind: MuesliButtonStyle.Kind {
        switch tone {
        case .quiet: return .quiet
        case .raised: return .raised
        case .secondary: return .secondary
        case .primary: return .primary
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        MuesliButtonChrome(
            configuration: configuration,
            kind: MuesliButtonStyle.resolvedKind(kind, role: configuration.role),
            size: nil,
            minimumSide: size.side,
            shape: shape,
            bordered: tone == .secondary || tone == .raised,
            compresses: tone == .primary || tone == .raised
        )
    }
}

extension ButtonStyle where Self == MuesliIconButtonStyle {
    static func muesliIcon(
        size: MuesliIconButtonStyle.Size = .regular,
        tone: MuesliIconButtonStyle.Tone = .quiet,
        shape: MuesliControlShape = .rounded()
    ) -> MuesliIconButtonStyle {
        MuesliIconButtonStyle(size: size, tone: tone, shape: shape)
    }
}

/// The label of a leading-glyph control: the glyph in a fixed square and the title beside it,
/// both sized from one control size rather than from per-site padding. Follows Untitled UI's
/// button leading-icon slot.
struct MuesliIconLabelStyle: LabelStyle {
    var size: MuesliIconButtonStyle.Size = .regular
    var spacing: CGFloat? = nil
    var showsTitle = true

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: spacing ?? MuesliTheme.spacing6) {
            configuration.icon
                .frame(width: size.glyph, height: size.glyph)
            if showsTitle {
                configuration.title
            }
        }
    }
}

extension LabelStyle where Self == MuesliIconLabelStyle {
    static func muesliIconLabel(
        size: MuesliIconButtonStyle.Size = .regular,
        spacing: CGFloat? = nil,
        showsTitle: Bool = true
    ) -> MuesliIconLabelStyle {
        MuesliIconLabelStyle(size: size, spacing: spacing, showsTitle: showsTitle)
    }
}

/// The filled circular media control, in the primary treatment: an accent fill with the on-accent
/// glyph, shaded under the pointer and more while pressed, gray when there is nothing to play.
/// It keeps its circle and shade instead of the button depth lip, because it sits over a waveform.
struct MuesliPlayerButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @Environment(\.muesliForcedInteractionState) private var forced
    @State private var isHovering = false

    private var isActive: Bool { isEnabled && forced != .disabled }
    private var isPressed: Bool { forced == .pressed }
    private var isHovered: Bool { isHovering || forced == .hover || forced == .focused }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isActive ? MuesliTheme.onAccent : MuesliTheme.textTertiary)
            .background {
                Circle().fill(isActive ? MuesliTheme.accent : MuesliTheme.surfacePrimary)
                    .overlay {
                        if isActive {
                            Circle().fill(MuesliTheme.accentStateShade.opacity(configuration.isPressed || isPressed
                                ? MuesliTheme.accentShadePressed : (isHovered ? MuesliTheme.accentShadeHover : 0)))
                        }
                    }
            }
            .overlay {
                if (isFocused || forced == .focused) && isActive {
                    Circle().strokeBorder(MuesliTheme.accentText, lineWidth: rem(2))
                        .allowsHitTesting(false)
                }
            }
            .opacity(isActive ? 1 : 0.45)
            .contentShape(Circle())
            .onHover { isHovering = $0 }
    }
}
