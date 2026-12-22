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
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        if #available(macOS 26.0, *),
           !reduceTransparency, contrast != .increased,
           isEnabled {
            configuration.label
                // Keep state feedback even when Reduce Motion disables glass interactivity.
                .background {
                    shape.fill(TranscriberTheme.textPrimary.opacity(configuration.isPressed ? 0.11 : 0))
                        .allowsHitTesting(false)
                }
                .glassEffect(.regular.interactive(!reduceMotion), in: shape)
                .overlay {
                    if isFocused {
                        let width = m.focusRingWidth
                        let gap = m.focusRingGap
                        ZStack {
                            shape.inset(by: -gap / 2)
                                .stroke(TranscriberTheme.backgroundBase, lineWidth: gap)
                            shape.inset(by: -(gap + width / 2))
                                .stroke(TranscriberTheme.accentText, lineWidth: width)
                        }
                        .allowsHitTesting(false)
                    }
                }
                .contentShape(shape)
        } else {
            TranscriberButtonStyle(kind: .raised, shape: shape)
                .makeBody(configuration: configuration)
        }
    }
}

