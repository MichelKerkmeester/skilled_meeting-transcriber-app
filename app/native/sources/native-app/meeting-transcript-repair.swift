// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Transcript Repair
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
import TranscriberCore

public enum MeetingTranscriptRepairMode: String, Codable, CaseIterable, Sendable {
    case filter
    case recording
}

public struct MeetingTranscriptRepairRequest: Sendable {
    public var mode: MeetingTranscriptRepairMode
    public var apply: Bool
    public var threshold: Double
    public var force: Bool

    public init(
        mode: MeetingTranscriptRepairMode = .filter,
        apply: Bool = false,
        threshold: Double = 0.6,
        force: Bool = false
    ) {
        self.mode = mode
        self.apply = apply
        self.threshold = threshold
        self.force = force
    }
}

public struct MeetingTranscriptRepairResult: Codable, Equatable, Sendable {
    public let applied: Bool
    public let mode: String
    public let keptLines: Int
    public let droppedLines: Int
    public let totalMicLines: Int
    public let keptMicLines: Int
    public let droppedSentences: Int
    public let droppedWords: Int
    public let droppedCharacters: Int
    public let backup: String?
    public let undo: String
    /// Said to the person beside the counts. The CLI prints it as a warning, so it is not in the JSON data.
    public var notice: String? = nil

    private enum CodingKeys: String, CodingKey {
        case applied, mode, keptLines, droppedLines, totalMicLines, keptMicLines
        case droppedSentences, droppedWords, droppedCharacters, backup, undo
    }

    /// Keeps the backup key in the CLI JSON as null on a dry run, so a caller
    /// can tell "no backup written" from an older build without the key.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(applied, forKey: .applied)
        try container.encode(mode, forKey: .mode)
        try container.encode(keptLines, forKey: .keptLines)
        try container.encode(droppedLines, forKey: .droppedLines)
        try container.encode(totalMicLines, forKey: .totalMicLines)
        try container.encode(keptMicLines, forKey: .keptMicLines)
        try container.encode(droppedSentences, forKey: .droppedSentences)
        try container.encode(droppedWords, forKey: .droppedWords)
        try container.encode(droppedCharacters, forKey: .droppedCharacters)
        try container.encode(backup, forKey: .backup)
        try container.encode(undo, forKey: .undo)
    }
}

public enum MeetingTranscriptRepairError: Error, LocalizedError, Equatable, Sendable {
    case meetingNotFound(Int64)
    case emptyTranscript
    case invalidThreshold(Double)
    case missingRecording(Int64)
    case recordingNotTwoChannel(Int)
    case unsafeDrop(droppedWords: Int, totalMicWords: Int)
    case staleTranscript
    case meetingInProgress(Int64)
    case transcriptionUnavailable(String)

    public var errorDescription: String? {
        switch self {
        case .meetingNotFound(let id):
            return "No meeting exists with id \(id)."
        case .emptyTranscript:
            return "The meeting has no transcript to repair."
        case .invalidThreshold(let threshold):
            return "The overlap threshold \(threshold) is outside the 0.4 to 0.9 range."
        case .missingRecording(let id):
            return "Meeting \(id) has no saved recording to transcribe."
        case .recordingNotTwoChannel(let channels):
            return "Recording mode needs a two-channel recording, but this file has \(channels) channel(s)."
        case .unsafeDrop(let droppedWords, let totalMicWords):
            let percent = totalMicWords > 0
                ? Int((Double(droppedWords) / Double(totalMicWords) * 100).rounded())
                : 100
            return "The repair would drop \(droppedWords) of \(totalMicWords) microphone words (\(percent) percent), above the 60 percent guard."
        case .staleTranscript:
            return "The meeting transcript changed after it was read, so nothing was written."
        case .meetingInProgress(let id):
            return "Meeting \(id) is still recording or being processed, so nothing was written."
        case .transcriptionUnavailable(let reason):
            return "The recording could not be transcribed: \(reason)"
        }
    }

