// ───────────────────────────────────────────────────────────────
// MODULE: Config Store Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
import Foundation
import TranscriberCore
@testable import TranscriberApp

@Suite("ConfigStore", .serialized)
struct ConfigStoreTests {

    @Test("load returns a valid config")
    func loadReturnsConfig() {
        let supportDirectory = makeSupportDirectory(label: "load")
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let store = makeTestConfigStore(supportDirectory: supportDirectory)
        let config = store.load()
        #expect(HotkeyConfig.label(for: config.dictationHotkey.keyCode) != nil)
        #expect(!config.sttBackend.isEmpty)
    }

    @Test("save and load round-trip")
    func saveLoadRoundTrip() throws {
        let supportDirectory = makeSupportDirectory(label: "roundtrip")
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let store = makeTestConfigStore(supportDirectory: supportDirectory)

        var config = AppConfig()
        config.openAIAPIKey = "sk-test-roundtrip"
        config.openAIModel = "gpt-5.4-pro"
        config.cohereLanguage = CohereTranscribeLanguage.german.rawValue
        config.whisperLanguage = WhisperKitLanguage.german.rawValue
        config.appleSpeechLanguage = "en-US"
        config.meetingSummaryBackend = "anthropic"
        config.meetingAutoStopEnabled = true
        store.save(config)

        let loaded = store.load()
        #expect(loaded.openAIAPIKey == "sk-test-roundtrip")
        #expect(loaded.openAIModel == "gpt-5.4-pro")
        #expect(loaded.cohereLanguage == CohereTranscribeLanguage.german.rawValue)
        #expect(loaded.whisperLanguage == WhisperKitLanguage.german.rawValue)
        #expect(loaded.appleSpeechLanguage == "en-US")
        #expect(loaded.meetingSummaryBackend == "anthropic")
        #expect(loaded.meetingAutoStopEnabled)
    }

    @Test("meeting auto-stop is on by default for a new configuration")
    func meetingAutoStopDefaultsOn() throws {
        let config = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(config.meetingAutoStopEnabled)
        #expect(AppConfig().meetingAutoStopEnabled)
    }

