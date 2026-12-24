// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Screen Control Styles
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The control styles that one screen or one shared chrome uses. They live beside the atoms
// so every ButtonStyle in the app sits in the design system, with the same focus, hover and
// press treatment as the shared buttons.
import SwiftUI

/// The fill of a header control: pressed over hover over rest, each a step of the surface ladder.
struct ChatHeaderIconButtonStyle: ButtonStyle {
    let hovering: Bool
    let filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        ChatHeaderIconButtonFace(configuration: configuration, hovering: hovering, filled: filled)
    }
}

/// The face of a chat header button: the shared hover and press steps and the focus ring.
private struct ChatHeaderIconButtonFace: View {
    let configuration: ButtonStyleConfiguration
    let hovering: Bool
    let filled: Bool
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberForcedInteractionState) private var forced

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
        let interaction = TranscriberInteraction(isHovered: hovering, isPressed: configuration.isPressed,
                                                 isFocused: isFocused, isEnabled: isEnabled, forced: forced)
        configuration.label
            .background {
                ZStack {
                    shape.fill(filled ? TranscriberTheme.surfacePrimary : Color.clear)
                    shape.fill(TranscriberTheme.textPrimary.opacity(interaction.overlayOpacity))
                }
            }
            .transcriberFocusRing(shape, isFocused: isFocused)
    }
}


struct InsightsStatButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        InsightsStatTile(configuration: configuration, reduceMotion: reduceMotion)
    }
}

struct InsightsStatTile: View {
    let configuration: ButtonStyleConfiguration
    let reduceMotion: Bool
    @Environment(\.isFocused) private var isFocused

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? TranscriberMotion.pressedScale : 1)
            .animation(TranscriberMotion.animation(configuration.isPressed ? TranscriberMotion.pressIn : TranscriberMotion.pressRelease,
                                                   reduceMotion: reduceMotion), value: configuration.isPressed)
            .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium),
                                  isFocused: isFocused)
    }
}

// MARK: - 6. SIDEBAR ROW BUTTON STYLE
/// Navigation uses fills for selection and pointer feedback. Only keyboard focus gets a ring.
struct SidebarRowButtonStyle: ButtonStyle {
    var isSelected = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(SidebarRowFeedback(isSelected: isSelected, isPressed: configuration.isPressed))
    }
}

// MARK: - 7. SIDEBAR HEADER BUTTON STYLE
/// For a row's primary button when the row also hosts sibling actions: the row draws one
/// shared fill (`SidebarRowFeedback`), so this style only reports the press and focus.
struct SidebarHeaderButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        SidebarHeaderButtonBody(configuration: configuration, isPressed: $isPressed)
    }
}

// MARK: - 8. SIDEBAR HEADER BUTTON BODY
struct SidebarHeaderButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @Binding var isPressed: Bool
    @Environment(\.isFocused) private var isFocused

    var body: some View {
        configuration.label
            .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall),
                                  isFocused: isFocused, placement: .inside)
            .onChange(of: configuration.isPressed) { _, pressed in isPressed = pressed }
    }
}


// MARK: - 10. SIDEBAR ROW FEEDBACK
/// Flat by design: navigation rows acknowledge a press with an immediate fill, not a scale.
struct SidebarRowFeedback: ViewModifier {
    var isSelected: Bool
    var isPressed = false
    /// A folded row that hides the selected folder rests on the quiet plate, so the selection
    /// never disappears from the tree.
    var holdsSelection = false
    /// Draws the focus ring in a reference picture, which cannot focus the row itself.
    var drawsFocus = false
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .fill(isSelected ? TranscriberTheme.surfaceSelected :
                          (holdsSelection || (isEnabled && (isHovered || isPressed)) ? TranscriberTheme.backgroundHover : .clear))
                    .overlay {
                        if isEnabled && isPressed {
                            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                                .fill(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacityFaint))
                        }
                    }
                    .allowsHitTesting(false)
                    .animation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion), value: isHovered)
            }
            .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall),
                                  isFocused: isFocused || drawsFocus, placement: .inside,
                                  showsForPointer: drawsFocus)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }
}

/// A plain tab with the app's 2 point Mist focus ring when keyboard navigation reaches it.
struct TranscriberUnderlineTabButtonStyle: ButtonStyle {
    let showsFocus: Bool

    func makeBody(configuration: Configuration) -> some View {
        TranscriberUnderlineTabChrome(configuration: configuration, showsFocus: showsFocus)
    }
}

private struct TranscriberUnderlineTabChrome: View {
    let configuration: ButtonStyleConfiguration
    let showsFocus: Bool

    var body: some View {
        configuration.label
            .padding(.horizontal, TranscriberTheme.spacing4)
            .overlay {
                // The ring clears the underline, which sits in the last four points of the tab.
                Color.clear
                    .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall),
                                          isFocused: showsFocus, placement: .inside)
                    .padding(.bottom, TranscriberTheme.spacing4)
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, -TranscriberTheme.spacing4)
    }
}

