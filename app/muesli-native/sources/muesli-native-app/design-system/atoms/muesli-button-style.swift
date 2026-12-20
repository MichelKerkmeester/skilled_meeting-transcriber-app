// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Button Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. MUESLI BUTTON STYLE
/// Color feedback and restrained resting depth for muesli's custom buttons. Callers keep
/// geometry (padding, height, width) and typography in the label; the style owns fill, border,
/// foreground, hover, pressed, keyboard-focus and disabled colors, and makes the whole shape
/// clickable. Enabled compressing controls rest slightly raised (see `MuesliControlDepth`);
/// pressing removes that depth at once and compresses the drawn control slightly; its layout
/// and hit region do not change. Native focus rings, keyboard activation and shortcuts are
/// unchanged.
struct MuesliButtonStyle: ButtonStyle {
    enum Kind {
        /// Accent fill with `onAccent` content.
        case primary
        /// `recordingFill` with dark ink, for labelled stop/record actions: the one control that
        /// carries a hue, because it is the live state. Success is a status, never a button fill.
        case recording
        /// Neutral `surfacePrimary` fill with a border.
        case secondary
        /// `backgroundRaised` fill with a border, for field-like launchers.
        case raised
        /// Accent tint with `accentText` content.
        case tinted
        /// Neutral border and red text; red tint on hover.
        case destructive
        /// Red tint at rest with red text.
        case destructiveTinted
        /// No resting chrome; hover and press add a neutral fill. The label keeps its foreground.
        case quiet
    }

    /// The three control sizes on the Raycast scale. A size sets the minimum height the style
    /// keeps; callers still own the label's horizontal padding and typography.
    enum Size: Equatable {
        case compact, regular, large

        var minHeight: CGFloat {
            switch self {
            case .compact: return 22
            case .regular: return 28
            case .large: return 36
            }
        }
    }

    var kind: Kind
    var size: Size? = nil
    var shape: MuesliControlShape = .rounded()
    /// Defaults to bordered for secondary, raised and destructive kinds.
    var bordered: Bool?
    /// Full-width list rows stay flat, without resting depth, and rely on the pressed fill alone.
    var compresses = true

    func makeBody(configuration: Configuration) -> some View {
        MuesliButtonChrome(
            configuration: configuration,
            kind: Self.resolvedKind(kind, role: configuration.role),
            size: size,
            shape: shape,
            bordered: bordered ?? (kind == .secondary || kind == .raised || kind == .destructive || kind == .destructiveTinted),
            compresses: compresses
        )
    }

    /// A `Button(role: .destructive)` takes the destructive treatment unless the caller already
    /// picked a destructive kind of its own.
    static func resolvedKind(_ kind: Kind, role: ButtonRole?) -> Kind {
        guard role == .destructive else { return kind }
        return kind == .destructiveTinted ? kind : .destructive
    }
}

// MARK: - 2. MUESLI BUTTON STYLE SHORTHAND
extension ButtonStyle where Self == MuesliButtonStyle {
    static func muesli(
        _ kind: MuesliButtonStyle.Kind,
        size: MuesliButtonStyle.Size? = nil,
        shape: MuesliControlShape = .rounded(),
        bordered: Bool? = nil,
        compresses: Bool = true
    ) -> MuesliButtonStyle {
        MuesliButtonStyle(kind: kind, size: size, shape: shape, bordered: bordered, compresses: compresses)
    }
}


