// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Split Service
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import CoreMedia
import Darwin
import Foundation
import TranscriberCore
import SQLite3

// MARK: - 2. SPLIT REQUEST
public struct MeetingSplitRequest: Equatable, Codable, Sendable {
    public var cuts: [TimeInterval]
    public var detectSilence: Bool
    public var minSilence: TimeInterval
    public var apply: Bool
    public var force: Bool

    public init(
        cuts: [TimeInterval] = [],
        detectSilence: Bool = false,
        minSilence: TimeInterval = 90,
        apply: Bool = false,
        force: Bool = false
    ) {
        self.cuts = cuts
        self.detectSilence = detectSilence
        self.minSilence = minSilence
        self.apply = apply
        self.force = force
    }
}

// MARK: - 3. SPLIT SEGMENT
public struct MeetingSplitSegment: Equatable, Codable, Sendable {
    public let index: Int
    public let start: TimeInterval
    public let end: TimeInterval
    public let title: String
    public let transcript: String
    public let lineCount: Int
    public var micAudioPath: String?
    public var systemAudioPath: String?
    public var savedRecordingPath: String?
    public var meetingID: Int64?

    public var duration: TimeInterval { max(0, end - start) }
}

// MARK: - 4. SPLIT PLAN
public struct MeetingSplitPlan: Equatable, Codable, Sendable {
    public let meetingID: Int64
    public let title: String
    public let startTime: Date
    public let originalDuration: TimeInterval
    public let sourceFile: String
    public let cuts: [TimeInterval]
    public let segments: [MeetingSplitSegment]
    public let totalLineCount: Int
    public let keptLineCount: Int
    public let movedLineCount: Int
    public let estimatedBytes: Int64

    public var segmentCount: Int { segments.count }
}

// MARK: - 5. SPLIT ERROR
public enum MeetingSplitError: Error, LocalizedError, Equatable {
    case meetingNotFound(Int64)
    case liveRecording(Int64)
    case missingFile(String)
    case singleLineTranscript(Int)
    case unreadableTimes
    case resumedMeeting
    case splitRunning
    case alreadySplit([TimeInterval])
    case resumedSinceSplit
    case noCuts
    case invalidCut(TimeInterval, TimeInterval)
    case unsafeCut(TimeInterval, TimeInterval, TimeInterval)
    case audioNotWritten(String, String)
    case writeFailed(String)

    public var errorDescription: String? {
        switch self {
        case .meetingNotFound(let id):
            return "No meeting exists with id \(id)."
        case .liveRecording:
            return "The meeting is still being recorded or transcribed, so its recording cannot be split or put back together."
        case .missingFile(let path):
            return "The stored recording is missing at \(path)."
        case .singleLineTranscript(let count):
            return "The transcript has \(count) line, so the split would move no speech."
        case .unreadableTimes:
            return "The times in this transcript do not match its recording, so its lines cannot be divided."
        case .resumedMeeting:
            return "This meeting was resumed. Its recording holds one session and its transcript holds all of them, so a cut would pair text with the wrong audio."
        case .splitRunning:
            return "Another split of this meeting is still running."
        case .alreadySplit(let cuts):
            return "This meeting was already split at \(cuts.map(MeetingSplitService.clockString).joined(separator: ", "))."
        case .resumedSinceSplit:
            return "A part was resumed after the split, so undo would lose the resumed session."
        case .noCuts:
            return "No cut was proposed for this recording."
        case .invalidCut(let cut, let duration):
            return "The cut at \(MeetingSplitService.clockString(cut)) is outside the recording of \(MeetingSplitService.clockString(duration))."
        case .unsafeCut(let cut, let side, let duration):
            return "The cut at \(MeetingSplitService.clockString(cut)) leaves \(MeetingSplitService.clockString(side)) on one side of a \(MeetingSplitService.clockString(duration)) recording."
        case .audioNotWritten(let name, let reason):
            return "The audio of a part could not be written to \(name): \(reason)"
        case .writeFailed(let detail):
            return "The split could not be saved: \(detail)"
        }
    }

    public var fix: String {
        switch self {
        case .meetingNotFound:
            return "Choose a meeting that is still in your library, then try again."
        case .liveRecording:
            return "Stop the recording or let it finish first, then try again."
        case .missingFile:
            return "Restore the saved recording or choose a meeting that still has its audio."
        case .singleLineTranscript:
            return "A split needs at least two transcript lines so a later meeting has speech."
        case .unreadableTimes:
            return "Transcribe the meeting again from its recording, then split it."
        case .resumedMeeting:
            return "The meeting stays as it is. Start a new recording instead of resuming when the parts have to become separate meetings."
        case .splitRunning:
            return "Wait until it is done, then try again."
        case .alreadySplit:
            return "Undo that split first to choose other cuts. A later part can be split by itself."
        case .resumedSinceSplit:
            return "The parts stay as they are."
        case .noCuts:
            return "No long silent gap was found, so the meeting stays as one recording."
        case .invalidCut:
            return "Each cut needs to fall between the start and the end of the recording."
        case .unsafeCut:
            return "Each side of a cut needs at least 60 seconds of recording."
        case .audioNotWritten:
            return "The meeting stays whole. Make sure the disk has room for a copy of the recording, then try again."
        case .writeFailed:
            return "Close \(AppIdentity.displayName), make sure the app can write to its library folder, and try the split again."
        }
    }

    /// The command line keeps its flags and commands in the fix sentence.
    public var cliFix: String {
        switch self {
        case .meetingNotFound:
            return "Run `transcriber-cli meetings list` to find a valid meeting id."
        case .liveRecording:
            return "Stop the recording or let it finish first, then run the split again."
        case .missingFile:
            return "Restore the saved recording to that path or choose a meeting that still has its audio."
        case .singleLineTranscript:
            return "A split needs at least two transcript lines to move one to a later segment."
        case .unreadableTimes:
            return "Transcribe the meeting again from its recording in \(AppIdentity.displayName), then run the split again."
        case .resumedMeeting:
            return "Choose a meeting that was recorded in one session."
        case .splitRunning:
            return "Wait until it is done, then run the command again."
        case .alreadySplit:
            return "Choose Split recording on the meeting in \(AppIdentity.displayName) to undo that split first, or split a later part by its own id."
        case .resumedSinceSplit:
            return "The parts stay as they are."
        case .noCuts:
            return "Pass --at with one or more HH:mm:ss cuts, or lower --min-silence for --detect-silence."
        case .invalidCut:
            return "Pass each cut between 00:00:00 and the end of the recording."
        case .unsafeCut:
            return "Move the cut so both sides are at least 60 seconds, or pass --force."
        case .audioNotWritten:
            return "The meeting stays whole. Make sure the disk has room for a copy of the recording, then run the command again."
        case .writeFailed:
            return "Close \(AppIdentity.displayName), copy the database named above, and run the split again."
        }
    }

    public var errorDescriptionWithFix: String {
        "\(errorDescription ?? "") \(fix)"
    }
}

// MARK: - 6. SPLIT RESULT
public struct MeetingSplitResult: Equatable, Codable, Sendable {
    public let dryRun: Bool
    public let changed: Bool
    public let plan: MeetingSplitPlan
    public let backupPath: String?
    public let undoPath: String?
    public let segmentMeetingIDs: [Int64]

