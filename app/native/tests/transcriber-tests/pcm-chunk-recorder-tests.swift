// ───────────────────────────────────────────────────────────────
// MODULE: PCM Chunk Recorder Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("PCMChunkRecorder")
struct PCMChunkRecorderTests {

    @Test("rotateFile finalizes the current chunk and starts a new one")
    func rotatesChunks() throws {
        let recorder = try PCMChunkRecorder(directoryName: "pcm-chunk-recorder-tests")
        recorder.append([100, 200, 300])

        let firstChunkURL = try #require(recorder.rotateFile())
        recorder.append([400, 500])
        let secondChunkURL = try #require(recorder.stop())

        #expect(try readMonoPCM16WAVSamples(from: firstChunkURL) == [100, 200, 300])
        #expect(try readMonoPCM16WAVSamples(from: secondChunkURL) == [400, 500])
    }

    @Test("cancel removes the in-progress chunk file")
    func cancelRemovesTempFile() throws {
        let recorder = try PCMChunkRecorder(directoryName: "pcm-chunk-recorder-tests")
        recorder.append([100, 200, 300])

        recorder.cancel()
        #expect(recorder.stop() == nil)
    }

    @Test("a chunk track that stops writing tells once through the meeting notice")
    func chunkWriteFailureTellsOnce() async throws {
        let capture = StartCapture(system: StartSystemAudio(.ready))
        let notices = OSAllocatedUnfairLock(initialState: [MeetingCaptureNotice]())
        capture.session.onCaptureNotice = { notice in notices.withLock { $0.append(notice) } }
        // The header fits, then the disk is full for every track.
        capture.session.recordingWrite = { handle, data in
            guard data.count == WavWriter.headerSize else { throw CocoaError(.fileWriteOutOfSpace) }
            try handle.write(contentsOf: data)
        }
        try await capture.session.testingStartCapture()
        try await MeetingStartTests.wait { capture.session.captureStatus.systemAudio == .joined }
        try capture.speak(frames: 1_024)
        capture.system.hear([Int16](repeating: 9, count: 1_600))
        // The microphone and the call chunk both stop writing; the meeting tells it once.
        try await MeetingStartTests.wait { notices.withLock { !$0.isEmpty } }
        #expect(notices.withLock { $0 } == [.recordingStopped])
        StartCapture.remove(await capture.session.testingFinishCapture())
    }

    @Test("a kept recording and the chunk tracks that fail together tell once")
    func keptRecordingAndChunksTellOnce() async throws {
        let capture = StartCapture(system: StartSystemAudio(.ready), savePolicy: .always)
        let notices = OSAllocatedUnfairLock(initialState: [MeetingCaptureNotice]())
        capture.session.onCaptureNotice = { notice in notices.withLock { $0.append(notice) } }
        capture.session.recordingWrite = { handle, data in
            guard data.count == WavWriter.headerSize else { throw CocoaError(.fileWriteOutOfSpace) }
            try handle.write(contentsOf: data)
        }
        try await capture.session.testingStartCapture()
        try await MeetingStartTests.wait { capture.session.captureStatus.systemAudio == .joined }
        try capture.speak(frames: 1_024)
        capture.system.hear([Int16](repeating: 9, count: 1_600))
        try await MeetingStartTests.wait { notices.withLock { !$0.isEmpty } }
        // Ending writes what still waits, so every track has met the full disk by then.
        StartCapture.remove(await capture.session.testingFinishCapture())
        #expect(notices.withLock { $0 } == [.recordingStopped])
    }

    private func readMonoPCM16WAVSamples(from url: URL) throws -> [Int16] {
        let data = try Data(contentsOf: url)
        let sampleBytes = data.subdata(in: 44..<data.count)
        return sampleBytes.withUnsafeBytes { rawBuffer in
            Array(rawBuffer.bindMemory(to: Int16.self)).map(Int16.init(littleEndian:))
        }
    }
}
