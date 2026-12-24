// ───────────────────────────────────────────────────────────────
// MODULE: Chat Settings And Model Selector Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

private enum ChatSettingsTestSources {
    static func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }
}

// MARK: - SETTINGS AND OVERLAY
@Suite("Chat model settings")
struct ChatModelSettingsTests {
    @Test("a session saved before chats had settings decodes with none, and settings round-trip")
    func oldSessionsDecode() throws {
        let session = MeetingChatSession(id: UUID(), title: "Plan", scope: MeetingChatScope(), createdAt: Date(timeIntervalSince1970: 1),
                                         updatedAt: Date(timeIntervalSince1970: 2), contextStartOrdinal: 0)
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(session)) as? [String: Any])
        object.removeValue(forKey: "settings")
        let old = try JSONDecoder().decode(MeetingChatSession.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(old.settings == nil)
        var updated = session
        updated.settings = MeetingChatSettings(backend: "anthropic", model: "claude-opus-5-5", creativity: "low", instructions: "Short.")
        let decoded = try JSONDecoder().decode(MeetingChatSession.self, from: JSONEncoder().encode(updated))
        #expect(decoded.settings == updated.settings)
        #expect(MeetingChatSettings().isEmpty)
        #expect(!MeetingChatSettings(searchesLibrary: false).isEmpty)
    }

    @Test("a chat's settings win over the chat default, which wins over the summary settings")
    func overlayPrecedence() {
        var base = AppConfig()
        base.meetingSummaryBackend = MeetingSummaryBackendOption.chatGPT.backend
        base.chatGPTModel = "gpt-6-luna"
        // No chat default: chats follow the summary model.
        let plain = ChatRequestOverlay.config(base: base, session: nil)
        #expect(plain.meetingSummaryBackend == "chatgpt")
        #expect(MeetingTextGenerationClient.model(plain) == "gpt-6-luna")
        #expect(plain.chatInstructions.isEmpty)
        #expect(plain.chatCreativity == nil)
        #expect(plain.chatSearchesLibrary)
        // A chat default moves chats only.
        base.chatDefault = MeetingChatSettings(backend: "anthropic", model: "claude-opus-5-5", instructions: "Be brief.")
        let fromDefault = ChatRequestOverlay.config(base: base, session: nil)
        #expect(fromDefault.meetingSummaryBackend == "anthropic")
        #expect(fromDefault.anthropicModel == "claude-opus-5-5")
        #expect(fromDefault.chatInstructions == "Be brief.")
        #expect(base.meetingSummaryBackend == "chatgpt")
        // A chat's own model wins, and a field it leaves unset falls through to the default.
        let session = MeetingChatSettings(backend: "anthropic", model: "claude-haiku-4-5-20251001", creativity: "high", searchesLibrary: false)
        let chat = ChatRequestOverlay.config(base: base, session: session)
        #expect(chat.anthropicModel == "claude-haiku-4-5-20251001")
        #expect(chat.chatInstructions == "Be brief.")
        #expect(chat.chatCreativity == .high)
        #expect(!chat.chatSearchesLibrary)
        // A chat that names only a provider uses that provider's default model, not the default's.
        let providerOnly = ChatRequestOverlay.config(base: base, session: MeetingChatSettings(backend: "chatgpt"))
        #expect(providerOnly.meetingSummaryBackend == "chatgpt")
        #expect(MeetingTextGenerationClient.model(providerOnly) == "gpt-6-luna")
    }

    @Test("choosing a model keeps the chat's other settings and drops a thinking level it cannot use")
    func choosingKeepsSettings() {
        let current = MeetingChatSettings(backend: "chatgpt", model: "gpt-6.1-sol", reasoningEffort: "xhigh", creativity: "low", instructions: "Bullets.")
        let choice = ChatModelChoice(provider: .anthropic, modelID: "claude-opus-5-5", name: "Claude Opus 5.5", badges: [])
        let next = ChatRequestOverlay.choosing(choice, in: current)
        #expect(next.backend == "anthropic")
        #expect(next.model == "claude-opus-5-5")
        #expect(next.instructions == "Bullets.")
        #expect(next.creativity == "low")
        #expect(next.reasoningEffort == nil)
    }

    @Test("the chat default is stored and the request-only fields never are")
    func configCoding() throws {
        var config = AppConfig()
        config.chatDefault = MeetingChatSettings(backend: "anthropic", model: "claude-opus-5-5")
        config.chatInstructions = "Never stored."
        config.chatCreativity = .maximum
        config.chatSearchesLibrary = false
        let data = try JSONEncoder().encode(config)
        let json = String(decoding: data, as: UTF8.self)
        #expect(json.contains("\"chat_default\""))
        #expect(!json.contains("Never stored."))
        let decoded = try JSONDecoder().decode(AppConfig.self, from: data)
        #expect(decoded.chatDefault == config.chatDefault)
        #expect(decoded.chatInstructions.isEmpty)
        #expect(decoded.chatCreativity == nil)
        #expect(decoded.chatSearchesLibrary)
        // A config written before the chat default existed keeps chats on the summary model.
        let legacy = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(legacy.chatDefault == nil)
    }

    @Test("model names read as people say them, never as raw ids")
    func displayNames() {
        #expect(ChatModelCatalog.displayName(provider: .claudeCode, model: "sonnet") == "Claude Sonnet")
        #expect(ChatModelCatalog.displayName(provider: .anthropic, model: "claude-sonnet-5-5") == "Claude Sonnet 5.5")
        #expect(ChatModelCatalog.displayName(provider: .anthropic, model: "") == "Claude Sonnet 5.5")
        #expect(ChatModelCatalog.displayName(provider: .claudeCode, model: "") == "Claude Code default")
        #expect(ChatModelCatalog.displayName(provider: .customLLM, model: "my-model") == "my-model")
        #expect(ChatModelCatalog.cleaned("GPT-6.1 Sol (default)") == "GPT-6.1 Sol")
        #expect(ChatModelCatalog.contextLabel(1_050_000) == "1M")
        #expect(ChatModelCatalog.contextLabel(200_000) == "200K")
    }

    @Test("creativity reaches only the providers that accept a temperature")
    func creativitySupport() {
        #expect(ChatCreativityPolicy.unsupportedReason(provider: .claudeCode, model: "sonnet") != nil)
        #expect(ChatCreativityPolicy.unsupportedReason(provider: .chatGPT, model: "gpt-6.1-sol") != nil)
        #expect(ChatCreativityPolicy.unsupportedReason(provider: .gemmaMLX, model: "") != nil)
        #expect(ChatCreativityPolicy.unsupportedReason(provider: .anthropic, model: "claude-opus-5-5") == nil)
        #expect(ChatCreativityPolicy.unsupportedReason(provider: .ollama, model: "qwen3.5") == nil)
        for preset in SummaryModelPreset.openAIModels {
            let reasoning = !ReasoningEffortPolicy.selectableEfforts(for: preset.id).isEmpty
            #expect((ChatCreativityPolicy.unsupportedReason(provider: .openAI, model: preset.id) != nil) == reasoning)
        }
        #expect(ChatCreativity.none.temperature(unitScale: true) == 0)
        #expect(ChatCreativity.maximum.temperature(unitScale: true) == 1)
        #expect(ChatCreativity.maximum.temperature(unitScale: false) < 2)
        var config = AppConfig()
        config.meetingSummaryBackend = MeetingSummaryBackendOption.claudeCode.backend
        config.chatCreativity = .high
        #expect(ChatCreativityPolicy.temperature(config) == nil)
        config.meetingSummaryBackend = MeetingSummaryBackendOption.anthropic.backend
        #expect(ChatCreativityPolicy.temperature(config) == 0.75)
        config.chatCreativity = nil
        #expect(ChatCreativityPolicy.temperature(config) == nil)
    }

    @Test("a chat request carries the chat's instructions and temperature, and a title request neither")
    func requestCarriesChatSettings() throws {
        var config = AppConfig()
        config.meetingSummaryBackend = MeetingSummaryBackendOption.ollama.backend
        config.chatInstructions = "Answer in three bullets."
        config.chatCreativity = .low
        let request = MeetingTextGenerationRequest(system: "Fixed rules.", user: "Q", config: config)
        #expect(request.system.hasPrefix("Fixed rules."))
        #expect(request.system.contains(ChatRequestOverlay.instructionsMarker))
        #expect(request.system.contains("Answer in three bullets."))
        // Rebuilding a request from one that already carries the block adds it once.
        let again = MeetingTextGenerationRequest(system: request.system, user: "Q", config: config)
        #expect(again.system.components(separatedBy: ChatRequestOverlay.instructionsMarker).count == 2)
        let urlRequest = try MeetingTextGenerationClient.makeRequest(request, credential: "")
        let body = try #require(JSONSerialization.jsonObject(with: urlRequest.httpBody ?? Data()) as? [String: Any])
        let options = try #require(body["options"] as? [String: Any])
        #expect(options["temperature"] as? Double == 0.3)
        let title = try MeetingChatClient.conversationTitleRequest(question: "Q", answer: "A", config: config, sessionID: UUID())
        #expect(!title.system.contains(ChatRequestOverlay.instructionsMarker))
        #expect(title.config.chatCreativity == nil)
        // A summary config carries no chat settings, so its request is unchanged.
        let summary = MeetingTextGenerationRequest(system: "Summary rules.", user: "T", config: AppConfig())
        #expect(summary.system == "Summary rules.")
    }

    @MainActor @Test("an edit saved after the user switched chats lands on the chat it was made in")
    func settingsFollowTheirChat() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let db = directory.appendingPathComponent("transcriber.db")
        try DictationStore(databaseURL: db).migrateIfNeeded()
        let chats = MeetingChatStore(databaseURL: db)
        let first = try chats.createSession(scope: .init(selection: .meetings([])), title: "First")
        let second = try chats.createSession(scope: .init(selection: .meetings([])), title: "Second")
        let coordinator = MeetingChatCoordinator(databaseURL: db)
        coordinator.selectChat(id: second.id)

        await coordinator.setSettings(MeetingChatSettings(instructions: "Brief"), for: first.id)
        var stored = try chats.sessions()
        #expect(stored.first { $0.id == first.id }?.settings?.instructions == "Brief")
        #expect(stored.first { $0.id == second.id }?.settings == nil)
        #expect(coordinator.currentSettings == nil)

        // A draft closed before its edit saved has nowhere to keep it, and must not move the open chat.
        await coordinator.setSettings(MeetingChatSettings(instructions: "Draft"), for: nil)
        stored = try chats.sessions()
        #expect(stored.first { $0.id == second.id }?.settings == nil)
        #expect(coordinator.currentSettings == nil)
    }

    @MainActor @Test("settings chosen on a new chat move onto the chat when a scope pick or attachment registers it")
    func draftSettingsMoveOnRegistration() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let db = directory.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: db)
        try store.migrateIfNeeded()
        let meetingID = try store.insertMeeting(title: "Launch", calendarEventID: nil,
            startTime: Date(), endTime: Date(), rawTranscript: "Launch notes", formattedNotes: "",
            micAudioPath: nil, systemAudioPath: nil)
        let chats = MeetingChatStore(databaseURL: db)
        let coordinator = MeetingChatCoordinator(databaseURL: db)

        coordinator.startDraft()
        await coordinator.setSettings(MeetingChatSettings(instructions: "Scope brief"), for: nil)
        #expect(coordinator.currentSettings?.instructions == "Scope brief")
        let scopedID = try #require(await coordinator.setScope(.init(selection: .meetings([meetingID]))))
        #expect(coordinator.selectedSessionID == scopedID)
        #expect(coordinator.draftSettings == nil)
        #expect(coordinator.currentSettings?.instructions == "Scope brief")
        #expect(try chats.sessions().first { $0.id == scopedID }?.settings?.instructions == "Scope brief")

        coordinator.startDraft()
        await coordinator.setSettings(MeetingChatSettings(instructions: "Attachment brief"), for: nil)
        #expect(await coordinator.addMeetingToScope(id: meetingID))
        let attachedID = try #require(coordinator.selectedSessionID)
        #expect(coordinator.draftSettings == nil)
        #expect(coordinator.currentSettings?.instructions == "Attachment brief")
        #expect(try chats.sessions().first { $0.id == attachedID }?.settings?.instructions == "Attachment brief")
    }
}

