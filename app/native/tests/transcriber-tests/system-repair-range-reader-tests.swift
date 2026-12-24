// ───────────────────────────────────────────────────────────────
// MODULE: System Repair Range Reader Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import FluidAudio
import Foundation
import Testing
@testable import TranscriberApp

/// The range read must give the same samples the whole-file read gives, because the repair
/// pass at the end of a meeting now reads each repair segment from its own range of the file.
/// Every sound here is invented and written to a temporary folder.
@Suite("System repair range reader")
struct SystemRepairRangeReaderTests {

    /// A deterministic invented signal that varies from sample to sample.
    private func inventedSamples(count: Int) -> [Float] {
        (0..<count).map { index in
            0.6 * Float(sin(Double(index) * 0.05)) + 0.3 * Float(sin(Double(index) * 0.011))
        }
    }

    /// Writes invented samples as the 16 kHz mono file every recorder of the app writes.
    private func writeInventedFile(samples: [Float]) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-range-\(UUID().uuidString).wav")
        try WavWriter.writeWAV(samples: samples, to: url)
        return url
    }

    @Test("ranges at the start, the middle and the end match the whole-file read sample for sample")
    func rangesMatchWholeFileRead() throws {
        let url = try writeInventedFile(samples: inventedSamples(count: 48_000))
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try AudioConverter().resampleAudioFile(url)
        #expect(whole.count == 48_000)

        let ranges = [(0, 1_000), (20_000, 23_500), (47_000, 48_000), (0, 48_000)]
        for (start, end) in ranges {
            let ranged = try SystemRepairRangeReader.read(
                from: url, startSample: start, endSample: end, fileSampleCount: whole.count)
            #expect(ranged == Array(whole[start..<end]), "range \(start)..<\(end)")
        }
    }

    @Test("a range longer than one buffer fills across reads")
    func longRangeAcrossBuffers() throws {
        let url = try writeInventedFile(samples: inventedSamples(count: 48_000))
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try AudioConverter().resampleAudioFile(url)

        // Two and a half seconds, so the read fills three buffers of one second each.
        let ranged = try SystemRepairRangeReader.read(
            from: url, startSample: 5_000, endSample: 45_000, fileSampleCount: whole.count)
        #expect(ranged.count == 40_000)
        #expect(ranged == Array(whole[5_000..<45_000]))
    }

    @Test("a file shorter than one piece reads whole and refuses a range past its end")
    func shortFile() throws {
        let url = try writeInventedFile(samples: inventedSamples(count: 4_000))
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try AudioConverter().resampleAudioFile(url)
        #expect(whole.count == 4_000)

        let wholeRange = try SystemRepairRangeReader.read(
            from: url, startSample: 0, endSample: 4_000, fileSampleCount: whole.count)
        #expect(wholeRange == whole)
        let tail = try SystemRepairRangeReader.read(
            from: url, startSample: 3_000, endSample: 4_000, fileSampleCount: whole.count)
        #expect(tail == Array(whole[3_000..<4_000]))

        // A range past the end refuses, even when the caller's count would allow it.
        #expect(throws: CocoaError.self) {
            try SystemRepairRangeReader.read(
                from: url, startSample: 0, endSample: 4_001, fileSampleCount: 4_001)
        }
        #expect(throws: CocoaError.self) {
            try SystemRepairRangeReader.read(
                from: url, startSample: 4_000, endSample: 4_000, fileSampleCount: whole.count)
        }
    }

    @Test("a border inside speech cuts at the exact sample without fading")
    func borderInsideSpeech() throws {
        // Half a second of silence, one second of a loud alternating tone, half a second of silence.
        var samples = [Float](repeating: 0, count: 8_000)
        samples.append(contentsOf: (0..<16_000).map { $0 % 2 == 0 ? Float(0.8) : Float(-0.8) })
        samples.append(contentsOf: [Float](repeating: 0, count: 8_000))
        let url = try writeInventedFile(samples: samples)
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try AudioConverter().resampleAudioFile(url)

        // Both borders land inside the tone, not on its edges.
        let start = 8_000 + 137
        let end = 8_000 + 16_000 - 211
        let ranged = try SystemRepairRangeReader.read(
            from: url, startSample: start, endSample: end, fileSampleCount: whole.count)
        #expect(ranged == Array(whole[start..<end]))
        let first = try #require(ranged.first)
        let last = try #require(ranged.last)
        #expect(first != 0 && last != 0)
    }

    @Test("a broken file throws")
    func brokenFile() throws {
        let garbage = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-broken-\(UUID().uuidString).wav")
        try Data(repeating: 0xAB, count: 256).write(to: garbage)
        defer { try? FileManager.default.removeItem(at: garbage) }
        #expect(throws: (any Error).self) {
            try SystemRepairRangeReader.read(
                from: garbage, startSample: 0, endSample: 100, fileSampleCount: 100)
        }

        // A header that promises more sound than the file holds refuses the missing tail.
        let truncated = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-truncated-\(UUID().uuidString).wav")
        var data = WavWriter.header(dataSize: 32_000)
        data.append(Data(repeating: 0x01, count: 2_000))
        try data.write(to: truncated)
        defer { try? FileManager.default.removeItem(at: truncated) }
        #expect(throws: (any Error).self) {
            try SystemRepairRangeReader.read(
                from: truncated, startSample: 0, endSample: 16_000, fileSampleCount: 16_000)
        }
    }

    @Test("a file at another rate throws, and the session fallback answers from the whole-file read")
    func otherRateFallsBack() throws {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-8k-\(UUID().uuidString).wav")
        let frames = AVAudioFrameCount(16_000)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        for index in 0..<Int(frames) {
            buffer.floatChannelData?[0][index] = 0.5 * Float(sin(Double(index) * 0.05))
        }
        // The file is complete only after its writer is gone.
        do {
            let file = try AVAudioFile(forWriting: url, settings: format.settings)
            try file.write(from: buffer)
        }
        defer { try? FileManager.default.removeItem(at: url) }

        // The range read refuses a file that is not 16 kHz mono float.
        #expect(throws: CocoaError.self) {
            try SystemRepairRangeReader.read(
                from: url, startSample: 0, endSample: 1_000, fileSampleCount: 16_000)
        }

        // The session answers from the whole-file read of today, resampled and sliced.
        let whole = try AudioConverter().resampleAudioFile(url)
        #expect(whole.count >= 6_000)
        let answered = try MeetingSession.repairSegmentSamples(
            from: url, startSample: 2_000, endSample: 6_000, fileSampleCount: whole.count)
        #expect(answered == Array(whole[2_000..<6_000]))
    }

    @Test("the session answer agrees with the range read on a file it can read")
    func sessionAnswerAgreesWithRangeRead() throws {
        let url = try writeInventedFile(samples: inventedSamples(count: 32_000))
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try AudioConverter().resampleAudioFile(url)

        let ranged = try SystemRepairRangeReader.read(
            from: url, startSample: 4_000, endSample: 12_000, fileSampleCount: whole.count)
        let answered = try MeetingSession.repairSegmentSamples(
            from: url, startSample: 4_000, endSample: 12_000, fileSampleCount: whole.count)
        #expect(answered == ranged)
        #expect(answered == Array(whole[4_000..<12_000]))
    }

    /// The memory the process holds now, as Activity Monitor counts it.
    private func footprint() -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? Int(info.phys_footprint) : 0
    }

    @Test("a segment of a one hour recording takes a small part of the memory the whole file takes")
    func oneHourFileStaysSmall() throws {
        let hour = 57_600_000
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-hour-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        // An hour of silence that takes no room on the disk: the header, then a hole.
        let header = WavWriter.header(dataSize: UInt32(hour * 2))
        try header.write(to: url)
        let handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: UInt64(header.count + hour * 2))
        try handle.close()

        // Other tests share the process, so the quietest of three reads counts.
        var least = Int.max
        for _ in 0..<3 {
            let before = footprint()
            let samples = try SystemRepairRangeReader.read(
                from: url, startSample: hour - 480_000, endSample: hour, fileSampleCount: hour)
            least = min(least, footprint() - before)
            #expect(samples.count == 480_000)
        }
        let whole = hour * MemoryLayout<Float>.size
        print("MEMORY one hour file: a 30 second segment \(least / 1_000_000) MB, the whole file \(whole / 1_000_000) MB")
        #expect(least < whole / 5)
    }

    @Test("the session fallback throws on a broken file instead of inventing samples")
    func sessionFallbackThrowsOnBrokenFile() throws {
        let garbage = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-broken-\(UUID().uuidString).wav")
        try Data(repeating: 0xCD, count: 128).write(to: garbage)
        defer { try? FileManager.default.removeItem(at: garbage) }
        #expect(throws: (any Error).self) {
            try MeetingSession.repairSegmentSamples(
                from: garbage, startSample: 0, endSample: 100, fileSampleCount: 100)
        }
    }
}

