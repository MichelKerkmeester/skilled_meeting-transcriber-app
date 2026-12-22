// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Split Service Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

private final class RecordingSlicer: MeetingAudioSlicing {
    var calls: [(start: TimeInterval, end: TimeInterval)] = []
    var written: [URL] = []
    var failNext = false

    func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws {
        if failNext {
            failNext = false
            throw MeetingSplitError.writeFailed("slice failed")
        }
        calls.append((start, end))
        try Data("slice-\(start)-\(end)".utf8).write(to: destinationURL)
        written.append(destinationURL)
    }
}

@Suite("Meeting split service")
struct MeetingSplitServiceTests {
    private struct Fixture {
        let directory: URL
        let store: DictationStore
        let audioURL: URL
        let meetingID: Int64
        let start: Date
    }

    private func makeFixture(
        duration: TimeInterval = 600,
        transcript: String? = nil,
        includeAudio: Bool = true,
        micPath: Bool = false,
        systemPath: Bool = false,
        status: MeetingStatus = .completed
    ) throws -> Fixture {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-split-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let start = ISO8601DateFormatter().date(from: "2026-12-14T10:00:00Z")!
        let audioURL = directory.appendingPathComponent("recording.m4a")
        if includeAudio {
            try Data(repeating: 1, count: 4096).write(to: audioURL)
        }
        let lines = transcript ?? "[10:00:05] You: first line\n[10:05:00] Speaker 1: second line\n[10:09:00] Speaker 1: last line"
        let meetingID: Int64
        if status == .recording {
            meetingID = try store.createLiveMeeting(
                title: "Slack",
                calendarEventID: nil,
                startTime: start
            )
        } else {
            let micURL = directory.appendingPathComponent("mic.m4a")
            let systemURL = directory.appendingPathComponent("system.m4a")
            if micPath { try Data(repeating: 2, count: 1024).write(to: micURL) }
            if systemPath { try Data(repeating: 3, count: 1024).write(to: systemURL) }
            meetingID = try store.insertMeeting(
                title: "Slack",
                calendarEventID: nil,
                startTime: start,
                endTime: start.addingTimeInterval(duration),
                rawTranscript: lines,
                formattedNotes: "Original summary",
                micAudioPath: micPath ? micURL.path : nil,
                systemAudioPath: systemPath ? systemURL.path : nil,
                savedRecordingPath: includeAudio ? audioURL.path : directory.appendingPathComponent("missing.m4a").path
            )
        }
        return Fixture(directory: directory, store: store, audioURL: audioURL, meetingID: meetingID, start: start)
    }

    @Test("silence scanner proposes three cuts and no cut inside speech")
    func silenceScannerProposesOnlyQuietCuts() {
        var amplitudes: [Float] = []
        amplitudes.append(contentsOf: repeatElement(Float(0.2), count: 400))
        amplitudes.append(contentsOf: repeatElement(Float(0.0), count: 400))
        amplitudes.append(contentsOf: repeatElement(Float(0.2), count: 400))
        amplitudes.append(contentsOf: repeatElement(Float(0.0), count: 400))
        amplitudes.append(contentsOf: repeatElement(Float(0.2), count: 400))
        amplitudes.append(contentsOf: repeatElement(Float(0.0), count: 400))
        amplitudes.append(contentsOf: repeatElement(Float(0.2), count: 400))
        let scanner = MeetingSilenceScanner(minimumSilence: 90)
        let result = scanner.scan(amplitudes: amplitudes, windowSeconds: 0.25)
        #expect(result.cuts.count == 3)
        #expect(result.duration == 700)
        for cut in result.cuts {
            let index = Int((cut / 0.25).rounded())
            #expect(amplitudes[index] < scanner.silenceThreshold)
        }
    }

    @Test("a dry run writes nothing and equals the apply plan")
    func dryRunWritesNothingAndMatchesApply() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        let request = MeetingSplitRequest(cuts: [300], detectSilence: false, apply: false)
        let dry = try service.run(meetingID: fixture.meetingID, request: request)
        let before = try fixture.store.meeting(id: fixture.meetingID)
        let afterDry = try fixture.store.meeting(id: fixture.meetingID)
        #expect(dry.dryRun)
        #expect(!dry.changed)
        #expect(dry.segmentMeetingIDs.isEmpty)
        #expect(slicer.calls.isEmpty)
        #expect(afterDry?.rawTranscript == before?.rawTranscript)
        let filesAfterDry = try FileManager.default.contentsOfDirectory(atPath: fixture.directory.path).sorted()
        #expect(!filesAfterDry.contains(where: { $0.contains("-part") }))

