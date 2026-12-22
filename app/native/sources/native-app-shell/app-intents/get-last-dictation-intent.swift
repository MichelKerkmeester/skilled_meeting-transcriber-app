// ───────────────────────────────────────────────────────────────
// MODULE: Get Last Dictation Intent
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppIntents

@available(macOS 13.0, *)
struct GetLastDictationIntent: AppIntent {
    static var title: LocalizedStringResource = "Get Last Dictation"
    static var description = IntentDescription("Returns the text of your most recent Skilled Transcriber dictation.")

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let store = try TranscriberShortcutsStore.open()
        guard let dictation = try store.recentDictations(limit: 1).first else {
            throw TranscriberShortcutsError.noDictations
        }
        return .result(value: dictation.rawText)
    }
}
