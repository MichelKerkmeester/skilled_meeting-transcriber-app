// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Menu
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one list every model choice for a meeting opens: the running meeting, an upcoming event,
// the next meeting, the default and Re-transcribe all build their rows here.
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. COPY
enum MeetingModelCopy {
    /// How a page of models asks, as every other model search does.
    static let modelSearch = TranscriberPageSearch(placeholder: "Search models…", label: "Search models",
                                                   emptyMessage: "No matching models")
    static let liveTitle = "Live text"
    static let finalTitle = "Final transcript"
    static let liveEffect = "Changes right away, without a gap in the recording."
    static let liveShows = "Shows while the meeting runs."
    static let finalEffect = "Applies to the whole recording at the end."
    static let hostedFinalEffect = "The whole recording goes to Mistral at the end."
    static let hostedLiveEffect = "Audio goes to Mistral while the meeting runs."
    static let liveNote = "No speaker labels"
    static let offTitle = "Off"
    static let offEffect = "Text appears after each part of the conversation."
    static let sendsAudio = "Sends audio"
    static let makeDefaultTitle = "Make this the default"
    static let useDefaultTitle = "Use the default"
    static let hostedStopped = "Mistral is off for this meeting. A model on this Mac continues."
    static let hostedPassStopped = "Sending to Mistral stopped. The transcript stays as it was."

    static let consentPageTitle = "Send audio to Mistral?"
    static let consentYesTitle = "Send audio to Mistral"
    static let consentYesDetail = "The audio leaves this Mac. You are asked once."
    static let consentNoTitle = "Keep audio on this Mac"
    static let consentNoDetail = "Nothing is sent and the model stays as it is."

    /// The first words of the question before a second pass, which name the model it will use.
    static func rerunIntro(_ model: MeetingFinalModel) -> String {
        model.isHosted ? "Sends the whole recording to Mistral for \(model.label)." : "Uses \(model.label) on this Mac."
    }

    static func incompleteRecording(_ model: MeetingFinalModel) -> String {
        "The recording is incomplete, so \(model.label) did not run. The transcript from the meeting stays."
    }

    /// What a second pass would lose when the recording is shorter than the meeting: the disk was
    /// full, or it holds only the last session. Less than half a minute is the rounding of a file.
    /// Older meetings count their pauses in the stored length and are complete, and nothing stored
    /// tells the two apart, so the line leaves that open.
    static func shortRecording(_ recorded: TimeInterval, meeting: TimeInterval) -> String? {
        guard recorded > 0, meeting - recorded >= 30 else { return nil }
        let lengths = [recorded, meeting].map {
            TranscriberDateFormatting.elapsedClock(from: Date(timeIntervalSinceReferenceDate: 0),
                                                   to: Date(timeIntervalSinceReferenceDate: $0))
        }
        return "The recording is \(lengths[0]) long and the meeting \(lengths[1]). Unless the difference is paused time, text from the part without a recording will be lost."
    }

    static func liveFallback(from failed: MeetingLiveModel, to fallback: MeetingLiveModel) -> String {
        fallback == .off
            ? "\(failed.label) stopped. The recording continues and text appears after each part."
            : "Using \(fallback.label) instead of \(failed.label)"
    }
}

// MARK: - 3. LANGUAGE SUPPORT
/// Which languages a model is known to write. Nil means the catalog makes no claim, and then
/// the list makes none either.
enum MeetingModelLanguages {
    private static let english: Set<String> = ["en"]
    private static let parakeet = Set(ParakeetLanguage.allCases.filter { $0 != .auto }.map(\.rawValue))

    static func supported(by model: MeetingFinalModel) -> Set<String>? {
        switch model {
        case .mistral: return MistralTranscription.fileLanguages
        case .local(let option):
            if [BackendOption.parakeetUnified, .parakeetEnglish, .medASR, .whisperTinyEnglish, .whisperSmallEnglish,
                .whisperMediumEnglish].contains(option) { return english }
            if [BackendOption.parakeetMultilingual, .parakeetRedux, .phonon25].contains(option) { return parakeet }
            return nil
        }
    }

    static func supported(by model: MeetingLiveModel) -> Set<String>? {
        model == .backend(.parakeetRealtimeEOU) ? english : nil
    }

