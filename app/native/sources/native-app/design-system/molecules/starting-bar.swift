// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Starting Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The state row of a meeting that is asked for and records nothing yet. It stands where the
// recording bar comes, says what the start waits for and offers Cancel. It has no coral, no timer
// and no waveform, because each of those tells that sound is being recorded.
import SwiftUI

struct TranscriberStartingBar: View {
    let message: String
    /// A short page's lower row, the same as the recording bar's, so nothing jumps when recording starts.
    var isShort = false
    var onCancel: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: rem(MeetingPageMetrics.recordingBarGap)) {
            ProgressView()
                .transcriberSpinner()
                .accessibilityHidden(true)
            Text(MeetingStartCopy.startingTitle)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.recordingLabelSize, weight: .semibold))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .fixedSize()
            Text(message)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.recordingModeSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onCancel) {
                TranscriberButtonLabel("Cancel", size: MeetingPageMetrics.recordingControlSize)
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
            .buttonStyle(.transcriber(.secondary, size: MeetingPageMetrics.recordingControlSize, extendsHitArea: true))
            .help("Cancel this start")
            .fixedSize()
        }
        .transcriberPageGutter()
        .frame(height: rem(isShort ? MeetingPageMetrics.recordingBarShortHeight
                                    : MeetingPageMetrics.recordingBarHeight))
        .background(TranscriberTheme.backgroundBase)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }
}
