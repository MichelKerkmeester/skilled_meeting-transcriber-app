// ───────────────────────────────────────────────────────────────
// MODULE: Dictation Audio Window
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import TranscriberCore

/// Splits a long dictation for models that cannot take it in one pass.
///
/// A dictation that fits goes to the model whole, as before. A longer one uses
/// the recording replay with windows close to what the model takes, because
/// every seam between two windows can cost or repeat a word.
enum DictationAudioWindow {
    /// The longest audio one pass can hold, or nil for a model that takes any length.
    static func maximumSeconds(for backend: BackendOption) -> Double? {
        switch backend.backend {
        case "mlx-speech":
            // Both leave about eight tokens for each second of speech.
            return backend.model == MLXSpeechModel.voxtralMini.rawValue ? 120 : 480
        case "gemma4-litert", "qwen":
            // Both refuse anything above 30 seconds.
            return 30
        default:
            return nil
        }
    }

    static func isLonger(_ url: URL, than seconds: Double) -> Bool {
        // An unreadable file goes to the model, which names what is wrong with it.
        guard let file = try? AVAudioFile(forReading: url) else { return false }
        return Double(file.length) > file.processingFormat.sampleRate * seconds
    }

    static func transcribe(
        at url: URL,
        backend: BackendOption,
        infer: @escaping @Sendable (URL) async throws -> SpeechTranscriptionResult
    ) async throws -> SpeechTranscriptionResult {
        guard let maximum = maximumSeconds(for: backend), isLonger(url, than: maximum) else {
            return try await infer(url)
        }
        // Resampling can add a few samples, so a window stays clear of the limit.
        // A last window of a few words is padded, because some models refuse it.
        return try await MeetingRecordingTranscriber().transcribe(
            url: url,
            windowSeconds: maximum - 2,
            minimumSeconds: 1,
            infer: { chunk in
                let text = try await NativeFileTranscriber.transcribeGemmaWindow(wavURL: chunk) { window in
                    try await infer(window).text
                }
                return SpeechTranscriptionResult(text: text, segments: [])
            },
            progress: { _, _ in }
        )
    }
}
