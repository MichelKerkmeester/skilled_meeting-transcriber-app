// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Button Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. TRANSCRIBER BUTTON STYLE
/// Color feedback and restrained resting depth for the custom buttons. Callers keep
/// geometry (padding, height, width) and typography in the label; the style owns fill, border,
/// foreground, hover, pressed, keyboard-focus and disabled colors, and makes the whole shape
/// clickable. Enabled compressing controls rest slightly raised (see `TranscriberControlDepth`);
/// pressing removes that depth at once and compresses the drawn control slightly; its layout
/// and hit region do not change. Native focus rings, keyboard activation and shortcuts are
/// unchanged.
struct TranscriberButtonStyle: ButtonStyle {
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

    /// The size sets the minimum height the style keeps. The label owns its side padding and its
    /// type, which `TranscriberButtonLabel` takes from this size.
    typealias Size = TranscriberControlSize

    var kind: Kind
    var size: Size? = nil
    /// Nil takes the 6 point button corner, at actual size on a zoom exempt surface.
    var shape: TranscriberControlShape? = nil
    /// Defaults to bordered for secondary, raised and destructive kinds.
    var bordered: Bool?
    /// Full-width list rows stay flat, without resting depth, and rely on the pressed fill alone.
    var compresses = true
    /// False draws a disabled control as its bare glyph in `textTertiary`, with no fill and no
    /// edge, for a history chevron or another icon beside its working twin. A text button keeps
    /// the plate, unless it sits inside a boxed control that is the plate.
    var disabledPlate = true
    /// True for a compact recovery action in the main window: the hit area becomes as high as a
    /// regular control while the drawn size stays. Without it a compact one still takes the hit
    /// floor.
    var extendsHitArea = false
    /// False lets a caller own the height of a filled or bordered button, such as a segment
    /// framed inside its track, instead of keeping the regular 28 point minimum.
    var usesDefaultHeight = true
    /// Extra click room over and under the drawn control, in plain points, for a control whose
    /// neighbours stand too close to grow sideways.
    var verticalHitOutset: CGFloat = 0
    /// True leaves the focus ring to a group that draws one ring for the whole control, so
    /// neighbouring segments never draw rings that cross at their divider.
    var suppressesFocusRing = false

    /// How far the hit area reaches past the drawn control on each side, in plain points. A named
    /// size drawn under the hit floor reaches it without being asked.
    static func hitOutset(size: Size?, extendsHitArea: Bool) -> CGFloat {
        if extendsHitArea { return max(0, Size.regular.height - (size ?? .compact).height) / 2 }
        guard let size else { return 0 }
        return TranscriberHitFloor.verticalOutset(height: size.height)
    }

    func makeBody(configuration: Configuration) -> some View {
        TranscriberButtonChrome(
            configuration: configuration,
            kind: Self.resolvedKind(kind, role: configuration.role),
            size: size,
            shape: shape,
            bordered: bordered ?? (kind == .secondary || kind == .raised || kind == .destructive || kind == .destructiveTinted),
            compresses: compresses,
            disabledPlate: disabledPlate,
            hitOutset: Self.hitOutset(size: size, extendsHitArea: extendsHitArea),
            usesDefaultHeight: usesDefaultHeight,
            verticalHitOutset: verticalHitOutset,
            suppressesFocusRing: suppressesFocusRing
        )
    }

    /// A `Button(role: .destructive)` takes the destructive treatment unless the caller already
    /// picked a destructive kind of its own.
    static func resolvedKind(_ kind: Kind, role: ButtonRole?) -> Kind {
        guard role == .destructive else { return kind }
        return kind == .destructiveTinted ? kind : .destructive
    }
}

/// The Transcriber button style for a control that shows on hover or keyboard focus only. It hides
/// what the control draws while the control itself stays whole. SwiftUI takes a button of no opacity
/// away from the keyboard and from VoiceOver. A nearly clear button stays with them, but it is still
/// drawn for nobody, and on a page of many cards that held back the charts' entrance by seconds.
struct TranscriberRevealedButtonStyle: ButtonStyle {
    let base: TranscriberButtonStyle
    let isVisible: Bool

    func makeBody(configuration: Configuration) -> some View {
        base.makeBody(configuration: configuration)
            .opacity(isVisible ? 1 : 0)
    }
}

