// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Focus Ring
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one keyboard focus ring of the app. No other file strokes `accentText` around a control.
import SwiftUI

// MARK: - 1. PLACEMENT
/// Where the ring stands. `outside` is the default: it clears the control by a dark gap, so it
/// reads on a pale fill of its own color too. `inside` is for a full-width row, a table cell or a
/// field, where a neighbour or the scroll edge would cut an outer ring.
enum TranscriberFocusRingPlacement: Equatable, Sendable {
    case outside, inside
}

// MARK: - 2. RULE
enum TranscriberFocusRingLogic {
    /// Whether the ring draws. A gallery's forced focus draws it, and real focus draws it after
    /// keyboard navigation. A boxed text field shows it for the pointer as well, because a click
    /// there places the caret. A disabled control never draws it.
    static func shows(isFocused: Bool, keyboardNavigation: Bool, forced: Bool = false,
                      isEnabled: Bool = true, showsForPointer: Bool = false) -> Bool {
        guard isEnabled else { return false }
        return TranscriberFocusModalityLogic.showsFocusRing(
            isFocused: isFocused, keyboardNavigation: keyboardNavigation || showsForPointer, forced: forced)
    }
}

// MARK: - 3. KEYBOARD FOCUS
/// True while the enclosing control shows its focus, for a style that also changes its fill or its
/// border then. It reads the focus, the last input, the gallery's forced state and the enabled
/// state, so a style repeats none of them.
@propertyWrapper
struct TranscriberKeyboardFocus: DynamicProperty {
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberForcedInteractionState) private var forced
    @State private var modality = TranscriberFocusModality.shared

    init() {}

    var wrappedValue: Bool {
        TranscriberFocusRingLogic.shows(
            isFocused: isFocused, keyboardNavigation: modality.lastInput == .keyboard,
            forced: forced == .focused, isEnabled: isEnabled && forced != .disabled)
    }
}

// MARK: - 4. RING
private struct TranscriberFocusRingModifier<S: InsettableShape>: ViewModifier {
    let shape: S
    let isFocused: Bool
    let placement: TranscriberFocusRingPlacement
    let showsForPointer: Bool
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.transcriberZoomExempt) private var exempt
    @State private var modality = TranscriberFocusModality.shared
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var isVisible: Bool {
        TranscriberFocusRingLogic.shows(
            isFocused: isFocused, keyboardNavigation: modality.lastInput == .keyboard,
            forced: forced == .focused, isEnabled: isEnabled && forced != .disabled,
            showsForPointer: showsForPointer)
    }

    func body(content: Content) -> some View {
        content.overlay {
            if isVisible {
                ring.allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private var ring: some View {
        let width = m.focusRingWidth
        switch placement {
        case .outside:
            let gap = m.focusRingGap
            ZStack {
                shape.inset(by: -gap / 2)
                    .stroke(TranscriberTheme.backgroundBase, lineWidth: gap)
                shape.inset(by: -(gap + width / 2))
                    .stroke(TranscriberTheme.accentText, lineWidth: width)
            }
        case .inside:
            shape.strokeBorder(TranscriberTheme.accentText, lineWidth: width)
        }
    }
}

extension View {
    /// Draws the shared focus ring around `shape`. Put it on a control after its fill and border
    /// and pass the plain focus value. The ring itself follows the last input, the forced gallery
    /// state, the enabled state and the zoom. A search field does not use it: its caret is enough.
    func transcriberFocusRing<S: InsettableShape>(
        _ shape: S,
        isFocused: Bool,
        placement: TranscriberFocusRingPlacement = .outside,
        showsForPointer: Bool = false
    ) -> some View {
        modifier(TranscriberFocusRingModifier(shape: shape, isFocused: isFocused,
                                              placement: placement, showsForPointer: showsForPointer))
    }
}
