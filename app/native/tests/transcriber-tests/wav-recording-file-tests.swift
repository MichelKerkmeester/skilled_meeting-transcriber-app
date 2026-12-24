// ───────────────────────────────────────────────────────────────
// MODULE: Wav Recording File Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

/// A disk that takes a set number of writes and then says it is full.
final class FillingDisk: @unchecked Sendable {
    private let left: OSAllocatedUnfairLock<Int>

    init(writes: Int) { left = OSAllocatedUnfairLock(initialState: writes) }

    func write(_ handle: FileHandle, _ data: Data) throws {
        let fits = left.withLock { left -> Bool in
            left -= 1
            return left >= 0
        }
        guard fits else { throw CocoaError(.fileWriteOutOfSpace) }
        try handle.write(contentsOf: data)
    }
}

@Suite("Live recordings on a full disk")
struct WavRecordingFileTests {
    @Test("the write that fails reports once and the samples before it stay")
    func failedWriteKeepsEarlierSamples() throws {
        let disk = FillingDisk(writes: 2)
        let file = try WavRecordingFile(temporaryDirectory: "wav-recording-file-tests", write: disk.write)
        #expect(file.append(pcm([1, 2])) == nil)
        #expect(file.append(pcm([3, 4])) != nil)
        #expect(file.append(pcm([5, 6])) == nil)
        let result = file.finish()
        let url = try #require(result.url)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect((result.error as? CocoaError)?.code == .fileWriteOutOfSpace)
        #expect(try samples(url) == [1, 2])
    }

    @Test("a file at its largest size stops with a reason and keeps a header that fits")
    func sizeLimit() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let file = try WavRecordingFile(url: url, maximumDataBytes: 6)
        #expect(file.append(pcm([1, 2])) == nil)
        #expect(file.append(pcm([3, 4])) is WavRecordingFile.SizeLimitReached)
        #expect(file.append(pcm([5])) == nil)
        let result = file.finish()
        #expect(result.url == url)
        #expect(result.error is WavRecordingFile.SizeLimitReached)
        #expect(try samples(url) == [1, 2])
        #expect(Data(try Data(contentsOf: url).prefix(WavWriter.headerSize)) == WavWriter.header(dataSize: 4))

