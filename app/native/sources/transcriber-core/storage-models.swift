// ───────────────────────────────────────────────────────────────
// MODULE: Storage Models
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. MEETING NOTES STATE
public enum MeetingNotesState: String, Codable, Sendable {
    case missing
    case rawTranscriptFallback = "raw_transcript_fallback"
    case structuredNotes = "structured_notes"
}

// MARK: - 3. MEETING STATUS
public enum MeetingStatus: String, Codable, Sendable {
    case recording
    case processing
    case completed
    case noteOnly = "note_only"
    case failed
}

// MARK: - 4. MEETING TEMPLATE KIND
public enum MeetingTemplateKind: String, Codable, Sendable {
    case auto
    case builtin
    case custom
}

// MARK: - 5. MEETING RECORDING SAVE POLICY
public enum MeetingRecordingSavePolicy: String, Codable, CaseIterable, Sendable {
    case never
    case prompt
    case always
}

// MARK: - 6. MEETING SOURCE
public enum MeetingSource: String, Codable, Sendable {
    case meeting
    case iOS = "ios"
    case audioImport = "audio_import"
    case granolaImport = "granola_import"
}

// MARK: - 7. RECORD ORIGIN FILTER
public enum RecordOriginFilter: String, Codable, CaseIterable, Hashable, Sendable {
    case all
    case thisMac
    case fromIPhone
}

// MARK: - 8. SYNC TEXT RECORD KIND
public enum SyncTextRecordKind: String, Codable, Sendable {
    case dictation
    case meeting
}

// MARK: - 9. SYNC TEXT RECORD
public struct SyncTextRecord: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let kind: SyncTextRecordKind
    public var title: String?
    public var text: String
    public var speakerTranscript: String?
    public var summaryText: String?
    public var manualNotes: String?
    public var source: String?
    /// Platform origin for UI badges lives in `source`; this preserves the
    /// local capture subtype such as dictation, cua, meeting, or audio_import.
    public var localSource: String?
    public var meetingStatus: MeetingStatus?
    public var engineIdentifier: String?
    public var createdAt: Date
    public var updatedAt: Date
    public var startedAt: Date?
    public var endedAt: Date?
    public var durationSeconds: Double
    public var wordCount: Int
    public var isDeleted: Bool
    public var cloudChangeTag: String?
    /// Opaque CKRecord identity and version metadata. TranscriberCore stores the bytes
    /// without importing CloudKit; platform sync clients encode and decode them.
    public var cloudSystemFields: Data?
    public var followUpToRecordName: String?
    /// The pauses of a meeting in their stored form. They place its lines in the recording.
    public var meetingPauses: String?

    public init(
        id: String,
        kind: SyncTextRecordKind,
        title: String? = nil,
        text: String,
        speakerTranscript: String? = nil,
        summaryText: String? = nil,
        manualNotes: String? = nil,
        source: String? = nil,
        localSource: String? = nil,
        meetingStatus: MeetingStatus? = nil,
        engineIdentifier: String? = nil,
        createdAt: Date,
        updatedAt: Date,
        startedAt: Date? = nil,
        endedAt: Date? = nil,
        durationSeconds: Double,
        wordCount: Int,
        isDeleted: Bool = false,
        cloudChangeTag: String? = nil,
        cloudSystemFields: Data? = nil,
        followUpToRecordName: String? = nil,
        meetingPauses: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.text = text
        self.speakerTranscript = speakerTranscript
        self.summaryText = summaryText
        self.manualNotes = manualNotes
        self.source = source
        self.localSource = localSource
        self.meetingStatus = meetingStatus
        self.engineIdentifier = engineIdentifier
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.durationSeconds = durationSeconds
        self.wordCount = wordCount
        self.isDeleted = isDeleted
        self.cloudChangeTag = cloudChangeTag
        self.cloudSystemFields = cloudSystemFields
        self.followUpToRecordName = followUpToRecordName
        self.meetingPauses = meetingPauses
    }
}

// MARK: - 10. LIVE TRANSCRIPT CHECKPOINT ENTRY
public struct LiveTranscriptCheckpointEntry: Sendable, Equatable {
    public let timestampLabel: String
    public let speaker: String
    public let startSeconds: Double
    public let endSeconds: Double
    public let text: String

    public init(
        timestampLabel: String,
        speaker: String,
        startSeconds: Double,
        endSeconds: Double,
        text: String
    ) {
        self.timestampLabel = timestampLabel
        self.speaker = speaker
        self.startSeconds = startSeconds
        self.endSeconds = endSeconds
        self.text = text
    }
}

// MARK: - 11. DICTATION TARGET APPLICATION
public struct DictationTargetApplication: Identifiable, Hashable, Sendable {
    public let name: String
    public let bundleID: String?

    public init(name: String, bundleID: String?) {
        self.name = name
        self.bundleID = bundleID
    }

    public var id: String {
        if let bundleID, !bundleID.isEmpty {
            return "bundle:\(bundleID)"
        }
        return "name:\(name.lowercased())"
    }
}

// MARK: - 12. DICTATION RECORD
public struct DictationRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: Int64
    public let timestamp: String
    public let durationSeconds: Double
    public let rawText: String
    public let appContext: String
    public let wordCount: Int
    public let source: String
    public let targetAppName: String?
    public let targetAppBundleID: String?
    public let computerUseTrace: ComputerUseTraceRecord?

    public init(
        id: Int64,
        timestamp: String,
        durationSeconds: Double,
        rawText: String,
        appContext: String,
        wordCount: Int,
        source: String = "dictation",
        targetAppName: String? = nil,
        targetAppBundleID: String? = nil,
        computerUseTrace: ComputerUseTraceRecord? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.durationSeconds = durationSeconds
        self.rawText = rawText
        self.appContext = appContext
        self.wordCount = wordCount
        self.source = source
        self.targetAppName = targetAppName
        self.targetAppBundleID = targetAppBundleID
        self.computerUseTrace = computerUseTrace
    }
}

