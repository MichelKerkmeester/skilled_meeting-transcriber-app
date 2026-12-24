// ───────────────────────────────────────────────────────────────
// MODULE: Wav Recording File
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One WAV file that grows while audio arrives. Every live recorder writes through it, because
// the older `FileHandle.write(_:)` raises an exception Swift cannot catch when the disk is full.
import Foundation

/// The owner serializes every call: a recorder keeps the file inside its own lock or queue.
final class WavRecordingFile: @unchecked Sendable {
    typealias Write = (FileHandle, Data) throws -> Void

    /// A WAV file counts its bytes in 32 bits. This stops well before that, after about 17 hours of
    /// a meeting recording with two channels.
    static let maximumDataBytes = 4_000_000_000

    struct SizeLimitReached: LocalizedError {
        var errorDescription: String? { "The recording reached the largest size a WAV file can have." }
    }

    let url: URL
    private(set) var dataBytes = 0
    /// The first write that failed. From then on the file keeps what it has and takes nothing more.
    private(set) var failure: Error?
    private let handle: FileHandle
    private let channels: UInt16
    private let maximumDataBytes: Int
    private let write: Write

    /// Creates the file with a placeholder header. A file that cannot take its header is removed.
    init(
        url: URL,
        channels: UInt16 = WavWriter.channels,
        maximumDataBytes: Int = WavRecordingFile.maximumDataBytes,
        write: @escaping Write = { try $0.write(contentsOf: $1) }
    ) throws {
        guard FileManager.default.createFile(atPath: url.path, contents: nil),
              let handle = FileHandle(forWritingAtPath: url.path) else {
            throw CocoaError(.fileWriteUnknown, userInfo: [
                NSFilePathErrorKey: url.path,
                NSLocalizedDescriptionKey: "Could not open the recording file for writing.",
            ])
        }
        self.url = url
        self.handle = handle
        self.channels = channels
        self.maximumDataBytes = maximumDataBytes
        self.write = write
        do {
            try write(handle, WavWriter.header(dataSize: 0, channels: channels))
        } catch {
            try? handle.close()
            try? FileManager.default.removeItem(at: url)
            throw error
        }
    }

    /// Creates the file under a fresh name in a temporary folder of its recorder.
    convenience init(
        temporaryDirectory name: String,
        channels: UInt16 = WavWriter.channels,
        write: @escaping Write = { try $0.write(contentsOf: $1) }
    ) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try self.init(
            url: directory.appendingPathComponent(UUID().uuidString).appendingPathExtension("wav"),
            channels: channels,
            write: write
        )
    }

    /// Adds samples. The error comes back once, on the write that failed. Later calls do nothing,
    /// so a full disk never costs the capture or the live transcript.
    @discardableResult
    func append(_ pcm: Data) -> Error? {
        guard failure == nil, !pcm.isEmpty else { return nil }
        do {
            guard dataBytes + pcm.count <= maximumDataBytes else { throw SizeLimitReached() }
            try write(handle, pcm)
            dataBytes += pcm.count
            return nil
        } catch {
            failure = error
            return error
        }
    }

    /// Adds silence in small writes, so an hour of it never stands in memory. Nothing for zero or less.
    @discardableResult
    func appendSilence(frames: Int) -> Error? {
        var left = frames * Int(channels) * 2
        let block = Data(count: 64_000)
        while left > 0 {
            if let error = append(left < block.count ? Data(count: left) : block) { return error }
            left -= block.count
        }
        return nil
    }

    /// Writes the final header and closes. A file without samples is removed and gives no URL.
    /// `error` is the first thing that went wrong, also when the samples written before it survive.
    func finish(synchronize: (FileHandle) throws -> Void = { _ in }) -> (url: URL?, error: Error?) {
        var closingError: Error?
        do {
            // A write that failed halfway leaves bytes the header does not count.
            if failure != nil { try handle.truncate(atOffset: UInt64(WavWriter.headerSize + dataBytes)) }
            try handle.seek(toOffset: 0)
            try write(handle, WavWriter.header(dataSize: dataBytes, channels: channels))
            try synchronize(handle)
        } catch {
            closingError = error
        }
        do {
            try handle.close()
        } catch {
            closingError = closingError ?? error
        }
        guard dataBytes > 0 else {
            try? FileManager.default.removeItem(at: url)
            return (nil, failure ?? closingError)
        }
        return (url, failure ?? closingError)
    }

    /// Closes the file and deletes it.
    func discard() {
        try? handle.close()
        try? FileManager.default.removeItem(at: url)
    }
}
