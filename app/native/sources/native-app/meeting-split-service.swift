// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Split Service
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import CoreMedia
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
    case noCuts
    case invalidCut(TimeInterval, TimeInterval)
    case unsafeCut(TimeInterval, TimeInterval, TimeInterval)
    case writeFailed(String)

    public var errorDescription: String? {
        switch self {
        case .meetingNotFound(let id):
            return "No meeting exists with id \(id)."
        case .liveRecording:
            return "The meeting is still recording, so it cannot be split."
        case .missingFile(let path):
            return "The stored recording is missing at \(path)."
        case .singleLineTranscript(let count):
            return "The transcript has \(count) line, so the split would move no speech."
        case .noCuts:
            return "No cut was proposed for this recording."
        case .invalidCut(let cut, let duration):
            return "The cut at \(MeetingSplitService.clockString(cut)) is outside the recording of \(MeetingSplitService.clockString(duration))."
        case .unsafeCut(let cut, let side, let duration):
            return "The cut at \(MeetingSplitService.clockString(cut)) leaves \(MeetingSplitService.clockString(side)) on one side of a \(MeetingSplitService.clockString(duration)) recording."
        case .writeFailed(let detail):
            return "The split could not be saved: \(detail)"
        }
    }

    public var fix: String {
        switch self {
        case .meetingNotFound:
            return "Choose a meeting that is still in your library, then try again."
        case .liveRecording:
            return "Stop the recording first, then split it again."
        case .missingFile:
            return "Restore the saved recording or choose a meeting that still has its audio."
        case .singleLineTranscript:
            return "A split needs at least two transcript lines so a later meeting has speech."
        case .noCuts:
            return "No long silent gap was found, so the meeting stays as one recording."
        case .invalidCut:
            return "Each cut needs to fall between the start and the end of the recording."
        case .unsafeCut:
            return "Each side of a cut needs at least 60 seconds of recording."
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
            return "Stop the recording first, then run the split again."
        case .missingFile:
            return "Restore the saved recording to that path or choose a meeting that still has its audio."
        case .singleLineTranscript:
            return "A split needs at least two transcript lines to move one to a later segment."
        case .noCuts:
            return "Pass --at with one or more HH:mm:ss cuts, or lower --min-silence for --detect-silence."
        case .invalidCut:
            return "Pass each cut between 00:00:00 and the end of the recording."
        case .unsafeCut:
            return "Move the cut so both sides are at least 60 seconds, or pass --force."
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
        let action = dryRun ? "Dry run" : (changed ? "Split" : "Already split")
        return "\(action): \(plan.segmentCount) meetings, kept \(plan.keptLineCount) lines, moved \(plan.movedLineCount) lines."
    }
}

// MARK: - 7. AUDIO SLICING
public protocol MeetingAudioSlicing {
    func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws
}

public struct AVFoundationMeetingAudioSlicer: MeetingAudioSlicing {
    public init() {}

