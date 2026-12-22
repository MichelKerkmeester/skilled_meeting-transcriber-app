// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Shortcuts Error
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppIntents

@available(macOS 13.0, *)
enum TranscriberShortcutsError: Swift.Error, CustomLocalizedStringResourceConvertible {
    case noDictations
    case noMeetings
    case notRunning

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .noDictations: return "Skilled Transcriber has no dictations yet."
        case .noMeetings: return "Skilled Transcriber has no meetings yet."
        case .notRunning: return "Skilled Transcriber isn't running. Open Skilled Transcriber and try again."
        }
    }
}
