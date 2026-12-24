// ───────────────────────────────────────────────────────────────
// MODULE: Ollama Context Policy Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

/// A server drops the start of a prompt that is longer than its context and
/// says nothing, so the size has to follow the text.
@Suite("Ollama context policy")
struct OllamaContextPolicyTests {
    @Test("limits come from the model, and a missing answer is no limit")
    func readsLimits() {
        let limits = OllamaContextPolicy.limits(from: [
            "parameters": "temperature 0.7\nnum_ctx 16384",
            "model_info": ["general.architecture": "qwen3", "qwen3.context_length": 40_960, "other.context_length": 512],
        ])
        #expect(limits == .init(maximum: 40_960, configured: 16_384))
        #expect(OllamaContextPolicy.limits(from: [:]) == .init())
    }

    @Test("the size holds prompt and reply, never passes the model and never shrinks its own setting")
    func sizes() {
        let open = OllamaContextPolicy.Limits()
        #expect(OllamaContextPolicy.contextTokens(promptBytes: 1_000, outputTokens: 1_000, limits: open) == 4_096)
        let long = OllamaContextPolicy.contextTokens(promptBytes: 100_000, outputTokens: 8_192, limits: open) ?? 0
        #expect(long >= 48_192)
        #expect(OllamaContextPolicy.contextTokens(promptBytes: 1_000, outputTokens: 1_000,
            limits: .init(maximum: 40_960, configured: 16_384)) == 16_384)
        #expect(OllamaContextPolicy.contextTokens(promptBytes: 100_000, outputTokens: 2_048, limits: .init(maximum: 8_192)) == nil)
    }

    @Test("a transcript that fits is left alone, and notes that fill the model are named")
    func transcriptCap() throws {
        let limits = OllamaContextPolicy.Limits(maximum: 8_192)
        let short = String(repeating: "a", count: 1_000), long = String(repeating: "a", count: 100_000)
        #expect(try MeetingSummaryClient.ollamaTranscriptCap(transcript: short, fixedBytes: 2_000, requestedOutput: nil, limits: limits) == 0)
        #expect(try MeetingSummaryClient.ollamaTranscriptCap(transcript: long, fixedBytes: 2_000, requestedOutput: nil, limits: .init()) == 0)
        let cap = try MeetingSummaryClient.ollamaTranscriptCap(transcript: long, fixedBytes: 2_000, requestedOutput: nil, limits: limits)
        #expect(cap > 5_000 && cap < 20_480)
        #expect(throws: MeetingSummaryError.self) {
            try MeetingSummaryClient.ollamaTranscriptCap(transcript: long, fixedBytes: 90_000, requestedOutput: nil, limits: limits)
        }
    }

    @Test("a long dictation gets the room it needs, a short one is sent as before", arguments: [20, 1_500])
    func cleanupRequest(words: Int) async throws {
        var config = AppConfig()
        config.ollamaURL = "http://cleanup.example.test"
        var context: Int?
        var asked = 0
        let text = String(repeating: "woorden ", count: words)
        _ = try await TranscriptCleanupClient.clean(
            text: text, systemPrompt: "Clean the text.", appContext: nil,
            backend: .hosted(.ollama), config: config,
            send: { request in
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                if request.url?.lastPathComponent == "show" {
                    asked += 1
                    return (Data(#"{"model_info":{"general.architecture":"qwen3","qwen3.context_length":40960}}"#.utf8), response)
                }
                let body = try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any]
                context = (body?["options"] as? [String: Int])?["num_ctx"]
                return (Data(#"{"done_reason":"stop","message":{"content":"Woorden."}}"#.utf8), response)
            }
        )
        #expect(asked == (words == 20 ? 0 : 1))
        #expect(words == 20 ? context == nil : (context ?? 0) > 11_000)
    }

    /// Answers `show` for a model of 8,192 tokens and keeps the options of every chat request.
    private final class SmallModelServer: @unchecked Sendable {
        var options: [[String: Int]] = []

        func send(_ request: URLRequest) throws -> (Data, URLResponse) {
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            if request.url?.lastPathComponent == "show" {
                return (Data(#"{"model_info":{"general.architecture":"llama","llama.context_length":8192}}"#.utf8), response)
            }
            let body = try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any]
            options.append(body?["options"] as? [String: Int] ?? [:])
            return (Data(#"{"done_reason":"stop","message":{"content":"Woorden."}}"#.utf8), response)
        }
    }

    private var smallModelConfig: AppConfig {
        var config = AppConfig()
        config.ollamaURL = "http://cleanup.example.test"
        return config
    }

    /// The writing path always asks for 12,000 tokens. That limit once refused every edit on a
    /// model of 8,192 tokens before anything was sent.
    @Test("a small model still gets a short edit that asks for a large reply")
    func smallModelGetsShortEdit() async throws {
        let server = SmallModelServer()
        let text = try await TranscriptCleanupClient.generate(
            systemPrompt: "Edit the text.", userPrompt: "Make this shorter.",
            backend: .hosted(.ollama), model: "llama3", config: smallModelConfig,
            maxOutputTokens: 12_000, send: { try server.send($0) }
        )
        #expect(text == "Woorden.")
        #expect(server.options.count == 1)
        #expect(server.options.first?["num_ctx"] == 8_192)
        // Past its context the server drops the prompt, so the reply has to stop before that.
        let limit = server.options.first?["num_predict"] ?? 0
        #expect(limit > 7_000 && limit < 8_192)
    }

    @Test("a text that fills a small model is refused before it is sent, and the reason says so")
    func smallModelRefusesLongText() async throws {
        let server = SmallModelServer()
        do {
            _ = try await TranscriptCleanupClient.generate(
                systemPrompt: "Edit the text.", userPrompt: String(repeating: "woorden ", count: 3_000),
                backend: .hosted(.ollama), model: "llama3", config: smallModelConfig,
                maxOutputTokens: 12_000, send: { try server.send($0) }
            )
            Issue.record("The server would drop the start of this text")
        } catch let error as TranscriptCleanupError {
            guard case .textTooLong = error else { throw error }
            #expect(error.localizedDescription.contains("too long"))
        }
        #expect(server.options.isEmpty)
    }

    /// 1,100 words need 3,520 estimated tokens on each side, which fits. The generous limit of
    /// 1,000 plus half the bytes does not, and once made the dictation keep its raw words.
    @Test("a small model cleans a dictation that fits with a reply of the same length")
    func smallModelCleansFittingDictation() async throws {
        let server = SmallModelServer()
        let text = String(repeating: "woorden ", count: 1_100)
        _ = try await TranscriptCleanupClient.clean(
            text: text, systemPrompt: "Clean the text.", appContext: nil,
            backend: .hosted(.ollama), config: smallModelConfig, send: { try server.send($0) }
        )
        #expect(server.options.first?["num_ctx"] == 8_192)
        #expect((server.options.first?["num_predict"] ?? 0) >= OllamaContextPolicy.estimatedTokens(utf8Bytes: text.utf8.count))
    }

    @Test("a model that holds the wanted reply is asked for exactly that")
    func roomKeepsTheWantedReply() {
        let large = OllamaContextPolicy.room(promptBytes: 1_000, wantedOutput: 12_000, minimumOutput: 2_000,
                                             limits: .init(maximum: 40_960))
        #expect(large?.contextTokens == 16_384)
        #expect(large?.outputTokens == 12_000)
        let open = OllamaContextPolicy.room(promptBytes: 1_000, wantedOutput: 12_000, minimumOutput: 2_000, limits: .init())
        #expect(open?.outputTokens == 12_000)
    }
}