// MARK: - 13. COTYPIST SUGGESTION EVENT
/// One Cotypist typeahead suggestion shown to the user and what happened to it.
public struct CotypistSuggestionEvent: Sendable, Equatable {
    public enum Outcome: String, Sendable {
        /// Tab took all of it (possibly after some words were taken one at a time).
        case accepted
        /// Some words were taken one at a time, then the rest was typed over.
        case partial
        /// Typed over without taking any of it.
        case ignored
        /// Gone without typing over it: a click, a focus change, switching apps.
        case dismissed
    }

    public let date: Date
    public let appBundleID: String
    public let appName: String
    /// `boundary` (after a space or punctuation) or `mid-word` (completing a half-typed word).
    public let trigger: String
    public let suggestionText: String
    public let acceptedText: String
    /// The sentence the user was writing when the suggestion appeared, up to the caret.
    public let contextBefore: String
    public let outcome: Outcome
    public let firstWordLogProb: Double?
    public let firstMs: Int?
    public let fullMs: Int?
    /// Where the context came from (field, accessibility, agent-prompt, keystrokes, +ocr).
    public let contextSource: String
    public let model: String

    public init(date: Date, appBundleID: String, appName: String, trigger: String, suggestionText: String,
                acceptedText: String, contextBefore: String = "", outcome: Outcome, firstWordLogProb: Double?, firstMs: Int?, fullMs: Int?,
                contextSource: String, model: String) {
        self.date = date
        self.appBundleID = appBundleID
        self.appName = appName
        self.trigger = trigger
        self.suggestionText = suggestionText
        self.acceptedText = acceptedText
        self.contextBefore = contextBefore
        self.outcome = outcome
        self.firstWordLogProb = firstWordLogProb
        self.firstMs = firstMs
        self.fullMs = fullMs
        self.contextSource = contextSource
        self.model = model
    }
}

// MARK: - 14. COTYPIST ACCEPTANCE
/// Accepted suggestion text and the sentence it completed.
public struct CotypistAcceptance: Sendable, Equatable {
    public let contextBefore: String
    public let text: String

    public init(contextBefore: String, text: String) {
        self.contextBefore = contextBefore
        self.text = text
    }
}

// MARK: - 15. COTYPIST SESSION RECORD
/// A run of Cotypist use in one app: what was accepted there, for the timeline. A session stays
/// open while suggestions keep coming in that app; a quiet spell starts a new one.
public struct CotypistSessionRecord: Identifiable, Sendable, Equatable {
    public let id: Int64
    public let timestamp: String
    public let lastActivityAt: String
    public let targetAppName: String
    public let targetAppBundleID: String
    /// Accepted suggestions in order, each with the sentence it completed.
    public let acceptances: [CotypistAcceptance]
    public let wordsAccepted: Int
    public let suggestionsShown: Int
    public let suggestionsAccepted: Int

    public init(id: Int64, timestamp: String, lastActivityAt: String, targetAppName: String, targetAppBundleID: String,
                acceptances: [CotypistAcceptance], wordsAccepted: Int, suggestionsShown: Int, suggestionsAccepted: Int) {
        self.id = id
        self.timestamp = timestamp
        self.lastActivityAt = lastActivityAt
        self.targetAppName = targetAppName
        self.targetAppBundleID = targetAppBundleID
        self.acceptances = acceptances
        self.wordsAccepted = wordsAccepted
        self.suggestionsShown = suggestionsShown
        self.suggestionsAccepted = suggestionsAccepted
    }
}

// MARK: - 16. QUILL HISTORY TURN
public struct QuillHistoryTurn: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var question: String?
    public let answer: String
    public let timestamp: String
    public let backend: String
    public let model: String

    public init(id: UUID, question: String?, answer: String, timestamp: String, backend: String, model: String) {
        self.id = id; self.question = question; self.answer = answer
        self.timestamp = timestamp; self.backend = backend; self.model = model
    }
}

// MARK: - 17. QUILL CONVERSATION RECORD
public struct QuillConversationRecord: Identifiable, Equatable, Sendable {
    public let id: Int64
    public let sessionID: UUID
    public let timestamp: String
    public let turns: [QuillHistoryTurn]
    /// Total stored turns; Timeline previews contain only the endpoints.
    public let turnCount: Int
}

// MARK: - 18. TIMELINE ENTRY
public enum TimelineEntry: Identifiable, Equatable, Sendable {
    case dictation(DictationRecord)
    case meeting(MeetingRecord)
    case cotypist(CotypistSessionRecord)
    case quill(QuillConversationRecord)

    public var id: String {
        switch self {
        case .dictation(let record):
            return "dictation:\(record.id)"
        case .meeting(let record):
            return "meeting:\(record.id)"
        case .cotypist(let record):
            return "cotypist:\(record.id)"
        case .quill(let record):
            return "quill:\(record.id)"
        }
    }

    public var timestamp: String {
        switch self {
        case .dictation(let record):
            return record.timestamp
        case .meeting(let record):
            return record.startTime
        case .cotypist(let record):
            return record.timestamp
        case .quill(let record):
            return record.timestamp
        }
    }
}

/// One page of an activity search: the entries in list order and, for a search with text, how
/// many times the text occurs in each entry, keyed by the entry's id.
public struct TimelineSearchPage: Sendable {
    public let entries: [TimelineEntry]
    public let matchCounts: [String: Int]

