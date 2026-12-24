// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Recording Writer
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AudioToolbox
import AVFoundation
import Foundation
import TranscriberCore
import os

// MARK: - 2. MEETING RECORDING RECOVERY REFERENCE
/// Local-only recovery metadata stored beside retained audio until database
/// finalization succeeds. No transcript or meeting title is duplicated here.
struct MeetingRecordingRecoveryReference: Codable {
    let meetingID: Int64
    let startTime: String
    let databasePath: String
    /// Older references omit this field and retain their original behavior.
    var pendingRetentionDecision: Bool? = nil
    /// The recording was still growing, so its header is stale and nobody decided about it yet.
    var isInterrupted: Bool? = nil
    /// File name of the recording this one was made from, while that one may still stand beside it.
    var convertedFrom: String? = nil

    init(meetingID: Int64, startTime: String, databasePath: String, pendingRetentionDecision: Bool? = nil,
         isInterrupted: Bool? = nil, convertedFrom: String? = nil) {
        self.meetingID = meetingID
        self.startTime = startTime
        self.databasePath = databasePath
        self.pendingRetentionDecision = pendingRetentionDecision
        self.isInterrupted = isInterrupted
        self.convertedFrom = convertedFrom
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        meetingID = try values.decode(Int64.self, forKey: .meetingID)
        startTime = try values.decode(String.self, forKey: .startTime)
        databasePath = try values.decode(String.self, forKey: .databasePath)
        isInterrupted = try? values.decode(Bool.self, forKey: .isInterrupted)
        convertedFrom = try? values.decode(String.self, forKey: .convertedFrom)
        if !values.contains(.pendingRetentionDecision) {
            pendingRetentionDecision = nil
        } else if try values.decodeNil(forKey: .pendingRetentionDecision) {
            pendingRetentionDecision = nil
        } else {
            // A malformed optional value must not discard recovery or silently
            // assume the user approved retention; ask for a decision again.
            pendingRetentionDecision = (try? values.decode(Bool.self, forKey: .pendingRetentionDecision)) ?? true
        }
    }

    static let suffix = ".recovery.json"

    static func url(for recording: URL) -> URL {
        URL(fileURLWithPath: recording.path + suffix)
    }

    func write(beside recording: URL) throws {
        try JSONEncoder().encode(self).write(to: Self.url(for: recording), options: .atomic)
    }

    static func read(beside recording: URL) -> Self? {
        (try? Data(contentsOf: url(for: recording))).flatMap { try? JSONDecoder().decode(Self.self, from: $0) }
    }

    /// Deletes a recording nobody needs any more together with its reference. The file goes
    /// first, so an interruption leaves a reference without audio, which the next launch drops.
    static func discard(_ recording: URL) {
        try? FileManager.default.removeItem(at: recording)
        try? FileManager.default.removeItem(at: url(for: recording))
    }
}

/// Where a recording the person may keep grows, and how the next launch finds it after a crash.
struct RecoverableMeetingRecording {
    let url: URL
    let reference: MeetingRecordingRecoveryReference
}

// MARK: - 3. MEETING RECORDING FILE FORMAT
enum MeetingRecordingFileFormat: String, CaseIterable, Sendable {
    case m4a
    case wav

    var displayName: String {
        switch self {
        case .m4a:
            return "M4A (AAC, smaller)"
        case .wav:
            return "WAV (lossless)"
        }
    }

    var fileExtension: String {
        switch self {
        case .m4a:
            return "m4a"
        case .wav:
            return "wav"
        }
    }

    static func resolved(_ rawValue: String) -> MeetingRecordingFileFormat {
        MeetingRecordingFileFormat(rawValue: rawValue) ?? .wav
    }
}

// MARK: - 4. MEETING RECORDING STOP RESULT
struct MeetingRecordingStopResult {
    let recordingURL: URL?
    let error: Error?
}

// MARK: - 5. MEETING RECORDING WRITER
final class MeetingRecordingWriter {
    private final class ExportSessionBox: @unchecked Sendable {
        let session: AVAssetExportSession

