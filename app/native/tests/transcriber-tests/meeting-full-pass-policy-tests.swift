// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Full Pass Policy Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meeting full pass policy")
struct MeetingFullPassPolicyTests {
    @Test("an untouched meeting may be replaced")
    func guardAllowsUntouchedMeeting() {
        let guardState = MeetingFullPassGuard(transcript: "old transcript", formattedNotes: "old notes")
        #expect(guardState.allowsReplacing(transcript: "old transcript", formattedNotes: "old notes"))
    }

    @Test("a transcript edited during the pass is kept")
    func guardRefusesEditedTranscript() {
        let guardState = MeetingFullPassGuard(transcript: "old transcript", formattedNotes: "old notes")
        #expect(!guardState.allowsReplacing(transcript: "edited transcript", formattedNotes: "old notes"))
    }

    @Test("notes edited during the pass are kept")
    func guardRefusesEditedNotes() {
        let guardState = MeetingFullPassGuard(transcript: "old transcript", formattedNotes: "old notes")
        #expect(!guardState.allowsReplacing(transcript: "old transcript", formattedNotes: "edited notes"))
    }

    // MARK: - OPEN TRANSCRIPT EDITOR

    @MainActor
    @Test("an untouched draft takes the new transcript and Done writes nothing over it")
    func untouchedDraftFollowsPass() {
        let edit = TranscriptEdit(meetingID: 1, stored: "live text")
        #expect(!edit.needsSave)
        #expect(edit.follow("final text"))
        #expect(edit.original == "final text" && edit.typed == "final text" && !edit.needsSave)
        #expect(!edit.follow("final text"), "nothing new")
    }

    @MainActor
    @Test("a correction that is not saved yet stays the person's")
    func unsavedCorrectionStays() {
        let edit = TranscriptEdit(meetingID: 1, stored: "live text")
        edit.typed = "corrected text"
        #expect(!edit.follow("final text"))
        #expect(edit.original == "live text" && edit.typed == "corrected text" && edit.needsSave)
    }

    @MainActor
    @Test("a correction that was saved and then taken back is saved again")
    func correctionTakenBack() {
        let edit = TranscriptEdit(meetingID: 1, stored: "live text")
        edit.typed = "corrected text"
        edit.stored = "corrected text"
        #expect(!edit.needsSave && edit.original == "live text")
        edit.typed = "live text"
        #expect(edit.needsSave, "the library holds the correction, not the first text")
    }

    @Test("the policy starts only for a completed meeting with a saved recording")
    func policyStartsOnlyForCompletedMeetingWithRecording() {
        #expect(MeetingFullPassPolicy.shouldStart(
            enabled: true,
            savedRecordingPath: "/tmp/meeting.wav",
            awaitingRetentionDecision: false,
            status: .completed
        ))
        #expect(!MeetingFullPassPolicy.shouldStart(
            enabled: false,
            savedRecordingPath: "/tmp/meeting.wav",
            awaitingRetentionDecision: false,
            status: .completed
        ))
        #expect(!MeetingFullPassPolicy.shouldStart(
            enabled: true,
            savedRecordingPath: nil,
            awaitingRetentionDecision: false,
            status: .completed
        ))
        #expect(!MeetingFullPassPolicy.shouldStart(
            enabled: true,
            savedRecordingPath: "  \n ",
            awaitingRetentionDecision: false,
            status: .completed
        ))
        #expect(!MeetingFullPassPolicy.shouldStart(
            enabled: true,
            savedRecordingPath: "/tmp/meeting.wav",
            awaitingRetentionDecision: true,
            status: .completed
        ))
        #expect(!MeetingFullPassPolicy.shouldStart(
            enabled: true,
            savedRecordingPath: "/tmp/meeting.wav",
            awaitingRetentionDecision: false,
            status: .processing
        ))
    }

    @Test("the automatic pass defaults to on and decodes its stored value")
    func configDefaultsToOn() throws {
        #expect(AppConfig().autoRetranscribeAfterMeeting)
        let defaults = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(defaults.autoRetranscribeAfterMeeting)
        let disabled = try JSONDecoder().decode(
            AppConfig.self,
            from: Data("{\"auto_retranscribe_after_meeting\":false}".utf8)
        )
        #expect(!disabled.autoRetranscribeAfterMeeting)
    }

    @Test("an edit during the pass explains why the transcript was kept")
    func editedDuringPassHasAMessage() {
        #expect(MeetingRetranscriptionError.editedDuringPass.errorDescription?.isEmpty == false)
    }
}
