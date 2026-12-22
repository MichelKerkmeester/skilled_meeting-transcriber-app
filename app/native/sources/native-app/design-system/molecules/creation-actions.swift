// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Creation Actions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. CREATION ACTIONS
/// The two starting points an empty library offers to produce a transcript: a primary New
/// meeting carrying its Command-N key cap and a secondary Import audio. The empty Meetings
/// library and the empty People page share this pair so their copy, shortcut and button
/// rhythm cannot drift apart.
struct TranscriberCreationActions: View {
    static let newMeetingTitle = "New meeting"
    static let importAudioTitle = "Import audio"
    static let newMeetingShortcut = TranscriberShortcut("n", .command)

    var isNewMeetingDisabled = false
    var newMeetingHint = "Starts a new meeting with a quick note"
    var importAudioHint = "Imports an audio file as a meeting transcript"
    let onNewMeeting: () -> Void
    let onImportAudio: () -> Void

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Button(action: onNewMeeting) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
                    Text(Self.newMeetingTitle)
                    TranscriberKeyCap(glyph: Self.newMeetingShortcut.label)
                }
                .font(TranscriberTheme.caption().weight(.semibold))
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(minHeight: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.primary))
            .disabled(isNewMeetingDisabled)
            .accessibilityHint(newMeetingHint)

            Button(action: onImportAudio) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.trayArrowDown, size: TranscriberTheme.glyphSmall)
                    Text(Self.importAudioTitle)
                }
                .font(TranscriberTheme.caption().weight(.semibold))
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(minHeight: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.secondary))
            .accessibilityHint(importAudioHint)
        }
    }
}
