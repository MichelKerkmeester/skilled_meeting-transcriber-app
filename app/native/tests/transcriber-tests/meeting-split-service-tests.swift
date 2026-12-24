// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Split Service Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

private final class RecordingSlicer: MeetingAudioSlicing {
    var calls: [(start: TimeInterval, end: TimeInterval)] = []
    var written: [URL] = []
    var failNext = false
    /// Runs once before the first slice, as an edit made while the audio is being cut.
    var beforeFirstSlice: (() throws -> Void)?

    func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws {
        try beforeFirstSlice?()
        beforeFirstSlice = nil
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
        audioLength: TimeInterval? = nil,
        micPath: Bool = false,
        systemPath: Bool = false,
        skeleton: String? = nil,
        status: MeetingStatus = .completed
    ) throws -> Fixture {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-split-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        // Transcripts carry the local clock, so the meeting starts at ten in this Mac's zone.
        let start = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 10))!
        let audioURL = directory.appendingPathComponent(audioLength == nil ? "recording.m4a" : "recording.wav")
        if let audioLength {
            try writeSilence(seconds: audioLength, to: audioURL)
        } else if includeAudio {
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
                savedRecordingPath: includeAudio ? audioURL.path : directory.appendingPathComponent("missing.m4a").path,
                selectedTemplateID: skeleton == nil ? nil : "custom",
                selectedTemplateName: skeleton == nil ? nil : "Custom",
                selectedTemplateKind: skeleton == nil ? nil : .custom,
                selectedTemplatePrompt: skeleton == nil ? nil : "Write it short.",
                selectedTemplateSkeleton: skeleton
            )
        }
        return Fixture(directory: directory, store: store, audioURL: audioURL, meetingID: meetingID, start: start)
    }

    /// A real file at a low rate, so its length can be read without a large fixture. The seconds
    /// outside `quiet` hold a square wave.
    private func writeSilence(seconds: TimeInterval, quiet: Range<Int>? = nil, to url: URL) throws {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1))
        let frames = AVAudioFrameCount(seconds * format.sampleRate)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        if let quiet, let samples = buffer.floatChannelData?[0] {
            for frame in 0..<Int(frames) where !quiet.contains(frame / 8_000) {
                samples[frame] = frame % 20 < 10 ? 0.2 : -0.2
            }
        }
        try AVAudioFile(forWriting: url, settings: format.settings).write(from: buffer)
    }

    /// The cut in the middle of a short silence at the start left 47 seconds, and that refused the
    /// whole split.
    @Test("silence at the start or the end costs no good cut")
    func silenceAtTheEdgesIsNoCut() {
        var amplitudes = [Float](repeating: 0.2, count: 3_600)
        for quiet in [0..<95, 1_700..<1_900, 3_500..<3_600] {
            for second in quiet { amplitudes[second] = 0 }
        }
        let scanner = MeetingSilenceScanner()
        #expect(scanner.scan(amplitudes: amplitudes, windowSeconds: 1).cuts == [1_800])
        #expect(scanner.scan(amplitudes: amplitudes, windowSeconds: 1, minimumSegment: 0).cuts == [47.5, 1_800, 3_550])
    }

    /// The stored duration of a paused meeting includes the pause. The old code gave the last part
    /// minutes that are not in its audio and accepted a cut behind the end of the recording.
    @Test("the length of the audio ends the last part and bounds the cuts when a pause made it shorter")
    func pausedMeetingEndsWithItsAudio() throws {
        let fixture = try makeFixture(
            duration: 1_200, transcript: "[10:00:05] You: first\n[10:06:00] You: last", audioLength: 400
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        #expect(throws: MeetingSplitError.invalidCut(900, 400)) {
            try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
                .plan(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [900]))
        }
        let result = try split(fixture)
        #expect(result.plan.segments.map(\.end) == [300, 400])
        #expect(try fixture.store.meeting(id: result.segmentMeetingIDs[1])?.durationSeconds == 100)
        #expect(try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.durationSeconds == 1_200)
    }

    /// A recovered meeting had the length of its live text. The audio after it was in no part.
    @Test("the last part reaches the end of a recording that is longer than the live text")
    func lastPartHoldsTheWholeRest() throws {
        let fixture = try makeFixture(
            duration: 400, transcript: "[10:00:05] You: first\n[10:06:00] You: last", audioLength: 600
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let plan = try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
            .plan(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [300]))
        #expect(abs((plan.segments.last?.end ?? 0) - 600) < 0.1)
    }

    /// The prompt was copied without the layout, and a prompt alone counts as a complete template.
    @Test("a later part keeps the layout of its template")
    func laterPartKeepsTemplateLayout() throws {
        let fixture = try makeFixture(skeleton: "## Decisions")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let part = try #require(try fixture.store.meeting(id: split(fixture).segmentMeetingIDs[1]))
        #expect(part.selectedTemplatePrompt == "Write it short.")
        #expect(part.selectedTemplateSkeleton == "## Decisions")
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

    /// `inf:00` and `1e30:00` were read as numbers, and turning them into whole seconds ended the program.
    @Test("a cut is a clock time of digits up to one day, and no value ends the program")
    func clockTimes() {
        #expect(MeetingSplitService.parseClock("00:20:05") == 1_205)
        #expect(MeetingSplitService.parseClock(" 01:30 ") == 5_400)
        #expect(MeetingSplitService.parseClock("24:00:00") == 86_400)
        for text in ["inf:00", "1e30:00", "nan:00:00", "-1:00", "+1:00", "00:00:01.5", "1::2", ":", "24:00:01",
                     "99999999999999999999:00", "20", ""] {
            #expect(MeetingSplitService.parseClock(text) == nil, "\(text)")
        }
        #expect(MeetingSplitService.clockString(3_661.9) == "01:01:01")
        #expect(MeetingSplitService.clockString(.infinity) == "00:00:00")
        #expect(MeetingSplitService.clockString(.nan) == "00:00:00")
        #expect(MeetingSplitService.clockString(-5) == "00:00:00")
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

    // Guards private text and audio that outlived Delete meeting: no row names the original, the backup
    // copy or the undo record, so deleting every part left all three on disk.
    @Test("the undo record, the backup and the original go with the last part, and not before", arguments: [false, true])
    func lastPartTakesItsFilesAlong(clearAll: Bool) throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let result = try service.run(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [300], apply: true))
        let files = [try #require(result.undoPath), try #require(result.backupPath), fixture.audioURL.path]

        try fixture.store.deleteMeeting(id: fixture.meetingID)
        try service.removeUndoRecordsWithoutMeetings()
        #expect(files.allSatisfy { FileManager.default.fileExists(atPath: $0) }, "one part is left, so Undo still needs them")

        if clearAll { try fixture.store.clearMeetings() } else { try fixture.store.deleteMeeting(id: result.segmentMeetingIDs[1]) }
        try service.removeUndoRecordsWithoutMeetings()
        #expect(files.allSatisfy { !FileManager.default.fileExists(atPath: $0) })
    }

    @Test("a file that another meeting still names survives, and an unreadable record of a deleted meeting goes")
    func namedFilesSurvive() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let result = try service.run(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [300], apply: true))
        _ = try fixture.store.insertMeeting(
            title: "Other", calendarEventID: nil, startTime: fixture.start, endTime: fixture.start.addingTimeInterval(60),
            rawTranscript: "Other words", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: fixture.audioURL.path
        )
        let broken = service.undoURL(meetingID: 9_999)
        try Data("{".utf8).write(to: broken)
        for id in result.segmentMeetingIDs { try fixture.store.deleteMeeting(id: id) }
        try service.removeUndoRecordsWithoutMeetings()
        #expect(FileManager.default.fileExists(atPath: fixture.audioURL.path))
        let undoPath = try #require(result.undoPath)
        #expect(!FileManager.default.fileExists(atPath: undoPath))
        #expect(!FileManager.default.fileExists(atPath: broken.path))
    }

    @Test("a slice that fails halfway leaves no file and no row")
    func failedSliceLeavesNothing() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        slicer.failNext = true
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        #expect(throws: MeetingSplitError.self) {
            try service.run(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [300], apply: true))
        }
        let left = try FileManager.default.contentsOfDirectory(atPath: fixture.directory.path)
        #expect(!left.contains { $0.contains("-part") || $0.contains("split-backup") || $0.contains("undo") })
        #expect(try fixture.store.recentMeetings(limit: 10).count == 1)
    }

    @Test("undoing a split removes the backup copy and keeps the original")
    func undoRemovesTheBackup() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let result = try service.run(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [300], apply: true))
        #expect(try service.undo(meetingID: fixture.meetingID))
        let backup = try #require(result.backupPath)
        #expect(!FileManager.default.fileExists(atPath: backup))
        #expect(FileManager.default.fileExists(atPath: fixture.audioURL.path))
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.savedRecordingPath == fixture.audioURL.path)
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

    /// One session with text beside the audio of a silent one has no separator, so the text alone does not tell.
    @Test("a meeting whose recording is a resumed part without text is refused")
    func refusesRecordingWithoutText() throws {
        let fixture = try makeFixture(transcript: "[10:00:05] You: first\n[10:01:00] You: second")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let meeting = try #require(try fixture.store.meeting(id: fixture.meetingID))
        let silent = try #require(meeting.savedRecordingPath) + ".resumed"
        try Data("audio".utf8).write(to: URL(fileURLWithPath: silent))
        let text = try fixture.store.prepareMeetingForResume(id: fixture.meetingID)
        try fixture.store.completeLiveMeeting(
            id: fixture.meetingID, title: meeting.title, calendarEventID: nil, startTime: Date(timeIntervalSince1970: 0),
            endTime: Date(timeIntervalSince1970: 600), rawTranscript: text, formattedNotes: "", micAudioPath: nil,
            systemAudioPath: nil, savedRecordingPath: silent
        )
        #expect(throws: MeetingSplitError.resumedMeeting) {
            try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).plan(
                meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true)
            )
        }
    }

    @Test("the split refuses an unsafe cut that leaves under 60 seconds unless forced")
    func refusesUnsafeCutUnder60Seconds() throws {
        let fixture = try makeFixture(duration: 120, transcript: "[10:00:05] You: first line\n[10:01:50] Speaker 1: last line")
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
            .unreadableTimes,
            .resumedMeeting,
            .splitRunning,
            .alreadySplit([300]),
            .resumedSinceSplit,
            .noCuts,
            .invalidCut(0, 600),
            .unsafeCut(30, 30, 120),
            .audioNotWritten("recording-part1.m4a", "disk full"),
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

    /// Undo wrote both notes and the title back from the moment of the split.
    @Test("undo keeps what was written after the split, also in a part that goes")
    func undoKeepsTextWrittenSince() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let original = try #require(try fixture.store.meeting(id: fixture.meetingID))
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let applied = try service.run(
            meetingID: fixture.meetingID,
            request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
        )
        let second = try #require(applied.segmentMeetingIDs.last)
        try fixture.store.updateMeetingTitle(id: fixture.meetingID, title: "Supplier call")
        try fixture.store.updateMeetingNotes(id: fixture.meetingID, formattedNotes: "Original summary, edited")
        try fixture.store.updateMeetingManualNotes(id: fixture.meetingID, manualNotes: "Typed in the first part")
        try fixture.store.updateMeetingManualNotes(id: second, manualNotes: "Typed in the second part")
        let secondTitle = try #require(try fixture.store.meeting(id: second)).title

        #expect(try service.undo(meetingID: fixture.meetingID))
        let restored = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(restored.title == "Supplier call")
        #expect(restored.formattedNotes == "Original summary, edited")
        #expect(restored.manualNotes == "Typed in the first part\n\n## \(secondTitle)\n\nTyped in the second part")
        #expect(restored.rawTranscript == original.rawTranscript)
        #expect(restored.durationSeconds == original.durationSeconds)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 1)
    }

    /// Undo wrote the transcript of the moment of the split back over what was corrected since.
    @Test("undo keeps a transcript edited after the split, in either part")
    func undoKeepsTranscriptEditedSince() throws {
        for editsFirstPart in [true, false] {
            let fixture = try makeFixture()
            defer { try? FileManager.default.removeItem(at: fixture.directory) }
            let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
            let applied = try service.run(
                meetingID: fixture.meetingID,
                request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
            )
            let parts = applied.plan.segments.map(\.transcript)
            let edited = editsFirstPart ? fixture.meetingID : try #require(applied.segmentMeetingIDs.last)
            let corrected = parts[editsFirstPart ? 0 : 1] + " Corrected."
            try fixture.store.updateMeetingTranscript(id: edited, rawTranscript: corrected)

            #expect(try service.undo(meetingID: fixture.meetingID))
            let restored = try #require(try fixture.store.meeting(id: fixture.meetingID))
            #expect(restored.rawTranscript == (editsFirstPart ? [corrected, parts[1]] : [parts[0], corrected]).joined(separator: "\n"))
        }
    }

    /// Each part counts from its own audio, so its lines go back to their place in the whole recording.
    @Test("undo gives an edited part that counts from zero its place in the whole recording again")
    func undoMovesEditedLinesBack() throws {
        let fixture = try makeFixture(transcript: "[00:00:05] You: first\n[00:05:00] Speaker 1: on the cut\n[00:09:00] Speaker 1: last")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let part = try split(fixture).segmentMeetingIDs[1]
        try fixture.store.updateMeetingTranscript(id: part, rawTranscript: "[00:00:00] Speaker 1: on the line\n[00:04:00] Speaker 1: last")

        #expect(try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.rawTranscript
            == "[00:00:05] You: first\n[00:05:00] Speaker 1: on the line\n[00:09:00] Speaker 1: last")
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

    /// The text can belong to either recording, and a cut could pair it with the wrong one.
    @Test("a meeting that lists another recording is refused unless the library knows whose text it has")
    func refusesListedSession() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let request = MeetingSplitRequest(cuts: [300], detectSilence: false)
        try fixture.store.addSessionRecording(meetingID: fixture.meetingID, path: "/fixture/first.m4a")
        #expect(try service.run(meetingID: fixture.meetingID, request: request).plan.segmentCount == 2)

        // Nothing is stored about a recording under another name, as in a meeting of an earlier version.
        let copy = fixture.directory.appendingPathComponent("earlier-version.\(fixture.audioURL.pathExtension)")
        try FileManager.default.copyItem(at: fixture.audioURL, to: copy)
        try fixture.store.updateMeetingSavedRecordingPath(id: fixture.meetingID, path: copy.path)
        #expect(throws: MeetingSplitError.resumedMeeting) {
            try service.run(meetingID: fixture.meetingID, request: request)
        }
    }

    // Fails when Undo writes under a running recording: Stop then saved part one alone and part two was gone.
    @Test("undo changes nothing while a part records or is being processed", arguments: [MeetingStatus.recording, .processing])
    func undoWaitsForTheRecording(status: MeetingStatus) throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let ids = try service.run(meetingID: fixture.meetingID,
                                  request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true)).segmentMeetingIDs
        for id in ids {
            try fixture.store.updateMeetingStatus(id: id, status: status)
            let before = try ids.map { try fixture.store.meeting(id: $0) }
            #expect(throws: MeetingSplitError.liveRecording(id)) { try service.undo(meetingID: fixture.meetingID) }
            #expect(try ids.map { try fixture.store.meeting(id: $0) } == before)
            #expect(before.allSatisfy { FileManager.default.fileExists(atPath: $0?.savedRecordingPath ?? "") })
            try fixture.store.updateMeetingStatus(id: id, status: .completed)
        }
        #expect(try service.undo(meetingID: fixture.meetingID))
    }

    // MARK: - Times, edits and failures

    private func split(_ fixture: Fixture, slicer: RecordingSlicer = RecordingSlicer()) throws -> MeetingSplitResult {
        try MeetingSplitService(store: fixture.store, slicer: slicer).run(
            meetingID: fixture.meetingID,
            request: MeetingSplitRequest(cuts: [300], detectSilence: false, apply: true, force: false)
        )
    }

    /// Re-transcription and import count from 00:00:00. The old code compared those stamps with
    /// ten in the morning, moved every line to the last part and saved an empty first meeting.
    @Test("a transcript that counts from zero is divided, and each part counts from its own audio")
    func transcriptCountedFromZero() throws {
        let fixture = try makeFixture(transcript: "[00:00:05] You: first\nsecond half of it\n[00:05:00] Speaker 1: on the cut\n[00:09:00] Speaker 1: last")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let result = try split(fixture)
        let first = try #require(try fixture.store.meeting(id: result.segmentMeetingIDs[0]))
        let second = try #require(try fixture.store.meeting(id: result.segmentMeetingIDs[1]))
        #expect(first.rawTranscript == "[00:00:05] You: first\nsecond half of it")
        #expect(second.rawTranscript == "[00:00:00] Speaker 1: on the cut\n[00:04:00] Speaker 1: last")
    }

    @Test("clock stamps keep their text and an unstamped line follows the line above it")
    func clockStampsStay() throws {
        let fixture = try makeFixture(transcript: "[10:00:05] You: first\nsecond half of it\n[10:09:00] Speaker 1: last")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let plan = try split(fixture).plan
        #expect(plan.segments.map(\.transcript) == ["[10:00:05] You: first\nsecond half of it", "[10:09:00] Speaker 1: last"])
    }

    @Test("times that fit neither clock are refused and nothing is written")
    func refusesUnreadableTimes() throws {
        let fixture = try makeFixture(transcript: "[17:00:05] You: first\n[17:09:00] Speaker 1: last")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        #expect(throws: MeetingSplitError.unreadableTimes) { try split(fixture, slicer: slicer) }
        #expect(slicer.calls.isEmpty)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 1)
    }

    /// Half of the lines fell inside the recording, so the old code took the wrong clock and the first
    /// part got none of them.
    @Test("a start read one hour off is refused instead of moving the lines", arguments: [9, 11])
    func refusesStartInAnotherZone(hour: Int) throws {
        let lines = (0..<120).map { String(format: "[%02d:%02d:00] You: line", hour + $0 / 60, $0 % 60) }
        let fixture = try makeFixture(duration: 7_200, transcript: lines.joined(separator: "\n"))
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        #expect(throws: MeetingSplitError.unreadableTimes) { try split(fixture) }
    }

    /// The recording holds the last session only. The old code cut it at a place counted over both,
    /// so a part read as the first session and played the second.
    @Test("a resumed meeting is refused, because its text and its audio are not the same sessions")
    func refusesResumedMeeting() throws {
        let fixture = try makeFixture(
            transcript: "[10:00:05] You: first\n[10:01:00] You: second\n\n— Resumed —\n\n[15:00:00] You: later\n[15:01:00] You: last"
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        #expect(throws: MeetingSplitError.resumedMeeting) { try split(fixture, slicer: slicer) }
        #expect(slicer.calls.isEmpty)
    }

    @Test("a meeting that is still being transcribed is refused")
    func refusesProcessing() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try fixture.store.updateMeetingStatus(id: fixture.meetingID, status: .processing)
        #expect(throws: MeetingSplitError.liveRecording(fixture.meetingID)) { try split(fixture) }
    }

    /// The old code committed first, failed on the record and then deleted the audio both rows named.
    @Test("a split whose undo record cannot be written leaves the meeting whole")
    func failedUndoRecordRollsBack() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        // The record cannot replace a folder that holds something.
        let blocked = fixture.store.meetingSplitUndoURL(meetingID: fixture.meetingID).appendingPathComponent("blocked")
        try FileManager.default.createDirectory(at: blocked, withIntermediateDirectories: true)
        let before = try fixture.store.meeting(id: fixture.meetingID)
        #expect(throws: (any Error).self) { try split(fixture) }
        let after = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(after.rawTranscript == before?.rawTranscript)
        #expect(after.savedRecordingPath == fixture.audioURL.path)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 1)
    }

    @Test("a transcript edited while the audio is cut is kept and the split stops")
    func editDuringCutIsKept() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        slicer.beforeFirstSlice = {
            try fixture.store.updateMeetingTranscript(id: fixture.meetingID, rawTranscript: "[10:00:05] You: corrected")
        }
        #expect(throws: MeetingSplitError.writeFailed("The meeting changed while its audio was being cut.")) {
            try split(fixture, slicer: slicer)
        }
        let after = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(after.rawTranscript == "[10:00:05] You: corrected")
        #expect(slicer.written.allSatisfy { !FileManager.default.fileExists(atPath: $0.path) })
    }

    @Test("a rename while the audio is cut and notes written after the split survive the split and its undo")
    func editsOutsideTheTranscriptSurvive() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        slicer.beforeFirstSlice = { try fixture.store.updateMeetingTitle(id: fixture.meetingID, title: "Renamed") }
        _ = try split(fixture, slicer: slicer)
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.title == "Renamed")
        try fixture.store.updateMeetingNotes(id: fixture.meetingID, formattedNotes: "Later notes")
        try fixture.store.updateMeetingManualNotes(id: fixture.meetingID, manualNotes: "two words")

        #expect(try MeetingSplitService(store: fixture.store, slicer: slicer).undo(meetingID: fixture.meetingID))
        let restored = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(restored.title == "Renamed")
        #expect(restored.formattedNotes == "Later notes")
        #expect(restored.manualNotes == "two words")
        #expect(restored.wordCount == DictationStore.countWords(in: restored.rawTranscript) + 2)
    }

    @Test("a later part keeps the people and the speakers it quotes, and undo leaves none of it behind")
    func laterPartKeepsPeople() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        try store.attachMeetingParticipant(
            meetingID: fixture.meetingID,
            participant: MeetingParticipantDraft(participantIdentifier: "contact:a", displayName: "Person A")
        )
        let person = try #require(try store.searchMeetingPeople(query: "Person A").first?.personID)
        for label in ["Speaker 1", "Speaker 2"] {
            try store.upsertSpeakerAssignment(SpeakerAssignment(
                meetingID: fixture.meetingID, route: .mixed, speakerLabel: label, personID: person, source: .user, state: .applied, locked: true
            ))
        }
        let part = try split(fixture).segmentMeetingIDs[1]
        #expect(try store.listMeetingParticipants(meetingID: part).map(\.displayName) == ["Person A"])
        #expect(try store.speakerAssignments(meetingID: part).map(\.speakerLabel) == ["Speaker 1"])

        _ = try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID)
        #expect(try store.speakerAssignments(meetingID: part).isEmpty)
        #expect(try store.speakerAssignments(meetingID: fixture.meetingID).count == 2)
    }

    /// The part came without the rejections and has no voice prints, so the review of older meetings
    /// looked at it and could propose a person the user had already turned down.
    @Test("a later part keeps the rejections of the speakers it quotes")
    func laterPartKeepsRejections() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        for label in ["Speaker 1", "Speaker 2"] {
            try fixture.store.addSpeakerRejection(
                meetingID: fixture.meetingID, route: .system, label: label, personID: "person-a"
            )
        }
        let part = try split(fixture).segmentMeetingIDs[1]
        #expect(try fixture.store.speakerRejections(meetingID: part) == ["Speaker 1": ["person-a"]])
        #expect(try fixture.store.speakerRejections(meetingID: fixture.meetingID).count == 2)
    }

    private func voice(_ index: Int) -> [Float] {
        var values = [Float](repeating: 0, count: SpeakerVoiceprintModel.dimension)
        values[index] = 1
        return values
    }

    private func voiceprint(_ meetingID: Int64, _ label: String, _ index: Int, person: String? = nil) -> SpeakerVoiceprint {
        SpeakerVoiceprint(
            meetingID: meetingID, route: .system, speakerLabel: label, speakerKey: "system:\(index)", personID: person,
            confirmed: person != nil, embedding: voice(index), modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: 30
        )
    }

    private func applied(_ meetingID: Int64, _ label: String, _ person: String) -> SpeakerAssignment {
        SpeakerAssignment(
            meetingID: meetingID, route: .system, speakerLabel: label, personID: person, source: .user, state: .applied, locked: true
        )
    }

    /// Undo put the old transcript back beside the numbers of the new pass, so each name stood on the
    /// words of the other voice.
    @Test("undo gives back the names from before a part was transcribed again, and the voices follow")
    func undoAfterNewPassRestoresNames() throws {
        let text = "[10:00:05] Speaker 1: north\n[10:01:00] Speaker 2: south\n[10:06:00] Speaker 1: north again"
        let fixture = try makeFixture(transcript: text)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        _ = try store.insertSpeakerVoiceprints([voiceprint(id, "Speaker 1", 1), voiceprint(id, "Speaker 2", 2)])
        let north = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 1", name: "Nova North")
        let south = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 2", name: "Sam South")
        _ = try split(fixture)

        // A new pass over the first part numbers the two voices the other way round.
        try store.updateMeetingTranscript(id: id, rawTranscript: "[00:00:05] Speaker 2: north\n[00:01:00] Speaker 1: south")
        try store.replaceSpeakerRows(
            meetingID: id,
            prints: [voiceprint(id, "Speaker 2", 1, person: north), voiceprint(id, "Speaker 1", 2, person: south)],
            assignments: [applied(id, "Speaker 2", north), applied(id, "Speaker 1", south)],
            rejections: []
        )
        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.meeting(id: id)?.rawTranscript == text)
        #expect(try store.speakerDisplayNames(meetingID: id) == ["Speaker 1": "Nova North", "Speaker 2": "Sam South"])
        let prints = try store.speakerVoiceprints(meetingID: id)
        #expect(prints.first { $0.speakerLabel == "Speaker 1" }?.embedding == voice(1))
        #expect(prints.first { $0.speakerLabel == "Speaker 2" }?.embedding == voice(2))
        #expect(try store.droppedSpeakerNames(meetingID: id).isEmpty)
    }

    /// Undo deleted the later part with everything the user had said about its people.
    @Test("undo moves the names, rejections and people of a later part to the whole meeting")
    func undoKeepsPeopleOfLaterParts() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        _ = try store.insertSpeakerVoiceprints([voiceprint(id, "Speaker 1", 1)])
        let part = try split(fixture).segmentMeetingIDs[1]
        let person = try store.confirmSpeakerAsNewPerson(meetingID: part, route: .system, label: "Speaker 1", name: "Nova North")
        try store.addSpeakerRejection(meetingID: part, route: .system, label: "Speaker 1", personID: "person-b")
        try store.attachMeetingParticipant(
            meetingID: part, participant: MeetingParticipantDraft(participantIdentifier: "contact:a", displayName: "Person A")
        )

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.speakerDisplayNames(meetingID: id) == ["Speaker 1": "Nova North"])
        #expect(try store.speakerVoiceprints(meetingID: id).map(\.personID) == [person])
        #expect(try store.speakerRejections(meetingID: id) == ["Speaker 1": ["person-b"]])
        #expect(Set(try store.listMeetingParticipants(meetingID: id).map(\.displayName)) == ["Nova North", "Person A"])
        #expect(try store.speakerAssignments(meetingID: part).isEmpty)
    }

    /// The first part and a new numbering both leave no label for the name, so it is listed instead.
    @Test("undo lists a name of a later part that has no place in the whole meeting", arguments: [true, false])
    func undoListsUnplacedNames(partHasNewPass: Bool) throws {
        let fixture = try makeFixture(
            transcript: "[10:00:05] Speaker 1: first\n[10:05:00] Speaker 1: second\n[10:09:00] Speaker 1: last"
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        let part = try split(fixture).segmentMeetingIDs[1]
        if partHasNewPass {
            try store.updateMeetingTranscript(id: part, rawTranscript: "[00:00:00] Speaker 1: second\n[00:04:00] Speaker 1: last")
        } else {
            _ = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 1", name: "Sam South")
        }
        let north = try store.confirmSpeakerAsNewPerson(meetingID: part, route: .system, label: "Speaker 1", name: "Nova North")

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        let names: [String: String] = partHasNewPass ? [:] : ["Speaker 1": "Sam South"]
        #expect(try store.speakerDisplayNames(meetingID: id) == names)
        #expect(try store.droppedSpeakerNames(meetingID: id).map(\.personID) == [north])
    }

    /// A meeting of three parts. Speaker 1 and 2 have a confirmed name and a voice print before the split.
    /// The second part gets another name for Speaker 2, and the third part keeps the copy of the first one.
    private func splitWithCorrection(
        firstPartQuotes: Bool = true, route: SpeakerAudioRoute = .system
    ) throws -> (fixture: Fixture, old: String, new: String, parts: [Int64]) {
        let fixture = try makeFixture(transcript: """
        [10:00:05] Speaker \(firstPartQuotes ? 2 : 1): a
        [10:01:00] Speaker 1: b
        [10:05:10] Speaker 2: c
        [10:06:00] Speaker 1: d
        [10:08:00] Speaker 2: e
        [10:09:00] Speaker 1: f
        """)
        let store = fixture.store
        let id = fixture.meetingID
        _ = try store.insertSpeakerVoiceprints([voiceprint(id, "Speaker 1", 1), voiceprint(id, "Speaker 2", 2)])
        _ = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 1", name: "Nova North")
        let old = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 2", name: "Sam South")
        let parts = try MeetingSplitService(store: store, slicer: RecordingSlicer()).run(
            meetingID: id, request: MeetingSplitRequest(cuts: [300, 450], apply: true)
        ).segmentMeetingIDs
        let new = try store.confirmSpeakerAsNewPerson(meetingID: parts[1], route: route, label: "Speaker 2", name: "Wes West")
        return (fixture, old, new, parts)
    }

    /// The first part held the copied name, which counted as an answer of its own. The correction went to
    /// the list and the voice stayed confirmed as the person the user had corrected.
    @Test("undo keeps a name corrected in a later part, with its voice", arguments: [true, false], [SpeakerAudioRoute.system, .mixed])
    func undoKeepsCorrectionOfLaterPart(firstPartQuotes: Bool, route: SpeakerAudioRoute) throws {
        let (fixture, old, new, parts) = try splitWithCorrection(firstPartQuotes: firstPartQuotes, route: route)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        try store.addSpeakerRejection(meetingID: parts[1], route: .system, label: "Speaker 2", personID: old)

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.speakerDisplayNames(meetingID: id) == ["Speaker 1": "Nova North", "Speaker 2": "Wes West"])
        let print = try store.speakerVoiceprints(meetingID: id).first { $0.speakerLabel == "Speaker 2" }
        #expect(print?.personID == new && print?.confirmed == true)
        #expect(try store.peopleWithVoices().map(\.displayName) == ["Nova North", "Wes West"])
        #expect(try store.speakerRejections(meetingID: id) == ["Speaker 2": [old]])
        #expect(try store.droppedSpeakerNames(meetingID: id).isEmpty)
    }

    /// Nothing tells which of two answers given after the split is the newer one.
    @Test("undo keeps the name of the first part when that was changed as well")
    func undoKeepsChangedNameOfFirstPart() throws {
        let (fixture, old, new, _) = try splitWithCorrection()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        let first = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 2", name: "Eve East")

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.speakerDisplayNames(meetingID: id)["Speaker 2"] == "Eve East")
        #expect(try store.speakerVoiceprints(meetingID: id).first { $0.speakerLabel == "Speaker 2" }?.personID == first)
        // The third part still holds the copy of the old name, which is no answer and is not listed.
        #expect(try store.droppedSpeakerNames(meetingID: id).map(\.personID) == [new])
        #expect(try store.speakerAssignments(meetingID: id).allSatisfy { $0.personID != old })
    }

    /// The first part then had no name on the label, so the untouched copy in the later part counted as a
    /// new answer. The voice was confirmed as the wrong person again and the rejection was deleted.
    @Test("undo does not bring back a name that was rejected or removed in the first part", arguments: [true, false])
    func undoKeepsRemovalInFirstPart(isRejected: Bool) throws {
        let fixture = try makeFixture(
            transcript: "[10:00:05] Speaker 1: a\n[10:01:00] Speaker 2: b\n[10:06:00] Speaker 2: c\n[10:07:00] Speaker 1: d"
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        _ = try store.insertSpeakerVoiceprints([voiceprint(id, "Speaker 1", 1), voiceprint(id, "Speaker 2", 2)])
        _ = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 1", name: "Nova North")
        let wrong = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 2", name: "Sam South")
        let part = try split(fixture).segmentMeetingIDs[1]
        #expect(try store.speakerDisplayNames(meetingID: part)["Speaker 2"] == "Sam South")
        if isRejected {
            try store.rejectSpeaker(meetingID: id, route: .system, label: "Speaker 2", personID: wrong)
        } else {
            try store.clearSpeakerName(meetingID: id, route: .system, label: "Speaker 2")
        }

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.speakerDisplayNames(meetingID: id) == ["Speaker 1": "Nova North"])
        let print = try #require(try store.speakerVoiceprints(meetingID: id).first { $0.speakerLabel == "Speaker 2" })
        #expect(print.personID == nil && !print.confirmed)
        #expect(try store.speakerRejections(meetingID: id) == (isRejected ? ["Speaker 2": [wrong]] : [:]))
        #expect(try store.droppedSpeakerNames(meetingID: id).isEmpty)
    }

    /// A pass over the first part lists the name of a speaker it does not hear. Nobody removed it.
    @Test("undo gives back a name that only a new pass over the first part lost")
    func undoKeepsNameLostByPass() throws {
        let (fixture, old, _, parts) = try splitWithCorrection(firstPartQuotes: false)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        try store.clearSpeakerName(meetingID: parts[1], route: .system, label: "Speaker 2")
        let north = try #require(try store.speakerAssignments(meetingID: id).first { $0.speakerLabel == "Speaker 1" }).personID
        try store.replaceSpeakerRows(
            meetingID: id, prints: [voiceprint(id, "Speaker 1", 1, person: north)],
            assignments: [applied(id, "Speaker 1", north)], rejections: [], droppedPersonIDs: [old]
        )

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.speakerDisplayNames(meetingID: id) == ["Speaker 1": "Nova North", "Speaker 2": "Sam South"])
        #expect(try store.droppedSpeakerNames(meetingID: id).isEmpty)
    }

    @Test("undo of a split without saved speakers keeps the name of the first part and lists the other")
    func undoWithoutSavedSpeakersKeepsFirstName() throws {
        let (fixture, old, new, _) = try splitWithCorrection()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        let url = store.meetingSplitUndoURL(meetingID: id)
        var record = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        #expect(record.removeValue(forKey: "originalSpeakers") != nil)
        try JSONSerialization.data(withJSONObject: record).write(to: url)

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.speakerDisplayNames(meetingID: id)["Speaker 2"] == "Sam South")
        #expect(try store.speakerVoiceprints(meetingID: id).first { $0.speakerLabel == "Speaker 2" }?.personID == old)
        #expect(try store.droppedSpeakerNames(meetingID: id).map(\.personID) == [new])
    }

    /// Two of three numbers trade places, while the speaker with most lines keeps the first one.
    private func tradingNumbers(_ transcript: String) -> String {
        transcript.replacingOccurrences(of: "Speaker 2:", with: "Speaker X:")
            .replacingOccurrences(of: "Speaker 3:", with: "Speaker 2:")
            .replacingOccurrences(of: "Speaker X:", with: "Speaker 3:")
    }

    /// The dominant speaker kept most lines of the part, so the part counted as not transcribed again.
    /// The name then stood on another voice of the whole meeting and taught that voice for later ones.
    @Test("undo gives no name to another voice when two speakers of a later part traded numbers")
    func undoAfterTradedNumbersInLaterPart() throws {
        let fixture = try makeFixture(transcript: """
        [00:00:05] Speaker 1: start
        [00:05:00] Speaker 1: a
        [00:05:10] Speaker 3: b
        [00:05:20] Speaker 1: c
        [00:05:30] Speaker 2: d
        [00:05:40] Speaker 1: e
        [00:05:50] Speaker 1: f
        [00:06:00] Speaker 1: g
        """)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        _ = try store.insertSpeakerVoiceprints((1...3).map { voiceprint(id, "Speaker \($0)", $0) })
        let part = try split(fixture).segmentMeetingIDs[1]
        let text = try #require(try store.meeting(id: part)?.rawTranscript)
        try store.updateMeetingTranscript(id: part, rawTranscript: tradingNumbers(text))
        let north = try store.confirmSpeakerAsNewPerson(meetingID: part, route: .system, label: "Speaker 1", name: "Nova North")
        let south = try store.confirmSpeakerAsNewPerson(meetingID: part, route: .system, label: "Speaker 2", name: "Sam South")
        for label in ["Speaker 1", "Speaker 3"] {
            try store.addSpeakerRejection(meetingID: part, route: .system, label: label, personID: "person-b")
        }

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.speakerDisplayNames(meetingID: id) == ["Speaker 1": "Nova North"])
        #expect(try store.speakerVoiceprints(meetingID: id).filter(\.confirmed).map(\.personID) == [north])
        #expect(try store.speakerRejections(meetingID: id) == ["Speaker 1": ["person-b"]])
        #expect(try store.droppedSpeakerNames(meetingID: id).map(\.personID) == [south])
    }

    /// The same count left the names of the new pass on the numbers of the old transcript.
    @Test("undo gives back only the names of the speakers that traded numbers in the first part")
    func undoAfterTradedNumbersInFirstPart() throws {
        let text = """
        [10:00:05] Speaker 1: a
        [10:00:10] Speaker 3: b
        [10:00:20] Speaker 1: c
        [10:00:30] Speaker 2: d
        [10:00:40] Speaker 1: e
        [10:00:50] Speaker 1: f
        [10:01:00] Speaker 1: g
        [10:06:00] Speaker 1: h
        """
        let fixture = try makeFixture(transcript: text)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        _ = try store.insertSpeakerVoiceprints((1...3).map { voiceprint(id, "Speaker \($0)", $0) })
        let south = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 2", name: "Sam South")
        let west = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 3", name: "Wes West")
        _ = try split(fixture)

        let first = try #require(try store.meeting(id: id)?.rawTranscript)
        try store.updateMeetingTranscript(id: id, rawTranscript: tradingNumbers(first))
        try store.replaceSpeakerRows(
            meetingID: id,
            prints: [
                voiceprint(id, "Speaker 1", 1), voiceprint(id, "Speaker 2", 3, person: west),
                voiceprint(id, "Speaker 3", 2, person: south)
            ],
            assignments: [applied(id, "Speaker 2", west), applied(id, "Speaker 3", south)],
            rejections: []
        )
        _ = try store.confirmSpeakerAsNewPerson(meetingID: id, route: .system, label: "Speaker 1", name: "Nova North")

        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: id))
        #expect(try store.meeting(id: id)?.rawTranscript == text)
        #expect(try store.speakerDisplayNames(meetingID: id)
            == ["Speaker 1": "Nova North", "Speaker 2": "Sam South", "Speaker 3": "Wes West"])
        let prints = try store.speakerVoiceprints(meetingID: id)
        #expect(prints.count == 3)
        for index in 1...3 {
            let print = prints.first { $0.speakerLabel == "Speaker \(index)" }
            #expect(print?.embedding == voice(index))
            #expect(print?.confirmed == true)
        }
        #expect(try store.droppedSpeakerNames(meetingID: id).isEmpty)
    }

    @Test("each speaker number is judged by its own lines")
    func renumberedSpeakers() {
        let old = "[10:00:01] You: a\n[10:00:02] Speaker 1: b\n[10:00:03] Speaker 2: c\n[10:00:04] Speaker 1: d"
        func kept(_ new: String) -> Set<String>? { MeetingSplitService.keptSpeakerLabels(from: old, to: new) }
        #expect(kept(old) == nil)
        #expect(kept(old.replacingOccurrences(of: "b\n", with: "another word\n")) == nil)
        #expect(kept("[10:00:02] Speaker 1: b\n[10:00:04] Speaker 1: d") == nil)
        #expect(kept("[00:00:02] Speaker 1: b\n[00:00:03] Speaker 2: c") == [])
        #expect(kept("[10:00:01] You: a\n[10:00:02] Speaker 2: b\n[10:00:03] Speaker 1: c\n[10:00:04] Speaker 2: d") == [])
        #expect(kept("[10:00:01] Others: a") == [])
        #expect(MeetingSplitService.keptSpeakerLabels(from: "[10:00:01] You: a", to: "[00:00:01] You: a") == nil)

        /// One line a second, by the numbers of their speakers.
        func lines(_ numbers: [Int]) -> String {
            numbers.enumerated().map { "[00:00:0\($0.offset)] Speaker \($0.element): x" }.joined(separator: "\n")
        }
        func kept(_ old: [Int], _ new: [Int]) -> Set<String>? {
            MeetingSplitService.keptSpeakerLabels(from: lines(old), to: lines(new))
        }
        // One dominant speaker, two others that trade numbers on the same clock.
        #expect(kept([1, 3, 1, 2, 1, 1, 1], [1, 2, 1, 3, 1, 1, 1]) == ["Speaker 1"])
        // A number that keeps one line of a voice whose other lines went to a new number.
        #expect(kept([1, 1, 1, 1, 2, 2, 2], [1, 1, 1, 1, 2, 3, 3]) == ["Speaker 1"])
        // Half of the lines of a number came from another voice.
        #expect(kept([1, 1, 1, 2, 3], [1, 1, 1, 2, 2]) == ["Speaker 1"])
        // One line the user gave to another speaker takes no name away.
        #expect(kept([1, 1, 1, 2, 2, 2], [1, 1, 1, 1, 2, 2]) == nil)
    }

    // MARK: - Two runs and a run that ended half way

    private func audioFiles(_ store: DictationStore) throws -> [String] {
        try store.recentMeetings(limit: 10).compactMap(\.savedRecordingPath)
    }

    /// Without the lock the second run stopped on the changed transcript, and its cleanup deleted the
    /// parts, the backup and the undo record the first run had just saved.
    @Test("a second split of a meeting that is being split is refused and harms nothing")
    func overlappingRunIsRefused() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        slicer.beforeFirstSlice = {
            #expect(throws: MeetingSplitError.splitRunning) { try split(fixture) }
        }
        let result = try split(fixture, slicer: slicer)
        #expect(result.changed)
        let files = try audioFiles(fixture.store)
        #expect(files.count == 2)
        #expect(files.allSatisfy { FileManager.default.fileExists(atPath: $0) })
        #expect(FileManager.default.fileExists(atPath: try #require(result.backupPath)))
        let left = try FileManager.default.contentsOfDirectory(atPath: fixture.directory.path)
        #expect(!left.contains { $0.hasSuffix(".lock") })
        #expect(try MeetingSplitService(store: fixture.store, slicer: slicer).undo(meetingID: fixture.meetingID))
        #expect(try audioFiles(fixture.store) == [fixture.audioURL.path])
    }

    /// The library can hold another spelling of the name, and the disk opens the same file for both.
    @Test("a split never writes over or removes audio another meeting names", arguments: [
        "recording-part2.m4a", "Recording-Part2.m4a", "recording.split-backup.m4a", "RECORDING.split-backup.m4a"
    ])
    func audioOfAnotherMeetingStays(name: String) throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let taken = fixture.directory.appendingPathComponent(name)
        try Data("other".utf8).write(to: taken)
        _ = try fixture.store.insertMeeting(
            title: "Other", calendarEventID: nil, startTime: fixture.start, endTime: fixture.start.addingTimeInterval(60),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: taken.path
        )
        #expect(throws: (any Error).self) { try split(fixture) }
        #expect(try Data(contentsOf: taken) == Data("other".utf8))
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.savedRecordingPath == fixture.audioURL.path)
    }

    /// The recording of an earlier session stands beside the row, not in it.
    @Test("a split never writes over the recording of an earlier session of another meeting")
    func audioOfAnotherSessionStays() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let taken = fixture.directory.appendingPathComponent("recording-part2.m4a")
        try Data("other".utf8).write(to: taken)
        let other = try fixture.store.insertMeeting(
            title: "Other", calendarEventID: nil, startTime: fixture.start, endTime: fixture.start.addingTimeInterval(60),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
        )
        try fixture.store.addSessionRecording(meetingID: other, path: taken.path)
        #expect(throws: (any Error).self) { try split(fixture) }
        #expect(try Data(contentsOf: taken) == Data("other".utf8))
    }

    @Test("a split never writes over audio another meeting names through a link")
    func linkedAudioOfAnotherMeetingStays() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let taken = fixture.directory.appendingPathComponent("recording-part2.m4a")
        let link = fixture.directory.appendingPathComponent("other.m4a")
        try Data("other".utf8).write(to: taken)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: taken)
        _ = try fixture.store.insertMeeting(
            title: "Other", calendarEventID: nil, startTime: fixture.start, endTime: fixture.start.addingTimeInterval(60),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: link.path
        )
        #expect(throws: (any Error).self) { try split(fixture) }
        #expect(try Data(contentsOf: taken) == Data("other".utf8))
    }

    /// Only the undo record names the copy, and undo removed the record alone. The full audio then
    /// stayed on disk after the meeting was deleted.
    @Test("undo leaves no copy of the audio, and puts it back when the original is gone", arguments: [true, false])
    func undoSettlesTheBackup(originalExists: Bool) throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let audio = try Data(contentsOf: fixture.audioURL)
        let backup = try #require(try split(fixture).backupPath)
        if !originalExists { try FileManager.default.removeItem(at: fixture.audioURL) }
        #expect(try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        #expect(!FileManager.default.fileExists(atPath: backup))
        #expect(try Data(contentsOf: fixture.audioURL) == audio)
        #expect(!FileManager.default.fileExists(atPath: fixture.store.meetingSplitUndoURL(meetingID: fixture.meetingID).path))
    }

    /// The process ended after the record was written and before the commit, so the ids it names went
    /// to the next meeting. Undo deleted that meeting, and a new split answered "Already split".
    @Test("a record whose split was never saved is ignored, and the meeting that has its id stays")
    func leftoverRecordIsIgnored() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let twin = try makeFixture()
        defer { try? FileManager.default.removeItem(at: twin.directory) }
        let planned = try split(twin)
        let record = fixture.store.meetingSplitUndoURL(meetingID: fixture.meetingID)
        try FileManager.default.copyItem(
            at: twin.store.meetingSplitUndoURL(meetingID: twin.meetingID), to: record
        )
        let later = try fixture.store.insertMeeting(
            title: "Later meeting", calendarEventID: nil, startTime: fixture.start.addingTimeInterval(86_400),
            endTime: fixture.start.addingTimeInterval(86_460), rawTranscript: "[10:00:05] You: unrelated",
            formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
        )
        #expect(planned.segmentMeetingIDs == [fixture.meetingID, later])

        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        #expect(try service.undo(meetingID: fixture.meetingID) == false)
        #expect(try fixture.store.meeting(id: later)?.title == "Later meeting")

        let result = try split(fixture)
        #expect(result.changed)
        #expect(!result.segmentMeetingIDs.contains(later))
        #expect(try service.undo(meetingID: fixture.meetingID))
        #expect(try fixture.store.meeting(id: later)?.title == "Later meeting")
        #expect(try fixture.store.recentMeetings(limit: 10).count == 2)
    }

    @Test("undo still works after the audio of the parts was removed from the library")
    func undoWithoutPartAudio() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        for id in try split(fixture).segmentMeetingIDs {
            try fixture.store.updateMeetingSavedRecordingPath(id: id, path: nil)
        }
        #expect(try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        #expect(try audioFiles(fixture.store) == [fixture.audioURL.path])
    }

    /// Undo deleted a later part with everything written there since the split.
    @Test("undo moves the notes and the summary of a later part to the restored meeting")
    func undoKeepsNotesOfLaterParts() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let part = try split(fixture).segmentMeetingIDs[1]
        try fixture.store.updateMeetingTitle(id: part, title: "Second call")
        try fixture.store.updateMeetingManualNotes(id: part, manualNotes: "call back")
        try fixture.store.updateMeetingNotes(id: part, formattedNotes: "Part summary")

        #expect(try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        let restored = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(restored.manualNotes == "## Second call\n\ncall back")
        #expect(restored.formattedNotes == "Original summary\n\n## Second call\n\nPart summary")
        #expect(restored.wordCount == DictationStore.countWords(in: restored.rawTranscript)
            + DictationStore.countWords(in: restored.manualNotes))
    }

    /// Undo dropped every text that began like one the app wrote, also with a line that was corrected in it.
    @Test("undo keeps what was corrected in the text that stands in for the summary of a later part", arguments: [true, false], [true, false])
    func undoKeepsCorrectedStandIn(isEdited: Bool, isFailure: Bool) throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let part = try split(fixture).segmentMeetingIDs[1]
        let transcript = try #require(try fixture.store.meeting(id: part)).rawTranscript
        let standIn = isFailure
            ? MeetingSummaryClient.summaryFailureNotes(transcript: transcript, meetingTitle: "Slack", error: CancellationError())
            : "## Raw Transcript\n\n" + transcript
        let notes = isEdited ? standIn.replacingOccurrences(of: "second line", with: "corrected line") : standIn
        try fixture.store.updateMeetingNotes(id: part, formattedNotes: notes)

        #expect(try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        let restored = try #require(try fixture.store.meeting(id: fixture.meetingID)).formattedNotes
        #expect(restored.contains("corrected line") == isEdited)
        if !isEdited { #expect(restored == "Original summary") }
    }

    @Test("the copy of a recovery follows the first part and comes back with undo")
    func recoveredCopyFollowsTheSplit() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let original = try #require(try fixture.store.meeting(id: fixture.meetingID))
        let opening = "## Raw Transcript\n\nRecovered from live transcript checkpoints after the meeting did not finalize normally.\n\n"
        try fixture.store.updateMeetingNotes(id: fixture.meetingID, formattedNotes: opening + original.rawTranscript)
        _ = try split(fixture)
        let first = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(first.notesState == .rawTranscriptFallback && !first.formattedNotes.contains("last line"))
        #expect(try MeetingSplitService(store: fixture.store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        let restored = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(restored.notesState == .rawTranscriptFallback && restored.formattedNotes.hasSuffix(original.rawTranscript))
    }

    // MARK: - A meeting that was split before

    /// The preview showed new cuts, and applying them answered "Already split" with the old numbers
    /// and an Undo that removed the older split.
    @Test("a split meeting refuses other cuts in the dry run and when applied, and repeats equal ones as a no-op")
    func otherCutsAreRefused() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let slicer = RecordingSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        #expect(try service.savedCuts(meetingID: fixture.meetingID) == nil)
        let first = try split(fixture)
        #expect(try service.savedCuts(meetingID: fixture.meetingID) == [300])

        for apply in [false, true] {
            #expect(throws: MeetingSplitError.alreadySplit([300])) {
                try service.run(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [120], apply: apply))
            }
            let same = try service.run(meetingID: fixture.meetingID, request: MeetingSplitRequest(cuts: [300.4], apply: apply))
            #expect(!same.changed)
            #expect(same.dryRun == !apply)
            #expect(same.segmentMeetingIDs == first.segmentMeetingIDs)
            #expect(same.summaryMessage.hasPrefix("Already split"))
        }
        #expect(slicer.calls.isEmpty)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 2)
    }

    /// The first part ends with half of the silence the cut was made in. A second run found that
    /// rest, while the same request has to give the same split.
    @Test("the same silence request finds the saved split again, and another one is refused")
    func repeatedSilenceRequest() throws {
        let fixture = try makeFixture(audioLength: 600)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try FileManager.default.removeItem(at: fixture.audioURL)
        try writeSilence(seconds: 600, quiet: 180..<420, to: fixture.audioURL)
        let service = MeetingSplitService(store: fixture.store)
        let request = MeetingSplitRequest(detectSilence: true, apply: true)
        let first = try service.run(meetingID: fixture.meetingID, request: request)
        #expect(first.changed)
        #expect(first.plan.cuts == [300])
        let second = try service.run(meetingID: fixture.meetingID, request: request)
        #expect(!second.changed)
        #expect(second.segmentMeetingIDs == first.segmentMeetingIDs)
        #expect(throws: MeetingSplitError.alreadySplit([300])) {
            try service.run(meetingID: fixture.meetingID, request: MeetingSplitRequest(detectSilence: true, minSilence: 500))
        }
    }

    @Test("a deleted later part still leaves the split in place, and undo opens the way to other cuts")
    func deletedLaterPartKeepsTheSplit() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try fixture.store.deleteMeeting(id: split(fixture).segmentMeetingIDs[1])
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        let other = MeetingSplitRequest(cuts: [120], apply: true)
        #expect(throws: MeetingSplitError.alreadySplit([300])) { try service.run(meetingID: fixture.meetingID, request: other) }
        #expect(try service.undo(meetingID: fixture.meetingID))
        #expect(try service.run(meetingID: fixture.meetingID, request: other).plan.cuts == [120])
    }

    /// Undo removed the row of the later part alone. Its own later part stayed beside the whole
    /// meeting, and its undo record kept the text.
    @Test("undo puts a later part that was split again together first")
    func undoOfNestedSplit() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let before = try #require(try fixture.store.meeting(id: fixture.meetingID))
        let part = try split(fixture).segmentMeetingIDs[1]
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        #expect(try service.run(meetingID: part, request: MeetingSplitRequest(cuts: [120], apply: true)).changed)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 3)

        #expect(try service.undo(meetingID: fixture.meetingID))
        #expect(try fixture.store.recentMeetings(limit: 10).map(\.id) == [fixture.meetingID])
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.rawTranscript == before.rawTranscript)
        #expect(!FileManager.default.fileExists(atPath: fixture.store.meetingSplitUndoURL(meetingID: part).path))
    }

    @Test("undo waits for a running pass and never drops a session added after the split", arguments: [0, 1])
    func undoRefusesUnsafeParts(index: Int) throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let part = try split(fixture).segmentMeetingIDs[index]
        let service = MeetingSplitService(store: fixture.store, slicer: RecordingSlicer())
        try fixture.store.updateMeetingStatus(id: part, status: .processing)
        #expect(throws: MeetingSplitError.liveRecording(part)) { try service.undo(meetingID: fixture.meetingID) }
        try fixture.store.updateMeetingStatus(id: part, status: .completed)
        let text = try #require(try fixture.store.meeting(id: part)).rawTranscript + "\n\n— Resumed —\n\n[15:00:00] You: later"
        try fixture.store.updateMeetingTranscript(id: part, rawTranscript: text)
        #expect(throws: MeetingSplitError.resumedSinceSplit) { try service.undo(meetingID: fixture.meetingID) }
        #expect(try fixture.store.meeting(id: part)?.rawTranscript == text)
        #expect(try fixture.store.recentMeetings(limit: 10).count == 2)
    }

    /// The inner undo commits first. The old code refused only after it, so the inner parts were joined,
    /// their corrections were gone and no record was left to split them again.
    @Test("a refused undo leaves a later part that was split again as it is", arguments: [0, 1, 2])
    func refusedUndoLeavesNestedSplit(unsafePart: Int) throws {
        let fixture = try makeFixture(transcript: """
        [10:00:05] You: a
        [10:02:00] You: b
        [10:05:30] You: c
        [10:06:30] You: d
        [10:08:00] You: e
        """)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let id = fixture.meetingID
        let service = MeetingSplitService(store: store, slicer: RecordingSlicer())
        let outer = try split(fixture).segmentMeetingIDs
        let part = outer[1]
        let inner = try service.run(meetingID: part, request: MeetingSplitRequest(cuts: [120], apply: true)).segmentMeetingIDs[1]
        try store.updateMeetingTranscript(id: inner, rawTranscript: "[10:08:00] You: corrected")
        // The first part, the first half of the inner split and its second half.
        let meetings = outer + [inner]
        let resumed = meetings[unsafePart]
        let text = try #require(try store.meeting(id: resumed)).rawTranscript + "\n\n— Resumed —\n\n[15:00:00] You: later"
        try store.updateMeetingTranscript(id: resumed, rawTranscript: text)
        let before = try meetings.map { try #require(try store.meeting(id: $0)) }
        let record = try Data(contentsOf: store.meetingSplitUndoURL(meetingID: part))

        #expect(throws: MeetingSplitError.resumedSinceSplit) { try service.undo(meetingID: id) }
        let after = try meetings.map { try #require(try store.meeting(id: $0)) }
        #expect(after.map(\.rawTranscript) == before.map(\.rawTranscript))
        #expect(after.map(\.title) == before.map(\.title))
        #expect(after.map(\.savedRecordingPath) == before.map(\.savedRecordingPath))
        #expect(try Data(contentsOf: store.meetingSplitUndoURL(meetingID: part)) == record)

        try store.updateMeetingTranscript(id: resumed, rawTranscript: "[10:00:05] You: a")
        try store.updateMeetingStatus(id: resumed, status: .processing)
        #expect(throws: MeetingSplitError.liveRecording(resumed)) { try service.undo(meetingID: id) }
        #expect(try Data(contentsOf: store.meetingSplitUndoURL(meetingID: part)) == record)
        try store.updateMeetingStatus(id: resumed, status: .completed)
        #expect(try service.undo(meetingID: id))
        #expect(try store.recentMeetings(limit: 10).map(\.id) == [id])
    }

    /// The live model wrote nothing in the resumed part, so its audio is all there is of it.
    @Test("undo is refused while a part has a resumed recording without text", arguments: [0, 1])
    func undoRefusesSilentResumedPart(index: Int) throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let part = try split(fixture).segmentMeetingIDs[index]
        let path = fixture.directory.appendingPathComponent("resumed.m4a").path
        let text = try store.prepareMeetingForResume(id: part)
        try store.completeLiveMeeting(
            id: part, title: "Slack", calendarEventID: nil, startTime: fixture.start,
            endTime: fixture.start.addingTimeInterval(600), rawTranscript: text, formattedNotes: "", micAudioPath: nil,
            systemAudioPath: nil, savedRecordingPath: path
        )
        #expect(throws: MeetingSplitError.resumedSinceSplit) {
            try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID)
        }
        #expect(try store.meeting(id: part)?.savedRecordingPath == path)
    }

    /// The store knows a recording by its path, and a split gives the row another file.
    @Test("each part and the restored meeting still know that their recording holds their text")
    func partsKeepThePlaceOfTheirRecording() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        func holdsText(_ id: Int64) throws -> Bool {
            try store.recordingHoldsTranscript(of: #require(try store.meeting(id: id)))
        }
        #expect(try holdsText(fixture.meetingID))
        for id in try split(fixture).segmentMeetingIDs { #expect(try holdsText(id)) }
        #expect(try MeetingSplitService(store: store, slicer: RecordingSlicer()).undo(meetingID: fixture.meetingID))
        #expect(try holdsText(fixture.meetingID))
    }

    // MARK: - Part files

    /// The slicer writes M4A for everything that is not WAV, and the system refuses that under `.mp3`.
    @Test("a part of an MP3 is named M4A and a part of a WAV stays WAV", arguments: [
        ("call.mp3", "call-part2.m4a"), ("call.m4a", "call-part2.m4a"), ("call.mp4", "call-part2.m4a"),
        ("call", "call-part2.m4a"), ("call.WAV", "call-part2.WAV"), ("call.v2.wav", "call.v2-part2.wav")
    ])
    func partNames(source: String, part: String) {
        #expect(MeetingSplitService.partPath("/audio/\(source)", index: 1) == "/audio/\(part)")
    }

    @Test("a real export writes both part kinds, and a refused one names its file and reason")
    func realExport() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-slice-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = directory.appendingPathComponent("call.wav")
        try writeSilence(seconds: 4, quiet: 0..<0, to: source)
        let slicer = AVFoundationMeetingAudioSlicer()
        for name in ["part.wav", "part.m4a"] {
            let part = directory.appendingPathComponent(name)
            try slicer.slice(sourceURL: source, destinationURL: part, start: 1, end: 3)
            let length = try #require(MeetingSilenceScanner.duration(of: part))
            #expect(abs(length - 2) < 0.2)
        }
        do {
            try slicer.slice(sourceURL: source, destinationURL: directory.appendingPathComponent("part.mp3"), start: 1, end: 3)
            Issue.record("expected the system to refuse M4A under an MP3 name")
        } catch let error as MeetingSplitError {
            guard case .audioNotWritten(let name, let reason) = error else { Issue.record("wrong error \(error)"); return }
            #expect(name == "part.mp3")
            #expect(!reason.isEmpty)
        }
    }
}
