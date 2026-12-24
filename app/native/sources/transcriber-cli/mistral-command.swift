// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Command
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import ArgumentParser
import Foundation
import Security
import TranscriberApp
import TranscriberCore

// MARK: - 2. KEY AND CONSENT
/// Reads what the app stored. The key is returned to the caller only, and never printed.
struct MistralCLISettings {
    var apiKey = ""
    var hasConsent = false
    var languages: [String] = []
    /// Whether Privacy mode is on in the app.
    var isPrivateMode = false

    private struct Stored: Decodable {
        var consent: Bool?
        var languages: [String]?
        enum CodingKeys: String, CodingKey {
            case consent = "mistral_audio_consent"
            case languages = "mistral_languages"
        }
    }

    /// The app keeps Privacy mode in its own preferences, not in those of this tool.
    static func load(from supportDirectory: URL, vault: CredentialVault? = nil,
                     appDefaults: UserDefaults? = nil) -> MistralCLISettings {
        var settings = MistralCLISettings()
        settings.isPrivateMode = privacyModeOn(appDefaults: appDefaults)
        let vault = vault ?? KeychainCredentialVault(supportDirectory: supportDirectory)
        if let data = try? vault.read(ConfigCredentials.account),
           let secrets = try? JSONDecoder().decode(ConfigCredentials.self, from: data) {
            settings.apiKey = secrets.mistral
        }
        if let data = try? Data(contentsOf: supportDirectory.appendingPathComponent("config.json")),
           let stored = try? JSONDecoder().decode(Stored.self, from: data) {
            settings.hasConsent = stored.consent ?? false
            settings.languages = stored.languages ?? []
        }
        return settings
    }

    /// Privacy mode counts as on when the app that contains this tool says so or the production
    /// domain says so, so a send never leaves while the app the person is looking at shows the
    /// mode on. An injected suite stands in for those domains in a test. A tool that sits in no
    /// app bundle cannot read the app's choice, so it fails closed and counts the mode as on.
    static func privacyModeOn(appDefaults: UserDefaults?, executable: URL? = Bundle.main.executableURL) -> Bool {
        if let appDefaults { return appDefaults.bool(forKey: ContentPrivacy.preferenceKey) }
        guard let domains = privacyDomains(executable: executable) else { return true }
        return domains.contains { flagIsOn(in: $0) }
    }

    /// `UserDefaults(suiteName:)` answers nil for the bundle identifier of the running process, and a
    /// tool inside the app carries the app's identifier, so the flag is read by its domain here.
    static func flagIsOn(in domain: String) -> Bool {
        CFPreferencesAppSynchronize(domain as CFString)
        return CFPreferencesGetAppBooleanValue(ContentPrivacy.preferenceKey as CFString, domain as CFString, nil)
    }

    /// The preference domains whose Privacy mode flag the gate honors: the app that contains this
    /// tool, and the production domain beside it. Nil when the tool sits in no app bundle of this
    /// product, so the gate cannot read the app's choice.
    static func privacyDomains(executable: URL? = Bundle.main.executableURL) -> [String]? {
        guard let identifier = TranscriberPaths.containingAppBundle(executable: executable)?.bundleIdentifier else {
            return nil
        }
        return identifier == "com.skilled.transcriber" ? [identifier] : [identifier, "com.skilled.transcriber"]
    }

    /// The rule in front of every send. The flag and the stored yes do not lift it.
    func requirePrivacyModeOff() throws {
        guard isPrivateMode else { return }
        throw CLIError.invalidInput(MistralAccess.privateModeReason,
                                    fix: "Turn Privacy mode off in the app, or choose a local --model.")
    }

    /// The item a person can add by hand for the live check, before the app holds a key.
    static let standaloneService = "mistral-api-key"

    static func standaloneKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: standaloneService,
            kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return "" }
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - 3. HOSTED TRANSCRIBER

/// The folder the Mistral gate reads its key, consent and languages from.
/// An explicit --db-path, --support-dir or environment choice wins.
/// Without one, the folder of the app that contains this tool, so a bundled command reads what
/// that app stored rather than what another installation left behind.
/// The keychain service of the vault derives from this folder, so the key comes
/// from the same app too.
extension CLIContext {
    var mistralSettingsDirectory: URL {
        guard supportDirectoryIsDefault,
              let appDirectory = TranscriberPaths.containingAppSupportDirectory() else {
            return supportDirectory
        }
        return appDirectory
    }
}

/// `transcribe --model voxtral-small-3.1`. It sends the file to Mistral, so it needs the yes the
/// app asked for, or the flag that says it here.
struct MistralCLITranscriber: AudioTranscribing {
    var settings: () -> MistralCLISettings = { MistralCLISettings() }
    var allowsSending = false
    /// The words of `--dictionary`, sent along so names come out spelled right.
    var customWords: [CustomWord] = []
    var makeClient: (String) -> MistralTranscriptionClient = { MistralTranscriptionClient(apiKey: $0) }

    func transcribe(wavURL: URL, model _: TranscribeModel, progress: @escaping (String) -> Void) async throws -> HeadlessTranscription {
        let settings = settings()
        try settings.requirePrivacyModeOff()
        guard settings.hasConsent || allowsSending else {
            throw CLIError.invalidInput("\(MistralTranscription.fileModelLabel) sends the audio file to Mistral.",
                                        fix: "Repeat with --send-audio-to-mistral to agree, or choose a local --model.")
        }
        guard !settings.apiKey.isEmpty else {
            throw CLIError.invalidInput("Mistral is not connected.",
                                        fix: "Paste a key in Settings → Dictation, and repeat.")
        }
        MistralWorkDirectory.removeStale()
        let relay = ProgressRelay(progress)
        do {
            let transcript = try await makeClient(settings.apiKey).transcribe(
                fileURL: wavURL,
                options: MistralTranscriptionOptions(language: .resolve(settings.languages),
                                                     biasTerms: customWords.map(\.targetWord), diarize: true)
            ) { relay.report($0) }
            let lines = transcript.speakerLines
            return HeadlessTranscription(text: lines.isEmpty ? transcript.text : lines.joined(separator: "\n"),
                                         durationSeconds: nil)
        } catch let error as MistralTranscriptionError {
            throw CLIError.invalidInput(error.localizedDescription, fix: "Choose a local --model to transcribe on this Mac.")
        }
    }