    /// "English only", or the named languages the model does not write.
    static func limit(supported: Set<String>?, wanted: [String]) -> String? {
        guard let supported else { return nil }
        if supported == english { return "English only" }
        let missing = wanted.filter { !supported.contains($0) }
        guard !missing.isEmpty else { return nil }
        return "Does not write " + missing.map(name).joined(separator: " or ")
    }

    static func name(_ code: String) -> String {
        Locale(identifier: "en").localizedString(forLanguageCode: code) ?? code
    }
}

// MARK: - 4. OPTION
/// One model in a list, with why it cannot run yet and what it cannot do.
struct MeetingModelOption<Model: Equatable>: Equatable {
    let model: Model
    let id: String
    let title: String
    let isHosted: Bool
    let availability: MeetingModelAvailability
    var size: String? = nil
    var limit: String? = nil
    /// The share of a running download, from 0 to 1.
    var downloadShare: Double? = nil

    var subtitle: String? {
        if let downloadShare { return "Downloading \(Int(downloadShare * 100))%" }
        let state: String? = switch availability {
        case .notDownloaded:
            [availability.reason, size.map(ModelsDownloadLogic.sizeText)].compactMap { $0 }.joined(separator: ", ")
        // A model row already leads with the company, so the line does not name it again.
        case .notConnected: "Not connected"
        default: availability.reason
        }
        let parts = [state, limit].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ". ")
    }

    /// The one step that makes the model usable, named on its row.
    var fixTitle: String? {
        guard downloadShare == nil else { return nil }
        switch availability {
        case .notDownloaded: return "Download"
        case .notConnected: return "Connect"
        case .ready, .blocked: return nil
        }
    }
}

// MARK: - 5. MENU
/// Everything a model choice shows and does, as plain values, so each surface hands over its
/// own picks and gets the same list.
@MainActor
struct MeetingModelMenu {
    enum Scope: Equatable {
        case activeMeeting
        case upcomingEvent
        case nextMeeting
        case standard

        var title: String {
            switch self {
            case .activeMeeting: return "This meeting"
            case .upcomingEvent: return "This event"
            case .nextMeeting: return "Only the next meeting you start"
            case .standard: return "Default for new meetings"
            }
        }

        /// Keeps the rows of two scopes in one list apart.
        var idPrefix: String {
            switch self {
            case .activeMeeting: return "active"
            case .upcomingEvent: return "event"
            case .nextMeeting: return "next"
            case .standard: return "standard"
            }
        }
    }

    let scope: Scope
    let final: MeetingFinalModel
    let live: MeetingLiveModel
    /// Whether this meeting or event has a pick of its own.
    var hasOwnChoice = false
    var defaultFinal: MeetingFinalModel
    var defaultLive: MeetingLiveModel
    let finalOptions: [MeetingModelOption<MeetingFinalModel>]
    let liveOptions: [MeetingModelOption<MeetingLiveModel>]
    var needsConsent = false
    var onFinal: (MeetingFinalModel) -> Void = { _ in }
    var onLive: (MeetingLiveModel) -> Void = { _ in }
    var onMakeDefault: () -> Void = {}
    var onUseDefault: () -> Void = {}
    var onConsent: () -> Void = {}
    var onConnect: () -> Void = {}
    var onDownload: (BackendOption) -> Void = { _ in }
    var onDownloadLive: () -> Void = {}

    private var prefix: String { scope.idPrefix }

    var sections: [TranscriberActionSection] {
        var sections = [TranscriberActionSection(id: "\(prefix)-models", title: scope.title, actions: [
            // The finished text is what stays, so the list opens on it.
            TranscriberAction(id: "\(prefix)-final", title: MeetingModelCopy.finalTitle, symbol: "doc.text",
                              children: finalSections(prefix: "\(prefix)-final", onPick: onFinal),
                              filtersPage: false,
                              subtitle: ModelMaker.line(final.maker, final.isHosted
                                  ? MeetingModelCopy.hostedFinalEffect : MeetingModelCopy.finalEffect),
                              valueText: final.label),
            TranscriberAction(id: "\(prefix)-live", title: MeetingModelCopy.liveTitle, symbol: "captions.bubble",
                              children: liveSections, filtersPage: false,
                              subtitle: ModelMaker.line(live.maker, liveEffect),
                              valueText: live.label),
        ])]
        guard scope != .standard else { return sections }
        var actions: [TranscriberAction] = []
        if final != defaultFinal || live != defaultLive {
            actions.append(TranscriberAction(id: "\(prefix)-make-default", title: MeetingModelCopy.makeDefaultTitle,
                                             symbol: "checkmark.circle",
                                             subtitle: "New meetings start with these two models.", perform: onMakeDefault))
        }
        if hasOwnChoice, scope != .activeMeeting {
            // Off is a plain word inside the sentence. A model name keeps its capitals.
            let live = defaultLive.label == MeetingModelCopy.offTitle ? defaultLive.label.lowercased() : defaultLive.label
            actions.append(TranscriberAction(id: "\(prefix)-use-default", title: MeetingModelCopy.useDefaultTitle,
                                             symbol: "arrow.uturn.backward",
                                             subtitle: "\(defaultFinal.label), live text \(live)",
                                             perform: onUseDefault))
        }
        if !actions.isEmpty { sections.append(TranscriberActionSection(id: "\(prefix)-default", actions: actions)) }
        return sections
    }