// MARK: - PICKER
@MainActor
@Suite("Chat model picker")
struct ChatModelPickerTests {
    private func context(_ groups: [ChatModelGroup], current: String, defaultKey: String) -> ChatModelPickerContext {
        ChatModelPickerContext(groups: groups, currentKey: current, defaultKey: defaultKey, effort: nil, creativity: .medium)
    }

    private final class Log { var chosen: [String] = []; var defaults: [String] = []; var creativity: [ChatCreativity?] = []; var targets: [String] = [] }

    private func actions(_ log: Log) -> ChatModelPickerActions {
        ChatModelPickerActions(choose: { log.chosen.append($0.id) }, makeDefault: { log.defaults.append($0.id) },
                               setEffort: { _, _ in }, setCreativity: { log.targets.append($0.id); log.creativity.append($1) },
                               openChatSettings: {}, connectProvider: {})
    }

    @Test("connected providers list in a fixed order with their models and capability badges")
    func groupsAndBadges() throws {
        let groups = ChatModelCatalog.groups(config: AppConfig(),
                                             isConnected: { [.claudeCode, .anthropic].contains($0) })
        #expect(groups.map(\.provider) == [.anthropic, .claudeCode])
        let opus = try #require(groups[0].choices.first { $0.modelID == "claude-opus-5-5" })
        #expect(opus.name == "Claude Opus 5.5")
        #expect(opus.badges.contains(.vision))
        #expect(opus.badges.contains(.context(1_000_000)))
        #expect(groups[1].choices.map(\.name).contains("Claude Sonnet"))
        let local = ChatModelCatalog.badges(provider: .ollama, model: "qwen3.5", contextTokens: nil)
        #expect(local == [.onThisMac])
        let filtered = ChatModelCatalog.filtered(groups, query: "opus")
        #expect(filtered.flatMap(\.choices).allSatisfy { $0.name.localizedCaseInsensitiveContains("opus") })
        #expect(ChatModelCatalog.filtered(groups, query: "claude code").map(\.provider) == [.claudeCode])
    }

