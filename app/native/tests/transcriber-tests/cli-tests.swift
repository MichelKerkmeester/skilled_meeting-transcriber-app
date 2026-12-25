// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber CLI Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
import TranscriberCore
@testable import TranscriberCLI
@testable import TranscriberApp

@Suite("TranscriberCLI", .serialized)
struct TranscriberCLITests {
    @Test("summary output preference defaults off and round-trips into CLI configuration")
    func summaryOutputPreference() throws {
        for json in ["{}", #"{"meeting_summary_max_output_tokens":0}"#, #"{"meeting_summary_max_output_tokens":-1}"#] {
            let app = try JSONDecoder().decode(AppConfig.self, from: Data(json.utf8))
            let cli = try JSONDecoder().decode(CLISummaryConfig.self, from: Data(json.utf8))
            #expect(app.meetingSummaryMaxOutputTokens == nil)
            #expect(cli.meetingSummaryMaxOutputTokens == nil)
        }
        var app = AppConfig()
        app.meetingSummaryMaxOutputTokens = 20_000
        let data = try JSONEncoder().encode(app)
        #expect(try JSONDecoder().decode(AppConfig.self, from: data).meetingSummaryMaxOutputTokens == 20_000)
        #expect(try JSONDecoder().decode(CLISummaryConfig.self, from: data).meetingSummaryMaxOutputTokens == 20_000)
    }

