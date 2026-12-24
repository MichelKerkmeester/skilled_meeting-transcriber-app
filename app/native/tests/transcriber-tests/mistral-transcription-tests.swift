// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Transcription Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

private let answer = """
{"model":"voxtral-small-transcribe-3-1","text":" Hello there. Hi.","language":"en","segments":[
 {"type":"transcription_segment","text":" Hello there.","start":0.1,"end":1.4,"speaker_id":"speaker_1"},
 {"type":"transcription_segment","text":" Hi.","start":1.6,"end":2.0,"speaker_id":"speaker_2"}],
 "usage":{"prompt_audio_seconds":2},"finish_reason":null}
"""

@Suite("Mistral transcription requests")
struct MistralTranscriptionTests {
    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-tests-\(UUID().uuidString)")

    private func client(_ stub: StubMistralHTTP, waits: Waits = Waits()) -> MistralTranscriptionClient {
        MistralTranscriptionClient(apiKey: " \(mistralTestKey)\n", transport: stub, sleep: { waits.add($0) })
    }

    final class Waits: @unchecked Sendable {
        private let lock = NSLock()
        private var seconds: [TimeInterval] = []
        var all: [TimeInterval] { lock.withLock { seconds } }
        func add(_ value: TimeInterval) { lock.withLock { seconds.append(value) } }
    }

    // MARK: REQUEST
    @Test("a file request carries the documented fields and hides the file name")
    func requestShape() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let audio = try MistralTestAudio.write(levels: [0.2], in: directory)
        let named = directory.appendingPathComponent("Secret planning.wav")
        try FileManager.default.moveItem(at: audio, to: named)
        let stub = StubMistralHTTP(json: answer)
        let transcript = try await client(stub).transcribe(fileURL: named, options: .init(
            language: .candidates(["nl", "en"]), biasTerms: ["Quill", "quill", " Side\nbar "], diarize: true))

        let sent = try #require(stub.sent.first)
        #expect(sent.url?.absoluteString == "https://api.mistral.ai/v1/audio/transcriptions")
        #expect(sent.method == "POST")
        #expect(sent.authorization == "Bearer \(mistralTestKey)")
        let boundary = try #require(sent.contentType?.components(separatedBy: "boundary=").last)
        func field(_ name: String, _ value: String) -> String {
            "--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n"
        }
        for part in [field("model", "voxtral-small-transcribe-3-1"), field("timestamp_granularities", "segment"),
                     field("diarize", "true"), field("languages", "nl"), field("languages", "en"),
                     field("context_bias", "Quill"), field("context_bias", "Side bar")] {
            #expect(sent.text.contains(part))
        }
        #expect(!sent.text.contains("name=\"language\""))
        #expect(sent.text.contains("filename=\"audio.wav\""))
        #expect(!sent.text.contains("Secret planning"))
        #expect(sent.text.components(separatedBy: "name=\"context_bias\"").count == 3)
        #expect(sent.body.range(of: try Data(contentsOf: named)) != nil)