    public var summaryMessage: String {
        // A plan that is not saved names no meetings yet.
        let action = changed ? "Split" : (segmentMeetingIDs.isEmpty ? "Dry run" : "Already split")
        return "\(action): \(plan.segmentCount) meetings, kept \(plan.keptLineCount) lines, moved \(plan.movedLineCount) lines."
    }
}

// MARK: - 7. AUDIO SLICING
public protocol MeetingAudioSlicing {
    func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws
}

public struct AVFoundationMeetingAudioSlicer: MeetingAudioSlicing {
    public init() {}

    /// Writes WAV to a `.wav` name and M4A to any other. The system refuses M4A under a name such as
    /// `.mp3`, so `MeetingSplitService.partPath` gives every other part the `.m4a` extension.
    public func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }
        let asset = AVURLAsset(url: sourceURL)
        let isWAV = destinationURL.pathExtension.lowercased() == "wav"
        let preset = isWAV ? AVAssetExportPresetPassthrough : AVAssetExportPresetAppleM4A
        guard let session = AVAssetExportSession(asset: asset, presetName: preset) else {
            throw MeetingSplitError.audioNotWritten(
                destinationURL.lastPathComponent, "The recording cannot be read as audio."
            )
        }
        session.outputURL = destinationURL
        session.outputFileType = isWAV ? .wav : .m4a
        session.timeRange = CMTimeRange(
            start: CMTime(seconds: start, preferredTimescale: 600),
            duration: CMTime(seconds: max(0, end - start), preferredTimescale: 600)
        )
        let semaphore = DispatchSemaphore(value: 0)
        session.exportAsynchronously { semaphore.signal() }
        semaphore.wait()
        guard session.status == .completed else {
            throw MeetingSplitError.audioNotWritten(
                destinationURL.lastPathComponent, session.error?.localizedDescription ?? "The export stopped."
            )
        }
    }
}

// MARK: - 8. SPLIT UNDO RECORD
private struct MeetingSplitUndoRecord: Codable {
    let meetingID: Int64
    let plan: MeetingSplitPlan
    let backupPath: String?
    let segmentMeetingIDs: [Int64]
    let originalTitle: String
    let originalStartTime: String
    let originalDuration: TimeInterval
    let originalTranscript: String
    let originalFormattedNotes: String
    let originalManualNotes: String
    let originalMicPath: String?
    let originalSystemPath: String?
    let originalSavedPath: String?
    /// Nil in the record of a split that an earlier version made.
    let originalSpeakers: MeetingSplitSpeakers?
    /// Missing in a record of an earlier build, whose meetings had no stored pauses.
    let originalPauses: MeetingPauses?

    /// Every audio file this split made or replaced.
    var audioPaths: [String] {
        [originalMicPath, originalSystemPath, originalSavedPath, backupPath].compactMap { $0 }
            + plan.segments.flatMap { [$0.micAudioPath, $0.systemAudioPath, $0.savedRecordingPath].compactMap { $0 } }
    }
}

// MARK: - 9. MEETING SPLIT SERVICE
public struct MeetingSplitService {
    let store: DictationStore
    let fileManager: FileManager
    let slicer: MeetingAudioSlicing
    let scanner: MeetingSilenceScanner
    let now: () -> Date

    public init(
        store: DictationStore,
        fileManager: FileManager = .default,
        slicer: MeetingAudioSlicing = AVFoundationMeetingAudioSlicer(),
        scanner: MeetingSilenceScanner = MeetingSilenceScanner(),
        now: @escaping () -> Date = { Date() }
    ) {
        self.store = store
        self.fileManager = fileManager
        self.slicer = slicer
        self.scanner = scanner
        self.now = now
    }

    func undoURL(meetingID: Int64) -> URL {
        store.meetingSplitUndoURL(meetingID: meetingID)
    }

    public func plan(meetingID: Int64, request: MeetingSplitRequest) throws -> MeetingSplitPlan {
        guard let meeting = try store.meeting(id: meetingID) else {
            throw MeetingSplitError.meetingNotFound(meetingID)
        }
        // A pass that is still transcribing writes the whole transcript back when it ends.
        if meeting.status == .recording || meeting.status == .processing {
            throw MeetingSplitError.liveRecording(meetingID)
        }
        let paths = [meeting.savedRecordingPath, meeting.micAudioPath, meeting.systemAudioPath].compactMap { $0 }
        guard let firstPath = paths.first, fileManager.fileExists(atPath: firstPath) else {
            throw MeetingSplitError.missingFile(paths.first ?? meeting.savedRecordingPath ?? meeting.micAudioPath ?? meeting.systemAudioPath ?? "")
        }
        for path in paths where !fileManager.fileExists(atPath: path) {
            throw MeetingSplitError.missingFile(path)
        }
        let primaryURL = URL(fileURLWithPath: firstPath)
        let lines = meeting.rawTranscript
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard lines.count > 1 else {
            throw MeetingSplitError.singleLineTranscript(lines.count)
        }
        guard try store.recordingHoldsTranscript(of: meeting) else {
            throw MeetingSplitError.resumedMeeting
        }
        guard let startDate = MeetingHistoryDateParser().date(meeting.startTime) else {
            throw MeetingSplitError.unreadableTimes
        }
        // The stored duration includes pauses, the audio does not, and the cuts are made in the audio.
        let audioDuration = paths.compactMap { MeetingSilenceScanner.duration(of: URL(fileURLWithPath: $0)) }.min()
        // It can also go on after the last line of a recovered meeting, and that part has no other copy.
        let duration = audioDuration ?? max(meeting.durationSeconds, 0)
        let cuts: [TimeInterval]
        if !request.cuts.isEmpty {
            cuts = try Self.validatedCuts(request.cuts, duration: duration)
        } else if request.detectSilence {
            let scan = try scanner.scan(
                url: primaryURL,
                minimumSilence: request.minSilence,
                minimumSegment: request.force ? 0 : nil
            )
            cuts = scan.cuts
        } else {
            cuts = []
        }
        guard !cuts.isEmpty else { throw MeetingSplitError.noCuts }
        if !request.force {
            var previous: TimeInterval = 0
            for cut in cuts {
                let left = cut - previous
                let right = duration - cut
                if left < 60 || right < 60 {
                    throw MeetingSplitError.unsafeCut(cut, min(left, right), duration)
                }
                previous = cut
            }
        }
        let bounds = [0] + cuts + [duration]
        var segments: [MeetingSplitSegment] = []
        for index in 0..<(bounds.count - 1) {
            let start = bounds[index]
            let end = bounds[index + 1]
            segments.append(MeetingSplitSegment(
                index: index,
                start: start,
                end: end,
                title: index == 0 ? meeting.title : "\(meeting.title) (\(index + 1))",
                transcript: "",
                lineCount: 0,
                micAudioPath: nil,
                systemAudioPath: nil,
                savedRecordingPath: nil
            ))
        }
        // The lines have to fit the audio that is cut, so its measured length decides.
        guard TranscriptTimeBase.fitsRecording(meeting, start: startDate, recordedLength: duration) else {
            throw MeetingSplitError.unreadableTimes
        }
        let fromZero = TranscriptTimeBase.countsFromZero(meeting, start: startDate, recordedLength: duration)
        let startSecond = TranscriptTimeBase.secondOfDay(startDate)
        var buckets = Array(repeating: [String](), count: segments.count)
        var target = 0
        for line in lines {
            // A line without a time belongs to the line above it.
            if let stamp = TranscriptTimeBase.seconds(ofLine: line.trimmingCharacters(in: .whitespaces)) {
                // The cuts are places in the recording. A line carries its time on the clock, unless its
                // text counts from the start of the recording and is such a place already.
                let offset = fromZero
                    ? TimeInterval(stamp)
                    : meeting.pauses.recordedSeconds(forClock: TranscriptTimeBase.clockSeconds(of: stamp, since: startSecond), from: startDate)
                target = segments.lastIndex { $0.start <= offset } ?? 0
            }
            buckets[target].append(line)
        }
        var totalBytes: Int64 = 0
        for path in paths {
            if let attributes = try? fileManager.attributesOfItem(atPath: path),
               let size = attributes[.size] as? NSNumber {
                totalBytes += size.int64Value
            }
        }
        let lineCounts = buckets.map(\.count)
        let built = segments.enumerated().map { index, segment in
            MeetingSplitSegment(
                index: segment.index,
                start: segment.start,
                end: segment.end,
                title: segment.title,
                // Every part has its own recording, so text that counts from zero does so in each one.
                transcript: fromZero
                    ? TranscriptTimeBase.counting(buckets[index].joined(separator: "\n"), from: segment.start)
                    : buckets[index].joined(separator: "\n"),
                lineCount: lineCounts[index],
                micAudioPath: meeting.micAudioPath == nil ? nil : Self.partPath(meeting.micAudioPath!, index: index),
                systemAudioPath: meeting.systemAudioPath == nil ? nil : Self.partPath(meeting.systemAudioPath!, index: index),
                savedRecordingPath: meeting.savedRecordingPath == nil ? nil : Self.partPath(meeting.savedRecordingPath!, index: index),
                meetingID: index == 0 ? meeting.id : nil
            )
        }
        let kept = lineCounts.first ?? 0
        return MeetingSplitPlan(
            meetingID: meeting.id,
            title: meeting.title,
            startTime: startDate,
            originalDuration: duration,
            sourceFile: firstPath,
            cuts: cuts,
            segments: built,
            totalLineCount: lines.count,
            keptLineCount: kept,
            movedLineCount: lines.count - kept,
            estimatedBytes: totalBytes
        )
    }

