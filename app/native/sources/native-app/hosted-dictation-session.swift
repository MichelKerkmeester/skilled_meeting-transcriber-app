// ───────────────────────────────────────────────────────────────
// MODULE: Hosted Dictation Session
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

struct HostedDictationResult: Equatable, Sendable {
    let text: String
    let backend: String
    var model: String? = nil
    var endpoint: String? = nil
}

protocol HostedDictationSession: AnyObject {
    var acceptsLiveAudio: Bool { get }
    func append(_ samples: [Float])
    func finish(recordedWAVURL: URL) async throws -> HostedDictationResult
    func cancel()
}

final class OpenAIHostedDictationSession: HostedDictationSession {
    private let stream: OpenAIRealtimeDictationStream
    private let model: String

    let acceptsLiveAudio = true

    init(configuration: OpenAIDictationConfiguration) {
        model = configuration.model
        stream = OpenAIRealtimeDictationStream(configuration: configuration)
    }

    func append(_ samples: [Float]) {
        stream.append(samples)
    }

    func finish(recordedWAVURL _: URL) async throws -> HostedDictationResult {
        HostedDictationResult(text: try await stream.finish(), backend: "openai-realtime", model: model,
            endpoint: OpenAIRealtimeProtocol.endpoint.absoluteString)
    }

    func cancel() {
        stream.cancel()
    }
}

enum HostedDictationFallbackPolicy {
    static func shouldFallback(
        after error: Error,
        taskIsCancelled: Bool = false,
        isCurrentSession: Bool = true
    ) -> Bool {
        guard !taskIsCancelled, isCurrentSession else { return false }
        if error is CancellationError { return false }
        if let urlError = error as? URLError, urlError.code == .cancelled { return false }
        return true
    }
}

enum HostedDictationActivationPolicy {
    static func blockingMessage(
        provider: DictationProvider,
        openAIAPIKey: String,
        mistralAPIKey: String = "",
        isPrivateMode: Bool = false,
        requiresTranscript: Bool = true
    ) -> String? {
        // Direct-audio Quill can answer without its optional question transcript.
        guard requiresTranscript else { return nil }
        switch provider {
        case .local:
            return nil
        case .openAI:
            return openAIAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "OpenAI API key not configured. Add one in Settings → Dictation."
                : nil
        case .mistral:
            if isPrivateMode { return MistralAccess.privateModeReason }
            return mistralAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? MistralTranscriptionError.missingKey.errorDescription
                : nil
        }
    }
}
