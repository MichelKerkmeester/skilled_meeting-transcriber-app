// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Icon Button
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The least height a pointer target may have. A control drawn lower than this takes clicks above
/// and below its face and keeps its drawn size.
enum TranscriberHitFloor {
    static let height: CGFloat = 24

    /// The click room over and under a control of this height, in plain points.
    static func verticalOutset(height drawn: CGFloat) -> CGFloat {
        max(0, height - drawn) / 2
    }
}

/// An icon-only control drawn by the shared button chrome with a square hit target. The label is
/// the glyph alone, so the button carries its own accessibility label and help text. Sizes follow
/// the Raycast control ladder and keep the square target a pointer and keyboard can reach.
struct TranscriberIconButtonStyle: ButtonStyle {
    /// The size names the square and its glyph, both in plain points.
    typealias Size = TranscriberControlSize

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
    /// Nil takes the button corner of the shared chrome.
    var shape: TranscriberControlShape? = nil
    /// False draws a disabled button as its bare glyph, with no fill and no edge.
    var disabledPlate = true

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
            minimumSide: size.height,
            shape: shape,
            bordered: tone == .secondary || tone == .raised,
            compresses: tone == .primary || tone == .raised,
            disabledPlate: disabledPlate,
            verticalHitOutset: TranscriberHitFloor.verticalOutset(height: size.height)
        )
    }
}

extension ButtonStyle where Self == TranscriberIconButtonStyle {
    static func transcriberIcon(
        size: TranscriberIconButtonStyle.Size = .regular,
        tone: TranscriberIconButtonStyle.Tone = .quiet,
        shape: TranscriberControlShape? = nil,
        disabledPlate: Bool = true
    ) -> TranscriberIconButtonStyle {
        TranscriberIconButtonStyle(size: size, tone: tone, shape: shape, disabledPlate: disabledPlate)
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
                .frame(width: rem(size.glyph), height: rem(size.glyph))
            if showsTitle {
                // The type of the control size, so the words grow with the zoom as the glyph does.
                configuration.title
                    .font(size.font())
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
    func makeBody(configuration: Configuration) -> some View {
        TranscriberPlayerButtonChrome(configuration: configuration)
    }
}

private struct TranscriberPlayerButtonChrome: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @TranscriberKeyboardFocus private var showsFocus
    @Environment(\.transcriberForcedInteractionState) private var forced
    @State private var isHovering = false

    private var interaction: TranscriberInteraction {
        TranscriberInteraction(isHovered: isHovering, isPressed: configuration.isPressed,
                               isFocused: showsFocus, isEnabled: isEnabled, forced: forced)
    }
    private var shade: Double {
        switch interaction.state {
        case .pressed: return TranscriberTheme.stateOverlayPressed
        case .highlighted: return TranscriberTheme.stateOverlayHover
        case .rest, .disabled: return 0
        }
    }

    var body: some View {
        let isActive = interaction.looksEnabled
        configuration.label
            .foregroundStyle(isActive ? TranscriberTheme.onAccent : TranscriberTheme.textTertiary)
            .background {
                Circle().fill(isActive ? TranscriberTheme.accent : TranscriberTheme.surfacePrimary)
                    .overlay { Circle().fill(TranscriberTheme.accentStateShade.opacity(shade)) }
            }
            // Outside its gap: the ring has the color of the fill, so inside the circle it vanished.
            .transcriberFocusRing(Circle(), isFocused: showsFocus)
            .contentShape(Circle())
            .onHover { isHovering = $0 }
    }
}
