// ───────────────────────────────────────────────────────────────
// MODULE: Dictation Audio Window Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import Testing
@testable import TranscriberApp

/// A long dictation once went to a model that could not hold it, and the end
/// was cut without an error while the recording was deleted.
@Suite("Dictation audio window")
struct DictationAudioWindowTests {
    private actor Trace {
        var seconds: [Double] = []
        func add(_ value: Double) -> Int {
            seconds.append(value)
            return seconds.count
        }
    }

    /// Runs a silent recording through the dictation path with a stand-in model.
    private func windows(for backend: BackendOption, seconds: Int) async throws -> (lengths: [Double], text: String) {
        let url = try WavWriter.writeTemporaryWAV(samples: [Float](repeating: 0, count: seconds * 16_000))
        defer { try? FileManager.default.removeItem(at: url) }
        let trace = Trace()
        let coordinator = TranscriptionCoordinator()
        await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, audio in
            let file = try AVAudioFile(forReading: audio)
            let part = await trace.add(Double(file.length) / file.processingFormat.sampleRate)
            return .init(text: "part \(part).", segments: [])
        })
        let result = try await coordinator.transcribeDictation(at: url, backend: backend)
        return (await trace.seconds, result.text.lowercased())
    }

    @Test("Voxtral takes a short dictation whole and a long one in windows it can hold")
    func voxtralWindows() async throws {
        let short = try await windows(for: .voxtralMini, seconds: 60)
        #expect(short.lengths.count == 1)

        let long = try await windows(for: .voxtralMini, seconds: 300)
        #expect(long.lengths.count == 3)
        #expect(long.lengths.allSatisfy { $0 <= 120 })
        #expect(long.lengths.reduce(0, +) >= 300)
        for part in 1...3 { #expect(long.text.contains("part \(part)")) }
    }

    @Test("Granite keeps one pass for a dictation of a few minutes")
    func graniteLimit() {
        #expect(DictationAudioWindow.maximumSeconds(for: .graniteSpeech41) == 480)
    }

    @Test("Gemma 4 and Qwen3 ASR get no window above 30 seconds", arguments: ["e2b", "e4b", "qwen"])
    func thirtySecondModels(name: String) async throws {
        let backend: BackendOption = switch name {
        case "e2b": .gemma4E2BLiteRT
        case "e4b": .gemma4E4BLiteRT
        default: .qwen3Asr
        }
        #expect(try await windows(for: backend, seconds: 30).lengths == [30])

        // The full recording once went to the model, which refused it, also on Retry.
        let long = try await windows(for: backend, seconds: 56)
        #expect(long.lengths.count == 3)
        #expect(long.lengths.allSatisfy { $0 <= 30 && $0 >= 1 })
        for part in 1...3 { #expect(long.text.contains("part \(part)")) }
    }

    @Test("a model without a limit gets the recording itself")
    func unlimitedBackends() {
        #expect(DictationAudioWindow.maximumSeconds(for: .whisperSmall) == nil)
        #expect(DictationAudioWindow.maximumSeconds(for: .parakeetMultilingual) == nil)
    }

    @Test("a full output limit is an error, not a short text")
    func outputLimit() throws {
        for model in MLXSpeechModel.allCases {
            try model.requireCompleteText(generatedTokens: model.maximumOutputTokens - 1)
            #expect(throws: MLXSpeechError.self) {
                try model.requireCompleteText(generatedTokens: model.maximumOutputTokens)
            }
        }
    }
}
