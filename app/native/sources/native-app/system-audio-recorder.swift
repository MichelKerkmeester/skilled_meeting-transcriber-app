// ───────────────────────────────────────────────────────────────
// MODULE: System Audio Recorder
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import ScreenCaptureKit
import TranscriberCore
import os

final class SystemAudioRecorder: NSObject, SCStreamOutput, SCStreamDelegate, SystemAudioCapturing, SystemAudioDiagnosticsProviding {
    var onPCMSamples: (([Int16]) -> Void)?
    var onCaptureGap: ((Int) -> Void)?
    /// Resume starts it over. The session has filled what was missing at the pause, and the time a
    /// new stream takes to start counts from there.
    private let captureGap = OSAllocatedUnfairLock(initialState: MeetingCaptureGap())

    private var stream: SCStream?
    /// Written on outputQueue. Start and stop touch it while no stream runs.
    private var outputFile: WavRecordingFile?
    private let outputQueue = DispatchQueue(label: "com.skilled.transcriber.system-audio")
    private(set) var isRecording = false
    private(set) var isPaused = false
    /// Fired when macOS ended the stream. Resume, or a new switch to Live meeting, starts another.
    var onCaptureFailure: ((Error) -> Void)?
    private let streamEnded = OSAllocatedUnfairLock(initialState: false)
    var captureIsDead: Bool { streamEnded.withLock { $0 } }
    /// Stands in for ScreenCaptureKit in tests.
    var startStreamForTesting: (() async throws -> Void)?

    /// This way of capturing falls under Screen Recording. A stream that runs was allowed.
    var access: SystemAudioAccess { isRecording || CGPreflightScreenCaptureAccess() ? .allowed : .refused }

    private static let sampleRate: Double = 16_000
    private static let channels: Int = 1
    private let diagnosticsLock = OSAllocatedUnfairLock(initialState: DiagnosticsState())

    private struct DiagnosticsState {
        var callbackCount = 0
        var bufferCount = 0
        var emptyBufferCount = 0
        var unsupportedFormatCount = 0
        var inputByteCount = 0
        var bytesWritten = 0
        var sourceSampleRate: Double = 0
        var sourceChannels: UInt32 = 0
        var preConversion = AudioSampleStats()
        var postConversion = AudioSampleStats()
    }

    var diagnosticsSnapshot: SystemAudioCaptureDiagnosticsSnapshot {
        diagnosticsLock.withLock { state in
            SystemAudioCaptureDiagnosticsSnapshot(
                backend: "ScreenCaptureKit",
                callbackCount: state.callbackCount,
                bufferCount: state.bufferCount,
                emptyBufferCount: state.emptyBufferCount,
                unsupportedFormatCount: state.unsupportedFormatCount,
                inputByteCount: state.inputByteCount,
                bytesWritten: state.bytesWritten,
                sourceSampleRate: state.sourceSampleRate,
                sourceChannels: state.sourceChannels,
                preConversion: state.preConversion.snapshot(),
                postConversion: state.postConversion.snapshot()
            )
        }
    }

    override init() {
        super.init()
    }