    public func run(meetingID: Int64, request: MeetingSplitRequest) throws -> MeetingSplitResult {
        guard request.apply else {
            if let record = try savedSplit(meetingID: meetingID) { return try repeated(record, request: request) }
            return MeetingSplitResult(
                dryRun: true,
                changed: false,
                plan: try plan(meetingID: meetingID, request: request),
                backupPath: nil,
                undoPath: nil,
                segmentMeetingIDs: []
            )
        }
        return try withLock(meetingID: meetingID) { try apply(meetingID: meetingID, request: request) }
    }

    /// The cuts of the split this meeting is the first part of, or nil when it was never split.
    public func savedCuts(meetingID: Int64) throws -> [TimeInterval]? {
        try savedSplit(meetingID: meetingID)?.plan.cuts
    }

    /// A record without its split comes from a run that ended before the commit. The next record replaces it.
    private func savedSplit(meetingID: Int64) throws -> MeetingSplitUndoRecord? {
        guard let record = loadUndoRecord(meetingID: meetingID),
              try withDatabase({ try Self.splitWasSaved(record, db: $0) }) else { return nil }
        return record
    }

    /// Answers the same request again with the split it made. Other cuts are refused, because one
    /// record holds one split: a second one on top would lose the way back to the first.
    private func repeated(_ record: MeetingSplitUndoRecord, request: MeetingSplitRequest) throws -> MeetingSplitResult {
        var cuts = request.cuts.sorted()
        if cuts.isEmpty, request.detectSilence {
            // The silence was found in the whole recording, and the row names only its first part now.
            let whole = [record.plan.sourceFile, record.backupPath].compactMap { $0 }
                .first { fileManager.fileExists(atPath: $0) }
            cuts = whole.flatMap {
                try? scanner.scan(
                    url: URL(fileURLWithPath: $0),
                    minimumSilence: request.minSilence,
                    minimumSegment: request.force ? 0 : nil
                ).cuts
            } ?? []
        }
        // The plan prints whole seconds, so a cut copied from it still counts as the same one.
        guard cuts.count == record.plan.cuts.count,
              zip(cuts, record.plan.cuts).allSatisfy({ abs($0 - $1) < 1 }) else {
            throw MeetingSplitError.alreadySplit(record.plan.cuts)
        }
        return MeetingSplitResult(
            dryRun: !request.apply,
            changed: false,
            plan: record.plan,
            backupPath: record.backupPath,
            undoPath: undoURL(meetingID: record.meetingID).path,
            segmentMeetingIDs: record.segmentMeetingIDs
        )
    }

    /// Lets one run at a time divide or restore a meeting, in the app and on the command line alike.
    /// Two runs use the same part, backup and record names. The system drops the lock when a process ends.
    private func withLock<T>(meetingID: Int64, _ body: () throws -> T) throws -> T {
        let path = store.resolvedDatabaseURL.deletingLastPathComponent()
            .appendingPathComponent("meeting-split-\(meetingID).lock").path
        let descriptor = open(path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else {
            throw MeetingSplitError.writeFailed("The lock file of the split cannot be opened.")
        }
        defer { close(descriptor) }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            throw errno == EWOULDBLOCK
                ? MeetingSplitError.splitRunning
                : MeetingSplitError.writeFailed("The meeting cannot be locked for the split.")
        }
        // A run that just ended removed the file this one opened, so the lock guards nothing.
        var held = stat()
        var named = stat()
        guard fstat(descriptor, &held) == 0, lstat(path, &named) == 0, held.st_ino == named.st_ino else {
            throw MeetingSplitError.splitRunning
        }
        defer { unlink(path) }
        return try body()
    }

    private func apply(meetingID: Int64, request: MeetingSplitRequest) throws -> MeetingSplitResult {
        if let record = try savedSplit(meetingID: meetingID) { return try repeated(record, request: request) }
        // Read before the plan, so an edit made after this point is seen as a change when the parts are saved.
        guard let meeting = try store.meeting(id: meetingID) else {
            throw MeetingSplitError.meetingNotFound(meetingID)
        }
        let plan = try plan(meetingID: meetingID, request: request)
        let backupPath = try backup(plan: plan)
        var createdFiles: [URL] = []
        do {
            let segments = try slice(plan: plan, meeting: meeting, createdFiles: &createdFiles)
            let undoPath = undoURL(meetingID: plan.meetingID)
            let ids = try persist(plan: plan, segments: segments, original: meeting) { ids, speakers in
                let record = MeetingSplitUndoRecord(
                    meetingID: plan.meetingID,
                    plan: plan,
                    backupPath: backupPath,
                    segmentMeetingIDs: ids,
                    originalTitle: meeting.title,
                    originalStartTime: meeting.startTime,
                    originalDuration: meeting.durationSeconds,
                    originalTranscript: meeting.rawTranscript,
                    originalFormattedNotes: meeting.formattedNotes,
                    originalManualNotes: meeting.manualNotes,
                    originalMicPath: meeting.micAudioPath,
                    originalSystemPath: meeting.systemAudioPath,
                    originalSavedPath: meeting.savedRecordingPath,
                    originalSpeakers: speakers,
                    originalPauses: meeting.pauses
                )
                try JSONEncoder().encode(record).write(to: undoPath, options: .atomic)
            }
            return MeetingSplitResult(
                dryRun: false,
                changed: true,
                plan: plan,
                backupPath: backupPath,
                undoPath: undoPath.path,
                segmentMeetingIDs: ids
            )
        } catch {
            removeUnnamedFiles(createdFiles.map(\.path))
            if let backupPath { try? fileManager.removeItem(atPath: backupPath) }
            throw error
        }
    }