    @Test("meeting auto-stop leaves a stored false alone")
    func meetingAutoStopStoredFalseStaysFalse() throws {
        let decoder = JSONDecoder()
        let storedFalse = try decoder.decode(
            AppConfig.self,
            from: Data(#"{"meeting_auto_stop_enabled":false}"#.utf8)
        )
        #expect(!storedFalse.meetingAutoStopEnabled)
        let legacyFalse = try decoder.decode(
            AppConfig.self,
            from: Data(#"{"zoom_meeting_auto_stop_enabled":false}"#.utf8)
        )
        #expect(!legacyFalse.meetingAutoStopEnabled)
    }

    @Test("meeting auto-stop preserves the previously saved Zoom setting")
    func meetingAutoStopLegacyConfig() throws {
        let decoder = JSONDecoder()
        let legacy = try decoder.decode(AppConfig.self, from: Data(#"{"zoom_meeting_auto_stop_enabled":true}"#.utf8))
        #expect(legacy.meetingAutoStopEnabled)
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(legacy)) as? [String: Any]
        #expect(encoded?["meeting_auto_stop_enabled"] as? Bool == true)
        #expect(encoded?["zoom_meeting_auto_stop_enabled"] == nil)
        let both = try decoder.decode(AppConfig.self, from: Data(#"{"zoom_meeting_auto_stop_enabled":true,"meeting_auto_stop_enabled":false}"#.utf8))
        #expect(!both.meetingAutoStopEnabled)
    }

    @Test("config path honors the isolated support directory")
    func configPath() {
        let supportDirectory = makeSupportDirectory(label: "path")
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let store = makeTestConfigStore(supportDirectory: supportDirectory)
        let path = store.configPath().path
        #expect(path.hasPrefix(supportDirectory.path))
        #expect(path.hasSuffix("config.json"))
    }

    @Test("saved config uses owner-only file permissions")
    func configPermissions() throws {
        let supportDirectory = makeSupportDirectory(label: "permissions")
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let store = makeTestConfigStore(supportDirectory: supportDirectory)

        store.save(AppConfig())

        let attributes = try FileManager.default.attributesOfItem(atPath: store.configPath().path)
        let permissions = attributes[.posixPermissions] as? NSNumber

        #expect(permissions?.intValue == 0o600)
    }

    @Test("old OpenRouter config loads with a supported backend and keeps unrelated settings")
    func openRouterConfigMigratesToSupportedDefault() throws {
        let supportDirectory = makeSupportDirectory(label: "openrouter-migration")
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let raw = """
        {
          "meeting_summary_backend": "openrouter",
          "openrouter_model": "nvidia/nemotron-3-super-120b-a12b:free",
          "openrouter_api_key": "sk-or-legacy",
          "openrouter_dictation_model": "provider/transcribe",
          "post_processor_openrouter_model": "provider/cleanup",
          "post_processor_backend": "openrouter",
          "dictation_provider": "openRouter",
          "openai_model": "gpt-6.1-sol",
          "anthropic_model": "claude-opus-5-5",
          "chat_default": {"backend": "openrouter", "model": "openrouter/free", "instructions": "Keep it brief"},
          "recap_model_selection": {"backend": "openrouter", "model": "openrouter/free"},
          "cohere_language": "\(CohereTranscribeLanguage.german.rawValue)",
          "meeting_auto_stop_enabled": true
        }
        """
        let configURL = supportDirectory.appendingPathComponent("config.json")
        try Data(raw.utf8).write(to: configURL)

        let loaded = makeTestConfigStore(supportDirectory: supportDirectory).load()

        #expect(loaded.meetingSummaryBackend == "chatgpt")
        #expect(loaded.openAIModel == "gpt-6.1-sol")
        #expect(loaded.anthropicModel == "claude-opus-5-5")
        #expect(loaded.cohereLanguage == CohereTranscribeLanguage.german.rawValue)
        #expect(loaded.meetingAutoStopEnabled)
        #expect(loaded.dictationProvider == DictationProvider.local.rawValue)
        #expect(loaded.postProcessorBackend == TranscriptCleanupBackendOption.local.backend)
        #expect(loaded.chatDefault?.backend == nil)
        #expect(loaded.chatDefault?.model == nil)
        #expect(loaded.chatDefault?.instructions == "Keep it brief")

        let persisted = try #require(
            JSONSerialization.jsonObject(with: Data(contentsOf: configURL)) as? [String: Any]
        )
        #expect(persisted["meeting_summary_backend"] as? String == "chatgpt")
        #expect(persisted["openrouter_api_key"] == nil)
        #expect(persisted["openrouter_model"] == nil)
        #expect(persisted["openrouter_dictation_model"] == nil)
        #expect(persisted["post_processor_openrouter_model"] == nil)
        #expect(persisted["openai_model"] as? String == "gpt-6.1-sol")
        #expect(persisted["anthropic_model"] as? String == "claude-opus-5-5")
        #expect(persisted["cohere_language"] as? String == CohereTranscribeLanguage.german.rawValue)
        let chatDefault = try #require(persisted["chat_default"] as? [String: Any])
        #expect(chatDefault["instructions"] as? String == "Keep it brief")
        #expect(chatDefault["backend"] == nil)
        #expect(persisted["recap_model_selection"] == nil)
    }

    @Test("stored OpenRouter credential is deleted on load")
    func storedOpenRouterCredentialDeletedOnLoad() throws {
        let supportDirectory = makeSupportDirectory(label: "openrouter-vault")
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let vault = TestCredentialVault()
        try vault.write(Data(#"{"api_key":"sk-or-stored","user_id":"synthetic-user"}"#.utf8), account: "openrouter-auth")
        let legacyURL = supportDirectory.appendingPathComponent("openrouter-auth.json")
        try Data(#"{"api_key":"sk-or-legacy"}"#.utf8).write(to: legacyURL)
        var stored = ConfigCredentials()
        stored.openAI = "synthetic-openai"
        try vault.write(try JSONEncoder().encode(stored), account: ConfigCredentials.account)

        let store = ConfigStore(supportDirectory: supportDirectory, vault: vault)
        let loaded = store.load()

        #expect(try vault.read("openrouter-auth") == nil)
        #expect(!FileManager.default.fileExists(atPath: legacyURL.path))
        #expect(loaded.openAIAPIKey == "synthetic-openai")
        #expect(try vault.read(ConfigCredentials.account) != nil)
        #expect(store.credentialStorageError == nil)
    }


    @Test("removed Time Turner and Vidshot keys drop on load and unrelated settings survive")
    func removedTimeTurnerAndVidshotKeysDropOnLoad() throws {
        let supportDirectory = makeSupportDirectory(label: "retired-keys")
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        func removedKey(_ parts: String...) -> String { parts.joined(separator: "_") }
        var raw: [String: Any] = [
            "openai_api_key": "sk-test-retired-keys",
            "openai_model": "gpt-6.1-sol",
            "anthropic_model": "claude-opus-5-5",
            "meeting_summary_backend": "anthropic",
            "meeting_auto_stop_enabled": true,
            "cohere_language": CohereTranscribeLanguage.german.rawValue,
            "custom_words": [["word": "Kubernetes", "replacement": "Kubernetes", "matching_threshold": 0.85]],
            "custom_meeting_templates": [["id": "t1", "name": "Brief", "prompt": "Summarize", "icon": "star"]],
            "recap_model_selection": ["backend": "gemma-mlx", "model": "gemma"],
        ]
        for key in [
            removedKey("time", "turner", "enabled"),
            removedKey("time", "turner", "pause_on_inactivity"),
            removedKey("time", "turner", "interval"),
            removedKey("time", "turner", "budget"),
            removedKey("time", "turner", "screenshot_retention"),
            removedKey("time", "turner", "history_retention"),
            removedKey("time", "turner", "excluded_apps"),
            removedKey("recap", "schedule"),
            removedKey("recap", "schedule_hour"),
            removedKey("recap", "include_meetings"),
            removedKey("recap", "include", "vidshots"),
            removedKey("feedback", "capture"),
            removedKey("feedback", "capture", "hotkey"),
            removedKey("feedback", "capture", "draw_modifier"),
        ] {
            raw[key] = key.hasSuffix("enabled") ? true : key.hasSuffix("interval") ? "10" : key.hasSuffix("budget") ? "10" : "fixture"
        }
        let configURL = supportDirectory.appendingPathComponent("config.json")
        try JSONSerialization.data(withJSONObject: raw).write(to: configURL)

        let store = makeTestConfigStore(supportDirectory: supportDirectory)
        let loaded = store.load()

        #expect(loaded.openAIModel == "gpt-6.1-sol")
        #expect(loaded.anthropicModel == "claude-opus-5-5")
        #expect(loaded.meetingSummaryBackend == "anthropic")
        #expect(loaded.meetingAutoStopEnabled)
        #expect(loaded.cohereLanguage == CohereTranscribeLanguage.german.rawValue)
        #expect(loaded.customWords.map(\.word) == ["Kubernetes"])
        #expect(loaded.customMeetingTemplates.map(\.name) == ["Brief"])
        #expect(loaded.openAIAPIKey == "sk-test-retired-keys")
        #expect(store.credentialStorageError == nil)

        let persisted = try #require(
            JSONSerialization.jsonObject(with: Data(contentsOf: configURL)) as? [String: Any]
        )
        for key in raw.keys {
            if key == "openai_api_key" || key == "custom_words" || key == "custom_meeting_templates" { continue }
            if key == "openai_model" || key == "anthropic_model" || key == "meeting_summary_backend" || key == "meeting_auto_stop_enabled" || key == "cohere_language" { continue }
            #expect(persisted[key] == nil, "removed key \(key) survived sanitization")
        }
        #expect(persisted["openai_model"] as? String == "gpt-6.1-sol")
        #expect(persisted["anthropic_model"] as? String == "claude-opus-5-5")
        #expect(persisted["meeting_summary_backend"] as? String == "anthropic")
        #expect(persisted["meeting_auto_stop_enabled"] as? Bool == true)
        #expect(persisted["openai_api_key"] == nil)
        let words = try #require(persisted["custom_words"] as? [[String: Any]])
        #expect(words.first?["word"] as? String == "Kubernetes")
        let templates = try #require(persisted["custom_meeting_templates"] as? [[String: Any]])
        #expect(templates.first?["name"] as? String == "Brief")
    }

    // MARK: UNREADABLE SETTINGS
    // Guards the lost settings: a decode error once read as a missing file, and the launch then saved
    // the defaults over everything the person had set.
    @Test("a settings file that does not decode is copied aside before the first save", arguments: [
        "{ \"user_name\": \"Robin\", }}", "", "[1, 2]",
    ])
    func unreadableFileIsKept(broken: String) throws {
        let folder = makeSupportDirectory(label: "unreadable")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let configURL = folder.appendingPathComponent("config.json")
        try Data(broken.utf8).write(to: configURL)

        let store = makeTestConfigStore(supportDirectory: folder)
        let config = store.load()
        #expect(try Data(contentsOf: configURL) == Data(broken.utf8), "reading alone changes nothing")
        #expect(store.setAsideConfig == nil)
        #expect(store.save(config))

        let kept = try #require(store.setAsideConfig)
        #expect(kept.loss == .wholeFile)
        #expect(kept.message.contains(kept.url.lastPathComponent))
        #expect(try Data(contentsOf: kept.url) == Data(broken.utf8))
        #expect(try FileManager.default.attributesOfItem(atPath: kept.url.path)[.posixPermissions] as? Int == 0o600)
        #expect(store.save(config))
        #expect(try copies(in: folder).count == 1)
    }

    @Test("a settings file whose bytes cannot be read moves aside instead of being replaced")
    func unreadableBytesMoveAside() throws {
        let folder = makeSupportDirectory(label: "locked")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let configURL = folder.appendingPathComponent("config.json")
        let bytes = Data(#"{"user_name":"Robin"}"#.utf8)
        try bytes.write(to: configURL)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: configURL.path)

        let store = makeTestConfigStore(supportDirectory: folder)
        #expect(store.save(store.load()))
        let kept = try #require(store.setAsideConfig)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: kept.url.path)
        #expect(try Data(contentsOf: kept.url) == bytes)
    }

    @Test("one bad entry leaves the rest of its list, and the file as it was is kept")
    func oneBadEntryKeepsTheList() throws {
        let folder = makeSupportDirectory(label: "entries")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let raw = """
        {"user_name":"Robin",
         "custom_words":[{"replacement":"no word"},{"word":"Kubernetes"}],
         "custom_meeting_templates":[{"id":"a","name":"No prompt"},{"id":"b","name":"Brief","prompt":"Short."}],
         "custom_transcript_cleanup_prompts":[{"id":"c"},{"id":"d","name":"Mine","prompt":"Tidy."}]}
        """
        try Data(raw.utf8).write(to: folder.appendingPathComponent("config.json"))

        let store = makeTestConfigStore(supportDirectory: folder)
        let config = store.load()
        #expect(config.userName == "Robin")
        #expect(config.customWords.map(\.word) == ["Kubernetes"])
        #expect(config.customMeetingTemplates.map(\.name) == ["Brief"])
        #expect(config.customTranscriptCleanupPrompts.map(\.name) == ["Mine"])
        #expect(store.save(config))
        let kept = try #require(store.setAsideConfig)
        #expect(kept.loss == .someEntries)
        #expect(try Data(contentsOf: kept.url) == Data(raw.utf8))
    }

    @Test("a readable or missing settings file leaves no copy behind")
    func readableFileLeavesNoCopy() throws {
        let folder = makeSupportDirectory(label: "readable")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = makeTestConfigStore(supportDirectory: folder)
        #expect(store.save(store.load()))
        let reopened = makeTestConfigStore(supportDirectory: folder)
        #expect(reopened.save(reopened.load()))
        #expect(store.setAsideConfig == nil && reopened.setAsideConfig == nil)
        #expect(try copies(in: folder).isEmpty)
    }

    private func copies(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasPrefix(SetAsideConfig.namePrefix) }
    }

    private func makeSupportDirectory(label: String) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(
            "transcriber-config-\(label)-\(UUID().uuidString)",
            isDirectory: true
        )
    }
}