    @Test("rows mark this chat's model and the default, Command-Return makes a default and Right opens settings")
    func sectionsAndRows() throws {
        let log = Log()
        let groups = ChatModelCatalog.groups(config: AppConfig(), isConnected: { $0 == .anthropic })
        let opus = ChatModelCatalog.key(provider: .anthropic, model: "claude-opus-5-5")
        let sonnet = ChatModelCatalog.key(provider: .anthropic, model: "claude-sonnet-5-5")
        let sections = ChatModelPickerSections.make(context(groups, current: opus, defaultKey: sonnet), actions: actions(log))
        #expect(sections.first?.title == "Anthropic")
        #expect(sections.last?.actions.map(\.title) == [ChatModelPickerSections.chatSettingsTitle, ChatModelPickerSections.connectTitle])
        let rows = sections[0].actions
        let opusRow = try #require(rows.first { $0.id == "model:" + opus })
        let sonnetRow = try #require(rows.first { $0.id == "model:" + sonnet })
        #expect(opusRow.isChosen && opusRow.symbol == ChatModelCatalog.glyph(for: .anthropic))
        #expect(!sonnetRow.isChosen)
        #expect(sonnetRow.badges.first?.text == "Default")
        #expect(rows.allSatisfy { $0.badges.count <= 2 })
        sonnetRow.perform()
        sonnetRow.alternate?.perform()
        #expect(log.chosen == [sonnet])
        #expect(log.defaults == [sonnet])
        let page = try #require(opusRow.detail?.sections)
        let creativity = try #require(page.first { $0.id == "creativity" })
        #expect(creativity.actions.map(\.title) == ["Provider default", "None", "Low", "Medium", "High", "Maximum"])
        #expect(creativity.actions.first { $0.isChosen }?.title == "Medium")
        creativity.actions[1].perform()
        #expect(log.creativity == [ChatCreativity.none])
        #expect(page.last?.actions.first?.title == ChatModelPickerSections.makeDefaultTitle)
        #expect(ChatModelPickerSections.footer.contains("⌘↵"))
    }

