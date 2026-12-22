// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Player Controls
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The numbers of the media transport row.
enum TranscriberPlayerMetrics {
    static let playSize: CGFloat = 30
    static let skipTarget: CGFloat = 28
}

/// The transport controls of the recording player: skip back, the filled circular play or pause
/// control and skip forward. The play control keeps its circle and accent shade instead of the
/// shared button depth lip, because it sits over a waveform.
struct TranscriberPlayerControls: View {
    var isPlaying: Bool
    var isEnabled: Bool
    var onTogglePlayback: () -> Void
    var onSkipBack: () -> Void
    var onSkipForward: () -> Void

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            skipButton(symbol: "gobackward.15", help: "Back 15 seconds", action: onSkipBack)
            Button(action: onTogglePlayback) {
                TranscriberIcon(isPlaying ? .pause : .play, size: TranscriberTheme.glyphMedium, weight: .state)
                    // The play triangle sits optically centred a point to the right.
                    .offset(x: isPlaying ? 0 : rem(1))
                    .frame(width: rem(TranscriberPlayerMetrics.playSize), height: rem(TranscriberPlayerMetrics.playSize))
            }
            .buttonStyle(TranscriberPlayerButtonStyle())
            .disabled(!isEnabled)
            .help(isPlaying ? "Pause recording" : "Play recording")
            .accessibilityLabel(isPlaying ? "Pause recording" : "Play recording")
            skipButton(symbol: "goforward.15", help: "Forward 15 seconds", action: onSkipForward)
        }
    }

    private func skipButton(symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphMedium)
                .frame(width: rem(TranscriberPlayerMetrics.skipTarget), height: rem(TranscriberPlayerMetrics.skipTarget))
        }
        .buttonStyle(.transcriber(.quiet))
        .disabled(!isEnabled)
        .help(help)
        .accessibilityLabel(help)
    }
}
