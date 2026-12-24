// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Start Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import CoreGraphics
import Foundation
import os
import SQLite3
import Testing
import TranscriberCore
@testable import TranscriberApp

/// What a start waits for, what the page may say meanwhile and what a failed start leaves behind.
@Suite("Meeting start", .serialized)
struct MeetingStartTests {
    // MARK: Waiting

    @Test("an open question does not use up the time a start has")
    func questionStopsTheClock() async throws {
        let question = OSAllocatedUnfairLock(initialState: true)
        let microphone = StartGateMicrophone()
        let capture = MeetingCaptureLifecycle(microphone: microphone, systemAudio: StartSystemAudio(.ready),
                                              includeSystemAudio: false, isQuestionOpen: { question.withLock { $0 } })
        let seen = OSAllocatedUnfairLock(initialState: [MeetingCaptureStatus]())
        capture.onStatusChanged = { status in seen.withLock { $0.append(status) } }
        let start = Task { try await capture.start(timeout: 0.5) }
        // Several times the limit, with the microphone still waiting for the answer.
        try await Task.sleep(for: .seconds(2))
        #expect(capture.phase == .preparing)
        // The status arrives on its own queue, which a busy Mac can hold up.
        try await Self.wait { seen.withLock { $0.last?.isQuestionOpen } == true }
        question.withLock { $0 = false }
        microphone.gate.signal()
        try await start.value
        #expect(capture.phase == .capturing)
        _ = await capture.stop()
    }

    @Test("without a question the limit holds and names the microphone")
    func limitHolds() async throws {
        let microphone = StartGateMicrophone()
        let capture = MeetingCaptureLifecycle(microphone: microphone, systemAudio: StartSystemAudio(.ready))
        await #expect(throws: MeetingCaptureLifecycle.StartError.self) { try await capture.start(timeout: 0.3) }
        microphone.gate.signal()
        _ = await capture.stop()
        #expect(capture.phase == .stopped)
        #expect(MeetingStartCopy.cause(of: MeetingCaptureLifecycle.StartError.timedOut) == "The microphone did not start in time.")
    }

    @Test("a late call side joins, a refused one says so and can be asked again")
    func lateAndRefused() async throws {
        let system = StartSystemAudio(.hanging)
        let capture = MeetingCaptureLifecycle(microphone: StartGateMicrophone(open: true), systemAudio: system)
        try await capture.start(systemAudioGrace: 0.1)
        #expect(capture.phase == .capturing)
        #expect(capture.status.systemAudio == .starting)
        system.release()
        try await Self.wait { capture.status.systemAudio == .joined }
        _ = await capture.stop()

        let refused = StartSystemAudio(.refused)
        let second = MeetingCaptureLifecycle(microphone: StartGateMicrophone(open: true), systemAudio: refused)
        try await second.start()
        #expect(second.status.systemAudio == .unavailable)
        // The device failed. macOS allows system audio, so no permission is asked for.
        #expect(!second.status.needsSystemAudioPermission)
        refused.become(.ready)
        second.retrySystemAudio()
        try await Self.wait { second.status.systemAudio == .joined }
        #expect(refused.startCount == 2)
        _ = await second.stop()
        #expect(refused.didStop)
    }

    @Test("a start that gives up while macOS still asks is tried again after the answer")
    func questionOutlivesTheStart() async throws {
        for (answer, expected) in [(MeetingStartSourceTests.Source.ready, MeetingSystemAudioState.joined), (.refused, .unavailable)] {
            let question = OSAllocatedUnfairLock(initialState: true)
            // Core Audio gives up after 30 seconds, answered or not.
            let system = StartSystemAudio(.refused)
            let capture = MeetingCaptureLifecycle(microphone: StartGateMicrophone(open: true), systemAudio: system,
                                                  isQuestionOpen: { question.withLock { $0 } })
            try await capture.start(systemAudioGrace: 0.1)
            #expect(capture.phase == .capturing)
            try await Self.wait { capture.status.isQuestionOpen }
            #expect(capture.status.systemAudio == .starting)
            #expect(system.startCount == 1)
            system.become(answer)
            question.withLock { $0 = false }
            try await Self.wait { capture.status.systemAudio == expected }
            #expect(system.startCount == 2)
            _ = await capture.stop()
        }
    }