    private var liveEffect: String {
        if live.isHosted { return MeetingModelCopy.hostedLiveEffect }
        if scope == .activeMeeting { return MeetingModelCopy.liveEffect }
        return live == .off ? MeetingModelCopy.offEffect : MeetingModelCopy.liveShows
    }

    var liveSections: [TranscriberActionSection] {
        [TranscriberActionSection(id: "\(prefix)-live-models", title: MeetingModelCopy.liveTitle, actions: liveOptions.map { option in
            row(option, prefix: "\(prefix)-live", maker: option.model.maker,
                isChosen: option.model == live, onPick: { onLive(option.model) }) {
                guard case .backend(let backend) = option.model else { return }
                switch backend {
                case .nemotron35: self.onDownload(.nemotron35Multilingual)
                default: onDownloadLive()
                }
            }
        }, note: MeetingModelCopy.liveNote, kind: .radio, pageSearch: MeetingModelCopy.modelSearch)]
    }

    /// The final models, ready ones first. Re-transcribe shows the same list on its own.
    /// `isRerun` lets the marked model be chosen again, which is what a second pass is. Its panel
    /// is narrower, so a hosted row says where audio goes under its name instead of beside it.
    func finalSections(prefix: String, isRerun: Bool = false, onPick: @escaping (MeetingFinalModel) -> Void) -> [TranscriberActionSection] {
        let ready = finalOptions.filter { $0.availability.isReady || $0.isHosted }
        let others = finalOptions.filter { !$0.availability.isReady && !$0.isHosted }
        func rows(_ options: [MeetingModelOption<MeetingFinalModel>]) -> [TranscriberAction] {
            options.map { option in
                var action = row(option, prefix: prefix, maker: option.model.maker,
                                 isChosen: option.model == final, onPick: { onPick(option.model) }) {
                    if case .local(let backend) = option.model { self.onDownload(backend) }
                }
                if isRerun, option.isHosted {
                    action.badges = []
                    let detail = [MistralSettingsCopy.sendsAudio, option.subtitle].compactMap { $0 }.joined(separator: ". ")
                    action.subtitle = ModelMaker.line(option.model.maker, detail)
                }
                return action
            }
        }
        var sections = [TranscriberActionSection(id: "\(prefix)-ready", title: MeetingModelCopy.finalTitle,
                                                 actions: rows(ready), kind: .radio,
                                                 pageSearch: MeetingModelCopy.modelSearch)]
        if !others.isEmpty {
            sections.append(TranscriberActionSection(id: "\(prefix)-more", title: "Not downloaded", actions: rows(others)))
        }
        return sections
    }

    private func row<Model>(
        _ option: MeetingModelOption<Model>, prefix: String, maker: String?, isChosen: Bool,
        onPick: @escaping () -> Void, onDownload: @escaping () -> Void
    ) -> TranscriberAction {
        var action = TranscriberAction(id: "\(prefix)-\(option.id)", title: option.title,
                                       symbol: option.isHosted ? "cloud" : (option.id == MeetingLiveModel.offID ? "slash.circle" : "cpu"))
        action.subtitle = ModelMaker.line(maker, option.subtitle)
        action.valueText = option.fixTitle
        // The step the whole row runs wears the outlined button, not a bare word.
        action.valueIsStep = option.fixTitle != nil
        if option.isHosted {
            action.badges = [TranscriberActionBadge(text: MeetingModelCopy.sendsAudio, symbol: "arrow.up.right")]
        }
        switch option.availability {
        case .ready:
            action.mark = isChosen ? .on : .off
            if option.isHosted, needsConsent, !isChosen {
                action.children = Self.consentSections(prefix: prefix) { onConsent(); onPick() }
            } else {
                action.perform = onPick
            }
        case .notDownloaded:
            action.isEnabled = option.downloadShare == nil
            action.perform = onDownload
        case .notConnected:
            action.perform = onConnect
        case .blocked:
            action.isEnabled = false
        }
        return action
    }

