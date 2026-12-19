// ───────────────────────────────────────────────────────────────
// MODULE: Hosted Dictation Policy Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

private enum SyntheticHostedFailure: Error {
    case timedOut
}

@Suite("Hosted dictation policy")
struct HostedDictationPolicyTests {
    @Test("non-cancellation hosted failures qualify for local fallback")
    func fallbackPolicy() {
        #expect(HostedDictationFallbackPolicy.shouldFallback(after: SyntheticHostedFailure.timedOut))
        #expect(HostedDictationFallbackPolicy.shouldFallback(after: URLError(.timedOut)))
        #expect(HostedDictationFallbackPolicy.shouldFallback(after: URLError(.notConnectedToInternet)))
        #expect(!HostedDictationFallbackPolicy.shouldFallback(after: CancellationError()))
        #expect(!HostedDictationFallbackPolicy.shouldFallback(after: URLError(.cancelled)))
    }

    @Test("cancelled or stale hosted work cannot start local fallback")
    func staleCompletionDoesNotFallback() {
        let lateFailure = URLError(.timedOut)

        #expect(!HostedDictationFallbackPolicy.shouldFallback(
            after: lateFailure,
            taskIsCancelled: true,
            isCurrentSession: true
        ))
        #expect(!HostedDictationFallbackPolicy.shouldFallback(
            after: lateFailure,
            taskIsCancelled: false,
            isCurrentSession: false
        ))
    }

    @Test("activation requires an OpenAI key only for required transcription")
    func activationPolicy() {
        #expect(HostedDictationActivationPolicy.blockingMessage(
            provider: .local,
            openAIAPIKey: ""
        ) == nil)
        for key in ["", "  ", "key"] {
            let required = HostedDictationActivationPolicy.blockingMessage(
                provider: .openAI,
                openAIAPIKey: key
            )
            #expect((required == nil) == !key.trimmingCharacters(in: .whitespaces).isEmpty)
            #expect(HostedDictationActivationPolicy.blockingMessage(
                provider: .openAI,
                openAIAPIKey: key,
                requiresTranscript: false
            ) == nil)
        }
        #expect(HostedDictationActivationPolicy.blockingMessage(
            provider: .openAI,
            openAIAPIKey: ""
        )?.contains("OpenAI API key not configured") == true)
    }
}