        #expect(WavRecordingFile.maximumDataBytes < Int(UInt32.max) - 36)
        // The helper that takes a count never stops the app on a large one.
        #expect(WavWriter.header(dataSize: Int(UInt32.max) + 10) == WavWriter.header(dataSize: UInt32.max))
    }

    @Test("a file that cannot take its header throws and leaves nothing behind")
    func failedHeaderRemovesTheFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).wav")
        #expect(throws: CocoaError.self) { try WavRecordingFile(url: url, write: FillingDisk(writes: 0).write) }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test("the meeting recording keeps what it has, says so once and never ends the meeting")
    func meetingRecordingStopsAlone() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let disk = FillingDisk(writes: 2)
        let writer = try MeetingRecordingWriter(destination: url, channels: 2, write: disk.write)
        var reports = 0
        writer.onWriteFailure = { _ in reports += 1 }
        for value in Int16(1)...4 {
            writer.appendMic([value])
            writer.appendSystem([value * 10])
        }
        let result = writer.stopRecording()
        #expect(reports == 1)
        #expect(result.recordingURL == url)
        #expect((result.error as? CocoaError)?.code == .fileWriteOutOfSpace)
        #expect(try samples(url) == [1, 10])
    }

    @Test("a chunk that lost its disk keeps its place, and the next chunk records again")
    func chunksRecoverWithTheDisk() throws {
        let full = OSAllocatedUnfairLock(initialState: false)
        let recorder = try PCMChunkRecorder(directoryName: "wav-recording-file-tests") { handle, data in
            guard !full.withLock({ $0 }) else { throw CocoaError(.fileWriteOutOfSpace) }
            try handle.write(contentsOf: data)
        }
        recorder.append([1, 2])
        full.withLock { $0 = true }
        recorder.append([3])
        // No room for a new file either, so the open one stays.
        #expect(recorder.rotateFile() == nil)
        full.withLock { $0 = false }
        let first = try #require(recorder.rotateFile())
        recorder.append([4])
        let second = try #require(recorder.stop())
        defer { for url in [first, second] { try? FileManager.default.removeItem(at: url) } }
        #expect(try samples(first) == [1, 2])
        #expect(try samples(second) == [4])
    }

    @Test("a chosen microphone goes on in a meeting and reports the failure in a dictation", arguments: [true, false])
    func audioQueueOnAFullDisk(meeting: Bool) throws {
        let driver = ContractQueueDriver()
        // The header fits, the samples do not. In a meeting not even the header has to.
        let recorder = AudioQueueInputRecorder(
            directoryName: "wav-recording-file-tests", native: driver.operations,
            keepsCapturingWithoutFile: meeting, writeFile: FillingDisk(writes: meeting ? 0 : 1).write
        )
        let failed = DispatchSemaphore(value: 0)
        let delivered = OSAllocatedUnfairLock(initialState: [Int16]())
        recorder.onRecordingFailed = { _ in failed.signal() }
        recorder.onCapturedAudio = { audio in delivered.withLock { $0 += audio.samples } }
        try recorder.start()
        defer { recorder.cancel() }
        driver.emit([0.5, 0.5], host: mach_absolute_time())
        recorder.drainAcceptedAudio()
        driver.emit([0.5], host: mach_absolute_time())
        recorder.drainAcceptedAudio()
        #expect(delivered.withLock { $0.count } == (meeting ? 3 : 0))
        #expect(failed.wait(timeout: .now() + (meeting ? 0.05 : 5)) == (meeting ? .timedOut : .success))
    }

    @Test("the automatic microphone goes on in a meeting without a file")
    func streamingMicrophoneOnAFullDisk() throws {
        let recorder = StreamingMicRecorder(
            directoryName: "wav-recording-file-tests", keepsCapturingWithoutFile: true,
            writeFile: FillingDisk(writes: 0).write
        )
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1))
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 64))
        buffer.frameLength = 64
        buffer.floatChannelData?[0].update(repeating: 0.25, count: 64)
        let delivered = OSAllocatedUnfairLock(initialState: 0)
        recorder.onCapturedAudio = { audio in delivered.withLock { $0 += audio.samples.count } }
        recorder.onRecordingFailed = { _ in Issue.record("A full disk is no microphone failure in a meeting") }
        let tap = try recorder.testing_startWithTap(format: format)
        tap(buffer, AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: 1)))
        #expect(recorder.stop() == nil)
        #expect(delivered.withLock { $0 } == 64)
    }

    @Test("the line of a running meeting puts the microphone first, then lost audio, then the disk")
    func noticeOrder() {
        var notices = MeetingCaptureNotices()
        #expect(notices.message(microphone: nil) == nil)
        notices.raise(.lowDiskSpace)
        notices.raise(.recordingStopped)
        notices.raise(.recordingStopped)
        #expect(notices.standing == [.recordingStopped, .lowDiskSpace])
        #expect(notices.message(microphone: nil) == MeetingCaptureNotice.recordingStopped.message)
        #expect(notices.message(microphone: "Microphone") == "Microphone")
        #expect(MeetingRecordingDiskSpace.isLow(MeetingRecordingDiskSpace.lowBytes - 1))
        #expect(!MeetingRecordingDiskSpace.isLow(MeetingRecordingDiskSpace.lowBytes))
        #expect(!MeetingRecordingDiskSpace.isLow(nil))
    }

    @Test("the disk warning ends when there is room again, and not just above the limit", .timeLimit(.minutes(1)))
    func diskWarningEnds() async {
        let session = MeetingSession(title: "disk space", calendarEventID: nil, backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: URL(fileURLWithPath: NSTemporaryDirectory()),
                                  menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: AppConfig(), templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: TranscriptionCoordinator(),
            meetingMicRecorder: RouteAwareMeetingMicRecorder(systemDefaultRecorder:
                StreamingMeetingMicRecorderAdapter(recorder: ContractProducer(useQueue: false), kind: .systemDefaultStreaming)),
            systemAudioCapture: ContractSystemAudio(),
            aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor()))
        let told = AsyncStream<String>.makeStream()
        session.onCaptureNotice = { if $0 == .lowDiskSpace { told.continuation.yield("low") } }
        session.onCaptureNoticeEnded = { if $0 == .lowDiskSpace { told.continuation.yield("over") } }
        var answers = told.stream.makeAsyncIterator()
        let limit = MeetingRecordingDiskSpace.lowBytes
        let enough = limit + MeetingRecordingDiskSpace.recoveryMargin
        // Each look gives one answer. A disk that says nothing leaves the warning as it was.
        for (free, expected) in [(limit - 1, "low"), (limit, "low"), (nil, "low"), (enough, "over"), (limit - 1, "low")] as [(Int64?, String)] {
            session.freeDiskSpace = { free }
            session.testingPipelineBarrier { session.checkDiskSpace() }
            #expect(await answers.next() == expected)
        }
    }

    private func pcm(_ samples: [Int16]) -> Data {
        samples.withUnsafeBufferPointer { Data(buffer: $0) }
    }

    private func samples(_ url: URL) throws -> [Int16] {
        try Data(contentsOf: url).dropFirst(WavWriter.headerSize)
            .withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
    }
}
