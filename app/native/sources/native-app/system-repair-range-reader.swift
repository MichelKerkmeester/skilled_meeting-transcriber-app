// ───────────────────────────────────────────────────────────────
// MODULE: System Repair Range Reader
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import FluidAudio
import Foundation

/// Reads one range of samples from a finished recording, so the repair pass at the end of a
/// meeting opens only the range a repair segment needs instead of holding the whole recording
/// in memory while it transcribes. On the format every recorder of the app writes, 16 kHz mono
/// float, the read matches the whole-file read of `AudioConverter.resampleAudioFile` sample for
/// sample, because both open the file the same way and convert each stored sample the same way.
/// Any other format throws, and the caller answers from the whole-file read instead.
///
/// The same enum also walks a whole file in windows for the speech detector, handing one
/// detector chunk at a time to a step closure, so the speech pass never holds the recording
/// whole either.
enum SystemRepairRangeReader {
    /// The rate the recorders write and the speech detector reads.
    static let sampleRate: Double = 16_000

    /// The samples the walk reads at a time: a whole multiple of the detector chunk size,
    /// about thirty seconds, so one window stays small next to a whole recording.
    static let windowSampleCount = VadManager.chunkSize * 117

    /// Returns the samples of `startSample..<endSample`, read only from that range of the file.
    /// Throws when the range lies outside the file, when the file does not hold 16 kHz mono
    /// float samples, or when a read fails. The recording file is only read, never written.
    static func read(from url: URL, startSample: Int, endSample: Int, fileSampleCount: Int) throws -> [Float] {
        guard startSample >= 0, endSample > startSample, endSample <= fileSampleCount else {
            throw CocoaError(.fileReadCorruptFile)
        }
        // The same opener the whole-file read uses, so both see the same processing format.
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        guard format.sampleRate == sampleRate, format.channelCount == 1,
              format.commonFormat == .pcmFormatFloat32, !format.isInterleaved,
              endSample <= Int(file.length) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        file.framePosition = AVAudioFramePosition(startSample)

        var samples: [Float] = []
        samples.reserveCapacity(endSample - startSample)
        // One second at a time, so a long segment never needs a buffer of its own length.
        let capacity = AVAudioFrameCount(min(endSample - startSample, Int(sampleRate)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else {
            throw CocoaError(.fileReadTooLarge)
        }
        var remaining = endSample - startSample
        while remaining > 0 {
            try file.read(into: buffer, frameCount: AVAudioFrameCount(min(remaining, Int(capacity))))
            // A short read before the end of the range means the file cannot give the range.
            guard buffer.frameLength > 0, let channelData = buffer.floatChannelData else {
                throw CocoaError(.fileReadCorruptFile)
            }
            samples.append(contentsOf: UnsafeBufferPointer(start: channelData[0], count: Int(buffer.frameLength)))
            remaining -= Int(buffer.frameLength)
        }
        return samples
    }

    /// What the speech pass gets from one file after the walk.
    enum FileSpeechRead {
        /// One probability per detector chunk, in file order, and the sample count the file gave.
        case streamed(probabilities: [Float], fileSampleCount: Int)
        /// The samples of the whole-file read, for a file the walk cannot read.
        case wholeFile(samples: [Float])
    }

    /// Walks the file in windows and hands the step one detector chunk at a time, carrying the
    /// state each call returns into the next. Only the probabilities are kept, so a long
    /// recording never lies in memory whole. A window is a whole multiple of the detector chunk
    /// size and is split into chunks from its first sample, so the walk gives the step the same
    /// chunks in the same order, on the same state chain, as the whole-file read gives the
    /// detector. Segmenting the kept probabilities once at the end therefore gives the same
    /// segments.
    ///
    /// The file is opened and checked the same way `read` opens it, and one open file serves
    /// the whole walk. A file that is not 16 kHz mono float, or whose read fails at any point,
    /// answers as `.wholeFile` with the samples of the whole-file read, so the caller still
    /// gets segments for it. An error the step throws itself
    /// propagates and is never answered by a second attempt. An empty file walks no window and
    /// answers with no probabilities and a sample count of zero.
    static func walk<State>(
        file url: URL,
        initialState: State,
        step: ([Float], State) async throws -> (probability: Float, state: State)
    ) async throws -> FileSpeechRead {
        // The same opener and format check the range read uses, so both see the same samples.
        // Any problem opening or checking the file answers from the whole-file read.
        let file: AVAudioFile
        do {
            file = try AVAudioFile(forReading: url)
        } catch {
            return .wholeFile(samples: try AudioConverter().resampleAudioFile(url))
        }
        let format = file.processingFormat
        guard format.sampleRate == sampleRate, format.channelCount == 1,
              format.commonFormat == .pcmFormatFloat32, !format.isInterleaved else {
            return .wholeFile(samples: try AudioConverter().resampleAudioFile(url))
        }

        let fileSampleCount = Int(file.length)
        var probabilities: [Float] = []
        probabilities.reserveCapacity(fileSampleCount / VadManager.chunkSize + 1)
        var state = initialState
        var windowStart = 0
        while windowStart < fileSampleCount {
            let windowLength = min(windowSampleCount, fileSampleCount - windowStart)
            let window: [Float]
            do {
                // The buffer the read makes is released when the pool drains, so each window is
                // released before the next is read.
                window = try autoreleasepool {
                    try readWindow(from: file, format: format, frameCount: windowLength)
                }
            } catch {
                // A read that fails at any point answers from the whole-file read.
                return .wholeFile(samples: try AudioConverter().resampleAudioFile(url))
            }
            // Each chunk goes to the step as it is. The last one can be short, and the detector
            // pads it itself in both paths.
            var offset = 0
            while offset < window.count {
                let chunkLength = min(VadManager.chunkSize, window.count - offset)
                let outcome = try await step(Array(window[offset..<(offset + chunkLength)]), state)
                probabilities.append(outcome.probability)
                state = outcome.state
                offset += chunkLength
            }
            windowStart += windowLength
        }
        return .streamed(probabilities: probabilities, fileSampleCount: fileSampleCount)
    }

    /// Reads exactly `frameCount` frames from the file's current position, one second at a time
    /// as the range read does. Throws when a read fails or comes up empty before the window is
    /// full, which means the file cannot give the window.
    private static func readWindow(
        from file: AVAudioFile,
        format: AVAudioFormat,
        frameCount: Int
    ) throws -> [Float] {
        var samples: [Float] = []
        samples.reserveCapacity(frameCount)
        let capacity = AVAudioFrameCount(min(frameCount, Int(sampleRate)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else {
            throw CocoaError(.fileReadTooLarge)
        }
        var remaining = frameCount
        while remaining > 0 {
            try file.read(into: buffer, frameCount: AVAudioFrameCount(min(remaining, Int(capacity))))
            guard buffer.frameLength > 0, let channelData = buffer.floatChannelData else {
                throw CocoaError(.fileReadCorruptFile)
            }
            samples.append(contentsOf: UnsafeBufferPointer(start: channelData[0], count: Int(buffer.frameLength)))
            remaining -= Int(buffer.frameLength)
        }
        return samples
    }
}
