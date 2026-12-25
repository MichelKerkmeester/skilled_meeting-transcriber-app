// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Trigger Chrome
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one look of a control that opens a list of choices. A trigger wears one of three faces, so
// a reader can tell a form field from a header filter, and both answer the pointer, stay filled
// with a stronger edge while their panel is open and show the shared keyboard ring. The chrome owns
// fill, border, height and hit shape, which reaches the hit floor where the face is drawn lower.
// The label keeps its own text, padding and caret.
import SwiftUI

// MARK: - 1. FACES

enum TranscriberTriggerFace: CaseIterable, Equatable, Sendable {
    /// A value in a form: a bordered field at the regular control height.
    case field
    /// A filter or view choice in a header or search row: a bordered chip at the regular control
    /// height. A dense panel or row passes the compact size to the chrome.
    case chip
    /// A label inside a table row. Its border shows only on hover, open and keyboard focus.
    case bare

    /// The least height in plain points, or nil when the face keeps the height of its label.
    var minimumHeight: CGFloat? {
        switch self {
        case .field, .chip: return TranscriberControlSize.regular.height
        case .bare: return nil
        }
    }

    var showsFill: Bool { self != .bare }

    func showsBorder(isHovered: Bool, isOpen: Bool, isFocused: Bool) -> Bool {
        self != .bare || isHovered || isOpen || isFocused
    }

    func cornerRadius(_ metrics: TranscriberMetrics) -> CGFloat {
        self == .field ? metrics.cornerMedium : metrics.cornerSmall
    }
}

// MARK: - 2. LOGIC

enum TranscriberTriggerChromeLogic {
    /// An open trigger reads as pressed, so the chip that owns the open panel is the one that
    /// stays filled. Keyboard focus adds no fill: the ring alone says where the keyboard is.
    static func interaction(isHovered: Bool, isOpen: Bool, isPressed: Bool, isEnabled: Bool,
                            forced: TranscriberForcedInteractionState?) -> TranscriberInteraction {
        TranscriberInteraction(isHovered: isHovered, isPressed: isPressed || isOpen, isFocused: false,
                               isEnabled: isEnabled, forced: forced)
    }

    /// The edge of a drawn face. An open trigger is filled as a pressed one is, so its stronger
    /// edge is what tells the two apart.
    static func edge(isOpen: Bool, looksEnabled: Bool) -> Color {
        guard looksEnabled else { return TranscriberTheme.listBorder }
        return isOpen ? TranscriberTheme.borderStrong : TranscriberTheme.surfaceBorder
    }
}

// MARK: - 3. OPEN STATE

private struct TranscriberTriggerIsOpenKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True on the label of a trigger while its panel is open. The trigger sets it, the chrome
    /// reads it, so a chip built as a label never has to know which panel is up.
    var transcriberTriggerIsOpen: Bool {
        get { self[TranscriberTriggerIsOpenKey.self] }
        set { self[TranscriberTriggerIsOpenKey.self] = newValue }
    }
}

// MARK: - 4. PRESS

private struct TranscriberTriggerIsPressedKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    var transcriberTriggerIsPressed: Bool {
        get { self[TranscriberTriggerIsPressedKey.self] }
        set { self[TranscriberTriggerIsPressedKey.self] = newValue }
    }
}

/// Draws nothing of its own. It only tells the chrome on its label that the pointer is down,
/// which a chip built as a label cannot see for itself.
private struct TranscriberTriggerPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .environment(\.transcriberTriggerIsPressed, configuration.isPressed)
    }
}

extension View {
    /// The button style of a trigger whose label wears the chrome, in place of `.plain`, so the
    /// face answers a press with `stateOverlayPressed`.
    func transcriberTriggerPress() -> some View {
        buttonStyle(TranscriberTriggerPressStyle())
    }
}

// MARK: - 5. CHROME

private struct TranscriberTriggerChrome: ViewModifier {
    let face: TranscriberTriggerFace
    let isOpen: Bool
    let isPressed: Bool
    let isFocused: Bool?
    let size: TranscriberControlSize?
    @Environment(\.isFocused) private var environmentFocus
    @Environment(\.transcriberTriggerIsOpen) private var environmentOpen
    @Environment(\.transcriberTriggerIsPressed) private var environmentPressed
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.transcriberZoomExempt) private var exempt
    @State private var isHovered = false
    @State private var modality = TranscriberFocusModality.shared
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    func body(content: Content) -> some View {
        let open = isOpen || environmentOpen
        let focused = isFocused ?? environmentFocus
        let interaction = TranscriberTriggerChromeLogic.interaction(
            isHovered: isHovered, isOpen: open, isPressed: isPressed || environmentPressed,
            isEnabled: isEnabled, forced: forced)
        let shape = RoundedRectangle(cornerRadius: face.cornerRadius(m))
        // A click focuses a trigger too, and must leave no edge on a bare one.
        let keyboardFocused = TranscriberFocusRingLogic.shows(
            isFocused: focused, keyboardNavigation: modality.lastInput == .keyboard,
            forced: interaction.showsFocus, isEnabled: interaction.looksEnabled)
        let height = size?.height ?? face.minimumHeight
        // A face that keeps the height of its label has no known height to make up.
        let hitOutset = height.map { TranscriberHitFloor.verticalOutset(height: $0) } ?? 0
        content
            .frame(minHeight: height.map { m.rem($0) })
            .background {
                ZStack {
                    if face.showsFill {
                        shape.fill(TranscriberTheme.surfacePrimary)
                    }
                    shape.fill(TranscriberTheme.textPrimary.opacity(interaction.overlayOpacity))
                }
                .animation(TranscriberMotion.stateColorAnimation(pressed: interaction.showsPressed,
                                                                 reduceMotion: reduceMotion),
                           value: interaction)
            }
            .overlay {
                // A press keeps the edge that hover showed.
                if face.showsBorder(isHovered: interaction.showsHover || interaction.showsPressed, isOpen: open,
                                    isFocused: keyboardFocused) {
                    shape.strokeBorder(TranscriberTriggerChromeLogic.edge(isOpen: open, looksEnabled: interaction.looksEnabled),
                                       lineWidth: TranscriberTheme.hairline)
                        .allowsHitTesting(false)
                }
            }
            .transcriberFocusRing(shape, isFocused: focused)
            .contentShape(TranscriberButtonHitShape(face: .rounded(face.cornerRadius(m)),
                                                    verticalOutset: m.rem(hitOutset)))
            .onHover { isHovered = $0 }
    }
}

extension View {
    /// Draws a trigger face behind a label. Put it on the label of a button or a menu trigger,
    /// after the label's own padding, and never twice on one control.
    func transcriberTriggerChrome(_ face: TranscriberTriggerFace, isOpen: Bool = false,
                                  isPressed: Bool = false, isFocused: Bool? = nil,
                                  size: TranscriberControlSize? = nil) -> some View {
        modifier(TranscriberTriggerChrome(face: face, isOpen: isOpen, isPressed: isPressed, isFocused: isFocused,
                                          size: size))
    }
}