/// The face of a pop-up or menu trigger. The height comes first, then one fill behind the label:
/// every fill is opaque, so one drawn over the label would blank the title of an open control.
/// `height` and `corner` are plain points for a trigger with a size of its own. Without them the
/// trigger is as high and as round as every other control.
struct TranscriberTriggerButtonStyle: ButtonStyle {
    var isOpen: Bool
    var isFocused: Bool
    var isHovering: Bool
    var height: CGFloat? = nil
    var corner: CGFloat? = nil
    var isEnabled: Bool
    var size: TranscriberControlSize = .regular

    func makeBody(configuration: Configuration) -> some View {
        TranscriberTriggerButtonFace(
            configuration: configuration, isOpen: isOpen, isFocused: isFocused, isHovering: isHovering,
            isEnabled: isEnabled, minHeight: height.map { rem($0) } ?? rem(size.height),
            cornerRadius: corner.map { rem($0) } ?? TranscriberTheme.cornerMedium)
    }

    /// The one fill of the face. An open trigger looks pressed, and a focused one keeps that fill
    /// under its ring. A disabled one rests, whatever else is true.
    static func fill(_ interaction: TranscriberInteraction, isOpen: Bool) -> Color {
        guard interaction.looksEnabled else { return TranscriberTheme.surfacePrimary }
        if isOpen || interaction.showsFocus { return TranscriberTheme.surfaceSelected }
        switch interaction.state {
        case .pressed: return TranscriberTheme.surfaceSelected
        case .highlighted: return TranscriberTheme.backgroundHover
        case .rest, .disabled: return TranscriberTheme.surfacePrimary
        }
    }
}

/// Draws the trigger as a view, because a button style itself cannot read the forced state.
private struct TranscriberTriggerButtonFace: View {
    let configuration: ButtonStyleConfiguration
    let isOpen: Bool
    let isFocused: Bool
    let isHovering: Bool
    let isEnabled: Bool
    let minHeight: CGFloat
    let cornerRadius: CGFloat
    @Environment(\.transcriberForcedInteractionState) private var forced

    private var interaction: TranscriberInteraction {
        TranscriberInteraction(isHovered: isHovering, isPressed: configuration.isPressed,
                               isFocused: isFocused, isEnabled: isEnabled, forced: forced)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        configuration.label
            .frame(minHeight: minHeight)
            .background {
                shape.fill(TranscriberTriggerButtonStyle.fill(interaction, isOpen: isOpen))
            }
            .overlay {
                // The open fill is the pressed one, so the edge is what tells the two apart.
                if isOpen && interaction.looksEnabled {
                    shape.strokeBorder(TranscriberTriggerChromeLogic.edge(isOpen: true, looksEnabled: true),
                                       lineWidth: TranscriberTheme.hairline)
                        .allowsHitTesting(false)
                }
            }
            .transcriberFocusRing(shape, isFocused: isFocused)
    }
}

// MARK: - ZOOMED CHECK BOX
/// The square check box of the app, which follows the zoom. The system toggle stands in for it to
/// VoiceOver. `showsLabel` draws the toggle's label beside the box, and a click on it ticks too.
struct ZoomedCheckboxStyle: ToggleStyle {
    var showsLabel = false

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            if showsLabel {
                configuration.label
            }
        }
        .buttonStyle(BoxButtonStyle(isOn: configuration.isOn, showsLabel: showsLabel))
        .focusEffectDisabled()
        .accessibilityRepresentation {
            // The system style here, so the representation never re-enters this style.
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.checkbox)
        }
    }

    private struct BoxButtonStyle: ButtonStyle {
        let isOn: Bool
        let showsLabel: Bool

        func makeBody(configuration: ButtonStyleConfiguration) -> some View {
            Box(isOn: isOn, showsLabel: showsLabel, configuration: configuration)
        }
    }

    /// The drawn box alone, also for a card that shows a tick and takes no click.
    struct Face: View {
        let isOn: Bool
        var overlayOpacity: Double = 0

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny)
            ZStack {
                shape.fill(isOn ? TranscriberTheme.accent : TranscriberTheme.backgroundBase)
                shape.strokeBorder(isOn ? TranscriberTheme.accent : TranscriberTheme.borderStrong,
                                   lineWidth: TranscriberTheme.hairline)
                if isOn {
                    TranscriberIcon(.check, size: rem(ZoomedCheckboxMetrics.checkGlyph), weight: .line)
                        .foregroundStyle(TranscriberTheme.onAccent)
                }
                // A ticked box is pale, so its wash has to darken it.
                shape.fill((isOn ? TranscriberTheme.shadow : TranscriberTheme.textPrimary).opacity(overlayOpacity))
            }
            .frame(width: rem(ZoomedCheckboxMetrics.checkBoxSide), height: rem(ZoomedCheckboxMetrics.checkBoxSide))
        }
    }

    private struct Box: View {
        let isOn: Bool
        let showsLabel: Bool
        let configuration: ButtonStyleConfiguration
        @State private var isHovered = false
        @Environment(\.isFocused) private var isFocused
        @Environment(\.transcriberLooksEnabled) private var isEnabled
        @Environment(\.transcriberForcedInteractionState) private var forced

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny)
            let interaction = TranscriberInteraction(isHovered: isHovered, isPressed: configuration.isPressed,
                                                     isFocused: isFocused, isEnabled: isEnabled, forced: forced)
            HStack(spacing: TranscriberTheme.spacing8) {
                Face(isOn: isOn, overlayOpacity: interaction.overlayOpacity)
                    .transcriberFocusRing(shape, isFocused: isFocused)
                if showsLabel {
                    configuration.label
                }
            }
            .opacity(interaction.looksEnabled ? 1 : TranscriberTheme.disabledGraphic)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
        }
    }
}

