// ───────────────────────────────────────────────────────────────
// MODULE: Feedback Capture Pill View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `MuesliTheme.fixed`.
import SwiftUI

struct FeedbackCapturePillView: View {
    let state: FeedbackCapturePillState
    var power: () -> Float = { -160 }
    var finish: () -> Void = {}
    var discard: () -> Void = {}
    var open: () -> Void = {}
    var repairPermission: () -> Void = {}
    var copy: (() -> Void)?
    var reduceMotionOverride: Bool?
    /// True under the notch, where the pill stays black so it merges with the cutout.
    var notch = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: FeedbackCapturePillMetrics.contentSpacing) {
            if case .recording = state {
                Button(action: discard) {
                    MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                        .frame(width: 22, height: 22).contentShape(Rectangle())
                }
                .accessibilityLabel("Cancel Vidshot")
                .help("Cancel Vidshot")
            }
            VidshotIcon().frame(width: 14, height: 14)
            switch state {
            case .preparing, .processing:
                ProgressView().controlSize(.small)
            case .recording(_, let dead):
                Circle().fill(MuesliTheme.recording).frame(width: 7, height: 7)
                if dead {
                    Rectangle().fill(MuesliTheme.recording).frame(width: 32, height: 2).accessibilityLabel("No microphone samples")
                } else {
                    NotchWaveform(power: power, scrolling: false, reduceMotion: reduceMotionOverride ?? reduceMotion,
                                  accent: RecordingIndicatorPalette.accent)
                        .frame(width: 36, height: 18).accessibilityLabel("Microphone level")
                }
            default: EmptyView()
            }
            Text(state.title).fixedSize(horizontal: false, vertical: true)
            switch state {
            case .recording:
                Button("Finish", action: finish)
            default:
                switch state {
                case .blocked: Button("Open Settings", action: repairPermission)
                case .readyToCopy, .ready, .recovered, .copied:
                    Button("Copy") { copy?() }.disabled(copy == nil)
                    Button("Open", action: open)
                case .failed(_, _, let retained) where retained: Button("Open", action: open)
                default: EmptyView()
                }
            }
        }
        .font(MuesliTheme.fixed.font(size: 12, weight: .medium)).buttonStyle(.plain)
        .padding(.horizontal, FeedbackCapturePillMetrics.contentHorizontalInset).padding(.vertical, FeedbackCapturePillMetrics.contentVerticalInset)
        .foregroundStyle(.white)
        .background(Self.surface(notch: notch), in: Capsule())
    }

    /// Black under the notch; floating, the raised surface of the other floating cards.
    static func surface(notch: Bool) -> Color {
        notch ? .black : MuesliTheme.backgroundRaised
    }
}

// MARK: - FEEDBACK CAPTURE PILL METRICS
/// Actual-size spacing for the Vidshot capture pill, which stays at actual size under the window
/// zoom.
private enum FeedbackCapturePillMetrics {
    static let contentSpacing: CGFloat = 8
    static let contentHorizontalInset: CGFloat = 14
    static let contentVerticalInset: CGFloat = 10
}
