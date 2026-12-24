// ───────────────────────────────────────────────────────────────
// MODULE: Cleanup Length Stop Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

/// A cut reply once replaced a long dictation and its recording was deleted.
/// Every provider has to refuse such a reply, so the raw words stay.
@Suite("Cleanup length stop")
struct CleanupLengthStopTests {
    private struct Provider {
        let backend: TranscriptCleanupBackendOption
        let format: CustomLLMFormat
        let cut: String
        let finished: String
    }

    private static func provider(_ name: String) -> Provider {
        switch name {
        case "openai":
            return Provider(backend: .hosted(.openAI), format: .openAI,
                cut: #"{"status":"incomplete","incomplete_details":{"reason":"max_output_tokens"},"output_text":"First half"}"#,
                finished: #"{"status":"completed","output_text":"First half and second half"}"#)
        case "anthropic":
            return Provider(backend: .hosted(.anthropic), format: .openAI,
                cut: #"{"stop_reason":"max_tokens","content":[{"type":"text","text":"First half"}]}"#,
                finished: #"{"stop_reason":"end_turn","content":[{"type":"text","text":"First half and second half"}]}"#)
        case "ollama":
            return Provider(backend: .hosted(.ollama), format: .openAI,
                cut: #"{"done":true,"done_reason":"length","message":{"content":"First half"}}"#,
                finished: #"{"done":true,"done_reason":"stop","message":{"content":"First half and second half"}}"#)
        case "lmstudio":
            return Provider(backend: .hosted(.lmStudio), format: .openAI,
                cut: #"{"choices":[{"finish_reason":"length","message":{"content":"First half"}}]}"#,
                finished: #"{"choices":[{"finish_reason":"stop","message":{"content":"First half and second half"}}]}"#)
        case "custom_anthropic":
            return Provider(backend: .hosted(.customLLM), format: .anthropic,
                cut: #"{"stop_reason":"max_tokens","content":[{"type":"text","text":"First half"}]}"#,
                finished: #"{"stop_reason":"end_turn","content":[{"type":"text","text":"First half and second half"}]}"#)
        default:
            return Provider(backend: .hosted(.customLLM), format: .openAI,
                cut: #"{"choices":[{"finish_reason":"length","message":{"content":"First half"}}]}"#,
                finished: #"{"choices":[{"finish_reason":"stop","message":{"content":"First half and second half"}}]}"#)
        }
    }

    private func config(format: CustomLLMFormat) -> AppConfig {
        var config = AppConfig()
        config.openAIAPIKey = "test-key"
        config.anthropicAPIKey = "test-key"
        config.ollamaURL = "http://cleanup.example.test"
        config.lmStudioURL = "http://cleanup.example.test"
        config.postProcessorLMStudioModel = "local-model"
        config.customLLMURL = "https://cleanup.example.test/v1"
        config.customLLMAPIKey = "test-key"
        config.customLLMFormat = format.rawValue
        config.postProcessorCustomLLMModel = "custom-model"
        return config
    }

    private func clean(_ text: String, provider: Provider, reply: String,
                       inspect: @escaping ([String: Any]) -> Void = { _ in }) async throws -> String {
        try await TranscriptCleanupClient.clean(
            text: text, systemPrompt: "Clean the text.", appContext: nil,
            backend: provider.backend, config: config(format: provider.format),
            send: { request in
                if let body = request.httpBody,
                   let json = try JSONSerialization.jsonObject(with: body) as? [String: Any] { inspect(json) }
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (Data(reply.utf8), response)
            }
        ).cleanedOutput
    }

    @Test("a cut reply is refused and a finished reply is used",
          arguments: ["openai", "anthropic", "ollama", "lmstudio", "custom_openai", "custom_anthropic"])
    func cutReplyIsRefused(name: String) async throws {
        let provider = Self.provider(name)
        do {
            _ = try await clean("first half and second half", provider: provider, reply: provider.cut)
            Issue.record("A cut reply must not replace the dictated words")
        } catch TranscriptCleanupError.incompleteOutput {
            // Expected: the runtime falls back to the raw words.
        }
        let finished = try await clean("first half and second half", provider: provider, reply: provider.finished)
        #expect(finished == "First half and second half")
    }

    @Test("only a reply that began and stopped early is reported as cut")
    func cutRepliesAreTold() {
        let cut: [any Error] = [
            TranscriptCleanupError.incompleteOutput("OpenAI"), Qwen3PostProcessorError.incompleteReply,
            ChatGPTResponsesError.incompleteReply(.lengthLimit), ChatGPTResponsesError.incompleteReply(.interrupted),
            ChatGPTResponsesError.streamEnded, ChatGPTResponsesError.replyFailed(code: "server_error", message: "Try later"),
            ChatGPTResponsesError.connectionLost(URLError(.networkConnectionLost)),
            ChatGPTResponsesError.connectionLost(URLError(.timedOut)),
        ]
        for error in cut { #expect(TranscriptCleanupError.isCutReply(error), "\(error)") }
        let other: [any Error] = [
            TranscriptCleanupError.rejectedOutput, TranscriptCleanupError.textTooLong("Ollama"),
            ChatGPTResponsesError.backendFailed(statusCode: 429, message: "Slow down"),
            URLError(.notConnectedToInternet), CancellationError(),
        ]
        for error in other { #expect(!TranscriptCleanupError.isCutReply(error), "\(error)") }
    }

    @Test("a server that names no stop reason still counts as finished")
    func missingReasonIsFinished() {
        #expect(ProviderStopReason.openAIResponses(["output_text": "Text"]) == .finished)
        #expect(ProviderStopReason.chatCompletions(["choices": [["message": ["content": "Text"]]]]) == .finished)
        #expect(ProviderStopReason.anthropicMessages(["content": []]) == .finished)
        #expect(ProviderStopReason.ollama(["message": ["content": "Text"]]) == .finished)
    }

    @Test("a content filter and a refusal count as an early stop in every reply format")
    func filterAndRefusalAreInterrupted() {
        #expect(ProviderStopReason.openAIResponses([
            "status": "incomplete", "incomplete_details": ["reason": "content_filter"],
        ]) == .interrupted)
        // OpenAI reports a refusal inside a reply that is otherwise finished.
        #expect(ProviderStopReason.openAIResponses(["status": "completed", "output": [
            ["type": "message", "content": [["type": "output_text", "text": "First half"], ["type": "refusal", "refusal": "No"]]],
        ]]) == .interrupted)
        #expect(ProviderStopReason.chatCompletions(["choices": [["finish_reason": "content_filter", "message": ["content": "First half"]]]]) == .interrupted)
        #expect(ProviderStopReason.chatCompletions(["choices": [["finish_reason": "stop", "message": ["content": "First half", "refusal": "No"]]]]) == .interrupted)
        #expect(ProviderStopReason.anthropicMessages(["stop_reason": "refusal"]) == .interrupted)
        // The field is present and empty in every ordinary OpenAI reply.
        #expect(ProviderStopReason.chatCompletions(["choices": [["finish_reason": "stop", "message": ["content": "Text", "refusal": NSNull()]]]]) == .finished)
    }

    /// The provider lost the reply halfway, and the text before the break came back
    /// with HTTP 200. It used to count as finished, so the end of the text was lost.
    @Test("a reply that the provider broke off counts as failed, and an unknown reason as finished")
    func brokenReplyIsFailed() {
        func chat(_ reason: String, error: Any? = nil) -> ProviderStopReason {
            var choice: [String: Any] = ["finish_reason": reason, "message": ["content": "First half"]]
            choice["error"] = error
            return .chatCompletions(["choices": [choice]])
        }
        for reason in ["error", "abort", "aborted", "insufficient_system_resource", "repetition"] {
            #expect(chat(reason) == .failed, "\(reason)")
        }
        #expect(chat("stop", error: ["code": 502, "message": "Provider disconnected"]) == .failed)
        #expect(chat("model_length") == .lengthLimit)
        #expect(chat("content_filter", error: ["code": 403]) == .interrupted)
        // Whole replies from compatible servers.
        for reason in ["stop", "eos", "tool_calls"] { #expect(chat(reason) == .finished, "\(reason)") }
        #expect(chat("stop", error: NSNull()) == .finished)

        for status in ["failed", "cancelled"] {
            #expect(ProviderStopReason.openAIResponses(["status": status, "output_text": "First half"]) == .failed)
        }
    }

    @Test("a reply that the provider broke off never replaces the dictated words", arguments: ["error", "model_length"])
    func brokenReplyIsRefused(reason: String) async throws {
        do {
            _ = try await clean("first half and second half", provider: Self.provider("custom_openai"),
                reply: #"{"choices":[{"finish_reason":"\#(reason)","message":{"content":"First half"}}]}"#)
            Issue.record("A broken reply must not replace the dictated words")
        } catch let error as TranscriptCleanupError {
            // The runtime then keeps the raw words and shows the notice.
            #expect(TranscriptCleanupError.isCutReply(error))
        }
    }

    @Test("the output limit grows with the dictation and stays within what endpoints accept")
    func limitScales() async throws {
        let short = TranscriptCleanupClient.cleanupOutputTokenLimit(for: "Hello.", backend: .hosted(.ollama))
        #expect(short >= 1_000)
        #expect(short < 1_100)
        // About ten minutes of speech. The old fixed limit of 1000 tokens cut this.
        let long = String(repeating: "woorden ", count: 1_500)
        for backend in [TranscriptCleanupBackendOption.hosted(.openAI), .hosted(.anthropic),
                        .hosted(.ollama), .hosted(.lmStudio), .hosted(.customLLM)] {
            let limit = TranscriptCleanupClient.cleanupOutputTokenLimit(for: long, backend: backend)
            #expect(limit >= 7_000)
            #expect(limit <= 16_000)
        }
        let huge = String(repeating: "woorden ", count: 50_000)
        #expect(TranscriptCleanupClient.cleanupOutputTokenLimit(for: huge, backend: .hosted(.openAI)) == 16_000)

        let provider = Self.provider("lmstudio")
        var sent: Int?
        _ = try await clean(long, provider: provider,
            reply: #"{"choices":[{"finish_reason":"stop","message":{"content":"Text"}}]}"#) { sent = $0["max_tokens"] as? Int }
        #expect(sent == TranscriptCleanupClient.cleanupOutputTokenLimit(for: long, backend: provider.backend))
    }
}
