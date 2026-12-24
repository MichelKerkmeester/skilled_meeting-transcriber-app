// ───────────────────────────────────────────────────────────────
// MODULE: Model Maker Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The company behind each model, and the two hosted Mistral rows of the Models page.
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

// MARK: - 1. MAKERS
@Suite("Model maker")
@MainActor
struct ModelMakerTests {
    @Test("Every model of every catalog names a company")
    func everyModelHasAMaker() {
        let options = BackendOption.catalog(appleSpeechAvailable: true).all + BackendOption.comingSoon
            + Gemma4LiteRTModel.allCases.map(BackendOption.gemma4LiteRT)
        for option in options { #expect(option.maker != nil, "\(option.model)") }
        let cleanup = PostProcessorOption.all + [.legacyV2, .finetunedV3]
        for option in cleanup { #expect(option.maker != nil, "\(option.id)") }
        for model in CotypistModel.allCases { #expect(model.maker != nil, "\(model.rawValue)") }
        for backend in MeetingLiveCaptionBackend.allCases where backend != .selectedModelBuffered {
            #expect(backend.maker != nil, "\(backend.rawValue)")
        }
        #expect(MeetingFinalModel.mistral.maker == ModelMaker.mistral)
        for model in ModelsHostedModel.allCases { #expect(ModelMaker.of(modelID: model.modelID) == ModelMaker.mistral) }
    }

    @Test("Every listed summary, cleanup and planner model names a company")
    func everyPresetHasAMaker() {
        let hosted = SummaryModelPreset.openAIModels + SummaryModelPreset.chatGPTModels
            + SummaryModelPreset.anthropicModels + SummaryModelPreset.chatGPTTranscriptCleanupModels
            + SummaryModelPreset.computerUsePlannerModels
        for preset in hosted { #expect(ModelMaker.of(modelID: preset.id) != nil, "\(preset.id)") }
        for preset in SummaryModelPreset.claudeCodeModels {
            #expect(ModelMaker.of(summaryModel: preset.id, provider: .claudeCode) == ModelMaker.anthropic)
        }
        for model in Gemma4LiteRTModel.generalPurpose {
            #expect(ModelMaker.of(summaryModel: model.nativeChatModelID, provider: .gemmaMLX) == ModelMaker.google)
        }
        for model in OpenAITranscriptionClient.modelPresets { #expect(ModelMaker.of(modelID: model) == ModelMaker.openAI) }
        for planner in ComputerUseLocalPlanner.models {
            #expect(ModelMaker.of(modelID: planner.id) == ModelMaker.google, "\(planner.id)")
        }
    }

    @Test("The company is the original maker, not the runtime and not who converted the model")
    func originalMakers() {
        #expect(BackendOption.parakeetUnified.maker == "NVIDIA")
        #expect(BackendOption.parakeetRedux.maker == "Moondream")
        #expect(BackendOption.phonon25.maker == "Fermion Research")
        #expect(BackendOption.nemotron35Multilingual.maker == "NVIDIA")
        #expect(BackendOption.whisperSmall.maker == "OpenAI")
        #expect(BackendOption.medASR.maker == "Google")
        #expect(BackendOption.cohereTranscribe.maker == "Cohere")
        #expect(BackendOption.bodhanCore.maker == "Bodhan AI")
        #expect(BackendOption.senseVoiceSmall.maker == "Alibaba")
        #expect(BackendOption.qwen3Asr.maker == "Alibaba")
        #expect(BackendOption.graniteSpeech41.maker == "IBM")
        #expect(BackendOption.voxtralMini.maker == "Mistral AI")
        #expect(BackendOption.appleSpeechAnalyzer.maker == "Apple")
        #expect(PostProcessorOption.s1Mini.maker == "Superwhisper")
        #expect(PostProcessorOption.finetunedV4.maker == "Alibaba")
    }

    @Test("A typed model id nothing is known about names no company")
    func unknownIDs() {
        #expect(ModelMaker.of(modelID: "my-team/house-model:latest") == nil)
        #expect(ModelMaker.of(modelID: "") == nil)
        #expect(ModelMaker.of(modelID: "qwen3.5:latest") == "Alibaba")
        #expect(ModelMaker.of(settingID: "summary_claude_code_model", choiceID: "") == nil)
        #expect(ModelMaker.of(settingID: "indicator_style", choiceID: "whisper") == nil)
    }

    @Test("A Settings menu of models names the company of each choice")
    func settingsChoices() {
        for option in BackendOption.catalog(appleSpeechAvailable: true).all {
            for setting in ["dictation_model", "dictation_fallback_model", "meeting_model"] {
                #expect(ModelMaker.of(settingID: setting, choiceID: MeetingFinalModel.id(for: option)) == option.maker)
            }
        }
        #expect(ModelMaker.of(settingID: "meeting_model", choiceID: MeetingFinalModel.mistralID) == "Mistral AI")
        #expect(ModelMaker.of(settingID: "live_transcript", choiceID: "mistral_realtime") == "Mistral AI")
        #expect(ModelMaker.of(settingID: "live_transcript", choiceID: "off") == nil)
        #expect(ModelMaker.of(settingID: "cleanup_on_device_model", choiceID: Gemma4LiteRTModel.transcriberCleanupV2.repoID) == "Google")
        #expect(ModelMaker.of(settingID: "cotypist_model", choiceID: CotypistModel.gemma4E2B.rawValue) == "Google")
    }

    @Test("The company leads the second line, so a cut line never cuts its name")
    func secondLine() {
        #expect(ModelMaker.line("NVIDIA", "Not downloaded") == "NVIDIA · Not downloaded")
        #expect(ModelMaker.line("NVIDIA", nil) == "NVIDIA")
        #expect(ModelMaker.line(nil, "Off") == "Off")
        #expect(ModelMaker.line(nil, nil) == nil)
    }

    @Test("Meeting model and chat menus draw the company on every model row")
    func menus() throws {
        let menu = MeetingModelMenu(
            scope: .standard, final: .local(.parakeetMultilingual), live: .off,
            defaultFinal: .local(.parakeetMultilingual), defaultLive: .off,
            finalOptions: MeetingModelCatalog.finalOptions(
                compatible: [.parakeetMultilingual, .whisperSmall], isDownloaded: { _ in true },
                mistral: .ready, languages: []),
            liveOptions: MeetingModelCatalog.liveOptions(
                availableIDs: [MeetingLiveCaptionBackend.parakeetRealtimeEOU.rawValue], finalModelHasPreview: true,
                mistral: .ready, languages: []))
        let final = menu.finalSections(prefix: "t") { _ in }.flatMap(\.actions)
        #expect(final.map { $0.subtitle?.components(separatedBy: " · ").first } == ["NVIDIA", "OpenAI", "Mistral AI"])
        let live = try #require(menu.liveSections.first).actions
        #expect(live.first { $0.title == MeetingLiveModel.backend(.mistralRealtime).label }?.subtitle?.hasPrefix("Mistral AI") == true)
        let choice = ChatModelChoice(provider: .anthropic, modelID: "claude-sonnet-5-5", name: "Claude Sonnet 5.5", badges: [])
        #expect(choice.maker == "Anthropic")
    }
}

// MARK: - 2. HOSTED ROWS
@Suite("Models hosted rows")
@MainActor
struct ModelsHostedRowTests {
    private func row(_ model: ModelsHostedModel, _ status: ModelsListStatus) -> ModelsListEntry {
        ModelsListEntry(category: model.category, kind: .hosted(model), title: model.title, size: "", logo: nil,
                        summary: model.summary, status: status)
    }

    @Test("The file model stands with Transcription and the realtime one with Live meetings")
    func categories() {
        #expect(ModelsHostedModel.file.category == .dictation)
        #expect(ModelsHostedModel.realtime.category == .streaming)
        let entries = [row(.file, .connected), row(.realtime, .connected)]
        let sections = ModelsListLogic.sections(entries, query: "mistral", scope: nil)
        #expect(sections.map(\.title) == ["Transcription", "Live meetings"])
        #expect(ModelsListLogic.sections(entries, query: "", scope: .streaming).flatMap(\.entries).map(\.title)
                == [ModelsHostedModel.realtime.title])
        #expect(ModelsListLogic.sections(entries, query: "sends audio", scope: nil).count == 2)
        #expect(ModelsListLogic.revealEntryID(modelID: ModelsHostedModel.file.modelID, category: .dictation,
                                              entries: entries) == entries[0].id)
        #expect(SettingsSearchIndex.modelID(named: ModelsHostedModel.realtime.title, in: .streaming, active: .parakeetUnified)
                == ModelsHostedModel.realtime.modelID)
    }

    @Test("A hosted row counts as a model and never as a download")
    func counts() {
        let entries = [row(.file, .inUse), row(.realtime, .connected)]
        #expect(ModelsListLogic.countLabel(entries) == "2 models · 0 downloaded")
        for status: ModelsListStatus in [.notConnected, .connected, .inUse, .privacy] {
            #expect(!status.isDownloaded)
        }
        #expect(ModelsRowChipResolver.chips(for: entries[0]).isEmpty)
    }

    @Test("Not connected, Connected, Active and Off in Privacy mode")
    func states() {
        func status(key: Bool = true, failed: Bool = false, privacy: Bool = false, used: Bool = false) -> ModelsListStatus {
            ModelsHostedLogic.status(hasKey: key, connectionFailed: failed, isPrivateMode: privacy, isInUse: used)
        }
        #expect(status(key: false).chipLabel == "Not connected")
        #expect(status().chipLabel == "Connected")
        #expect(status(used: true).chipLabel == "Active", "one word for the model in use, hosted or not")
        #expect(status(used: true).paneLabel == "Active")
        #expect(!ModelsListRowLayout.statusWords.contains("In use"))
        #expect(status(used: true).showsDot)
        #expect(status(privacy: true, used: true).chipLabel == "Off in Privacy mode")
        #expect(status(failed: true, used: true) == .notConnected, "a refused key is no connection")
    }

    @Test("One main button: Connect without a key, Use with one, none that works in Privacy mode")
    func buttons() {
        func buttons(_ model: ModelsHostedModel, key: Bool = true, failed: Bool = false, privacy: Bool = false,
                     used: [ModelsHostedUse] = []) -> [ModelsHostedButton] {
            ModelsHostedLogic.buttons(for: model, hasKey: key, connectionFailed: failed, isPrivateMode: privacy, used: used)
        }
        #expect(buttons(.file, key: false).map(\.id) == ["connect"])
        #expect(buttons(.file, failed: true).map(\.title) == ["Connect"])
        #expect(buttons(.file).map(\.title) == ["Use"])
        #expect(buttons(.file).first?.use == .finalTranscript)
        #expect(buttons(.realtime).map(\.title) == ["Use", "Use for dictation"])
        #expect(buttons(.realtime).map(\.use) == [.liveText, .dictation])
        let rest = buttons(.realtime, used: [.liveText])
        #expect(rest.map(\.id) == ["set-active"] && rest.map(\.title) == ["Use for dictation"])
        #expect(buttons(.file, used: [.finalTranscript]).isEmpty)
        let off = buttons(.file, privacy: true)
        #expect(off.map(\.isEnabled) == [false] && off.first?.reason == MistralAccess.privateModeReason)
        // The consent path knows each use by the setting it belongs to.
        #expect(ModelsHostedUse.allCases.map(\.settingID) == ["meeting_model", "live_transcript", "dictation_provider"])
    }

    @Test("The saved settings say what a hosted model is used for")
    func uses() {
        var config = AppConfig()
        #expect(ModelsHostedLogic.uses(of: .file, config: config).isEmpty)
        #expect(ModelsHostedLogic.uses(of: .realtime, config: config).isEmpty)
        config.meetingFinalHostedModel = MeetingFinalModel.mistralID
        config.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.mistralRealtime.rawValue
        config.enableLiveStreamingPartials = true
        config.dictationProvider = DictationProvider.mistral.rawValue
        #expect(ModelsHostedLogic.uses(of: .file, config: config) == [.finalTranscript])
        #expect(ModelsHostedLogic.uses(of: .realtime, config: config) == [.liveText, .dictation])
    }

    @Test("The row and the details say where the audio goes, with the company")
    func words() {
        let entry = row(.file, .connected)
        #expect(entry.maker == "Mistral AI" && entry.logo == nil)
        #expect(ModelsListLogic.paneSubtitle(entry) == "Mistral AI · Transcription · Sends audio to Mistral")
        #expect(ModelsListAccessibility.rowLabel(entry: entry)
                == "Connected, \(ModelsHostedModel.file.title), Mistral AI, Sends audio to Mistral")
    }

    @Test("The company and where the audio goes share a line where it fits and take two where not")
    func factLines() {
        func height(_ facts: [String], width: CGFloat) -> CGFloat {
            NSHostingView(rootView: ModelsRowFactLines(facts: facts)
                .frame(width: width, alignment: .leading)).fittingSize.height
        }
        let facts = ["Mistral AI", "Sends audio to Mistral"]
        let one = height(["Mistral AI"], width: 600)
        #expect(abs(height(facts, width: 600) - one) <= 0.5)
        #expect(height(facts, width: 100) > one * 1.5)
    }

    @Test("A narrow pane breaks its subtitle before where the audio goes, with no dot at the break")
    func paneSubtitleBreak() throws {
        let facts = ModelsListLogic.paneSubtitleFacts(row(.file, .connected))
        let split = try #require(ModelsListLogic.splitBeforeDisclosure(facts, disclosure: MistralSettingsCopy.sendsAudio))
        #expect(split.head == ["Mistral AI", "Transcription"])
        #expect(split.tail == [MistralSettingsCopy.sendsAudio])
        #expect(!ModelsDownloadLogic.factLine(split.head).hasSuffix("·"))
        #expect(ModelsListLogic.splitBeforeDisclosure(facts, disclosure: nil) == nil)
    }

    @Test("The company has its own column on a wide list and stands under the name on a narrow one")
    func companyColumn() {
        #expect(ModelsListRowLayout.showsMakerColumn(listWidth: 560, factor: 1))
        #expect(!ModelsListRowLayout.showsMakerColumn(listWidth: 560, factor: 1.5))
        let entries = [row(.file, .connected), row(.realtime, .connected)]
        #expect(ModelsListRowLayout.makerColumnWidth(entries) == TranscriberListColumn.tabularWidth("Mistral AI"))
        #expect(ModelsListRowLayout.statusWords.contains(ModelsListStatus.notConnected.chipLabel))
        #expect(ModelsListStatus.privacy.wrapsInColumn)
    }
}
