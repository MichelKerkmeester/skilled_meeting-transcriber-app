// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Player Controls
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The numbers of the media transport row.
enum TranscriberPlayerMetrics {
    static let playSize: CGFloat = 30
    static let skipTarget: CGFloat = 28
    static let skipGlyph: CGFloat = 20
    static let skipLabelSize: CGFloat = 8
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
            skipButton(icon: .arrowCounterClockwise, help: "Back 15 seconds", action: onSkipBack)
            Button(action: onTogglePlayback) {
                TranscriberIcon(isPlaying ? .pause : .play, size: TranscriberTheme.glyphMedium, weight: .state)
                    // The play triangle sits optically centred a point to the right.
                    .offset(x: isPlaying ? 0 : rem(1))
                    .frame(width: rem(TranscriberPlayerMetrics.playSize), height: rem(TranscriberPlayerMetrics.playSize))
            }
            .buttonStyle(TranscriberPlayerButtonStyle())
            .disabled(!isEnabled)
            .help(isPlaying ? "Pause recording (Space)" : "Play recording (Space)")
            .accessibilityLabel(isPlaying ? "Pause recording" : "Play recording")
            skipButton(icon: .arrowClockwise, help: "Forward 15 seconds", action: onSkipForward)
        }
    }

    /// The arrow alone reads as undo, so it carries the seconds it skips.
    private func skipButton(icon: TranscriberPhosphorName, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberIcon(icon, size: rem(TranscriberPlayerMetrics.skipGlyph))
                .overlay {
                    Text("15")
                        .font(TranscriberTheme.font(size: TranscriberPlayerMetrics.skipLabelSize, weight: .bold))
                        .monospacedDigit()
                        .accessibilityHidden(true)
                }
                .frame(width: rem(TranscriberPlayerMetrics.skipTarget), height: rem(TranscriberPlayerMetrics.skipTarget))
        }
        // A disabled skip stays the bare glyph, never a plate the working twins do not have.
        .buttonStyle(.transcriber(.quiet, disabledPlate: false))
        .disabled(!isEnabled)
        .help(help)
        .accessibilityLabel(help)
    }
}