    static func consentSections(prefix: String, onYes: @escaping () -> Void) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "\(prefix)-consent", title: MeetingModelCopy.consentPageTitle, actions: [
            TranscriberAction(id: "\(prefix)-consent-yes", title: MeetingModelCopy.consentYesTitle, symbol: "cloud",
                              subtitle: MeetingModelCopy.consentYesDetail, perform: onYes),
            TranscriberAction(id: "\(prefix)-consent-no", title: MeetingModelCopy.consentNoTitle, symbol: "cpu",
                              subtitle: MeetingModelCopy.consentNoDetail),
        ], pageSearch: MeetingModelCopy.modelSearch)]
    }
}

// MARK: - 6. OPTION LISTS
/// Builds the lists from what the app already knows about files and the connection. Nothing
/// here reads the disk, so a menu opens at once.
enum MeetingModelCatalog {
    static func finalOptions(
        compatible: [BackendOption],
        isDownloaded: (BackendOption) -> Bool,
        mistral: MeetingModelAvailability,
        languages: [String],
        downloadShare: (BackendOption) -> Double? = { _ in nil }
    ) -> [MeetingModelOption<MeetingFinalModel>] {
        let hosted = MeetingModelOption<MeetingFinalModel>(
            model: .mistral, id: MeetingFinalModel.mistralID, title: MeetingFinalModel.mistral.label, isHosted: true,
            availability: mistral,
            limit: MeetingModelLanguages.limit(supported: MeetingModelLanguages.supported(by: .mistral), wanted: languages)
        )
        return compatible.filter(\.supportsMeetingTranscription).map { option in
            let model = MeetingFinalModel.local(option)
            return MeetingModelOption(
                model: model, id: model.id, title: option.label, isHosted: false,
                availability: isDownloaded(option) ? .ready : .notDownloaded, size: option.sizeLabel,
                limit: MeetingModelLanguages.limit(supported: MeetingModelLanguages.supported(by: model), wanted: languages),
                downloadShare: downloadShare(option)
            )
        } + [hosted]
    }

    static func liveOptions(
        availableIDs: Set<String>,
        finalModelHasPreview: Bool,
        mistral: MeetingModelAvailability,
        languages: [String]
    ) -> [MeetingModelOption<MeetingLiveModel>] {
        let off = MeetingModelOption<MeetingLiveModel>(
            model: .off, id: MeetingLiveModel.offID, title: MeetingModelCopy.offTitle, isHosted: false,
            availability: .ready, limit: MeetingModelCopy.offEffect
        )
        return [off] + MeetingLiveCaptionBackend.allCases.compactMap { backend in
            let model = MeetingLiveModel.backend(backend)
            var size: String?
            let availability: MeetingModelAvailability
            switch backend {
            case .mistralRealtime: availability = mistral
            case .selectedModelBuffered:
                availability = finalModelHasPreview ? .ready : .blocked("The final model on this Mac has no preview")
            // The system owns this one, so a Mac without it has nothing to download.
            case .appleSpeech:
                guard availableIDs.contains(backend.rawValue) else { return nil }
                availability = .ready
            case .parakeetRealtimeEOU:
                size = MeetingLiveCaptionModelStore.sizeLabel
                availability = availableIDs.contains(backend.rawValue) ? .ready : .notDownloaded
            case .nemotron35:
                size = BackendOption.nemotron35Multilingual.sizeLabel
                availability = availableIDs.contains(backend.rawValue) ? .ready : .notDownloaded
            }
            return MeetingModelOption(
                model: model, id: backend.rawValue, title: model.label, isHosted: backend.isHosted,
                availability: availability, size: size,
                limit: MeetingModelLanguages.limit(supported: MeetingModelLanguages.supported(by: model), wanted: languages)
            )
        }
    }
}
