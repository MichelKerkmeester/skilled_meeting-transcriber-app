// ───────────────────────────────────────────────────────────────
// MODULE: Recording Pause Button
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Shared recording control for meetings and their screen recording. Both faces are bordered:
/// Stop is the one filled action on a recording surface, so Resume never draws filled beside it.
struct RecordingPauseButton: View {
    let isPaused: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RecordingControlLabel(
                title: isPaused ? "Resume" : "Pause",
                systemImage: isPaused ? "play.fill" : "pause.fill"
            )
        }
        .buttonStyle(.transcriber(.secondary))
    }
}

/// Recording actions must not wrap or lose their label when the header narrows.
/// Let the surrounding adaptive layout move controls instead of compressing them.
struct RecordingControlLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberStoredIcon(symbol: systemImage, size: TranscriberTheme.glyphSmall)
            Text(title)
                .font(TranscriberTheme.captionSemibold())
        }
        .fixedSize()
        .padding(.horizontal, TranscriberTheme.spacing12)
        .padding(.vertical, TranscriberTheme.spacing6)
    }
}
