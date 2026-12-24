// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Start Source Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import SQLite3
import Testing
import TranscriberCore
@testable import TranscriberApp

/// A recording must survive every way its call side can misbehave at the start. The sessions are
/// the real ones: only the native microphone and the call tap are replaced.
@Suite("Meeting start with a bad source", .serialized)
struct MeetingStartSourceTests {
    enum Source: CaseIterable { case ready, slow, refused, silent, hanging }

    @Test("the microphone records whatever the call side does", arguments: Source.allCases)
    func microphoneRecords(source: Source) async throws {
        let capture = StartCapture(system: StartSystemAudio(source))
        defer { capture.system.release() }
        try await capture.session.testingStartCapture()
        #expect(capture.session.capturePhase == .capturing)
        try capture.speak(frames: 1_024)
        capture.system.release()
        let urls = await capture.session.testingFinishCapture()
        defer { StartCapture.remove(urls) }
        #expect(try StartCapture.pcm(urls.0).count == 1_024)
        // The kept recording has both channels, the microphone on the first.
        let recording = try StartCapture.pcm(urls.2)
        #expect(recording.count == 2_048)
        #expect(stride(from: 0, to: recording.count, by: 2).allSatisfy { recording[$0] != 0 })
    }

    @Test("stopping lets go of the capture while the call side still hangs")
    func hangingSourceIsReleased() async throws {
        let capture = StartCapture(system: StartSystemAudio(.hanging))
        defer { capture.system.release() }
        let released = DispatchSemaphore(value: 0)
        capture.session.onCaptureQuiesced = { released.signal() }
        try await capture.session.testingStartCapture()
        try capture.speak(frames: 512)
        let urls = await capture.session.testingFinishCapture()
        defer { StartCapture.remove(urls) }
        let isReleased = try await MeetingCaptureLifecycle.onDriverQueue { released.wait(timeout: .now() + 60) == .success }
        #expect(isReleased)
        #expect(capture.session.capturePhase == .stopped)
        #expect(!capture.system.didStop)
        // The late tap closes by itself once macOS answers.
        capture.system.release()
        try await capture.system.waitUntilStopped()
    }

    @Test("a second recording starts while the first call side still hangs")
    func secondTry() async throws {
        let first = StartCapture(system: StartSystemAudio(.hanging))
        defer { first.system.release() }
        try await first.session.testingStartCapture()
        first.session.discard()
        await first.session.testingWaitForDiscard()
        #expect(first.session.capturePhase == .stopped)

        let second = StartCapture(system: StartSystemAudio(.ready))
        try await second.session.testingStartCapture()
        try second.speak(frames: 512)
        // The first tap opening now must not reach the second recording.
        first.system.release()
        try await first.system.waitUntilStopped()
        let urls = await second.session.testingFinishCapture()
        defer { StartCapture.remove(urls) }
        #expect(try StartCapture.pcm(urls.0).count == 512)
    }

    @Test("a second recording starts after the microphone failed the first")
    func secondTryAfterMicrophoneFailure() async throws {
        let first = StartCapture(system: StartSystemAudio(.ready), microphoneFails: true)
        await #expect(throws: (any Error).self) { try await first.session.testingStartCapture() }
        await first.session.testingWaitForDiscard()
        #expect(first.session.capturePhase == .stopped)
        #expect(first.system.didStop)

        let second = StartCapture(system: StartSystemAudio(.ready))
        try await second.session.testingStartCapture()
        #expect(second.session.capturePhase == .capturing)
        StartCapture.remove(await second.session.testingFinishCapture())
    }

    @Test("a deleted draft of a failed start no longer says that it records")
    func deletedDraftEndsRecording() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("meeting-start-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        let id = try store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
        try store.deleteMeeting(id: id)
        #expect(try StartCapture.rowStatus(id, in: url) == "failed")
    }
}

// MARK: - FIXTURES

