// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Floating Glass Button Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. MUESLI FLOATING GLASS BUTTON STYLE
/// Native glass is reserved for a small number of floating navigation affordances.
/// The label owns geometry, exactly as it does in the solid control styles.
struct MuesliFloatingGlassButtonStyle: ButtonStyle {
    var shape: MuesliControlShape = .capsule

    func makeBody(configuration: Configuration) -> some View {
        MuesliFloatingGlassChrome(configuration: configuration, shape: shape)
    }
}

// MARK: - 2. MUESLI FLOATING GLASS CHROME
private struct MuesliFloatingGlassChrome: View {
    let configuration: ButtonStyleConfiguration
    let shape: MuesliControlShape
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isFocused) private var isFocused
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.muesliZoomExempt) private var exempt
    private var m: MuesliMetrics { exempt ? .fixed : .live }

    var body: some View {
        if #available(macOS 26.0, *),
           !reduceTransparency, contrast != .increased,
           isEnabled {
            configuration.label
                // Keep state feedback even when Reduce Motion disables glass interactivity.
                .background {
                    shape.fill(MuesliTheme.textPrimary.opacity(configuration.isPressed ? 0.11 : 0))
                        .allowsHitTesting(false)
                }
                .glassEffect(.regular.interactive(!reduceMotion), in: shape)
                .overlay {
                    if isFocused {
                        let width = m.rem(MuesliTheme.focusRingWidth)
                        let gap = m.rem(MuesliTheme.focusRingGap)
                        ZStack {
                            shape.inset(by: -gap / 2)
                                .stroke(MuesliTheme.backgroundBase, lineWidth: gap)
                            shape.inset(by: -(gap + width / 2))
                                .stroke(MuesliTheme.accentText, lineWidth: width)
                        }
                        .allowsHitTesting(false)
                    }
                }
                .contentShape(shape)
        } else {
            MuesliButtonStyle(kind: .raised, shape: shape)
                .makeBody(configuration: configuration)
        }
    }
}