// MARK: - 3. MUESLI BUTTON CHROME
struct MuesliButtonChrome: View {
    let configuration: ButtonStyleConfiguration
    let kind: MuesliButtonStyle.Kind
    let size: MuesliButtonStyle.Size?
    var minimumSide: CGFloat? = nil
    let shape: MuesliControlShape
    let bordered: Bool
    let compresses: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.muesliZoomExempt) private var exempt
    @Environment(\.muesliForcedInteractionState) private var forcedInteraction
    /// Actual size under the notch, floating panels and guides; the main window zoom elsewhere.
    private var m: MuesliMetrics { exempt ? .fixed : .live }
    @State private var isHovered = false

    private var state: MuesliControlState {
        if let forced = forcedInteraction {
            switch forced {
            case .rest: return .rest
            case .hover, .focused, .selected: return .highlighted
            case .pressed: return .pressed
            case .disabled: return .disabled
            }
        }
        return MuesliControlState(
            isEnabled: isEnabled,
            isPressed: configuration.isPressed,
            isHighlighted: isHovered || showsFocus
        )
    }

    private var showsFocus: Bool { isFocused || forcedInteraction == .focused }

    private var isStyleEnabled: Bool {
        isEnabled && forcedInteraction != .disabled
    }

    /// Fixed per button, so the layer structure never changes with state or appearance.
    private var depth: MuesliControlDepth {
        guard compresses else { return .none }
        switch kind {
        case .primary, .recording: return .lifted
        case .secondary, .raised: return .edge
        case .tinted: return .rim
        case .destructive, .destructiveTinted, .quiet: return .none
        }
    }

    var body: some View {
        styledLabel
            .frame(minWidth: minimumSide.map { m.rem($0) }, minHeight: minimumSide.map { m.rem($0) } ?? size.map { m.rem($0.minHeight) })
            .background {
                ZStack {
                    shape.fill(baseFill)
                    switch depth {
                    case .lifted:
                        // The lip is the lower edge of an opaque face lifted by a second copy of
                        // the same fill, so the face under the label keeps its exact color.
                        shape.fill(MuesliTheme.shadow.opacity(lipOpacity))
                            .allowsHitTesting(false)
                        shape.fill(baseFill)
                            .padding(.bottom, MuesliControlDepth.lipHeight)
                            .allowsHitTesting(false)
                    case .edge:
                        // The highlight is the inset key-cap stroke of the Raycast style; a black
                        // lip disappears on a near-black surface, so a white top edge carries it.
                        shape.fill(MuesliTheme.textPrimary.opacity(highlightOpacity))
                            .allowsHitTesting(false)
                        shape.fill(baseFill)
                            .padding(.top, MuesliControlDepth.lipHeight)
                            .allowsHitTesting(false)
                    case .rim, .none:
                        EmptyView()
                    }
                    shape.fill(stateOverlay)
                    if depth == .lifted || depth == .rim {
                        shape.strokeBorder(rimColor, lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }
                .animation(MuesliMotion.stateColorAnimation(pressed: state == .pressed, reduceMotion: reduceMotion), value: state)
            }
            .overlay {
                // Keyboard focus draws the shared accentText ring outside a dark gap so the
                // silhouette clears pale primary fills and selected plates on every surface.
                if showsFocus && isStyleEnabled {
                    let width = m.focusRingWidth
                    let gap = m.focusRingGap
                    ZStack {
                        shape.inset(by: -gap / 2)
                            .stroke(MuesliTheme.backgroundBase, lineWidth: gap)
                        shape.inset(by: -(gap + width / 2))
                            .stroke(MuesliTheme.accentText, lineWidth: width)
                    }
                    .allowsHitTesting(false)
                } else if !isStyleEnabled {
                    shape.strokeBorder(MuesliTheme.listBorder, lineWidth: MuesliTheme.hairline)
                        .allowsHitTesting(false)
                } else if bordered {
                    shape.strokeBorder(
                        kind == .destructiveTinted ? MuesliTheme.recording.opacity(0.2) : MuesliTheme.surfaceBorder,
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
                }
            }
            .modifier(MuesliPressCompression(isPressed: compresses && state == .pressed))
            // Outside the scale effect: the full unscaled shape stays clickable while pressed.
            .contentShape(shape)
            .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private var styledLabel: some View {
        if kind == .quiet {
            // Disabled quiet labels take textTertiary once, with no second opacity reduction.
            if isStyleEnabled {
                configuration.label
            } else {
                configuration.label.foregroundStyle(MuesliTheme.textTertiary)
            }
        } else {
            configuration.label
                .foregroundStyle(foreground)
        }
    }

    private var foreground: Color {
        guard isStyleEnabled else { return MuesliTheme.textTertiary }
        switch kind {
        case .primary: return MuesliTheme.onAccent
        case .recording: return MuesliTheme.onRecordingFill
        case .secondary, .raised, .quiet: return MuesliTheme.textPrimary
        case .tinted: return MuesliTheme.accentText
        case .destructive, .destructiveTinted: return MuesliTheme.destructiveText
        }
    }

    /// Depth shows at rest and on hover/focus only; pressed and disabled controls are flat.
    private var isRaised: Bool {
        state == .rest || state == .highlighted
    }

    private var lipOpacity: Double {
        guard isRaised else { return 0 }
        return MuesliControlDepth.lipOpacity(
            depth,
            increasedContrast: colorSchemeContrast == .increased
        )
    }

    private var highlightOpacity: Double {
        guard isRaised else { return 0 }
        return MuesliControlDepth.highlightOpacity(
            depth,
            increasedContrast: colorSchemeContrast == .increased
        )
    }

    /// The same shades the hover/pressed overlays use, so the rim also moves away from the label.
    private var rimColor: Color {
        let opacity = isRaised ? MuesliControlDepth.rimOpacity(depth, increasedContrast: colorSchemeContrast == .increased) : 0
        switch kind {
        case .primary: return MuesliTheme.accentStateShade.opacity(opacity)
        case .recording: return MuesliTheme.shadow.opacity(opacity)
        default: return MuesliTheme.accent.opacity(opacity)
        }
    }

    private var baseFill: Color {
        // One disabled look for every kind: surfacePrimary fill, listBorder edge and a single
        // textTertiary label, so a disabled control never carries a second dimming pass.
        if !isStyleEnabled || state == .disabled { return MuesliTheme.surfacePrimary }
        switch (kind, state) {
        case (.primary, _):
            return MuesliTheme.accent
        case (.recording, _):
            return MuesliTheme.recordingFill
        case (.secondary, _):
            return MuesliTheme.surfacePrimary
        case (.raised, _):
            return MuesliTheme.backgroundRaised
        case (.tinted, .pressed):
            return MuesliTheme.accent.opacity(MuesliTheme.accentTintPressed)
        case (.tinted, .highlighted):
            return MuesliTheme.accent.opacity(MuesliTheme.accentTintHover)
        case (.tinted, _):
            return MuesliTheme.accent.opacity(MuesliTheme.accentTintRest)
        case (.destructive, .pressed), (.destructiveTinted, .pressed):
            return MuesliTheme.recording.opacity(MuesliTheme.destructiveTintPressed)
        case (.destructive, .highlighted), (.destructiveTinted, .highlighted):
            return MuesliTheme.recording.opacity(MuesliTheme.destructiveTintHover)
        case (.destructiveTinted, .rest):
            return MuesliTheme.recording.opacity(MuesliTheme.destructiveTintRest)
        case (.destructive, _), (.destructiveTinted, _), (.quiet, _):
            return .clear
        }
    }

    /// Neutral feedback steps; accent fills shade away from their label instead.
    private var stateOverlay: Color {
        switch (kind, state) {
        case (.primary, .pressed), (.recording, .pressed):
            return MuesliTheme.shadow.opacity(MuesliTheme.stateOverlayPressed)
        case (.primary, .highlighted), (.recording, .highlighted):
            return MuesliTheme.shadow.opacity(MuesliTheme.stateOverlayHover)
        case (.secondary, .pressed), (.raised, .pressed), (.quiet, .pressed):
            return MuesliTheme.textPrimary.opacity(MuesliTheme.stateOverlayPressed)
        case (.secondary, .highlighted), (.raised, .highlighted), (.quiet, .highlighted):
            return MuesliTheme.textPrimary.opacity(MuesliTheme.stateOverlayHover)
        default:
            return .clear
        }
    }
}

