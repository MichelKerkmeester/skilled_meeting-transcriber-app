// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Recording Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The recording state row of a live meeting: coral dot, Recording or Paused, the tabular timer,
// the capture mode and the Pause and Stop controls. Stop keeps the coral fill because it ends
// the live state, and a paused meeting turns the dot and word amber so the state reads in words.
import SwiftUI

// MARK: - 1. RECORDING BAR RULES

enum MuesliRecordingBarLogic {
    static let recordingLabel = "Recording"
    static let pausedLabel = "Paused"
    static let pauseTitle = "Pause"
    static let resumeTitle = "Resume"
    static let stopTitle = "Stop"
    static let waveformPattern: [CGFloat] = [5, 9, 15, 22, 12, 18, 8, 14, 20, 11, 6, 13, 19, 9, 16, 24, 10, 7, 17, 12, 6, 11, 15, 9]

    static func stateLabel(isPaused: Bool) -> String {
        isPaused ? pausedLabel : recordingLabel
    }

    static func pauseButtonTitle(isPaused: Bool) -> String {
        isPaused ? resumeTitle : pauseTitle
    }

    static func stateInk(isPaused: Bool) -> Color {
        isPaused ? MuesliTheme.transcribing : MuesliTheme.recording
    }
}

// MARK: - 2. RECORDING BAR

struct MuesliRecordingBar: View {
    let elapsed: String
    var isPaused = false
    var captureMode: String = ""
    var isEnabled = true
    var onTogglePause: () -> Void
    var onStop: () -> Void

    private var stateInk: Color { MuesliRecordingBarLogic.stateInk(isPaused: isPaused) }

    var body: some View {
        HStack(alignment: .center, spacing: rem(MeetingPageMetrics.recordingBarGap)) {
            Circle()
                .fill(stateInk)
                .frame(width: rem(MeetingPageMetrics.recordingDotSize),
                       height: rem(MeetingPageMetrics.recordingDotSize))
                .accessibilityHidden(true)
            Text(MuesliRecordingBarLogic.stateLabel(isPaused: isPaused))
                .font(MuesliTheme.font(size: MeetingPageMetrics.recordingLabelSize, weight: .semibold))
                .foregroundStyle(stateInk)
                .lineLimit(1)
            if !elapsed.isEmpty {
                Text(elapsed)
                    .font(MuesliTheme.font(size: MeetingPageMetrics.recordingTimerSize, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
            }
            divider
            if !captureMode.isEmpty {
                MuesliIcon(.microphone, size: MuesliTheme.glyphMedium)
                    .foregroundStyle(MuesliTheme.textSecondary)
                Text(captureMode)
                    .font(MuesliTheme.font(size: MeetingPageMetrics.recordingModeSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
            }
            waveform
            Button(action: onTogglePause) {
                Text(MuesliRecordingBarLogic.pauseButtonTitle(isPaused: isPaused))
                    .font(MuesliTheme.font(size: MeetingPageMetrics.recordingModeSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .padding(.horizontal, rem(MeetingPageMetrics.pauseButtonPaddingX))
                    .frame(minHeight: rem(MeetingPageMetrics.recordingButtonHeight))
            }
            .buttonStyle(.muesli(.secondary, size: .regular))
            .disabled(!isEnabled)
            .help(isPaused ? "Resume recording" : "Pause recording")

            Button(action: onStop) {
                HStack(spacing: MuesliTheme.spacing4) {
                    MuesliIcon(.stop, size: MuesliTheme.glyphSmall, weight: .state)
                    Text(MuesliRecordingBarLogic.stopTitle)
                        .font(MuesliTheme.font(size: MeetingPageMetrics.recordingModeSize, weight: .semibold))
                }
                .foregroundStyle(MuesliTheme.onRecordingFill)
                .padding(.horizontal, rem(MeetingPageMetrics.stopButtonPaddingX))
                .frame(minHeight: rem(MeetingPageMetrics.recordingButtonHeight))
            }
            .buttonStyle(.muesli(.recording, size: .regular))
            .disabled(!isEnabled)
            .help("Stop recording")
        }
        .padding(.horizontal, rem(MeetingPageMetrics.recordingBarHorizontalPadding))
        .frame(height: rem(MeetingPageMetrics.recordingBarHeight))
        .background(MuesliTheme.backgroundBase)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    private var divider: some View {
        Rectangle()
            .fill(MuesliTheme.surfaceBorder)
            .frame(width: 1, height: rem(MeetingPageMetrics.recordingDividerHeight))
            .accessibilityHidden(true)
    }

    private var waveform: some View {
        Canvas { context, size in
            let barWidth = rem(MeetingPageMetrics.recordingWaveformBarWidth)
            let gap = rem(MeetingPageMetrics.recordingWaveformBarGap)
            let step = barWidth + gap
            let pattern = MuesliRecordingBarLogic.waveformPattern
            let count = max(Int((size.width + gap) / step), 1)
            for index in 0..<count {
                let height = min(rem(pattern[index % pattern.count]), size.height)
                let rect = CGRect(x: CGFloat(index) * step, y: (size.height - height) / 2,
                                  width: barWidth, height: height)
                context.fill(Path(roundedRect: rect, cornerRadius: barWidth / 2),
                             with: .color(MuesliTheme.recording))
            }
        }
        .frame(height: rem(MeetingPageMetrics.recordingWaveformHeight))
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}