    @Test("the panel searches provider and model ID and applies creativity in a single selection")
    func pickerSearchAndSelection() throws {
        let log = Log()
        let groups = ChatModelCatalog.groups(config: AppConfig(), isConnected: { $0 == .anthropic })
        let choice = try #require(groups.first?.choices.first { $0.modelID == "claude-sonnet-5-5" })
        let rows = ChatModelPickerSections.make(context(groups, current: "", defaultKey: ""), actions: actions(log))
        let filtered = TranscriberActionPanelLogic.filtered(rows, query: "ANTHROPIC sonnet-5-5")
        let row = try #require(filtered.first?.actions.first)
        #expect(row.id == ChatModelPickerSections.rowID(choice))
        let action = try #require(row.detail?.sections.first { $0.id == "creativity" }?.actions.first)
        action.perform()
        #expect(log.chosen.isEmpty)
        #expect(log.targets == [choice.id])
        #expect(log.creativity == [nil])

        var base = AppConfig()
        base.chatDefault = MeetingChatSettings(creativity: "high", instructions: "Brief")
        let updated = ChatRequestOverlay.choosing(choice, creativity: nil, in: MeetingChatSettings(instructions: ""))
        let config = ChatRequestOverlay.config(base: base, session: updated)
        #expect(updated.model == choice.modelID)
        #expect(config.chatCreativity == nil)
        #expect(config.chatInstructions.isEmpty)
        #expect(ChatRequestOverlay.config(base: base, session: nil).chatCreativity == .high)
    }

    @Test("a model whose provider sets its own sampling shows why creativity is off")
    func creativityOffRow() throws {
        let groups = ChatModelCatalog.groups(config: AppConfig(), isConnected: { $0 == .claudeCode })
        let sonnet = try #require(groups.first?.choices.first)
        let page = ChatModelPickerSections.settingsPage(sonnet, context: context(groups, current: sonnet.id, defaultKey: ""),
                                                        actions: actions(Log()))
        let creativity = try #require(page.first { $0.id == "creativity" })
        #expect(creativity.actions.count == 1)
        #expect(creativity.actions[0].isEnabled == false)
        #expect(creativity.actions[0].title == "Claude Code sets its own sampling.")
    }