        init(_ session: AVAssetExportSession) {
            self.session = session
        }
    }

    private struct State {
        var file: WavRecordingFile?
        var pendingMic: [Int16] = []
        var pendingSystem: [Int16] = []
        /// Silence written for a side that no gap has accounted for yet. Late samples from before the
        /// gap do not change it, only `appendGap` and a boundary do.
        var paddedMic = 0
        var paddedSystem = 0
        /// The call side has no source yet, so the microphone is written with silence beside it.
        var systemIsAbsent = false
        /// Late call samples that belong to frames already written.
        var systemFramesToDrop = 0
    }

    /// How far one side may run ahead before silence stands in for the other. It is above the
    /// three seconds the echo canceller may hold the microphone, so late audio still finds its pair.
    static let maximumLead = 5 * Int(WavWriter.sampleRate)

    private let lock = OSAllocatedUnfairLock(initialState: State())
    private let synchronize: (FileHandle) throws -> Void
    /// Channel 0 is the microphone (local side), channel 1 the system audio (remote side), so each side is transcribed apart.
    private let channels: UInt16
    /// Called once, on the caller's queue, when the file can take no more audio. What it holds stays.
    var onWriteFailure: ((Error) -> Void)?

    init(
        destination: URL? = nil,
        channels: UInt16 = 1,
        synchronize: @escaping (FileHandle) throws -> Void = { try $0.synchronize() },
        write: @escaping WavRecordingFile.Write = { try $0.write(contentsOf: $1) }
    ) throws {
        self.channels = channels
        self.synchronize = synchronize
        let tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-meeting-recordings", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        let fileURL = destination ?? tempDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("wav")
        let file = try WavRecordingFile(url: fileURL, channels: channels, write: write)
        lock.withLock { $0 = State(file: file) }
    }

    /// The reference is written before the audio, so no recording stands there without one.
    convenience init(
        recoverable file: RecoverableMeetingRecording,
        channels: UInt16 = 1,
        write: @escaping WavRecordingFile.Write = { try $0.write(contentsOf: $1) }
    ) throws {
        try FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        do {
            try file.reference.write(beside: file.url)
            try self.init(destination: file.url, channels: channels, write: write)
        } catch {
            MeetingRecordingRecoveryReference.discard(file.url)
            throw error
        }
    }

    static func recordingsDirectory(in supportDirectory: URL) -> URL {
        supportDirectory.appendingPathComponent("meeting-recordings", isDirectory: true)
    }

