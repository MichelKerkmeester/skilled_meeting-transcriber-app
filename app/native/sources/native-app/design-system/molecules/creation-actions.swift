// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Creation Actions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. CREATION ACTIONS
/// The two starting points an empty library offers to produce a transcript: Start meeting with
/// its Command-N key cap and Import audio. Both are secondary, because the sidebar keeps the
/// primary Start meeting button in view on every page and one action never gets two primaries.
/// The empty Meetings library draws this pair, and every other surface, the People bar included,
/// takes the title from here, so one action keeps one name.
struct TranscriberCreationActions: View {
    static let newMeetingTitle = "Start meeting"
    static let importAudioTitle = "Import audio"
    static let newMeetingShortcut = TranscriberShortcut("n", .command)

    var isNewMeetingDisabled = false
    var newMeetingHint = "Starts recording a new meeting"
    var importAudioHint = "Imports an audio file as a meeting transcript"
    let onNewMeeting: () -> Void
    let onImportAudio: () -> Void

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Button(action: onNewMeeting) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.microphone, size: TranscriberTheme.glyphSmall)
                    Text(Self.newMeetingTitle)
                    TranscriberKeyCap(glyph: Self.newMeetingShortcut.label)
                }
                .font(TranscriberTheme.captionMedium())
                .padding(.horizontal, TranscriberTheme.spacing10)
                .frame(minHeight: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.secondary))
            .disabled(isNewMeetingDisabled)
            .accessibilityHint(newMeetingHint)

            Button(action: onImportAudio) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.trayArrowDown, size: TranscriberTheme.glyphSmall)
                    Text(Self.importAudioTitle)
                }
                .font(TranscriberTheme.captionMedium())
                .padding(.horizontal, TranscriberTheme.spacing10)
                .frame(minHeight: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.secondary))
            .accessibilityHint(importAudioHint)
        }
    }
}
