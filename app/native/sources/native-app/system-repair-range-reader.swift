// ───────────────────────────────────────────────────────────────
// MODULE: System Repair Range Reader
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation

/// Reads one range of samples from a finished recording, so the repair pass at the end of a
/// meeting opens only the range a repair segment needs instead of holding the whole recording
/// in memory while it transcribes. On the format every recorder of the app writes, 16 kHz mono
/// float, the read matches the whole-file read of `AudioConverter.resampleAudioFile` sample for
/// sample, because both open the file the same way and convert each stored sample the same way.
/// Any other format throws, and the caller answers from the whole-file read instead.
enum SystemRepairRangeReader {
    /// The rate the recorders write and the speech detector reads.
    static let sampleRate: Double = 16_000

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
}