    private func backup(plan: MeetingSplitPlan) throws -> String? {
        let source = URL(fileURLWithPath: plan.sourceFile)
        let backupName = "\(source.deletingPathExtension().lastPathComponent).split-backup.\(source.pathExtension)"
        let backupURL = source.deletingLastPathComponent().appendingPathComponent(backupName)
        try refuseNamed(backupURL)
        if fileManager.fileExists(atPath: backupURL.path) {
            try fileManager.removeItem(at: backupURL)
        }
        try fileManager.copyItem(at: source, to: backupURL)
        return backupURL.path
    }

    private func slice(
        plan: MeetingSplitPlan,
        meeting: MeetingRecord,
        createdFiles: inout [URL]
    ) throws -> [MeetingSplitSegment] {
        let routes: [(path: String?, keyPath: WritableKeyPath<MeetingSplitSegment, String?>)] = [
            (meeting.micAudioPath, \.micAudioPath),
            (meeting.systemAudioPath, \.systemAudioPath),
            (meeting.savedRecordingPath, \.savedRecordingPath)
        ]
        var segments = plan.segments
        for segmentIndex in segments.indices {
            for (path, keyPath) in routes {
                guard let path else { continue }
                let source = URL(fileURLWithPath: path)
                let destination = URL(fileURLWithPath: Self.partPath(path, index: segments[segmentIndex].index))
                try refuseNamed(destination)
                // Listed first, so a slice that fails halfway is removed as well.
                createdFiles.append(destination)
                try slicer.slice(
                    sourceURL: source,
                    destinationURL: destination,
                    start: segments[segmentIndex].start,
                    end: segments[segmentIndex].end
                )
                segments[segmentIndex][keyPath: keyPath] = destination.path
            }
        }
        return segments
    }