    /// The progress closure of a command line tool only writes to standard error, so handing it
    /// to the client's callback is safe although its type does not say so.
    private final class ProgressRelay: @unchecked Sendable {
        private let progress: (String) -> Void
        init(_ progress: @escaping (String) -> Void) { self.progress = progress }

        func report(_ value: MistralTranscriptionProgress) {
            switch value {
            case .sending(let share): progress("sending audio to Mistral, \(Int(share * 100))%")
            case .transcribing: progress("Mistral is transcribing")
            case .waitingToRetry(let seconds): progress("Mistral is busy, trying again in \(Int(seconds.rounded(.up))) s")
            }
        }
    }
}

// MARK: - 4. LIVE CHECK
/// A check against the real service, run by hand and never by the gate.
struct MistralCheckCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "mistral-check",
        abstract: "Send audio files to Mistral with the stored key and print timing, speakers and text. Costs money on the account."
    )

    @OptionGroup var global: GlobalOptions
    @Argument(help: "Audio files to send: mp3, mp4, m4a or wav.") var files: [String]
    @Flag(name: .long, help: "Also stream each file to the realtime model at the speed it was spoken.") var realtime = false

    mutating func validate() throws {
        guard !files.isEmpty else { throw ValidationError("Pass at least one audio file.") }
        for file in files where !TranscriberAudioFilePreparer.isSupportedFileURL(URL(fileURLWithPath: file)) {
            throw ValidationError("Unsupported audio file extension. Supported extensions: mp3, mp4, m4a, wav.")
        }
    }

    func run() async throws {
        let settings = MistralCLISettings.load(from: CLIContext(options: global).mistralSettingsDirectory)
        try settings.requirePrivacyModeOff()
        let key = settings.apiKey.isEmpty ? MistralCLISettings.standaloneKey() : settings.apiKey
        guard !key.isEmpty else {
            throw CLIError.invalidInput("No Mistral key was found.",
                                        fix: "Paste one in Settings → Dictation, or add a Keychain password with the service \(MistralCLISettings.standaloneService).")
        }
        MistralWorkDirectory.removeStale()
        for file in files {
            let url = URL(fileURLWithPath: file).standardizedFileURL
            guard FileManager.default.fileExists(atPath: url.path) else {
                throw CLIError.notFound("Audio file does not exist: \(url.path)", fix: "Pass a local audio file path.")
            }
            try await check(url, key: key, languages: settings.languages)
        }
    }

    private func check(_ url: URL, key: String, languages: [String]) async throws {
        let prepared = try await TranscriberAudioFilePreparer().prepareAudio(sourceURL: url)
        defer { if prepared.deleteWhenDone { try? FileManager.default.removeItem(at: prepared.wavURL) } }
        do {
            let started = Date()
            let transcript = try await MistralTranscriptionClient(apiKey: key).transcribe(
                fileURL: prepared.wavURL,
                options: MistralTranscriptionOptions(language: .resolve(languages), biasTerms: [], diarize: true)
            ) { _ in }
            print(MistralCheckReport.finished(file: url.lastPathComponent, audioSeconds: prepared.durationSeconds,
                                              elapsed: Date().timeIntervalSince(started), transcript: transcript))
            guard realtime else { return }
            let result = try await MistralRealtimeCheck.run(wavURL: prepared.wavURL, apiKey: key, languages: languages)
            print(MistralCheckReport.realtime(file: url.lastPathComponent, firstText: result.firstTextSeconds,
                                              elapsed: result.elapsedSeconds, text: result.text))
        } catch let error as MistralTranscriptionError {
            throw CLIError.invalidInput(error.localizedDescription)
        }
    }
}

/// The printed report, apart from the network so its shape can be tested.
enum MistralCheckReport {
    static func finished(file: String, audioSeconds: TimeInterval, elapsed: TimeInterval, transcript: MistralTranscript) -> String {
        let speakers = Set(transcript.segments.compactMap(\.speakerID)).sorted()
        let lines = transcript.segments.map { segment in
            String(format: "[%07.2f-%07.2f] ", segment.start, segment.end)
                + "\(segment.speakerID ?? "no speaker"): \(segment.text.trimmingCharacters(in: .whitespacesAndNewlines))"
        }
        return ([
            "== \(file) · \(MistralTranscription.fileModel)",
            String(format: "audio %.1f s, answered in %.1f s", audioSeconds, elapsed),
            "language \(transcript.language ?? "not given"), speakers \(speakers.isEmpty ? "none" : speakers.joined(separator: ", "))",
        ] + (lines.isEmpty ? [transcript.text] : lines)).joined(separator: "\n")
    }

    static func realtime(file: String, firstText: TimeInterval?, elapsed: TimeInterval, text: String) -> String {
        let first = firstText.map { String(format: "%.2f s", $0) } ?? "never"
        return "== \(file) · \(MistralTranscription.realtimeModel)\nfirst text after \(first), finished in "
            + String(format: "%.1f s\n", elapsed) + text
    }
}
