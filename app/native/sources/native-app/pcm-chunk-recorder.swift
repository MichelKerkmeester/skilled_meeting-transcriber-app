// ───────────────────────────────────────────────────────────────
// MODULE: PCM Chunk Recorder
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import os

final class PCMChunkRecorder {
    private let makeFile: () throws -> WavRecordingFile
    private let lock: OSAllocatedUnfairLock<WavRecordingFile?>
    /// Called once per file, on the caller's queue, when the file can take no more audio.
    var onWriteFailure: ((Error) -> Void)?

    init(
        directoryName: String,
        write: @escaping WavRecordingFile.Write = { try $0.write(contentsOf: $1) }
    ) throws {
        let makeFile = { try WavRecordingFile(temporaryDirectory: directoryName, write: write) }
        self.makeFile = makeFile
        lock = OSAllocatedUnfairLock(initialState: try makeFile())
    }

    func append(_ samples: [Int16]) {
        guard !samples.isEmpty else { return }
        let pcmData = samples.withUnsafeBufferPointer { Data(buffer: $0) }
        report(lock.withLock { $0?.append(pcmData) })
    }

    private func report(_ error: Error?) {
        guard let error else { return }
        fputs("[pcm-chunk-recorder] stopped writing a chunk: \(error)\n", stderr)
        onWriteFailure?(error)
    }

    var currentFileURL: URL? {
        lock.withLock { $0?.url }
    }

    /// Starts a new file and gives the finished one. When no new file can be made the current one
    /// stays open, so its audio goes with the next rotation.
    func rotateFile() -> URL? {
        let next: WavRecordingFile
        do {
            next = try makeFile()
        } catch {
            fputs("[pcm-chunk-recorder] failed to rotate file: \(error)\n", stderr)
            return nil
        }
        return lock.withLock { file -> WavRecordingFile? in
            defer { file = next }
            return file
        }?.finish().url
    }

    /// Whether the open file is fresh. After a rotation without a URL it tells a file that was
    /// replaced from one that stayed open.
    var isAtFileStart: Bool { lock.withLock { $0.map { $0.dataBytes == 0 && $0.failure == nil } ?? false } }

    func appendSilence(frames: Int) {
        report(lock.withLock { $0?.appendSilence(frames: frames) })
    }

    func stop() -> URL? {
        take()?.finish().url
    }

    func cancel() {
        take()?.discard()
    }

    private func take() -> WavRecordingFile? {
        lock.withLock { file -> WavRecordingFile? in
            defer { file = nil }
            return file
        }
    }
}