        #expect(transcript.language == "en")
        #expect(transcript.segments.map(\.speakerID) == ["speaker_1", "speaker_2"])
        #expect(transcript.speakerLines == ["speaker_1: Hello there.", "speaker_2: Hi."])
    }

    @Test("the language hint follows what one request may carry")
    func languageHint() {
        #expect(MistralLanguageHint.resolve([]) == .automatic)
        #expect(MistralLanguageHint.resolve(["NL "]) == .single("nl"))
        #expect(MistralLanguageHint.resolve(["hi"]) == .single("hi"))
        #expect(MistralLanguageHint.resolve(["nl", "en", "nl"]) == .candidates(["nl", "en"]))
        #expect(MistralLanguageHint.resolve(["nl", "zz"]) == .single("nl"))
        #expect(MistralLanguageHint.resolve(["hi", "en"]) == .automatic)
        #expect(MistralLanguageHint.resolve(["nl", "en", "de", "fr", "es", "it"]) == .candidates(["nl", "en", "de", "fr", "es"]))
    }

    @Test("the connection check asks for the models and sends no audio")
    func connectionCheck() async throws {
        let stub = StubMistralHTTP(json: #"{"object":"list","data":[]}"#)
        try await client(stub).checkConnection()
        #expect(stub.sent.first?.url?.absoluteString == "https://api.mistral.ai/v1/models")
        #expect(stub.sent.first?.body.isEmpty == true)
        await #expect(throws: MistralTranscriptionError.unreadableResponse) {
            try await client(StubMistralHTTP(json: "<html>")).checkConnection()
        }
        await #expect(throws: MistralTranscriptionError.missingKey) {
            try await MistralTranscriptionClient(apiKey: " ", transport: stub).checkConnection()
        }
    }

    // MARK: FAILURES
    @Test("each refusal has its own message", arguments: [
        (401, "{}", MistralTranscriptionError.refusedKey),
        (402, #"{"message":"Add credit","code":"2308"}"#, .billing(detail: "Add credit")),
        (403, "{}", .noAccess), (413, "{}", .fileTooLarge),
        (400, #"{"type":"invalid_request_prompt_too_long","message":"x"}"#, .recordingTooLong),
        (422, #"{"detail":[{"msg":"bad field","input":"private words"}]}"#, .rejected(detail: "bad field")),
    ])
    func statuses(status: Int, body: String, expected: MistralTranscriptionError) async throws {
        let waits = Waits()
        let stub = StubMistralHTTP([StubMistralHTTP.status(status, body: body), StubMistralHTTP.status(200, body: answer)])
        await #expect(throws: expected) { try await client(stub, waits: waits).checkConnection() }
        #expect(stub.sent.count == 1, "a refusal that a wait cannot clear is asked once")
        #expect(waits.all.isEmpty)
        #expect(expected.localizedDescription.isEmpty == false)
        #expect(!expected.localizedDescription.contains("private words"))
    }

    @Test("a busy service is asked again after its own wait, a free workspace is not")
    func rateLimits() async throws {
        let waits = Waits()
        let busy = StubMistralHTTP([StubMistralHTTP.status(429, headers: ["Retry-After": "7"]),
                                    StubMistralHTTP.status(503), StubMistralHTTP.status(200, body: #"{"data":[]}"#)])
        try await client(busy, waits: waits).checkConnection()
        #expect(busy.sent.count == 3)
        #expect(waits.all == [7, 4])

        let free = StubMistralHTTP([StubMistralHTTP.status(429, headers: ["x-ratelimit-limit-req-minute": "0"])])
        await #expect(throws: MistralTranscriptionError.rateLimited(retryAfter: nil, freeMode: true)) {
            try await client(free).checkConnection()
        }
        #expect(free.sent.count == 1)

        let down = StubMistralHTTP(Array(repeating: StubMistralHTTP.status(500), count: 9))
        await #expect(throws: MistralTranscriptionError.service(status: 500)) { try await client(down).checkConnection() }
        #expect(down.sent.count == 4)
    }

    @Test("no network, a cancelled request and an unreadable file stay apart")
    func localFailures() async throws {
        await #expect(throws: MistralTranscriptionError.offline) {
            try await client(StubMistralHTTP([.failure(URLError(.notConnectedToInternet))])).checkConnection()
        }
        await #expect(throws: CancellationError.self) {
            try await client(StubMistralHTTP([.failure(URLError(.cancelled))])).checkConnection()
        }
        await #expect(throws: MistralTranscriptionError.unsupportedFile) {
            _ = try await client(StubMistralHTTP([])).transcribe(fileURL: URL(fileURLWithPath: "/missing.wav"))
        }
    }

    @Test("the service cannot make the app show or log the key")
    func keyRedaction() async throws {
        let echo = #"{"message":"Key \#(mistralTestKey) is not valid"}"#
        for status in [400, 402, 422] {
            do {
                try await client(StubMistralHTTP([StubMistralHTTP.status(status, body: echo)])).checkConnection()
                Issue.record("Expected a refusal")
            } catch {
                #expect(!error.localizedDescription.contains(mistralTestKey))
                #expect(!String(reflecting: error).contains(mistralTestKey))
            }
        }
    }

    // MARK: KEY STORAGE
    @Test("the key lives in the vault and never in the settings file")
    func keyStorage() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = makeTestConfigStore(supportDirectory: directory)
        var config = AppConfig()
        config.openAIAPIKey = "other-key"
        config.mistralAPIKey = mistralTestKey
        config.mistralLanguages = ["nl", "en"]
        store.save(config)
        let written = try String(contentsOf: directory.appendingPathComponent("config.json"), encoding: .utf8)
        #expect(!written.contains(mistralTestKey))
        #expect(!written.contains("mistral_api_key"))
        let loaded = store.load()
        #expect(loaded.mistralAPIKey == mistralTestKey)
        #expect(loaded.openAIAPIKey == "other-key")
        #expect(loaded.mistralLanguages == ["nl", "en"])
    }

    @Test("a vault item from before Mistral keeps its other credentials")
    func olderVaultItem() throws {
        let older = Data(#"{"openAI":"a","anthropic":"b","custom":"c","customCommand":"","customHeaders":[]}"#.utf8)
        let decoded = try JSONDecoder().decode(ConfigCredentials.self, from: older)
        #expect(decoded.openAI == "a" && decoded.anthropic == "b" && decoded.custom == "c")
        #expect(decoded.mistral.isEmpty)
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(ConfigCredentials.self, from: Data("{}".utf8)) }
    }
}