// MARK: - 2. TRANSCRIBER BUTTON STYLE SHORTHAND
extension ButtonStyle where Self == TranscriberButtonStyle {
    static func transcriber(
        _ kind: TranscriberButtonStyle.Kind,
        size: TranscriberButtonStyle.Size? = nil,
        shape: TranscriberControlShape? = nil,
        bordered: Bool? = nil,
        compresses: Bool = true,
        disabledPlate: Bool = true,
        extendsHitArea: Bool = false,
        usesDefaultHeight: Bool = true,
        verticalHitOutset: CGFloat = 0,
        suppressesFocusRing: Bool = false
    ) -> TranscriberButtonStyle {
        TranscriberButtonStyle(kind: kind, size: size, shape: shape, bordered: bordered, compresses: compresses,
                               disabledPlate: disabledPlate, extendsHitArea: extendsHitArea,
                               usesDefaultHeight: usesDefaultHeight,
                               verticalHitOutset: verticalHitOutset,
                               suppressesFocusRing: suppressesFocusRing)
    }
}
/// The size of the button style, handed to the label so a compact button takes compact type and
/// sides without the caller naming the size twice.
private struct TranscriberButtonSizeKey: EnvironmentKey {
    static let defaultValue: TranscriberControlSize? = nil
}

extension EnvironmentValues {
    var transcriberButtonSize: TranscriberControlSize? {
        get { self[TranscriberButtonSizeKey.self] }
        set { self[TranscriberButtonSizeKey.self] = newValue }
    }
}

/// A text label with the side padding every filled or bordered button needs. The style draws its
/// fill and border at the label's own bounds, so a bare string would touch the edge. The label
/// takes the size of its button style, the regular one when the style names none, and stays at
/// actual size on a zoom exempt surface. A font set on a surrounding container does not reach it,
/// so a label that needs another type names it in `font`.
struct TranscriberButtonLabel: View {
    let title: String
    /// Nil takes the size of the button style.
    let size: TranscriberControlSize?
    /// A glyph before the title, such as the plus of a button that makes something.
    let leading: TranscriberPhosphorName?
    /// A glyph after the title, such as the caret of an action that opens choices.
    let trailing: TranscriberPhosphorName?
    /// Nil takes the type of the size.
    let font: Font?
    @Environment(\.transcriberButtonSize) private var buttonSize
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    init(_ title: String, size: TranscriberControlSize? = nil, leading: TranscriberPhosphorName? = nil,
         trailing: TranscriberPhosphorName? = nil, font: Font? = nil) {
        self.title = title
        self.size = size
        self.leading = leading
        self.trailing = trailing
        self.font = font
    }

    static func resolvedSize(_ own: TranscriberControlSize?, buttonSize: TranscriberControlSize?) -> TranscriberControlSize {
        own ?? buttonSize ?? .regular
    }

    var body: some View {
        let size = Self.resolvedSize(self.size, buttonSize: buttonSize)
        return HStack(spacing: m.spacing6) {
            if let leading {
                TranscriberIcon(leading, size: m.glyphSmall)
                    .accessibilityHidden(true)
            }
            Text(title)
                .lineLimit(1)
            if let trailing {
                TranscriberIcon(trailing, size: m.glyphSmall)
                    .accessibilityHidden(true)
            }
        }
        .font(font ?? size.font(m))
        .padding(.horizontal, m.rem(size.sidePadding))
    }
}

// MARK: - 3. TRANSCRIBER BUTTON CHROME
/// The area of a button that takes a click: its drawn shape, wider on every side or only taller.
struct TranscriberButtonHitShape: Shape {
    let face: TranscriberControlShape
    var outset: CGFloat = 0
    var verticalOutset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        guard verticalOutset > 0 else { return face.inset(by: -outset).path(in: rect) }
        return Path(rect.insetBy(dx: -outset, dy: -(outset + verticalOutset)))
    }
}

