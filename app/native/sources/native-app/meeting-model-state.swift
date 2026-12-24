// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model State
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. PUBLISHED STATE
/// What every surface reads about the models of the running and the upcoming meetings.
struct MeetingModelsState: Equatable {
    /// The models of the meeting that records now.
    struct Active: Equatable {
        let meetingID: Int64
        var final: MeetingFinalModel
        var live: MeetingLiveModel
    }

    /// One quiet line about a pick that could not be kept.
    struct Note: Equatable {
        let id: UUID
        let meetingID: Int64
        let text: String
    }

    var active: Active?
    var note: Note?
    /// Passes that failed and can run again, by meeting, with the id of their model.
    var retryModelIDs: [Int64: String] = [:]
    var connection: MistralConnectionState = .idle
    /// A typed key the Keychain did not take, so its field still shows it. In memory only.
    var unsavedMistralKey = ""
    /// Switches that were turned on before the one consent question was answered.
    var usesAwaitingConsent: Set<MistralUse> = []
    /// The use whose switch could not be changed because a dictation was running.
    var refusedMistralUse: MistralUse?
    /// The hosted pick waiting for the person's yes, by setting id.
    var consentSettingID: String?
}

/// The three places a Mistral model can be chosen for.
enum MistralUse: String, CaseIterable, Sendable {
    case dictation, live, final

    /// The Settings menu that makes the same choice.
    var settingID: String {
        switch self {
        case .dictation: return "dictation_provider"
        case .live: return "live_transcript"
        case .final: return "meeting_model"
        }
    }

    /// Names the switch of the Mistral section as the place a consent question stands.
    var consentID: String { "mistral_use." + rawValue }
}

/// The result of the last connection check. It never holds the key.
enum MistralConnectionState: Equatable {
    case idle
    case testing
    case connected
    case failed(String)
}

// MARK: - 3. CONTROLLER MEMORY
/// What the controller remembers between a meeting's start and the end of its final pass.
@MainActor
final class MeetingModelMemory {
    /// Picks made while the meeting records, which outrank the stored choice.
    var during = MeetingModelChoice()
    var stored: MeetingModelChoice?
    var finalSource: MeetingModelResolution.Source = .standard
    /// A connection check that has no answer by then is told as one.
    var connectionCheckLimit: Duration = .seconds(30)
    /// Set while the starting meeting uses the choice kept for the next meeting. Only a
    /// recording that really runs may use that choice up.
    var usesNextMeetingChoice = false
    /// The local model writing text while the meeting records.
    var recordingBackend: BackendOption?
    /// Passes and re-transcriptions that are sending audio now, so Privacy mode can stop them.
    var hostedRuns: Set<Int64> = []
    /// Passes waiting for the microphone or another pass to be free.
    var waitingPasses: [Int64: MeetingFinalPass] = [:]
    /// Waiting passes start no earlier than this, so a dictation that was promised the models gets them.
    var waitingPassesRestUntil = Date.distantPast
    /// The meeting whose transcript editor is open. A pass for it waits until the editor closes.
    var editedTranscriptID: Int64?
    /// The check that starts waiting passes once the models are free again.
    var waitingCheck: Task<Void, Never>?
    /// The passes that ran last, so Retry keeps their recording and earlier transcript.
    var lastPasses: [Int64: MeetingFinalPass] = [:]
    /// The provider went back to this Mac while speech was recorded, so its model loads after it.
    var localDictationWaits = false
    /// Replaced in tests, so no test can reach the real service.
    var makeClient: (String) -> MistralTranscriptionClient = {
        MistralTranscriptionClient(apiKey: $0, workDirectory: MistralWorkDirectory.app)
    }
    /// Holds audio kept for a pass after the person refused to keep it. Replaced in tests, because
    /// a launch or a quit of the app empties the shared folder.
    var passAudioFolder = MeetingFinalPassAudio.directory
    /// Off in tests, because a voice print needs the downloaded speaker model.
    var makesVoicePrints = true

    /// A page that closes late must not end the edit another page has begun.
    func transcriptEditorClosed(meetingID: Int64) {
        if editedTranscriptID == meetingID { editedTranscriptID = nil }
    }

    /// Labels come from the service. The local speaker model only turns a clip into a voice
    /// print, so it loads when the first clip needs it.
    func voicePrintMaker(coordinator: TranscriptionCoordinator) -> MistralRecordedTranscriber.Embed? {
        guard makesVoicePrints else { return nil }
        return { clip in
            await coordinator.preloadDiarizer(trigger: .retranscription)
            return try await coordinator.embedSpeakerAudio(at: clip)
        }
    }
}

// MARK: - 4. FINAL PASS
/// The work a finished recording still needs from its final model.
struct MeetingFinalPass: Equatable {
    let model: MeetingFinalModel
    /// True when the text written while recording does not come from the final model.
    let isRequired: Bool
    /// The recording lost a part, on a full disk for example, while the text went on. A pass over it
    /// would replace the whole transcript with the part that was saved.
    var recordingIsIncomplete = false
    /// The transcript of earlier sessions, which the recording of a resumed meeting lacks.
    var priorTranscript: String?
    /// The pauses of those sessions. The lines of a resumed session count from 00:00:00 and have none.
    var priorPauses = MeetingPauses()
    /// The recording kept only for this pass, when recordings are not saved.
    var temporaryRecording: URL?
    /// False when this session saved no audio. The recording the meeting still names then belongs to
    /// an earlier session, and a pass over it would write that session twice and lose this one.
    var hasSavedRecording = true
    /// The text the meeting ended with. It is taken once, so an edit made while the pass waits,
    /// runs or can be retried always shows as an edit.
    var editGuard: MeetingFullPassGuard?
    /// The saved recording this pass was made for, taken once at its start. The row can name the
    /// recording of an earlier session by the time a waiting or failed pass runs.
    var savedRecordingPath: String?
}

/// Recordings kept just long enough for their final pass. The folder is emptied at launch and
/// at quit, so nothing outlives the app that a person chose not to save.
enum MeetingFinalPassAudio {
    static var directory: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-final-pass", isDirectory: true)
    }

    private static func newFile(for recording: URL, in directory: URL) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        return directory.appendingPathComponent(UUID().uuidString).appendingPathExtension(recording.pathExtension)
    }

    static func keep(_ recording: URL, in directory: URL = directory) -> URL? {
        do {
            let target = try newFile(for: recording, in: directory)
            try FileManager.default.moveItem(at: recording, to: target)
            return target
        } catch {
            fputs("[final-pass] could not keep the recording: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            try? FileManager.default.removeItem(at: recording)
            return nil
        }
    }

    /// Leaves the recording where it is, so the caller still decides when it goes.
    static func copy(_ recording: URL, in directory: URL) -> URL? {
        do {
            let target = try newFile(for: recording, in: directory)
            try FileManager.default.copyItem(at: recording, to: target)
            return target
        } catch {
            fputs("[final-pass] could not copy the recording: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            return nil
        }
    }

    static func removeAll(in directory: URL = directory) { try? FileManager.default.removeItem(at: directory) }
}