    public var recoverySuggestion: String? {
        switch self {
        case .meetingNotFound:
            return "Run `transcriber-cli meetings list` to find a valid id."
        case .emptyTranscript:
            return "Choose a meeting with a stored transcript or transcribe its recording first."
        case .invalidThreshold:
            return "Pass --threshold between 0.4 and 0.9."
        case .missingRecording:
            return "Use --mode filter to repair the stored transcript without the recording."
        case .recordingNotTwoChannel:
            return "Use --mode filter, or record the meeting again as a two-channel capture."
        case .unsafeDrop:
            return "Re-run with --force to apply this drop after checking the dry-run counts."
        case .staleTranscript:
            return "Run the command again to read the current transcript."
        case .meetingInProgress:
            return "Stop the recording, wait until the meeting is finished, then run the command again."
        case .transcriptionUnavailable:
            return "Download a meeting model in Settings, or use --mode filter."
        }
    }
}

public enum MeetingTranscriptRepair {
    private struct ParsedLine {
        let raw: String
        let timestampSeconds: TimeInterval?
        let label: String?
        let text: String?

        var isMic: Bool {
            guard let label else { return false }
            return label == "You" || label.hasPrefix("Local speaker")
        }

        var isTimedLine: Bool {
            timestampSeconds != nil && label != nil && text != nil
        }
    }

    private struct Counts {
        let transcript: String
        let keptMicLines: Int
        let droppedLines: Int
        let totalMicLines: Int
        let droppedSentences: Int
        let droppedWords: Int
        let droppedCharacters: Int
    }

    /// What a new pass over the recording gives: its text and the voices behind its labels.
    struct RecordingPass: Sendable {
        var transcript: String
        var routes: [SpeakerRoutePrints] = []
    }

    public static func repair(
        store: DictationStore,
        meetingID: Int64,
        request: MeetingTranscriptRepairRequest,
        supportDirectory: URL
    ) async throws -> MeetingTranscriptRepairResult {
        try await repair(
            store: store,
            meetingID: meetingID,
            request: request,
            supportDirectory: supportDirectory,
            recordingPass: nil,
            beforeCommit: nil
        )
    }

    static func repair(
        store: DictationStore,
        meetingID: Int64,
        request: MeetingTranscriptRepairRequest,
        supportDirectory: URL,
        recordingPass: (@Sendable (URL) async throws -> RecordingPass)?,
        beforeCommit: (() throws -> Void)?
    ) async throws -> MeetingTranscriptRepairResult {
        guard (0.4...0.9).contains(request.threshold) else {
            throw MeetingTranscriptRepairError.invalidThreshold(request.threshold)
        }
        guard let meeting = try store.meeting(id: meetingID) else {
            throw MeetingTranscriptRepairError.meetingNotFound(meetingID)
        }
        // Asked before the recording is read again. The store asks once more as it writes.
        if request.apply, meeting.status == .recording || meeting.status == .processing {
            throw MeetingTranscriptRepairError.meetingInProgress(meetingID)
        }
        let original = meeting.rawTranscript
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MeetingTranscriptRepairError.emptyTranscript
        }

