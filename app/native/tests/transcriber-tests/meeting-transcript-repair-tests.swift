// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Transcript Repair Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import FluidAudio
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberCLI
@testable import TranscriberApp

@Suite("Meeting transcript repair")
struct MeetingTranscriptRepairTests {
    private let echoText = "we will review the quarterly budget tomorrow morning"
    private let localText = "i will bring the lantern sketches to the table"

    private var standardTranscript: String {
        [
            "[10:00:00] Speaker 1: \(echoText)",
            "[10:00:04] You: \(echoText)",
            "[10:00:09] You: \(localText)",
        ].joined(separator: "\n")
    }

    private func makeFixture(
        transcript: String,
        savedRecordingPath: String? = nil
    ) throws -> (store: DictationStore, meetingID: Int64, directory: URL, support: URL) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcript-repair-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let support = directory.appendingPathComponent("support", isDirectory: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let meetingID = try store.insertMeeting(
            title: "Synthetic repair fixture",
            calendarEventID: nil,
            startTime: Date(timeIntervalSince1970: 1_700_000_000),
            endTime: Date(timeIntervalSince1970: 1_700_000_060),
            rawTranscript: transcript,
            formattedNotes: "## Summary\n- Unchanged notes",
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: savedRecordingPath
        )
        return (store, meetingID, directory, support)
    }

