// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Suggestion Prompt Controller Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import Testing
@testable import TranscriberApp

@Suite("DictionarySuggestionPromptController")
struct DictionarySuggestionPromptControllerTests {
    @Test("Auto-dismiss decision is made when timer fires")
    @MainActor
    func autoDismissDecisionIsMadeWhenTimerFires() {
        #expect(DictionarySuggestionPromptController.shouldAutoDismissFromTimer(isPausedWhenTimerFires: false))
        #expect(!DictionarySuggestionPromptController.shouldAutoDismissFromTimer(isPausedWhenTimerFires: true))
    }

    @Test("Auto-dismiss completion re-checks pause state after fade")
    @MainActor
    func autoDismissCompletionRechecksPauseStateAfterFade() {
        #expect(DictionarySuggestionPromptController.shouldCompleteAutoDismissAfterFade(isPausedAtCompletion: false))
        #expect(!DictionarySuggestionPromptController.shouldCompleteAutoDismissAfterFade(isPausedAtCompletion: true))
    }

    @Test("A long word cuts off on its line, so the card keeps its size and no button moves")
    @MainActor
    func longWordsKeepTheCardSize() {
        let short = NSHostingView(rootView: DictionarySuggestionCard(observed: "kube", replacement: "Kube")).fittingSize
        let long = String(repeating: "abcdefgh", count: 5)
        let wide = NSHostingView(rootView: DictionarySuggestionCard(observed: long, replacement: long)).fittingSize
        #expect(short.width == DictionarySuggestionCard.width)
        #expect(wide == short)
    }
}