struct TranscriberButtonChrome: View {
    let configuration: ButtonStyleConfiguration
    let kind: TranscriberButtonStyle.Kind
    let size: TranscriberButtonStyle.Size?
    var minimumSide: CGFloat? = nil
    var shape: TranscriberControlShape? = nil
    let bordered: Bool
    let compresses: Bool
    var disabledPlate = true
    var hitOutset: CGFloat = 0
    var usesDefaultHeight = true
    var verticalHitOutset: CGFloat = 0
    /// True draws no ring of its own because a surrounding group draws the one ring.
    var suppressesFocusRing = false
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @TranscriberKeyboardFocus private var showsFocus
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.transcriberZoomExempt) private var exempt
    @Environment(\.transcriberForcedInteractionState) private var forcedInteraction
    @Environment(\.transcriberTriggerIsOpen) private var isTriggerOpen
    @Environment(\.controlSize) private var controlSize
    @Environment(\.font) private var inheritedFont
    /// Actual size under the notch, floating panels and guides; the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }
    @State private var isHovered = false

    private var face: TranscriberControlShape { shape ?? .rounded(m.cornerSmall) }

    private var interaction: TranscriberInteraction {
        TranscriberInteraction(isHovered: isHovered, isPressed: configuration.isPressed,
                               isFocused: showsFocus, isEnabled: isEnabled, forced: forcedInteraction)
    }

    private var state: TranscriberControlState { interaction.state }

    private var showsOpen: Bool { isTriggerOpen && interaction.looksEnabled }

    /// The state the face is painted in. An open trigger reads as pressed. It does not compress,
    /// because that answers the pointer alone.
    private var paintState: TranscriberControlState { showsOpen ? .pressed : state }

    /// The minimum the style keeps, so a filled or bordered button without an explicit size
    /// stands at the regular 28 point height its regular label is set for.
    private var resolvedMinimumHeight: CGFloat? {
        if let minimumSide { return m.rem(minimumSide) }
        if let size { return m.rem(size.height) }
        guard usesDefaultHeight else { return nil }
        switch kind {
        case .quiet: return nil
        default: return m.rem(TranscriberControlSize.regular.height)
        }
    }

    private var isStyleEnabled: Bool { interaction.looksEnabled }

    /// A disabled control that draws no plate: its label in `textTertiary` is the whole look.
    private var isBare: Bool { !isStyleEnabled && !disabledPlate }

    /// Fixed per button, so the layer structure never changes with state or appearance.
    private var depth: TranscriberControlDepth {
        guard compresses else { return .none }
        switch kind {
        case .primary, .recording: return .lifted
        case .secondary, .raised: return .edge
        case .tinted: return .rim
        case .destructive, .destructiveTinted, .quiet: return .none
        }
    }

    /// A label with no font from itself or its surroundings takes the system face of its control
    /// size, which does not follow the zoom. Away from actual size it gets that face resized, so a
    /// caller passes the plain control size: a stepped one would be scaled a second time.
    private var labelFont: Font? {
        guard inheritedFont == nil, m.factor != 1 else { return inheritedFont }
        switch controlSize {
        case .mini: return m.textStyle(.caption2)
        case .small: return m.textStyle(.subheadline)
        default: return m.textStyle(.body)
        }
    }

    var body: some View {
        styledLabel
            .environment(\.transcriberButtonSize, size)
            .font(labelFont)
            .frame(minWidth: minimumSide.map { m.rem($0) }, minHeight: resolvedMinimumHeight)
            .background {
                ZStack {
                    face.fill(baseFill)
                    switch depth {
                    case .lifted:
                        // The lip is the lower edge of an opaque face lifted by a second copy of
                        // the same fill, so the face under the label keeps its exact color. The
                        // copy is moved and clipped, never resized, so it cannot change the ends
                        // of a capsule and draw past its outline.
                        face.fill(TranscriberTheme.shadow.opacity(lipOpacity))
                            .allowsHitTesting(false)
                        face.fill(baseFill)
                            .offset(y: -TranscriberControlDepth.lipHeight)
                            .clipShape(face)
                            .allowsHitTesting(false)
                    case .edge:
                        // The highlight is the inset key-cap stroke of the Raycast style; a black
                        // lip disappears on a near-black surface, so a white top edge carries it.
                        face.fill(TranscriberTheme.textPrimary.opacity(highlightOpacity))
                            .allowsHitTesting(false)
                        face.fill(baseFill)
                            .offset(y: TranscriberControlDepth.lipHeight)
                            .clipShape(face)
                            .allowsHitTesting(false)
                    case .rim, .none:
                        EmptyView()
                    }
                    face.fill(stateOverlay)
                    if depth == .lifted || depth == .rim {
                        face.strokeBorder(rimColor, lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                    // The disabled edge lies under the label, so whatever the label draws on the
                    // same outline, such as the outline of a chosen segment, stays whole.
                    if !showsFocus && !isStyleEnabled && !isBare {
                        face.strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                            .allowsHitTesting(false)
                    }
                }
                .animation(TranscriberMotion.stateColorAnimation(pressed: paintState == .pressed, reduceMotion: reduceMotion), value: paintState)
            }
            .overlay {
                // The focus ring takes the place of the border, so the two never draw at once.
                if showsFocus {
                    EmptyView()
                } else if showsOpen {
                    // Also for a kind with no resting edge, so open never looks like a press.
                    face.strokeBorder(TranscriberTheme.borderStrong, lineWidth: TranscriberTheme.hairline)
                        .allowsHitTesting(false)
                } else if bordered && isStyleEnabled {
                    face.strokeBorder(
                        kind == .destructiveTinted ? TranscriberTheme.recording.opacity(0.2) : TranscriberTheme.surfaceBorder,
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
                }
            }
            .transcriberFocusRing(face, isFocused: showsFocus && !suppressesFocusRing)
            .modifier(TranscriberPressCompression(isPressed: compresses && state == .pressed))
            // Outside the scale effect: the full unscaled shape stays clickable while pressed.
            .contentShape(TranscriberButtonHitShape(face: face, outset: m.rem(hitOutset),
                                                    verticalOutset: m.rem(verticalHitOutset)))
            .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private var styledLabel: some View {
        if kind == .quiet {
            // Disabled quiet labels take textTertiary once, with no second opacity reduction.
            if isStyleEnabled {
                configuration.label
            } else {
                configuration.label.foregroundStyle(TranscriberTheme.textTertiary)
            }
        } else {
            configuration.label
                .foregroundStyle(foreground)
        }
    }

    private var foreground: Color {
        guard isStyleEnabled else { return TranscriberTheme.textTertiary }
        switch kind {
        case .primary: return TranscriberTheme.onAccent
        case .recording: return TranscriberTheme.onRecordingFill
        case .secondary, .raised, .quiet: return TranscriberTheme.textPrimary
        case .tinted: return TranscriberTheme.accentText
        case .destructive, .destructiveTinted: return TranscriberTheme.destructiveText
        }
    }

    /// Depth shows at rest and on hover/focus only; pressed, open and disabled controls are flat.
    private var isRaised: Bool {
        paintState == .rest || paintState == .highlighted
    }

    private var lipOpacity: Double {
        guard isRaised else { return 0 }
        return TranscriberControlDepth.lipOpacity(
            depth,
            increasedContrast: colorSchemeContrast == .increased
        )
    }

    private var highlightOpacity: Double {
        guard isRaised else { return 0 }
        return TranscriberControlDepth.highlightOpacity(
            depth,
            increasedContrast: colorSchemeContrast == .increased
        )
    }

    /// The same shades the hover/pressed overlays use, so the rim also moves away from the label.
    private var rimColor: Color {
        let opacity = isRaised ? TranscriberControlDepth.rimOpacity(depth, increasedContrast: colorSchemeContrast == .increased) : 0
        switch kind {
        case .primary: return TranscriberTheme.accentStateShade.opacity(opacity)
        case .recording: return TranscriberTheme.shadow.opacity(opacity)
        default: return TranscriberTheme.accent.opacity(opacity)
        }
    }

    private var baseFill: Color {
        // One disabled look for every kind: surfacePrimary fill, listBorder edge and a single
        // textTertiary label, so a disabled control never carries a second dimming pass.
        if isBare { return .clear }
        if !isStyleEnabled || state == .disabled { return TranscriberTheme.surfacePrimary }
        switch (kind, paintState) {
        case (.primary, _):
            return TranscriberTheme.accent
        case (.recording, _):
            return TranscriberTheme.recordingFill
        case (.secondary, _):
            return TranscriberTheme.surfacePrimary
        case (.raised, _):
            return TranscriberTheme.backgroundRaised
        case (.tinted, .pressed):
            return TranscriberTheme.accent.opacity(TranscriberTheme.accentTintPressed)
        case (.tinted, .highlighted):
            return TranscriberTheme.accent.opacity(TranscriberTheme.accentTintHover)
        case (.tinted, _):
            return TranscriberTheme.accent.opacity(TranscriberTheme.accentTintRest)
        case (.destructive, .pressed), (.destructiveTinted, .pressed):
            return TranscriberTheme.recording.opacity(TranscriberTheme.destructiveTintPressed)
        case (.destructive, .highlighted), (.destructiveTinted, .highlighted):
            return TranscriberTheme.recording.opacity(TranscriberTheme.destructiveTintHover)
        case (.destructiveTinted, .rest):
            return TranscriberTheme.recording.opacity(TranscriberTheme.destructiveTintRest)
        case (.destructive, _), (.destructiveTinted, _), (.quiet, _):
            return .clear
        }
    }

    /// Neutral feedback steps; accent fills shade away from their label instead.
    private var stateOverlay: Color {
        switch (kind, paintState) {
        case (.primary, .pressed), (.recording, .pressed):
            return TranscriberTheme.shadow.opacity(TranscriberTheme.stateOverlayPressed)
        case (.primary, .highlighted), (.recording, .highlighted):
            return TranscriberTheme.shadow.opacity(TranscriberTheme.stateOverlayHover)
        case (.secondary, .pressed), (.raised, .pressed), (.quiet, .pressed):
            return TranscriberTheme.textPrimary.opacity(TranscriberTheme.stateOverlayPressed)
        case (.secondary, .highlighted), (.raised, .highlighted), (.quiet, .highlighted):
            return TranscriberTheme.textPrimary.opacity(TranscriberTheme.stateOverlayHover)
        default:
            return .clear
        }
    }
}