        let counts: Counts
        var newVoices: (routes: [SpeakerRoutePrints], keptLabels: Set<String>)?
        var recording: (path: String, session: Int)?
        var notice: String?
        switch request.mode {
        case .filter:
            counts = filterTranscript(original, threshold: request.threshold)
        case .recording:
            guard let path = meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !path.isEmpty else {
                throw MeetingTranscriptRepairError.missingRecording(meetingID)
            }
            let recordingURL = URL(fileURLWithPath: path)
            guard FileManager.default.fileExists(atPath: recordingURL.path) else {
                throw MeetingTranscriptRepairError.missingRecording(meetingID)
            }
            let channels = StereoRecordingFullPass.channelCount(of: recordingURL)
            guard channels >= 2 else {
                throw MeetingTranscriptRepairError.recordingNotTwoChannel(channels)
            }
            let fresh: RecordingPass
            if let recordingPass {
                fresh = try await recordingPass(recordingURL)
            } else {
                fresh = try await defaultRecordingPass(
                    recordingURL: recordingURL,
                    meeting: meeting,
                    threshold: request.threshold,
                    supportDirectory: supportDirectory
                )
            }
            let trimmed = fresh.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                throw MeetingTranscriptRepairError.emptyTranscript
            }
            // The recording of a resumed meeting holds one session, so the others keep their text.
            var routes = fresh.routes
            let config = ConfigStore(supportDirectory: supportDirectory).load()
            let remembersVoices = config.speakerVoiceMemoryEnabled
            let placed = SpeakerResumeLabels.replacingSession(
                in: original, with: trimmed,
                recorded: try store.recordedSession(meetingID: meetingID, path: path, transcript: original),
                prints: remembersVoices ? (try? store.speakerVoiceprints(meetingID: meetingID)) ?? [] : [],
                limits: remembersVoices ? SpeakerIdentityCapture.thresholds(from: config) : nil,
                routes: &routes
            )
            recording = (path: path, session: placed.session)
            notice = placed.notice
            counts = recordingCounts(original: original, replacement: placed.transcript)
            newVoices = (routes, placed.keptLabels)
        }

        let totalMicWords = microphoneWordCount(in: original)
        if request.apply,
           counts.droppedWords > 0,
           totalMicWords > 0,
           Double(counts.droppedWords) / Double(totalMicWords) > 0.6,
           !request.force {
            throw MeetingTranscriptRepairError.unsafeDrop(
                droppedWords: counts.droppedWords,
                totalMicWords: totalMicWords
            )
        }

        if !request.apply {
            return MeetingTranscriptRepairResult(
                applied: false,
                mode: request.mode.rawValue,
                keptLines: counts.keptMicLines,
                droppedLines: counts.droppedLines,
                totalMicLines: counts.totalMicLines,
                keptMicLines: counts.keptMicLines,
                droppedSentences: counts.droppedSentences,
                droppedWords: counts.droppedWords,
                droppedCharacters: counts.droppedCharacters,
                backup: nil,
                undo: "Nothing was written. Run again with --apply to rewrite the transcript.",
                notice: notice
            )
        }

        if counts.transcript == original {
            return MeetingTranscriptRepairResult(
                applied: false,
                mode: request.mode.rawValue,
                keptLines: counts.keptMicLines,
                droppedLines: counts.droppedLines,
                totalMicLines: counts.totalMicLines,
                keptMicLines: counts.keptMicLines,
                droppedSentences: counts.droppedSentences,
                droppedWords: counts.droppedWords,
                droppedCharacters: counts.droppedCharacters,
                backup: nil,
                undo: "The transcript already has no dropped microphone bleed."
            )
        }

        try beforeCommit?()
        let backupURL = try writeBackup(
            transcript: original,
            meetingID: meetingID,
            supportDirectory: supportDirectory
        )
        do {
            // The text of the recording counts from 00:00:00, so no pause belongs to its lines. Those of
            // the sessions that kept their text stay.
            try store.updateRawTranscript(
                id: meetingID, text: counts.transcript, expected: original,
                pauses: recording.map {
                    SpeakerResumeLabels.keptPauses(
                        meeting.pauses, replacing: $0.session, of: RecordedSession.count(in: counts.transcript),
                        meetingStart: MeetingBrowserLogic.parseDate(meeting.startTime)
                    )
                },
                recording: recording
            )
            // The new text of a recovered meeting can go on after the live text its length came from.
            if recording != nil { _ = try? MeetingRecordingLength.settle(meetingID: meetingID, in: store) }
        } catch let error as DictationStoreError {
            try? FileManager.default.removeItem(at: backupURL)
            switch error {
            case .staleTranscript:
                throw MeetingTranscriptRepairError.staleTranscript
            case .meetingInProgress:
                throw MeetingTranscriptRepairError.meetingInProgress(meetingID)
            case .meetingNotFound:
                throw MeetingTranscriptRepairError.meetingNotFound(meetingID)
            default:
                throw error
            }
        }
        if let newVoices {
            moveNames(
                meetingID: meetingID,
                transcript: counts.transcript,
                routes: newVoices.routes,
                keptLabels: newVoices.keptLabels,
                config: ConfigStore(supportDirectory: supportDirectory).load(),
                store: store
            )
        }

        return MeetingTranscriptRepairResult(
            applied: true,
            mode: request.mode.rawValue,
            keptLines: counts.keptMicLines,
            droppedLines: counts.droppedLines,
            totalMicLines: counts.totalMicLines,
            keptMicLines: counts.keptMicLines,
            droppedSentences: counts.droppedSentences,
            droppedWords: counts.droppedWords,
            droppedCharacters: counts.droppedCharacters,
            backup: backupURL.path,
            undo: "Undo: restore \(backupURL.path) as the meeting transcript.",
            notice: notice
        )
    }

    /// The new pass numbers the speakers again, so each name follows its voice to the new label. Without
    /// voices nothing tells who a label is, and the names go to the list of names without a speaker.
    private static func moveNames(
        meetingID: Int64,
        transcript: String,
        routes: [SpeakerRoutePrints],
        keptLabels: Set<String>,
        config: AppConfig,
        store: DictationStore
    ) {
        if routes.contains(where: { !$0.prints.isEmpty }) {
            SpeakerRetranscriptionNaming.refreshAndApply(
                meetingID: meetingID,
                transcript: transcript,
                routes: routes,
                keptLabels: keptLabels,
                config: config,
                store: store
            )
            return
        }
        let renumbered = SpeakerIdentityCapture.transcriptLabels(in: transcript).subtracting(keptLabels)
        do {
            if try store.speakerAssignments(meetingID: meetingID).contains(where: { renumbered.contains($0.speakerLabel) }) {
                try store.clearSpeakerNames(meetingID: meetingID)
            }
        } catch {
            fputs("[speaker-identity] repair name clear failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
        }
    }

    /// Filters each session of a resumed meeting alone, because every session has its own clock and
    /// call speech of one session says nothing about a line of another. A line that lost no sentence
    /// stays as it was, in its place, so a clean transcript comes back unchanged.
    private static func filterTranscript(_ transcript: String, threshold: Double) -> Counts {
        let parsed = parseLines(transcript)
        let sessions = TranscriptTimeBase.sessionIndices(ofLines: parsed.map(\.raw))
        var configuration = BleedFilterConfiguration.default
        configuration.overlapThreshold = threshold
        var totalMicLines = 0
        var droppedSentences = 0
        var droppedWords = 0
        var droppedCharacters = 0
        var keptPieces: [Int: [SpeechSegment]] = [:]

        for session in Set(sessions).sorted() {
            let lineIndices = parsed.indices.filter { sessions[$0] == session }
            let ends = lineEndTimes(lineIndices.map { parsed[$0] })
            var systemSegments: [SpeechSegment] = []
            var micSegments: [SpeechSegment] = []
            var micLineIndices: [Int] = []
            for (index, end) in zip(lineIndices, ends) {
                guard let start = parsed[index].timestampSeconds, let text = parsed[index].text else { continue }
                let segment = SpeechSegment(start: start, end: end, text: text)
                if parsed[index].isMic {
                    micSegments.append(segment)
                    micLineIndices.append(index)
                } else {
                    systemSegments.append(segment)
                }
            }
            let result = MicrophoneBleedFilter.filter(
                micTurns: micSegments,
                systemSegments: systemSegments,
                configuration: configuration
            )
            totalMicLines += micSegments.count
            droppedSentences += result.droppedSentences
            droppedWords += result.droppedWords
            droppedCharacters += result.droppedCharacters
            for (turn, pieces) in result.turnsWithDrops { keptPieces[micLineIndices[turn]] = pieces }
        }

        let output = parsed.enumerated().flatMap { index, line -> [String] in
            guard let pieces = keptPieces[index], let label = line.label else { return [line.raw] }
            return pieces.map { "[\(formatClock($0.start))] \(label): \($0.text)" }
        }
        let droppedLines = keptPieces.values.filter(\.isEmpty).count
        return Counts(
            transcript: output.joined(separator: "\n"),
            keptMicLines: totalMicLines - droppedLines,
            droppedLines: droppedLines,
            totalMicLines: totalMicLines,
            droppedSentences: droppedSentences,
            droppedWords: droppedWords,
            droppedCharacters: droppedCharacters
        )
    }

    private static func recordingCounts(original: String, replacement: String) -> Counts {
        let oldMicLines = parseLines(original).filter { $0.isMic && $0.isTimedLine }.count
        let newMicLines = parseLines(replacement).filter { $0.isMic && $0.isTimedLine }.count
        let oldWords = microphoneWordCount(in: original)
        let newWords = microphoneWordCount(in: replacement)
        let droppedWords = max(0, oldWords - newWords)
        return Counts(
            transcript: replacement,
            keptMicLines: min(oldMicLines, newMicLines),
            droppedLines: max(0, oldMicLines - newMicLines),
            totalMicLines: oldMicLines,
            droppedSentences: max(0, oldMicLines - newMicLines),
            droppedWords: droppedWords,
            droppedCharacters: max(0, original.count - replacement.count)
        )
    }

    private static func microphoneWordCount(in transcript: String) -> Int {
        parseLines(transcript).reduce(0) { total, line in
            guard line.isMic, let text = line.text else { return total }
            let normalized = MicrophoneBleedFilter.normalizedText(text)
            return total + (normalized.isEmpty ? 0 : normalized.split(separator: " ").count)
        }
    }

    private static func parseLines(_ transcript: String) -> [ParsedLine] {
        transcript.components(separatedBy: "\n").map { raw in
            guard raw.hasPrefix("["),
                  let closing = raw.firstIndex(of: "]") else {
                return ParsedLine(raw: raw, timestampSeconds: nil, label: nil, text: nil)
            }
            let timeText = String(raw[raw.index(after: raw.startIndex)..<closing])
            let parts = timeText.split(separator: ":").compactMap { Int($0) }
            guard parts.count == 3 else {
                return ParsedLine(raw: raw, timestampSeconds: nil, label: nil, text: nil)
            }
            let afterClosing = raw.index(after: closing)
            guard afterClosing < raw.endIndex, raw[afterClosing] == " " else {
                return ParsedLine(raw: raw, timestampSeconds: nil, label: nil, text: nil)
            }
            let rest = raw[raw.index(after: afterClosing)...]
            guard let separator = rest.range(of: ": ") else {
                return ParsedLine(raw: raw, timestampSeconds: nil, label: nil, text: nil)
            }
            let label = String(rest[..<separator.lowerBound])
            let text = String(rest[separator.upperBound...])
            guard !label.isEmpty else {
                return ParsedLine(raw: raw, timestampSeconds: nil, label: nil, text: nil)
            }
            let seconds = TimeInterval(parts[0] * 3600 + parts[1] * 60 + parts[2])
            return ParsedLine(raw: raw, timestampSeconds: seconds, label: label, text: text)
        }
    }

    private static func lineEndTimes(_ lines: [ParsedLine]) -> [TimeInterval] {
        var ends = [TimeInterval](repeating: 0, count: lines.count)
        for (index, line) in lines.enumerated() {
            guard let start = line.timestampSeconds else {
                ends[index] = 0
                continue
            }
            let next = lines.dropFirst(index + 1).first { candidate in
                guard let candidateStart = candidate.timestampSeconds else { return false }
                return candidateStart > start
            }?.timestampSeconds
            if let next {
                ends[index] = next
            } else {
                let words = line.text?.split(whereSeparator: \.isWhitespace).count ?? 0
                ends[index] = start + max(2.0, Double(max(words, 1)) / 3.0)
            }
        }
        return ends
    }

    private static func formatClock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let hours = (total / 3_600) % 24
        let minutes = (total % 3_600) / 60
        let remaining = total % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, remaining)
    }

    /// Removes the transcript copies kept beside the library for one meeting, or for all of them.
    static func removeBackups(meetingID: Int64?, supportDirectory: URL) throws {
        let prefix = "transcript-backup-" + (meetingID.map { "\($0)-" } ?? "")
        guard FileManager.default.fileExists(atPath: supportDirectory.path) else { return }
        for url in try FileManager.default.contentsOfDirectory(at: supportDirectory, includingPropertiesForKeys: nil)
            where url.lastPathComponent.hasPrefix(prefix) && url.pathExtension == "txt" {
            try FileManager.default.removeItem(at: url)
        }
    }

    private static func writeBackup(
        transcript: String,
        meetingID: Int64,
        supportDirectory: URL
    ) throws -> URL {
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = formatter.string(from: Date())
        var url = supportDirectory
            .appendingPathComponent("transcript-backup-\(meetingID)-before-bleed-\(stamp).txt")
        var suffix = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = supportDirectory
                .appendingPathComponent("transcript-backup-\(meetingID)-before-bleed-\(stamp)-\(suffix).txt")
            suffix += 1
        }
        try transcript.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private static func defaultRecordingPass(
        recordingURL: URL,
        meeting: MeetingRecord,
        threshold: Double,
        supportDirectory: URL
    ) async throws -> RecordingPass {
        let config = ConfigStore(supportDirectory: supportDirectory).load()
        guard let backend = BackendOption.resolve(
            backend: config.meetingTranscriptionBackend,
            model: config.meetingTranscriptionModel
        ), backend.supportsMeetingTranscription, backend.isDownloaded else {
            throw MeetingTranscriptRepairError.transcriptionUnavailable(
                "No downloaded meeting transcription model is available."
            )
        }
        let coordinator = TranscriptionCoordinator()
        do {
            try await coordinator.preloadRequired(
                backend: backend,
                enablePostProcessor: false,
                includeMeetingHelpers: false,
                meetingHelperTrigger: .retranscription,
                appleSpeechLanguage: config.resolvedAppleSpeechLanguage
            )
            await coordinator.preloadDiarizer(trigger: .retranscription)
            var bleedFilter = BleedFilterConfiguration.default
            bleedFilter.overlapThreshold = threshold
            let diarization = MeetingMicDiarizationResolution.resolve(
                storedToggle: config.diarizeMicrophoneAudio,
                captureMode: meeting.captureMode ?? .call
            )
            let outcome = try await StereoRecordingFullPass.run(
                transcribe: { channel in
                    try await coordinator.transcribeRecordedAudio(
                        at: recordingURL,
                        backend: backend,
                        channel: channel,
                        cohereLanguage: config.resolvedCohereLanguage,
                        bodhanLanguage: config.resolvedBodhanLanguage,
                        bodhanOutputMode: config.resolvedBodhanOutputMode,
                        whisperLanguage: config.resolvedWhisperLanguage,
                        qwen3AsrLanguage: config.resolvedQwen3AsrLanguage,
                        parakeetLanguage: config.resolvedParakeetLanguage,
                        appleSpeechLanguage: config.resolvedAppleSpeechLanguage
                    )
                },
                diarize: { channel in
                    try await coordinator.diarizeRecordedAudioWithPrints(
                        at: recordingURL,
                        channel: channel
                    )
                },
                diarizeMicrophone: diarization.diarizeMicrophone,
                bleedFilter: bleedFilter,
                meetingStart: AudioFileImportController.importedTranscriptTimelineStart()
            )
            return RecordingPass(transcript: outcome.transcript, routes: outcome.routes)
        } catch let error as MeetingTranscriptRepairError {
            throw error
        } catch {
            throw MeetingTranscriptRepairError.transcriptionUnavailable(error.localizedDescription)
        }
    }
}