    private func backupFiles(in support: URL) -> [URL] {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: support,
            includingPropertiesForKeys: nil
        ) else { return [] }
        return urls.filter { $0.lastPathComponent.hasPrefix("transcript-backup-") }
    }

    @Test("dry run reports the same counts and writes nothing")
    func dryRunReportsCountsWithoutWriting() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let request = MeetingTranscriptRepairRequest(mode: .filter, apply: false)

        let dry = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: request,
            supportDirectory: fixture.support
        )
        #expect(!dry.applied)
        #expect(dry.backup == nil)
        #expect(dry.keptMicLines == 1)
        #expect(dry.droppedLines == 1)
        #expect(dry.droppedWords == 8)
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript == standardTranscript)

        let applied = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )
        #expect(applied.keptMicLines == dry.keptMicLines)
        #expect(applied.droppedLines == dry.droppedLines)
        #expect(applied.droppedWords == dry.droppedWords)
    }

    @Test("apply writes one backup and one transcript change and prints the undo")
    func applyWritesOneBackupAndOneTranscriptChange() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )

        #expect(result.applied)
        #expect(result.mode == "filter")
        let backup = try #require(result.backup)
        #expect(try String(contentsOfFile: backup, encoding: .utf8) == standardTranscript)
        #expect(result.undo.contains(backup))
        #expect(backupFiles(in: fixture.support).count == 1)

        let updated = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(updated.rawTranscript.contains("[10:00:00] Speaker 1: \(echoText)"))
        #expect(updated.rawTranscript.contains("[10:00:09] You: \(localText)"))
        #expect(!updated.rawTranscript.contains("[10:00:04] You: \(echoText)"))
        #expect(updated.formattedNotes == "## Summary\n- Unchanged notes")
    }

    @Test("a second apply is a no-op and writes no backup")
    func secondApplyIsANoOp() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let request = MeetingTranscriptRepairRequest(mode: .filter, apply: true)

        _ = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: request,
            supportDirectory: fixture.support
        )
        let afterFirst = try #require(try fixture.store.meeting(id: fixture.meetingID)).rawTranscript
        let second = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: request,
            supportDirectory: fixture.support
        )

        #expect(!second.applied)
        #expect(second.backup == nil)
        #expect(backupFiles(in: fixture.support).count == 1)
        let afterSecond = try #require(try fixture.store.meeting(id: fixture.meetingID)).rawTranscript
        #expect(afterSecond == afterFirst)
    }

    @Test("a missing recording in recording mode refuses with a fix and writes nothing")
    func missingRecordingInRecordingModeRefuses() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        do {
            _ = try await MeetingTranscriptRepair.repair(
                store: fixture.store,
                meetingID: fixture.meetingID,
                request: MeetingTranscriptRepairRequest(mode: .recording, apply: true),
                supportDirectory: fixture.support
            )
            Issue.record("Expected a missing recording refusal")
        } catch let error as MeetingTranscriptRepairError {
            #expect(error == .missingRecording(fixture.meetingID))
            #expect(error.errorDescription?.contains("recording") == true)
            #expect(error.recoverySuggestion?.contains("--mode filter") == true)
        }
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript == standardTranscript)
    }

    private func makeStereoFile() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcript-repair-audio-\(UUID().uuidString).wav")
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 2))
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 800))
        buffer.frameLength = 800
        try AVAudioFile(forWriting: url, settings: format.settings).write(from: buffer)
        return url
    }

    /// The pass numbers the speakers by what it hears first. The names stayed on the old numbers, so a
    /// name stood on the words of another voice.
    @Test("a repair from the recording moves each name with its voice, or lists it as not matched", arguments: [true, false])
    func recordingModeMovesNames(hearsVoices: Bool) async throws {
        func vector(_ index: Int) -> [Float] {
            var values = [Float](repeating: 0, count: SpeakerVoiceprintModel.dimension)
            values[index] = 1
            return values
        }
        func segment(_ id: String, _ start: Float) -> TimedSpeakerSegment {
            TimedSpeakerSegment(speakerId: id, embedding: [], startTimeSeconds: start, endTimeSeconds: start + 5, qualityScore: 1)
        }
        let audioURL = try makeStereoFile()
        defer { try? FileManager.default.removeItem(at: audioURL) }
        let fixture = try makeFixture(
            transcript: "[00:00:00] Speaker 1: hello from the north\n[00:00:05] Speaker 2: hello from the south",
            savedRecordingPath: audioURL.path
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let meetingID = fixture.meetingID
        _ = try store.insertSpeakerVoiceprints([1, 2].map { number in
            SpeakerVoiceprint(
                meetingID: meetingID, route: .system, speakerLabel: "Speaker \(number)", speakerKey: "system:\(number)",
                embedding: vector(number), modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: 30
            )
        })
        let person = try store.confirmSpeakerAsNewPerson(
            meetingID: meetingID, route: .system, label: "Speaker 1", name: "Nova North"
        )
        // Speaker 2 of the first pass is heard first now.
        let routes = hearsVoices ? [SpeakerRoutePrints(
            route: .system,
            prints: [
                "a": SpeakerPrint(embedding: vector(2), speechSeconds: 30, longestStart: 0, longestEnd: 5),
                "b": SpeakerPrint(embedding: vector(1), speechSeconds: 30, longestStart: 5, longestEnd: 10),
            ],
            segments: [segment("a", 0), segment("b", 5)]
        )] : []
        let result = try await MeetingTranscriptRepair.repair(
            store: store,
            meetingID: meetingID,
            request: MeetingTranscriptRepairRequest(mode: .recording, apply: true, force: true),
            supportDirectory: fixture.support,
            recordingPass: { _ in .init(
                transcript: "[00:00:00] Speaker 1: hello from the south\n[00:00:05] Speaker 2: hello from the north",
                routes: routes
            ) },
            beforeCommit: nil
        )
        #expect(result.applied)
        let names: [String: String] = hearsVoices ? ["Speaker 2": "Nova North"] : [:]
        let unplaced: [String] = hearsVoices ? [] : [person]
        #expect(try store.speakerDisplayNames(meetingID: meetingID) == names)
        #expect(try store.droppedSpeakerNames(meetingID: meetingID).map(\.personID) == unplaced)
    }

    /// The recording of a resumed meeting holds one session. The old code wrote its text over all of them.
    /// The pass covers the session it replaces, because a pass that hears only part of a session is
    /// added beside the stored text instead of written over it.
    @Test("a repair from the recording keeps the text of an earlier session")
    func recordingModeKeepsEarlierSession() async throws {
        let earlier = "[09:00:00] You: the garden needs a fence before the first frost comes"
        let heard = "[00:00:00] Speaker 1: \(echoText)\n[00:00:09] Speaker 2: \(localText)"
        let (result, transcript) = try await repairResumedMeeting(earlier: earlier, heard: heard)
        #expect(result.applied && result.notice == nil)
        #expect(transcript == "\(earlier)\n\n— Resumed —\n\n\(heard)")
    }

    /// The library does not know which session the recording holds and the words match neither. The old
    /// code wrote over the last one.
    @Test("a repair from a recording of an unknown session adds its text and says so")
    func recordingModeAddsUnknownSession() async throws {
        let earlier = "[09:00:00] You: \(localText)"
        let (result, transcript) = try await repairResumedMeeting(earlier: earlier, heard: "[00:00:00] Speaker 7: iets in een andere taal")
        #expect(result.applied && result.notice == MeetingResumePolicy.unknownSessionNotice)
        #expect(transcript.hasPrefix("\(earlier)\n\n— Resumed —\n\n\(standardTranscript)\n\n— Resumed —\n\n"))
        #expect(transcript.hasSuffix("iets in een andere taal"))
    }

    private func repairResumedMeeting(
        earlier: String, heard: String
    ) async throws -> (result: MeetingTranscriptRepairResult, transcript: String) {
        let audioURL = try makeStereoFile()
        defer { try? FileManager.default.removeItem(at: audioURL) }
        let fixture = try makeFixture(
            transcript: "\(earlier)\n\n— Resumed —\n\n\(standardTranscript)", savedRecordingPath: audioURL.path
        )
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .recording, apply: true, force: true),
            supportDirectory: fixture.support,
            recordingPass: { _ in .init(transcript: heard) },
            beforeCommit: nil
        )
        return (result, try #require(try fixture.store.meeting(id: fixture.meetingID)).rawTranscript)
    }

    private func repairFromRecording(
        _ fixture: (store: DictationStore, meetingID: Int64, directory: URL, support: URL), hearing text: String
    ) async throws -> String {
        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .recording, apply: true, force: true),
            supportDirectory: fixture.support,
            recordingPass: { _ in .init(transcript: "[00:00:00] Speaker 1: \(text)") },
            beforeCommit: nil
        )
        #expect(result.applied)
        return try #require(try fixture.store.meeting(id: fixture.meetingID)).rawTranscript
    }

    /// The live model wrote nothing in the resumed part, so no separator told of it. The old code took the
    /// one session with text for the one in the recording, and the first text was gone.
    @Test("a repair adds the text of a resumed part that had none, and replaces it the next time")
    func recordingModeAddsSilentResumedPart() async throws {
        let audioURL = try makeStereoFile()
        defer { try? FileManager.default.removeItem(at: audioURL) }
        let fixture = try makeFixture(transcript: standardTranscript, savedRecordingPath: "/fixture/first.m4a")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let prior = try fixture.store.prepareMeetingForResume(id: fixture.meetingID)
        try fixture.store.completeLiveMeeting(
            id: fixture.meetingID, title: "Synthetic repair fixture", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(120), rawTranscript: prior, formattedNotes: "", micAudioPath: nil,
            systemAudioPath: nil, savedRecordingPath: audioURL.path
        )

        #expect(try await repairFromRecording(fixture, hearing: "the garden needs a fence")
            == "\(standardTranscript)\n\n— Resumed —\n\n[00:00:00] Speaker 2: the garden needs a fence")
        #expect(try await repairFromRecording(fixture, hearing: "somebody paints it green")
            == "\(standardTranscript)\n\n— Resumed —\n\n[00:00:00] Speaker 2: somebody paints it green")
    }

    /// After a crash the row still names the first recording. In other words than before no session
    /// matched, and the old code put a second copy of the first session over the only text of the last.
    @Test("a repair after a crash in the resumed part replaces the first session, also in other words")
    func recordingModeAfterCrashKeepsResumedText() async throws {
        let audioURL = try makeStereoFile()
        defer { try? FileManager.default.removeItem(at: audioURL) }
        let fixture = try makeFixture(transcript: standardTranscript, savedRecordingPath: audioURL.path)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        _ = try fixture.store.prepareMeetingForResume(id: fixture.meetingID)
        try fixture.store.appendLiveTranscriptCheckpoints(meetingID: fixture.meetingID, entries: [
            LiveTranscriptCheckpointEntry(timestampLabel: "11:00:00", speaker: "You", startSeconds: 1, endSeconds: 3, text: "the resumed words")
        ])
        #expect(try fixture.store.recoverLiveMeetingFromTranscriptCheckpoints(id: fixture.meetingID))

        #expect(try await repairFromRecording(fixture, hearing: "wij bekijken morgen de begroting")
            == "[00:00:00] Speaker 1: wij bekijken morgen de begroting\n\n— Resumed —\n\n[11:00:00] You: the resumed words")
    }

    @Test("a meeting that is recorded or transcribed is refused before anything is read or written")
    func meetingInProgressIsRefused() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        for status in [MeetingStatus.recording, .processing] {
            try fixture.store.updateMeetingStatus(id: fixture.meetingID, status: status)
            await #expect(throws: MeetingTranscriptRepairError.meetingInProgress(fixture.meetingID)) {
                try await MeetingTranscriptRepair.repair(
                    store: fixture.store,
                    meetingID: fixture.meetingID,
                    request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
                    supportDirectory: fixture.support
                )
            }
        }
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.rawTranscript == standardTranscript)
        #expect(backupFiles(in: fixture.support).isEmpty)
    }

    /// The recording can start while the repair is worked out, so the write asks once more.
    @Test("a meeting resumed during the repair keeps its text and leaves no backup")
    func meetingResumedDuringRepairIsRefused() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let meetingID = fixture.meetingID
        await #expect(throws: MeetingTranscriptRepairError.meetingInProgress(meetingID)) {
            try await MeetingTranscriptRepair.repair(
                store: store,
                meetingID: meetingID,
                request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
                supportDirectory: fixture.support,
                recordingPass: nil,
                beforeCommit: { _ = try store.prepareMeetingForResume(id: meetingID) }
            )
        }
        #expect(try store.meeting(id: meetingID)?.rawTranscript == standardTranscript)
        #expect(backupFiles(in: fixture.support).isEmpty)
    }

    /// Both sessions count from zero after a full pass. The old code read them as one timeline: it
    /// moved lines of the second session into the first, and deleted a line for call speech of the
    /// other session.
    @Test("a repair filters each session of a resumed meeting alone")
    func filterModeKeepsSessionsApart() async throws {
        let second = "[00:00:00] Speaker 1: shall we start with the garden plans\n[00:00:04] You: \(echoText)"
        let first = "[00:00:00] Speaker 1: \(echoText)\n[00:00:04] You: \(echoText)\n[00:00:09] You: \(localText)"
        let fixture = try makeFixture(transcript: "\(first)\n\n— Resumed —\n\n\(second)")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )
        #expect(result.applied)
        #expect(result.droppedLines == 1)
        #expect(result.totalMicLines == 3)
        let updated = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(updated.rawTranscript
            == "[00:00:00] Speaker 1: \(echoText)\n[00:00:09] You: \(localText)\n\n— Resumed —\n\n\(second)")
    }

    /// Lines were found again by their time. Two lines in one second changed places and one counted
    /// as dropped, and a line of several sentences was cut apart although every sentence stayed.
    @Test("a transcript without bleed stays exactly as it is")
    func filterModeLeavesCleanTranscriptAlone() async throws {
        let transcript = [
            "[10:00:00] Speaker 1: shall we start with the garden plans",
            "[10:00:02] You: Yes, let us do that. The lantern sketches are ready. I will show them now.",
            "[10:00:02] You: One moment please, the file is still opening.",
            "",
            "[10:00:03] Speaker 1: take all the time you need",
        ].joined(separator: "\n")
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )
        #expect(!result.applied)
        #expect(result.keptMicLines == 2)
        #expect(result.droppedLines == 0)
        #expect(try fixture.store.meeting(id: fixture.meetingID)?.rawTranscript == transcript)
        #expect(backupFiles(in: fixture.support).isEmpty)
    }

    /// A line that loses one of its sentences keeps the others.
    @Test("a mixed line loses only the sentence that repeats the call")
    func filterModeKeepsLocalSentenceOfMixedLine() async throws {
        let transcript = [
            "[10:00:00] Speaker 1: \(echoText)",
            "[10:00:01] You: \(echoText). \(localText).",
        ].joined(separator: "\n")
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )
        #expect(result.applied)
        #expect(result.droppedSentences == 1)
        #expect(result.droppedLines == 0)
        let text = try #require(try fixture.store.meeting(id: fixture.meetingID)).rawTranscript
        let lines = text.components(separatedBy: "\n")
        #expect(lines.count == 2)
        #expect(lines.last?.hasSuffix("You: \(localText).") == true)
    }

    private func unsafeTranscript() -> String {
        [
            "[10:00:00] Speaker 1: we will review the quarterly budget tomorrow morning with the whole team",
            "[10:00:04] You: we will review the quarterly budget tomorrow morning with the whole team",
            "[10:00:09] You: i will bring sketches",
        ].joined(separator: "\n")
    }

    @Test("a drop above 60 percent of microphone words refuses without force")
    func dropAboveSixtyPercentRefusesWithoutForce() async throws {
        let transcript = unsafeTranscript()
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        do {
            _ = try await MeetingTranscriptRepair.repair(
                store: fixture.store,
                meetingID: fixture.meetingID,
                request: MeetingTranscriptRepairRequest(mode: .filter, apply: true, force: false),
                supportDirectory: fixture.support
            )
            Issue.record("Expected the 60 percent guard to refuse")
        } catch let error as MeetingTranscriptRepairError {
            #expect(error == .unsafeDrop(droppedWords: 12, totalMicWords: 16))
            #expect(error.errorDescription?.contains("60 percent") == true)
            #expect(error.recoverySuggestion?.contains("--force") == true)
        }
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript == transcript)
    }

    @Test("force applies a repair above 60 percent of microphone words")
    func forceAppliesRepairAboveSixtyPercentDrop() async throws {
        let transcript = unsafeTranscript()
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true, force: true),
            supportDirectory: fixture.support
        )
        #expect(result.applied)
        #expect(result.droppedWords == 12)
        #expect(result.backup != nil)
        #expect(backupFiles(in: fixture.support).count == 1)
        let updated = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(updated.rawTranscript.contains("[10:00:09] You: i will bring sketches"))
        #expect(!updated.rawTranscript.contains("[10:00:04] You:"))
    }

    @Test("a stale transcript fails the compare-and-swap refusal and removes the backup")
    func staleTranscriptCompareAndSwapRefuses() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let meetingID = fixture.meetingID

        do {
            _ = try await MeetingTranscriptRepair.repair(
                store: store,
                meetingID: meetingID,
                request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
                supportDirectory: fixture.support,
                recordingPass: nil,
                beforeCommit: {
                    try store.updateMeetingTranscript(id: meetingID, rawTranscript: "changed after the read")
                }
            )
            Issue.record("Expected a stale transcript refusal")
        } catch let error as MeetingTranscriptRepairError {
            #expect(error == .staleTranscript)
        }
        #expect(backupFiles(in: fixture.support).isEmpty)
        let current = try #require(try store.meeting(id: meetingID))
        #expect(current.rawTranscript == "changed after the read")
    }

    @Test("filter mode keeps in-person mic-only transcript lines")
    func filterModeKeepsInPersonMicOnlyTranscriptLines() async throws {
        let transcript = [
            "[10:00:00] You: i will bring the lantern sketches",
            "[10:00:05] You: we can meet at the north entrance",
        ].joined(separator: "\n")
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )
        #expect(result.keptMicLines == 2)
        #expect(result.droppedLines == 0)
        #expect(result.droppedWords == 0)
        #expect(!result.applied)
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript.contains("[10:00:00] You: i will bring the lantern sketches"))
        #expect(unchanged.rawTranscript.contains("[10:00:05] You: we can meet at the north entrance"))
    }

    @Test("repair result follows the CLI JSON envelope")
    func repairResultFollowsCLIJSONEnvelope() throws {
        let result = MeetingTranscriptRepairResult(
            applied: true,
            mode: "filter",
            keptLines: 1,
            droppedLines: 1,
            totalMicLines: 2,
            keptMicLines: 1,
            droppedSentences: 1,
            droppedWords: 8,
            droppedCharacters: 55,
            backup: "/tmp/transcript-backup-42-before-bleed.txt",
            undo: "Undo: restore /tmp/transcript-backup-42-before-bleed.txt as the meeting transcript."
        )
        let envelope = SuccessEnvelope(
            command: "transcriber-cli meetings repair-transcript",
            data: result,
            meta: MetaBody(schemaVersion: 1, generatedAt: "2026-12-16T00:00:00Z", dbPath: "/tmp/transcriber.db", warnings: [])
        )
        let data = try JSONEncoder().encode(envelope)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["ok"] as? Bool == true)
        #expect(json["command"] as? String == "transcriber-cli meetings repair-transcript")
        let payload = try #require(json["data"] as? [String: Any])
        #expect(payload["applied"] as? Bool == true)
        #expect(payload["mode"] as? String == "filter")
        #expect(payload["keptLines"] as? Int == 1)
        #expect(payload["droppedLines"] as? Int == 1)
        #expect(payload["droppedWords"] as? Int == 8)
        #expect((payload["backup"] as? String)?.contains("transcript-backup") == true)
        #expect((payload["undo"] as? String)?.contains("transcript-backup") == true)
        let meta = try #require(json["meta"] as? [String: Any])
        #expect(meta["schemaVersion"] as? Int == 1)
    }
}