    @Test("a refused tap that starts without an error is not taken for the call")
    func silentRefusal() async throws {
        let system = StartSystemAudio(.silent)
        let capture = MeetingCaptureLifecycle(microphone: StartGateMicrophone(open: true), systemAudio: system)
        try await capture.start()
        #expect(capture.phase == .capturing)
        #expect(capture.status.systemAudio == .unavailable)
        #expect(capture.status.needsSystemAudioPermission)
        // Allowed in System Settings meanwhile. The old tap may stay deaf, so a new one is opened.
        system.access = .allowed
        capture.retrySystemAudio()
        try await Self.wait { capture.status.systemAudio == .joined }
        #expect(system.startCount == 2)
        #expect(system.didStop)
        _ = await capture.stop()
    }

    @Test("a tap that opens before the answer follows the answer")
    func openBeforeTheAnswer() async throws {
        for (answer, expected) in [(SystemAudioAccess.allowed, MeetingSystemAudioState.joined), (.refused, .unavailable)] {
            let question = OSAllocatedUnfairLock(initialState: true)
            let system = StartSystemAudio(.silent)
            system.access = .unknown
            let capture = MeetingCaptureLifecycle(microphone: StartGateMicrophone(open: true), systemAudio: system,
                                                  isQuestionOpen: { question.withLock { $0 } }, quietLimit: 0.1)
            try await capture.start()
            try await Self.wait { capture.status.isQuestionOpen }
            #expect(capture.status.systemAudio == .starting)
            system.access = answer
            question.withLock { $0 = false }
            try await Self.wait { capture.status.systemAudio == expected }
            #expect(system.startCount == (answer == .allowed ? 2 : 1))
            _ = await capture.stop()
        }
    }

    @Test("a tap that stays silent without an answer says so until its first sound")
    func silentWithoutAnAnswer() async throws {
        let system = StartSystemAudio(.silent)
        system.access = .unknown
        let capture = MeetingCaptureLifecycle(microphone: StartGateMicrophone(open: true), systemAudio: system, quietLimit: 0.1)
        let queue = DispatchQueue(label: "test.pipeline")
        let taken = OSAllocatedUnfairLock(initialState: 0)
        func hear(_ sample: Int16) {
            let samples = [Int16](repeating: sample, count: 160)
            capture.enqueueSystemSamples(samples, on: queue) { taken.withLock { $0 += samples.count } }
        }
        try await capture.start()
        hear(0)
        try await Self.wait { capture.status.systemAudio == .silent }
        hear(900)
        #expect(capture.status.systemAudio == .joined)
        hear(0)
        queue.sync {}
        #expect(taken.withLock { $0 } == 320)
        _ = await capture.stop()
    }

    @Test("a pause that comes before the call side holds for it")
    func pauseBeforeJoin() async throws {
        let system = StartSystemAudio(.hanging)
        let capture = MeetingCaptureLifecycle(microphone: StartGateMicrophone(open: true), systemAudio: system)
        try await capture.start(systemAudioGrace: 0.1)
        #expect(capture.setPaused(true))
        system.release()
        try await Self.wait { system.isPaused }
        #expect(capture.setPaused(false))
        try await Self.wait { !system.isPaused }
        _ = await capture.stop()
    }

    // MARK: One clock for both sources