private enum ZoomedCheckboxMetrics {
    /// The side the system box draws at actual size. Both lengths are scaled where they are drawn.
    static let checkBoxSide: CGFloat = 16
    static let checkGlyph: CGFloat = 12
}

// MARK: - Styles of single screens

/// The plate of Send and Stop: the fill, the shared hover and press steps and the keyboard ring.
struct ChatComposerButtonStyle: ButtonStyle {
    let fill: Color

    func makeBody(configuration: Configuration) -> some View {
        Face(fill: fill, configuration: configuration)
    }

    private struct Face: View {
        let fill: Color
        let configuration: ButtonStyleConfiguration
        @State private var isHovered = false
        @Environment(\.isFocused) private var isFocused
        @Environment(\.transcriberLooksEnabled) private var isEnabled
        @Environment(\.transcriberForcedInteractionState) private var forced

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
            let interaction = TranscriberInteraction(isHovered: isHovered, isPressed: configuration.isPressed,
                                                     isFocused: isFocused, isEnabled: isEnabled, forced: forced)
            configuration.label
                .background {
                    ZStack {
                        shape.fill(fill)
                        shape.fill((isEnabled ? TranscriberTheme.accentStateShade : TranscriberTheme.textPrimary).opacity(interaction.overlayOpacity))
                    }
                }
                .transcriberFocusRing(shape, isFocused: isFocused)
                .contentShape(Rectangle())
                .onHover { isHovered = $0 }
        }
    }
}

/// A locked name: plain text at rest and the shared ring while the keyboard rests on it.
struct PeopleLockedNameStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration)
    }

    private struct Face: View {
        let configuration: ButtonStyleConfiguration
        @TranscriberKeyboardFocus private var showsFocus

        var body: some View {
            configuration.label
                .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium),
                                      isFocused: showsFocus, placement: .inside)
        }
    }
}

/// The round play button of a voice: the 20 point drawing in a hit area of 24 by 28, which takes no
/// extra room in the row.
struct PeoplePlayButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration)
    }

    private struct Face: View {
        /// The click area is narrower than it is high, so a row of voices keeps its columns.
        private static let hitWidth: CGFloat = 24

        let configuration: ButtonStyleConfiguration
        @State private var isHovered = false
        @TranscriberKeyboardFocus private var showsFocus
        @Environment(\.transcriberLooksEnabled) private var isEnabled
        @Environment(\.transcriberForcedInteractionState) private var forced

        var body: some View {
            let interaction = TranscriberInteraction(isHovered: isHovered, isPressed: configuration.isPressed,
                                                     isFocused: showsFocus, isEnabled: isEnabled, forced: forced)
            configuration.label
                .overlay {
                    Circle().fill(TranscriberTheme.textPrimary.opacity(interaction.overlayOpacity))
                        .allowsHitTesting(false)
                }
                .transcriberFocusRing(Circle(), isFocused: showsFocus)
                .frame(width: rem(Self.hitWidth), height: TranscriberTheme.controlHeight)
                .contentShape(Rectangle())
                .onHover { isHovered = $0 }
                .padding(.horizontal, -TranscriberTheme.spacing2)
        }
    }
}

/// The recorder's press without a plate of its own, with the shared focus ring around it.
struct ShortcutRecorderButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ShortcutRecorderChrome(configuration: configuration)
    }
}

struct ShortcutRecorderChrome: View {
    let configuration: ButtonStyleConfiguration
    @TranscriberKeyboardFocus private var showsFocus

    var body: some View {
        configuration.label
            .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall), isFocused: showsFocus)
            .focusEffectDisabled()
    }
}
