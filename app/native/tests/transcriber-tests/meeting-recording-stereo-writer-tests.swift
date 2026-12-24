// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Recording Stereo Writer Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Meeting recording stereo writer")
struct MeetingRecordingStereoWriterTests {

    @Test("stereo writer interleaves microphone then system samples")
    func interleavesMicrophoneThenSystem() throws {
        let root = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("stereo.wav")
        let writer = try MeetingRecordingWriter(destination: url, channels: 2)
        writer.appendMic([1, 2, 3])
        writer.appendSystem([10, 20])
        _ = writer.stopRecording()

        let (channels, samples) = try readPCM16WAV(from: url)
        #expect(channels == 2)
        #expect(samples == [1, 10, 2, 20, 3, 0])
    }

    @Test("pause boundary pads the side that has no samples")
    func pauseBoundaryPadsTheSilentSide() throws {
        let root = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("stereo.wav")
        let writer = try MeetingRecordingWriter(destination: url, channels: 2)
        writer.appendSystem([5, 6])
        writer.markPauseBoundary()
        writer.appendMic([7])
        writer.appendSystem([8])
        _ = writer.stopRecording()

        let (_, samples) = try readPCM16WAV(from: url)
        #expect(samples == [0, 5, 0, 6, 7, 8])
    }

    @Test("a side that stays silent never holds the other one in memory")
    func silentSideDoesNotHoldTheFile() throws {
        let root = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("stereo.wav")
        let writer = try MeetingRecordingWriter(destination: url, channels: 2)
        for _ in 0..<20 { writer.appendMic([Int16](repeating: 1, count: 16_000)) }
        // Twenty seconds in person: all but the lead is on disk before Stop.
        let bytes = try Data(contentsOf: url).count
        #expect(bytes == WavWriter.headerSize + (20 * 16_000 - MeetingRecordingWriter.maximumLead) * 4)

        // The call audio returns at its own place, not beside the start of the stretch.
        writer.markPauseBoundary()
        writer.appendSystem([9])
        writer.appendMic([2])
        _ = writer.stopRecording()
        let (_, samples) = try readPCM16WAV(from: url)
        #expect(samples.count == (20 * 16_000 + 1) * 2)
        #expect(Array(samples.suffix(4)) == [1, 0, 2, 9])
        #expect(samples.firstIndex(of: 9) == samples.count - 1)
    }

    @Test("a gap adds only the silence that is not there yet", arguments: [2, 7])
    func gapCountsWhatIsAlreadyPadded(seconds: Int) throws {
        let root = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("stereo.wav")
        let writer = try MeetingRecordingWriter(destination: url, channels: 2)
        writer.appendMic([1])
        writer.appendSystem([1])
        writer.appendSystem([Int16](repeating: 3, count: seconds * 16_000))
        writer.appendGap(frames: seconds * 16_000, toMic: true)
        writer.appendMic([5])
        writer.appendSystem([6])
        _ = writer.stopRecording()
        let (_, samples) = try readPCM16WAV(from: url)
        #expect(samples.count == (seconds * 16_000 + 2) * 2)
        #expect(Array(samples.suffix(2)) == [5, 6])
    }

    @Test("late samples from before a gap do not add its silence twice", arguments: [7, 20, 60])
    func lateSamplesKeepThePadding(seconds: Int) throws {
        let root = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("stereo.wav")
        let writer = try MeetingRecordingWriter(destination: url, channels: 2)
        writer.appendMic([1])
        writer.appendSystem([1])
        // The same gap twice: what the first one used is not there for the second.
        for _ in 0..<2 {
            writer.appendSystem([2])
            for _ in 0..<seconds { writer.appendSystem([Int16](repeating: 3, count: 16_000)) }
            // The echo canceller hands over its last sample when the microphone is back.
            writer.appendMic([4])
            writer.appendGap(frames: seconds * 16_000, toMic: true)
            writer.appendMic([5])
            writer.appendSystem([6])
        }
        _ = writer.stopRecording()
        let (_, samples) = try readPCM16WAV(from: url)
        let turn = seconds * 16_000 + 2
        #expect(samples.count == (1 + 2 * turn) * 2)
        for end in [turn, 2 * turn] { #expect(Array(samples[(end * 2)..<(end * 2 + 2)]) == [5, 6]) }
    }

    @Test("mono writer still averages both sides into one channel")
    func monoWriterStillAverages() throws {
        let root = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("mono.wav")
        let writer = try MeetingRecordingWriter(destination: url)
        writer.appendMic([10, 20])
        writer.appendSystem([30])
        _ = writer.stopRecording()

        let (channels, samples) = try readPCM16WAV(from: url)
        #expect(channels == 1)
        #expect(samples == [20, 20])
    }

    @Test("stereo file opens as two channels with one frame per mixed pair")
    func stereoFileOpensAsTwoChannels() throws {
        let root = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("stereo.wav")
        let writer = try MeetingRecordingWriter(destination: url, channels: 2)
        writer.appendMic([1, 2, 3])
        writer.appendSystem([10, 20])
        _ = writer.stopRecording()

        let file = try AVAudioFile(forReading: url)
        #expect(file.fileFormat.channelCount == 2)
        #expect(file.length == 3)
    }

    @Test("unknown recording format falls back to WAV")
    func unknownFormatFallsBackToWAV() {
        #expect(MeetingRecordingFileFormat.resolved("flac") == .wav)
    }

    private func makeTemporaryDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-stereo-writer-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func readPCM16WAV(from url: URL) throws -> (channels: UInt16, samples: [Int16]) {
        let data = try Data(contentsOf: url)
        #expect(String(data: data.subdata(in: 0..<4), encoding: .ascii) == "RIFF")
        let bytes = [UInt8](data)
        let channels = UInt16(bytes[22]) | UInt16(bytes[23]) << 8
        var samples = [Int16]()
        samples.reserveCapacity((bytes.count - 44) / 2)
        for index in stride(from: 44, to: bytes.count - 1, by: 2) {
            samples.append(Int16(bitPattern: UInt16(bytes[index]) | UInt16(bytes[index + 1]) << 8))
        }
        return (channels, samples)
    }
}