    public init(entries: [TimelineEntry], matchCounts: [String: Int]) {
        self.entries = entries
        self.matchCounts = matchCounts
    }
}

// MARK: - 19. COMPUTER USE TRACE RECORD
public struct ComputerUseTraceRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: Int64
    public let dictationID: Int64
    public let finalStatus: String
    public let finalMessage: String
    public let events: [ComputerUseTraceEvent]
    public let createdAt: String

    public init(
        id: Int64,
        dictationID: Int64,
        finalStatus: String,
        finalMessage: String,
        events: [ComputerUseTraceEvent],
        createdAt: String
    ) {
        self.id = id
        self.dictationID = dictationID
        self.finalStatus = finalStatus
        self.finalMessage = finalMessage
        self.events = events
        self.createdAt = createdAt
    }
}

// MARK: - 20. COMPUTER USE TRACE EVENT
public struct ComputerUseTraceEvent: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let kind: String
    public let title: String
    public let body: String
    /// Short display copy for compact progress surfaces; body retains the complete response.
    public let compactSummary: String?
    public let status: String?
    public let step: Int?
    public let timestamp: String

    public init(
        id: UUID = UUID(),
        kind: String,
        title: String,
        body: String,
        compactSummary: String? = nil,
        status: String? = nil,
        step: Int? = nil,
        timestamp: String = ISO8601DateFormatter().string(from: Date())
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.body = body
        self.compactSummary = compactSummary
        self.status = status
        self.step = step
        self.timestamp = timestamp
    }
}

// MARK: - 21. CALENDAR OCCURRENCE REFERENCE
public struct CalendarOccurrenceReference: Codable, Equatable, Sendable {
    public enum Provider: String, Codable, Sendable {
        case eventKit
        case googleCalendar
        case microsoftCalendar
    }

    public let provider: Provider
    public let calendarID: String?
    public let eventID: String
    public let seriesID: String?
    public let originalStartTime: Date

    public init(
        provider: Provider,
        calendarID: String?,
        eventID: String,
        seriesID: String? = nil,
        originalStartTime: Date
    ) {
        self.provider = provider
        self.calendarID = calendarID
        self.eventID = eventID
        self.seriesID = seriesID
        self.originalStartTime = originalStartTime
    }

    /// Stable identity for one provider occurrence. Recurring instances use
    /// the series plus their immutable original start; one-off events use the
    /// provider event id so rescheduling does not create a new occurrence.
    public var identityKey: String {
        let calendarComponent = Self.component(calendarID ?? "")
        if let seriesID {
            let originalStartMilliseconds = Int64((originalStartTime.timeIntervalSince1970 * 1_000).rounded())
            return "v1|recurring|\(provider.rawValue)|\(calendarComponent)|\(Self.component(seriesID))|\(originalStartMilliseconds)"
        }
        return "v1|single|\(provider.rawValue)|\(calendarComponent)|\(Self.component(eventID))"
    }

    /// Reads the identity key of a recurring occurrence back, and nothing else. The key leaves out the
    /// provider's event ID, so the series ID stands in for it.
    public init?(recurringIdentityKey key: String) {
        let parts = key.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 6, parts[0] == "v1", parts[1] == "recurring", let provider = Provider(rawValue: parts[2]),
              let calendarID = Self.value(ofComponent: parts[3]), let seriesID = Self.value(ofComponent: parts[4]),
              let milliseconds = Int64(parts[5]) else { return nil }
        self.init(provider: provider, calendarID: calendarID.isEmpty ? nil : calendarID, eventID: seriesID, seriesID: seriesID,
                  originalStartTime: Date(timeIntervalSince1970: Double(milliseconds) / 1_000))
    }

    private static func component(_ value: String) -> String {
        Data(value.utf8).base64EncodedString()
    }

    private static func value(ofComponent component: String) -> String? {
        Data(base64Encoded: component).flatMap { String(data: $0, encoding: .utf8) }
    }
}

