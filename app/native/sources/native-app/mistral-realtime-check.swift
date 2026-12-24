// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Realtime Check
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import Foundation
import TranscriberCore

// MARK: - 2. CHECK
/// Streams a finished recording the way a microphone would, for the opt-in check of the command
/// line tool. It uses the app's own session, so the check covers what the app runs.
public enum MistralRealtimeCheck {
    public struct Result: Sendable {
        public let text: String
        public let firstTextSeconds: TimeInterval?
        public let elapsedSeconds: TimeInterval
    }

    public static func run(wavURL: URL, apiKey: String, languages: [String]) async throws -> Result {
        try await run(wavURL: wavURL, apiKey: apiKey, languages: languages, transport: MistralWebSocketTransport(),
                      pause: .milliseconds(100))
    }

    static func run(wavURL: URL, apiKey: String, languages: [String], transport: any MistralRealtimeTransport,
                    pause: Duration) async throws -> Result {
        let file = try AVAudioFile(forReading: wavURL, commonFormat: .pcmFormatFloat32, interleaved: false)
        let clock = FirstText()
        let configuration = MistralRealtimeConfiguration(apiKey: apiKey, language: .resolve(languages), biasTerms: [])
        let session = MistralRealtimeSession(configuration: configuration, transport: transport) { _ in clock.mark() }
        try await session.start()
        let frames = AVAudioFrameCount(file.processingFormat.sampleRate / 10)
        do {
            while file.framePosition < file.length {
                try Task.checkCancellation()
                guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames) else { break }
                try file.read(into: buffer, frameCount: frames)
                guard buffer.frameLength > 0, let channel = buffer.floatChannelData?[0] else { break }
                let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
                try await session.append(MistralRealtimeProtocol.pcm16(samples))
                try await Task.sleep(for: pause)
            }
            let text = try await session.finish()
            return Result(text: text, firstTextSeconds: clock.seconds, elapsedSeconds: Date().timeIntervalSince(clock.started))
        } catch {
            await session.cancel()
            throw error
        }
    }

    private final class FirstText: @unchecked Sendable {
        let started = Date()
        private let lock = NSLock()
        private var first: TimeInterval?
        var seconds: TimeInterval? { lock.withLock { first } }
        func mark() { lock.withLock { if first == nil { first = Date().timeIntervalSince(started) } } }
    }
}
