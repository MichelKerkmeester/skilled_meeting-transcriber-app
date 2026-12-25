// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Selectable Card
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one look of a card that can be chosen, such as a use or a model in setup and Settings. The
// card answers the pointer, a press and the keyboard, and a chosen card takes the selected fill
// and the accent edge. A disabled card is flat, with a quiet edge and tertiary words. The label
// owns its content and its inset.
import SwiftUI

/// Draws a card behind a button's label. The caller keeps the selected trait and the value that
/// VoiceOver reads, because only it knows whether one or several cards can be chosen.
struct TranscriberSelectableCardStyle: ButtonStyle {
    var isSelected = false

    func makeBody(configuration: Configuration) -> some View {
        TranscriberSelectableCardFace(configuration: configuration, isSelected: isSelected)
    }
}

private struct TranscriberCardIsDisabledKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    /// True on the label of a selectable card while the card is disabled.
    var transcriberCardIsDisabled: Bool {
        get { self[TranscriberCardIsDisabledKey.self] }
        set { self[TranscriberCardIsDisabledKey.self] = newValue }
    }
}

private struct TranscriberCardInk: ViewModifier {
    let ink: Color
    @Environment(\.transcriberCardIsDisabled) private var isDisabled

    func body(content: Content) -> some View {
        content.foregroundStyle(isDisabled ? TranscriberTheme.textTertiary : ink)
    }
}

extension View {
    /// The ink of a word or glyph on a selectable card, which turns tertiary while the card is
    /// disabled. A label names its own inks, so the card cannot replace them from outside.
    func transcriberCardInk(_ ink: Color) -> some View {
        modifier(TranscriberCardInk(ink: ink))
    }

    /// Leaves this part of a selectable card's label in its own ink while the card is disabled,
    /// for the line that says why it is.
    func transcriberKeepsInkOnDisabledCard() -> some View {
        environment(\.transcriberCardIsDisabled, false)
    }
}

private struct TranscriberSelectableCardFace: View {
    let configuration: ButtonStyleConfiguration
    let isSelected: Bool
    @State private var isHovered = false
    @TranscriberKeyboardFocus private var showsFocus
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
        let interaction = TranscriberInteraction(isHovered: isHovered, isPressed: configuration.isPressed,
                                                 isFocused: showsFocus, isEnabled: isEnabled, forced: forced)
        configuration.label
            .environment(\.transcriberCardIsDisabled, !isEnabled)
            .background {
                ZStack {
                    shape.fill(fill)
                    shape.fill(TranscriberTheme.textPrimary.opacity(interaction.overlayOpacity))
                }
                .animation(TranscriberMotion.stateColorAnimation(pressed: interaction.showsPressed,
                                                                 reduceMotion: reduceMotion),
                           value: interaction)
            }
            .overlay {
                shape.strokeBorder(edge, lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .transcriberFocusRing(shape, isFocused: showsFocus)
            .contentShape(shape)
            .onHover { isHovered = $0 }
    }

    private var fill: Color {
        guard isEnabled else { return TranscriberTheme.surfacePrimary }
        return isSelected ? TranscriberTheme.surfaceSelected : TranscriberTheme.backgroundRaised
    }

    private var edge: Color {
        guard isEnabled else { return TranscriberTheme.listBorder }
        return isSelected ? TranscriberTheme.accent : TranscriberTheme.surfaceBorder
    }
}