        var applyRequest = request
        applyRequest.apply = true
        let applied = try service.run(meetingID: fixture.meetingID, request: applyRequest)
        #expect(applied.changed)
        #expect(!applied.dryRun)
        #expect(applied.plan.cuts == dry.plan.cuts)
        #expect(applied.plan.segmentCount == dry.plan.segmentCount)
        #expect(applied.plan.segments.map(\.lineCount) == dry.plan.segments.map(\.lineCount))
    }

    @Test("apply writes one backup, keeps the original .m4a and the slices rejoin to the original duration")
    func applyWritesBackupKeepsOriginalAndRejoins() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        let request = MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
        let result = try service.run(meetingID: fixture.meetingID, request: request)
        #expect(result.changed)
        let backupPath = try #require(result.backupPath)
        #expect(FileManager.default.fileExists(atPath: backupPath))
        #expect(FileManager.default.fileExists(atPath: fixture.audioURL.path))
        let joined = result.plan.segments.reduce(0) { $0 + $1.duration }
        #expect(joined == 600)
        #expect(result.segmentMeetingIDs.count == 2)
        let second = try #require(try fixture.store.meeting(id: result.segmentMeetingIDs[1]))
        #expect(second.durationSeconds == 300)
        #expect(second.savedRecordingPath != nil)
        #expect(second.formattedNotes.isEmpty)
        #expect(FileManager.default.fileExists(atPath: fixture.audioURL.path))
    }

    @Test("a second apply is a no-op")
    func secondApplyIsNoOp() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        let request = MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
        let first = try service.run(meetingID: fixture.meetingID, request: request)
        #expect(first.changed)
        let sliceCount = slicer.calls.count
        let second = try service.run(meetingID: fixture.meetingID, request: request)
        #expect(!second.changed)
        #expect(second.segmentMeetingIDs == first.segmentMeetingIDs)
        #expect(slicer.calls.count == sliceCount)
        let rows = try fixture.store.recentMeetings(limit: 10)
        #expect(rows.count == 2)
    }

    @Test("a transcript line exactly on a cut lands in the later segment and the summary is untouched")
    func lineOnCutLandsInLaterSegment() throws {
        let transcript = "[10:00:05] You: early\n[10:05:00] Speaker 1: on the cut\n[10:09:00] Speaker 1: late"
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        let request = MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
        let result = try service.run(meetingID: fixture.meetingID, request: request)
        #expect(result.plan.segments[0].transcript.contains("on the cut") == false)
        #expect(result.plan.segments[1].transcript.contains("on the cut"))
        let firstRow = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(firstRow.formattedNotes == "Original summary")
        #expect(!firstRow.rawTranscript.contains("on the cut"))
    }

    @Test("a meeting with no system route splits with only its saved recording")
    func noSystemRoute() throws {
        let fixture = try makeFixture(micPath: false, systemPath: false)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        let result = try service.run(
            meetingID: fixture.meetingID,
            request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
        )
        #expect(result.plan.segmentCount == 2)
        #expect(result.plan.segments.allSatisfy { $0.systemAudioPath == nil && $0.micAudioPath == nil })
        #expect(slicer.calls.count == 2)
    }

    @Test("the overwrite fix names the app and says how to recover")
    func overwriteFixNamesApp() {
        let error = MeetingSplitError.writeFailed("disk full")
        #expect(error.errorDescription == "The split could not be saved: disk full")
        #expect(error.fix == "Close \(AppIdentity.displayName), make sure the app can write to its library folder, and try the split again.")
        #expect(error.cliFix == "Close \(AppIdentity.displayName), copy the database named above, and run the split again.")
        #expect(!error.fix.lowercased().contains(["mue", "sli"].joined()))
        #expect(!error.cliFix.lowercased().contains(["mue", "sli"].joined()))
    }

    @Test("the split refuses a live recording with a fix sentence")
    func refusesLiveRecording() throws {
        let fixture = try makeFixture(status: .recording)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        do {
            _ = try service.run(
                meetingID: fixture.meetingID,
                request: MeetingSplitRequest(cuts: [60], detectSilence: false, apply: false)
            )
            Issue.record("expected a refusal for a live recording")
        } catch let error as MeetingSplitError {
            #expect(error == .liveRecording(fixture.meetingID))
            #expect(!error.fix.isEmpty)
        }
    }

    @Test("the split refuses a missing file with a fix sentence")
    func refusesMissingFile() throws {
        let fixture = try makeFixture(includeAudio: false)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        do {
            _ = try service.run(
                meetingID: fixture.meetingID,
                request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: false)
            )
            Issue.record("expected a refusal for a missing file")
        } catch let error as MeetingSplitError {
            if case .missingFile = error { #expect(!error.fix.isEmpty) } else { Issue.record("wrong error \(error)") }
        }
    }

    @Test("the split refuses a one-line transcript with a fix sentence")
    func refusesOneLineTranscript() throws {
        let fixture = try makeFixture(transcript: "[10:00:05] You: only line")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        do {
            _ = try service.run(
                meetingID: fixture.meetingID,
                request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: false)
            )
            Issue.record("expected a refusal for a one-line transcript")
        } catch let error as MeetingSplitError {
            if case .singleLineTranscript = error { #expect(!error.fix.isEmpty) } else { Issue.record("wrong error \(error)") }
        }
    }

    @Test("the split refuses an unsafe cut that leaves under 60 seconds unless forced")
    func refusesUnsafeCutUnder60Seconds() throws {
        let fixture = try makeFixture(duration: 120)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let request = MeetingSplitRequest(cuts: [30], detectSilence: false, apply: false, force: false)
        do {
            _ = try service.run(meetingID: fixture.meetingID, request: request)
            Issue.record("expected a refusal for an unsafe cut")
        } catch let error as MeetingSplitError {
            if case .unsafeCut(let cut, let side, _) = error {
                #expect(cut == 30)
                #expect(side == 30)
                #expect(error.fix.contains("60 seconds"))
                #expect(error.cliFix.contains("--force"))
            } else {
                Issue.record("wrong error \(error)")
            }
        }
        var forced = request
        forced.force = true
        let plan = try service.plan(meetingID: fixture.meetingID, request: forced)
        #expect(plan.segmentCount == 2)
    }

    @Test("the app fix sentences carry no command line flags or old brand")
    func appFixSentencesStayInPlainWords() {
        let errors: [MeetingSplitError] = [
            .meetingNotFound(1),
            .liveRecording(1),
            .missingFile("recording.m4a"),
            .singleLineTranscript(1),
            .noCuts,
            .invalidCut(0, 600),
            .unsafeCut(30, 30, 120),
            .writeFailed("disk full")
        ]
        for error in errors {
            #expect(!error.fix.isEmpty)
            #expect(!error.fix.contains("--"))
            #expect(!error.fix.contains("transcriber-cli"))
            #expect(!error.fix.lowercased().contains(["mue", "sli"].joined()))
            #expect(!error.fix.lowercased().contains("run the split"))
            #expect(!error.cliFix.isEmpty)
        }
        #expect(MeetingSplitError.noCuts.fix == "No long silent gap was found, so the meeting stays as one recording.")
        #expect(MeetingSplitError.unsafeCut(30, 30, 120).fix == "Each side of a cut needs at least 60 seconds of recording.")
    }

    @Test("undo restores the original meeting, removes later segments and part files, and is one-shot")
    func undoRestoresOriginalMeetingAndSegments() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let original = try #require(try fixture.store.meeting(id: fixture.meetingID))
        let slicer = RecordingSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        let applied = try service.run(
            meetingID: fixture.meetingID,
            request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
        )
        #expect(applied.changed)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 2)
        let partPaths = applied.plan.segments.flatMap { segment in
            [segment.micAudioPath, segment.systemAudioPath, segment.savedRecordingPath].compactMap { $0 }
        }
        #expect(partPaths.contains { FileManager.default.fileExists(atPath: $0) })

        let undone = try service.undo(meetingID: fixture.meetingID)
        #expect(undone)
        let restored = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(restored.title == original.title)
        #expect(restored.startTime == original.startTime)
        #expect(restored.durationSeconds == original.durationSeconds)
        #expect(restored.rawTranscript == original.rawTranscript)
        #expect(restored.formattedNotes == original.formattedNotes)
        #expect(restored.manualNotes == original.manualNotes)
        #expect(restored.wordCount == original.wordCount)
        #expect(restored.savedRecordingPath == original.savedRecordingPath)
        #expect(restored.status == .completed)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 1)
        #expect(FileManager.default.fileExists(atPath: fixture.audioURL.path))
        #expect(partPaths.allSatisfy { !FileManager.default.fileExists(atPath: $0) })
        #expect(try service.undo(meetingID: fixture.meetingID) == false)
    }

    @Test("undo without a split record returns false and changes nothing")
    func undoWithoutRecordReturnsFalse() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let original = try #require(try fixture.store.meeting(id: fixture.meetingID))
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        #expect(try service.undo(meetingID: fixture.meetingID) == false)
        let after = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(after.title == original.title)
        #expect(after.rawTranscript == original.rawTranscript)
        #expect(after.savedRecordingPath == original.savedRecordingPath)
    }
}
