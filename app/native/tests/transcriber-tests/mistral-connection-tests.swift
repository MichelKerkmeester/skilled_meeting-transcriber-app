// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Connection Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The way from a pasted key to a chosen model, with the in-memory vault and a scripted service.
import AppKit
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Connecting Mistral", .serialized)
@MainActor
struct MistralConnectionTests {
    private struct Fixture {
        let controller: TranscriberController
        let vault: TestCredentialVault
        let stub: StubMistralHTTP
        let directory: URL

        var file: String {
            (try? String(contentsOf: directory.appendingPathComponent("config.json"), encoding: .utf8)) ?? ""
        }

        var storedKey: String? {
            guard let data = try? vault.read(ConfigCredentials.account) else { return nil }
            return (try? JSONDecoder().decode(ConfigCredentials.self, from: data))?.mistral
        }
    }

    private func fixture(connected: Bool = false, consent: Bool = false,
                         answers: [Result<MistralHTTPResponse, Error>] = []) throws -> Fixture {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-connect-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: directory)
        var config = AppConfig()
        config.mistralAPIKey = connected ? mistralTestKey : ""
        config.mistralAudioConsent = consent
        configStore.save(config)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore, downloadedBackendOptions: { [.parakeetMultilingual] }
        )
        let stub = StubMistralHTTP(answers)
        controller.meetingModels.makeClient = { MistralTranscriptionClient(apiKey: $0, transport: stub, sleep: { _ in }) }
        return Fixture(controller: controller, vault: TestCredentialVault.forDirectory(directory), stub: stub,
                       directory: directory)
    }

    private let models = StubMistralHTTP.status(200, body: #"{"data":[]}"#)

    private func menuValue(_ controller: TranscriberController, _ id: String) -> String? {
        controller.settingsDefinitions().first { $0.id == id }?.read(controller.config)
    }

    // MARK: COPY
    @Test("a use that is off reads in lower case inside its sentence and a model keeps its capitals")
    func useDetailCapitals() {
        let off = MistralUseStatus(use: .live, isOn: false, current: MeetingLiveModel.off.label)
        #expect(MistralSettingsCopy.useDetail(off) == "Now off. Switch on for \(MistralSettingsCopy.useModel(.live)).")
        let model = MistralUseStatus(use: .final, isOn: false, current: "Apple Speech")
        #expect(MistralSettingsCopy.useDetail(model) == "Now Apple Speech. Switch on for \(MistralSettingsCopy.useModel(.final)).")
    }

    // MARK: CONNECT
    @Test("Connect saves a pasted key in the vault only and tests it at once")
    func connect() async throws {
        let f = try fixture(answers: [models])
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.connectMistral("  \(mistralTestKey)\n")
        #expect(c.config.mistralAPIKey == mistralTestKey && f.storedKey == mistralTestKey)
        #expect(!f.file.contains(mistralTestKey))
        #expect(c.appState.meetingModels.connection == .testing)
        #expect(await eventually { c.appState.meetingModels.connection == .connected })
        #expect(f.stub.sent.map(\.url) == [MistralTranscription.modelsURL])
    }

    @Test("a refused save says why, keeps the typed key and sends nothing, then saves on the next try")
    func refusedSave() async throws {
        let f = try fixture(answers: [models])
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        f.vault.failWrites = true
        c.connectMistral(mistralTestKey)
        let reason = CredentialVaultError.unavailable.localizedDescription
        #expect(c.appState.meetingModels.connection == .failed(MistralSettingsCopy.keyNotSaved(reason)))
        #expect(c.appState.meetingModels.unsavedMistralKey == mistralTestKey)
        #expect(c.config.mistralAPIKey.isEmpty && f.storedKey == nil && f.stub.sent.isEmpty)

        f.vault.failWrites = false
        c.connectMistral(mistralTestKey)
        #expect(f.storedKey == mistralTestKey && c.appState.meetingModels.unsavedMistralKey.isEmpty)
        #expect(await eventually { c.appState.meetingModels.connection == .connected })
    }

    @Test("clearing a key that could not replace the saved one keeps the saved one")
    func clearingUnsaved() throws {
        let f = try fixture(connected: true)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        f.vault.failWrites = true
        #expect(!c.setMistralAPIKey("synthetic-key-1111"))
        #expect(c.config.mistralAPIKey == mistralTestKey)
        #expect(c.setMistralAPIKey(""))
        #expect(c.config.mistralAPIKey == mistralTestKey && f.storedKey == mistralTestKey)
        #expect(c.appState.meetingModels.unsavedMistralKey.isEmpty && c.appState.meetingModels.connection == .idle)
    }

    @Test("leaving the field saves a pasted key without testing it")
    func leaving() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        #expect(f.controller.setMistralAPIKey(mistralTestKey))
        #expect(f.storedKey == mistralTestKey && f.stub.sent.isEmpty)
        #expect(f.controller.appState.meetingModels.connection == .idle)
    }

    @Test("a key the Keychain keeps after Remove is told")
    func refusedRemoval() throws {
        let f = try fixture(connected: true)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        f.vault.failDeletes = true
        f.controller.removeMistralConnection()
        let reason = CredentialVaultError.unavailable.localizedDescription
        #expect(f.controller.appState.meetingModels.connection == .failed(MistralSettingsCopy.keyNotRemoved(reason)))
    }

    @Test("a vault that refuses keys still lets every other setting reach the file")
    func otherSettingsSave() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-store-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = TestCredentialVault()
        vault.failWrites = true
        let store = ConfigStore(supportDirectory: directory, vault: vault)
        var config = AppConfig()
        config.mistralAPIKey = mistralTestKey
        config.mistralLanguages = ["nl"]
        #expect(!store.save(config))
        #expect(store.credentialFailure != nil && store.credentialStorageError != nil)
        let data = try Data(contentsOf: store.configPath())
        #expect(try JSONDecoder().decode(AppConfig.self, from: data).mistralLanguages == ["nl"])
        #expect(!String(decoding: data, as: UTF8.self).contains(mistralTestKey))
    }

    // MARK: FAILED TEST
    @Test("a failed test names its reason and keeps the saved key", arguments: [
        (401, MistralTranscriptionError.refusedKey),
        (402, MistralTranscriptionError.billing(detail: nil)),
    ])
    func refused(status: Int, error: MistralTranscriptionError) async throws {
        let f = try fixture(answers: [StubMistralHTTP.status(status)])
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.connectMistral(mistralTestKey)
        #expect(await eventually { c.appState.meetingModels.connection == .failed(error.localizedDescription) })
        #expect(f.storedKey == mistralTestKey)
    }

    @Test("no network is told as offline")
    func offline() async throws {
        let f = try fixture(answers: [.failure(URLError(.notConnectedToInternet))])
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.connectMistral(mistralTestKey)
        let expected = MistralConnectionState.failed(MistralTranscriptionError.offline.localizedDescription)
        #expect(await eventually { c.appState.meetingModels.connection == expected })
    }

    @Test("a check without an answer ends with that reason")
    func noAnswer() async throws {
        let f = try fixture(answers: [models])
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.meetingModels.connectionCheckLimit = .milliseconds(50)
        f.stub.whileSending = { try await Task.sleep(for: .seconds(600)) }
        c.connectMistral(mistralTestKey)
        let expected = MistralConnectionState.failed(MistralTranscriptionError.timedOut.localizedDescription)
        #expect(await eventually { c.appState.meetingModels.connection == expected })
    }

    // MARK: CONSENT
    @Test("the first switch asks once, a second one waits with it, and the yes applies both")
    func consentThenApplied() throws {
        let f = try fixture(connected: true)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.setMistralUse(live: true)
        c.setMistralUse(final: true)
        #expect(c.appState.meetingModels.consentSettingID == MistralUse.live.consentID)
        #expect(c.appState.meetingModels.usesAwaitingConsent == [.live, .final])
        #expect(!c.config.usesMistral(.live) && !c.config.usesMistral(.final), "nothing changes before the yes")
        c.confirmHostedSetting()
        #expect(c.config.usesMistral(.live) && c.config.usesMistral(.final) && c.config.mistralAudioConsent)
        #expect(c.appState.meetingModels.consentSettingID == nil && c.appState.meetingModels.usesAwaitingConsent.isEmpty)
        c.setMistralUse(dictation: true)
        #expect(c.selectedDictationProvider == .mistral && c.appState.meetingModels.consentSettingID == nil)
    }

    @Test("a no leaves every use where it was")
    func consentDeclined() throws {
        let f = try fixture(connected: true)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.setMistralUse(dictation: true)
        c.declineHostedSetting()
        #expect(c.selectedDictationProvider == .local && !c.config.mistralAudioConsent)
        c.setMistralUse(final: true)
        c.confirmHostedSetting()
        #expect(c.config.usesMistral(.final) && !c.config.usesMistral(.dictation))
    }

    @Test("a pick on this Mac in the menu takes the open question with it")
    func localPickDropsQuestion() async throws {
        let f = try fixture(connected: true)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let live = try #require(c.settingsDefinitions().first { $0.id == "live_transcript" })
        try await live.apply(MeetingLiveCaptionBackend.mistralRealtime.rawValue)
        #expect(c.appState.meetingModels.consentSettingID == MistralUse.live.settingID)
        try await live.apply("off")
        #expect(c.appState.meetingModels.consentSettingID == nil)
    }

    // MARK: THE THREE USES
    @Test("each use turns Mistral on and off by itself, and the Settings menu agrees", arguments: MistralUse.allCases)
    func eachUse(use: MistralUse) throws {
        let f = try fixture(connected: true, consent: true)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let hosted: String
        switch use {
        case .dictation: hosted = DictationProvider.mistral.rawValue
        case .live: hosted = MeetingLiveCaptionBackend.mistralRealtime.rawValue
        case .final: hosted = MeetingFinalModel.mistralID
        }
        func set(_ isOn: Bool) {
            switch use {
            case .dictation: c.setMistralUse(dictation: isOn)
            case .live: c.setMistralUse(live: isOn)
            case .final: c.setMistralUse(final: isOn)
            }
        }
        set(true)
        #expect(MistralUse.allCases.filter(c.config.usesMistral) == [use])
        #expect(menuValue(c, use.settingID) == hosted)
        set(false)
        // Going back to this Mac schedules a model load. A hosted provider drops it, so no test fetches one.
        if use == .dictation { c.selectDictationProvider(.openAI) }
        #expect(!c.config.usesMistral(use))
        #expect(menuValue(c, use.settingID) != hosted)
    }

    // MARK: PRIVACY MODE
    @Test("Privacy mode saves a key without sending and turns nothing on")
    func privacy() throws {
        let f = try fixture(consent: true)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.appState.privateMode = true
        c.connectMistral(mistralTestKey)
        #expect(f.storedKey == mistralTestKey && f.stub.sent.isEmpty)
        #expect(c.appState.meetingModels.connection == .idle)
        c.setMistralUse(dictation: true, live: true, final: true)
        #expect(MistralUse.allCases.filter(c.config.usesMistral).isEmpty)
        #expect(c.appState.meetingModels.consentSettingID == nil)
    }

    // MARK: WHAT THE ROWS SHOW
    @Test("each row names the model its use has now")
    func rows() {
        var config = AppConfig()
        config.enableLiveStreamingPartials = false
        func rows() -> [MistralUseStatus] {
            MistralUseStatus.all(config: config, dictationModel: "Local dictation", meetingModel: "Local meetings")
        }
        #expect(rows().map(\.current) == ["Local dictation", MeetingLiveModel.off.label, "Local meetings"])
        #expect(rows().allSatisfy { !$0.isOn })
        config.dictationProvider = DictationProvider.mistral.rawValue
        config.meetingFinalHostedModel = MeetingFinalModel.mistralID
        config.enableLiveStreamingPartials = true
        config.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.mistralRealtime.rawValue
        #expect(rows().allSatisfy { $0.isOn })
        #expect(rows().map(\.current) == [MistralTranscription.realtimeModelLabel, MistralTranscription.realtimeModelLabel,
                                          MistralTranscription.fileModelLabel])
    }

    // MARK: THE KEY FIELD
    @Test("the key field reports every keystroke and Return connects only while it holds text")
    func keyField() {
        var drafts: [String] = []
        var submits = 0
        var commits: [String] = []
        let coordinator = PastableTextField.Coordinator(
            text: "", commitsOnEndEditing: true, showsFullValueOnHover: false, onBeginEditing: nil,
            onChange: { commits.append($0) })
        coordinator.onDraft = { drafts.append($0) }
        coordinator.onSubmit = { submits += 1 }
        let field = EditableNSSecureTextField()
        let editor = NSTextView()
        let insertNewline = #selector(NSResponder.insertNewline(_:))
        coordinator.controlTextDidBeginEditing(Notification(name: NSControl.textDidBeginEditingNotification, object: field))
        #expect(!coordinator.control(field, textView: editor, doCommandBy: insertNewline))
        field.stringValue = mistralTestKey
        editor.string = mistralTestKey
        coordinator.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: field))
        #expect(drafts == [mistralTestKey] && commits.isEmpty)
        #expect(coordinator.control(field, textView: editor, doCommandBy: insertNewline))
        #expect(submits == 1)
        coordinator.controlTextDidEndEditing(Notification(name: NSControl.textDidEndEditingNotification, object: field))
        #expect(commits == [mistralTestKey])
    }
}
