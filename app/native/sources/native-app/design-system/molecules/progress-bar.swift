// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Progress Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one determinate progress bar: a 6 point capsule that grows with the window zoom, which the
/// native linear bar does not. It takes the width it is given.
struct TranscriberProgressBar: View {
    static let height: CGFloat = 6

    /// From 0 to 1. A value outside is held at the nearer end.
    let fraction: Double
    var tint: Color = TranscriberTheme.accent
    /// What VoiceOver names the bar.
    var label = "Progress"
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    static func clamped(_ fraction: Double) -> Double {
        fraction.isFinite ? min(max(fraction, 0), 1) : 0
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(TranscriberTheme.surfacePrimary)
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * CGFloat(Self.clamped(fraction)))
            }
        }
        .frame(height: m.rem(Self.height))
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(Int((Self.clamped(fraction) * 100).rounded())) percent")
    }
}
