// ───────────────────────────────────────────────────────────────
// MODULE: Mistral App Configuration
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

/// Turns the app's settings into what a Mistral request carries, once for dictation, live text
/// and finished transcripts.
extension AppConfig {
    /// The languages the person named for Mistral, else the one named for the local meeting
    /// model, else none, which leaves detection to the service.
    var mistralLanguageCodes: [String] {
        if !mistralLanguages.isEmpty { return mistralLanguages }
        switch meetingTranscriptionBackend {
        case BackendOption.whisperSmall.backend where resolvedWhisperLanguage != .auto:
            return [resolvedWhisperLanguage.rawValue]
        case BackendOption.parakeetMultilingual.backend where resolvedParakeetLanguage != .auto:
            return [resolvedParakeetLanguage.rawValue]
        default:
            return []
        }
    }

    var mistralLanguageHint: MistralLanguageHint { MistralLanguageHint.resolve(mistralLanguageCodes) }

    private var mistralBiasTerms: [String] { MeetingVocabulary.hintTerms(from: customWords) }

    func mistralTranscriptionOptions(diarize: Bool) -> MistralTranscriptionOptions {
        MistralTranscriptionOptions(language: mistralLanguageHint, biasTerms: mistralBiasTerms, diarize: diarize)
    }

    /// Everything that was set to Mistral, except the key and the yes, goes to a model here.
    mutating func moveMistralChoicesToThisMac(live: MeetingLiveModel) {
        meetingFinalHostedModel = ""
        meetingModelChoices.dropHosted()
        if resolvedDictationProvider == .mistral { dictationProvider = DictationProvider.local.rawValue }
        guard resolvedMeetingLiveCaptionBackend == .mistralRealtime else { return }
        meetingLiveCaptionBackend = MeetingLiveCaptionBackend.defaultBackend.rawValue
        if case .backend(let backend) = live { meetingLiveCaptionBackend = backend.rawValue }
        enableLiveStreamingPartials = enableLiveStreamingPartials && live != .off
    }

    /// Nil without a key, so a caller cannot open a connection that is bound to be refused.
    var mistralRealtimeConfiguration: MistralRealtimeConfiguration? {
        let key = mistralAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return nil }
        return MistralRealtimeConfiguration(apiKey: key, language: mistralLanguageHint, biasTerms: mistralBiasTerms)
    }
}