// MARK: - 22. MEETING RECORD
/// The compiler writes the comparison, so a new field can never be left out of it. The app state
/// skips a write of an equal value, and a forgotten field would leave an old page on screen.
public struct MeetingRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: Int64
    public let title: String
    public let startTime: String
    public let durationSeconds: Double
    public let rawTranscript: String
    public let formattedNotes: String
    public let wordCount: Int
    public let folderID: Int64?
    public let calendarEventID: String?
    public let calendarOccurrence: CalendarOccurrenceReference?
    public let micAudioPath: String?
    public let systemAudioPath: String?
    public let savedRecordingPath: String?
    public let status: MeetingStatus
    public private(set) var manualNotes: String
    public let selectedTemplateID: String?
    public let selectedTemplateName: String?
    public let selectedTemplateKind: MeetingTemplateKind?
    public let selectedTemplatePrompt: String?
    public let selectedTemplateSkeleton: String?
    public let source: MeetingSource
    /// Self-referencing link: the meeting this one is a follow-up to. A meeting
    /// can have multiple follow-ups; root meetings have nil.
    public let followUpToID: Int64?
    /// Stable sync identity for the predecessor. Local row ids differ across
    /// devices, so sync uses the predecessor's cloud record name.
    public let followUpToRecordName: String?
    /// Aggregated on-screen context (app text + OCR) captured during the
    /// meeting; nil when screen context was disabled or nothing was captured.
    public let visualContext: String?
    /// The mode the recording started in; nil on meetings recorded before the
    /// setting existed, which were all call recordings.
    public let captureMode: MeetingCaptureMode?
    /// Every stretch of the recording in a single mode, in meeting-clock order.
    /// Empty when the meeting never switched.
    public let captureModeSegments: [MeetingCaptureModeSegment]
    /// The model that made the transcript, as `backend:model`, with several joined by commas.
    /// Nil on meetings from before this was recorded and on imported transcripts.
    public let transcriptionModel: String?
    /// The pauses the transcript lines count. Empty when the meeting had none, when it was recorded
    /// before they were stored, and for the session of a resumed meeting that a pass wrote.
    public let pauses: MeetingPauses

    public init(
        id: Int64,
        title: String,
        startTime: String,
        durationSeconds: Double,
        rawTranscript: String,
        formattedNotes: String,
        wordCount: Int,
        folderID: Int64?,
        calendarEventID: String? = nil,
        calendarOccurrence: CalendarOccurrenceReference? = nil,
        micAudioPath: String? = nil,
        systemAudioPath: String? = nil,
        savedRecordingPath: String? = nil,
        status: MeetingStatus = .completed,
        manualNotes: String = "",
        selectedTemplateID: String? = nil,
        selectedTemplateName: String? = nil,
        selectedTemplateKind: MeetingTemplateKind? = nil,
        selectedTemplatePrompt: String? = nil,
        selectedTemplateSkeleton: String? = nil,
        source: MeetingSource = .meeting,
        followUpToID: Int64? = nil,
        followUpToRecordName: String? = nil,
        visualContext: String? = nil,
        captureMode: MeetingCaptureMode? = nil,
        captureModeSegments: [MeetingCaptureModeSegment] = [],
        transcriptionModel: String? = nil,
        pauses: MeetingPauses = MeetingPauses()
    ) {
        self.id = id
        self.title = title
        self.startTime = startTime
        self.durationSeconds = durationSeconds
        self.rawTranscript = rawTranscript
        self.formattedNotes = formattedNotes
        self.wordCount = wordCount
        self.folderID = folderID
        self.calendarEventID = calendarEventID
        self.calendarOccurrence = calendarOccurrence
        self.micAudioPath = micAudioPath
        self.systemAudioPath = systemAudioPath
        self.savedRecordingPath = savedRecordingPath
        self.status = status
        self.manualNotes = manualNotes
        self.selectedTemplateID = selectedTemplateID
        self.selectedTemplateName = selectedTemplateName
        self.selectedTemplateKind = selectedTemplateKind
        self.selectedTemplatePrompt = selectedTemplatePrompt
        self.selectedTemplateSkeleton = selectedTemplateSkeleton
        self.source = source
        self.followUpToID = followUpToID
        self.followUpToRecordName = followUpToRecordName
        self.visualContext = visualContext
        self.captureMode = captureMode
        self.captureModeSegments = captureModeSegments
        self.transcriptionModel = transcriptionModel
        self.pauses = pauses
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case startTime
        case durationSeconds
        case rawTranscript
        case formattedNotes
        case wordCount
        case folderID
        case calendarEventID
        case calendarOccurrence
        case micAudioPath
        case systemAudioPath
        case savedRecordingPath
        case status
        case manualNotes
        case selectedTemplateID
        case selectedTemplateName
        case selectedTemplateKind
        case selectedTemplatePrompt
        case selectedTemplateSkeleton
        case source
        case followUpToID
        case followUpToRecordName
        case visualContext
        case captureMode
        case captureModeSegments
        case transcriptionModel
        case pauses
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try c.decode(Int64.self, forKey: .id),
            title: try c.decode(String.self, forKey: .title),
            startTime: try c.decode(String.self, forKey: .startTime),
            durationSeconds: try c.decode(Double.self, forKey: .durationSeconds),
            rawTranscript: try c.decode(String.self, forKey: .rawTranscript),
            formattedNotes: try c.decode(String.self, forKey: .formattedNotes),
            wordCount: try c.decode(Int.self, forKey: .wordCount),
            folderID: try c.decodeIfPresent(Int64.self, forKey: .folderID),
            calendarEventID: try c.decodeIfPresent(String.self, forKey: .calendarEventID),
            calendarOccurrence: try c.decodeIfPresent(CalendarOccurrenceReference.self, forKey: .calendarOccurrence),
            micAudioPath: try c.decodeIfPresent(String.self, forKey: .micAudioPath),
            systemAudioPath: try c.decodeIfPresent(String.self, forKey: .systemAudioPath),
            savedRecordingPath: try c.decodeIfPresent(String.self, forKey: .savedRecordingPath),
            status: (try? c.decode(MeetingStatus.self, forKey: .status)) ?? .completed,
            manualNotes: (try? c.decode(String.self, forKey: .manualNotes)) ?? "",
            selectedTemplateID: try c.decodeIfPresent(String.self, forKey: .selectedTemplateID),
            selectedTemplateName: try c.decodeIfPresent(String.self, forKey: .selectedTemplateName),
            selectedTemplateKind: try c.decodeIfPresent(MeetingTemplateKind.self, forKey: .selectedTemplateKind),
            selectedTemplatePrompt: try c.decodeIfPresent(String.self, forKey: .selectedTemplatePrompt),
            selectedTemplateSkeleton: try c.decodeIfPresent(String.self, forKey: .selectedTemplateSkeleton),
            source: (try? c.decode(MeetingSource.self, forKey: .source)) ?? .meeting,
            followUpToID: try c.decodeIfPresent(Int64.self, forKey: .followUpToID),
            followUpToRecordName: try c.decodeIfPresent(String.self, forKey: .followUpToRecordName),
            visualContext: try c.decodeIfPresent(String.self, forKey: .visualContext),
            captureMode: try c.decodeIfPresent(MeetingCaptureMode.self, forKey: .captureMode),
            captureModeSegments: (try? c.decode([MeetingCaptureModeSegment].self, forKey: .captureModeSegments)) ?? [],
            transcriptionModel: try c.decodeIfPresent(String.self, forKey: .transcriptionModel),
            pauses: (try? c.decode(MeetingPauses.self, forKey: .pauses)) ?? MeetingPauses()
        )
    }

    /// The same record with other manual notes, for a row read before those notes were typed.
    public func replacingManualNotes(_ notes: String) -> MeetingRecord {
        var record = self
        record.manualNotes = notes
        return record
    }

    /// A summary-less import edits, copies and exports its original manual notes.
    public var usesImportedManualNotes: Bool {
        source == .granolaImport
            && formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// How the notes begin that a recovery writes in place of a summary, below the transcript heading.
    private static let recoveredNotesOpening = "Recovered from live transcript checkpoints"

    private static func recoveryOpening(afterResume: Bool) -> String {
        "\(recoveredNotesOpening) after \(afterResume ? "a resumed" : "the") meeting did not finalize normally. "
            + "This fallback may be incomplete and may not include final diarization or reconciliation."
    }

    /// What a recovery writes in place of a summary.
    static func recoveredNotes(transcript: String, afterResume: Bool) -> String {
        "## Raw Transcript\n\n\(recoveryOpening(afterResume: afterResume))\n\n\(transcript)"
    }

    /// The notes of a recovery for a transcript that changed, nil when the notes are not its untouched copy.
    /// Each write of a transcript takes the copy along, so a copy that differs was edited by a person.
    public static func recoveredNotes(_ notes: String, of transcript: String, following changed: String) -> String? {
        guard let body = transcriptBody(of: notes), let opening = textLines(body).first, isRecoveredNotesOpening(opening),
              holdsTranscriptAlone(body, rawTranscript: transcript) else { return nil }
        return recoveredNotes(transcript: changed, afterResume: opening.contains(" after a resumed meeting "))
    }

    /// Whether the app alone wrote these notes in place of a summary, for one of the given transcripts. An
    /// edit of a person counts wherever it stands, also in a line with a time and a speaker.
    public static func isUntouchedStandIn(_ notes: String, manualNotes: String, transcripts: [String]) -> Bool {
        transcripts.contains { transcript in
            guard notes.hasPrefix(failedSummaryHeading) else {
                return notesState(formattedNotes: notes, rawTranscript: transcript) == .rawTranscriptFallback
            }
            let copy = "\n\n## Raw Transcript\n\n" + transcript
            return notes.hasSuffix(copy)
                && quotableNotes(formattedNotes: String(notes.dropLast(copy.count)), manualNotes: manualNotes, rawTranscript: "").isEmpty
        }
    }

    /// The transcript stands in for a missing summary only as the app wrote it. A person can edit that
    /// text too, and with the heading still on top their notes are notes.
    public var notesState: MeetingNotesState {
        Self.notesState(formattedNotes: formattedNotes, rawTranscript: rawTranscript)
    }

    /// The heading of the text the app writes when a summary fails.
    static let failedSummaryHeading = "## Summary failed"

    /// The AI notes a chat can quote. Of a text that stands in for a summary these are the lines a person
    /// typed in it. The transcript and the own notes are sources themselves, and their copy in that text
    /// can still hold what was corrected since.
    static func quotableNotes(formattedNotes: String, manualNotes: String, rawTranscript: String) -> String {
        let isFailure = formattedNotes.hasPrefix(failedSummaryHeading)
        guard isFailure || transcriptBody(of: formattedNotes) != nil else { return formattedNotes }
        let written = Set(textLines(manualNotes))
        let transcript = Set(textLines(rawTranscript))
        // The reason is a line in the words of the provider, so it is known by its place alone.
        var awaitsReason = false
        var typed: [String] = []
        for (index, text) in formattedNotes.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
            let line = text.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            let isReason = awaitsReason
            awaitsReason = isFailure && line.hasSuffix("could not generate structured meeting notes.")
            let isFromApp = isReason || awaitsReason || written.contains(line) || standInHeadings.contains(line.lowercased())
                || line.hasPrefix(failedSummaryHeading) || (isFailure && index == 2 && line.hasPrefix("Meeting: "))
                || isTranscriptLine(line, in: transcript)
            if !isFromApp { typed.append(line) }
        }
        return typed.joined(separator: "\n")
    }

    /// The headings the app puts into a text that stands in for a summary, and the line between two older notes.
    private static let standInHeadings: Set<String> = [
        "### written notes", "### earlier written-note text (preserved; may be outdated)", "---", "## raw transcript",
    ]

    /// The same rule for a reader that holds the two texts and no record.
    static func notesState(formattedNotes: String, rawTranscript: String) -> MeetingNotesState {
        guard !formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .missing }
        guard let body = transcriptBody(of: formattedNotes) else { return .structuredNotes }
        return holdsTranscriptAlone(body, rawTranscript: rawTranscript) ? .rawTranscriptFallback : .structuredNotes
    }

    /// What stands under the transcript heading of notes that begin with it, nil for any other notes.
    private static func transcriptBody(of notes: String) -> Substring? {
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let heading = "## raw transcript"
        guard trimmed.prefix(heading.count).lowercased() == heading else { return nil }
        let body = trimmed.dropFirst(heading.count)
        return body.first?.isNewline ?? true ? body : nil
    }

    /// Whether the app alone wrote what stands under the transcript heading. That is the whole present
    /// transcript, with or without the opening of a recovery. A line a person corrected still has its time and
    /// speaker, and a line taken out leaves no trace, so anything else is a person's notes. The page would show
    /// the transcript in their place.
    private static func holdsTranscriptAlone(_ body: Substring, rawTranscript: String) -> Bool {
        let lines = textLines(body)
        let transcript = textLines(rawTranscript)
        if lines == transcript { return true }
        // A recovered resume of an earlier version wrote its section below the first one, which held the part before it.
        let sections = lines.split(omittingEmptySubsequences: false) { $0.lowercased() == "## raw transcript" }
            .map { isRecoveredNotesOpening($0.first) ? $0.dropFirst() : $0 }
        guard let last = sections.last else { return false }
        // The opening alone holds no text of a person.
        if sections.count == 1, last.isEmpty { return isRecoveredNotesOpening(lines.first) }
        return last.elementsEqual(transcript) && sections.dropLast().allSatisfy { section in
            transcript.starts(with: section) && (section.count == transcript.count || transcript[section.count] == "— Resumed —")
        }
    }

    /// Whether the line is the opening of a recovery and nothing was typed behind it.
    private static func isRecoveredNotesOpening(_ line: String?) -> Bool {
        guard let line, line.hasPrefix(recoveredNotesOpening + " after ") else { return false }
        return [false, true].contains { recoveryOpening(afterResume: $0).hasPrefix(line) }
    }

    private static func textLines(_ text: some StringProtocol) -> [String] {
        text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Whether the app wrote this line with a copy of the transcript. The copy can be older than the
    /// transcript, so a line with a time and a speaker counts.
    private static func isTranscriptLine(_ line: String, in transcript: Set<String>) -> Bool {
        transcript.contains(line) || line == "— Resumed —" || line.hasPrefix(recoveredNotesOpening + " after ")
            || line.range(of: #"^\[\d{1,2}:\d{2}(:\d{2})?\] [^:]+: "#, options: .regularExpression) != nil
    }

    public var appliedTemplateID: String {
        let trimmed = selectedTemplateID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "auto" : trimmed
    }

    public var appliedTemplateName: String {
        let trimmed = selectedTemplateName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Auto" : trimmed
    }

    public var appliedTemplateKind: MeetingTemplateKind {
        selectedTemplateKind ?? .auto
    }
}

// MARK: - 23. MEETING PARTICIPANT
public struct MeetingParticipant: Identifiable, Equatable, Sendable {
    public let meetingID: Int64
    public let participantIdentifier: String
    public let displayName: String
    public let emailAddress: String?
    public let insertionOrder: Int

    public var id: String {
        "\(meetingID):\(participantIdentifier)"
    }

    public init(
        meetingID: Int64,
        participantIdentifier: String,
        displayName: String,
        emailAddress: String? = nil,
        insertionOrder: Int
    ) {
        self.meetingID = meetingID
        self.participantIdentifier = participantIdentifier
        self.displayName = displayName
        self.emailAddress = emailAddress
        self.insertionOrder = insertionOrder
    }
}

// MARK: - 24. MEETING PARTICIPANT DRAFT
public struct MeetingParticipantDraft: Equatable, Sendable {
    public let participantIdentifier: String
    public let displayName: String
    public let emailAddress: String?
    public let emailAddresses: [String]
    public let personID: String?

    public init(
        participantIdentifier: String,
        displayName: String,
        emailAddress: String? = nil,
        emailAddresses: [String] = [],
        personID: String? = nil
    ) {
        self.participantIdentifier = participantIdentifier
        self.displayName = displayName
        self.emailAddress = emailAddress
        self.emailAddresses = emailAddresses
        self.personID = personID
    }
}

/// The newest shared meeting of a person, used to tell two people with one display name apart.
public struct MeetingPersonCue: Equatable, Sendable {
    public let title: String
    public let startTime: Date

    public init(title: String, startTime: Date) {
        self.title = title
        self.startTime = startTime
    }
}

/// A person a search found and the number of meetings they are in.
public struct MeetingPersonSearchHit: Equatable, Sendable {
    public let person: MeetingParticipantDraft
    public let meetingCount: Int

    public init(person: MeetingParticipantDraft, meetingCount: Int) {
        self.person = person
        self.meetingCount = meetingCount
    }
}

// MARK: - 25. DUPLICATE MEETING PEOPLE
public struct DuplicateMeetingPeople: Identifiable, Sendable, Equatable {
    public let first: MeetingParticipantDraft
    public let second: MeetingParticipantDraft
    public let evidence: String
    public var id: String { first.participantIdentifier + "|" + second.participantIdentifier }
    public init(first: MeetingParticipantDraft, second: MeetingParticipantDraft, evidence: String) {
        self.first = first; self.second = second; self.evidence = evidence
    }
}

// MARK: - 26. MEETING PEOPLE MERGE
public struct MeetingPeopleMerge: Identifiable, Sendable, Equatable {
    public let id: String
    public let targetName: String
    public let sourceName: String
    public init(id: String, targetName: String, sourceName: String) {
        self.id = id; self.targetName = targetName; self.sourceName = sourceName
    }
}

// MARK: - 27. RELATED MEETING
public struct RelatedMeeting: Identifiable, Sendable, Equatable {
    public let meetingID: Int64
    public let title: String
    public let startTime: String
    public let sharedNames: [String]
    public var id: Int64 { meetingID }
}

// MARK: - 28. MEETING PARTICIPANT SUGGESTION
public struct MeetingParticipantSuggestion: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let source: String
    public let excerpt: String
    public init(id: String, name: String, source: String, excerpt: String) {
        self.id = id; self.name = name; self.source = source; self.excerpt = excerpt
    }
}