    @Test("The Menu panel runs Command-Return, opens a row's page on Right and comes back on Left")
    @MainActor
    func panelKeys() throws {
        var alternateRuns = 0
        var performed = 0
        var closed = 0
        let detail = TranscriberActionDetail(title: "Opus", sections: [TranscriberActionSection(id: "d", actions: [
            TranscriberAction(id: "inner", title: "Inner", symbol: "star"),
        ])])
        let row = TranscriberAction(id: "row", title: "Opus", symbol: "sparkle",
                               alternate: TranscriberActionAlternate(title: "Default") { alternateRuns += 1 },
                               detail: detail, perform: { performed += 1 })
        let request = TranscriberMenuPanelRequest(title: "Model", sections: [TranscriberActionSection(id: "s", actions: [row])],
                                             variant: .list)
        let model = TranscriberMenuPanelModel(request: request)
        model.onLeaf = { $0.perform() }
        model.onClose = { closed += 1 }
        model.open()
        #expect(model.handle(.openPage))
        #expect(model.pageTitle == "Opus")
        #expect(model.selectedID == "inner")
        #expect(model.handle(.back))
        #expect(model.pageTitle == nil)
        #expect(model.handle(.keyEquivalent(TranscriberShortcut(key: .returnKey, [.command]))))
        #expect(alternateRuns == 1)
        #expect(performed == 0)
        #expect(closed == 1)
        model.open()
        #expect(model.handle(.activate))
        #expect(performed == 1)
    }

    @Test("returning from model settings restores the highlighted model for Return")
    func returnFromModelDetails() {
        let detail = TranscriberActionDetail(title: "Second", sections: [])
        let rows = [TranscriberAction(id: "first", title: "First", symbol: "star"),
                    TranscriberAction(id: "second", title: "Second", symbol: "star", detail: detail)]
        let menu = TranscriberContextMenuCoordinator()
        menu.open(TranscriberContextMenuRequest(itemID: "picker", title: "Model",
                                           sections: [TranscriberActionSection(id: "models", actions: rows)],
                                           anchor: .zero, pointX: 0))
        #expect(menu.handleKey(.moveDown))
        #expect(menu.handleKey(.shortcut(TranscriberShortcut(key: .rightArrow))))
        #expect(menu.panel.pageTitle == "Second")
        #expect(menu.handleKey(.shortcut(TranscriberShortcut(key: .leftArrow))))
        #expect(menu.selectedID == "second")
    }

    @Test("a stepped slider steps, clamps, starts unset from its middle and snaps a drag to the nearest step")
    func steppedSliderLogic() {
        #expect(TranscriberSteppedSliderLogic.stepped(nil, by: 1, count: 5) == 2)
        #expect(TranscriberSteppedSliderLogic.stepped(4, by: 1, count: 5) == 4)
        #expect(TranscriberSteppedSliderLogic.stepped(0, by: -1, count: 5) == 0)
        #expect(TranscriberSteppedSliderLogic.stepped(2, by: -1, count: 5) == 1)
        #expect(TranscriberSteppedSliderLogic.index(at: 0, width: 200, count: 5) == 0)
        #expect(TranscriberSteppedSliderLogic.index(at: 120, width: 200, count: 5) == 2)
        #expect(TranscriberSteppedSliderLogic.index(at: 999, width: 200, count: 5) == 4)
        #expect(TranscriberSteppedSliderLogic.offset(of: 2, width: 200, count: 5) == 100)
    }
}

// MARK: - COMPOSER, INSPECTOR AND KEYS
@MainActor
@Suite("Chat composer row and keys")
struct ChatComposerRowTests {
    @Test("the plus, the placeholder, the caret and Send share one centre line at every zoom")
    func oneCentreLine() {
        for scale in [CGFloat(1), 1.25, 1.5] {
            let metrics = ChatPopoverMetrics(scale: scale)
            let lineHeight = 17 * scale
            let centres = metrics.oneLineCentres(lineHeight: lineHeight)
            #expect(abs(centres.plus - centres.send) < 0.01)
            #expect(abs(centres.placeholder - centres.caret) < 0.01)
            #expect(abs(centres.plus - centres.caret) < 0.6 * scale)
            #expect(metrics.plusButtonSize == metrics.sendButtonSize)
            #expect(metrics.plusButtonSize == 24 * scale)
            #expect(metrics.placeholderTop == metrics.composerTextInset)
        }
        #expect(ChatPopoverMetrics.fixed.placeholderLeading == ChatPopoverMetrics.editorLineFragmentPadding)
    }

    @Test("the docked composer is filled so rows never scroll under it, and floating or folded it is not")
    func dockedComposerFill() throws {
        #expect(ChatPopoverMetrics.dockedComposerFillOpacity(floats: false, collapsed: false) == 1)
        #expect(ChatPopoverMetrics.dockedComposerFillOpacity(floats: true, collapsed: false) == 0)
        #expect(ChatPopoverMetrics.dockedComposerFillOpacity(floats: false, collapsed: true) == 0)
        let dashboard = try ChatSettingsTestSources.source("dashboard-root-view.swift")
        #expect(dashboard.contains("ChatPopoverMetrics.dockedComposerFillOpacity(floats: floats, collapsed: collapsed)"))
    }