@Suite("Mistral recorded transcription")
struct MistralRecordedTranscriptionTests {
    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mistral-recorded-\(UUID().uuidString)")

    private func transcriber(_ recording: URL, _ stub: StubMistralHTTP, diarizeMicrophone: Bool = false) -> MistralRecordedTranscriber {
        MistralRecordedTranscriber(
            recording: recording,
            client: MistralTranscriptionClient(apiKey: mistralTestKey, transport: stub, sleep: { _ in }),
            options: { MistralTranscriptionOptions(diarize: $0) }, diarizeMicrophone: diarizeMicrophone,
            finished: MistralFinishedChannels(), workDirectory: directory.appendingPathComponent("work")
        )
    }

    @Test("every copy of a recording lives in the folder that launch empties, and is gone after the send")
    func copiesStayInOneFolder() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let work = directory.appendingPathComponent("work")
        let recording = try MistralTestAudio.write(levels: [0.3], in: directory)
        let stub = StubMistralHTTP(json: answer)
        let seen = OSAllocatedUnfairLock(initialState: [String]())
        stub.whileSending = {
            let names = (FileManager.default.enumerator(atPath: work.path)?.allObjects as? [String]) ?? []
            seen.withLock { $0 = names }
        }
        var sut = transcriber(recording, stub)
        sut = MistralRecordedTranscriber(
            recording: recording,
            client: MistralTranscriptionClient(apiKey: mistralTestKey, transport: stub, workDirectory: work, sleep: { _ in }),
            options: sut.options, diarizeMicrophone: false, finished: MistralFinishedChannels(), workDirectory: work
        )
        _ = try await sut.transcribe(channel: nil) { _, _ in }
        #expect(seen.withLock { $0 }.contains { $0.contains("mistral-upload-") })
        #expect(seen.withLock { $0 }.contains { $0.hasSuffix(".wav") })
        #expect(try FileManager.default.contentsOfDirectory(atPath: work.path).isEmpty)
        #expect(TranscriberController.meetingTemporaryAudioDirectories.map(\.name).contains(MistralWorkDirectory.app.lastPathComponent))