// MARK: - 29. MEETING FOLDER
public struct MeetingFolder: Identifiable, Codable, Equatable, Sendable {
    public let id: Int64
    public var name: String
    public let parentID: Int64?
    public let createdAt: String

    public init(id: Int64, name: String, parentID: Int64? = nil, createdAt: String) {
        self.id = id
        self.name = name
        self.parentID = parentID
        self.createdAt = createdAt
    }
}

// MARK: - 30. DICTATION STATS
public struct DictationStats: Codable, Equatable, Sendable {
    public let totalWords: Int
    public let totalSessions: Int
    public let averageWordsPerSession: Double
    public let averageWPM: Double
    public let currentStreakDays: Int
    public let longestStreakDays: Int

    public init(totalWords: Int, totalSessions: Int, averageWordsPerSession: Double, averageWPM: Double, currentStreakDays: Int, longestStreakDays: Int) {
        self.totalWords = totalWords
        self.totalSessions = totalSessions
        self.averageWordsPerSession = averageWordsPerSession
        self.averageWPM = averageWPM
        self.currentStreakDays = currentStreakDays
        self.longestStreakDays = longestStreakDays
    }
}

// MARK: - 31. MEETING STATS
public struct MeetingStats: Codable, Equatable, Sendable {
    public let totalWords: Int
    public let totalMeetings: Int
    public let averageWPM: Double