    /// A name in the recordings folder that no other file has.
    static func unusedRecordingURL(named name: String, fileExtension: String, supportDirectory: URL) -> URL {
        let directory = recordingsDirectory(in: supportDirectory)
        var url = directory.appendingPathComponent("\(name).\(fileExtension)")
        var number = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = directory.appendingPathComponent("\(name)-\(number).\(fileExtension)")
            number += 1
        }
        return url
    }

    func appendMic(_ samples: [Int16]) {
        append(samples, toMic: true)
    }

    func appendSystem(_ samples: [Int16]) {
        append(samples, toMic: false)
    }

    /// Writes the microphone alone until the call side joins, so nothing waits in memory for it.
    func markSystemAbsent() {
        report(lock.withLock { state -> Error? in
            guard state.pendingSystem.isEmpty else { return nil }
            state.systemIsAbsent = true
            return writeReadySamples(&state)
        })
    }

    /// The next system sample belongs to this frame of the recording. Cleaned microphone audio
    /// arrives a moment later than the call, so the frames between are silence on the call side.
    func joinSystem(atFrame frame: Int) {
        lock.withLock { state in
            guard state.systemIsAbsent else { return }
            state.systemIsAbsent = false
            // The silence of the wait is placed here, so no later gap may count it again.
            state.paddedSystem = 0
            let written = (state.file?.dataBytes ?? 0) / (2 * Int(channels))
            state.pendingSystem = [Int16](repeating: 0, count: max(0, frame - written))
            state.systemFramesToDrop = max(0, written - frame)
        }
    }

    func stopRecording() -> MeetingRecordingStopResult {
        lock.withLock { state in
            _ = flush(&state)
            defer { state = State() }
            guard let file = state.file else { return MeetingRecordingStopResult(recordingURL: nil, error: nil) }
            let result = file.finish(synchronize: synchronize)
            // A file without samples is gone already, and its reference goes with it.
            if result.url == nil { MeetingRecordingRecoveryReference.discard(file.url) }
            return MeetingRecordingStopResult(recordingURL: result.url, error: result.error)
        }
    }

    func stop() -> URL? {
        stopRecording().recordingURL
    }

    /// Brings both sides to the same position, so what comes next starts together. Needed at a
    /// pause and when a source returns.
    func markPauseBoundary() {
        report(lock.withLock { flush(&$0) })
    }

    /// Silence for a stretch one side did not record. What already stands in for it counts.
    func appendGap(frames: Int, toMic: Bool) {
        report(lock.withLock { state -> Error? in
            let present = min(max(frames, 0), toMic ? state.paddedMic : state.paddedSystem)
            if toMic { state.paddedMic -= present } else { state.paddedSystem -= present }
            var missing = frames - present
            if !toMic {
                let dropped = min(state.systemFramesToDrop, max(missing, 0))
                state.systemFramesToDrop -= dropped
                missing -= dropped
            }
            var failure: Error?
            // In blocks, so a long gap never stands in memory.
            while missing > 0 {
                let silence = [Int16](repeating: 0, count: min(missing, Self.maximumLead))
                if toMic { state.pendingMic += silence } else { state.pendingSystem += silence }
                failure = failure ?? writeReadySamples(&state)
                missing -= silence.count
            }
            return failure
        })
    }

    func cancel() {
        let file = lock.withLock { state -> WavRecordingFile? in
            defer { state = State() }
            return state.file
        }
        guard let file else { return }
        file.discard()
        MeetingRecordingRecoveryReference.discard(file.url)
    }

    private func report(_ error: Error?) {
        guard let error else { return }
        fputs("[meeting-recording] stopped writing the recording, live capture goes on: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
        onWriteFailure?(error)
    }

    static func persistTemporaryRecordingAsync(
        from tempURL: URL,
        meetingTitle: String,
        startedAt: Date,
        supportDirectory: URL,
        fileFormat: MeetingRecordingFileFormat = .m4a
    ) async throws -> URL {
        _ = try WavWriter.repairIncrementalWAV(at: tempURL)
        guard let source = try? AVAudioFile(forReading: tempURL),
              source.length > 0,
              source.fileFormat.streamDescription.pointee.mFormatID == kAudioFormatLinearPCM else {
            throw NSError(
                domain: "MeetingRecordingWriter",
                code: 4,
                userInfo: [NSLocalizedDescriptionKey: "Could not validate the retained meeting WAV file."]
            )
        }

        let recordingsDirectory = Self.recordingsDirectory(in: supportDirectory)
        // A recording that grew in this folder stays where it is, which also works on a full disk.
        let recovery = MeetingRecordingRecoveryReference.read(beside: tempURL)
        if fileFormat == .wav, recovery != nil,
           tempURL.deletingLastPathComponent().standardizedFileURL.path == recordingsDirectory.standardizedFileURL.path {
            return tempURL
        }
        try FileManager.default.createDirectory(
            at: recordingsDirectory,
            withIntermediateDirectories: true
        )

        let destinationURL = recordingsDirectory.appendingPathComponent(
            "\(fileNamePrefix(for: startedAt, title: meetingTitle)).\(fileFormat.fileExtension)"
        )
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        switch fileFormat {
        case .m4a:
            // Encoded in the temporary folder, which every launch empties, so a half made file
            // never stands among the recordings.
            let working = FileManager.default.temporaryDirectory
                .appendingPathComponent("transcriber-meeting-recordings", isDirectory: true)
                .appendingPathComponent(UUID().uuidString).appendingPathExtension("m4a")
            try FileManager.default.createDirectory(at: working.deletingLastPathComponent(), withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: working) }
            try await transcodeWAVToM4AAsync(sourceURL: tempURL, destinationURL: working)
            try publish(working, at: destinationURL, reference: recovery, replacing: tempURL)
            MeetingRecordingRecoveryReference.discard(tempURL)
        case .wav:
            try FileManager.default.moveItem(at: tempURL, to: destinationURL)
        }
        return destinationURL
    }

    /// Puts a finished file among the recordings while its original still stands. Only after this
    /// returns may the caller let the original go.
    static func publish(_ finished: URL, at destination: URL, reference: MeetingRecordingRecoveryReference?,
                        replacing original: URL) throws {
        do {
            let handle = try FileHandle(forUpdating: finished)
            defer { try? handle.close() }
            try handle.synchronize()
            if var reference {
                reference.isInterrupted = nil
                reference.convertedFrom = original.lastPathComponent
                try reference.write(beside: destination)
            }
            try FileManager.default.moveItem(at: finished, to: destination)
        } catch {
            MeetingRecordingRecoveryReference.discard(destination)
            throw error
        }
    }

    private func append(_ samples: [Int16], toMic: Bool) {
        guard !samples.isEmpty else { return }
        report(lock.withLock { state -> Error? in
            if toMic {
                state.pendingMic.append(contentsOf: samples)
            } else {
                let dropped = min(state.systemFramesToDrop, samples.count)
                state.systemFramesToDrop -= dropped
                state.pendingSystem.append(contentsOf: samples.dropFirst(dropped))
            }
            return writeReadySamples(&state)
        })
    }

    private func flush(_ state: inout State) -> Error? {
        defer { state.paddedMic = 0; state.paddedSystem = 0 }
        return writeMixedSamples(state: &state, count: max(state.pendingMic.count, state.pendingSystem.count))
    }

    /// Writes what both sides have, then what one side has beyond the lead it may keep. A source
    /// that stays silent therefore never holds the other one in memory. While the call side has no
    /// source at all the microphone keeps no lead, so a crash finds its audio in the file.
    private func writeReadySamples(_ state: inout State) -> Error? {
        let paired = writeMixedSamples(state: &state, count: min(state.pendingMic.count, state.pendingSystem.count))
        let lead = state.systemIsAbsent ? 0 : Self.maximumLead
        let excess = max(state.pendingMic.count, state.pendingSystem.count) - lead
        guard excess > 0 else { return paired }
        if state.pendingMic.isEmpty { state.paddedMic += excess } else { state.paddedSystem += excess }
        return writeMixedSamples(state: &state, count: excess) ?? paired
    }

    /// Gives the error of the write that failed, once.
    private func writeMixedSamples(state: inout State, count availableCount: Int) -> Error? {
        guard availableCount > 0 else { return nil }

        // Two channels keep the local and remote sides apart, so each can be
        // transcribed and labelled on its own; one channel keeps the averaged mix.
        let pcmData: Data
        if channels == 2 {
            var interleaved = [Int16]()
            interleaved.reserveCapacity(availableCount * 2)
            for index in 0..<availableCount {
                interleaved.append(index < state.pendingMic.count ? state.pendingMic[index] : 0)
                interleaved.append(index < state.pendingSystem.count ? state.pendingSystem[index] : 0)
            }
            pcmData = interleaved.withUnsafeBufferPointer { Data(buffer: $0) }
        } else {
            let mixedSamples = Self.mix(
                mic: Array(state.pendingMic.prefix(availableCount)),
                system: Array(state.pendingSystem.prefix(availableCount))
            )
            pcmData = mixedSamples.withUnsafeBufferPointer { Data(buffer: $0) }
        }
        state.pendingMic.removeFirst(min(availableCount, state.pendingMic.count))
        state.pendingSystem.removeFirst(min(availableCount, state.pendingSystem.count))

        return state.file?.append(pcmData)
    }

    static func fileNamePrefix(for date: Date, title: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd-HH-mm-ss"
        let timestamp = formatter.string(from: date)

        let allowed = CharacterSet.alphanumerics.union(.whitespaces)
        let normalized = title.unicodeScalars.map { allowed.contains($0) ? String($0) : " " }.joined()
        let slug = normalized
            .split(whereSeparator: \.isWhitespace)
            .prefix(6)
            .joined(separator: "-")
            .lowercased()

        return slug.isEmpty ? timestamp : "\(timestamp)-\(slug)"
    }

    private static func mix(mic: [Int16], system: [Int16]) -> [Int16] {
        let maxCount = max(mic.count, system.count)
        var output = [Int16]()
        output.reserveCapacity(maxCount)

        for index in 0..<maxCount {
            let hasMic = index < mic.count
            let hasSystem = index < system.count
            let micValue = hasMic ? Int(mic[index]) : 0
            let systemValue = hasSystem ? Int(system[index]) : 0
            let contributors = (hasMic ? 1 : 0) + (hasSystem ? 1 : 0)
            let averaged = contributors == 0 ? 0 : (micValue + systemValue) / contributors
            output.append(Int16(clamping: averaged))
        }

        return output
    }

    /// The Apple preset produced 11 to 24 kbps files, too thin for reliable
    /// transcription, and the encoder caps 16 kHz AAC at 48 kbps per channel.
    static let targetAACBitRatePerChannel = 64_000

    /// The encoder accepts only its listed rates, so the target is a ceiling:
    /// the highest listed rate at or below it keeps the recording decodable.
    static func aacBitRate(channels: Int, applicable: [Int]) -> Int? {
        let target = targetAACBitRatePerChannel * channels
        let positive = applicable.filter { $0 > 0 }
        if let highest = positive.filter({ $0 <= target }).max() {
            return highest
        }
        return positive.min()
    }

    /// Asks the encoder itself for the rates this format accepts, so the writer
    /// never requests a rate the encoder rejects.
    static func applicableAACBitRates(channels: Int, sampleRate: Double) -> [Int] {
        var sourceFormat = AudioStreamBasicDescription(
            mSampleRate: sampleRate,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 4 * UInt32(channels),
            mFramesPerPacket: 1,
            mBytesPerFrame: 4 * UInt32(channels),
            mChannelsPerFrame: UInt32(channels),
            mBitsPerChannel: 32,
            mReserved: 0
        )
        var destinationFormat = AudioStreamBasicDescription(
            mSampleRate: sampleRate,
            mFormatID: kAudioFormatMPEG4AAC,
            mFormatFlags: 0,
            mBytesPerPacket: 0,
            mFramesPerPacket: 1024,
            mBytesPerFrame: 0,
            mChannelsPerFrame: UInt32(channels),
            mBitsPerChannel: 0,
            mReserved: 0
        )
        var audioConverter: AudioConverterRef?
        guard AudioConverterNew(&sourceFormat, &destinationFormat, &audioConverter) == noErr,
              let audioConverter else {
            return []
        }
        defer { AudioConverterDispose(audioConverter) }

        var size: UInt32 = 0
        guard AudioConverterGetPropertyInfo(
            audioConverter,
            kAudioConverterApplicableEncodeBitRates,
            &size,
            nil
        ) == noErr, size > 0 else {
            return []
        }
        let capacity = Int(size) / MemoryLayout<AudioValueRange>.size
        guard capacity > 0 else { return [] }
        var ranges = [AudioValueRange](repeating: AudioValueRange(mMinimum: 0, mMaximum: 0), count: capacity)
        let status = ranges.withUnsafeMutableBytes { buffer in
            AudioConverterGetProperty(
                audioConverter,
                kAudioConverterApplicableEncodeBitRates,
                &size,
                buffer.baseAddress!
            )
        }
        guard status == noErr else { return [] }

        var rates = [Int]()
        rates.reserveCapacity(capacity)
        for index in 0..<min(capacity, Int(size) / MemoryLayout<AudioValueRange>.size) {
            let maximum = Int(ranges[index].mMaximum)
            if maximum > 0 {
                rates.append(maximum)
            }
        }
        return rates.sorted()
    }

    private static func transcodeWAVToM4AAsync(sourceURL: URL, destinationURL: URL) async throws {
        do {
            try await writeExplicitAACAsync(sourceURL: sourceURL, destinationURL: destinationURL)
        } catch {
            // A meeting recording must never be lost, so a rejected explicit
            // encode falls back to the preset export that always produced a file.
            fputs("[meeting-recording] explicit AAC encode failed, using the preset export: \(error.localizedDescription)\n", stderr)
            try? FileManager.default.removeItem(at: destinationURL)
            try await transcodeWithPresetAsync(sourceURL: sourceURL, destinationURL: destinationURL)
        }
    }

    /// Encodes away from the caller's actor, so a long meeting never blocks UI work.
    private static func writeExplicitAACAsync(sourceURL: URL, destinationURL: URL) async throws {
        try await Task.detached(priority: .utility) {
            try writeExplicitAAC(sourceURL: sourceURL, destinationURL: destinationURL)
        }.value
    }

    private static func writeExplicitAAC(sourceURL: URL, destinationURL: URL) throws {
        let source = try AVAudioFile(forReading: sourceURL)
        let sampleRate = source.processingFormat.sampleRate
        let channels = Int(source.processingFormat.channelCount)
        let applicable = applicableAACBitRates(channels: channels, sampleRate: sampleRate)
        guard let bitRate = aacBitRate(channels: channels, applicable: applicable) else {
            throw NSError(
                domain: "MeetingRecordingWriter",
                code: 5,
                userInfo: [NSLocalizedDescriptionKey: "No AAC bit rate is available for the meeting recording encoder."]
            )
        }
        try writeBuffers(
            sources: [source],
            destinationURL: destinationURL,
            settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: sampleRate,
                AVNumberOfChannelsKey: channels,
                AVEncoderBitRateKey: bitRate
            ]
        )
    }

    /// The destination file is released at the end of this call, which finalizes
    /// it before the caller opens the result.
    private static func writeBuffers(
        sources: [AVAudioFile],
        destinationURL: URL,
        settings: [String: Any]
    ) throws {
        let destination = try AVAudioFile(
            forWriting: destinationURL,
            settings: settings,
            commonFormat: .pcmFormatFloat32,
            interleaved: false
        )
        guard let format = sources.first?.processingFormat,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 32_768) else {
            throw NSError(
                domain: "MeetingRecordingWriter",
                code: 6,
                userInfo: [NSLocalizedDescriptionKey: "Could not allocate a meeting recording encode buffer."]
            )
        }
        for source in sources {
            while source.framePosition < source.length {
                // Reading past the end throws instead of returning an empty buffer,
                // so the last read stops exactly at the final frame.
                let remaining = source.length - source.framePosition
                let frameCount = AVAudioFrameCount(min(Int64(buffer.frameCapacity), remaining))
                try source.read(into: buffer, frameCount: frameCount)
                guard buffer.frameLength > 0 else { break }
                try destination.write(from: buffer)
            }
        }
    }

    private static func transcodeWithPresetAsync(sourceURL: URL, destinationURL: URL) async throws {
        let asset = AVURLAsset(url: sourceURL)
        guard let exportSession = AVAssetExportSession(
            asset: asset,
            presetName: AVAssetExportPresetAppleM4A
        ) else {
            throw NSError(
                domain: "MeetingRecordingWriter",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Could not create M4A export session for meeting recording."]
            )
        }

        exportSession.outputURL = destinationURL
        exportSession.outputFileType = .m4a
        let exportSessionBox = ExportSessionBox(exportSession)

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            exportSessionBox.session.exportAsynchronously {
                guard exportSessionBox.session.status == .completed else {
                    continuation.resume(throwing: exportSessionBox.session.error ?? NSError(
                        domain: "MeetingRecordingWriter",
                        code: 3,
                        userInfo: [NSLocalizedDescriptionKey: "Could not export meeting recording as M4A."]
                    ))
                    return
                }
                continuation.resume(returning: ())
            }
        }
    }

}
