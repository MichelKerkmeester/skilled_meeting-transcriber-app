// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Control Styles
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. MUESLI MOTION
/// Shared motion policy: short color feedback that is removed entirely under Reduce Motion.
enum MuesliMotion {
    static let feedback = Animation.easeOut(duration: 0.12)
    static let navigation = Animation.easeInOut(duration: 0.15)
    /// Press compression settles almost at once and releases quickly. The action never waits for it.
    static let pressIn = Animation.easeOut(duration: 0.06)
    static let pressRelease = Animation.easeOut(duration: 0.14)
    /// Visual scale of a pressed control. Layout and hit regions keep their full size.
    static let pressedScale: CGFloat = 0.98

    static func animation(_ base: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : base
    }

    /// Pressed colors appear immediately; leaving the pressed state fades back.
    static func stateColorAnimation(pressed: Bool, reduceMotion: Bool) -> Animation? {
        reduceMotion || pressed ? nil : feedback
    }

    /// For actions outside a view body, where the environment value is not at hand.
    static var prefersReducedMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    /// `withAnimation` that applies the change immediately under Reduce Motion.
    @discardableResult
    static func perform<Result>(_ base: Animation = navigation, _ body: () throws -> Result) rethrows -> Result {
        try withAnimation(prefersReducedMotion ? nil : base, body)
    }
}

// MARK: - 3. MUESLI CONTROL SHAPE
/// The one shape a control uses for its fill, border and hit area.
struct MuesliControlShape: InsettableShape {
    enum Form {
        case rounded(CGFloat)
        case capsule
        case circle
    }

    var form: Form
    var insetAmount: CGFloat = 0

    static func rounded(_ radius: CGFloat = MuesliTheme.cornerMedium) -> MuesliControlShape {
        MuesliControlShape(form: .rounded(radius))
    }
    static let capsule = MuesliControlShape(form: .capsule)
    static let circle = MuesliControlShape(form: .circle)

    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        switch form {
        case .rounded(let radius):
            return RoundedRectangle(cornerRadius: max(0, radius - insetAmount)).path(in: rect)
        case .capsule:
            return Capsule().path(in: rect)
        case .circle:
            return Circle().path(in: rect)
        }
    }

    func inset(by amount: CGFloat) -> MuesliControlShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}

// MARK: - 8. MUESLI PRESS COMPRESSION
/// Visual-only press compression for custom controls. Apply after fills and borders and before
/// `contentShape`, so the hit region keeps its full unscaled frame. Reduce Motion removes it;
/// color feedback remains.
struct MuesliPressCompression: ViewModifier {
    var isPressed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : (isPressed ? MuesliMotion.pressIn : MuesliMotion.pressRelease)) {
            $0.scaleEffect(isPressed && !reduceMotion ? MuesliMotion.pressedScale : 1)
        }
    }
}

// MARK: - 9. MUESLI CONTROL DEPTH
/// Resting depth for enabled, compressing buttons: solid 1pt edges, no shadows or gradients.
/// - `lifted` (primary, success, recording): keeps its darker lower lip plus inset rim.
/// - `edge` (secondary, raised): now carries a 1 pt white highlight along its top edge, the
///   inset key-cap stroke of the Raycast style, instead of a lip, because a black lip does
///   not read on near-black surfaces.
/// - `rim` (tinted): a quieter same-hue inset rim and no lip.
/// Quiet and destructive kinds, `compresses: false` rows, pressed and disabled controls are flat.
/// Edges sit at the shape's border, inside the label's own padding, never behind text.
enum MuesliControlDepth {
    case none, rim, edge, lifted

    static let lipHeight: CGFloat = 1

    /// Black lip opacity under an opaque face, by Increase Contrast.
    static func lipOpacity(_ depth: MuesliControlDepth, increasedContrast: Bool) -> Double {
        switch depth {
        case .lifted:
            return increasedContrast ? 0.40 : 0.26
        case .edge, .rim, .none:
            return 0
        }
    }

    /// White top-edge highlight opacity, the inset key-cap stroke, by Increase Contrast.
    static func highlightOpacity(_ depth: MuesliControlDepth, increasedContrast: Bool) -> Double {
        switch depth {
        case .edge: return increasedContrast ? 0.16 : 0.10
        case .rim, .lifted, .none: return 0
        }
    }

    static func rimOpacity(_ depth: MuesliControlDepth, increasedContrast: Bool) -> Double {
        switch depth {
        case .lifted: return increasedContrast ? 0.20 : 0.10
        case .rim: return increasedContrast ? 0.26 : 0.14
        case .edge, .none: return 0
        }
    }
}

// MARK: - 10. MUESLI CONTROL STATE
enum MuesliControlState: Equatable {
    case rest, highlighted, pressed, disabled

    init(isEnabled: Bool, isPressed: Bool, isHighlighted: Bool) {
        if !isEnabled {
            self = .disabled
        } else if isPressed {
            self = .pressed
        } else if isHighlighted {
            self = .highlighted
        } else {
            self = .rest
        }
    }
}

private struct MuesliForcedControlStateKey: EnvironmentKey {
    static let defaultValue: MuesliControlState? = nil
}

extension EnvironmentValues {
    /// A fixed control state for the screenshot reference, which cannot hover or press a view.
    /// Nil follows the pointer and keyboard; render pages set it for rest, hover and pressed proof.
    var muesliForcedControlState: MuesliControlState? {
        get { self[MuesliForcedControlStateKey.self] }
        set { self[MuesliForcedControlStateKey.self] = newValue }
    }
}

// MARK: - 13. VIEW ROW ACTIVATION
extension View {
    /// Keyboard and VoiceOver activation for a gesture-driven row that cannot become a Button
    /// because it hosts nested controls, a drag source or a context menu. Pointer behavior is
    /// unchanged; the row is focusable only when full keyboard navigation is on.
    func muesliRowActivation(isSelected: Bool = false, action: @escaping () -> Void) -> some View {
        self
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, action)
            .focusable(interactions: .activate)
            .onKeyPress(keys: [.space, .return]) { _ in
                action()
                return .handled
            }
    }
}


// MARK: - 14. VIEW SELECTION OUTLINE
extension View {
    /// A structural selected cue for states whose fill alone is too quiet to read.
    func muesliSelectionOutline(_ selected: Bool, radius: CGFloat = MuesliTheme.cornerSmall) -> some View {
        overlay {
            if selected {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(MuesliTheme.textSecondary, lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - 17. MUESLI CARD

extension View {
    /// The one card chrome: a raised fill, a hairline edge and the large radius. A card groups a
    /// block of content, so it leaves the inset to the page that knows its density. It never
    /// carries a state hue; a state belongs to a badge or a glyph inside it.
    func muesliCard(inset: CGFloat = MuesliTheme.spacing16) -> some View {
        self
            .padding(inset)
            .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}
