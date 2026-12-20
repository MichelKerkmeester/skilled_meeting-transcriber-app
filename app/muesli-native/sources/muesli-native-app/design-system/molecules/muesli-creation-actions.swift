// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Creation Actions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. CREATION ACTIONS
/// The two starting points an empty library offers to produce a transcript: a primary New
/// meeting carrying its Command-N key cap and a secondary Import audio. The empty Meetings
/// library and the empty People page share this pair so their copy, shortcut and button
/// rhythm cannot drift apart.
struct MuesliCreationActions: View {
    static let newMeetingTitle = "New meeting"
    static let importAudioTitle = "Import audio"
    static let newMeetingShortcut = MuesliShortcut("n", .command)

    var isNewMeetingDisabled = false
    var newMeetingHint = "Starts a new meeting with a quick note"
    var importAudioHint = "Imports an audio file as a meeting transcript"
    let onNewMeeting: () -> Void
    let onImportAudio: () -> Void

    var body: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Button(action: onNewMeeting) {
                HStack(spacing: MuesliTheme.spacing6) {
                    MuesliIcon(.plus, size: MuesliTheme.glyphSmall)
                    Text(Self.newMeetingTitle)
                    MuesliKeyCap(glyph: Self.newMeetingShortcut.label)
                }
                .font(MuesliTheme.caption().weight(.semibold))
                .padding(.horizontal, MuesliTheme.spacing12)
                .frame(minHeight: MuesliTheme.controlHeight)
            }
            .buttonStyle(.muesli(.primary))
            .disabled(isNewMeetingDisabled)
            .accessibilityHint(newMeetingHint)

            Button(action: onImportAudio) {
                HStack(spacing: MuesliTheme.spacing6) {
                    MuesliIcon(.trayArrowDown, size: MuesliTheme.glyphSmall)
                    Text(Self.importAudioTitle)
                }
                .font(MuesliTheme.caption().weight(.semibold))
                .padding(.horizontal, MuesliTheme.spacing12)
                .frame(minHeight: MuesliTheme.controlHeight)
            }
            .buttonStyle(.muesli(.secondary))
            .accessibilityHint(importAudioHint)
        }
    }
}
