// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Render Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the model choice and the Mistral connection, for the screenshot reference.
// Every key, name and meeting here is invented.
import Security
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum MeetingModelShots {
    private typealias Shot = ScreenshotReferenceRenderTests.Shot

    // MARK: - 1. FIXTURE STATE
    /// Takes back what these pictures set, so no later picture shows a hosted model.
    static func reset(_ fixture: Fixture) {
        fixture.appState.meetingModels = MeetingModelsState()
        let config = fixture.controller.config
        guard !config.mistralAPIKey.isEmpty || config.mistralAudioConsent || !config.meetingFinalHostedModel.isEmpty
            || !config.meetingModelChoices.entries.isEmpty || !config.mistralLanguages.isEmpty
            || config.resolvedMeetingLiveCaptionBackend.isHosted
            || config.dictationProvider == DictationProvider.mistral.rawValue else { return }
        fixture.controller.updateConfig {
            $0.mistralAPIKey = ""
            $0.mistralAudioConsent = false
            $0.mistralLanguages = []
            $0.moveMistralChoicesToThisMac(live: .off)
            $0.meetingModelChoices = MeetingModelChoices()
        }
        fixture.appState.dictationProvider = .local
    }

    private static func connect(_ fixture: Fixture, consent: Bool = true) {
        fixture.controller.updateConfig {
            $0.mistralAPIKey = "synthetic-key-for-pictures"
            $0.mistralAudioConsent = consent
        }
    }

    private static func record(_ fixture: Fixture, final: MeetingFinalModel, live: MeetingLiveModel, note: String? = nil) {
        fixture.seedModelLibrary()
        fixture.startRecording()
        // A line still being written takes its clock from the page, so these pictures keep every
        // line settled, at rising places inside the bar's 21:09.
        fixture.appState.liveMeetingTranscript = SampleLibrary.liveTranscript + "\n[21:02] Others: And the release note goes out"
        fixture.appState.liveMeetingPartialOthers = ""
        fixture.controller.meetingModels.finalSource = .duringMeeting
        fixture.appState.meetingModels.active = .init(meetingID: fixture.recordingMeetingID, final: final, live: live)
        if let note {
            fixture.appState.meetingModels.note = .init(id: UUID(), meetingID: fixture.recordingMeetingID, text: note)
        }
    }

    private static let parakeet = MeetingFinalModel.local(.parakeetUnified)
    private static let liveParakeet = MeetingLiveModel.backend(.parakeetRealtimeEOU)
    private static let liveMistral = MeetingLiveModel.backend(.mistralRealtime)

    // MARK: - 2. SCREENS
    static func screens() -> [ScreenshotReferenceRenderTests.Shot] {
        let window = NSSize(width: 1225, height: 800)
        func page(_ name: String, _ state: String, size: NSSize? = nil, _ prepare: @escaping (Fixture) -> Void) -> Shot {
            .init(name: name, state: state, size: size ?? window, prepare: prepare, view: { $0.dashboard })
        }
        func settings(_ name: String, _ state: String, pane: SettingsPane = .dictation, height: CGFloat = 640, _ prepare: @escaping (Fixture) -> Void) -> Shot {
            .init(name: name, state: state, size: NSSize(width: 940, height: height), prepare: { fixture in
                prepare(fixture)
                fixture.appState.selectedSettingsPane = pane
                fixture.show(.settings)
            }, view: { $0.settingsWindow })
        }
        func opening(_ id: String) -> (Fixture, NSWindow) -> Void {
            { fixture, window in fixture.openItemContextMenu(in: window, where: { $0 == id }) }
        }
        // The Connection row stands under this heading, below the fold at 150 percent.
        func revealMistral(_ fixture: Fixture) {
            fixture.appState.settingsSearchAnchor = SettingsSearchIndex.anchor(MistralSettingsCopy.heading)
        }
        return [
            page("07r-meeting-recording-models", "A live meeting with its models in the date line under the title, both on this Mac") {
                record($0, final: parakeet, live: liveParakeet)
            },
            page("07s-meeting-recording-models-menu", "The model control of a live meeting open: Final transcript and Live text with their current models and what a change does") {
                connect($0)
                record($0, final: .mistral, live: liveParakeet)
            }.opening(opening("meeting.models.live")),
            page("07t-meeting-recording-models-fallback", "A live meeting whose Mistral connection dropped: one quiet line says the recording continues with the local model") {
                connect($0)
                record($0, final: .mistral, live: liveParakeet, note: MeetingModelCopy.liveFallback(from: liveMistral, to: liveParakeet))
            },
            page("07u-meeting-recording-models-narrow", "The model line of a live meeting in a narrow window", size: NSSize(width: 720, height: 640)) {
                connect($0)
                record($0, final: .mistral, live: liveMistral)
            },
            page("07v-meeting-recording-models-missing", "A live meeting in a narrow window that started while both picked models were gone: the whole note stands under the control", size: NSSize(width: 720, height: 640)) {
                let note = MeetingModelResolver.resolve(
                    during: nil, stored: .init(finalID: MeetingFinalModel.mistralID, liveID: liveMistral.id),
                    defaults: .init(final: parakeet, localFinal: .parakeetUnified, live: liveParakeet),
                    finalAvailability: { $0.isHosted ? .notConnected : .ready }, liveAvailability: { $0.isHosted ? .notConnected : .ready }
                ).note
                record($0, final: parakeet, live: liveParakeet, note: note)
            },
            page("01r-meetings-models-default", "The meetings overview with the default model named, and its menu open on the next meeting and the default for new ones") {
                $0.seedModelLibrary()
                connect($0)
                $0.showToday()
                $0.seedTodayEvents()
            }.opening(opening("meetings.models.start")),
            page("01s-meetings-models-next-event", "The next calendar event on the folded Today line with its own model choice, and the menu that changes it for that event alone") { fixture in
                fixture.seedModelLibrary()
                connect(fixture)
                fixture.showToday()
                fixture.seedTodayEvents()
                // The event's model menu lives on the Up next line, which only the folded band draws.
                fixture.controller.updateConfig { $0.meetingsTodayFolded = true }
                if let event = fixture.appState.visibleUpcomingCalendarEvents.first {
                    fixture.controller.storeMeetingModelChoice(.init(finalID: MeetingFinalModel.mistralID), for: .event(event))
                }
            }.opening(opening("folder-today-models")),
            page("04r-meeting-model-made-by", "A finished meeting whose header names the model that made its transcript, with a failed pass that offers Retry") { fixture in
                let id = fixture.transcriptMeetingID
                fixture.controller.recordTranscriptModel(meetingID: id, model: MeetingFinalModel.id(for: .parakeetUnified))
                fixture.controller.syncAppState()
                fixture.open(meeting: id)
                var progress = MeetingRetranscriptionProgress()
                progress.phase = .failed
                progress.message = MistralTranscriptionError.billing(detail: nil).localizedDescription
                fixture.appState.meetingRetranscriptions[id] = progress
                fixture.appState.meetingModels.retryModelIDs[id] = MeetingFinalModel.mistralID
            },
            page("04s-meeting-retranscribe-models", "Re-transcribe inside a finished meeting: the model list with the one that made the transcript marked, Mistral marked as sending audio, and the ones to download") { fixture in
                fixture.seedModelLibrary()
                connect(fixture)
                let id = fixture.transcriptMeetingID
                fixture.controller.recordTranscriptModel(meetingID: id, model: parakeet.id)
                fixture.controller.syncAppState()
                fixture.open(meeting: id)
                fixture.openPanel = .actions
                fixture.openPanelPage = .retranscribe
            },
            settings("28r-settings-meetings-mistral", "Settings, Meetings: Mistral for the live and the final transcript, each row saying what goes to Mistral and when", pane: .meetings, height: 900) {
                $0.seedModelLibrary()
                connect($0)
                $0.controller.setDefaultLiveModel(liveMistral)
                $0.controller.setDefaultFinalModel(.mistral)
            },
            settings("28s-settings-meetings-mistral-consent", "Settings, Meetings: the first choice of a Mistral final model asks to send audio, under its row", pane: .meetings, height: 900) {
                $0.seedModelLibrary()
                connect($0, consent: false)
                $0.appState.meetingModels.consentSettingID = "meeting_model"
            },
            settings("28t-settings-meetings-model-menu", "Settings, Meetings: the live transcript list without a connection, where Mistral says it sends audio and offers Connect and a missing model offers Download", pane: .meetings, height: 900) {
                $0.seedModelLibrary()
            }.opening(opening("setting-live_transcript")),
            settings("27r-settings-mistral-not-connected", "Settings, Dictations: Mistral chosen as the provider with no key, so the provider row names Mistral and the section asks for the key with a not-connected status") {
                // The provider alone, with no key, so the not-connected Mistral state differs from the default provider picture.
                $0.controller.updateConfig { $0.dictationProvider = DictationProvider.mistral.rawValue }
            },
            settings("27s-settings-mistral-connected", "Settings, Dictations: Mistral as the provider, connected, with two languages") {
                connect($0)
                $0.controller.updateConfig { $0.mistralLanguages = ["nl", "en"] }
                $0.controller.selectDictationProvider(.mistral)
                $0.appState.meetingModels.connection = .connected
                revealMistral($0)
            }.opening { fixture, _ in revealMistral(fixture) },
            settings("27t-settings-mistral-consent", "Settings, Dictations: the first choice of Mistral asks to send audio, under the row that caused it") {
                connect($0, consent: false)
                $0.appState.meetingModels.consentSettingID = "dictation_provider"
            },
        ]
    }

    // MARK: - 3. COMPONENTS
    private static func menu(
        _ scope: MeetingModelMenu.Scope, final: MeetingFinalModel = parakeet, live: MeetingLiveModel = liveParakeet,
        mistral: MeetingModelAvailability = .ready, consent: Bool = true, languages: [String] = ["nl"]
    ) -> MeetingModelMenu {
        MeetingModelMenu(
            scope: scope, final: final, live: live, hasOwnChoice: true, defaultFinal: parakeet, defaultLive: liveParakeet,
            finalOptions: MeetingModelCatalog.finalOptions(
                compatible: [.parakeetUnified, .parakeetMultilingual, .whisperSmall, .whisperLargeTurbo],
                isDownloaded: { [.parakeetUnified, .whisperSmall].contains($0) }, mistral: mistral, languages: languages,
                downloadShare: { $0 == .whisperLargeTurbo ? 0.42 : nil }),
            liveOptions: MeetingModelCatalog.liveOptions(availableIDs: [MeetingLiveCaptionBackend.parakeetRealtimeEOU.rawValue],
                                                         finalModelHasPreview: true, mistral: mistral, languages: languages),
            needsConsent: !consent
        )
    }

    private static func panel(_ sections: [TranscriberActionSection], page: String? = nil) -> some View {
        let search = page == nil ? nil : sections.first?.pageSearch
        return TranscriberActionPanel(pageTitle: page, sections: sections, selectedID: nil, query: .constant(""),
                                      placeholder: "Search models…", pagePlaceholder: search?.placeholder ?? "Search…",
                                      width: MeetingModelControlMetrics.panelWidth, onRun: { _ in })
    }

    private static let keyStatesTitle = "The Mistral key and its Connect button: no key, testing, wrong key, no network, no credit and a Keychain that refused, with the typed key kept in the field"
    private static let useStatesTitle = "The three uses of a connected key: all on this Mac, all on Mistral, the consent question under Live text, a dictation that blocks the change and Privacy mode"

    private static var keyStates: some View {
        let refusedSave = MistralSettingsCopy.keyNotSaved(CredentialVaultError.refused(errSecInteractionNotAllowed).localizedDescription)
        return VStack(alignment: .leading, spacing: rem(18)) {
            MistralConnectionSection(apiKey: "", languages: [], state: .idle)
            MistralConnectionSection(apiKey: "synthetic", languages: [], state: .testing)
            ForEach([MistralTranscriptionError.refusedKey, .offline, .billing(detail: nil)], id: \.localizedDescription) { error in
                MistralConnectionSection(apiKey: "synthetic", languages: [], state: .failed(error.localizedDescription))
            }
            MistralConnectionSection(apiKey: "", languages: [], state: .failed(refusedSave), unsavedKey: "synthetic")
        }
        .environment(\.settingsGroupStyle, .formCard)
    }

    private static var useStates: some View {
        var on = AppConfig()
        on.dictationProvider = DictationProvider.mistral.rawValue
        on.meetingFinalHostedModel = MeetingFinalModel.mistralID
        on.enableLiveStreamingPartials = true
        on.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.mistralRealtime.rawValue
        var off = AppConfig()
        off.enableLiveStreamingPartials = false
        func uses(_ config: AppConfig) -> [MistralUseStatus] {
            MistralUseStatus.all(config: config, dictationModel: parakeet.label, meetingModel: parakeet.label)
        }
        func section(_ config: AppConfig, private isPrivate: Bool = false, asking: MistralUse? = nil,
                     refused: MistralUse? = nil) -> some View {
            MistralConnectionSection(apiKey: "synthetic", languages: ["nl"], state: isPrivate ? .idle : .connected,
                                     isPrivateMode: isPrivate, uses: uses(config), consentID: asking?.consentID,
                                     waitingUses: asking.map { [$0] } ?? [], refusedUse: refused)
        }
        return VStack(alignment: .leading, spacing: rem(18)) {
            section(off)
            section(on)
            section(off, asking: .live)
            section(off, refused: .dictation)
            section(off, private: true)
        }
        .environment(\.settingsGroupStyle, .formCard)
    }

    static func components() -> [ScreenshotReferenceRenderTests.Shot] {
        func gallery(_ name: String, _ state: String, width: CGFloat, _ view: @escaping (Fixture) -> AnyView) -> Shot {
            .init(name: name, state: state, fitWidth: width, view: { fixture in
                AnyView(view(fixture).padding(20).frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase))
            })
        }
        func zoomed(_ name: String, _ state: String, _ view: @escaping () -> AnyView) -> Shot {
            .init(name: name, state: state, fitWidth: 960, zoom: .percent150, view: { _ in
                AnyView(view().padding(20).frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase))
            })
        }
        func control(_ final: MeetingFinalModel, _ live: MeetingLiveModel, _ size: MeetingModelControl.Size, _ prefix: String? = nil) -> some View {
            MeetingModelControl(itemID: UUID().uuidString, final: final, live: live, sections: [], size: size, prefix: prefix)
        }
        return [
            gallery("meeting-model-control", "Meeting model control, closed: both models named, a hosted pick with the cloud glyph, the default, a cut name and the glyph alone where a crowded row has no room, and the disabled state", width: 520) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(14)) {
                    control(parakeet, liveParakeet, .full)
                    control(.mistral, liveMistral, .full)
                    control(parakeet, .off, .compact, "Default")
                    control(.mistral, .off, .compact, "Next")
                    control(.mistral, .off, .fitting).frame(width: rem(132), alignment: .leading)
                    control(.mistral, .off, .fitting).frame(width: rem(44), alignment: .leading)
                    control(parakeet, .off, .compact).disabled(true)
                })
            },
            gallery("meeting-model-menu", "Meeting model menu, first page during a meeting: what each choice changes, and Make this the default", width: 472) { _ in
                AnyView(panel(menu(.activeMeeting, final: .mistral).sections))
            },
            gallery("meeting-model-menu-final", "Final transcript models: ready ones first with the current one marked, Mistral marked as sending audio, a running download, and one to download", width: 472) { _ in
                AnyView(panel(menu(.activeMeeting).finalSections(prefix: "final", onPick: { _ in }), page: MeetingModelCopy.finalTitle))
            },
            gallery("meeting-model-menu-live", "Live text models without a Mistral connection: Connect on the hosted row, Download on a missing one and what live text cannot do", width: 472) { _ in
                AnyView(panel(menu(.activeMeeting, mistral: .notConnected).liveSections, page: MeetingModelCopy.liveTitle))
            },
            gallery("meeting-model-consent", "The one question before audio goes to Mistral for the first time, in the menu and under a settings row", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    panel(MeetingModelMenu.consentSections(prefix: "final", onYes: {}), page: MeetingFinalModel.mistral.label)
                    MistralConsentNotice()
                })
            },
            gallery("mistral-connection", "The Mistral connection: no key, a key not tested, testing, connected, refused, out of credit and Privacy mode", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(18)) {
                    MistralConnectionSection(apiKey: "", languages: [], state: .idle)
                    MistralConnectionSection(apiKey: "synthetic", languages: [], state: .idle)
                    MistralConnectionSection(apiKey: "synthetic", languages: ["nl", "en"], state: .testing)
                    MistralConnectionSection(apiKey: "synthetic", languages: ["nl", "en"], state: .connected)
                    MistralConnectionSection(apiKey: "synthetic", languages: ["nl", "zz"],
                                             state: .failed(MistralTranscriptionError.refusedKey.localizedDescription))
                    MistralConnectionSection(apiKey: "synthetic", languages: ["nl"],
                                             state: .failed(MistralTranscriptionError.billing(detail: nil).localizedDescription))
                    MistralConnectionSection(apiKey: "synthetic", languages: ["nl"], state: .idle, isPrivateMode: true)
                }
                .environment(\.settingsGroupStyle, .formCard))
            },
            gallery("mistral-connect-key", keyStatesTitle, width: 640) { _ in AnyView(keyStates) },
            zoomed("mistral-connect-key-150", keyStatesTitle) { AnyView(keyStates) },
            gallery("mistral-connect-uses", useStatesTitle, width: 640) { _ in AnyView(useStates) },
            zoomed("mistral-connect-uses-150", useStatesTitle) { AnyView(useStates) },
            gallery("floating-transcript-models", "The floating live transcript with the model control under the capture mode line, and with the note after a dropped connection", width: 860) { _ in
                AnyView(HStack(alignment: .top, spacing: 20) {
                    Fixture.floatingPanel(mode: .call, models: .init(menu: menu(.activeMeeting, final: .mistral)))
                    Fixture.floatingPanel(mode: .call, models: .init(
                        menu: menu(.activeMeeting), note: MeetingModelCopy.liveFallback(from: liveMistral, to: liveParakeet)))
                })
            }
            .atActualSize(),
        ]
    }
}