    public init(totalWords: Int, totalMeetings: Int, averageWPM: Double) {
        self.totalWords = totalWords
        self.totalMeetings = totalMeetings
        self.averageWPM = averageWPM
    }
}

// MARK: - 32. INSIGHTS RANGE
public enum InsightsRange: String, CaseIterable, Codable, Sendable {
    case sevenDays
    case thirtyDays
    case ninetyDays
    case twelveMonths
    case allTime

    public func startDate(now: Date, calendar: Calendar = .current) -> Date? {
        let today = calendar.startOfDay(for: now)
        switch self {
        case .sevenDays:
            return calendar.date(byAdding: .day, value: -6, to: today)
        case .thirtyDays:
            return calendar.date(byAdding: .day, value: -29, to: today)
        case .ninetyDays:
            return calendar.date(byAdding: .day, value: -89, to: today)
        case .twelveMonths:
            return calendar.date(byAdding: .year, value: -1, to: today)
        case .allTime:
            return nil
        }
    }
}

// MARK: - 33. INSIGHTS TOTALS
public struct InsightsTotals: Codable, Sendable, Equatable {
    public let dictationWords: Int
    public let dictationSessions: Int
    public let meetingWords: Int
    public let meetings: Int
    public let averageWPM: Double
    /// Recorded seconds of finished meetings in the span, so the Meetings stat can name its duration.
    public let meetingDurationSeconds: Double