    @Test("late call audio lands on the microphone's clock in every file")
    func lateAudioIsAligned() async throws {
        let capture = StartCapture(system: StartSystemAudio(.hanging))
        defer { capture.system.release() }
        try await capture.session.testingStartCapture()
        let chunk = OSAllocatedUnfairLock<MeetingChunkTimingSnapshot?>(initialState: nil)
        capture.session.testingConsumeChunk = { track, _, timing in if track == "system" { chunk.withLock { $0 = timing } } }
        // Spoken audio that ends now, so the call audio heard next belongs right behind it.
        let now = MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time())
        try capture.speak(frames: 8_192, from: now - 8_192 - capture.firstFrame)
        try await capture.session.waitForMicrophone(frames: 8_192)
        capture.system.release()
        try await Self.wait { capture.session.captureStatus.systemAudio == .joined }
        capture.system.hear([Int16](repeating: 900, count: 1_600))
        capture.session.pause()
        try await Self.wait { chunk.withLock { $0 != nil } }

        let start = Int(try #require(chunk.withLock { $0 }).startSampleIndex)
        // Behind the spoken audio, by no more than this test took to get here.
        #expect(start > 6_000)
        #expect(start < 8_192 + 16_000 * 5)

        let urls = await capture.session.testingFinishCapture()
        defer { StartCapture.remove(urls) }
        let kept = try StartCapture.pcm(urls.2)
        let call = stride(from: 1, to: kept.count, by: 2).map { kept[$0] }
        #expect(call.firstIndex { $0 != 0 } == start)
        #expect(call.filter { $0 != 0 }.count == 1_600)
        // The diarizer and the repair pass read the system file, so it begins with the meeting too.
        let track = StartCapture.samples(try #require(capture.session.testingSystemTrack))
        #expect(track.firstIndex { $0 != 0 } == start)
        #expect(track.count == start + 1_600)
    }

    @Test("silence a tap gave before its first sound does not shift the call")
    func unheardSilenceKeepsTheClock() async throws {
        let capture = StartCapture(system: StartSystemAudio(.silent))
        capture.system.access = .unknown
        try await capture.session.testingStartCapture()
        let now = MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time())
        try capture.speak(frames: 8_192, from: now - 8_192 - capture.firstFrame)
        try await capture.session.waitForMicrophone(frames: 8_192)
        capture.system.hear([Int16](repeating: 0, count: 1_600))
        #expect(capture.session.captureStatus.systemAudio == .starting)
        capture.system.hear([Int16](repeating: 900, count: 1_600))
        #expect(capture.session.captureStatus.systemAudio == .joined)
        let urls = await capture.session.testingFinishCapture()
        defer { StartCapture.remove(urls) }
        let kept = try StartCapture.pcm(urls.2)
        let start = try #require(stride(from: 1, to: kept.count, by: 2).map { kept[$0] }.firstIndex { $0 != 0 })
        #expect(start > 6_000)
        let track = StartCapture.samples(try #require(capture.session.testingSystemTrack))
        #expect(track.firstIndex { $0 != 0 } == start)
        #expect(track.count == start + 1_600)
    }

    @Test("a call side that joins by itself after the answer reaches the recording")
    func answeredAudioIsRecorded() async throws {
        let question = OSAllocatedUnfairLock(initialState: true)
        let capture = StartCapture(system: StartSystemAudio(.refused), isQuestionOpen: { question.withLock { $0 } })
        try await capture.session.testingStartCapture()
        try capture.speak(frames: 1_024)
        capture.system.become(.ready)
        question.withLock { $0 = false }
        try await Self.wait { capture.session.captureStatus.systemAudio == .joined }
        capture.system.hear([Int16](repeating: 900, count: 800))
        let urls = await capture.session.testingFinishCapture()
        defer { StartCapture.remove(urls) }
        let kept = try StartCapture.pcm(urls.2)
        #expect(stride(from: 1, to: kept.count, by: 2).filter { kept[$0] != 0 }.count == 800)
    }

    @Test("a refused call side that is asked again reaches the recording")
    func retriedAudioIsRecorded() async throws {
        let capture = StartCapture(system: StartSystemAudio(.refused))
        try await capture.session.testingStartCapture()
        #expect(capture.session.captureStatus.systemAudio == .unavailable)
        try capture.speak(frames: 1_024)
        capture.system.become(.ready)
        capture.session.retrySystemAudio()
        try await Self.wait { capture.session.captureStatus.systemAudio == .joined }
        capture.system.hear([Int16](repeating: 900, count: 800))
        let urls = await capture.session.testingFinishCapture()
        defer { StartCapture.remove(urls) }
        let kept = try StartCapture.pcm(urls.2)
        #expect(stride(from: 1, to: kept.count, by: 2).filter { kept[$0] != 0 }.count == 800)
    }

    @Test("a call side that never comes keeps nothing waiting in memory")
    func absentSideIsWrittenAsSilence() throws {
        let directory = FileManager.default.temporaryDirectory
        let url = directory.appendingPathComponent("\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let writer = try MeetingRecordingWriter(destination: url, channels: 2)
        writer.markSystemAbsent()
        writer.appendMic([1, 2, 3])
        // On disk before the stop, so a crash keeps it.
        #expect(StartCapture.samples(try Data(contentsOf: url)) == [1, 0, 2, 0, 3, 0])
        // The first call sample belongs to frame 2, which is written already.
        writer.joinSystem(atFrame: 2)
        writer.appendSystem([7, 8])
        writer.appendMic([4])
        _ = writer.stopRecording()
        #expect(StartCapture.samples(try Data(contentsOf: url)) == [1, 0, 2, 0, 3, 0, 4, 8])
    }

    @Test("call time before a late tap leaves out the stretches in the room")
    func callTimeBeforeJoin() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        #expect(trace.callDuration(before: 12) == 12)
        trace.switchTo(.inPerson, at: 10)
        trace.switchTo(.call, at: 30)
        #expect(trace.callDuration(before: 32) == 12)
        var room = MeetingCaptureModeTrace(mode: .inPerson)
        room.start()
        room.switchTo(.call, at: 60)
        #expect(room.callDuration(before: 60) == 0)
    }

    // MARK: Questions

    @Test("the window of a macOS question is known by its owner")
    func questionWindow() {
        let name = kCGWindowOwnerName as String
        #expect(MeetingPermissionQuestion.isOpen(windows: [[name: "Dock"], [name: "UserNotificationCenter"]]))
        #expect(!MeetingPermissionQuestion.isOpen(windows: [[name: "Dock"], [:]]))
    }

    @Test("the microphone is asked for once and only when nobody answered")
    func microphoneQuestion() async {
        for (status, answer, asks, allowed) in [
            (AVAuthorizationStatus.authorized, false, false, true), (.notDetermined, true, true, true),
            (.notDetermined, false, true, false), (.denied, true, false, false),
        ] {
            var asked = false
            let result = await MeetingPermissionQuestion.answerMicrophone(status: status, onAsk: { asked = true }, ask: { answer })
            #expect(result == allowed)
            #expect(asked == asks)
        }
    }

    // MARK: What the page says

    @Test("the page never claims a source that is not there")
    func pageCopy() {
        #expect(MeetingStartCopy.startMessage(.init()) == "Nothing is recorded yet.")
        #expect(MeetingStartCopy.startMessage(.init(isQuestionOpen: true)).contains("Answer the macOS question"))
        #expect(MeetingStartCopy.systemAudioNote(.init(systemAudio: .joined), isPaused: false) == nil)
        #expect(MeetingStartCopy.systemAudioNote(.init(systemAudio: .notUsed), isPaused: false) == nil)
        for status in [MeetingCaptureStatus(systemAudio: .starting), .init(systemAudio: .starting, isQuestionOpen: true),
                       .init(systemAudio: .silent), .init(systemAudio: .unavailable),
                       .init(systemAudio: .unavailable, systemAudioAccess: .allowed)] {
            #expect(MeetingStartCopy.systemAudioNote(status, isPaused: false)?.message.contains("Your microphone is recording.") == true)
            let paused = MeetingStartCopy.systemAudioNote(status, isPaused: true)?.message
            #expect(paused?.isEmpty == false)
            #expect(paused?.contains("recording") == false)
        }
        #expect(MeetingStatus.recording.displayLabel(isStarting: true) == "Starting")
        #expect(MeetingStatus.recording.displayLabel(isStarting: false) == "Recording")
        #expect(MeetingStatus.completed.displayLabel(isStarting: true) == MeetingStatus.completed.displayLabel)
    }

    @Test("the permission is named only when macOS did not allow system audio")
    func permissionIsNamed() {
        for (state, access, isNamed) in [
            (MeetingSystemAudioState.unavailable, SystemAudioAccess.refused, true), (.unavailable, .unknown, true),
            (.unavailable, .allowed, false), (.silent, .unknown, true), (.starting, .unknown, false), (.joined, .allowed, false),
        ] {
            let status = MeetingCaptureStatus(systemAudio: state, systemAudioAccess: access)
            #expect(status.needsSystemAudioPermission == isNamed)
            #expect((MeetingStartCopy.systemAudioNote(status, isPaused: false)?.message.contains("permission") ?? false) == isNamed)
        }
    }

    @Test("a cause is one sentence")
    func oneSentence() {
        func cause(_ text: String) -> String {
            MeetingStartCopy.cause(of: NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: text]))
        }
        #expect(cause("The device is gone. Try another one.") == "The device is gone.")
        #expect(cause("No default audio input") == "No default audio input.")
        #expect(cause(" ") == "The recording could not start.")
        // Only the microphone itself is named for a code of the audio engine or its internal text.
        for error in [NSError(domain: "com.apple.coreaudio.avfaudio", code: -10868),
                      NSError(domain: NSOSStatusErrorDomain, code: -50),
                      NSError(domain: "TranscriberAudioGraph", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "Install microphone tap failed: required condition is false"])] {
            #expect(MeetingStartCopy.cause(of: MeetingCaptureLifecycle.StartError.readable(error)) == "The microphone could not start.")
        }
        #expect(MeetingStartCopy.cause(of: NSError(domain: "synthetic", code: 3)) == "The recording could not start.")
        #expect(MeetingCaptureLifecycle.StartError.readable(CancellationError()) is CancellationError)
        // A missing file and damaged data keep their own words.
        for error in [CocoaError(.fileReadNoSuchFile) as Error, damagedData()] {
            #expect(MeetingStartCopy.cause(of: error).contains("microphone") == false)
            #expect(MeetingStartCopy.cause(of: error) != "The recording could not start.")
        }
        let model = NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "The tokenizer is damaged. Download the model again."])
        #expect(MeetingStartCopy.cause(of: model) == "The tokenizer is damaged.")
        #expect(MeetingStartCopy.nextStep(of: model) == "Download the model again.")
        #expect(MeetingStartCopy.nextStep(of: MeetingCaptureLifecycle.StartError.timedOut) == nil)
        func damagedData() -> Error {
            do { _ = try JSONDecoder().decode([Int].self, from: Data("{".utf8)); return CancellationError() } catch { return error }
        }
        #expect(MeetingStartCopy.cause(of: MeetingCaptureLifecycle.StartError.timedOut)
            == "The microphone did not start in time.")
    }

    @Test("a database failure gives a next step and no database words")
    func databaseFailure() {
        func message(_ code: Int) -> String {
            MeetingStartCopy.storeFailure(NSError(domain: "TranscriberDB", code: code,
                                                  userInfo: [NSLocalizedDescriptionKey: "database or disk is full"]))
        }
        #expect(message(13).hasSuffix("Free some disk space and try again."))
        #expect(message(5).hasSuffix("Try again in a moment."))
        #expect(!message(13).contains("database"))
        #expect(MeetingStartCopy.storeFailure(DictationStoreError.meetingNotFound(id: 4)) == "Meeting 4 no longer exists.")
    }

    // MARK: What a failed start leaves behind

    @Test("a failed start leaves no recording and offers both ways on")
    @MainActor
    func failedStart() throws {
        try withController { controller, store, url in
            let id = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
            controller.syncAppState()
            var retries: [Bool] = []
            controller.testingFailMeetingStart(id: id, error: MeetingCaptureLifecycle.StartError.timedOut) { retries.append($0) }
            #expect(try StartCapture.rowStatus(id, in: url) == "failed")
            #expect(try store.meeting(id: id) == nil)
            let failure = try #require(controller.appState.meetingStartFailure)
            #expect(failure == MeetingStartFailure(meetingID: nil, cause: "The microphone did not start in time."))
            controller.retryMeetingStart()
            controller.retryMeetingStart(microphoneOnly: true)
            #expect(retries == [false, true])
            controller.dismissMeetingStartFailure()
            controller.retryMeetingStart()
            #expect(retries.count == 2)
        }
    }

    @Test("a failed start that kept nothing shows over the open page of another meeting")
    @MainActor
    func failedStartLeavesAnotherMeeting() throws {
        try withController { controller, store, _ in
            let other = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
            let id = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
            controller.syncAppState()
            controller.showMeetingDocument(id: other)
            controller.appState.selectedTab = .dictations
            controller.testingFailMeetingStart(id: id, error: MeetingCaptureLifecycle.StartError.timedOut)
            #expect(controller.appState.meetingStartFailure?.meetingID == nil)
            #expect(controller.appState.selectedTab == .meetings)
            #expect(controller.appState.meetingsNavigationState == .browser)
            #expect(controller.appState.selectedMeetingID == nil)
        }
    }

    @Test("a row of a meeting that starts does not say that it records")
    func startingRow() {
        let meeting = MeetingRecord(id: 1, title: "Synthetic meeting", startTime: "2026-01-05T09:00:00Z", durationSeconds: 0,
                                    rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, status: .recording)
        #expect(MeetingsListLogic.accessories(for: meeting, folderName: nil, isStarting: true).first == .tag("Starting", .neutral))
        #expect(MeetingsListLogic.accessories(for: meeting, folderName: nil).first == .tag("Recording", .destructive))
        #expect(MeetingsListLogic.icon(for: meeting, recordingIsLive: true, isStarting: true) == .status("hourglass", .neutral))
        #expect(MeetingsListLogic.icon(for: meeting, recordingIsLive: true) == .status("record.circle", .destructive))
    }

    @Test("a second try of a kept meeting counts from the second try")
    func secondTryStartsNow() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("restart-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let first = Date(timeIntervalSince1970: 1_797_000_000), second = first.addingTimeInterval(1_200)
        let id = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: first)
        try store.updateMeetingManualNotes(id: id, manualNotes: "One line")
        try store.updateMeetingStatus(id: id, status: .noteOnly)
        try store.restartLiveMeeting(id: id, startTime: second, captureMode: .inPerson)
        let meeting = try #require(try store.meeting(id: id))
        #expect(meeting.status == .recording)
        #expect(meeting.manualNotes == "One line")
        #expect(meeting.captureMode == .inPerson)
        #expect(ISO8601DateFormatter().date(from: meeting.startTime) == second)
        #expect(throws: (any Error).self) { try store.restartLiveMeeting(id: id + 1, startTime: second, captureMode: .call) }
        // The model took twenty seconds to load, so the audio and its lines begin later than the press.
        let audio = second.addingTimeInterval(20)
        try store.updateLiveMeetingStart(id: id, startTime: audio)
        try store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
            LiveTranscriptCheckpointEntry(timestampLabel: "10:00:00", speaker: "You", startSeconds: 0, endSeconds: 2, text: "Pears")
        ])
        #expect(try store.recoverLiveMeetingFromTranscriptCheckpoints(id: id))
        #expect(try ISO8601DateFormatter().date(from: #require(try store.meeting(id: id)).startTime) == audio)
        // A resumed meeting keeps the start of its first part.
        _ = try store.prepareMeetingForResume(id: id)
        try store.updateLiveMeetingStart(id: id, startTime: audio.addingTimeInterval(600))
        #expect(try ISO8601DateFormatter().date(from: #require(try store.meeting(id: id)).startTime) == audio)
    }

    @Test("notes written during a failed start keep their meeting")
    @MainActor
    func failedStartWithNotes() throws {
        try withController { controller, store, _ in
            let id = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
            try store.updateMeetingManualNotes(id: id, manualNotes: "Synthetic note")
            controller.syncAppState()
            controller.testingFailMeetingStart(id: id, error: MeetingStartError.microphoneRefused)
            let kept = try #require(try store.meeting(id: id))
            #expect(kept.status == .failed)
            #expect(kept.manualNotes == "Synthetic note")
            #expect(controller.appState.meetingStartFailure?.meetingID == id)
        }
    }

    @Test("the next launch settles old rows of failed starts and nothing that holds audio or text")
    @MainActor
    func settlesOldRows() throws {
        try withController { controller, store, url in
            let empty = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
            let audio = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
            let live = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
            try store.updateMeetingManualNotes(id: live, manualNotes: "Synthetic note")
            // The rows as an earlier version left them.
            var db: OpaquePointer?
            try #require(sqlite3_open(url.path, &db) == SQLITE_OK)
            sqlite3_exec(db, "UPDATE meetings SET deleted_at = 1 WHERE id IN (\(empty), \(audio))", nil, nil, nil)
            sqlite3_exec(db, "UPDATE meetings SET saved_recording_path = '/synthetic.wav' WHERE id = \(audio)", nil, nil, nil)
            sqlite3_close(db)

            #expect(try store.settleDeletedLiveMeetings() == 1)
            #expect(try StartCapture.rowStatus(empty, in: url) == "failed")
            #expect(try StartCapture.rowStatus(audio, in: url) == "recording")
            #expect(try StartCapture.rowStatus(live, in: url) == "recording")
            controller.recoverStaleLiveMeetings()
            #expect(try store.meeting(id: live)?.status == .failed)
            #expect(try store.meeting(id: live)?.manualNotes == "Synthetic note")
        }
    }

    // MARK: Helpers

    @MainActor
    private func withController(_ body: (TranscriberController, DictationStore, URL) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("meeting-start-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory)
        )
        try body(controller, store, url)
    }

    static func wait(_ condition: () -> Bool) async throws {
        // Only a guard against a hang. A busy Mac can spend the whole time on a few looks, so those count too.
        let deadline = Date().addingTimeInterval(60)
        var looks = 0
        while !condition(), Date() < deadline || looks < 500 {
            looks += 1
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(condition())
    }
}

private extension MeetingSession {
    /// Waits until the pipeline took this many microphone samples.
    func waitForMicrophone(frames: Int64) async throws {
        try await MeetingStartTests.wait { testingMicrophoneFrameCount == frames }
    }
}

/// A microphone whose start waits for the test.
private final class StartGateMicrophone: MeetingMicRecording {
    let gate = DispatchSemaphore(value: 0)
    var preferredInputDeviceID: AudioObjectID?
    var onRawPCMSamples: ((MicrophoneCaptureAudio) -> Void)?
    var onRecordingFailed: ((Error) -> Void)?
    var onHandoffOutcome: ((MeetingMicHandoffOutcome) -> Void)?
    init(open: Bool = false) { if open { gate.signal() } }
    func prepare() throws {}
    func start() throws { gate.wait() }
    func stop() -> URL? { nil }
    func cancel() {}
    func pause() {}
    func resume() {}
    func currentPower() -> Float { -160 }
    func diagnosticsSnapshot() -> MeetingMicRecorderDiagnosticsSnapshot {
        .init(recorderKind: .systemDefaultStreaming, preferredInputDeviceID: nil, route: nil)
    }
}
