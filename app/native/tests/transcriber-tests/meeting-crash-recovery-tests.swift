// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Crash Recovery Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import SQLite3
import Testing
import TranscriberCore
@testable import TranscriberApp

/// Recordings a crash, a force quit or a power loss left behind, and what the next launch does.
@Suite("Meeting crash recovery", .serialized)
@MainActor
struct MeetingCrashRecoveryTests {
    /// One library with its support folder. Each `launch` is a fresh controller on the same files.
    @MainActor
    private final class Library {
        let root: URL
        let store: DictationStore
        var policy: MeetingRecordingSavePolicy
        var recordings: URL { MeetingRecordingWriter.recordingsDirectory(in: root) }

        init(policy: MeetingRecordingSavePolicy) throws {
            root = FileManager.default.temporaryDirectory
                .appendingPathComponent("meeting-crash-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            store = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
            try store.migrateIfNeeded()
            self.policy = policy
        }

        deinit { try? FileManager.default.removeItem(at: root) }

        func controller() -> TranscriberController {
            let controller = TranscriberController(
                runtime: RuntimePaths(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
                dictationStore: store, configStore: makeTestConfigStore(supportDirectory: root)
            )
            controller.updateConfig {
                $0.meetingRecordingSavePolicy = policy
                $0.meetingRecordingFileFormat = MeetingRecordingFileFormat.wav.rawValue
            }
            return controller
        }

        /// The recording part of the launch, in its order.
        @discardableResult
        func launch(answer: Bool? = nil, asked: Questions? = nil) -> TranscriberController {
            let controller = controller()
            controller.askAboutMeetingRecording = { _, interrupted in
                asked?.interrupted.append(interrupted)
                return answer ?? true
            }
            controller.recoverRetainedMeetingRecordings()
            controller.recoverStaleLiveMeetings()
            return controller
        }

        func liveMeeting(_ title: String = "Made up") throws -> Int64 {
            try store.createLiveMeeting(title: title, calendarEventID: nil, startTime: Date())
        }

        /// What the disk holds after a crash: samples behind the header of an empty file, and one
        /// byte of a frame that was not written to its end.
        func leaveHalfWrittenRecording(for id: Int64, frames: Int, value: Int16 = 1200) throws -> URL {
            let file = try #require(controller().recoverableMeetingRecording(id: id, title: "Made up"))
            try FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
            try file.reference.write(beside: file.url)
            var data = WavWriter.header(dataSize: 0, channels: 2)
            [Int16](repeating: value, count: frames * 2).withUnsafeBufferPointer { data.append(Data(buffer: $0)) }
            data.append(7)
            try data.write(to: file.url)
            return file.url
        }

        /// Which session of its meeting a recording holds.
        func place(of path: String, in id: Int64) throws -> RecordedSession {
            try store.recordedSession(meetingID: id, path: path, transcript: #require(try store.meeting(id: id)).rawTranscript)
        }

        /// What a stop writes that could not save its recording, for example on a full disk.
        func stopWithFailedSave(of id: Int64, transcript: String, recording: URL, start: Date = Date()) throws {
            _ = try controller().persistCompletedMeetingResult(
                MeetingSessionResult(
                    title: "Made up", originalTitle: "Made up", calendarEventID: nil,
                    startTime: start, endTime: start.addingTimeInterval(5), durationSeconds: 5,
                    rawTranscript: transcript, formattedNotes: "Notes",
                    retainedRecordingURL: recording, retainedRecordingError: nil,
                    systemRecordingURL: nil, templateSnapshot: MeetingTemplates.auto.snapshot),
                existingMeetingID: id,
                preparedRecordingSave: PreparedMeetingRecordingSave(
                    path: nil, error: .failedToSaveRecording(underlying: CocoaError(.fileWriteOutOfSpace))))
        }

        func savedRecording(of id: Int64) throws -> URL? {
            try store.meeting(id: id)?.savedRecordingPath.map { URL(fileURLWithPath: $0) }
        }

        func names() -> [String] {
            ((try? FileManager.default.contentsOfDirectory(atPath: recordings.path)) ?? []).sorted()
        }
    }

    @MainActor
    private final class Questions { var interrupted: [Bool] = [] }

    private func frames(_ url: URL) throws -> Int64 { try AVAudioFile(forReading: url).length }

    private func waitUntil(_ condition: () throws -> Bool) async throws {
        for _ in 0..<500 where try !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(try condition())
    }

    private func session(_ producer: ContractProducer, policy: MeetingRecordingSavePolicy,
                         mode: MeetingCaptureMode) -> MeetingSession {
        var config = AppConfig()
        config.meetingRecordingSavePolicy = policy
        return MeetingSession(
            title: "Made up", calendarEventID: nil, backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: FileManager.default.temporaryDirectory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: config, templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: TranscriptionCoordinator(),
            meetingMicRecorder: RouteAwareMeetingMicRecorder(systemDefaultRecorder:
                StreamingMeetingMicRecorderAdapter(recorder: producer, kind: .systemDefaultStreaming)),
            systemAudioCapture: ContractSystemAudio(), captureMode: mode,
            aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor())
        )
    }

    @Test("An in-person recording that is cut off is attached and plays after the next launch")
    func realHalfWrittenRecordingIsRecovered() async throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        let file = try #require(library.controller().recoverableMeetingRecording(id: id, title: "Made up"))
        let producer = ContractProducer(useQueue: false)
        let session = session(producer, policy: .always, mode: .inPerson)
        session.recoverableRecording = file
        try await session.testingStartCapture()
        let start = MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time()) - 8 * 16_000
        for index in 0..<250 {
            try producer.emit(Array(repeating: 4, count: 512), at: start + Int64(index * 512))
        }
        // Read what a crash would leave now, with the writer still open and its header still empty.
        var written = Data()
        try await waitUntil {
            session.testingPipelineBarrier()
            written = try Data(contentsOf: file.url)
            return written.count > 44 + 4 * 16_000
        }
        #expect(written.prefix(44) == WavWriter.header(dataSize: 0, channels: 2))
        let reference = try Data(contentsOf: MeetingRecordingRecoveryReference.url(for: file.url))
        session.discard()
        await session.testingWaitForDiscard()
        #expect(library.names().isEmpty)
        try written.write(to: file.url)
        try reference.write(to: MeetingRecordingRecoveryReference.url(for: file.url))