    func start() async throws {
        guard !isRecording else { return }

        outputFile = try WavRecordingFile(temporaryDirectory: "transcriber-system-audio")
        captureGap.withLock { $0.restart() }
        isRecording = true
        isPaused = false

        do {
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask { [weak self] in
                    guard let self else { return }
                    try await self.startStream()
                    fputs("[system-audio] SCStream capture started\n", stderr)
                }
                group.addTask {
                    try await Task.sleep(for: .seconds(5))
                    throw NSError(domain: "SystemAudio", code: 3, userInfo: [
                        NSLocalizedDescriptionKey: "Timed out while starting system audio capture",
                    ])
                }

                guard let _ = try await group.next() else {
                    throw NSError(domain: "SystemAudio", code: 4, userInfo: [
                        NSLocalizedDescriptionKey: "System audio startup ended unexpectedly",
                    ])
                }
                group.cancelAll()
            }
        } catch {
            fputs("[system-audio] SCStream start failed: \(error)\n", stderr)
            cleanupFailedStart()
            throw error
        }
    }

    func stop() -> URL? {
        guard isRecording || outputFile != nil else { return nil }
        isRecording = false
        isPaused = false
        streamEnded.withLock { $0 = false }
        onPCMSamples = nil
        onCaptureGap = nil

        if let stream {
            let semaphore = DispatchSemaphore(value: 0)
            Task {
                try? await stream.stopCapture()
                semaphore.signal()
            }
            _ = semaphore.wait(timeout: .now() + 3)
        }
        stream = nil

        // Silence for a pause can still wait here.
        let file = outputQueue.sync { () -> WavRecordingFile? in
            defer { outputFile = nil }
            return outputFile
        }
        let completedURL = file?.finish().url
        fputs("[system-audio] capture stopped, \(file?.dataBytes ?? 0) bytes written\n", stderr)
        return completedURL
    }

    func pause() {
        guard isRecording else { return }
        isPaused = true
    }

    func resume() {
        guard isRecording else { return }
        captureGap.withLock { $0.restart(at: MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time())) }
        isPaused = false
        let ended = streamEnded.withLock { ended -> Bool in
            defer { ended = false }
            return ended
        }
        if ended { restartStream() }
    }

    func beginTimeline() {
        captureGap.withLock { $0.beginIfNew(at: MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time())) }
    }

    func fillFile(to frames: Int) {
        outputQueue.async { [weak self] in
            guard let self, let file = self.outputFile else { return }
            // A block that still waits behind this one has no gap left to fill.
            captureGap.withLock { $0.begin(at: MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time())) }
            let missing = frames - file.dataBytes / MemoryLayout<Int16>.size
            guard let error = file.appendSilence(frames: missing) else { return }
            fputs("[system-audio] stopped writing the system track, live capture goes on: \(error)\n", stderr)
        }
    }

    /// Fills the time ScreenCaptureKit did not deliver, before a block that starts at `time`.
    private func fillGap(before time: CMTime, count: Int) {
        // A time ahead of now is on another clock and says nothing about a gap.
        let now = MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time())
        let frame = time.isNumeric ? Int64((time.seconds * Self.sampleRate).rounded()) : now + 1
        let startFrame = frame <= now ? frame : nil
        let missing = captureGap.withLock { $0.frames(before: startFrame, count: count) }
        guard missing > 0 else { return }
        fputs("[system-audio] filling a gap of \(missing) frames\n", stderr)
        outputFile?.appendSilence(frames: missing)
        onCaptureGap?(missing)
    }

    /// macOS ends a stream when its display goes away or when the person stops sharing. The file
    /// stays open, so a restarted stream goes on in it.
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        guard self.stream === stream else { return }
        noteStreamEnded(error)
    }

    func noteStreamEnded(_ error: Error) {
        guard isRecording else { return }
        stream = nil
        streamEnded.withLock { $0 = true }
        fputs("[system-audio] SCStream ended: \(error)\n", stderr)
        onCaptureFailure?(error)
    }

    private func restartStream() {
        Task { [weak self] in
            guard let self, isRecording else { return }
            do {
                try await startStream()
                guard !isRecording, let late = stream else { return }
                // Stop came while the new stream started.
                stream = nil
                try? await late.stopCapture()
            } catch {
                noteStreamEnded(error)
            }
        }
    }

    /// Test-only: drive the recording flag without a real stream.
    func testing_setRecording(_ value: Bool) {
        isRecording = value
    }

    // MARK: - 1. SC STREAM SETUP

    private func startStream() async throws {
        if let startStreamForTesting { return try await startStreamForTesting() }
        // Get shareable content (required to create a filter)
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)

        // Create a filter that captures all audio — use a display filter with audio only
        guard let display = content.displays.first else {
            throw NSError(domain: "SystemAudio", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "No display found for SCStream",
            ])
        }

        let filter = SCContentFilter(display: display, excludingWindows: [])

        let config = SCStreamConfiguration()
        // Audio-only: disable video capture
        config.width = 2
        config.height = 2
        // 1 fps minimum (can't set 0)
        config.minimumFrameInterval = CMTime(value: 1, timescale: 1)
        config.showsCursor = false

        // Audio configuration
        config.capturesAudio = true
        config.sampleRate = Int(Self.sampleRate)
        config.channelCount = Self.channels
        config.excludesCurrentProcessAudio = true

        let stream = SCStream(filter: filter, configuration: config, delegate: self)
        try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: outputQueue)
        try await stream.startCapture()
        self.stream = stream
    }

    // MARK: - 2. SC STREAM OUTPUT

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio, isRecording, !isPaused else { return }
        diagnosticsLock.withLock { $0.callbackCount += 1 }

        guard let blockBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else {
            diagnosticsLock.withLock { $0.emptyBufferCount += 1 }
            return
        }
        let length = CMBlockBufferGetDataLength(blockBuffer)
        guard length > 0 else {
            diagnosticsLock.withLock { $0.emptyBufferCount += 1 }
            return
        }

        // Get the audio format
        guard let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer) else { return }
        guard let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee else { return }
        diagnosticsLock.withLock { state in
            state.bufferCount += 1
            state.inputByteCount += length
            state.sourceSampleRate = asbd.mSampleRate
            state.sourceChannels = asbd.mChannelsPerFrame
        }

        // Extract raw audio bytes
        var dataPointer: UnsafeMutablePointer<Int8>?
        let status = CMBlockBufferGetDataPointer(blockBuffer, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: nil, dataPointerOut: &dataPointer)
        guard status == kCMBlockBufferNoErr, let dataPointer else { return }

        // Convert float32 samples to int16 PCM for WAV
        if asbd.mFormatFlags & kAudioFormatFlagIsFloat != 0 {
            let floatCount = length / MemoryLayout<Float>.size
            let floatPointer = UnsafeRawPointer(dataPointer).bindMemory(to: Float.self, capacity: floatCount)

            // If stereo, mix down to mono
            let outputSamples: Int
            if Int(asbd.mChannelsPerFrame) > 1 {
                let channelCount = Int(asbd.mChannelsPerFrame)
                outputSamples = floatCount / channelCount
            } else {
                outputSamples = floatCount
            }

            var int16Data = Data(count: outputSamples * 2)
            var preConversion = [Float]()
            preConversion.reserveCapacity(outputSamples)
            int16Data.withUnsafeMutableBytes { rawBuffer in
                let int16Buffer = rawBuffer.bindMemory(to: Int16.self)
                let channels = Int(asbd.mChannelsPerFrame)
                for i in 0..<outputSamples {
                    var sample: Float
                    if channels > 1 {
                        // Average channels for mono mixdown
                        var sum: Float = 0
                        for ch in 0..<channels {
                            sum += floatPointer[i * channels + ch]
                        }
                        sample = sum / Float(channels)
                    } else {
                        sample = floatPointer[i]
                    }
                    preConversion.append(sample)
                    let clamped = max(-1.0, min(1.0, sample))
                    int16Buffer[i] = Int16(clamped * 32767.0)
                }
            }
            let int16Samples = int16Data.withUnsafeBytes { rawBuffer in
                Array(rawBuffer.bindMemory(to: Int16.self))
            }
            let bytesToWrite = int16Data.count
            let preConversionSamples = preConversion

            fillGap(before: CMSampleBufferGetPresentationTimeStamp(sampleBuffer), count: int16Samples.count)
            appendToFile(int16Data)
            diagnosticsLock.withLock { state in
                state.bytesWritten += bytesToWrite
                state.preConversion.addFloats(preConversionSamples)
                state.postConversion.addInt16(int16Samples)
            }
            onPCMSamples?(int16Samples)
        } else {
            guard asbd.mFormatID == kAudioFormatLinearPCM,
                  asbd.mBitsPerChannel == 16,
                  abs(asbd.mSampleRate - Self.sampleRate) < 1.0,
                  (asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved) == 0
            else {
                diagnosticsLock.withLock { $0.unsupportedFormatCount += 1 }
                fputs("[system-audio] unsupported SCStream integer PCM format rate=\(asbd.mSampleRate) channels=\(asbd.mChannelsPerFrame) bits=\(asbd.mBitsPerChannel) flags=\(asbd.mFormatFlags)\n", stderr)
                return
            }

            let rawData = Data(bytes: dataPointer, count: length)
            let interleavedSamples = rawData.withUnsafeBytes { rawBuffer in
                Array(rawBuffer.bindMemory(to: Int16.self))
            }
            let channels = max(Int(asbd.mChannelsPerFrame), 1)
            let int16Samples: [Int16]
            if channels == 1 {
                int16Samples = interleavedSamples
            } else {
                let frameCount = interleavedSamples.count / channels
                int16Samples = (0..<frameCount).map { frame in
                    var sum = 0
                    for channel in 0..<channels {
                        sum += Int(interleavedSamples[frame * channels + channel])
                    }
                    return Int16(clamping: sum / channels)
                }
            }
            let int16Data = int16Samples.withUnsafeBufferPointer { Data(buffer: $0) }
            fillGap(before: CMSampleBufferGetPresentationTimeStamp(sampleBuffer), count: int16Samples.count)
            appendToFile(int16Data)
            diagnosticsLock.withLock { state in
                state.bytesWritten += int16Data.count
                state.preConversion.addInt16(interleavedSamples)
                state.postConversion.addInt16(int16Samples)
            }
            onPCMSamples?(int16Samples)
        }
    }

    /// A disk that is full ends the file only. The live transcript goes on without it.
    private func appendToFile(_ pcm: Data) {
        guard let error = outputFile?.append(pcm) else { return }
        fputs("[system-audio] stopped writing the system track, live capture goes on: \(error)\n", stderr)
    }

    private func cleanupFailedStart() {
        // The receiver stays connected: the same recorder is started again when the person retries.
        isRecording = false
        isPaused = false
        stream = nil

        outputFile?.discard()
        outputFile = nil
    }
}