    @Test("the model and chat settings keys are free of the main menu and join the shortcuts table")
    func keyCollisions() throws {
        let menu = AppDelegate().standardMenus().mainMenu
        #expect(!ChatPopoverKeys.modelPicker.isOwned(by: menu))
        #expect(!ChatPopoverKeys.chatSettings.isOwned(by: menu))
        let keys: [TranscriberShortcut] = [ChatPopoverKeys.find, ChatPopoverKeys.toggleWindow, ChatPopoverKeys.modelPicker, ChatPopoverKeys.chatSettings]
        #expect(Set(keys).count == keys.count)
        let entries = ShortcutsTableLogic.entries(config: AppConfig(), menu: menu)
        let model = try #require(entries.first { $0.title == "Choose the chat model" })
        let inspector = try #require(entries.first { $0.title == "Show chat settings" })
        #expect(model.binding == .fixed(ChatPopoverKeys.modelPicker))
        #expect(inspector.binding == .fixed(ChatPopoverKeys.chatSettings))
        #expect(ChatPopoverKeys.surfaceKeys.isSuperset(of: [ChatPopoverKeys.modelPicker, ChatPopoverKeys.chatSettings]))
    }

    @Test("the inspector docks only in a wide chat window, and Escape closes it after find and before the window")
    func inspectorPlacementAndEscape() {
        let metrics = ChatPopoverMetrics.fixed
        #expect(metrics.inspectorDocks(surface: .window, width: 1040))
        #expect(!metrics.inspectorDocks(surface: .window, width: 987))
        #expect(!metrics.inspectorDocks(surface: .panel, width: 1_200))
        #expect(TranscriberChatLayout.sidebarWidth == 268)
        #expect(TranscriberChatLayout.conversationMinimumWidth == 420)
        #expect(TranscriberChatLayout.inspectorWidth == 300)
        #expect(TranscriberChatLayout.dockMinimumWidth == 988)
        #expect(metrics.overlayHidesHistory(surface: .window, width: 720, inspectorOpen: true))
        #expect(!metrics.overlayHidesHistory(surface: .window, width: 1040, inspectorOpen: true))
        #expect(!metrics.overlayHidesHistory(surface: .window, width: 720, inspectorOpen: false))
        let model = ChatWindowModel()
        model.inspectorIsOpen = true
        #expect(model.escapeAction(isAnswering: true) == .closeInspector)
        model.findIsOpen = true
        #expect(model.escapeAction(isAnswering: false) == .closeFind)
        model.findIsOpen = false
        model.inspectorIsOpen = false
        #expect(model.escapeAction(isAnswering: false) == .closeWindow)
    }