    public func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }
        let asset = AVURLAsset(url: sourceURL)
        let isWAV = destinationURL.pathExtension.lowercased() == "wav"
        let preset = isWAV ? AVAssetExportPresetPassthrough : AVAssetExportPresetAppleM4A
        guard let session = AVAssetExportSession(asset: asset, presetName: preset) else {
            throw MeetingSplitError.missingFile(sourceURL.path)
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
            throw MeetingSplitError.missingFile(destinationURL.path)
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
        store.resolvedDatabaseURL.deletingLastPathComponent()
            .appendingPathComponent("meeting-split-undo-\(meetingID).json")
    }

    public func plan(meetingID: Int64, request: MeetingSplitRequest) throws -> MeetingSplitPlan {
        guard let meeting = try store.meeting(id: meetingID) else {
            throw MeetingSplitError.meetingNotFound(meetingID)
        }
        if meeting.status == .recording {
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
        let startDate = Self.parseISO(meeting.startTime) ?? now()
        let duration = meeting.durationSeconds > 0 ? meeting.durationSeconds : 0
        let cuts: [TimeInterval]
        if !request.cuts.isEmpty {
            cuts = try Self.validatedCuts(request.cuts, duration: duration)
        } else if request.detectSilence {
            let scan = try scanner.scan(url: primaryURL, minimumSilence: request.minSilence)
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
        let startSeconds = Self.secondsSinceMidnight(of: startDate)
        var buckets = Array(repeating: [String](), count: segments.count)
        for line in lines {
            let relative = Self.relativeSeconds(of: line, startSeconds: startSeconds)
            var target = segments.count - 1
            for (index, segment) in segments.enumerated() {
                if let relative, relative >= segment.start && relative < segment.end {
                    target = index
                    break
                }
                if let relative, relative == segment.end, index == segments.count - 1,
                   relative <= segment.end { target = index; break }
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
                transcript: buckets[index].joined(separator: "\n"),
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
        if request.apply, let existing = loadUndoRecord(meetingID: meetingID) {
            return MeetingSplitResult(
                dryRun: false,
                changed: false,
                plan: existing.plan,
                backupPath: existing.backupPath,
                undoPath: undoURL(meetingID: meetingID).path,
                segmentMeetingIDs: existing.segmentMeetingIDs
            )
        }
        let plan = try plan(meetingID: meetingID, request: request)
        if !request.apply {
            return MeetingSplitResult(
                dryRun: true,
                changed: false,
                plan: plan,
                backupPath: nil,
                undoPath: nil,
                segmentMeetingIDs: []
            )
        }
        guard let meeting = try store.meeting(id: plan.meetingID) else {
            throw MeetingSplitError.meetingNotFound(plan.meetingID)
        }
        let backupPath = try backup(plan: plan)
        var createdFiles: [URL] = []
        do {
            let segments = try slice(plan: plan, meeting: meeting, createdFiles: &createdFiles)
            let ids = try persist(plan: plan, segments: segments, original: meeting)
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
                originalSavedPath: meeting.savedRecordingPath
            )
            let undoPath = undoURL(meetingID: plan.meetingID)
            let data = try JSONEncoder().encode(record)
            try data.write(to: undoPath, options: .atomic)
            return MeetingSplitResult(
                dryRun: false,
                changed: true,
                plan: plan,
                backupPath: backupPath,
                undoPath: undoPath.path,
                segmentMeetingIDs: ids
            )
        } catch {
            for url in createdFiles { try? fileManager.removeItem(at: url) }
            if let backupPath { try? fileManager.removeItem(atPath: backupPath) }
            throw error
        }
    }

    private func backup(plan: MeetingSplitPlan) throws -> String? {
        let source = URL(fileURLWithPath: plan.sourceFile)
        let backupName = "\(source.deletingPathExtension().lastPathComponent).split-backup.\(source.pathExtension)"
        let backupURL = source.deletingLastPathComponent().appendingPathComponent(backupName)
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
                try slicer.slice(
                    sourceURL: source,
                    destinationURL: destination,
                    start: segments[segmentIndex].start,
                    end: segments[segmentIndex].end
                )
                createdFiles.append(destination)
                segments[segmentIndex][keyPath: keyPath] = destination.path
            }
        }
        return segments
    }

    private func persist(
        plan: MeetingSplitPlan,
        segments: [MeetingSplitSegment],
        original: MeetingRecord
    ) throws -> [Int64] {
        let dbURL = store.resolvedDatabaseURL
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed(dbURL.lastPathComponent)
        }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 5_000)
        guard sqlite3_exec(db, "BEGIN IMMEDIATE", nil, nil, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed("Could not begin the split transaction.")
        }
        do {
            let iso = ISO8601DateFormatter()
            var ids: [Int64] = []
            let updateSQL = """
            UPDATE meetings
            SET title = ?, end_time = ?, duration_seconds = ?, raw_transcript = ?, word_count = ?,
                mic_audio_path = ?, system_audio_path = ?, saved_recording_path = ?,
                meeting_status = 'completed', updated_at = ?, sync_dirty = 1
            WHERE id = ?
            """
            let insertSQL = """
            INSERT INTO meetings
            (title, calendar_event_id, start_time, end_time, duration_seconds, raw_transcript,
             formatted_notes, manual_notes, word_count, folder_id, mic_audio_path, system_audio_path,
             saved_recording_path, meeting_status, source, selected_template_id, selected_template_name,
             selected_template_kind, selected_template_prompt, capture_mode, updated_at, sync_dirty)
            VALUES (?, ?, ?, ?, ?, ?, '', '', ?, ?, ?, ?, ?, 'completed', ?, ?, ?, ?, ?, ?, ?, 1)
            """
            for (index, segment) in segments.enumerated() {
                let startDate = plan.startTime.addingTimeInterval(segment.start)
                let endDate = plan.startTime.addingTimeInterval(segment.end)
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
                    sqlite3_bind_text(statement, 1, (segment.title as NSString).utf8String, -1, nil)
                    sqlite3_bind_text(statement, 2, (endString as NSString).utf8String, -1, nil)
                    sqlite3_bind_double(statement, 3, segment.duration)
                    sqlite3_bind_text(statement, 4, (segment.transcript as NSString).utf8String, -1, nil)
                    sqlite3_bind_int(statement, 5, Int32(wordCount))
                    Self.bindOptional(segment.micAudioPath, at: 6, statement: statement)
                    Self.bindOptional(segment.systemAudioPath, at: 7, statement: statement)
                    Self.bindOptional(segment.savedRecordingPath, at: 8, statement: statement)
                    sqlite3_bind_double(statement, 9, timestamp)
                    sqlite3_bind_int64(statement, 10, original.id)
                    guard sqlite3_step(statement) == SQLITE_DONE else {
                        throw MeetingSplitError.writeFailed("Could not update the first segment.")
                    }
                    ids.append(original.id)
                } else {
                    var statement: OpaquePointer?
                    guard sqlite3_prepare_v2(db, insertSQL, -1, &statement, nil) == SQLITE_OK else {
                        throw MeetingSplitError.writeFailed("Could not insert a split segment.")
                    }
                    defer { sqlite3_finalize(statement) }
                    sqlite3_bind_text(statement, 1, (segment.title as NSString).utf8String, -1, nil)
                    Self.bindOptional(original.calendarEventID, at: 2, statement: statement)
                    sqlite3_bind_text(statement, 3, (startString as NSString).utf8String, -1, nil)
                    sqlite3_bind_text(statement, 4, (endString as NSString).utf8String, -1, nil)
                    sqlite3_bind_double(statement, 5, segment.duration)
                    sqlite3_bind_text(statement, 6, (segment.transcript as NSString).utf8String, -1, nil)
                    sqlite3_bind_int(statement, 7, Int32(wordCount))
                    if let folderID = original.folderID {
                        sqlite3_bind_int64(statement, 8, folderID)
                    } else {
                        sqlite3_bind_null(statement, 8)
                    }
                    Self.bindOptional(segment.micAudioPath, at: 9, statement: statement)
                    Self.bindOptional(segment.systemAudioPath, at: 10, statement: statement)
                    Self.bindOptional(segment.savedRecordingPath, at: 11, statement: statement)
                    sqlite3_bind_text(statement, 12, (original.source.rawValue as NSString).utf8String, -1, nil)
                    Self.bindOptional(original.selectedTemplateID, at: 13, statement: statement)
                    Self.bindOptional(original.selectedTemplateName, at: 14, statement: statement)
                    Self.bindOptional(original.selectedTemplateKind?.rawValue, at: 15, statement: statement)
                    Self.bindOptional(original.selectedTemplatePrompt, at: 16, statement: statement)
                    Self.bindOptional(original.captureMode?.rawValue, at: 17, statement: statement)
                    sqlite3_bind_double(statement, 18, timestamp)
                    guard sqlite3_step(statement) == SQLITE_DONE else {
                        throw MeetingSplitError.writeFailed("Could not insert a split segment.")
                    }
                    ids.append(sqlite3_last_insert_rowid(db))
                }
            }
            guard sqlite3_exec(db, "COMMIT", nil, nil, nil) == SQLITE_OK else {
                throw MeetingSplitError.writeFailed("Could not commit the split transaction.")
            }
            return ids
        } catch {
            sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
            throw error
        }
    }

    /// Reverts the last applied split for a meeting from its undo record, restoring the
    /// original row and removing the later segment rows and their sliced part files.
    public func undo(meetingID: Int64) throws -> Bool {
        guard let record = loadUndoRecord(meetingID: meetingID) else { return false }
        let dbURL = store.resolvedDatabaseURL
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed(dbURL.lastPathComponent)
        }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 5_000)
        guard sqlite3_exec(db, "BEGIN IMMEDIATE", nil, nil, nil) == SQLITE_OK else {
            throw MeetingSplitError.writeFailed("Could not begin the split undo transaction.")
        }
        do {
            let iso = ISO8601DateFormatter()
            let startDate = Self.parseISO(record.originalStartTime) ?? record.plan.startTime
            let endString = iso.string(from: startDate.addingTimeInterval(record.originalDuration))
            let updateSQL = """
            UPDATE meetings
            SET title = ?, start_time = ?, end_time = ?, duration_seconds = ?, raw_transcript = ?,
                formatted_notes = ?, manual_notes = ?, word_count = ?,
                mic_audio_path = ?, system_audio_path = ?, saved_recording_path = ?,
                meeting_status = 'completed', updated_at = ?, sync_dirty = 1
            WHERE id = ?
            """
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(db, updateSQL, -1, &statement, nil) == SQLITE_OK else {
                throw MeetingSplitError.writeFailed("Could not restore the original meeting.")
            }
            defer { sqlite3_finalize(statement) }
            sqlite3_bind_text(statement, 1, (record.originalTitle as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (record.originalStartTime as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 3, (endString as NSString).utf8String, -1, nil)
            sqlite3_bind_double(statement, 4, record.originalDuration)
            sqlite3_bind_text(statement, 5, (record.originalTranscript as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 6, (record.originalFormattedNotes as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 7, (record.originalManualNotes as NSString).utf8String, -1, nil)
            sqlite3_bind_int(statement, 8, Int32(Self.wordCount(record.originalTranscript)))
            Self.bindOptional(record.originalMicPath, at: 9, statement: statement)
            Self.bindOptional(record.originalSystemPath, at: 10, statement: statement)
            Self.bindOptional(record.originalSavedPath, at: 11, statement: statement)
            sqlite3_bind_double(statement, 12, now().timeIntervalSince1970)
            sqlite3_bind_int64(statement, 13, meetingID)
            guard sqlite3_step(statement) == SQLITE_DONE else {
                throw MeetingSplitError.writeFailed("Could not restore the original meeting.")
            }
            for segmentID in record.segmentMeetingIDs where segmentID != meetingID {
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
        try? fileManager.removeItem(at: undoURL(meetingID: meetingID))
        for segment in record.plan.segments {
            for path in [segment.micAudioPath, segment.systemAudioPath, segment.savedRecordingPath].compactMap({ $0 }) {
                try? fileManager.removeItem(atPath: path)
            }
        }
        return true
    }

    private func loadUndoRecord(meetingID: Int64) -> MeetingSplitUndoRecord? {
        let url = undoURL(meetingID: meetingID)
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
        let total = max(0, Int(seconds.rounded(.down)))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }

    public static func parseClock(_ value: String) -> TimeInterval? {
        let parts = value.trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard parts.count >= 2, parts.count <= 3,
              let hours = Double(parts[0]),
              let minutes = Double(parts[1]) else { return nil }
        let seconds = parts.count == 3 ? Double(parts[2]) ?? -1 : 0
        guard hours >= 0, minutes >= 0, seconds >= 0 else { return nil }
        return hours * 3600 + minutes * 60 + seconds
    }

    static func partPath(_ path: String, index: Int) -> String {
        let url = URL(fileURLWithPath: path)
        let directory = url.deletingLastPathComponent()
        let base = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        let name = ext.isEmpty ? "\(base)-part\(index + 1)" : "\(base)-part\(index + 1).\(ext)"
        return directory.appendingPathComponent(name).path
    }

    private static func parseISO(_ value: String) -> Date? {
        ISO8601DateFormatter().date(from: value)
    }

    private static func secondsSinceMidnight(of date: Date) -> TimeInterval {
        let calendar = Calendar(identifier: .gregorian)
        let components = calendar.dateComponents([.hour, .minute, .second], from: date)
        return TimeInterval((components.hour ?? 0) * 3600 + (components.minute ?? 0) * 60 + (components.second ?? 0))
    }

    private static func relativeSeconds(of line: String, startSeconds: TimeInterval) -> TimeInterval? {
        guard line.hasPrefix("["), let close = line.firstIndex(of: "]") else { return nil }
        let stamp = String(line[line.index(after: line.startIndex)..<close])
        guard let clock = parseClock(stamp) else { return nil }
        var relative = clock - startSeconds
        if relative < -43200 { relative += 86400 }
        return relative
    }

    private static func bindOptional(_ value: String?, at index: Int32, statement: OpaquePointer?) {
        if let value {
            sqlite3_bind_text(statement, index, (value as NSString).utf8String, -1, nil)
        } else {
            sqlite3_bind_null(statement, index)
        }
    }

    private static func wordCount(_ text: String) -> Int {
        text.split { $0.isWhitespace }.count
    }
}