    /// Writes every part in one transaction. `recordUndo` runs just before the commit, so the
    /// library never holds a split without the record that reverts it, and a record that cannot
    /// be written leaves the meeting whole.
    private func persist(
        plan: MeetingSplitPlan,
        segments: [MeetingSplitSegment],
        original: MeetingRecord,
        recordUndo: ([Int64], MeetingSplitSpeakers) throws -> Void
    ) throws -> [Int64] {
        let dbURL = store.resolvedDatabaseURL
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed(dbURL.lastPathComponent)
        }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 5_000)
        guard sqlite3_exec(db, "PRAGMA foreign_keys=ON", nil, nil, nil) == SQLITE_OK,
              sqlite3_exec(db, "BEGIN IMMEDIATE", nil, nil, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed("Could not begin the split transaction.")
        }
        var wroteUndoRecord = false
        do {
            let iso = ISO8601DateFormatter()
            var ids: [Int64] = []
            // Cutting the audio can take minutes. The title and notes are left to whoever edited
            // them meanwhile, and a transcript that changed or a deleted meeting stops the split.
            let updateSQL = """
            UPDATE meetings
            SET end_time = ?, duration_seconds = ?, raw_transcript = ?, word_count = ?,
                mic_audio_path = ?, system_audio_path = ?, saved_recording_path = ?,
                meeting_status = 'completed', updated_at = ?, sync_dirty = 1, meeting_pauses = ?
            WHERE id = ? AND deleted_at IS NULL AND raw_transcript = ?
              AND meeting_status NOT IN ('recording', 'processing')
            """
            let insertSQL = """
            INSERT INTO meetings
            (title, calendar_event_id, start_time, end_time, duration_seconds, raw_transcript,
             formatted_notes, manual_notes, word_count, folder_id, mic_audio_path, system_audio_path,
             saved_recording_path, meeting_status, source, selected_template_id, selected_template_name,
             selected_template_kind, selected_template_prompt, capture_mode, updated_at, sync_dirty,
             selected_template_skeleton, transcription_model, meeting_pauses)
            VALUES (?, ?, ?, ?, ?, ?, '', '', ?, ?, ?, ?, ?, 'completed', ?, ?, ?, ?, ?, ?, ?, 1, ?,
                    (SELECT transcription_model FROM meetings WHERE id = \(original.id)), ?)
            """
            for (index, segment) in segments.enumerated() {
                // The lines keep their clock times, so a part begins at the clock time of its cut.
                let startDate = original.pauses.clockDate(recorded: segment.start, from: plan.startTime)
                let endDate = original.pauses.clockEnd(recorded: segment.end, from: plan.startTime)
                let pauses = original.pauses.part(from: segment.start, to: segment.end, meetingStart: plan.startTime)
                let startString = iso.string(from: startDate)
                let endString = iso.string(from: endDate)
                let wordCount = Self.wordCount(segment.transcript)
                let timestamp = now().timeIntervalSince1970
                if index == 0 {
                    var statement: OpaquePointer?
                    guard sqlite3_prepare_v2(db, updateSQL, -1, &statement, nil) == SQLITE_OK else {
                        throw MeetingSplitError.writeFailed("Could not update the first segment.")
                    }
                    defer { sqlite3_finalize(statement) }
                    SQLiteText.bind(endString, at: 1, in: statement)
                    sqlite3_bind_double(statement, 2, segment.duration)
                    SQLiteText.bind(segment.transcript, at: 3, in: statement)
                    sqlite3_bind_int(statement, 4, Int32(wordCount + Self.wordCount(original.manualNotes)))
                    Self.bindOptional(segment.micAudioPath, at: 5, statement: statement)
                    Self.bindOptional(segment.systemAudioPath, at: 6, statement: statement)
                    Self.bindOptional(segment.savedRecordingPath, at: 7, statement: statement)
                    sqlite3_bind_double(statement, 8, timestamp)
                    Self.bindOptional(pauses.json, at: 9, statement: statement)
                    sqlite3_bind_int64(statement, 10, original.id)
                    SQLiteText.bind(original.rawTranscript, at: 11, in: statement)
                    guard sqlite3_step(statement) == SQLITE_DONE else {
                        throw MeetingSplitError.writeFailed("Could not update the first segment.")
                    }
                    guard sqlite3_changes(db) == 1 else {
                        throw MeetingSplitError.writeFailed("The meeting changed while its audio was being cut.")
                    }
                    // The copy that a recovery put into the notes goes along, or it would look like an edit.
                    let stored = try Self.rows("SELECT COALESCE(formatted_notes, '') FROM meetings WHERE id = \(original.id)", db: db)
                    if let notes = stored.first?.first.flatMap({
                        MeetingRecord.recoveredNotes($0, of: original.rawTranscript, following: segment.transcript)
                    }) { try Self.replaceNotes(notes, meetingID: original.id, db: db) }
                    ids.append(original.id)
                } else {
                    var statement: OpaquePointer?
                    guard sqlite3_prepare_v2(db, insertSQL, -1, &statement, nil) == SQLITE_OK else {
                        throw MeetingSplitError.writeFailed("Could not insert a split segment.")
                    }
                    defer { sqlite3_finalize(statement) }
                    SQLiteText.bind(segment.title, at: 1, in: statement)
                    Self.bindOptional(original.calendarEventID, at: 2, statement: statement)
                    SQLiteText.bind(startString, at: 3, in: statement)
                    SQLiteText.bind(endString, at: 4, in: statement)
                    sqlite3_bind_double(statement, 5, segment.duration)
                    SQLiteText.bind(segment.transcript, at: 6, in: statement)
                    sqlite3_bind_int(statement, 7, Int32(wordCount))
                    if let folderID = original.folderID {
                        sqlite3_bind_int64(statement, 8, folderID)
                    } else {
                        sqlite3_bind_null(statement, 8)
                    }
                    Self.bindOptional(segment.micAudioPath, at: 9, statement: statement)
                    Self.bindOptional(segment.systemAudioPath, at: 10, statement: statement)
                    Self.bindOptional(segment.savedRecordingPath, at: 11, statement: statement)
                    SQLiteText.bind(original.source.rawValue, at: 12, in: statement)
                    Self.bindOptional(original.selectedTemplateID, at: 13, statement: statement)
                    Self.bindOptional(original.selectedTemplateName, at: 14, statement: statement)
                    Self.bindOptional(original.selectedTemplateKind?.rawValue, at: 15, statement: statement)
                    Self.bindOptional(original.selectedTemplatePrompt, at: 16, statement: statement)
                    Self.bindOptional(original.captureMode?.rawValue, at: 17, statement: statement)
                    sqlite3_bind_double(statement, 18, timestamp)
                    Self.bindOptional(original.selectedTemplateSkeleton, at: 19, statement: statement)
                    Self.bindOptional(pauses.json, at: 20, statement: statement)
                    guard sqlite3_step(statement) == SQLITE_DONE else {
                        throw MeetingSplitError.writeFailed("Could not insert a split segment.")
                    }
                    let partID = sqlite3_last_insert_rowid(db)
                    try Self.copyPeople(from: original.id, to: partID, transcript: segment.transcript, db: db)
                    ids.append(partID)
                }
            }
            // Each part file holds the whole text of its row. The place of the original recording stays for undo.
            for (partID, segment) in zip(ids, segments) {
                guard let path = segment.savedRecordingPath else { continue }
                let place = RecordedSession.count(in: segment.transcript) == 0 ? "NULL, 0" : "0, 1"
                try Self.write(
                    "INSERT OR REPLACE INTO meeting_recording_text (meeting_id, path, session, session_count) VALUES (?1, ?2, \(place))",
                    meetingID: partID, path: path, db: db
                )
            }
            try recordUndo(ids, store.splitSpeakers(meetingID: original.id, db: db))
            wroteUndoRecord = true
            guard sqlite3_exec(db, "COMMIT", nil, nil, nil) == SQLITE_OK else {
                throw MeetingSplitError.writeFailed("Could not commit the split transaction.")
            }
            return ids
        } catch {
            sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
            if wroteUndoRecord { try? fileManager.removeItem(at: undoURL(meetingID: original.id)) }
            throw error
        }
    }

    /// A later part keeps the people of the meeting, and for the speakers it quotes their names and
    /// the people the user rejected. Without the rejections the review would propose those again.
    /// Voice prints stay with the original row, so one voice sample never counts twice.
    private static func copyPeople(from originalID: Int64, to partID: Int64, transcript: String, db: OpaquePointer?) throws {
        let statements = [
            """
            INSERT INTO meeting_participants
              (meeting_id, participant_identifier, display_name, email_address, insertion_order, source, is_suppressed, person_id)
            SELECT ?1, participant_identifier, display_name, email_address, insertion_order, source, is_suppressed, person_id
            FROM meeting_participants WHERE meeting_id = ?2 AND ?3 IS NOT NULL
            """,
            """
            INSERT INTO meeting_speaker_assignments
              (meeting_id, route, speaker_label, person_id, score, source, state, locked, batch_id, created_at, updated_at)
            SELECT ?1, route, speaker_label, person_id, score, source, state, locked, batch_id, created_at, updated_at
            FROM meeting_speaker_assignments
            WHERE meeting_id = ?2 AND instr(?3, '] ' || speaker_label || ':') > 0
            """,
            """
            INSERT INTO meeting_speaker_rejections (meeting_id, route, speaker_label, person_id, created_at)
            SELECT ?1, route, speaker_label, person_id, created_at
            FROM meeting_speaker_rejections
            WHERE meeting_id = ?2 AND instr(?3, '] ' || speaker_label || ':') > 0
            """
        ]
        for sql in statements {
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
                throw MeetingSplitError.writeFailed("Could not copy the people of a split segment.")
            }
            defer { sqlite3_finalize(statement) }
            sqlite3_bind_int64(statement, 1, partID)
            sqlite3_bind_int64(statement, 2, originalID)
            SQLiteText.bind(transcript, at: 3, in: statement)
            guard sqlite3_step(statement) == SQLITE_DONE else {
                throw MeetingSplitError.writeFailed("Could not copy the people of a split segment.")
            }
        }
    }

    /// Reverts the last applied split for a meeting from its undo record, restoring the
    /// original row and removing the later segment rows and their sliced part files.
    /// The split never touched the title and notes, so undo keeps them as they are now. The notes and
    /// the summary written in a later part move under its title at the end of the restored meeting, and
    /// the speaker names and people of a later part move with them.
    public func undo(meetingID: Int64) throws -> Bool {
        guard loadUndoRecord(meetingID: meetingID) != nil else { return false }
        return try withLock(meetingID: meetingID) { try restore(meetingID: meetingID) }
    }

    private func restore(meetingID: Int64) throws -> Bool {
        guard let record = try savedSplit(meetingID: meetingID) else { return false }
        // Each inner undo below commits on its own, so a refusal has to come before the first one.
        try withDatabase { try refuseUnsafeUndo(of: record, db: $0) }
        // A later part that was split again is made whole first. Its own parts would otherwise stay in
        // the library beside the restored meeting, with an undo record nothing reads any more.
        for index in record.segmentMeetingIDs.indices.dropFirst() {
            let id = record.segmentMeetingIDs[index]
            if try withDatabase({ try Self.isPart(index, of: record, db: $0) }) { _ = try undo(meetingID: id) }
        }
        let dbURL = store.resolvedDatabaseURL
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed(dbURL.lastPathComponent)
        }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 5_000)
        guard sqlite3_exec(db, "PRAGMA foreign_keys=ON", nil, nil, nil) == SQLITE_OK,
              sqlite3_exec(db, "BEGIN IMMEDIATE", nil, nil, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed("Could not begin the split undo transaction.")
        }
        do {
            let textSQL = """
            SELECT COALESCE(title, ''), COALESCE(manual_notes, ''), COALESCE(formatted_notes, ''),
              COALESCE(raw_transcript, '')
            FROM meetings WHERE deleted_at IS NULL AND id =
            """
            guard try Self.splitWasSaved(record, db: db),
                  let current = try Self.rows("\(textSQL) \(meetingID)", db: db).first else {
                sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
                return false
            }
            try refuseUnsafeUndo(of: record, db: db)
            // A part the user deleted stays the tombstone it is.
            var manualNotes = current[1]
            var laterNotes: [(notes: String, title: String)] = []
            var transcripts = [0: current[3]]
            var later: [MeetingSplitPart] = []
            for index in record.segmentMeetingIDs.indices where index > 0 {
                let id = record.segmentMeetingIDs[index]
                guard try Self.isPart(index, of: record, db: db),
                      let part = try Self.rows("\(textSQL) \(id)", db: db).first else { continue }
                transcripts[index] = part[3]
                later.append(MeetingSplitPart(
                    meetingID: id,
                    keptLabels: Self.keptSpeakerLabels(from: record.plan.segments[index].transcript, to: part[3])
                ))
                manualNotes = Self.appending(part[1], title: part[0], to: manualNotes)
                // What the app wrote in place of a summary goes with the part. Text a person changed in it stays.
                if !MeetingRecord.isUntouchedStandIn(part[2], manualNotes: part[1],
                                                     transcripts: [part[3], record.plan.segments[index].transcript]) {
                    laterNotes.append((notes: part[2], title: part[0]))
                }
            }
            let transcript = Self.restoredTranscript(of: record, stored: transcripts)
            let ownNotes = MeetingRecord.recoveredNotes(current[2], of: current[3], following: transcript) ?? current[2]
            let formattedNotes = laterNotes.reduce(ownNotes) { Self.appending($1.notes, title: $1.title, to: $0) }
            let iso = ISO8601DateFormatter()
            let pauses = record.originalPauses ?? MeetingPauses()
            let endString = iso.string(from: pauses.clockEnd(recorded: record.originalDuration, from: record.plan.startTime))
            let updateSQL = """
            UPDATE meetings
            SET start_time = ?, end_time = ?, duration_seconds = ?, raw_transcript = ?, word_count = ?,
                mic_audio_path = ?, system_audio_path = ?, saved_recording_path = ?,
                meeting_status = 'completed', updated_at = ?, sync_dirty = 1,
                manual_notes = ?, formatted_notes = ?, meeting_pauses = ?
            WHERE id = ? AND deleted_at IS NULL
            """
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(db, updateSQL, -1, &statement, nil) == SQLITE_OK else {
                throw MeetingSplitError.writeFailed("Could not restore the original meeting.")
            }
            defer { sqlite3_finalize(statement) }
            SQLiteText.bind(record.originalStartTime, at: 1, in: statement)
            SQLiteText.bind(endString, at: 2, in: statement)
            sqlite3_bind_double(statement, 3, record.originalDuration)
            SQLiteText.bind(transcript, at: 4, in: statement)
            sqlite3_bind_int(statement, 5, Int32(Self.wordCount(transcript) + Self.wordCount(manualNotes)))
            Self.bindOptional(record.originalMicPath, at: 6, statement: statement)
            Self.bindOptional(record.originalSystemPath, at: 7, statement: statement)
            Self.bindOptional(record.originalSavedPath, at: 8, statement: statement)
            sqlite3_bind_double(statement, 9, now().timeIntervalSince1970)
            SQLiteText.bind(manualNotes, at: 10, in: statement)
            SQLiteText.bind(formattedNotes, at: 11, in: statement)
            Self.bindOptional(pauses.json, at: 12, statement: statement)
            sqlite3_bind_int64(statement, 13, meetingID)
            guard sqlite3_step(statement) == SQLITE_DONE, sqlite3_changes(db) == 1 else {
                throw MeetingSplitError.writeFailed("Could not restore the original meeting.")
            }
            // Only a recording that held the whole transcript is split, so it holds the text again.
            if let path = record.originalSavedPath {
                try Self.write(
                    "UPDATE meeting_recording_text SET session = 0, session_count = 1 WHERE meeting_id = ?1 AND path = ?2",
                    meetingID: meetingID, path: path, db: db
                )
            }
            for (segmentID, segment) in zip(record.segmentMeetingIDs, record.plan.segments) {
                guard let path = segment.savedRecordingPath else { continue }
                try Self.write(
                    "DELETE FROM meeting_recording_text WHERE meeting_id = ?1 AND path = ?2",
                    meetingID: segmentID, path: path, db: db
                )
            }
            try store.joinSplitSpeakers(
                first: MeetingSplitPart(
                    meetingID: meetingID,
                    keptLabels: Self.keptSpeakerLabels(from: record.plan.segments[0].transcript, to: current[3])
                ),
                later: later,
                saved: record.originalSpeakers,
                db: db
            )
            for segmentID in later.map(\.meetingID) {
                var deleteStatement: OpaquePointer?
                guard sqlite3_prepare_v2(db, "DELETE FROM meetings WHERE id = ?", -1, &deleteStatement, nil) == SQLITE_OK else {
                    throw MeetingSplitError.writeFailed("Could not remove a split segment.")
                }
                defer { sqlite3_finalize(deleteStatement) }
                sqlite3_bind_int64(deleteStatement, 1, segmentID)
                guard sqlite3_step(deleteStatement) == SQLITE_DONE else {
                    throw MeetingSplitError.writeFailed("Could not remove a split segment.")
                }
            }
            guard sqlite3_exec(db, "COMMIT", nil, nil, nil) == SQLITE_OK else {
                throw MeetingSplitError.writeFailed("Could not commit the split undo transaction.")
            }
        } catch {
            sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
            throw error
        }
        SpeakerNameChanges.post()
        removeUnnamedFiles(record.plan.segments.flatMap { segment in
            [segment.micAudioPath, segment.systemAudioPath, segment.savedRecordingPath].compactMap { $0 }
        })
        // Only the record names the copy, so it stays while the copy does: deleting the meeting
        // later reads it to remove that audio.
        if settleBackup(of: record) { try? fileManager.removeItem(at: undoURL(meetingID: meetingID)) }
        return true
    }

    /// The transcript undo puts back: the one before the split, or the parts in order once one of them was
    /// edited. A part that was deleted or emptied counts with the lines the split gave it, and so does a
    /// part that was transcribed again with other speaker numbers or times, because the names of the
    /// whole meeting belong to the old ones.
    /// - Parameter stored: The text of each part that is still in the library, by its place in the plan.
    private static func restoredTranscript(of record: MeetingSplitUndoRecord, stored: [Int: String]) -> String {
        func times(_ text: String) -> Set<Int> {
            Set(text.components(separatedBy: "\n").compactMap { TranscriptTimeBase.seconds(ofLine: $0) })
        }
        let segments = record.plan.segments
        let edited = stored.filter { index, text in
            guard segments.indices.contains(index), !text.isEmpty else { return false }
            let split = segments[index].transcript
            guard text != split, keptSpeakerLabels(from: split, to: text) == nil else { return false }
            let (before, after) = (times(split), times(text))
            return before.isEmpty || after.isEmpty || !before.isDisjoint(with: after)
        }
        guard !edited.isEmpty else { return record.originalTranscript }
        // The lines of a later part were counted from its own audio when the text counted from zero.
        let original = Set(record.originalTranscript.components(separatedBy: "\n"))
        let countsFromPart = !segments.allSatisfy { segment in
            segment.transcript.isEmpty || segment.transcript.components(separatedBy: "\n").allSatisfy(original.contains)
        }
        return segments.indices.map { index in
            let text = edited[index] ?? segments[index].transcript
            return countsFromPart ? TranscriptTimeBase.counting(text, from: -segments[index].start.rounded(.up)) : text
        }
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    }

    /// Undo replaces the transcript of the first part and removes the later ones. A pass or a recording
    /// that still runs would write into them when it ends, and a session that was added since the split
    /// stands nowhere else. The parts of a later part that was split again are looked at as well.
    private func refuseUnsafeUndo(of record: MeetingSplitUndoRecord, db: OpaquePointer?) throws {
        for (index, id) in record.segmentMeetingIDs.enumerated() {
            guard try index == 0 || Self.isPart(index, of: record, db: db),
                  let part = try Self.rows(
                    """
                    SELECT meeting_status, COALESCE(raw_transcript, ''), COALESCE(saved_recording_path, ''),
                      (SELECT COUNT(*) FROM meeting_session_recordings WHERE meeting_id = meetings.id)
                    FROM meetings WHERE deleted_at IS NULL AND id = \(id)
                    """,
                    db: db
                  ).first else { continue }
            // A later part goes with its row, and only that row names the other recordings.
            guard index == 0 || part[3] == "0" else { throw MeetingSplitError.resumedSinceSplit }
            if index > 0, let inner = loadUndoRecord(meetingID: id), try Self.splitWasSaved(inner, db: db) {
                try refuseUnsafeUndo(of: inner, db: db)
                continue
            }
            guard part[0] != MeetingStatus.recording.rawValue, part[0] != MeetingStatus.processing.rawValue else {
                throw MeetingSplitError.liveRecording(id)
            }
            // A resumed session without text leaves no mark in the transcript, but the row names its audio.
            guard TranscriptTimeBase.sessions(of: part[1]).count == 1,
                  part[2].isEmpty || part[2] == record.plan.segments[index].savedRecordingPath else {
                throw MeetingSplitError.resumedSinceSplit
            }
        }
    }

    /// The speaker numbers of a part that still mean the voices they had at the split, or nil when no
    /// number changed hands. A new pass can give other numbers on the same clock while one dominant
    /// speaker keeps most lines of the part, so each number is judged by its own lines. It keeps its
    /// voice when more lines stayed with it than came to it, and more than went to another speaker. A
    /// line that left the text says nothing, because an edit or a repair of the text removes lines too.
    static func keptSpeakerLabels(from old: String, to new: String) -> Set<String>? {
        func times(_ transcript: String) -> [String: Set<String>] {
            var times: [String: Set<String>] = [:]
            for line in transcript.components(separatedBy: "\n") {
                guard line.hasPrefix("["), let label = line.range(of: "] "),
                      let end = line.range(of: ": ", range: label.upperBound..<line.endIndex) else { continue }
                times[String(line[label.upperBound..<end.lowerBound]), default: []].insert(String(line[..<label.lowerBound]))
            }
            return times
        }
        let before = times(old)
        let after = times(new)
        // A label such as "You" names no numbered voice, so only the numbers are judged.
        let was = Set(before.keys).subtracting(SpeakerVoiceprintMatcher.reservedLabels)
        let now = Set(after.keys).subtracting(SpeakerVoiceprintMatcher.reservedLabels)
        guard !now.isEmpty else { return was.isEmpty ? nil : [] }
        var kept: Set<String> = []
        var hasMoved = false
        for label in was.union(now) {
            let earlier = before[label] ?? []
            let current = after[label] ?? []
            let stayed = earlier.intersection(current).count
            let came = current.count - stayed
            let went = earlier.subtracting(current).filter { time in after.values.contains { $0.contains(time) } }.count
            if stayed > max(came, went) {
                kept.insert(label)
            } else if came + went > 0 {
                hasMoved = true
            }
        }
        return hasMoved ? kept : nil
    }

    /// Removes the copy of the recording, or puts it back when the original is gone. True when no copy is left.
    private func settleBackup(of record: MeetingSplitUndoRecord) -> Bool {
        guard let backupPath = record.backupPath else { return true }
        if fileManager.fileExists(atPath: record.plan.sourceFile) {
            removeUnnamedFiles([backupPath])
        } else {
            try? fileManager.moveItem(atPath: backupPath, toPath: record.plan.sourceFile)
        }
        return !fileManager.fileExists(atPath: backupPath)
    }

    private static func appending(_ notes: String, title: String, to existing: String) -> String {
        guard !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return existing }
        let section = "## \(title)\n\n\(notes)"
        return existing.isEmpty ? section : "\(existing)\n\n\(section)"
    }

    // MARK: - 9.1 WHAT THE LIBRARY HOLDS

    /// A run that ended between its record and its commit leaves a record whose split does not exist.
    private static func splitWasSaved(_ record: MeetingSplitUndoRecord, db: OpaquePointer?) throws -> Bool {
        try record.segmentMeetingIDs.indices.contains { try isPart($0, of: record, db: db) }
    }

    /// Tells whether the row is still the part the record names. The id alone proves nothing: SQLite
    /// gives the ids of a split that was never committed to the next meetings.
    private static func isPart(_ index: Int, of record: MeetingSplitUndoRecord, db: OpaquePointer?) throws -> Bool {
        let segment = record.plan.segments[index]
        // The first part starts when the whole meeting did. A later one is known by its start as
        // well, so it is still found after its audio was removed. A resume moves the part's recording
        // beside the new one, so the part is found by that recording too.
        let start = index == 0
            ? nil
            : ISO8601DateFormatter().string(from: (record.originalPauses ?? MeetingPauses())
                .clockDate(recorded: segment.start, from: record.plan.startTime))
        return try !rows(
            """
            SELECT id FROM meetings WHERE id = \(record.segmentMeetingIDs[index])
              AND (mic_audio_path = ?1 OR system_audio_path = ?2 OR saved_recording_path = ?3 OR start_time = ?4
                   OR EXISTS (SELECT 1 FROM meeting_session_recordings
                              WHERE meeting_id = meetings.id AND path = ?3))
            """,
            [segment.micAudioPath, segment.systemAudioPath, segment.savedRecordingPath, start],
            db: db
        ).isEmpty
    }

    /// Tells whether a meeting names this file, also in other letter case or through a link. The
    /// file system of a Mac opens the same file for both, so equal text is not enough.
    private static func isNamed(_ path: String, db: OpaquePointer?) throws -> Bool {
        let file = fileIdentity(path)
        return try rows(
            """
            SELECT mic_audio_path FROM meetings WHERE mic_audio_path IS NOT NULL
            UNION SELECT system_audio_path FROM meetings WHERE system_audio_path IS NOT NULL
            UNION SELECT saved_recording_path FROM meetings WHERE saved_recording_path IS NOT NULL
            UNION SELECT path FROM meeting_session_recordings
            """,
            db: db
        ).contains { row in
            row[0].caseInsensitiveCompare(path) == .orderedSame || (file != nil && fileIdentity(row[0]) == file)
        }
    }

    /// The volume and number of an existing file, the same for every path that opens it.
    private static func fileIdentity(_ path: String) -> [UInt64]? {
        var info = stat()
        guard stat(path, &info) == 0 else { return nil }
        return [UInt64(bitPattern: Int64(info.st_dev)), UInt64(info.st_ino)]
    }

    private func refuseNamed(_ url: URL) throws {
        guard try withDatabase({ try !Self.isNamed(url.path, db: $0) }) else {
            throw MeetingSplitError.writeFailed("Another meeting already uses \(url.lastPathComponent).")
        }
    }

    /// Removes split files, but never one a meeting names, nor any when the library cannot be asked.
    private func removeUnnamedFiles(_ paths: [String]) {
        for path in paths where (try? withDatabase { try Self.isNamed(path, db: $0) }) == false {
            try? fileManager.removeItem(atPath: path)
        }
    }

    private func withDatabase<T>(_ body: (OpaquePointer?) throws -> T) throws -> T {
        let url = store.resolvedDatabaseURL
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed(url.lastPathComponent)
        }
        sqlite3_busy_timeout(db, 5_000)
        return try body(db)
    }

    private static func rows(_ sql: String, _ values: [String?] = [], db: OpaquePointer?) throws -> [[String]] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed("The library cannot be read.")
        }
        defer { sqlite3_finalize(statement) }
        for (index, value) in values.enumerated() {
            if let value {
                SQLiteText.bind(value, at: Int32(index + 1), in: statement)
            } else {
                sqlite3_bind_null(statement, Int32(index + 1))
            }
        }
        var found: [[String]] = []
        var status = sqlite3_step(statement)
        while status == SQLITE_ROW {
            found.append((0..<sqlite3_column_count(statement)).map { column in
                sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
            })
            status = sqlite3_step(statement)
        }
        guard status == SQLITE_DONE else { throw MeetingSplitError.writeFailed("The library cannot be read.") }
        return found
    }

    /// Removes what a split left beside the library once none of its meetings is left: the undo record
    /// with the full transcript and notes, the backup copy and the original recording. While one part
    /// is still in the library everything stays, because only the record names the original recording.
    public func removeUndoRecordsWithoutMeetings() throws {
        let folder = store.resolvedDatabaseURL.deletingLastPathComponent()
        let prefix = "meeting-split-undo-"
        let urls = try fileManager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix(prefix) && $0.pathExtension == "json" }
        var finished: [(url: URL, record: MeetingSplitUndoRecord?)] = []
        var inUse: Set<String> = []
        for url in urls {
            // A record that cannot be read still holds private text, so its name decides.
            guard let id = Int64(url.deletingPathExtension().lastPathComponent.dropFirst(prefix.count)) else { continue }
            let record = loadUndoRecord(at: url)
            let parts = record?.segmentMeetingIDs ?? []
            if try ([id] + parts).contains(where: { try store.meeting(id: $0) != nil }) {
                inUse.formUnion((record?.audioPaths ?? []).map(Self.standardizedPath))
            } else {
                finished.append((url: url, record: record))
            }
        }
        guard !finished.isEmpty else { return }
        for meeting in try store.recentMeetings(limit: nil) {
            inUse.formUnion([meeting.savedRecordingPath, meeting.micAudioPath, meeting.systemAudioPath]
                .compactMap { $0 }.map(Self.standardizedPath))
        }
        inUse.formUnion(try store.allSessionRecordings().map { Self.standardizedPath($0.path) })
        var firstError: Error?
        for (url, record) in finished {
            do {
                for path in record?.audioPaths ?? [] where !inUse.contains(Self.standardizedPath(path)) {
                    guard fileManager.fileExists(atPath: path) else { continue }
                    try fileManager.removeItem(atPath: path)
                }
                // Last, so a file that could not be removed is tried again after the next delete.
                try fileManager.removeItem(at: url)
            } catch {
                firstError = firstError ?? error
            }
        }
        if let firstError { throw firstError }
    }

    private static func standardizedPath(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.path
    }

    private func loadUndoRecord(meetingID: Int64) -> MeetingSplitUndoRecord? {
        loadUndoRecord(at: undoURL(meetingID: meetingID))
    }

    private func loadUndoRecord(at url: URL) -> MeetingSplitUndoRecord? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(MeetingSplitUndoRecord.self, from: data)
    }

    static func validatedCuts(_ cuts: [TimeInterval], duration: TimeInterval) throws -> [TimeInterval] {
        let sorted = cuts.sorted()
        var previous: TimeInterval = 0
        var result: [TimeInterval] = []
        for cut in sorted {
            guard cut > 0, cut < duration else {
                throw MeetingSplitError.invalidCut(cut, duration)
            }
            guard cut > previous else {
                throw MeetingSplitError.invalidCut(cut, duration)
            }
            result.append(cut)
            previous = cut
        }
        return result
    }

    public static func clockString(_ seconds: TimeInterval) -> String {
        // A value no clock can show, such as an endless one, must not end the program.
        let total = max(0, Int(exactly: seconds.rounded(.down)) ?? 0)
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }

    /// Reads `HH:mm` or `HH:mm:ss` as seconds. Only digits count, so a word that Swift reads as a number,
    /// such as `inf` or `1e30`, is no time, and neither is a value above one day.
    public static func parseClock(_ value: String) -> TimeInterval? {
        let parts = value.trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false)
        let numbers = parts.compactMap { part in
            part.allSatisfy { $0.isASCII && $0.isNumber } && part.count <= 5 ? Int(part) : nil
        }
        guard numbers.count == parts.count, (2...3).contains(numbers.count) else { return nil }
        let seconds = numbers[0] * 3_600 + numbers[1] * 60 + (numbers.count == 3 ? numbers[2] : 0)
        return seconds <= 86_400 ? TimeInterval(seconds) : nil
    }

    /// The name of a part beside its source. The slicer writes M4A for everything that is not WAV, and
    /// the name has to say so.
    static func partPath(_ path: String, index: Int) -> String {
        let url = URL(fileURLWithPath: path)
        let directory = url.deletingLastPathComponent()
        let base = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension.lowercased() == "wav" ? url.pathExtension : "m4a"
        return directory.appendingPathComponent("\(base)-part\(index + 1).\(ext)").path
    }

    private static func write(_ sql: String, meetingID: Int64, path: String, db: OpaquePointer?) throws {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed("Could not note the recording of a segment.")
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_int64(statement, 1, meetingID)
        bindOptional(path, at: 2, statement: statement)
        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw MeetingSplitError.writeFailed("Could not note the recording of a segment.")
        }
    }

    private static func replaceNotes(_ notes: String, meetingID: Int64, db: OpaquePointer?) throws {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "UPDATE meetings SET formatted_notes = ? WHERE id = ?", -1, &statement, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed("Could not update the notes of the first segment.")
        }
        defer { sqlite3_finalize(statement) }
        SQLiteText.bind(notes, at: 1, in: statement)
        sqlite3_bind_int64(statement, 2, meetingID)
        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw MeetingSplitError.writeFailed("Could not update the notes of the first segment.")
        }
    }

    private static func bindOptional(_ value: String?, at index: Int32, statement: OpaquePointer?) {
        if let value {
            SQLiteText.bind(value, at: index, in: statement)
        } else {
            sqlite3_bind_null(statement, index)
        }
    }

    private static func wordCount(_ text: String) -> Int {
        text.split { $0.isWhitespace }.count
    }
}