    @Test("the Search saved meetings switch sits directly under Meeting context with its explanation")
    func settingsScopeSwitchSitsUnderMeeting() throws {
        #expect(ChatPopoverCopy.searchSavedMeetings == "Search saved meetings")
        #expect(ChatPopoverCopy.searchSavedMeetingsHelp == "This chat can search your entire meeting library, including unattached meetings.")
        #expect(ChatPopoverCopy.canSearchAllMeetings == "Can search all meetings")
        let inspector = try ChatSettingsTestSources.source("chat-settings-inspector.swift")
        let context = try #require(inspector.range(of: "contextBlock"))
        let search = try #require(inspector.range(of: "searchBlock"))
        let model = try #require(inspector.range(of: "modelBlock"))
        #expect(context.lowerBound < search.lowerBound && search.lowerBound < model.lowerBound)
        #expect(inspector.contains("TranscriberFormSectionHeader(\"Meeting context\""))
        #expect(inspector.contains("ChatPopoverCopy.searchSavedMeetings"))
        #expect(inspector.contains("ChatPopoverCopy.searchSavedMeetingsHelp"))
        #expect(!inspector.contains("TranscriberFormSectionHeader(\"Tools\")"))
        #expect(!inspector.contains("Lets this chat search beyond the attached meetings."))
        let view = try ChatSettingsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("ChatPopoverCopy.canSearchAllMeetings"))
        #expect(view.contains("TranscriberIcon(.magnifyingGlass"))
        #expect(view.contains("requestConfig.chatSearchesLibrary"))
        #expect(ChatPopoverCopy.inspectorNoWebSearch.contains("Meeting content goes only to the selected model"))
    }

    @Test("at 720 points the settings overlay hides history, keeps 420 points of reading and restores state")
    func settingsOverlayHidesHistoryAt720() throws {
        let metrics = ChatPopoverMetrics.fixed
        let window = 720.0
        let historyHidden = metrics.overlayHidesHistory(surface: .window, width: window, inspectorOpen: true)
        #expect(historyHidden)
        let conversation = window - metrics.inspectorWidth(surface: window)
        #expect(conversation >= TranscriberChatLayout.conversationMinimumWidth)
        let controller = try ChatSettingsTestSources.source("chat-window-controller.swift")
        #expect(controller.contains("overlayHidesHistory"))
        #expect(controller.contains("model.drawsSidebar && !overlayHidesHistory"))
        #expect(controller.contains("hostWidth: proxy.size.width"))
        let view = try ChatSettingsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("TranscriberTheme.scrim\n"))
        #expect(TranscriberTheme.chatScrim == TranscriberTheme.backgroundDeep.opacity(0.28))
        #expect(view.contains(".onTapGesture { setInspector(false) }"))
        #expect(view.contains("focusSettingsTrigger = true"))
        #expect(view.contains(".focusSection()"))
        #expect(view.contains("let inspectorInLayout = showInspector && (inspectorDocks || surface == .window)"))
    }

    @Test("the inspector names This chat live and Use for new chats for the future audience and persists exact values")
    func settingsActionNamesNewChats() throws {
        #expect(ChatPopoverCopy.inspectorThisChatBadge == "This chat")
        #expect(ChatPopoverCopy.saveDefaultLabel == "Use for new chats")
        #expect(ChatPopoverCopy.inspectorSummaryNote == "Meeting summaries use the model chosen in Settings.")
        #expect(ChatPopoverCopy.inspectorNoWebSearch == "Files are read when attached. Meeting content goes only to the selected model. Web search is off.")
        let session = MeetingChatSettings(backend: "anthropic", model: "claude-sonnet-5-5", reasoningEffort: "high",
                                          creativity: "high", instructions: "Brief answers", searchesLibrary: false)
        let saved = ChatRequestOverlay.defaultForNewChats(session: session, chatDefault: nil,
                                                          provider: .openAI, model: "gpt-6.1-sol")
        #expect(saved.backend == "openai")
        #expect(saved.model == "gpt-6.1-sol")
        #expect(saved.creativity == "high")
        #expect(saved.instructions == "Brief answers")
        #expect(saved.searchesLibrary == false)
        #expect(saved.reasoningEffort == "high")
        let effective = ChatRequestOverlay.config(base: AppConfig(), session: saved)
        #expect(effective.chatInstructions == "Brief answers")
        #expect(effective.chatCreativity == .high)
        #expect(!effective.chatSearchesLibrary)
        let inspector = try ChatSettingsTestSources.source("chat-settings-inspector.swift")
        #expect(inspector.contains("badge: ChatPopoverCopy.inspectorThisChatBadge"))
        #expect(inspector.contains("ChatPopoverCopy.saveDefaultLabel"))
        // Guards a button that looks ready while this chat holds nothing new chats lack.
        #expect(inspector.contains(".disabled(!canSaveDefault)"))
        let view = try ChatSettingsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("ChatRequestOverlay.defaultForNewChats"))
        #expect(!inspector.contains("Save as chat default"))
    }

    @Test("creativity keeps Provider default as a distinct unset state and shows its slider only under Custom")
    func creativityDefaultHasDistinctState() throws {
        var base = AppConfig()
        base.chatDefault = MeetingChatSettings(creativity: "high")
        let providerDefault = MeetingChatSettings(creativity: ChatRequestOverlay.providerCreativity)
        #expect(ChatRequestOverlay.config(base: base, session: providerDefault).chatCreativity == nil)
        #expect(ChatRequestOverlay.config(base: base, session: MeetingChatSettings(creativity: "low")).chatCreativity == .low)
        let custom = ChatRequestOverlay.config(base: base, session: MeetingChatSettings(creativity: "medium"))
        #expect(custom.chatCreativity == .medium)
        let inspector = try ChatSettingsTestSources.source("chat-settings-inspector.swift")
        #expect(inspector.contains(ChatModelPickerSections.providerDefaultTitle))
        #expect(inspector.contains("unset: { $0 == providerDefault }"))
        #expect(inspector.contains("if requestConfig.chatCreativity != nil"))
        #expect(inspector.contains("if !efforts.isEmpty { thinkingBlock }"))
        #expect(ChatCreativityPolicy.unsupportedReason(provider: .claudeCode, model: "sonnet") != nil)
        let segmented = try ChatSettingsTestSources.source("design-system/molecules/segmented-control.swift")
        #expect(segmented.contains("let unset: (Option) -> Bool"))
        #expect(segmented.contains(".accessibilityValue(isUnset ? Text(\"Default\") : Text(\"\"))"))
    }

    @Test("the model picker opens on the current model, pins its name and labels both Return actions with verbs")
    func pickerOpensOnCurrentModel() throws {
        let groups = ChatModelCatalog.groups(config: AppConfig(), isConnected: { $0 == .anthropic })
        let opus = ChatModelCatalog.key(provider: .anthropic, model: "claude-opus-5-5")
        let sonnet = ChatModelCatalog.key(provider: .anthropic, model: "claude-sonnet-5-5")
        let context = ChatModelPickerContext(groups: groups, currentKey: opus, defaultKey: sonnet, effort: nil, creativity: nil)
        #expect(ChatModelPickerSections.currentName(context) == "Claude Opus 5.5")
        #expect(ChatModelPickerSections.rowID(modelKey: opus) == "model:" + opus)
        #expect(ChatModelPickerSections.makeDefaultTitle == "Make default for new chats")
        #expect(ChatModelPickerSections.footer.contains("Choose for this chat"))
        #expect(ChatModelPickerSections.footer.contains("Make default for new chats"))
        #expect(ChatModelPickerSections.footer.contains("→ Settings"))
        let view = try ChatSettingsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("selectedID: ChatModelPickerSections.rowID(modelKey: context.currentKey)"))
        #expect(view.contains("TranscriberModelPickerHeader(label: ChatModelPickerSections.currentLabel, name: currentName)"))
        let inspector = try ChatSettingsTestSources.source("chat-settings-inspector.swift")
        #expect(inspector.contains("TranscriberModelPickerHeader(label: ChatModelPickerSections.currentLabel, name: name)"))
        let picker = try ChatSettingsTestSources.source("chat-model-picker.swift")
        #expect(!picker.contains("struct ChatModelPickerHeader"))
        let header = try ChatSettingsTestSources.source("design-system/molecules/model-picker-header.swift")
        #expect(header.contains("struct TranscriberModelPickerHeader"))
        #expect(header.contains("let label: String"))
        #expect(header.contains("let name: String"))
    }

    @Test("capability badges align at the trailing edge, the focused row keeps its chevron and Escape closes to the trigger")
    func pickerCapabilitiesAlignTrailing() throws {
        let panel = try ChatSettingsTestSources.source("design-system/organisms/action-panel.swift")
        let subtitleBranch = try #require(panel.range(of: "if action.subtitle == nil {"))
        let tail = String(panel[subtitleBranch.lowerBound...].prefix(500))
        #expect(tail.contains("Spacer(minLength: 0)"))
        #expect(tail.contains("fittingBadges"))
        #expect(panel.contains("badgeRow(action.badges)"))
        let accessory = try #require(panel.range(of: "private var accessory: some View"))
        let accessoryText = String(panel[accessory.lowerBound...].prefix(700))
        #expect(accessoryText.contains("if action.children != nil || action.detail != nil"))
        #expect(accessoryText.contains("TranscriberIcon(.caretRight"))
        #expect(accessoryText.contains("if isSelected, showsReturnHint"))
        let groups = ChatModelCatalog.groups(config: AppConfig(), isConnected: { $0 == .anthropic })
        let opus = ChatModelCatalog.key(provider: .anthropic, model: "claude-opus-5-5")
        let context = ChatModelPickerContext(groups: groups, currentKey: opus, defaultKey: "", effort: nil, creativity: nil)
        let sections = ChatModelPickerSections.make(context, actions: ChatModelPickerActions(
            choose: { _ in }, makeDefault: { _ in }, setEffort: { _, _ in }, setCreativity: { _, _ in },
            openChatSettings: {}, connectProvider: {}))
        let filtered = TranscriberActionPanelLogic.filtered(sections, query: "no-such-model")
        #expect(filtered.isEmpty)
        let state = TranscriberActionPanelState(isOpen: true, query: "no-such-model", selection: "model:" + opus)
        #expect(state.selectedID(root: sections) == nil)
        let menu = try ChatSettingsTestSources.source("design-system/organisms/menu-panel.swift")
        #expect(menu.contains("if shouldRestore { restoreParent?.makeKey() }") || menu.contains("restoreParent?.makeKey()"))
    }

    @Test("the header chip, the plus and the inspector menus are the app's Menu panel, with no native menu")
    func customMenusOnly() throws {
        let view = try ChatSettingsTestSources.source("meeting-chat-view.swift")
        let plus = try #require(view.range(of: "private func composerPlusMenu"))
        let plusMenu = String(view[plus.lowerBound...].prefix(2_400))
        #expect(plusMenu.contains("TranscriberMenuTrigger("))
        #expect(!plusMenu.contains("Menu {"))
        #expect(!plusMenu.contains(".menuStyle("))
        #expect(view.contains("private var modelChip: some View {"))
        #expect(view.contains("TranscriberMenuTrigger(itemID: modelChipID"))
        #expect(!view.contains("showModelPicker"))
        let inspector = try ChatSettingsTestSources.source("chat-settings-inspector.swift")
        #expect(!inspector.contains("Menu {"))
        #expect(!inspector.contains("Picker("))
        #expect(inspector.contains("TranscriberSteppedSlider("))
        for file in ["chat-settings-inspector.swift", "chat-model-picker.swift", "chat-model-catalog.swift", "design-system/molecules/stepped-slider.swift"] {
            let text = try ChatSettingsTestSources.source(file)
            #expect(!text.contains("Color(red:") && !text.contains("NSColor(") && !text.contains("Color(hex:"), "raw colour in \(file)")
        }
    }
}