/// Records what the walk hands to the step, so a test can check it afterwards.
private actor SpeechWalkProbe {
    private(set) var chunks: [[Float]] = []
    private(set) var states: [Int] = []
    private(set) var stepCalls = 0
    private(set) var peakFootprint = 0
    private(set) var mostSamplesInOneWindow = 0
    private var samplesInWindow = 0

    /// Keeps every chunk, for the small file a chunking check walks.
    func recordChunk(_ chunk: [Float], state: Int) {
        stepCalls += 1
        chunks.append(chunk)
        states.append(state)
    }

    /// Keeps only counts and the running peak, so walking an hour stays cheap.
    func recordCheapChunk(length: Int, footprint: Int, windowSampleCount: Int) {
        stepCalls += 1
        peakFootprint = max(peakFootprint, footprint)
        samplesInWindow += length
        mostSamplesInOneWindow = max(mostSamplesInOneWindow, samplesInWindow)
        if samplesInWindow >= windowSampleCount {
            samplesInWindow = 0
        }
    }
}

/// The speech walk must hand the step the same chunks, in the same order and on the same state
/// chain, as the whole-file read gives the detector, while holding only one window of the file
/// at a time. Every sound here is invented and written to a temporary folder.
@Suite("System repair speech walk")
struct SystemRepairSpeechWalkTests {