/// One real session over a scripted microphone and call tap.
struct StartCapture {
    let session: MeetingSession
    let system: StartSystemAudio
    let producer = ContractProducer(useQueue: false)
    let firstFrame = MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time())

    init(system: StartSystemAudio, microphoneFails: Bool = false, mode: MeetingCaptureMode = .call,
         savePolicy: MeetingRecordingSavePolicy? = nil,
         isQuestionOpen: @escaping @Sendable () -> Bool = { false }) {
        self.system = system
        let microphone: StreamingDictationRecording = microphoneFails ? StartFailingMicrophone() : producer
        var config = AppConfig()
        config.enableLiveStreamingPartials = false
        if let savePolicy { config.meetingRecordingSavePolicy = savePolicy }
        session = MeetingSession(title: "synthetic start", calendarEventID: nil, backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: URL(fileURLWithPath: NSTemporaryDirectory()),
                                  menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: config, templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: TranscriptionCoordinator(),
            meetingMicRecorder: RouteAwareMeetingMicRecorder(systemDefaultRecorder:
                StreamingMeetingMicRecorderAdapter(recorder: microphone, kind: .systemDefaultStreaming)),
            systemAudioCapture: system, captureMode: mode,
            aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor()),
            isPermissionQuestionOpen: isQuestionOpen)
    }

    /// Speaks into the microphone from `offset` frames after the capture was made.
    func speak(frames: Int, from offset: Int64 = 0) throws {
        for start in stride(from: 0, to: frames, by: 512) {
            try producer.emit(Array(repeating: 4, count: min(512, frames - start)), at: firstFrame + offset + Int64(start))
        }
    }

    static func pcm(_ url: URL?) throws -> [Int16] {
        samples(try Data(contentsOf: try #require(url)))
    }

    static func samples(_ file: Data) -> [Int16] {
        file.dropFirst(44).withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
    }

    static func remove(_ urls: (URL?, URL?, URL?, URL?)) {
        for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) }
    }

    static func rowStatus(_ id: Int64, in url: URL) throws -> String? {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        try #require(sqlite3_open(url.path, &db) == SQLITE_OK)
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        try #require(sqlite3_prepare_v2(db, "SELECT meeting_status FROM meetings WHERE id = ?", -1, &statement, nil) == SQLITE_OK)
        sqlite3_bind_int64(statement, 1, id)
        guard sqlite3_step(statement) == SQLITE_ROW, let text = sqlite3_column_text(statement, 0) else { return nil }
        return String(cString: text)
    }
}

/// A call tap that is ready, slow, refused with an error, refused with silence as macOS does it, or
/// hanging until the test lets it answer.
final class StartSystemAudio: SystemAudioCapturing, @unchecked Sendable {
    var onPCMSamples: (([Int16]) -> Void)?
    private let lock = NSLock()
    private let answer = DispatchSemaphore(value: 0)
    private var source: MeetingStartSourceTests.Source
    private var recording = false
    private var stopped = false
    private var file = [Int16]()
    private(set) var startCount = 0
    private var answered: SystemAudioAccess

    init(_ source: MeetingStartSourceTests.Source) {
        self.source = source
        answered = source == .silent ? .refused : .allowed
    }

    /// What macOS says about it.
    var access: SystemAudioAccess {
        get { lock.withLock { answered } }
        set { lock.withLock { answered = newValue } }
    }

    var isRecording: Bool { lock.withLock { recording } }
    private(set) var isPaused = false
    var didStop: Bool { lock.withLock { stopped } }

    /// What the next start meets.
    func become(_ next: MeetingStartSourceTests.Source) { lock.withLock { source = next } }

    func start() async throws {
        let source = lock.withLock { () -> MeetingStartSourceTests.Source in startCount += 1; return self.source }
        try await MeetingCaptureLifecycle.onDriverQueue { [self] in
            switch source {
            case .ready, .silent: break
            case .slow: Thread.sleep(forTimeInterval: 1.5)
            case .refused:
                // As the real recorders do.
                onPCMSamples = nil
                throw NSError(domain: "test.refused", code: 1)
            case .hanging: answer.wait()
            }
            lock.withLock { recording = true }
        }
    }

    func release() { answer.signal() }

    func hear(_ samples: [Int16]) {
        let isOpen = lock.withLock { () -> Bool in
            if recording { file += samples }
            return recording
        }
        if isOpen { onPCMSamples?(samples) }
    }

    func pause() { isPaused = true }
    func resume() { isPaused = false }

    func stop() -> URL? {
        let samples = lock.withLock { () -> [Int16]? in
            stopped = true
            defer { recording = false; file = [] }
            return recording ? file : nil
        }
        guard let samples else { return nil }
        return try? WavWriter.writeTemporaryWAV(samples: samples.map { Float($0) / 32767 }, directoryName: "meeting-start-tests")
    }

    func waitUntilStopped() async throws {
        let deadline = Date().addingTimeInterval(60)
        while !didStop, Date() < deadline { try await Task.sleep(for: .milliseconds(10)) }
        #expect(didStop)
    }
}

private final class StartFailingMicrophone: StreamingDictationRecording {
    var onAudioBuffer: (([Float]) -> Void)?
    var onRecordingFailed: ((Error) -> Void)?
    var preferredInputDeviceID: AudioObjectID?
    func prepare() throws {}
    func start() throws { throw NSError(domain: "test.microphone", code: 1) }
    func stop() -> URL? { nil }
    func cancel() {}
    func currentPower() -> Float { -160 }
}
