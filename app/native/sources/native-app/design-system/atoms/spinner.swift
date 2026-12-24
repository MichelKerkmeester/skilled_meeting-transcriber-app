// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Spinner
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A native spinner that grows with the window zoom. `controlSize` moves to the next native size,
// which doubles a small spinner at 150 percent, and a frame around a native spinner does not
// scale it. This modifier draws the native small size and scales the drawing by the zoom factor.
import SwiftUI

enum TranscriberSpinnerMetrics {
    /// The side of the native small spinner, in plain points.
    static let side: CGFloat = 16
}

private struct TranscriberSpinnerScale: ViewModifier {
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    func body(content: Content) -> some View {
        content
            .controlSize(.small)
            .scaleEffect(m.factor)
            .frame(width: m.rem(TranscriberSpinnerMetrics.side), height: m.rem(TranscriberSpinnerMetrics.side))
    }
}

extension View {
    /// Sizes an indeterminate `ProgressView` as the app's small spinner. The caller keeps the
    /// accessibility label, or hides the spinner where the text beside it already says it.
    func transcriberSpinner() -> some View {
        modifier(TranscriberSpinnerScale())
    }
}
