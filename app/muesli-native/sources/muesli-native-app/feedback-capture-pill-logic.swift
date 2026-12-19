// ───────────────────────────────────────────────────────────────
// MODULE: Feedback Capture Pill Logic
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pure presentation rules of the Vidshot feedback pill: what a failure says survived,
// which actions it offers, the ready Copy and Open order, the discard wording and the
// disconnected-microphone cue.
import Foundation

enum FeedbackCapturePillLogic {
    enum Tone: Equatable, Sendable {
        case neutral
        case warning
        case recording
    }

    struct Action: Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            case primary
            case secondary
            case quiet
        }

        enum Role: Equatable, Hashable, Sendable {
            case copy
            case open
            case openVidshot
            case discard
            case finish
            case settings
        }

        let label: String
        let role: Role
        let kind: Kind
        let isEnabled: Bool
    }

    struct Presentation: Equatable, Sendable {
        let title: String
        let detail: String?
        let actions: [Action]
        let tone: Tone
        let showsWarningGlyph: Bool
        let showsMicrophoneCue: Bool
    }

    static let savedWithoutTranscriptTitle = "Vidshot saved without transcript"
    static let missingModelDetail = "Transcription model isn't loaded."
    static let openVidshotLabel = "Open Vidshot"
    static let lostTitle = "Vidshot not saved"
    static let lostDetailPrefix = "The recording was not saved."
    static let discardLabel = "Discard"
    static let discardHelp = "Discard Vidshot and delete this recording"
    static let deadMicrophoneCue = "No microphone signal"
    static let finishLabel = "Finish"
    static let copyLabel = "Copy"
    static let openLabel = "Open"
    static let openSettingsLabel = "Open Settings"

    /// True when a failure message names a transcription model that is not loaded.
    static func isMissingModel(_ message: String) -> Bool {
        let lower = message.lowercased()
        guard lower.contains("model") else { return false }
        return lower.contains("not loaded") || lower.contains("isn't loaded") || lower.contains("isn’t loaded")
            || lower.contains("not available")
    }

    /// What survived, first: a retained recording keeps the saved-without-transcript headline and
    /// a lost one reports the loss without promising recovery.
    static func failureHeadline(stage: String, message: String, retainedMedia: Bool) -> String {
        _ = stage
        _ = message
        return retainedMedia ? savedWithoutTranscriptTitle : lostTitle
    }

    /// The short stage-specific reason. The missing-model retained branch reads the approved
    /// "Transcription model isn't loaded." diagnostic detail itself lives in the opened Vidshot.
    static func failureDetail(stage: String, message: String, retainedMedia: Bool) -> String {
        guard retainedMedia else {
            let reason = message.trimmingCharacters(in: .whitespacesAndNewlines)
            return reason.isEmpty ? "\(lostDetailPrefix) \(stage) failed." : "\(lostDetailPrefix) \(reason)"
        }
        return isMissingModel(message) ? missingModelDetail : message
    }

    /// The controls a failure offers: Open Vidshot only when the local recording is retained,
    /// otherwise no recovery action at all.
    static func failureActions(retainedMedia: Bool) -> [Action] {
        retainedMedia
            ? [Action(label: openVidshotLabel, role: .openVidshot, kind: .primary, isEnabled: true)]
            : []
    }

    /// The ready actions: Copy is the main action whenever a copy callback exists, Open the next.
    /// Copy is dim only for genuine unavailability.
    static func readyActions(copyAvailable: Bool) -> [Action] {
        [
            Action(label: copyLabel, role: .copy, kind: .primary, isEnabled: copyAvailable),
            Action(label: openLabel, role: .open, kind: .secondary, isEnabled: true),
        ]
    }

    static func presentation(for state: FeedbackCapturePillState, copyAvailable: Bool) -> Presentation {
        switch state {
        case .failed(let stage, let message, let retained):
            return Presentation(
                title: failureHeadline(stage: stage, message: message, retainedMedia: retained),
                detail: failureDetail(stage: stage, message: message, retainedMedia: retained),
                actions: failureActions(retainedMedia: retained),
                tone: .warning,
                showsWarningGlyph: true,
                showsMicrophoneCue: false
            )
        case .recording(_, let dead):
            return Presentation(
                title: state.title,
                detail: nil,
                actions: [
                    Action(label: discardLabel, role: .discard, kind: .quiet, isEnabled: true),
                    Action(label: finishLabel, role: .finish, kind: .secondary, isEnabled: true),
                ],
                tone: .recording,
                showsWarningGlyph: false,
                showsMicrophoneCue: dead
            )
        case .ready, .recovered, .copied, .readyToCopy:
            return Presentation(
                title: state.title,
                detail: nil,
                actions: readyActions(copyAvailable: copyAvailable),
                tone: .neutral,
                showsWarningGlyph: false,
                showsMicrophoneCue: false
            )
        case .blocked:
            return Presentation(
                title: state.title,
                detail: nil,
                actions: [Action(label: openSettingsLabel, role: .settings, kind: .secondary, isEnabled: true)],
                tone: .neutral,
                showsWarningGlyph: false,
                showsMicrophoneCue: false
            )
        case .preparing, .processing, .busy:
            return Presentation(title: state.title, detail: nil, actions: [], tone: .neutral,
                                showsWarningGlyph: false, showsMicrophoneCue: false)
        }
    }

    /// A quiet microphone keeps the waveform; a confirmed disconnected microphone shows a text
    /// cue beside it so the state never rests on a row of red dots alone.
    static func microphoneCue(dead: Bool) -> String? {
        dead ? deadMicrophoneCue : nil
    }

    /// Dismissing or hiding the transient panel never discards media. Only the explicit Discard
    /// control marks the capture for discard.
    static func dismissingPreservesMedia(_ state: FeedbackCapturePillState) -> Bool {
        _ = state
        return true
    }
}
