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

    public static func repair(
        store: DictationStore,
        meetingID: Int64,
        request: MeetingTranscriptRepairRequest,
        supportDirectory: URL,
        recordingTranscript: (@Sendable (URL) async throws -> String)? = nil
    ) async throws -> MeetingTranscriptRepairResult {
        try await repair(
            store: store,
            meetingID: meetingID,
            request: request,
            supportDirectory: supportDirectory,
            recordingTranscript: recordingTranscript,
            beforeCommit: nil
        )
    }

    static func repair(
        store: DictationStore,
        meetingID: Int64,
        request: MeetingTranscriptRepairRequest,
        supportDirectory: URL,
        recordingTranscript: (@Sendable (URL) async throws -> String)?,
        beforeCommit: (() throws -> Void)?
    ) async throws -> MeetingTranscriptRepairResult {
        guard (0.4...0.9).contains(request.threshold) else {
            throw MeetingTranscriptRepairError.invalidThreshold(request.threshold)
        }
        guard let meeting = try store.meeting(id: meetingID) else {
            throw MeetingTranscriptRepairError.meetingNotFound(meetingID)
        }
        let original = meeting.rawTranscript
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MeetingTranscriptRepairError.emptyTranscript
        }

        let counts: Counts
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
            let fresh: String
            if let recordingTranscript {
                fresh = try await recordingTranscript(recordingURL)
            } else {
                fresh = try await defaultRecordingTranscript(
                    recordingURL: recordingURL,
                    meeting: meeting,
                    threshold: request.threshold,
                    supportDirectory: supportDirectory
                )
            }
            let trimmed = fresh.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                throw MeetingTranscriptRepairError.emptyTranscript
            }
            counts = recordingCounts(original: original, replacement: trimmed)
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
                undo: "Nothing was written. Run again with --apply to rewrite the transcript."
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
            try store.updateRawTranscript(id: meetingID, text: counts.transcript, expected: original)
        } catch let error as DictationStoreError {
            try? FileManager.default.removeItem(at: backupURL)
            switch error {
            case .staleTranscript:
                throw MeetingTranscriptRepairError.staleTranscript
            case .meetingNotFound:
                throw MeetingTranscriptRepairError.meetingNotFound(meetingID)
            default:
                throw error
            }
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
            undo: "Undo: restore \(backupURL.path) as the meeting transcript."
        )
    }

    private static func filterTranscript(_ transcript: String, threshold: Double) -> Counts {
        let parsed = parseLines(transcript)
        let ends = lineEndTimes(parsed)

        var systemSegments: [SpeechSegment] = []
        var micLabels: [String] = []
        var micEntriesByLabel: [String: [(lineIndex: Int, segment: SpeechSegment)]] = [:]
        var micLineIndices: [Int] = []

        for (index, line) in parsed.enumerated() {
            guard line.isTimedLine,
                  let start = line.timestampSeconds,
                  let label = line.label,
                  let text = line.text else { continue }
            let segment = SpeechSegment(start: start, end: ends[index], text: text)
            if line.isMic {
                micLineIndices.append(index)
                if micEntriesByLabel[label] == nil {
                    micLabels.append(label)
                }
                micEntriesByLabel[label, default: []].append((index, segment))
            } else {
                systemSegments.append(segment)
            }
        }

        var configuration = BleedFilterConfiguration.default
        configuration.overlapThreshold = threshold
        var droppedSentences = 0
        var droppedWords = 0
        var droppedCharacters = 0
        var keptByLine: [Int: [(segment: SpeechSegment, label: String)]] = [:]

        for label in micLabels {
            let entries = micEntriesByLabel[label] ?? []
            let result = MicrophoneBleedFilter.filter(
                micTurns: entries.map(\.segment),
                systemSegments: systemSegments,
                configuration: configuration
            )
            droppedSentences += result.droppedSentences
            droppedWords += result.droppedWords
            droppedCharacters += result.droppedCharacters
            for kept in result.micTurns {
                let owner = entries.first { entry in
                    kept.start >= entry.segment.start - 0.0001
                        && kept.start < max(entry.segment.end, entry.segment.start + 0.001)
                } ?? entries.first { $0.segment.text == kept.text }
                if let owner {
                    keptByLine[owner.lineIndex, default: []].append((kept, label))
                }
            }
        }

        var output: [String] = []
        for (index, line) in parsed.enumerated() {
            if line.isMic && line.isTimedLine {
                let pieces = (keptByLine[index] ?? []).sorted { $0.segment.start < $1.segment.start }
                for piece in pieces {
                    output.append("[\(formatClock(piece.segment.start))] \(piece.label): \(piece.segment.text)")
                }
            } else {
                output.append(line.raw)
            }
        }

        let totalMicLines = micLineIndices.count
        let keptMicLines = keptByLine.keys.filter { micLineIndices.contains($0) }.count
        return Counts(
            transcript: output.joined(separator: "\n"),
            keptMicLines: keptMicLines,
            droppedLines: max(0, totalMicLines - keptMicLines),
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

    private static func defaultRecordingTranscript(
        recordingURL: URL,
        meeting: MeetingRecord,
        threshold: Double,
        supportDirectory: URL
    ) async throws -> String {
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
            return outcome.transcript
        } catch let error as MeetingTranscriptRepairError {
            throw error
        } catch {
            throw MeetingTranscriptRepairError.transcriptionUnavailable(error.localizedDescription)
        }
    }
}