    /// A deterministic invented signal that varies from sample to sample.
    private func inventedSamples(count: Int) -> [Float] {
        (0..<count).map { index in
            0.6 * Float(sin(Double(index) * 0.05)) + 0.3 * Float(sin(Double(index) * 0.011))
        }
    }

    /// Writes invented samples as the 16 kHz mono file every recorder of the app writes.
    private func writeInventedFile(samples: [Float]) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-walk-\(UUID().uuidString).wav")
        try WavWriter.writeWAV(samples: samples, to: url)
        return url
    }

    /// The memory the process holds now, as Activity Monitor counts it.
    private func footprint() -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? Int(info.phys_footprint) : 0
    }

    @Test("the walk hands over the whole-file samples in detector chunks, with the state carried across")
    func walkMatchesWholeFileRead() async throws {
        // Three seconds plus an odd rest, so the last chunk is short.
        let sampleCount = 48_000 + 1_234
        let url = try writeInventedFile(samples: inventedSamples(count: sampleCount))
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try AudioConverter().resampleAudioFile(url)
        #expect(whole.count == sampleCount)

        let probe = SpeechWalkProbe()
        let result = try await SystemRepairRangeReader.walk(file: url, initialState: 0) { chunk, state in
            await probe.recordChunk(chunk, state: state)
            return (probability: Float(state), state: state + 1)
        }

        switch result {
        case .streamed(let probabilities, let fileSampleCount):
            let chunks = await probe.chunks
            let states = await probe.states
            let expectedChunks = (sampleCount + VadManager.chunkSize - 1) / VadManager.chunkSize
            #expect(fileSampleCount == whole.count)
            #expect(probabilities.count == expectedChunks)
            #expect(chunks.count == expectedChunks)
            // Joined, the chunks are the whole-file read sample for sample.
            #expect(chunks.flatMap { $0 } == whole)
            // Each chunk is one detector chunk long, but the last.
            for chunk in chunks.dropLast() {
                #expect(chunk.count == VadManager.chunkSize)
            }
            let last = try #require(chunks.last)
            #expect(last.count == sampleCount % VadManager.chunkSize)
            // The state of a step reaches the next step, and the probabilities keep their order.
            #expect(states == Array(0..<chunks.count))
            #expect(probabilities == states.map { Float($0) })
        case .wholeFile:
            Issue.record("the walk sent a file it can read to the whole-file path")
        }
    }

    @Test("a one hour file walked with a cheap step raises the peak footprint by less than twenty megabytes")
    func oneHourWalkStaysSmall() async throws {
        let hour = 57_600_000
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-walk-hour-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        // An hour of invented sound, written one second at a time so the test itself never
        // holds the hour in memory. The header first, then the samples behind it.
        try WavWriter.header(dataSize: hour * 2).write(to: url)
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        var second = 0
        while second < 3_600 {
            var piece = [Int16]()
            piece.reserveCapacity(16_000)
            for index in 0..<16_000 {
                let position = second * 16_000 + index
                let sample = Float((position % 256) - 128) / 128
                piece.append(Int16(sample * 32767))
            }
            try handle.write(contentsOf: piece.withUnsafeBufferPointer { Data(buffer: $0) })
            second += 1
        }

        // Other tests share the process, so the quietest of three walks counts.
        var least = Int.max
        for _ in 0..<3 {
            let probe = SpeechWalkProbe()
            let before = footprint()
            let result = try await SystemRepairRangeReader.walk(file: url, initialState: 0) { chunk, state in
                await probe.recordCheapChunk(
                    length: chunk.count,
                    footprint: footprint(),
                    windowSampleCount: SystemRepairRangeReader.windowSampleCount
                )
                return (probability: 0, state: state)
            }
            let stepCalls = await probe.stepCalls
            let mostInOneWindow = await probe.mostSamplesInOneWindow
            least = min(least, (await probe.peakFootprint) - before)
            switch result {
            case .streamed(let probabilities, let fileSampleCount):
                #expect(fileSampleCount == hour)
                #expect(stepCalls == (hour + VadManager.chunkSize - 1) / VadManager.chunkSize)
                #expect(probabilities.count == stepCalls)
                // The step never sees more than one window of samples before the walk moves on.
                #expect(mostInOneWindow <= SystemRepairRangeReader.windowSampleCount)
            case .wholeFile:
                Issue.record("the walk sent a file it can read to the whole-file path")
            }
        }
        let whole = hour * MemoryLayout<Float>.size
        print("MEMORY one hour walk: peak raise \(least / 1_000_000) MB, the whole file as samples \(whole / 1_000_000) MB")
        #expect(least < 20_000_000)
    }

    @Test("a file at another rate takes the whole-file path")
    func otherRateTakesWholeFilePath() async throws {
        // Two seconds at 8 kHz, written the way the range reader test writes it.
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("system-repair-walk-8k-\(UUID().uuidString).wav")
        let frames = AVAudioFrameCount(16_000)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        for index in 0..<Int(frames) {
            buffer.floatChannelData?[0][index] = 0.5 * Float(sin(Double(index) * 0.05))
        }
        // The file is complete only after its writer is gone.
        do {
            let file = try AVAudioFile(forWriting: url, settings: format.settings)
            try file.write(from: buffer)
        }
        defer { try? FileManager.default.removeItem(at: url) }

        let probe = SpeechWalkProbe()
        let result = try await SystemRepairRangeReader.walk(file: url, initialState: 0) { chunk, state in
            await probe.recordChunk(chunk, state: state)
            return (probability: 0, state: state)
        }
        // The walk refuses a file that is not 16 kHz mono float, never calls the step, and
        // answers with the samples of the whole-file read of today.
        #expect(await probe.stepCalls == 0)
        guard case .wholeFile(let samples) = result else {
            Issue.record("the walk streamed a file at another rate")
            return
        }
        let whole = try AudioConverter().resampleAudioFile(url)
        #expect(samples == whole)
        #expect(!samples.isEmpty)
    }
}
