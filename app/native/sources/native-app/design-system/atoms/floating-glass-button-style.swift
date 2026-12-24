// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Floating Glass Button Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. TRANSCRIBER FLOATING GLASS BUTTON STYLE
/// Native glass is reserved for a small number of floating navigation affordances.
/// The label owns geometry, exactly as it does in the solid control styles.
struct TranscriberFloatingGlassButtonStyle: ButtonStyle {
    var shape: TranscriberControlShape = .capsule

    func makeBody(configuration: Configuration) -> some View {
        TranscriberFloatingGlassChrome(configuration: configuration, shape: shape)
    }
}

// MARK: - 2. TRANSCRIBER FLOATING GLASS CHROME
private struct TranscriberFloatingGlassChrome: View {
    let configuration: ButtonStyleConfiguration
    let shape: TranscriberControlShape
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    var body: some View {
        if #available(macOS 26.0, *),
           !reduceTransparency, contrast != .increased,
           isEnabled {
            configuration.label
                // Keep state feedback even when Reduce Motion disables glass interactivity.
                .background {
                    shape.fill(TranscriberTheme.textPrimary.opacity(configuration.isPressed ? TranscriberTheme.stateOverlayPressed : 0))
                        .allowsHitTesting(false)
                }
                .glassEffect(.regular.interactive(!reduceMotion), in: shape)
                .transcriberFocusRing(shape, isFocused: isFocused)
                .contentShape(shape)
        } else {
            TranscriberButtonStyle(kind: .raised, shape: shape)
                .makeBody(configuration: configuration)
        }
    }
}