    @Test("every printed example keeps a folder name with a space in one argument")
    func examplesSurviveTheShell() throws {
        for command in TranscriberCLI.specPayload().commands {
            for example in command.examples where example.contains("Skilled") {
                let shell = Process()
                let output = Pipe()
                shell.executableURL = URL(fileURLWithPath: "/bin/sh")
                shell.arguments = ["-c", "printf '%s\\n' " + example]
                shell.standardOutput = output
                try shell.run()
                let words = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).split(separator: "\n")
                shell.waitUntilExit()
                #expect(words.contains { $0.contains("Skilled Transcriber") }, "\(example)")
                #expect(!words.contains { $0.hasPrefix("Transcriber") }, "\(example)")
            }
        }
    }

    @Test("spec exposes the agent-facing command set")
    func specPayloadIncludesCommands() {
        let payload = TranscriberCLI.specPayload()
        let names = Set(payload.commands.map(\.name))

        #expect(names.contains("spec"))
        #expect(names.contains("info"))
        #expect(names.contains("transcribe"))
        #expect(names.contains("meetings list"))
        #expect(names.contains("meetings get"))
        #expect(names.contains("meetings update-notes"))
        #expect(names.contains("meetings repair-transcript"))
        #expect(names.contains("dictations list"))
        #expect(names.contains("dictations get"))
        for command in [
            "speakers people", "speakers show", "speakers assign", "speakers rename", "speakers clear",
            "speakers accept", "speakers reject", "speakers review run", "speakers review list",
            "speakers review show", "speakers review accept", "speakers review reject", "speakers review undo",
        ] {
            #expect(names.contains(command), "CLI spec does not list \(command)")
        }
        let reviewSpec = payload.commands.first { $0.name == "speakers review run" }
        #expect(reviewSpec?.usage.contains("--allow-download") == true)
        #expect(reviewSpec?.usage.contains("--dry-run") == true)

        let transcribeSpec = payload.commands.first { $0.name == "transcribe" }
        #expect(transcribeSpec?.usage.contains("nemotron35") == true)
        #expect(transcribeSpec?.usage.contains("--dictionary") == true)
        for model in TranscribeModel.allCases {
            #expect(
                transcribeSpec?.usage.contains(model.rawValue) == true,
                "CLI spec does not advertise \(model.rawValue)"
            )
        }
    }

    @Test("The transcribe abstract names the hosted Mistral model, as the spec summary does")
    func transcribeAbstractNamesHostedModel() {
        let abstract = TranscribeCommand.configuration.abstract ?? ""
        #expect(abstract.contains("bundled local ASR models"))
        #expect(abstract.contains("or with voxtral-small-3.1 at Mistral"))
        let summary = TranscriberCLI.specPayload().commands.first { $0.name == "transcribe" }?.summary ?? ""
        #expect(summary.contains("or with voxtral-small-3.1 at Mistral"))
    }

    @Test("the spec summaries name the Privacy mode refusal of the Mistral commands")
    func specSummariesNamePrivacyModeRefusal() {
        let commands = TranscriberCLI.specPayload().commands
        for name in ["transcribe", "mistral-check"] {
            let summary = commands.first { $0.name == name }?.summary ?? ""
            #expect(summary.contains("Privacy mode"), "\(name) spec summary omits Privacy mode")
            #expect(summary.contains(MistralAccess.privateModeReason), "\(name) spec summary omits the refusal reason")
            #expect(summary.contains("Turn Privacy mode off in the app, or choose a local --model."), "\(name) spec summary omits the refusal fix")
        }
        let transcribe = commands.first { $0.name == "transcribe" }?.summary ?? ""
        #expect(transcribe.contains("--send-audio-to-mistral does not lift"))
    }

    @Test("the people query and signals bundle help state what each option searches")
    func peopleQueryAndSignalsBundleHelpDescribeScope() {
        let people = SpeakersPeopleCommand.helpMessage()
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        #expect(people.contains("Only people whose name or email holds a word that starts with these letters."))
        let signals = MeetingsSignalsCommand.helpMessage()
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        #expect(signals.contains("Bundle identifier to probe; when omitted, all processes are sampled and any browser meeting window reports a match."))
    }

    @Test("every app transcription model has a CLI choice and matching model identity")
    func appModelCatalogParity() throws {
        let existing: [TranscribeModel: BackendOption] = [
            .parakeetV3: .parakeetMultilingual, .parakeetV2: .parakeetEnglish,
            .parakeetRedux: .parakeetRedux, .phonon25: .phonon25,
            .parakeetUnified: .parakeetUnified, .senseVoice: .senseVoiceSmall,
            .qwen3Asr: .qwen3Asr, .nemotron35: .nemotron35Multilingual,
            .whisperTiny: .whisperTiny, .whisperTinyEnglish: .whisperTinyEnglish,
            .whisperSmall: .whisperSmall, .whisperSmallEnglish: .whisperSmallEnglish,
            .whisperMediumEnglish: .whisperMediumEnglish, .whisperLargeTurbo: .whisperLargeTurbo,
        ]
        let native = TranscribeModel.allCases.compactMap(\.nativeModel)
        let appModelIDs = Set(BackendOption.catalog(appleSpeechAvailable: true).all.map(\.model))
        let cliModelIDs = Set(existing.values.map(\.model) + native.map(\.modelID))
        #expect(cliModelIDs == appModelIDs, "App/CLI transcription catalogs have drifted")
        // EOU is a meeting-caption helper and the hosted Mistral model has no download, so both
        // are advertised in addition to the model cards.
        #expect(existing.count + native.count + 2 == TranscribeModel.allCases.count)
        #expect(Set(native) == Set(NativeFileTranscriptionModel.allCases))
        for model in TranscribeModel.allCases {
            let parsed = try TranscribeCommand.parse(["recording.wav", "--model", model.rawValue])
            #expect(parsed.model == model)
            #expect(TranscribeCommand.helpMessage().contains(model.rawValue))
        }
    }

    @Test("native CLI routing preserves model identity, audio URL, progress and raw text")
    func nativeModelRouting() async throws {
        let wavURL = URL(fileURLWithPath: "/tmp/native-model-routing.wav")
        for native in NativeFileTranscriptionModel.allCases {
            let model = try #require(TranscribeModel(rawValue: native.rawValue))
            var called = false
            var messages: [String] = []
            let adapter = NativeModelsCLITranscriber(transcribeFile: { url, selected, progress in
                #expect(url == wavURL)
                #expect(selected == native)
                called = true
                progress("ready")
                return "Raw transcription for \(selected.rawValue)"
            })
            let router = RoutingAudioTranscriber(native: adapter)
            let result = try await router.transcribe(wavURL: wavURL, model: model, progress: { messages.append($0) })
            #expect(called)
            #expect(messages == ["ready"])
            #expect(result.text == "Raw transcription for \(native.rawValue)")
            // Pipeline uses decoded file duration.
            #expect(result.durationSeconds == nil)
            #expect(model.asrModelVersion == nil)
            #expect(model.whisperKitModelName == nil)
        }
    }

    @Test("native CLI adapter propagates cancellation and rejects non-native models")
    func nativeAdapterErrors() async throws {
        let adapter = NativeModelsCLITranscriber(transcribeFile: { _, _, _ in throw CancellationError() })
        await #expect(throws: CancellationError.self) {
            try await adapter.transcribe(wavURL: URL(fileURLWithPath: "/tmp/audio.wav"), model: .appleSpeech, progress: { _ in })
        }
        await #expect(throws: CLIError.self) {
            try await adapter.transcribe(wavURL: URL(fileURLWithPath: "/tmp/audio.wav"), model: .parakeetV3, progress: { _ in })
        }
    }

    @Test("native CLI availability errors are actionable while unrelated runtime errors pass through")
    func nativeAvailabilityErrors() async throws {
        let url = URL(fileURLWithPath: "/tmp/audio.wav")
        let reason = "Apple Speech requires macOS 26 and compatible Apple hardware."
        let unavailable = NativeModelsCLITranscriber(transcribeFile: { _, _, _ in
            throw NativeFileTranscriptionError.unavailable(reason)
        })
        do {
            _ = try await unavailable.transcribe(wavURL: url, model: .appleSpeech, progress: { _ in })
            Issue.record("Expected a platform availability error")
        } catch let error as CLIError {
            #expect(error.exitCode == 4)
            #expect(error.errorBody.code == "invalid_input")
            #expect(error.errorBody.message == reason)
            #expect(error.errorBody.fix?.contains("compatible Mac") == true)
        }
        let failure = NativeModelsCLITranscriber(transcribeFile: { _, _, _ in
            throw NSError(domain: "ModelInference", code: 17)
        })
        do {
            _ = try await failure.transcribe(wavURL: url, model: .cohere, progress: { _ in })
            Issue.record("Expected the original inference error")
        } catch {
            #expect((error as NSError).domain == "ModelInference")
            #expect((error as NSError).code == 17)
        }
    }

    @Test("cancelled native file requests stop before file access or model preparation")
    func cancelledNativeFileRequest() async {
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await NativeFileTranscriber.transcribe(
                wavURL: URL(fileURLWithPath: "/nonexistent/audio.wav"), model: .appleSpeech,
                progress: { _ in Issue.record("Cancelled request must not prepare models") }
            )
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test("Gemma CLI replay supplies bounded PCM16 windows and removes temporary conversions", arguments: [1, 31])
    func gemmaReplayPCM16(seconds: Int) async throws {
        let source = FileManager.default.temporaryDirectory.appendingPathComponent("cli-gemma-\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: source) }
        try CLIWavWriter.writeWAV(samples: (0..<(seconds * 16_000)).map {
            Float(sin(Double($0) * 2 * .pi * 200 / 16_000) * 0.25)
        }, to: source)
        let probe = NativeReplayProbe()
        _ = try await NativeFileTranscriber.transcribeGemmaRecording(wavURL: source) { url in
            // The real Gemma parser rejects the Float32 replay output without
            // the adapter conversion; this exercises that exact file contract.
            let wav = try WavReader.readFloatMonoWAV(from: url)
            #expect(wav.sampleRate == 16_000)
            #expect(!wav.samples.isEmpty && wav.samples.count <= 80_000)
            #expect(wav.samples.contains { abs($0) > 0.2 })
            let index = await probe.record(url)
            return "window \(index)"
        }
        let urls = await probe.urls
        #expect(urls.count == (seconds == 1 ? 1 : 7))
        #expect(urls.allSatisfy { !FileManager.default.fileExists(atPath: $0.path) })
    }

    @Test("Gemma CLI replay removes its PCM16 conversion when inference fails")
    func gemmaReplayFailureCleanup() async throws {
        let source = FileManager.default.temporaryDirectory.appendingPathComponent("cli-gemma-failure-\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: source) }
        try CLIWavWriter.writeWAV(samples: Array(repeating: 0.2, count: 16_000), to: source)
        let probe = NativeReplayProbe()
        await #expect(throws: CancellationError.self) {
            try await NativeFileTranscriber.transcribeGemmaRecording(wavURL: source) { url in
                _ = await probe.record(url)
                throw CancellationError()
            }
        }
        let urls = await probe.urls
        #expect(urls.count == 1)
        #expect(urls.allSatisfy { !FileManager.default.fileExists(atPath: $0.path) })
    }

    @Test("silent Cohere input never reaches inference or saves a meeting")
    func cohereSilenceGuard() async throws {
        let fixture = try TranscribeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try CLIWavWriter.writeWAV(samples: Array(repeating: 0, count: 16_000), to: fixture.wavURL)
        var postedChange = false
        let native = NativeModelsCLITranscriber(transcribeFile: { url, model, _ in
            #expect(model == .cohere)
            return try await NativeFileTranscriber.transcribeCohereRecording(wavURL: url, speechDetected: { candidate in
                let samples = try WavReader.readFloatMonoWAV(from: candidate).samples
                #expect(samples.allSatisfy { $0 == 0 })
                return false
            }, infer: { _ in
                Issue.record("Silent input must never prepare Cohere or invoke inference")
                return "Invented speech"
            })
        })
        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 1),
            transcriber: RoutingAudioTranscriber(native: native),
            dataChangePoster: { postedChange = true }
        )
        await #expect(throws: CLIError.self) {
            try await pipeline.run(request: .init(sourceURL: fixture.sourceURL,
                model: .cohere, title: nil, summarize: false, saveMeeting: true), context: fixture.context)
        }
        #expect(!postedChange)
        #expect(!FileManager.default.fileExists(atPath: fixture.context.databaseURL.path))
    }

    @Test("Cohere speech guard permits speech and propagates detection failures")
    func cohereSpeechGuardErrors() async throws {
        let url = URL(fileURLWithPath: "/tmp/audio.wav")
        let text = try await NativeFileTranscriber.transcribeCohereRecording(wavURL: url,
            speechDetected: { _ in true }, infer: { candidate in
                #expect(candidate == url)
                return "Spoken words"
            })
        #expect(text == "Spoken words")
        do {
            _ = try await NativeFileTranscriber.transcribeCohereRecording(wavURL: url,
                speechDetected: { _ in throw NSError(domain: "VAD", code: 12) }, infer: { _ in
                    Issue.record("Detection failure must not permit inference")
                    return "Invented speech"
                })
            Issue.record("Expected speech detection failure")
        } catch {
            #expect((error as NSError).domain == "VAD")
        }
    }

    @Test("real Cohere speech detector rejects silence without loading ASR weights",
          .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_APPLE_SPEECH_FIXTURE_DIR"] != nil))
    func cohereSilenceIntegration() async throws {
        try requireLastingModelHome()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cohere-silence-\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        try CLIWavWriter.writeWAV(samples: Array(repeating: 0, count: 16_000), to: url)
        let text = try await NativeFileTranscriber.transcribeCohereRecording(wavURL: url) { _ in
            Issue.record("Real silent input must not reach Cohere inference")
            return "Invented speech"
        }
        #expect(text.isEmpty)
    }

    @Test("native file models share the app's OS compatibility rules")
    func nativeModelCompatibility() {
        let mac14 = OperatingSystemVersion(majorVersion: 14, minorVersion: 2, patchVersion: 0)
        let mac15 = OperatingSystemVersion(majorVersion: 15, minorVersion: 0, patchVersion: 0)
        let mac26 = OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
        for model in NativeFileTranscriptionModel.allCases {
            let macOS14NativeModels: [NativeFileTranscriptionModel] = [.medASR, .graniteSpeech41, .voxtralMini]
            #expect((model.unavailabilityReason(currentOSVersion: mac14) == nil) == macOS14NativeModels.contains(model))
            #expect((model.unavailabilityReason(currentOSVersion: mac15) == nil) == (model != .appleSpeech))
            #expect(model.unavailabilityReason(currentOSVersion: mac26) == nil)
        }
    }

    @Test("Apple Speech transcribes WAV and M4A through the CLI pipeline",
          .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_APPLE_SPEECH_FIXTURE_DIR"] != nil))
    func appleSpeechFileIntegration() async throws {
        let root = URL(fileURLWithPath: try #require(ProcessInfo.processInfo.environment["TRANSCRIBER_APPLE_SPEECH_FIXTURE_DIR"]))
        for name in ["speech.wav", "speech.m4a"] {
            let pipeline = TranscriberAudioTranscriptionPipeline()
            let result = try await pipeline.run(request: .init(
                sourceURL: root.appendingPathComponent(name), model: .appleSpeech,
                title: nil, summarize: false, saveMeeting: false
            ), context: CLIContext(dbPath: root.appendingPathComponent("unused.db").path, supportDir: root.path))
            #expect(!result.transcript.isEmpty)
            #expect(result.durationSeconds > 0)
            #expect(result.model == .appleSpeech)
            #expect(result.savedMeetingID == nil)
            let json = try #require(JSONSerialization.jsonObject(with: encodedJSON(TranscribeJSONPayload(result))) as? [String: Any])
            #expect(json["model"] as? String == "apple-speech")
            #expect(json["transcript"] as? String == result.transcript)
        }
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("unused.db").path))
    }

    @Test("explicit db path overrides support directory resolution")
    func cliContextUsesExplicitDatabasePath() {
        let context = CLIContext(
            dbPath: "/tmp/custom-transcriber.db",
            supportDir: "/tmp/ignored-support"
        )

        #expect(context.databaseURL.path == "/tmp/custom-transcriber.db")
        #expect(context.supportDirectory.path == "/tmp/ignored-support")
    }

    @Test("explicit support dir resolves the default db name inside it")
    func cliContextUsesExplicitSupportDirectory() {
        let context = CLIContext(
            dbPath: nil,
            supportDir: "/tmp/transcriber-support"
        )

        #expect(context.supportDirectory.path == "/tmp/transcriber-support")
        #expect(context.databaseURL.path == "/tmp/transcriber-support/transcriber.db")
    }

    @Test("CLI config loads a stored OpenRouter selection as the supported default")
    func summaryConfigMigratesOpenRouterSelection() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-cli-openrouter-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data(
            #"{"meeting_summary_backend":"openrouter","openrouter_model":"openai/gpt-oss-120b:free","openai_model":"gpt-6.1-sol"}"#.utf8
        ).write(to: root.appendingPathComponent("config.json"))
        let config = CLISummaryConfig.load(from: root, vault: TestCredentialVault(), appBundleURL: nil)
        #expect(config.meetingSummaryBackend == "chatgpt")
        #expect(config.openAIModel == "gpt-6.1-sol")
    }

    @Test("CLI reads provider keys after the app sanitizes its config")
    func cliReadsMigratedProviderCredentials() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-cli-credentials-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = TestCredentialVault()
        let store = ConfigStore(supportDirectory: directory, vault: vault)
        var app = AppConfig()
        app.openAIAPIKey = "synthetic-openai"; app.anthropicAPIKey = "synthetic-anthropic"
        app.customLLMAPIKey = "synthetic-custom"
        app.customLLMAPIKeyCommand = "synthetic-credential-command"
        app.customLLMHeaders = [.init(name: "X-Synthetic-Auth", value: "synthetic-header")]
        #expect(store.save(app))
        let file = try Data(contentsOf: store.configPath())
        #expect(!String(decoding: file, as: UTF8.self).contains("synthetic-openai"))
        let loaded = CLISummaryConfig.load(from: directory, vault: vault)
        #expect(loaded.openAIAPIKey == app.openAIAPIKey)
        #expect(loaded.anthropicAPIKey == app.anthropicAPIKey)
        #expect(loaded.customLLMAPIKey == app.customLLMAPIKey)
        #expect(loaded.customLLMAPIKeyCommand == app.customLLMAPIKeyCommand)
        #expect(loaded.customLLMHeaders.map(\.value) == app.customLLMHeaders.map(\.value))
    }

    @Test("CLI reads the app's dedicated Anthropic settings")
    func cliAnthropicConfiguration() throws {
        let data = Data(#"{"meeting_summary_backend":"anthropic","anthropic_api_key":"test-key","anthropic_workspace_id":"wrkspc_test","anthropic_model":"claude-opus-5-5"}"#.utf8)
        let config = try JSONDecoder().decode(CLISummaryConfig.self, from: data)
        #expect(config.meetingSummaryBackend == "anthropic")
        #expect(config.anthropicAPIKey == "test-key")
        #expect(config.anthropicWorkspaceID == "wrkspc_test")
        #expect(config.anthropicModel == "claude-opus-5-5")
    }

    @Test("unsupported summary errors name the normalized backend")
    func unsupportedSummaryErrorNamesBackend() async {
        let cases = ["gemma_mlx": "gemma_mlx", " Mystery ": "mystery", " ": "chatgpt"]
        for (configured, normalized) in cases {
            var config = CLISummaryConfig()
            config.meetingSummaryBackend = configured
            do {
                _ = try await CLISummaryClient.summarize(transcript: "Transcript", title: "Test", config: config)
                Issue.record("An unsupported backend must be refused")
            } catch let error as CLISummaryError {
                guard case .unavailable(let message) = error else {
                    Issue.record("Expected an unavailable backend, got \(error)")
                    continue
                }
                #expect(message == "The configured \(normalized) summary backend is unavailable in headless CLI mode. Select Claude Code, OpenAI, Anthropic, Ollama, LM Studio, or Custom LLM in Skilled Transcriber settings for `transcriber-cli transcribe --summarize`.")
            } catch {
                Issue.record("Expected a summary error, got \(error)")
            }
        }
    }

    @Test("CLI summary config decodes app-generated custom LLM settings")
    func cliSummaryConfigDecodesAppGeneratedSettings() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-summary-config-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        var appConfig = AppConfig()
        appConfig.meetingSummaryBackend = MeetingSummaryBackendOption.customLLM.backend
        appConfig.customLLMURL = "https://gateway.example.com/v1"
        appConfig.customLLMAPIKey = "static-key"
        appConfig.customLLMAPIKeyCommand = "/usr/local/bin/credential-helper"
        appConfig.customLLMHeaders = [
            CustomLLMRequestHeader(name: "source", value: "Skilled Transcriber"),
        ]
        appConfig.customLLMModel = "custom-model"
        appConfig.customLLMFormat = CustomLLMFormat.anthropic.rawValue

        let data = try JSONEncoder().encode(appConfig)
        try data.write(to: directory.appendingPathComponent("config.json"))

        let cliConfig = CLISummaryConfig.load(from: directory, vault: TestCredentialVault())
        #expect(cliConfig.meetingSummaryBackend == "custom_llm")
        #expect(cliConfig.customLLMURL == "https://gateway.example.com/v1")
        #expect(cliConfig.customLLMAPIKey == "static-key")
        #expect(cliConfig.customLLMAPIKeyCommand == "/usr/local/bin/credential-helper")
        #expect(cliConfig.customLLMHeaders.map(\.name) == ["source"])
        #expect(cliConfig.customLLMHeaders.map(\.value) == ["Skilled Transcriber"])
        #expect(cliConfig.customLLMModel == "custom-model")
        #expect(cliConfig.customLLMFormat == "anthropic")
    }

    @Test("migration runs before a read so a legacy database gains new columns")
    func migrationWarningsUpgradesLegacyDatabase() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-migrate-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        // A meetings table shaped like an older Transcriber release, predating
        // visual_context (mirrors makeLegacyStore in DictationStoreTests).
        let dbURL = dir.appendingPathComponent("transcriber.db")
        var db: OpaquePointer?
        #expect(sqlite3_open(dbURL.path, &db) == SQLITE_OK)
        let legacySQL = """
        CREATE TABLE meetings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            calendar_event_id TEXT,
            start_time TEXT NOT NULL,
            end_time TEXT,
            duration_seconds REAL,
            raw_transcript TEXT,
            formatted_notes TEXT,
            mic_audio_path TEXT,
            system_audio_path TEXT,
            word_count INTEGER NOT NULL DEFAULT 0,
            source TEXT NOT NULL DEFAULT 'meeting',
            created_at TEXT DEFAULT (datetime('now'))
        );
        """
        #expect(sqlite3_exec(db, legacySQL, nil, nil, nil) == SQLITE_OK)
        sqlite3_close(db)

        let context = CLIContext(dbPath: dbURL.path, supportDir: nil)
        #expect(migrationWarnings(context).isEmpty)
        // The read would fail with "no such column" without the migration above.
        #expect(try context.store.recentMeetings(limit: 1).isEmpty)
    }

    @Test("a failed migration is reported as a warning instead of thrown")
    func migrationWarningsReportsFailure() {
        // A directory in place of the database file: opening it fails, so the
        // migration cannot run and must surface as a warning, not a crash.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-unwritable-\(UUID().uuidString)")
        let dbURL = dir.appendingPathComponent("transcriber.db")
        try? FileManager.default.createDirectory(at: dbURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let warnings = migrationWarnings(CLIContext(dbPath: dbURL.path, supportDir: nil))
        #expect(warnings.count == 1)
        #expect(warnings.first?.contains("Schema migration failed") == true)
    }

    @Test("a read that fails after a failed migration explains the stale schema")
    func withMigrationAttachesMigrationFailureToReadError() {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-enrich-\(UUID().uuidString)")
        let dbURL = dir.appendingPathComponent("transcriber.db")
        try? FileManager.default.createDirectory(at: dbURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let context = CLIContext(dbPath: dbURL.path, supportDir: nil)
        #expect(throws: CLIError.self) {
            try withMigration(context) { try context.store.recentMeetings(limit: 1) }
        }
        do {
            _ = try withMigration(context) { try context.store.recentMeetings(limit: 1) }
        } catch let error as CLIError {
            #expect(error.errorBody.code == "database_error")
            #expect(error.errorBody.fix?.contains("Schema migration failed") == true)
        } catch {
            Issue.record("expected a CLIError, got \(error)")
        }
    }

    @Test("a refusal inside a read keeps its own code and message when the migration failed")
    func withMigrationKeepsACLIError() {
        let context = CLIContext(dbPath: FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-cli-refusal-\(UUID().uuidString).db").path, supportDir: nil)
        do {
            _ = try withMigration(context, migrate: { _ in ["Schema migration failed: database is locked."] }) { () throws -> Int in
                throw CLIError.notFound("No meeting exists with id 404.", fix: "Run `transcriber-cli meetings list` to find a valid ID.")
            }
            Issue.record("the refusal was swallowed")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "not_found")
            #expect(error.exitCode == 3)
            #expect(error.errorBody.message == "No meeting exists with id 404.")
            #expect(error.errorBody.fix == "Run `transcriber-cli meetings list` to find a valid ID.")
        } catch {
            Issue.record("expected a CLIError, got \(error)")
        }
    }

    @Test("a store failure a reader already wrapped still names the failed migration as its fix")
    func withMigrationBlamesTheSchemaForAWrappedStoreFailure() {
        let context = CLIContext(dbPath: FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-cli-wrapped-\(UUID().uuidString).db").path, supportDir: nil)
        let warning = "Schema migration failed: database is locked."
        for (thrown, fix) in [
            (CLIError.databaseError("no such table: synthetic"), warning),
            (CLIError.databaseError("no such table: synthetic", fix: "A fix of its own."), "A fix of its own."),
        ] {
            do {
                _ = try withMigration(context, migrate: { _ in [warning] }) { () throws -> Int in throw thrown }
                Issue.record("the failure was swallowed")
            } catch let error as CLIError {
                #expect(error.errorBody.code == "database_error")
                #expect(error.errorBody.message == "no such table: synthetic")
                #expect(error.errorBody.fix == fix)
            } catch {
                Issue.record("expected a CLIError, got \(error)")
            }
        }
    }

    @Test("a successful read still reports a migration warning")
    func withMigrationKeepsWarningOnSuccessfulRead() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-passthrough-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let context = CLIContext(dbPath: dir.appendingPathComponent("transcriber.db").path, supportDir: nil)
        // A migration can fail against a schema that is already current (a busy
        // database while the app writes), where the read still succeeds. The
        // warning is the only signal the caller gets, so it must survive.
        try context.store.migrateIfNeeded()
        let (rows, warnings) = try withMigration(context, migrate: { _ in ["Schema migration failed: database is locked."] }) {
            try context.store.recentMeetings(limit: 5)
        }
        #expect(rows.isEmpty)
        #expect(warnings == ["Schema migration failed: database is locked."])
    }

    @Test("a read with no migration trouble reports no warnings")
    func withMigrationReportsNoWarningsOnCleanMigration() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-clean-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let context = CLIContext(dbPath: dir.appendingPathComponent("transcriber.db").path, supportDir: nil)
        let (rows, warnings) = try withMigration(context) { try context.store.recentMeetings(limit: 5) }
        #expect(rows.isEmpty)
        #expect(warnings.isEmpty)
    }

    @Test("meeting payloads expose applied template metadata")
    func meetingPayloadIncludesTemplateMetadata() {
        let record = MeetingRecord(
            id: 42,
            title: "Weekly Sync",
            startTime: "2026-03-22T10:00:00Z",
            durationSeconds: 1800,
            rawTranscript: "Transcript",
            formattedNotes: "## Summary",
            wordCount: 120,
            folderID: nil,
            selectedTemplateID: "weekly-team-meeting",
            selectedTemplateName: "Weekly Team Meeting",
            selectedTemplateKind: .builtin,
            selectedTemplatePrompt: "## Weekly Overview"
        )

        let listRow = MeetingListRow(record)
        let detailPayload = MeetingDetailPayload(record)

        #expect(listRow.selectedTemplateID == "weekly-team-meeting")
        #expect(listRow.selectedTemplateName == "Weekly Team Meeting")
        #expect(listRow.selectedTemplateKind == "builtin")
        #expect(detailPayload.selectedTemplatePrompt == "## Weekly Overview")
    }

    @Test("dictation CLI payloads do not expose local target app metadata")
    func dictationPayloadExcludesTargetAppMetadata() throws {
        let record = DictationRecord(
            id: 7,
            timestamp: "2026-08-16T10:00:00Z",
            durationSeconds: 2,
            rawText: "Hello Notes",
            appContext: "cleanup context",
            wordCount: 2,
            targetAppName: "Notes",
            targetAppBundleID: "com.apple.Notes"
        )

        for payload in [
            try JSONEncoder().encode(DictationListRow(record)),
            try JSONEncoder().encode(DictationDetailPayload(record)),
        ] {
            let object = try #require(JSONSerialization.jsonObject(with: payload) as? [String: Any])
            #expect(object["targetAppName"] == nil)
            #expect(object["targetAppBundleID"] == nil)
            #expect(object["target_app_name"] == nil)
            #expect(object["target_app_bundle_id"] == nil)
        }
    }

    @Test("transcribe validation rejects unsupported file extensions")
    func transcribeRejectsUnsupportedExtension() {
        #expect(throws: Error.self) {
            _ = try TranscribeCommand.parse(["recording.aiff"])
        }
    }

    @Test("transcribe enums accept documented model and format values")
    func transcribeEnumsAcceptDocumentedValues() {
        #expect(TranscribeModel(argument: "parakeet-v3") == .parakeetV3)
        #expect(TranscribeModel(argument: "parakeet-v2") == .parakeetV2)
        #expect(TranscribeModel(argument: "parakeet-redux") == .parakeetRedux)
        #expect(TranscribeModel.parakeetRedux.asrModelVersion == .redux)
        #expect(TranscribeModel(argument: "phonon-2.5") == .phonon25)
        #expect(TranscribeModel.phonon25.asrModelVersion == .v3)
        #expect(TranscribeModel.phonon25.whisperKitModelName == nil)
        #expect(TranscribeModel.parakeetRedux.whisperKitModelName == nil)
        #expect(TranscribeModel(argument: "parakeet-eou-320ms") == .parakeetEou320ms)
        #expect(TranscribeModel(argument: "sensevoice") == .senseVoice)
        #expect(TranscribeModel(argument: "qwen3-asr") == .qwen3Asr)
        #expect(TranscribeModel(argument: "nemotron35") == .nemotron35)
        #expect(TranscribeModel(argument: "whisper-tiny") == .whisperTiny)
        #expect(TranscribeModel(argument: "whisper-tiny-english") == .whisperTinyEnglish)
        #expect(TranscribeModel(argument: "whisper-small") == .whisperSmall)
        #expect(TranscribeModel(argument: "whisper-small-english") == .whisperSmallEnglish)
        #expect(TranscribeModel(argument: "whisper-medium-english") == .whisperMediumEnglish)
        #expect(TranscribeModel(argument: "whisper-large-turbo") == .whisperLargeTurbo)
        #expect(TranscribeModel.nemotron35.asrModelVersion == nil)
        #expect(TranscribeModel.whisperTiny.whisperKitModelName == "tiny")
        #expect(TranscribeModel.whisperTinyEnglish.whisperKitModelName == "tiny.en")
        #expect(TranscribeModel.whisperSmall.whisperKitModelName == "small")
        #expect(TranscribeModel.whisperSmallEnglish.whisperKitModelName == "small.en")
        #expect(TranscribeModel.whisperMediumEnglish.whisperKitModelName == "medium.en")
        #expect(TranscribeModel.whisperLargeTurbo.whisperKitModelName == "large-v3-v20240930_626MB")
        #expect(TranscribeModel(argument: "whisper-medium") == nil)
        #expect(TranscribeModel(argument: "canary-qwen") == nil)
        #expect(TranscribeOutputFormat(argument: "text") == .text)
        #expect(TranscribeOutputFormat(argument: "json") == .json)
        #expect(TranscribeOutputFormat(argument: "markdown") == .markdown)
        #expect(TranscribeOutputFormat(argument: "xml") == nil)
    }

    @Test("--dictionary parses into the request")
    func dictionaryOptionParses() throws {
        let command = try TranscribeCommand.parse(["recording.wav", "--dictionary", "/tmp/dictionary.json"])
        #expect(command.dictionary == "/tmp/dictionary.json")
    }

    @Test("loadCustomWords accepts a plain JSON array")
    func loadCustomWordsAcceptsPlainArray() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-dictionary-\(UUID().uuidString).json")
        try Data("""
        [{"word": "museli", "replacement": "Skilled Transcriber", "matching_threshold": 0.85}]
        """.utf8).write(to: url)

        let words = try TranscriberAudioTranscriptionPipeline.loadCustomWords(from: url)
        #expect(words.count == 1)
        #expect(words[0].word == "museli")
        #expect(words[0].targetWord == "Skilled Transcriber")
    }

    @Test("loadCustomWords accepts a config.json-shaped object")
    func loadCustomWordsAcceptsConfigShape() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-dictionary-\(UUID().uuidString).json")
        try Data("""
        {"custom_words": [{"word": "kubernete", "replacement": "Kubernetes"}], "other_config_key": true}
        """.utf8).write(to: url)

        let words = try TranscriberAudioTranscriptionPipeline.loadCustomWords(from: url)
        #expect(words.count == 1)
        #expect(words[0].targetWord == "Kubernetes")
    }

    @Test("loadCustomWords rejects a missing file")
    func loadCustomWordsRejectsMissingFile() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("does-not-exist-\(UUID().uuidString).json")
        #expect(throws: Error.self) {
            _ = try TranscriberAudioTranscriptionPipeline.loadCustomWords(from: url)
        }
    }

    @Test("loadCustomWords distinguishes unreadable paths from missing files")
    func loadCustomWordsRejectsUnreadablePath() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-dictionary-directory-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)

        do {
            _ = try TranscriberAudioTranscriptionPipeline.loadCustomWords(from: url)
            Issue.record("Expected reading a directory as a dictionary to fail")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "invalid_input")
            #expect(error.errorBody.message.contains("Could not read dictionary file"))
        }
    }

    @Test("pipeline validates the dictionary before transcription")
    func pipelineValidatesDictionaryBeforeTranscription() async throws {
        let fixture = try TranscribeFixture()
        let missingDictionaryURL = fixture.directory.appendingPathComponent("missing-dictionary.json")
        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 3),
            transcriber: FailingTranscriber(),
            summarizer: SuccessfulSummarizer(notes: "should not run"),
            dataChangePoster: {}
        )

        do {
            _ = try await pipeline.run(
                request: TranscriberAudioTranscriptionRequest(
                    sourceURL: fixture.sourceURL,
                    model: .parakeetV3,
                    title: "Fail Fast Demo",
                    summarize: false,
                    saveMeeting: false,
                    dictionaryURL: missingDictionaryURL
                ),
                context: fixture.context
            )
            Issue.record("Expected the missing dictionary to fail before transcription")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "not_found")
        }
    }

    @Test("pipeline applies the dictionary to the transcript")
    func pipelineAppliesDictionary() async throws {
        let fixture = try TranscribeFixture()
        let dictionaryURL = fixture.directory.appendingPathComponent("dictionary.json")
        try Data("""
        [{"word": "museli", "replacement": "Skilled Transcriber"}]
        """.utf8).write(to: dictionaryURL)

        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 3),
            transcriber: FakeTranscriber(text: "I love museli"),
            summarizer: SuccessfulSummarizer(notes: "unused"),
            dataChangePoster: {}
        )

        let result = try await pipeline.run(
            request: TranscriberAudioTranscriptionRequest(
                sourceURL: fixture.sourceURL,
                model: .parakeetV3,
                title: "Dictionary Demo",
                summarize: false,
                saveMeeting: false,
                dictionaryURL: dictionaryURL
            ),
            context: fixture.context
        )

        #expect(result.transcript == "I love Skilled Transcriber")
    }

    @Test("pipeline rejects a dictionary that removes the entire transcript")
    func pipelineRejectsDictionaryEmptiedTranscript() async throws {
        let fixture = try TranscribeFixture()
        let dictionaryURL = fixture.directory.appendingPathComponent("empty-dictionary.json")
        try Data("""
        [{"word": "hello", "replacement": ""}]
        """.utf8).write(to: dictionaryURL)

        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 3),
            transcriber: FakeTranscriber(text: "hello"),
            summarizer: SuccessfulSummarizer(notes: "should not run"),
            dataChangePoster: {}
        )

        do {
            _ = try await pipeline.run(
                request: TranscriberAudioTranscriptionRequest(
                    sourceURL: fixture.sourceURL,
                    model: .parakeetV3,
                    title: "Empty Dictionary Demo",
                    summarize: true,
                    saveMeeting: true,
                    dictionaryURL: dictionaryURL
                ),
                context: fixture.context
            )
            Issue.record("Expected the post-dictionary empty transcript to be rejected")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "invalid_input")
            #expect(error.errorBody.message.contains("No speech remains"))
        }
    }

    @Test("pipeline rejects a dictionary that leaves only punctuation")
    func pipelineRejectsDictionaryPunctuationOnlyTranscript() async throws {
        let fixture = try TranscribeFixture()
        let dictionaryURL = fixture.directory.appendingPathComponent("punctuation-dictionary.json")
        try Data("""
        [{"word": "hello", "replacement": ""}]
        """.utf8).write(to: dictionaryURL)

        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 3),
            transcriber: FakeTranscriber(text: "hello!"),
            summarizer: SuccessfulSummarizer(notes: "should not run"),
            dataChangePoster: {}
        )

        do {
            _ = try await pipeline.run(
                request: TranscriberAudioTranscriptionRequest(
                    sourceURL: fixture.sourceURL,
                    model: .parakeetV3,
                    title: "Punctuation Dictionary Demo",
                    summarize: true,
                    saveMeeting: true,
                    dictionaryURL: dictionaryURL
                ),
                context: fixture.context
            )
            Issue.record("Expected a punctuation-only post-dictionary transcript to be rejected")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "invalid_input")
            #expect(error.errorBody.message.contains("No speech remains"))
        }
    }

    @Test("transcribe text output is transcript only")
    func transcribeTextOutputIsTranscriptOnly() throws {
        let result = TranscriberAudioTranscriptionResult(
            title: "Demo",
            transcript: "hello from Skilled Transcriber",
            summary: nil,
            durationSeconds: 2,
            wordCount: 3,
            model: .parakeetV3,
            warnings: [],
            savedMeetingID: nil
        )

        #expect(result.textOutput == "hello from Skilled Transcriber\n")
    }

    @Test("transcribe markdown output includes title summary and transcript")
    func transcribeMarkdownOutputIncludesSections() throws {
        let result = TranscriberAudioTranscriptionResult(
            title: "Demo",
            transcript: "hello from Skilled Transcriber",
            summary: "## Summary\n\n- Done",
            durationSeconds: 2,
            wordCount: 3,
            model: .parakeetV3,
            warnings: [],
            savedMeetingID: nil
        )

        #expect(result.markdownOutput == """
        # Demo

        ## Summary

        - Done

        ## Raw Transcript

        hello from Skilled Transcriber
        """)
    }

    @Test("transcribe json payload follows CLI envelope")
    func transcribeJSONPayloadUsesEnvelope() throws {
        let payload = TranscribeJSONPayload(
            TranscriberAudioTranscriptionResult(
                title: "Demo",
                transcript: "hello from Skilled Transcriber",
                summary: "## Summary\n\n- Done",
                durationSeconds: 4,
                wordCount: 3,
                model: .parakeetV2,
                warnings: ["summary warning"],
                savedMeetingID: 12
            )
        )
        let envelope = SuccessEnvelope(
            command: "transcriber-cli transcribe",
            data: payload,
            meta: MetaBody(schemaVersion: 1, generatedAt: "2026-07-08T00:00:00Z", dbPath: "/tmp/transcriber.db", warnings: ["summary warning"])
        )
        let data = try encodedJSON(envelope)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["ok"] as? Bool == true)
        #expect(json["command"] as? String == "transcriber-cli transcribe")
        let payloadData = try #require(json["data"] as? [String: Any])
        #expect(payloadData["transcript"] as? String == "hello from Skilled Transcriber")
        #expect(payloadData["model"] as? String == "parakeet-v2")
        #expect(payloadData["savedMeetingID"] as? Int == 12)
        #expect(payloadData["summary"] as? String == "## Summary\n\n- Done")

        let nilPayload = TranscribeJSONPayload(
            TranscriberAudioTranscriptionResult(
                title: "No Summary",
                transcript: "raw only",
                summary: nil,
                durationSeconds: 2,
                wordCount: 2,
                model: .parakeetV3,
                warnings: [],
                savedMeetingID: nil
            )
        )
        let nilData = try encodedJSON(nilPayload)
        let nilJSON = try #require(JSONSerialization.jsonObject(with: nilData) as? [String: Any])
        #expect(nilJSON.keys.contains("summary"))
        #expect(nilJSON["summary"] is NSNull)
        #expect(nilJSON.keys.contains("savedMeetingID"))
        #expect(nilJSON["savedMeetingID"] is NSNull)
    }

    /// The path was tried only after the whole transcription, and the text was then shown nowhere.
    @Test("an output that cannot be written is refused at the start, and its text is never lost")
    func outputPathIsCheckedFirst() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("cli-output-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("notes.txt")
        try Data("notes".utf8).write(to: file)

        #expect(throws: CLIError.self) { try checkWritable(directory, option: "--output") }
        #expect(throws: CLIError.self) { try checkWritable(file.appendingPathComponent("a.txt"), option: "--output") }
        #expect(throws: CLIError.self) { try checkWritable(URL(fileURLWithPath: "/dev/null/a.txt"), option: "--output") }
        try checkWritable(file, option: "--output")
        try checkWritable(directory.appendingPathComponent("new/folder/a.txt"), option: "--output")
        #expect(!FileManager.default.fileExists(atPath: directory.appendingPathComponent("new").path))

        var shown: [String] = []
        var rescued: [String] = []
        func send(_ text: String, to url: URL?) throws {
            try deliver(text, to: url, output: { shown.append($0) }, rescue: { rescued.append($0) })
        }
        #expect(throws: CLIError.self) { try send("an hour of text", to: directory) }
        #expect(rescued == ["an hour of text"])
        #expect(shown.isEmpty)
        try send("text", to: file)
        #expect(try String(contentsOf: file, encoding: .utf8) == "text")
        try send("result", to: nil)
        #expect(shown == ["result"])
        #expect(rescued.count == 1)
    }

    @Test("a library that cannot be opened is refused before the transcription")
    func unusableLibraryIsRefusedFirst() async throws {
        let fixture = try TranscribeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try Data("this is no database, only a text of some length".utf8).write(to: fixture.context.databaseURL)
        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 3),
            transcriber: FailingTranscriber(),
            summarizer: FailingSummarizer(),
            dataChangePoster: {}
        )
        do {
            _ = try await pipeline.run(request: .init(
                sourceURL: fixture.sourceURL, model: .parakeetV3, title: nil, summarize: false, saveMeeting: true
            ), context: fixture.context)
            Issue.record("Expected the library to be refused")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "database_unavailable")
        }
    }

    /// The library was fine at the start and broken when the text was there. The error ended the run and
    /// the text of the whole transcription with it.
    @Test("a failed save keeps the text, warns and leaves no audio copy behind")
    func failedSaveKeepsTranscript() async throws {
        let fixture = try TranscribeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let databaseURL = fixture.context.databaseURL
        var posted = false
        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 3),
            transcriber: LibraryBreakingTranscriber(text: "important transcript", databaseURL: databaseURL),
            summarizer: FailingSummarizer(),
            dataChangePoster: { posted = true }
        )
        let result = try await pipeline.run(request: .init(
            sourceURL: fixture.sourceURL, model: .parakeetV3, title: "Failure", summarize: false, saveMeeting: true
        ), context: fixture.context)
        #expect(result.transcript == "important transcript")
        #expect(result.savedMeetingID == nil)
        #expect(result.warnings.contains { $0.contains("not in the library") })
        #expect(!posted)
        let copies = try FileManager.default.contentsOfDirectory(
            atPath: fixture.directory.appendingPathComponent("meeting-recordings").path
        )
        #expect(copies.isEmpty)
    }

    @Test("transcribe summary failure keeps transcript with warning")
    func transcribeSummaryFailureKeepsTranscript() async throws {
        let fixture = try TranscribeFixture()
        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 3),
            transcriber: FakeTranscriber(text: "important transcript"),
            summarizer: FailingSummarizer(),
            dataChangePoster: {}
        )

        let result = try await pipeline.run(
            request: TranscriberAudioTranscriptionRequest(
                sourceURL: fixture.sourceURL,
                model: .parakeetV3,
                title: "Failure Demo",
                summarize: true,
                saveMeeting: false
            ),
            context: fixture.context
        )

        #expect(result.transcript == "important transcript")
        #expect(result.summary == nil)
        #expect(result.warnings.count == 1)
        #expect(result.warnings[0].contains("Summary failed"))
    }

    @Test("transcribe save meeting inserts audio import and posts data change")
    func transcribeSaveMeetingInsertsAudioImport() async throws {
        let fixture = try TranscribeFixture()
        var posted = 0
        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 5),
            transcriber: FakeTranscriber(text: "save this imported meeting"),
            summarizer: SuccessfulSummarizer(notes: "## Summary\n\n- Saved"),
            dataChangePoster: { posted += 1 }
        )

        let result = try await pipeline.run(
            request: TranscriberAudioTranscriptionRequest(
                sourceURL: fixture.sourceURL,
                model: .parakeetV3,
                title: "Saved Import",
                summarize: true,
                saveMeeting: true
            ),
            context: fixture.context
        )

        let id = try #require(result.savedMeetingID)
        let meeting = try #require(try fixture.context.store.meeting(id: id))
        #expect(meeting.title == "Saved Import")
        #expect(meeting.rawTranscript == "save this imported meeting")
        #expect(meeting.formattedNotes == "## Summary\n\n- Saved")
        #expect(meeting.source == .audioImport)
        #expect(meeting.transcriptionModel == "cli:parakeet-v3")
        let savedRecordingPath = try #require(meeting.savedRecordingPath)
        #expect(FileManager.default.fileExists(atPath: savedRecordingPath))
        #expect(URL(fileURLWithPath: savedRecordingPath).pathExtension == fixture.sourceURL.pathExtension)
        #expect(posted == 1)
    }

    @Test("transcribe save meeting leaves no recording behind when the library refuses the meeting")
    func transcribeSaveMeetingRemovesItsCopyOnFailure() async throws {
        let fixture = try TranscribeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try fixture.context.store.migrateIfNeeded()
        var db: OpaquePointer?
        try #require(sqlite3_open(fixture.context.store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        try #require(sqlite3_exec(db, "CREATE TRIGGER refuse_import BEFORE INSERT ON meetings BEGIN SELECT RAISE(ABORT,'injected failure'); END", nil, nil, nil) == SQLITE_OK)
        sqlite3_close(db)
        var posted = 0
        let pipeline = TranscriberAudioTranscriptionPipeline(
            audioPreparer: FakeAudioPreparer(wavURL: fixture.wavURL, durationSeconds: 5),
            transcriber: FakeTranscriber(text: "save this imported meeting"),
            summarizer: SuccessfulSummarizer(notes: "- Saved"),
            dataChangePoster: { posted += 1 }
        )
        let result = try await pipeline.run(
            request: TranscriberAudioTranscriptionRequest(
                sourceURL: fixture.sourceURL, model: .parakeetV3, title: "Refused", summarize: false, saveMeeting: true
            ),
            context: fixture.context
        )
        #expect(result.transcript == "save this imported meeting")
        #expect(result.savedMeetingID == nil)
        #expect(result.warnings.contains { $0.contains("not in the library") })
        let folder = fixture.directory.appendingPathComponent("meeting-recordings").path
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder).isEmpty)
        #expect(FileManager.default.fileExists(atPath: fixture.sourceURL.path))
        #expect(posted == 0)
    }

    @Test("transcribe output writes file content")
    func transcribeOutputWritesFile() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-output-\(UUID().uuidString)", isDirectory: true)
        let outputURL = directory.appendingPathComponent("transcript.txt")
        try writeOutput("plain transcript\n", to: outputURL)

        #expect(try String(contentsOf: outputURL, encoding: .utf8) == "plain transcript\n")
    }

    @Test("meetings repair-transcript spec lists its modes and flags and refuses missing or duplicate mode flags")
    func repairTranscriptSpecListsFlags() throws {
        let payload = TranscriberCLI.specPayload()
        let spec = try #require(payload.commands.first { $0.name == "meetings repair-transcript" })
        for flag in ["--dry-run", "--apply", "--mode filter|recording", "--threshold", "--force"] {
            #expect(spec.usage.contains(flag))
        }
        #expect(spec.examples.contains { $0.contains("--dry-run") })
        #expect(spec.summary.contains("Leaves the audio file and edited summaries unchanged; an untouched recovery copy in notes follows the transcript, and recording mode also updates pauses, session metadata and speaker names."))
        #expect(!spec.summary.contains("Never changes the summary or the recording"))
        #expect(try MeetingsRepairTranscriptCommand.parse(["42", "--dry-run", "--mode", "recording", "--threshold", "0.8", "--force"]).mode == .recording)
        #expect(throws: (any Error).self) {
            _ = try MeetingsRepairTranscriptCommand.parse(["42", "--dry-run", "--apply"])
        }
        #expect(throws: (any Error).self) {
            _ = try MeetingsRepairTranscriptCommand.parse(["42", "--dry-run", "--threshold", "0.95"])
        }
    }

    @Test("repair transcript JSON payload follows the CLI envelope")
    func repairTranscriptJSONEnvelopeFollowsHouseShape() throws {
        let payload = MeetingTranscriptRepairResult(
            applied: false,
            mode: "filter",
            keptLines: 1,
            droppedLines: 1,
            totalMicLines: 2,
            keptMicLines: 1,
            droppedSentences: 1,
            droppedWords: 8,
            droppedCharacters: 55,
            backup: nil,
            undo: "Nothing was written. Run again with --apply to rewrite the transcript."
        )
        let envelope = SuccessEnvelope(
            command: "transcriber-cli meetings repair-transcript",
            data: payload,
            meta: MetaBody(schemaVersion: 1, generatedAt: "2026-12-16T00:00:00Z", dbPath: "/tmp/transcriber.db", warnings: [])
        )
        let data = try encodedJSON(envelope)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["ok"] as? Bool == true)
        #expect(json["command"] as? String == "transcriber-cli meetings repair-transcript")
        let dataObject = try #require(json["data"] as? [String: Any])
        #expect(dataObject["applied"] as? Bool == false)
        #expect(dataObject["mode"] as? String == "filter")
        #expect(dataObject["keptLines"] as? Int == 1)
        #expect(dataObject["droppedLines"] as? Int == 1)
        #expect(dataObject["droppedWords"] as? Int == 8)
        #expect(dataObject["backup"] is NSNull)
        #expect(dataObject["undo"] is String)
        let meta = try #require(json["meta"] as? [String: Any])
        #expect(meta["schemaVersion"] as? Int == 1)
    }

    @Test("meetings search returns no more rows than the limit asks for")
    func meetingsSearchReturnsBoundedRows() throws {
        let fixture = try makeSearchDatabase(withIndex: true, meetings: [
            (id: 1, title: "Budget Planning", transcript: "We reviewed the budget line by line."),
            (id: 2, title: "Budget Follow Up", transcript: "The budget owner listed open questions."),
            (id: 3, title: "Budget Retrospective", transcript: "The budget landed under target."),
        ])
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let context = fixture.context

        #expect(try MeetingsSearchCommand.rows(context: context, query: "budget", limit: 2, from: nil, until: nil).count == 2)
        #expect(try MeetingsSearchCommand.rows(context: context, query: "budget", limit: 10, from: nil, until: nil).count == 3)
    }

    @Test("meetings search leaves the database file unchanged")
    func meetingsSearchLeavesDatabaseUntouched() throws {
        let fixture = try makeSearchDatabase(withIndex: true, meetings: [
            (id: 1, title: "Budget Planning", transcript: "We reviewed the budget line by line."),
            (id: 2, title: "Budget Follow Up", transcript: "The budget owner listed open questions."),
            (id: 3, title: "Budget Retrospective", transcript: "The budget landed under target."),
        ])
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let databaseURL = fixture.directory.appendingPathComponent("transcriber.db")

        let before = try Data(contentsOf: databaseURL)
        _ = try MeetingsSearchCommand.rows(context: fixture.context, query: "budget", limit: 10, from: nil, until: nil)
        let after = try Data(contentsOf: databaseURL)

        #expect(before == after)
    }

    @Test("meetings search asks for a rebuild when no index exists")
    func meetingsSearchWithoutIndexReportsFix() throws {
        let fixture = try makeSearchDatabase(withIndex: false, meetings: [
            (id: 1, title: "Budget Planning", transcript: "We reviewed the budget line by line."),
            (id: 2, title: "Budget Follow Up", transcript: "The budget owner listed open questions."),
            (id: 3, title: "Budget Retrospective", transcript: "The budget landed under target."),
        ])
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let databaseURL = fixture.directory.appendingPathComponent("transcriber.db")

        do {
            _ = try MeetingsSearchCommand.rows(context: fixture.context, query: "budget", limit: 10, from: nil, until: nil)
            Issue.record("rows should throw without an index")
        } catch let error as CLIError {
            #expect(error.errorBody.fix == "Open Skilled Transcriber once so it builds the index, then retry.")
        }

        var readOnly: OpaquePointer?
        #expect(sqlite3_open_v2(databaseURL.path, &readOnly, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { sqlite3_close(readOnly) }
        var statement: OpaquePointer?
        #expect(sqlite3_prepare_v2(readOnly, "SELECT count(*) FROM sqlite_master WHERE name LIKE 'global_search%'", -1, &statement, nil) == SQLITE_OK)
        defer { sqlite3_finalize(statement) }
        #expect(sqlite3_step(statement) == SQLITE_ROW)
        #expect(sqlite3_column_int64(statement, 0) == 0)
    }

    @Test("meetings search reports a missing database instead of an empty result")
    func meetingsSearchReportsAMissingDatabase() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("cli-search-missing-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let databaseURL = folder.appendingPathComponent("transcriber.db")
        let context = CLIContext(dbPath: databaseURL.path, supportDir: nil)
        #expect(!FileManager.default.fileExists(atPath: context.databaseURL.path))

        do {
            _ = try MeetingsSearchCommand.rows(context: context, query: "budget", limit: 10, from: nil, until: nil)
            Issue.record("rows should throw when the database file is missing")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "database_unavailable")
            #expect(error.errorBody.message == "No Skilled Transcriber database exists at \(context.databaseURL.path).")
            #expect(error.errorBody.fix == "Check the --db path, or open Skilled Transcriber once so it creates the library.")
        }
    }

    @Test("the command spec lists meetings search, meetings signals and meetings split")
    func specListsMeetingsSearch() {
        let names = Set(TranscriberCLI.specPayload().commands.map(\.name))
        #expect(names.contains("meetings search"))
        #expect(names.contains("meetings signals"))
        #expect(names.contains("meetings split"))
    }

    @Test("meetings signals reports watch, follow-log, json, mic and system groups for one bundle")
    func meetingsSignalsGroups() async {
        let probe = MeetingSignalProbe(
            readAssertionNames: { _ in ["WebRTC has active PeerConnections"] },
            readMicClients: {
                [MeetingSignalMicClient(pid: 7, bundleID: "com.google.Chrome", isRunningInput: true, isRunningOutput: true, deviceCount: 1)]
            },
            readCameraBundleIDs: { ["com.google.Chrome"] },
            readRoomState: { _ in "match" },
            readDefaultOutputRunning: { true }
        )
        let fixed = Date(timeIntervalSince1970: 1_800_000_000)
        let samples = await MeetingsSignalsRunner.samples(
            probe: probe,
            bundle: "com.google.Chrome",
            watch: true,
            seconds: 2,
            now: { fixed },
            sleep: { _ in }
        )
        let payload = MeetingSignalsPayload(
            samples: samples,
            groups: MeetingsSignalsRunner.signalGroups,
            bundle: "com.google.Chrome",
            watch: true,
            followLog: true,
            liveCallSignal: "call_signal mic=active system=silent"
        )
        #expect(samples.count == 3)
        #expect(payload.watch)
        #expect(payload.followLog)
        #expect(payload.bundle == "com.google.Chrome")
        #expect(payload.groups.contains("assertions"))
        #expect(payload.groups.contains("micClients"))
        #expect(payload.liveCallSignal?.contains("mic=active") == true)
        #expect(payload.liveCallSignal?.contains("system=silent") == true)
        let encoded = try? JSONEncoder().encode(payload)
        let json = encoded.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        #expect(json.contains("micClients"))
        #expect(!json.contains("meet.google.com"))
    }

    @Test("meetings split --dry-run prints the plan and matches --apply, with refusals mapped to fixes")
    func meetingsSplitDryRunApplyAndRefusal() async throws {
        let fixture = try makeCLISplitFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let context = CLIContext(dbPath: fixture.databaseURL.path, supportDir: fixture.directory.path)
        let request = MeetingSplitRequest(cuts: [300], detectSilence: false, apply: false)
        let dry = try MeetingsSplitCommand.payload(context: context, meetingID: fixture.meetingID, request: request)
        #expect(dry.dryRun)
        #expect(!dry.changed)
        #expect(dry.cutsClock == ["00:05:00"])
        #expect(dry.segmentCount == 2)
        #expect(dry.segments.map(\.lineCount).reduce(0, +) == dry.totalLineCount)
        do {
            _ = try MeetingsSplitCommand.payload(
                context: context,
                meetingID: fixture.meetingID,
                request: MeetingSplitRequest(cuts: [30], detectSilence: false, apply: false)
            )
            Issue.record("expected an unsafe cut refusal")
        } catch let error as CLIError {
            #expect(error.errorBody.code == "invalid_input")
            let fix = error.errorBody.fix ?? ""
            #expect(!fix.isEmpty)
            #expect(fix.contains("--force"))
        }
        let slicer = CLISplitSlicer()
        let service = MeetingSplitService(store: fixture.store, slicer: slicer)
        var applyRequest = request
        applyRequest.apply = true
        let applied = try MeetingsSplitRunner.run(
            meetingID: fixture.meetingID,
            request: applyRequest,
            store: fixture.store,
            service: service
        )
        #expect(applied.changed)
        #expect(applied.segmentCount == dry.segmentCount)
        #expect(applied.cuts == dry.cuts)
        #expect(applied.segmentMeetingIDs.count == 2)
    }

    private func makeCLISplitFixture() throws -> (directory: URL, databaseURL: URL, store: DictationStore, meetingID: Int64) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("cli-split-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let databaseURL = directory.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: databaseURL)
        try store.migrateIfNeeded()
        let audioURL = directory.appendingPathComponent("recording.m4a")
        try Data(repeating: 1, count: 1024).write(to: audioURL)
        // Transcripts carry the local clock, so the meeting starts at ten in this Mac's zone.
        let start = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 10))!
        let meetingID = try store.insertMeeting(
            title: "Slack",
            calendarEventID: nil,
            startTime: start,
            endTime: start.addingTimeInterval(600),
            rawTranscript: "[10:00:05] You: first\n[10:05:00] Speaker 1: second\n[10:09:00] Speaker 1: last",
            formattedNotes: "Original summary",
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: audioURL.path
        )
        return (directory, databaseURL, store, meetingID)
    }

    @Test("meetings search rejects an empty or blank query with an input error")
    func meetingsSearchRejectsEmptyQuery() throws {
        let fixture = try makeSearchDatabase(withIndex: true, meetings: [
            (id: 1, title: "Budget Planning", transcript: "budget"),
        ])
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        for query in ["", "   ", "\n\t "] {
            do {
                _ = try MeetingsSearchCommand.rows(context: fixture.context, query: query, limit: 10, from: nil, until: nil)
                Issue.record("rows should throw for a blank query")
            } catch let error as CLIError {
                #expect(error.errorBody.code == "invalid_input")
            }
        }
    }

    @Test("meetings search accepts a query of 4096 bytes and returns nothing for 4097")
    func meetingsSearchQueryByteLimit() throws {
        let fixture = try makeSearchDatabase(withIndex: true, meetings: [
            (id: 1, title: "Budget Planning", transcript: "budget x xx"),
        ])
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let context = fixture.context

        let atLimit = Array(repeating: "budget", count: 585).joined(separator: " ") + " x"
        let overLimit = Array(repeating: "budget", count: 585).joined(separator: " ") + " xx"
        #expect(atLimit.utf8.count == 4096)
        #expect(overLimit.utf8.count == 4097)

        #expect(try MeetingsSearchCommand.rows(context: context, query: atLimit, limit: 10, from: nil, until: nil).count == 1)
        #expect(try MeetingsSearchCommand.rows(context: context, query: overLimit, limit: 10, from: nil, until: nil).count == 0)
    }

    private func makeSearchDatabase(
        withIndex: Bool,
        meetings: [(id: Int, title: String, transcript: String)]
    ) throws -> (directory: URL, context: CLIContext) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("cli-search-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let databaseURL = directory.appendingPathComponent("transcriber.db")

        var db: OpaquePointer?
        guard sqlite3_open(databaseURL.path, &db) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
        defer { sqlite3_close(db) }

        let schema = """
            PRAGMA foreign_keys=ON;
            PRAGMA journal_mode=WAL;
            CREATE TABLE dictations(id INTEGER PRIMARY KEY,timestamp TEXT,raw_text TEXT,source TEXT,target_app_name TEXT,target_app_bundle_id TEXT,deleted_at REAL);
            CREATE TABLE computer_use_traces(dictation_id INTEGER,final_message TEXT,trace_json TEXT);
            CREATE TABLE meetings(id INTEGER PRIMARY KEY,start_time TEXT,title TEXT,raw_transcript TEXT,manual_notes TEXT,formatted_notes TEXT,deleted_at REAL);
            CREATE TABLE meeting_participants(meeting_id INTEGER,participant_identifier TEXT,display_name TEXT,email_address TEXT,is_suppressed INTEGER NOT NULL DEFAULT 0);
            CREATE TABLE quill_conversations(id INTEGER PRIMARY KEY,timestamp TEXT,deleted_at REAL);
            CREATE TABLE quill_conversation_turns(id INTEGER PRIMARY KEY,conversation_id INTEGER REFERENCES quill_conversations(id) ON DELETE CASCADE,body TEXT);
            CREATE TABLE cotypist_sessions(id INTEGER PRIMARY KEY,timestamp TEXT,target_app_name TEXT,target_app_bundle_id TEXT,deleted_at REAL);
            CREATE TABLE cotypist_suggestions(id INTEGER PRIMARY KEY,session_id INTEGER REFERENCES cotypist_sessions(id) ON DELETE CASCADE,accepted_text TEXT,suggestion_text TEXT);
            CREATE TABLE meeting_chat_sessions(id TEXT PRIMARY KEY,body TEXT,updated_at REAL);
            CREATE TABLE meeting_chat_turns(id TEXT PRIMARY KEY,session_id TEXT REFERENCES meeting_chat_sessions(id) ON DELETE CASCADE,state TEXT,body TEXT);
            """
        guard sqlite3_exec(db, schema, nil, nil, nil) == SQLITE_OK else {
            throw NSError(domain: "TranscriberCLITests", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))])
        }

        if withIndex {
            // Installs the index tables and the triggers that pick up later inserts.
            do { _ = try GlobalSearchIndex(databaseURL: databaseURL) }
        }

        for meeting in meetings {
            let insert = """
                INSERT INTO meetings VALUES(\(meeting.id),'2026-11-0\(meeting.id)T10:00:00Z','\(meeting.title)','\(meeting.transcript)','','',NULL);
                """
            guard sqlite3_exec(db, insert, nil, nil, nil) == SQLITE_OK else {
                throw NSError(domain: "TranscriberCLITests", code: 2,
                              userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))])
            }
        }

        return (directory, CLIContext(dbPath: databaseURL.path, supportDir: directory.path))
    }
}

private final class CLISplitSlicer: MeetingAudioSlicing {
    var calls = 0

    func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws {
        calls += 1
        try Data("slice".utf8).write(to: destinationURL)
    }
}

private struct TranscribeFixture {
    let directory: URL
    let sourceURL: URL
    let wavURL: URL
    let context: CLIContext

    init() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-cli-test-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        sourceURL = directory.appendingPathComponent("recording.wav")
        wavURL = directory.appendingPathComponent("prepared.wav")
        let samples = Array(repeating: Float(0.1), count: 16_000)
        try CLIWavWriter.writeWAV(samples: samples, to: sourceURL)
        try CLIWavWriter.writeWAV(samples: samples, to: wavURL)
        context = CLIContext(
            dbPath: directory.appendingPathComponent("transcriber.db").path,
            supportDir: directory.path
        )
    }
}

private struct FakeAudioPreparer: AudioPreparing {
    let wavURL: URL
    let durationSeconds: Double

    func prepareAudio(sourceURL: URL) async throws -> PreparedAudioFile {
        PreparedAudioFile(wavURL: wavURL, durationSeconds: durationSeconds, deleteWhenDone: false)
    }
}

private struct FakeTranscriber: AudioTranscribing {
    let text: String

    func transcribe(wavURL: URL, model: TranscribeModel, progress: @escaping (String) -> Void) async throws -> HeadlessTranscription {
        progress("fake")
        return HeadlessTranscription(text: text, durationSeconds: nil)
    }
}

/// Puts a file that is no database in the place of the library while it transcribes.
private struct LibraryBreakingTranscriber: AudioTranscribing {
    let text: String
    let databaseURL: URL

    func transcribe(wavURL: URL, model: TranscribeModel, progress: @escaping (String) -> Void) async throws -> HeadlessTranscription {
        try Data("this is no database, only a text of some length".utf8).write(to: databaseURL)
        return HeadlessTranscription(text: text, durationSeconds: nil)
    }
}

private struct FailingTranscriber: AudioTranscribing {
    func transcribe(wavURL: URL, model: TranscribeModel, progress: @escaping (String) -> Void) async throws -> HeadlessTranscription {
        throw CLIError.invalidInput("Transcription should not run when dictionary validation fails.")
    }
}

private struct SuccessfulSummarizer: MeetingSummarizing {
    let notes: String

    func summarize(transcript: String, title: String, supportDirectory: URL) async throws -> String {
        notes
    }
}

private struct FailingSummarizer: MeetingSummarizing {
    func summarize(transcript: String, title: String, supportDirectory: URL) async throws -> String {
        throw CLISummaryError.unavailable("summary backend unavailable")
    }
}

private actor NativeReplayProbe {
    private(set) var urls: [URL] = []
    func record(_ url: URL) -> Int {
        urls.append(url)
        return urls.count
    }
}