    public var totalWords: Int { dictationWords + meetingWords }

    public init(dictationWords: Int, dictationSessions: Int, meetingWords: Int, meetings: Int, averageWPM: Double,
                meetingDurationSeconds: Double = 0) {
        self.dictationWords = dictationWords
        self.dictationSessions = dictationSessions
        self.meetingWords = meetingWords
        self.meetings = meetings
        self.averageWPM = averageWPM
        self.meetingDurationSeconds = meetingDurationSeconds
    }
}

// MARK: - 34. INSIGHTS DAILY ACTIVITY
public struct InsightsDailyActivity: Codable, Sendable, Equatable, Identifiable {
    public var id: Date { date }
    public let date: Date
    public let words: Int
    public let meetings: Int
    public let meetingWords: Int
    /// Words per minute over the day's timed dictations, zero on a day without one.
    public let averageWPM: Double
    public var dictationWords: Int { words - meetingWords }

    public init(date: Date, words: Int, meetings: Int, meetingWords: Int = 0, averageWPM: Double = 0) {
        self.date = date
        self.words = words
        self.meetings = meetings
        self.meetingWords = meetingWords
        self.averageWPM = averageWPM
    }

    private enum CodingKeys: String, CodingKey { case date, words, meetings, meetingWords, averageWPM }

    /// A day written before the pace existed still reads, with no pace.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        date = try container.decode(Date.self, forKey: .date)
        words = try container.decode(Int.self, forKey: .words)
        meetings = try container.decode(Int.self, forKey: .meetings)
        meetingWords = try container.decode(Int.self, forKey: .meetingWords)
        averageWPM = try container.decodeIfPresent(Double.self, forKey: .averageWPM) ?? 0
    }
}

// MARK: - 35. DICTATION MODEL IDENTITY
/// Local attribution captured with the successful transcription, before cleanup.
public struct DictationModelIdentity: Sendable, Equatable {
    public let backend: String
    public let model: String
    public let name: String
    /// The hosted speech endpoint used for this result; nil for on-device models.
    public let endpoint: String?

    public init(backend: String, model: String, name: String, endpoint: String? = nil) {
        self.backend = backend
        self.model = model.trimmingCharacters(in: .whitespacesAndNewlines)
        self.name = name
        self.endpoint = endpoint
    }
}

// MARK: - 36. INSIGHTS USAGE
public struct InsightsUsage: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let sessions: Int
    public let words: Int
    public let backend: String?
    public let endpoint: String?

    public init(id: String, name: String, sessions: Int, words: Int,
                backend: String? = nil, endpoint: String? = nil) {
        self.id = id
        self.name = name
        self.sessions = sessions
        self.words = words
        self.backend = backend
        self.endpoint = endpoint
    }
}

// MARK: - 37. INSIGHTS WORD FREQUENCY
public struct InsightsWordFrequency: Codable, Sendable, Equatable, Identifiable {
    public var id: String { word }
    public let word: String
    public let count: Int

    public init(word: String, count: Int) {
        self.word = word
        self.count = count
    }
}

// MARK: - 38. INSIGHTS FIRST DICTATION
/// The one saved dictation of a first-dictation lifetime: where it went, the day it was spoken and
/// how many words it held.
public struct InsightsFirstDictation: Codable, Sendable, Equatable {
    public let destinationName: String
    public let day: Date
    public let words: Int

    public init(destinationName: String, day: Date, words: Int) {
        self.destinationName = destinationName
        self.day = day
        self.words = words
    }
}

