// ───────────────────────────────────────────────────────────────
// MODULE: Settings State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the Settings pages, for the screenshot reference. Every
// name, title and address in them is invented.
import Foundation
import SwiftUI
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum SettingsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    // MARK: - 1. FIXTURE STATE
    /// The settings as they stood before one of these pictures changed them.
    private static var savedConfig: AppConfig?

    /// Takes back what these pictures set, so no later picture shows it.
    static func reset(_ fixture: Fixture) {
        guard let saved = savedConfig else { return }
        savedConfig = nil
        fixture.controller.updateConfig { $0 = saved }
        let state = fixture.appState
        state.dictationProvider = .local
        state.selectedMeetingSummaryBackend = .resolved(saved.meetingSummaryBackend)
        state.credentialStorageError = nil
        state.launchAtLoginRegistrationState = .disabled
        state.iCloudBridgeState = .notConfigured
        state.iCloudSyncStatus = nil
        // What a picture set beside the config, so a later zoom of another picture starts clean.
        state.isMeetingRecording = false
        state.meetingModels.consentSettingID = nil
        state.meetingModels.connection = .idle
        state.settingsSearchAnchor = nil
    }

    private static func change(_ fixture: Fixture, _ edit: @escaping (inout AppConfig) -> Void) {
        if savedConfig == nil { savedConfig = fixture.controller.config }
        fixture.controller.updateConfig { edit(&$0) }
    }

    // MARK: - 2. SCREENS
    private static let window = NSSize(width: 1225, height: 800)

    /// One Settings page in the real window with its sidebar, as the operator sees it.
    private static func page(_ name: String, _ state: String, pane: SettingsPane, size: NSSize = window,
                             prepare: @escaping (Fixture) -> Void) -> Shot {
        .init(name: name, state: state, size: size, prepare: { fixture in
            fixture.appState.selectedSettingsPane = pane
            prepare(fixture)
            fixture.show(.settings)
        }, view: { $0.dashboard })
    }

    /// Scrolls the page to a group of the Meetings page once it has laid out.
    private static func scrolled(to section: String) -> (Fixture, NSWindow) -> Void {
        { fixture, _ in fixture.appState.settingsSearchAnchor = SettingsMeetingsCopy.jumpAnchor(forSection: section) }
    }

    /// At 150 percent the Languages row sits below the fold, so the shot sets the page's search
    /// anchor to the row itself. The scroll follows only where a view carries that anchor id.
    private static func scrolledToLanguages() -> (Fixture, NSWindow) -> Void {
        { fixture, _ in
            guard TranscriberTheme.zoom.factor > 1 else { return }
            fixture.appState.settingsSearchAnchor = SettingsSearchIndex.anchor(MistralSettingsCopy.languagesTitle)
        }
    }

    static func screens() -> [Shot] {
        [
            page("26-settings-general-recording", "General while a meeting records: Clear cannot be used", pane: .general) { fixture in
                // Marks the fixture as changed, so reset takes the recording back.
                change(fixture) { _ in }
            }.opening { fixture, _ in
                // Set after the page appears: showing the page reads the flag back from the controller.
                fixture.appState.isMeetingRecording = true
            },
            page("26-settings-general-sync-error", "General with a sync that stopped and its way back", pane: .general) { fixture in
                // The row shows its state only while sync is on, or it offers Set up sync.
                change(fixture) { $0.iCloudSyncEnabled = true }
            }.opening { fixture, _ in
                fixture.appState.iCloudBridgeState = .error
                fixture.appState.iCloudSyncStatus = "The last sync did not finish."
            },
            page("26-settings-general-login-approval", "General while macOS waits for a yes to opening at login", pane: .general) { fixture in
                change(fixture) { _ in }
                fixture.appState.launchAtLoginRegistrationState = .requiresApproval
            }.opening { fixture, _ in fixture.appState.launchAtLoginRegistrationState = .requiresApproval },
            page("26-settings-credentials-error", "General when the keychain could not be read: the notice above the form", pane: .general) { fixture in
                change(fixture) { _ in }
            }.opening { fixture, _ in
                // The app's own words for this failure, so the picture proves the notice's copy.
                fixture.appState.credentialStorageError = "Your saved keys were not read when the app opened. Quit the app, unlock your login keychain and open it again."
            },
            page("26-settings-search-audio", "Settings searched for audio: hits in several pages", pane: .general) { $0.listSearch = "audio" },
            page("26-settings-search-history", "Settings searched for history: each found row carries its Clear button", pane: .general) { $0.listSearch = "history" },
            page("26-settings-search-restart", "Settings searched for restart", pane: .general) { $0.listSearch = "restart" },
            page("26-settings-search-provider", "Settings searched for provider with the Mistral question under the found row", pane: .dictation) { fixture in
                change(fixture) { $0.mistralAPIKey = "synthetic-key-for-pictures" }
                fixture.listSearch = "provider"
                fixture.appState.meetingModels.consentSettingID = "dictation_provider"
            },
            page("27-settings-dictation-languages", "Dictations with Mistral and two languages chosen", pane: .dictation) { fixture in
                mistral(fixture, languages: ["nl", "en"])
            }.opening(scrolledToLanguages()),
            page("27-settings-dictation-languages-5", "Dictations with Mistral and five languages chosen", pane: .dictation) { fixture in
                mistral(fixture, languages: ["nl", "en", "de", "fr", "es"])
            }.opening(scrolledToLanguages()),
            page("27-settings-dictation-cleanup-on", "Dictations with cleanup on and its rows below", pane: .dictation) { fixture in
                change(fixture) { $0.enablePostProcessor = true }
            }.opening(scrolled(to: "Dictation cleanup")),
            page("27-settings-app-formatting", "App formatting with two apps that have their own style", pane: .dictation) { fixture in
                formatting(fixture, templates: [])
            }.opening(scrolled(to: "App formatting")),
            page("27-settings-app-formatting-template", "App formatting with a saved template in use and its My templates row", pane: .dictation) { fixture in
                formatting(fixture, templates: [savedTemplate])
            }.opening(scrolled(to: "App formatting")),
            page("28-settings-meetings-openai", "Meetings with OpenAI as the summary provider and no key yet", pane: .meetings) { summaries($0, .openAI) }
                .opening(scrolled(to: "Meeting summaries")),
            page("28-settings-meetings-custom", "Meetings with a custom service and two request headers", pane: .meetings) { fixture in
                summaries(fixture, .customLLM)
                change(fixture) {
                    $0.customLLMURL = "https://models.example.test/v1"
                    $0.customLLMModel = "harbour-lantern-large"
                    $0.customLLMHeaders = [CustomLLMRequestHeader(id: "one", name: "X-Workspace", value: "harbour"),
                                           CustomLLMRequestHeader(id: "two", name: "X-Purpose", value: "meeting-notes")]
                }
            }.opening(scrolled(to: "Meeting summaries")),
            page("28-settings-meetings-520", "Meetings settings in the smallest window", pane: .meetings, size: NSSize(width: 520, height: 600)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
            },
            page("30-settings-local-planner", "Experimental with a model on this Mac as the planner", pane: .experimental) { fixture in
                change(fixture) { $0.computerUsePlannerModel = "local:gemma4-litert:" + Gemma4LiteRTModel.e2b.repoID }
            },
        ]
    }

    private static func mistral(_ fixture: Fixture, languages: [String]) {
        change(fixture) {
            $0.mistralAPIKey = "synthetic-key-for-pictures"
            $0.mistralAudioConsent = true
            $0.mistralLanguages = languages
        }
        fixture.controller.selectDictationProvider(.mistral)
        fixture.appState.meetingModels.connection = .connected
    }

    private static func summaries(_ fixture: Fixture, _ backend: MeetingSummaryBackendOption) {
        change(fixture) { $0.meetingSummaryBackend = backend.backend }
        fixture.appState.selectedMeetingSummaryBackend = backend
    }

    private static let savedTemplate = DictationFormattingTemplate(
        id: "saved_fixture", name: "Team messages", formatting: .lowercaseChat)

    /// Two apps with a style of their own. The first uses a saved template when there is one.
    private static func formatting(_ fixture: Fixture, templates: [DictationFormattingTemplate]) {
        change(fixture) {
            $0.dictationFormattingTemplates = templates
            $0.dictationAppFormattingRules = [
                DictationAppFormattingRule(bundleID: "com.apple.mail", appName: "Mail",
                                           formatting: .lowercaseChat, templateID: templates.first?.id),
                DictationAppFormattingRule(bundleID: "com.apple.Notes", appName: "Notes",
                                           formatting: .init(finalPeriod: .remove)),
            ]
        }
    }

    static func components() -> [Shot] {
        let rule = DictationAppFormattingRule(bundleID: "com.apple.mail", appName: "Mail", formatting: .lowercaseChat)
        return [
            .init(name: "27-settings-app-formatting-editor", state: "The sheet that saves an app's style as a template",
                  fitWidth: 440, view: { fixture in
                AnyView(DictationFormattingTemplateSheet(controller: fixture.controller, rule: rule))
            }),
        ]
    }
}