        library.launch()
        let saved = try #require(try library.savedRecording(of: id))
        #expect(saved.lastPathComponent == file.url.lastPathComponent)
        #expect(try frames(saved) == Int64((written.count - 44) / 4))
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: AVAudioFile(forReading: saved).processingFormat, frameCapacity: 64))
        try AVAudioFile(forReading: saved).read(into: buffer, frameCount: 64)
        #expect(buffer.floatChannelData![0][10] > 0.2)
        #expect(buffer.floatChannelData![1][10] == 0)
        #expect(library.names() == [file.url.lastPathComponent])
        #expect(try library.store.meeting(id: id)?.status == .failed)
    }

    @Test("Quitting during a recording leaves its audio, its reference and its live text for the next launch")
    func quitKeepsTheRecording() async throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        try library.store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
            LiveTranscriptCheckpointEntry(timestampLabel: "10:00:00", speaker: "You", startSeconds: 0, endSeconds: 2, text: "Apples")
        ])
        let file = try #require(library.controller().recoverableMeetingRecording(id: id, title: "Made up"))
        let producer = ContractProducer(useQueue: false)
        let session = session(producer, policy: .always, mode: .inPerson)
        session.recoverableRecording = file
        try await session.testingStartCapture()
        let start = MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time()) - 8 * 16_000
        for index in 0..<250 {
            try producer.emit(Array(repeating: 4, count: 512), at: start + Int64(index * 512))
        }
        try await waitUntil {
            session.testingPipelineBarrier()
            return try Data(contentsOf: file.url).count > 44 + 4 * 16_000
        }
        await session.endKeepingRecording()
        // A header that names its length: the file was closed and not only left behind.
        #expect(try Data(contentsOf: file.url).prefix(44) != WavWriter.header(dataSize: 0, channels: 2))
        #expect(MeetingRecordingRecoveryReference.read(beside: file.url)?.isInterrupted == true)

        library.launch()
        let meeting = try #require(try library.store.meeting(id: id))
        #expect(meeting.savedRecordingPath == file.url.path)
        #expect(meeting.rawTranscript.contains("Apples"))
        #expect(meeting.status == .completed)
        #expect(try frames(file.url) > 0)
    }

    @Test("The question before quitting names the audio only when it is kept")
    func quitQuestionNamesTheAudio() {
        #expect(TranscriberController.quitWhileRecordingText(keepsAudio: true).contains("audio recorded so far come back"))
        #expect(TranscriberController.quitWhileRecordingText(keepsAudio: false).contains("set to Never"))
    }

    /// The old code deleted a new meeting without notes, and restored a resumed one, with their live text.
    @Test("A stop whose save fails keeps the live text", arguments: [true, false])
    func failedSaveKeepsLiveText(resumed: Bool) throws {
        let library = try Library(policy: .never)
        let id: Int64
        if resumed {
            id = try interruptedResume(in: library, text: "Pears").id
        } else {
            id = try library.liveMeeting()
            try library.store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
                LiveTranscriptCheckpointEntry(timestampLabel: "10:00:00", speaker: "You", startSeconds: 0, endSeconds: 2, text: "Pears")
            ])
        }
        try library.store.updateMeetingStatus(id: id, status: .processing)

        // The library cannot be written yet: the row and its live text wait for the next launch.
        var db: OpaquePointer?
        #expect(sqlite3_open(library.store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        #expect(sqlite3_exec(db, "CREATE TRIGGER fail_save BEFORE UPDATE OF raw_transcript ON meetings BEGIN SELECT RAISE(FAIL, 'busy'); END;", nil, nil, nil) == SQLITE_OK)
        library.controller().resolveLiveMeetingAfterStopFailure(id: id)
        #expect(try library.store.meeting(id: id)?.status == .processing)
        #expect(try library.store.liveTranscriptCheckpointText(meetingID: id) != nil)
        #expect(sqlite3_exec(db, "DROP TRIGGER fail_save", nil, nil, nil) == SQLITE_OK)

        library.controller().resolveLiveMeetingAfterStopFailure(id: id)
        let meeting = try #require(try library.store.meeting(id: id))
        #expect(meeting.status == .completed)
        #expect(meeting.rawTranscript.contains("Pears"))
        #expect(meeting.rawTranscript.contains("apples") == resumed)
    }

    @Test("Live text saved after a failed stop knows the audio of its part", arguments: [true, false])
    func failedStopWithLiveTextKeepsThePlace(isSaved: Bool) throws {
        let library = try Library(policy: .always)
        let (id, earlier, part) = try interruptedResume(in: library, text: "Pears")
        library.controller().resolveLiveMeetingAfterStopFailure(
            id: id, retainedRecordingPath: isSaved ? part.path : nil, waitingRecording: part)
        library.launch()
        let meeting = try #require(try library.store.meeting(id: id))
        #expect(try Set(library.store.sessionRecordings(meetingID: id) + [#require(meeting.savedRecordingPath)]) == [earlier.path, part.path])
        #expect(try library.place(of: part.path, in: id) == .at(1))
        #expect(try library.place(of: earlier.path, in: id) == .at(0))
    }

    @Test("Always attaches every recording that was left, without a question")
    func alwaysAttachesAll() throws {
        let library = try Library(policy: .always)
        let first = try library.liveMeeting("First"), second = try library.liveMeeting("Second")
        let firstFile = try library.leaveHalfWrittenRecording(for: first, frames: 1600)
        let secondFile = try library.leaveHalfWrittenRecording(for: second, frames: 3200)
        #expect(firstFile != secondFile)
        let questions = Questions()
        library.launch(asked: questions)
        #expect(try frames(#require(try library.savedRecording(of: first))) == 1600)
        #expect(try frames(#require(try library.savedRecording(of: second))) == 3200)
        #expect(questions.interrupted.isEmpty)
        #expect(library.names() == [firstFile, secondFile].map(\.lastPathComponent).sorted())
    }

    @Test("Ask every time asks about each recovered recording and deletes only on a no",
          arguments: [true, false])
    func promptAsks(keep: Bool) async throws {
        let library = try Library(policy: .prompt)
        let ids = [try library.liveMeeting("First"), try library.liveMeeting("Second")]
        for id in ids { _ = try library.leaveHalfWrittenRecording(for: id, frames: 1600) }
        let questions = Questions()
        let controller = library.launch(answer: keep, asked: questions)
        // Nothing is gone before the answer, and an unanswered question survives another launch.
        #expect(library.names().count == 4)
        try await waitUntil { library.names().count == (keep ? 2 : 0) }
        #expect(questions.interrupted == [true, true])
        for id in ids { #expect(try (library.savedRecording(of: id) != nil) == keep) }
        withExtendedLifetime(controller) {}
    }

    @Test("A setting that is Never by now asks, because the recording began under one that keeps")
    func neverAsksAboutAnInterruptedRecording() async throws {
        let library = try Library(policy: .never)
        let id = try library.liveMeeting()
        _ = try library.leaveHalfWrittenRecording(for: id, frames: 1600)
        let questions = Questions()
        let controller = library.launch(answer: false, asked: questions)
        try await waitUntil { library.names().isEmpty }
        #expect(questions.interrupted == [true])
        withExtendedLifetime(controller) {}
    }

    @Test("A launch that cannot write keeps the recording for the next one")
    func failedLaunchKeepsRecording() throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        let file = try library.leaveHalfWrittenRecording(for: id, frames: 1600)
        var db: OpaquePointer?
        #expect(sqlite3_open(library.store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        #expect(sqlite3_exec(db, "CREATE TRIGGER fail_path BEFORE UPDATE OF saved_recording_path ON meetings BEGIN SELECT RAISE(FAIL, 'full'); END;", nil, nil, nil) == SQLITE_OK)
        library.launch()
        #expect(try library.savedRecording(of: id) == nil)
        #expect(library.names().count == 2)
        #expect(sqlite3_exec(db, "DROP TRIGGER fail_path", nil, nil, nil) == SQLITE_OK)
        library.launch()
        #expect(try library.savedRecording(of: id)?.lastPathComponent == file.lastPathComponent)
        #expect(try frames(file) == 1600)
        #expect(library.names() == [file.lastPathComponent])
    }

    @Test("A recording without sound goes, and one that cannot be read stays")
    func emptyAndUnreadableRecordings() throws {
        let library = try Library(policy: .always)
        let empty = try library.leaveHalfWrittenRecording(for: library.liveMeeting("Empty"), frames: 0)
        let broken = try library.leaveHalfWrittenRecording(for: library.liveMeeting("Broken"), frames: 100)
        try Data(repeating: 0, count: 5000).write(to: broken)
        library.launch()
        #expect(!FileManager.default.fileExists(atPath: empty.path))
        #expect(library.names().count == 2)
        #expect(try Data(contentsOf: broken).count == 5000)
    }

    @Test("Saving keeps the original until its copy is finished and found again")
    func conversionKeepsOriginal() async throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        let original = try library.leaveHalfWrittenRecording(for: id, frames: 16_000)
        let inPlace = try await MeetingRecordingWriter.persistTemporaryRecordingAsync(
            from: original, meetingTitle: "Made up", startedAt: Date(), supportDirectory: library.root, fileFormat: .wav)
        #expect(inPlace == original)
        let bytes = try Data(contentsOf: original)
        let reference = try #require(MeetingRecordingRecoveryReference.read(beside: original))

        let copy = try await MeetingRecordingWriter.persistTemporaryRecordingAsync(
            from: original, meetingTitle: "Copy", startedAt: Date(), supportDirectory: library.root, fileFormat: .m4a)
        #expect(MeetingRecordingRecoveryReference.read(beside: copy)?.convertedFrom == original.lastPathComponent)
        #expect(library.names().count == 2)

        // The same moment cut off one step earlier: the original stands beside its copy.
        try bytes.write(to: original)
        try reference.write(beside: original)
        library.launch()
        #expect(try library.savedRecording(of: id)?.lastPathComponent == original.lastPathComponent)
        #expect(library.names() == [original.lastPathComponent])
    }

    @Test("A copy that cannot be made leaves the original as the saved recording")
    func failedConversionFallsBackInPlace() async throws {
        let library = try Library(policy: .always)
        let original = try library.leaveHalfWrittenRecording(for: library.liveMeeting(), frames: 1600)
        let request = MeetingRecordingSaveRequest(tempURL: original, meetingTitle: "Made up", startedAt: Date(),
                                                  supportDirectory: library.root, fileFormat: .m4a)
        let saved = await TranscriberController.prepareRecoverableMeetingRecording(request) { request in
            guard request.fileFormat == .wav else {
                return PreparedMeetingRecordingSave(path: nil, error: .failedToSaveRecording(underlying: CocoaError(.fileWriteOutOfSpace)))
            }
            let url = try? await MeetingRecordingWriter.persistTemporaryRecordingAsync(
                from: request.tempURL, meetingTitle: request.meetingTitle, startedAt: request.startedAt,
                supportDirectory: request.supportDirectory, fileFormat: request.fileFormat)
            return PreparedMeetingRecordingSave(path: url?.path, error: nil)
        }
        #expect(saved.path == original.path)
        #expect(try frames(original) == 1600)
    }

    /// A finished meeting with a mono recording, as an import leaves it, whose resumed part a
    /// crash cut off.
    private func interruptedResume(in library: Library, text: String?) throws -> (id: Int64, earlier: URL, part: URL) {
        try FileManager.default.createDirectory(at: library.recordings, withIntermediateDirectories: true)
        let earlier = library.recordings.appendingPathComponent("earlier.wav")
        try WavWriter.writeWAV(samples: [Float](repeating: 0.2, count: 1600), to: earlier)
        let id = try library.store.insertMeeting(
            title: "Made up", calendarEventID: nil, startTime: Date(), endTime: Date(),
            rawTranscript: "[10:00:00] You: The first part is about apples", formattedNotes: "",
            micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: earlier.path)
        _ = try library.store.prepareMeetingForResume(id: id)
        if let text {
            try library.store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
                LiveTranscriptCheckpointEntry(timestampLabel: "11:00:00", speaker: "You", startSeconds: 0, endSeconds: 2, text: text)
            ])
        }
        return (id, earlier, try library.leaveHalfWrittenRecording(for: id, frames: 3200))
    }

    @Test("The interrupted part of a resumed import becomes the recording of its own session")
    func resumedMeetingKeepsBothParts() throws {
        let library = try Library(policy: .always)
        let (id, earlier, part) = try interruptedResume(in: library, text: "The second part is about pears")
        for _ in 0..<2 {
            library.launch()
            #expect(try library.savedRecording(of: id)?.lastPathComponent == part.lastPathComponent)
            #expect(try library.store.sessionRecordings(meetingID: id) == [earlier.path])
            #expect(library.names() == [earlier, part].map(\.lastPathComponent).sorted())
        }
        #expect(try frames(earlier) == 1600)
        #expect(try frames(part) == 3200)

        // A second pass reads the part alone, so it may only replace the text of that session.
        let stored = try #require(try library.store.meeting(id: id)).rawTranscript
        let place = try library.place(of: part.path, in: id)
        #expect(place == .at(1))
        #expect(try library.place(of: earlier.path, in: id) == .at(0))
        var routes: [SpeakerRoutePrints] = []
        let again = SpeakerResumeLabels.replacingSession(
            in: stored, with: "[00:00:00] You: The second part is all about pears", recorded: place, routes: &routes).transcript
        #expect(again.components(separatedBy: "about apples").count == 2)
        #expect(again.contains("all about pears"))
        #expect(!again.contains("is about pears"))
    }

    @Test("A resumed part without text is listed beside the recording the meeting plays", arguments: [true, false])
    func resumedPartWithoutTextIsListed(keep: Bool) async throws {
        let library = try Library(policy: .prompt)
        let (id, earlier, part) = try interruptedResume(in: library, text: nil)
        let questions = Questions()
        // The first launch ends before its question is answered.
        do {
            let cutOff = library.controller()
            cutOff.askAboutMeetingRecording = { _, _ in try? await Task.sleep(for: .seconds(600)); return true }
            cutOff.recoverRetainedMeetingRecordings()
            cutOff.recoverStaleLiveMeetings()
        }
        #expect(try library.savedRecording(of: id) == earlier)
        #expect(try library.store.sessionRecordings(meetingID: id).count == 1)
        #expect(library.names().count == 3)

        let controller = library.launch(answer: keep, asked: questions)
        try await waitUntil { library.names().count == (keep ? 2 : 1) }
        #expect(questions.interrupted.count == 1)
        #expect(try library.savedRecording(of: id) == earlier)
        #expect(try library.store.sessionRecordings(meetingID: id).count == (keep ? 1 : 0))
        #expect(FileManager.default.fileExists(atPath: part.path) == keep)
        // The page offers the part for as long as its audio is there.
        #expect(try library.place(of: part.path, in: id) == .missing)
        #expect(try controller.untranscribedRecording(of: #require(try library.store.meeting(id: id))) == (keep ? part.path : nil))

        // The answer holds: no later launch asks again.
        library.launch(asked: questions)
        try await Task.sleep(for: .milliseconds(50))
        #expect(questions.interrupted.count == 1)
        withExtendedLifetime(controller) {}
    }

    /// The file is named after its start and the live text ends two minutes later. By the times alone the
    /// recording would count as one of another session, and a second pass could add the text again.
    @Test("The recording of a meeting recovered from its live transcript holds that text")
    func recoveredMeetingKnowsItsRecording() throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        try library.store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
            LiveTranscriptCheckpointEntry(timestampLabel: "10:00:00", speaker: "You", startSeconds: 0, endSeconds: 120, text: "Apples and pears")
        ])
        let file = try library.leaveHalfWrittenRecording(for: id, frames: 1600)
        library.launch()
        #expect(try library.store.meeting(id: id)?.savedRecordingPath == file.path)
        #expect(try library.place(of: file.path, in: id) == .at(0))
        #expect(try library.store.recordingHoldsTranscript(of: #require(try library.store.meeting(id: id))))
    }

    /// The length came from the last live line, so Split left the audio after it out of every part.
    @Test("A recovered meeting is as long as its recording, with and without live text", arguments: [true, false])
    func recoveredMeetingHasTheLengthOfItsRecording(hasText: Bool) throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        if hasText {
            try library.store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
                LiveTranscriptCheckpointEntry(timestampLabel: "10:00:00", speaker: "You", startSeconds: 0, endSeconds: 2, text: "Apples and pears")
            ])
        }
        let file = try library.leaveHalfWrittenRecording(for: id, frames: 16_000 * 30)
        library.launch()
        let meeting = try #require(try library.store.meeting(id: id))
        #expect(meeting.savedRecordingPath == file.path)
        let length = try #require(MeetingRecordingLength.seconds(of: file))
        #expect(length > 5)
        #expect(meeting.durationSeconds == length)
        // A length never gets shorter, and a second look changes nothing.
        #expect(try !MeetingRecordingLength.settle(meetingID: id, in: library.store))
    }

    @Test("A resumed meeting does not take the length of one part")
    func resumedMeetingKeepsItsLength() throws {
        let library = try Library(policy: .always)
        let (id, _, _) = try interruptedResume(in: library, text: "The second part is about pears")
        library.launch()
        let before = try #require(try library.store.meeting(id: id)).durationSeconds
        #expect(try !library.store.raiseMeetingDuration(id: id, toRecordingLength: before + 600))
        #expect(try library.store.meeting(id: id)?.durationSeconds == before)
    }

    /// The launch that attaches the file finds a finished meeting and cannot tell its session any more.
    @Test("A resumed part that could not be saved at Stop keeps its session", arguments: [true, false])
    func failedSaveOfAResumedPartKeepsItsSession(hasText: Bool) throws {
        let library = try Library(policy: .always)
        let (id, earlier, part) = try interruptedResume(in: library, text: nil)
        let first = "[10:00:00] You: The first part is about apples"
        try library.stopWithFailedSave(
            of: id, transcript: hasText ? first + MeetingResumePolicy.resumeSeparator + "[11:00:00] You: Pears" : first, recording: part)
        #expect(try library.store.untranscribedRecordings(meetingID: id).isEmpty)

        let controller = library.launch()
        #expect(try library.savedRecording(of: id) == earlier)
        #expect(try library.store.sessionRecordings(meetingID: id) == [part.path])
        #expect(try library.place(of: earlier.path, in: id) == .at(0))
        #expect(try library.place(of: part.path, in: id) == (hasText ? .at(1) : .missing))
        #expect(try controller.untranscribedRecording(of: #require(try library.store.meeting(id: id))) == (hasText ? nil : part.path))
    }

    /// Without the draft the next launch would delete the audio as that of a deleted meeting.
    @Test("A stop that fails before its recording is saved leaves the audio for the next launch", arguments: [true, false])
    func failedStopKeepsWaitingAudio(resumed: Bool) throws {
        let library = try Library(policy: .always)
        let id: Int64, part: URL
        if resumed {
            (id, _, part) = try interruptedResume(in: library, text: nil)
        } else {
            id = try library.liveMeeting()
            part = try library.leaveHalfWrittenRecording(for: id, frames: 3200)
        }
        library.controller().resolveLiveMeetingAfterStopFailure(id: id, waitingRecording: part)
        #expect(try library.store.meeting(id: id)?.status == (resumed ? .completed : .failed))

        library.launch()
        #expect(try frames(part) == 3200)
        if resumed {
            #expect(try library.store.untranscribedRecordings(meetingID: id) == [part.path])
        } else {
            #expect(try library.store.meeting(id: id)?.savedRecordingPath == part.path)
        }
    }

    @Test("A recording that could not be saved at Stop is attached although the meeting's start moved")
    func failedSaveSurvivesANewStartTime() throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        let file = try library.leaveHalfWrittenRecording(for: id, frames: 1600)
        let first = try #require(try library.store.meeting(id: id)).startTime
        try library.stopWithFailedSave(of: id, transcript: "Made up words", recording: file, start: Date().addingTimeInterval(1.5))
        let stopped = try #require(try library.store.meeting(id: id))
        #expect(stopped.startTime != first)
        #expect(stopped.savedRecordingPath == nil)

        library.launch()
        #expect(try library.savedRecording(of: id)?.lastPathComponent == file.lastPathComponent)
        #expect(try library.store.meeting(id: id)?.status == .completed)
        #expect(try library.place(of: file.path, in: id) == .at(0))
        #expect(try frames(file) == 1600)
        #expect(library.names() == [file.lastPathComponent])
    }

    @Test("Audio of a deleted meeting goes with its reference, audio of an unknown one stays")
    func deletedMeetingTakesItsAudio() throws {
        let library = try Library(policy: .always)
        let id = try library.liveMeeting()
        let deleted = try library.leaveHalfWrittenRecording(for: id, frames: 1600)
        let bytes = try Data(contentsOf: deleted)
        try library.store.deleteMeeting(id: id)
        // A library put back from a backup can lack a meeting that is not deleted.
        let unknown = library.recordings.appendingPathComponent("unknown.wav")
        try bytes.write(to: unknown)
        try MeetingRecordingRecoveryReference(
            meetingID: id + 100, startTime: "later",
            databasePath: library.store.resolvedDatabaseURL.standardizedFileURL.path, isInterrupted: true).write(beside: unknown)
        // A meeting split off from a deleted one plays the same file.
        let source = try library.liveMeeting()
        let shared = try library.leaveHalfWrittenRecording(for: source, frames: 1600)
        let other = try library.liveMeeting()
        try library.store.updateMeetingSavedRecordingPath(id: other, path: shared.path)
        try library.store.deleteMeeting(id: source)
        library.launch()
        #expect(library.names() == [shared.lastPathComponent, "unknown.wav", "unknown.wav" + MeetingRecordingRecoveryReference.suffix].sorted())
        #expect(try Data(contentsOf: unknown) == bytes)
    }
}