// MARK: - 39. INSIGHTS SNAPSHOT
public struct InsightsSnapshot: Codable, Sendable, Equatable {
    public let range: InsightsRange
    public let generatedAt: Date
    public let lifetime: InsightsTotals
    public let selected: InsightsTotals
    public let dailyActivity: [InsightsDailyActivity]
    public let currentStreakDays: Int
    public let longestStreakDays: Int
    public let activeDaysInRange: Int
    public let dictationWords: [InsightsWordFrequency]
    public let meetingWords: [InsightsWordFrequency]
    public let modelUsage: [InsightsUsage]
    public let appUsage: [InsightsUsage]
    /// Meetings by applied template name, with meetings that carry no template grouped as Unclassified.
    public let meetingTypeUsage: [InsightsUsage]
    /// Present only when a lifetime holds exactly one saved non-deleted dictation.
    public let firstDictation: InsightsFirstDictation?
    /// Nil when Cotypist accepted nothing in the range.
    public let cotypist: InsightsCotypistTotals?

    public init(
        range: InsightsRange,
        generatedAt: Date,
        lifetime: InsightsTotals,
        selected: InsightsTotals,
        dailyActivity: [InsightsDailyActivity],
        currentStreakDays: Int,
        longestStreakDays: Int,
        activeDaysInRange: Int,
        dictationWords: [InsightsWordFrequency],
        meetingWords: [InsightsWordFrequency],
        modelUsage: [InsightsUsage] = [],
        appUsage: [InsightsUsage] = [],
        meetingTypeUsage: [InsightsUsage] = [],
        firstDictation: InsightsFirstDictation? = nil,
        cotypist: InsightsCotypistTotals? = nil
    ) {
        self.range = range
        self.generatedAt = generatedAt
        self.lifetime = lifetime
        self.selected = selected
        self.dailyActivity = dailyActivity
        self.currentStreakDays = currentStreakDays
        self.longestStreakDays = longestStreakDays
        self.activeDaysInRange = activeDaysInRange
        self.dictationWords = dictationWords
        self.modelUsage = modelUsage
        self.appUsage = appUsage
        self.meetingWords = meetingWords
        self.meetingTypeUsage = meetingTypeUsage
        self.firstDictation = firstDictation
        self.cotypist = cotypist
    }

    private enum CodingKeys: String, CodingKey {
        case range, generatedAt, lifetime, selected, dailyActivity, currentStreakDays, longestStreakDays
        case activeDaysInRange, dictationWords, meetingWords, modelUsage, appUsage, meetingTypeUsage
        case firstDictation, cotypist
    }

    /// Additive fields decode with defaults so a snapshot written before the meeting type and
    /// first-dictation fields existed still reads.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        range = try container.decode(InsightsRange.self, forKey: .range)
        generatedAt = try container.decode(Date.self, forKey: .generatedAt)
        lifetime = try container.decode(InsightsTotals.self, forKey: .lifetime)
        selected = try container.decode(InsightsTotals.self, forKey: .selected)
        dailyActivity = try container.decode([InsightsDailyActivity].self, forKey: .dailyActivity)
        currentStreakDays = try container.decode(Int.self, forKey: .currentStreakDays)
        longestStreakDays = try container.decode(Int.self, forKey: .longestStreakDays)
        activeDaysInRange = try container.decode(Int.self, forKey: .activeDaysInRange)
        dictationWords = try container.decode([InsightsWordFrequency].self, forKey: .dictationWords)
        meetingWords = try container.decode([InsightsWordFrequency].self, forKey: .meetingWords)
        modelUsage = try container.decodeIfPresent([InsightsUsage].self, forKey: .modelUsage) ?? []
        appUsage = try container.decodeIfPresent([InsightsUsage].self, forKey: .appUsage) ?? []
        meetingTypeUsage = try container.decodeIfPresent([InsightsUsage].self, forKey: .meetingTypeUsage) ?? []
        firstDictation = try container.decodeIfPresent(InsightsFirstDictation.self, forKey: .firstDictation)
        cotypist = try container.decodeIfPresent(InsightsCotypistTotals.self, forKey: .cotypist)
    }
}

// MARK: - 40. INSIGHTS COTYPIST TOTALS
/// Cotypist across an Insights range: what it wrote for the user, and how often a suggestion was taken.
public struct InsightsCotypistTotals: Codable, Sendable, Equatable {
    public let wordsAccepted: Int
    public let suggestionsAccepted: Int
    /// Share of shown suggestions that were taken, at least partly. Untaken suggestions are kept
    /// for `rateDays` at most, so the rate covers the range or that many days, whichever is shorter.
    public let acceptanceRate: Double?
    public let rateDays: Int

    public init(wordsAccepted: Int, suggestionsAccepted: Int, acceptanceRate: Double?, rateDays: Int) {
        self.wordsAccepted = wordsAccepted
        self.suggestionsAccepted = suggestionsAccepted
        self.acceptanceRate = acceptanceRate
        self.rateDays = rateDays
    }
}

// MARK: - 41. FOLDER MEETING ROW
/// One meeting as the folder browser reads it: the date, length and folder a folder summary,
/// a list column and a sort need, without the notes or transcript a full record carries.
public struct FolderMeetingRow: Identifiable, Equatable, Sendable {
    public let id: Int64
    public let title: String
    public let startTime: String
    public let durationSeconds: Double
    public let folderID: Int64?

    public init(id: Int64, title: String, startTime: String, durationSeconds: Double, folderID: Int64?) {
        self.id = id
        self.title = title
        self.startTime = startTime
        self.durationSeconds = durationSeconds
        self.folderID = folderID
    }
}
