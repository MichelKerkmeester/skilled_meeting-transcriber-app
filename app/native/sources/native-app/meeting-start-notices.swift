// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Start Notices
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A start that did not become a recording: why, and the two ways to go on.
struct MeetingStartFailureNotice: View {
    let failure: MeetingStartFailure
    let controller: TranscriberController

    var body: some View {
        TranscriberNotice(
            style: .failure,
            title: MeetingStartCopy.failureTitle,
            message: failure.cause,
            detail: failure.canRetry ? failure.nextStep : MeetingStartCopy.releasing,
            actionTitle: MeetingStartCopy.retryTitle,
            actionIsEnabled: failure.canRetry,
            action: { controller.retryMeetingStart() },
            // Without access the microphone alone fails as well, so that way leads to the permission.
            secondaryActionTitle: failure.needsMicrophonePermission
                ? MeetingStartCopy.permissionsTitle : MeetingStartCopy.microphoneOnlyTitle,
            secondaryAction: {
                if failure.needsMicrophonePermission { controller.showPermissionsSettings() }
                else { controller.retryMeetingStart(microphoneOnly: true) }
            },
            dismissHelp: "Dismiss",
            onDismiss: { controller.dismissMeetingStartFailure() }
        )
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing8)
    }
}

/// The note on a running recording whose call side is late, silent or refused.
struct MeetingSystemAudioNotice: View {
    let status: MeetingCaptureStatus
    let isPaused: Bool
    let controller: TranscriberController
    /// False while the microphone warning stands above this note.
    var microphoneIsHeard = true
    /// A page too low for its notices keeps a third of its height for the panes under them.
    var isShort = false

    var body: some View {
        if let note = MeetingStartCopy.systemAudioNote(status, isPaused: isPaused, microphoneIsHeard: microphoneIsHeard) {
            TranscriberNotice(
                style: status.systemAudio.canRetry ? .warning : .progress,
                title: note.title,
                message: note.message,
                actionTitle: status.systemAudio.canRetry ? MeetingStartCopy.retryTitle : nil,
                action: { controller.retryMeetingSystemAudio() },
                secondaryActionTitle: status.needsSystemAudioPermission ? MeetingStartCopy.permissionsTitle : nil,
                secondaryAction: { controller.showPermissionsSettings() }
            )
            // The recording bar's edges, which the notice stands under.
            .transcriberPageGutter()
            .padding(.top, isShort ? TranscriberTheme.spacing4 : TranscriberTheme.spacing8)
            .padding(.bottom, isShort ? 0 : TranscriberTheme.spacing8)
        }
    }
}