        try Data([1]).write(to: work.appendingPathComponent("left"))
        MistralWorkDirectory.removeStale(in: work)
        #expect(try FileManager.default.contentsOfDirectory(atPath: work.path) == ["left"], "a command may still be sending it")
        MistralWorkDirectory.removeStale(in: work, now: Date().addingTimeInterval(2 * 24 * 60 * 60))
        #expect(try FileManager.default.contentsOfDirectory(atPath: work.path).isEmpty)
    }

    @Test("a channel becomes a 16 kHz mono file, and a silent one is never sent")
    func channels() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let recording = try MistralTestAudio.write(levels: [0, 0.3], seconds: 2, in: directory)
        let voice = try MistralChannelAudio.extract(from: recording, channel: 1, directory: directory)
        let file = try AVAudioFile(forReading: voice.url)
        #expect(file.fileFormat.sampleRate == 16_000 && file.fileFormat.channelCount == 1)
        #expect(abs(Double(file.length) / 16_000 - 2) < 0.05)
        #expect(!voice.isSilent)

        let stub = StubMistralHTTP(json: answer)
        let sut = transcriber(recording, stub)
        let quiet = try await sut.transcribe(channel: 0) { _, _ in }
        #expect(quiet.text.isEmpty && stub.sent.isEmpty)
        let spoken = try await sut.transcribe(channel: 1) { _, _ in }
        #expect(spoken.text == "Hello there. Hi.")
        #expect(spoken.segments.map(\.text) == ["Hello there.", "Hi."])
    }

    @Test("text and speakers share one request, and a retry does not send it again")
    func oneRequestPerChannel() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let recording = try MistralTestAudio.write(levels: [0.2, 0.3], in: directory)
        let stub = StubMistralHTTP(json: answer)
        let sut = transcriber(recording, stub)
        _ = try await sut.transcribe(channel: 1) { _, _ in }
        let speakers = try await sut.speakers(channel: 1, embed: { _ in [0.1, 0.2] })
        #expect(speakers.segments.map(\.speakerId) == ["speaker_1", "speaker_2"])
        #expect(speakers.prints["speaker_1"]?.embedding == [0.1, 0.2])
        #expect(stub.sent.count == 1)
        #expect(stub.sent[0].text.contains("name=\"diarize\"\r\n\r\ntrue"))
        await sut.finished.forget(recording: recording)
        await #expect(throws: (any Error).self) { _ = try await sut.transcribe(channel: 1) { _, _ in } }
        #expect(stub.sent.count > 1)
    }

    @Test("no progress arrives after the error, so nothing writes over it")
    func progressEndsBeforeTheError() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let recording = try MistralTestAudio.write(levels: [0.2, 0.3], in: directory)
        let messages = ProgressMessages()
        await #expect(throws: MistralTranscriptionError.self) {
            _ = try await transcriber(recording, StubMistralHTTP([StubMistralHTTP.status(402)])).transcribe(channel: 1) { _, message in
                try? await Task.sleep(for: .milliseconds(50))
                await messages.add(message)
            }
        }
        let atError = await messages.all.count
        try await Task.sleep(for: .milliseconds(200))
        #expect(await messages.all.count == atError)
        #expect(atError > 1)
    }

    @Test("the microphone side asks for speakers only in a room")
    func microphoneSpeakers() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let recording = try MistralTestAudio.write(levels: [0.2, 0.3], in: directory)
        for inRoom in [false, true] {
            let stub = StubMistralHTTP(json: answer)
            _ = try await transcriber(recording, stub, diarizeMicrophone: inRoom)
                .transcribe(channel: StereoRecordingFullPass.microphoneChannel) { _, _ in }
            #expect(stub.sent[0].text.contains("name=\"diarize\"\r\n\r\n\(inRoom)"))
        }
    }
}

private actor ProgressMessages {
    private(set) var all: [String] = []
    func add(_ message: String) { all.append(message) }
}
