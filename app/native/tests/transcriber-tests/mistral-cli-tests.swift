// ───────────────────────────────────────────────────────────────
// MODULE: Mistral CLI Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp
@testable import TranscriberCLI

@Suite("Mistral on the command line")
struct MistralCLITests {
    private let answer = #"{"model":"m","text":"Hello. Hi.","language":"en","segments":[{"text":"Hello.","start":0,"end":1,"speaker_id":"speaker_1"},{"text":" Hi.","start":1,"end":2,"speaker_id":"speaker_2"}]}"#

    @Test("the hosted model needs a yes and a key before anything is sent")
    func guards() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-cli-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let audio = try MistralTestAudio.write(levels: [0.2], in: directory)
        let stub = StubMistralHTTP(json: answer)
        func run(consent: Bool, key: String, flag: Bool) async throws -> String {
            try await RoutingAudioTranscriber(mistral: MistralCLITranscriber(
                settings: { MistralCLISettings(apiKey: key, hasConsent: consent) }, allowsSending: flag,
                customWords: [CustomWord(word: "velmor", replacement: "Velmoor")],
                makeClient: { MistralTranscriptionClient(apiKey: $0, transport: stub) }
            )).transcribe(wavURL: audio, model: .voxtralSmall31, progress: { _ in }).text
        }
        await #expect(throws: CLIError.self) { _ = try await run(consent: false, key: mistralTestKey, flag: false) }
        await #expect(throws: CLIError.self) { _ = try await run(consent: true, key: "", flag: false) }
        #expect(stub.sent.isEmpty)
        #expect(try await run(consent: false, key: mistralTestKey, flag: true) == "speaker_1: Hello.\nspeaker_2: Hi.")
        #expect(stub.sent.count == 1)
        #expect(stub.sent[0].text.contains("name=\"context_bias\"\r\n\r\nVelmoor"))
    }

    @Test("Privacy mode in the app stops every send, with the reason the app gives")
    func privacyMode() async throws {
        let name = "mistral-cli-\(UUID().uuidString)"
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        let defaults = try #require(UserDefaults(suiteName: name))
        defer {
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: directory)
        }
        func load() -> MistralCLISettings {
            var settings = MistralCLISettings.load(from: directory, vault: TestCredentialVault(), appDefaults: defaults)
            settings.apiKey = mistralTestKey
            settings.hasConsent = true
            return settings
        }
        #expect(!load().isPrivateMode)
        try load().requirePrivacyModeOff()

        defaults.set(true, forKey: ContentPrivacy.preferenceKey)
        let audio = try MistralTestAudio.write(levels: [0.2], in: directory)
        let stub = StubMistralHTTP(json: answer)
        let transcriber = MistralCLITranscriber(settings: load, allowsSending: true,
                                                makeClient: { MistralTranscriptionClient(apiKey: $0, transport: stub) })
        do {
            _ = try await transcriber.transcribe(wavURL: audio, model: .voxtralSmall31, progress: { _ in })
            Issue.record("The audio was sent in Privacy mode")
        } catch let error as CLIError {
            #expect(String(describing: error).contains(MistralAccess.privateModeReason))
        }
        #expect(stub.sent.isEmpty)
    }

    @Test("the key comes from the vault, consent and languages from the settings")
    func settings() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-cli-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.mistralAPIKey = mistralTestKey
        config.mistralAudioConsent = true
        config.mistralLanguages = ["nl", "en"]
        makeTestConfigStore(supportDirectory: directory).save(config)
        let loaded = MistralCLISettings.load(from: directory, vault: TestCredentialVault.forDirectory(directory))
        #expect(loaded.apiKey == mistralTestKey && loaded.hasConsent && loaded.languages == ["nl", "en"])
        let empty = MistralCLISettings.load(from: directory.appendingPathComponent("none"), vault: TestCredentialVault())
        #expect(empty.apiKey.isEmpty && !empty.hasConsent)
    }

    /// A fixture app bundle with its own identifier and support folder name, made up for the test.
    /// No real preferences domain is written: the domains are only named, never read or written here.
    private func fixtureApp(root: URL, identifier: String, supportName: String) throws -> URL {
        let contents = root.appendingPathComponent("Fixture.app/Contents")
        let macOS = contents.appendingPathComponent("MacOS")
        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        let executable = macOS.appendingPathComponent("transcriber-cli")
        try Data().write(to: executable)
        let info = try PropertyListSerialization.data(fromPropertyList: [
            "CFBundleIdentifier": identifier,
            "CFBundleName": "Fixture",
            "CFBundleExecutable": "transcriber-cli",
            "CFBundlePackageType": "APPL",
            "TranscriberSupportDirectoryName": supportName,
        ], format: .xml, options: 0)
        try info.write(to: contents.appendingPathComponent("Info.plist"))
        return executable
    }

    @Test("the gate honors the domain of the app that contains the tool and fails closed outside one")
    func privacyGateHonorsTheContainingApp() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-gate-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let executable = try fixtureApp(root: root, identifier: "com.skilled.transcriber.fixture", supportName: "FixtureSupport")

        // The containing app's domain first, the production domain beside it.
        #expect(MistralCLISettings.privacyDomains(executable: executable)
            == ["com.skilled.transcriber.fixture", "com.skilled.transcriber"])
        #expect(TranscriberPaths.containingAppSupportDirectory(executable: executable)?.lastPathComponent == "FixtureSupport")

        // The production app honors its own domain alone.
        let productionRoot = root.appendingPathComponent("production")
        let production = try fixtureApp(root: productionRoot, identifier: "com.skilled.transcriber", supportName: "Skilled Transcriber")
        #expect(MistralCLISettings.privacyDomains(executable: production) == ["com.skilled.transcriber"])

        // A tool started through a symlink still resolves to the app that contains it.
        let link = root.appendingPathComponent("linked-transcriber-cli")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: executable)
        #expect(MistralCLISettings.privacyDomains(executable: link)
            == ["com.skilled.transcriber.fixture", "com.skilled.transcriber"])

        // A tool in no app bundle cannot read the app's choice, so the gate fails closed.
        let loose = root.appendingPathComponent("loose-transcriber-cli")
        #expect(MistralCLISettings.privacyDomains(executable: loose) == nil)
        #expect(MistralCLISettings.privacyModeOn(appDefaults: nil, executable: loose))
        #expect(TranscriberPaths.containingAppSupportDirectory(executable: loose) == nil)
    }

    @Test("the gate reads the flag from the suite it is given, the way the app writes it")
    func privacyGateReadsTheInjectedSuite() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-cli-gate-\(UUID().uuidString)")
        // The test host moves a plain domain name to a place of its own, but not a path. So both
        // ways of reading meet at the same file.
        let name = directory.path + "-preferences"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer {
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(atPath: name + ".plist")
            try? FileManager.default.removeItem(at: directory)
        }
        func load() -> MistralCLISettings {
            MistralCLISettings.load(from: directory, vault: TestCredentialVault(), appDefaults: defaults)
        }

        #expect(!load().isPrivateMode)
        #expect(!MistralCLISettings.flagIsOn(in: name))
        try load().requirePrivacyModeOff()

        // The app writes the flag with UserDefaults.standard in its own bundle domain.
        // The injected suite stands in for that domain here.
        defaults.set(true, forKey: ContentPrivacy.preferenceKey)
        #expect(load().isPrivateMode)
        // Read by its domain, as the packaged tool does.
        #expect(MistralCLISettings.flagIsOn(in: name))
        do {
            try load().requirePrivacyModeOff()
            Issue.record("The gate passed with Privacy mode on")
        } catch let error as CLIError {
            #expect(String(describing: error).contains(MistralAccess.privateModeReason))
        }

        // The default parameter fails closed when the host sits in no app bundle of this product.
        if TranscriberPaths.containingAppBundle() == nil {
            #expect(MistralCLISettings.load(from: directory, vault: TestCredentialVault()).isPrivateMode)
        }
    }

    @Test("the live check takes audio files and prints timing, speakers and text")
    func liveCheckReport() throws {
        let command = try MistralCheckCommand.parse(["a.wav", "b.m4a", "--realtime"])
        #expect(command.files == ["a.wav", "b.m4a"] && command.realtime)
        #expect(throws: (any Error).self) { try MistralCheckCommand.parse(["notes.txt"]) }
        let transcript = try JSONDecoder().decode(MistralTranscript.self, from: Data(answer.utf8))
        let report = MistralCheckReport.finished(file: "a.wav", audioSeconds: 2, elapsed: 1.26, transcript: transcript)
        for part in ["a.wav", "audio 2.0 s, answered in 1.3 s", "language en", "speaker_1, speaker_2", "speaker_2: Hi."] {
            #expect(report.contains(part), "missing \(part)")
        }
        #expect(MistralCheckReport.realtime(file: "a.wav", firstText: nil, elapsed: 2, text: "Hello.").contains("never"))
    }

    @Test("the realtime check streams a file through the app's own session")
    func realtimeCheck() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-cli-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let audio = try MistralTestAudio.write(levels: [0.2], seconds: 0.5, in: directory)
        let transport = StubMistralSockets(answersEnd: #"{"type":"transcription.done","text":"Streamed."}"#)
        let result = try await MistralRealtimeCheck.run(wavURL: audio, apiKey: mistralTestKey, languages: ["nl"],
                                                        transport: transport, pause: .zero)
        #expect(result.text == "Streamed.")
        #expect(transport.sockets[0].sent.filter { $0.contains("input_audio.append") }.count == 5)
    }
}
