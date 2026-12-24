// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Realtime Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Mistral realtime")
struct MistralRealtimeTests {
    private let configuration = MistralRealtimeConfiguration(apiKey: mistralTestKey, language: .candidates(["nl", "en"]),
                                                             biasTerms: ["Quill"])

    @Test("the socket opens for the model and settings go out before any audio")
    func handshake() async throws {
        let transport = StubMistralSockets(answersEnd: #"{"type":"transcription.done","text":"Good morning."}"#)
        let session = MistralRealtimeSession(configuration: configuration, transport: transport)
        try await session.start()
        try await session.append(MistralRealtimeProtocol.pcm16([0, 1, -1]))
        let text = try await session.finish()
        #expect(text == "Good morning.")

        let request = try #require(transport.requests.first)
        #expect(request.url?.absoluteString
            == "wss://api.mistral.ai/v1/audio/transcriptions/realtime?model=voxtral-mini-transcribe-realtime-3-1")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer \(mistralTestKey)")
        let sent = transport.sockets[0].sent
        let types = try sent.map { try #require(try JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any]) }
        #expect(types.map { $0["type"] as? String } == ["session.update", "input_audio.append", "input_audio.end"])
        let settings = try #require(types[0]["session"] as? [String: Any])
        #expect(settings["languages"] as? [String] == ["nl", "en"])
        #expect(settings["context_bias"] as? [String] == ["Quill"])
        let format = try #require(settings["audio_format"] as? [String: Any])
        #expect(format["encoding"] as? String == "pcm_s16le" && format["sample_rate"] as? Int == 16_000)
        let delay = try #require(settings["target_streaming_delay_ms"] as? Int)
        #expect(delay % 80 == 0 && (80...2400).contains(delay))
        #expect(Data(base64Encoded: try #require(types[1]["audio"] as? String)) == Data([0, 0, 0xFF, 0x7F, 0x00, 0x80]))
        #expect(transport.sockets[0].closed)
    }

    @Test("text grows with each delta and a dropped socket fails once")
    func deltasAndDrop() async throws {
        let transport = StubMistralSockets()
        let texts = OSAllocatedUnfairLock(initialState: [String]())
        let failures = OSAllocatedUnfairLock(initialState: 0)
        let session = MistralRealtimeSession(configuration: configuration, transport: transport,
                                             onText: { text in texts.withLock { $0.append(text) } },
                                             onFailure: { _ in failures.withLock { $0 += 1 } })
        try await session.start()
        let socket = transport.sockets[0]
        socket.push(#"{"type":"transcription.text.delta","text":"Good"}"#)
        socket.push(#"{"type":"transcription.segment"}"#)
        socket.push(#"{"type":"transcription.text.delta","text":" morning"}"#)
        #expect(await eventually { texts.withLock { $0.count } == 2 })
        #expect(texts.withLock { $0 } == ["Good", "Good morning"])
        socket.drop()
        #expect(await eventually { failures.withLock { $0 } == 1 })
        await #expect(throws: MistralTranscriptionError.connectionLost) { try await session.append(Data([1, 2])) }
        await #expect(throws: MistralTranscriptionError.connectionLost) { _ = try await session.finish() }
        #expect(failures.withLock { $0 } == 1)
    }

    @Test("a session the service ends by itself counts as dropped")
    func endedByTheService() async throws {
        let transport = StubMistralSockets()
        let failures = OSAllocatedUnfairLock(initialState: 0)
        let session = MistralRealtimeSession(configuration: configuration, transport: transport,
                                             onFailure: { _ in failures.withLock { $0 += 1 } })
        try await session.start()
        transport.sockets[0].push(#"{"type":"transcription.done","text":"Half."}"#)
        #expect(await eventually { failures.withLock { $0 } == 1 })
    }

    @Test("an error event never carries the key")
    func errorEvent() throws {
        let event = try MistralRealtimeEvent.parse(
            #"{"type":"error","error":{"message":"bad \#(mistralTestKey)","code":3000}}"#, redacting: mistralTestKey)
        #expect(event == .failure(.rejected(detail: "bad [key]")))
        #expect(throws: MistralTranscriptionError.unreadableResponse) { try MistralRealtimeEvent.parse("no", redacting: "") }
        #expect(throws: MistralTranscriptionError.missingKey) { try MistralRealtimeProtocol.request(apiKey: " ") }
    }

    // MARK: DICTATION
    @Test("dictation returns the final text and names the hosted model")
    func dictation() async throws {
        let transport = StubMistralSockets(answersEnd: #"{"type":"transcription.done","text":"Send it today."}"#)
        let session = MistralHostedDictationSession(configuration: configuration, transport: transport)
        for _ in 0..<5 { session.append(Array(repeating: 0.1, count: 1_000)) }
        let result = try await session.finish(recordedWAVURL: URL(fileURLWithPath: "/unused.wav"))
        #expect(result.text == "Send it today.")
        #expect(result.model == MistralTranscription.realtimeModel)
        let audio = transport.sockets[0].sent.filter { $0.contains("input_audio.append") }
        #expect(audio.count == 3, "1,000 sample buffers go out as pieces of at least 100 ms")
    }

    @Test("a dictation that fails or stays silent falls back to the model on this Mac")
    func dictationFallback() async throws {
        let silent = MistralHostedDictationSession(configuration: configuration,
            transport: StubMistralSockets(answersEnd: #"{"type":"transcription.done","text":""}"#))
        silent.append([0.1])
        do {
            _ = try await silent.finish(recordedWAVURL: URL(fileURLWithPath: "/unused.wav"))
            Issue.record("Expected no speech")
        } catch {
            #expect(error as? MistralTranscriptionError == .noSpeech)
            #expect(HostedDictationFallbackPolicy.shouldFallback(after: error))
        }
        #expect(HostedDictationFallbackPolicy.shouldFallback(after: MistralTranscriptionError.billing(detail: nil)))
    }

    @Test("a dictation stopped by Privacy mode is written on this Mac, a dropped one is not")
    func dictationStopped() async {
        for keepsRecording in [true, false] {
            let session = MistralHostedDictationSession(configuration: configuration, transport: StubMistralSockets())
            session.append([0.1])
            if keepsRecording { session.cancelForLocalFallback() } else { session.cancel() }
            do {
                _ = try await session.finish(recordedWAVURL: URL(fileURLWithPath: "/unused.wav"))
                Issue.record("Expected the session to end")
            } catch {
                #expect(HostedDictationFallbackPolicy.shouldFallback(after: error) == keepsRecording)
            }
        }
    }

    @Test("a Quill question that has to stop sending is written on this Mac, while recording and after")
    func quillStopped() async throws {
        let url = URL(fileURLWithPath: "/unused.wav")
        for alreadyFinishing in [false, true] {
            let transport = StubMistralSockets()
            let recognition = QuillQuestionRecognition(
                hostedSession: MistralHostedDictationSession(configuration: configuration, transport: transport),
                transcribeFile: { _ in "Question from this Mac" }
            )
            recognition.append(Array(repeating: 0.1, count: 2_000))
            #expect(await eventually { transport.sockets.first?.sent.contains { $0.contains("input_audio.append") } == true })
            let finishing = alreadyFinishing ? Task { try await recognition.finish(recordedURL: url) } : nil
            if alreadyFinishing {
                #expect(await eventually { transport.sockets[0].sent.contains { $0.contains("input_audio.end") } })
            }
            recognition.stopSendingToMistral()
            #expect(await eventually { transport.sockets[0].closed })
            let sent = transport.sockets[0].sent.count
            recognition.append(Array(repeating: 0.1, count: 8_000))
            let text = if let finishing { try await finishing.value } else { try await recognition.finish(recordedURL: url) }
            #expect(text == "Question from this Mac")
            #expect(transport.sockets[0].sent.count == sent && transport.sockets.count == 1, "nothing more leaves")
        }
    }

    @Test("a Quill question that Mistral cannot write is written on this Mac")
    func quillFallback() async throws {
        let url = URL(fileURLWithPath: "/unused.wav")
        struct NoModel: Error {}
        func question(_ transport: StubMistralSockets, local: @escaping @Sendable () throws -> String) async -> QuillQuestionRecognition {
            let recognition = QuillQuestionRecognition(
                hostedSession: MistralHostedDictationSession(configuration: configuration, transport: transport),
                transcribeFile: { _ in try local() }
            )
            recognition.append(Array(repeating: 0.1, count: 2_000))
            #expect(await eventually { transport.sockets.first?.sent.contains { $0.contains("input_audio.append") } == true })
            return recognition
        }
        let transport = StubMistralSockets()
        let dropped = await question(transport) { "Question from this Mac" }
        transport.sockets[0].drop()
        #expect(try await dropped.finish(recordedURL: url) == "Question from this Mac")

        let other = StubMistralSockets()
        let failed = await question(other) { throw NoModel() }
        other.sockets[0].drop()
        await #expect(throws: MistralTranscriptionError.self, "the message names the connection, not the missing model") {
            try await failed.finish(recordedURL: url)
        }

        let third = StubMistralSockets()
        let cancelled = await question(third) { Issue.record("a cancelled question is never written"); return "" }
        let finishing = Task { try await cancelled.finish(recordedURL: url) }
        #expect(await eventually { third.sockets[0].sent.contains { $0.contains("input_audio.end") } })
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await finishing.value }
    }

    @Test("dictation with Mistral needs a key and is refused in Privacy mode")
    func dictationPolicy() {
        func message(_ key: String, isPrivate: Bool = false) -> String? {
            HostedDictationActivationPolicy.blockingMessage(provider: .mistral, openAIAPIKey: "other", mistralAPIKey: key,
                                                            isPrivateMode: isPrivate)
        }
        #expect(message("  ") != nil)
        #expect(message(mistralTestKey) == nil)
        #expect(message(mistralTestKey, isPrivate: true) != nil)
        #expect(HostedDictationModelVisibility.resolve(openAIAPIKey: "", mistralAPIKey: mistralTestKey).shows(.mistral))
        #expect(!HostedDictationModelVisibility.resolve(openAIAPIKey: "k").shows(.mistral))
    }

    // MARK: MEETING TEXT
    @Test("one socket carries a meeting source across sentences and a pause")
    func continuousMeetingText() async throws {
        let transport = StubMistralSockets()
        let engine = MistralMeetingPartialEngine(configuration: configuration, transport: transport)
        try await engine.prepare()
        let shown = OSAllocatedUnfairLock(initialState: [String]())
        let session = MeetingStreamingPartialSession(engine: engine, label: "Others", startsAtSegmentBoundary: false)
        session.onPartialUpdate = { text in shown.withLock { $0.append(text) } }
        await session.connect()
        defer { session.stop() }
        let socket = transport.sockets[0]
        socket.push(#"{"type":"transcription.text.delta","text":"First sentence."}"#)
        #expect(await eventually { shown.withLock { $0.last } == "First sentence." })
        let id = UUID()
        session.markSegmentBoundary(id: id)
        session.commitSegment(id: id)
        socket.push(#"{"type":"transcription.text.delta","text":" Second one."}"#)
        #expect(await eventually { shown.withLock { $0.last }?.trimmingCharacters(in: .whitespaces) == "Second one." })
        session.suspend()
        session.resume()
        socket.push(#"{"type":"transcription.text.delta","text":" After the pause."}"#)
        #expect(await eventually { shown.withLock { $0.last }?.contains("After the pause.") == true })
        #expect(transport.sockets.count == 1)
    }

    @Test("a dropped meeting socket reports once and ends the text")
    func meetingDrop() async throws {
        let transport = StubMistralSockets()
        let engine = MistralMeetingPartialEngine(configuration: configuration, transport: transport)
        try await engine.prepare()
        let failures = OSAllocatedUnfairLock(initialState: 0)
        let session = MeetingStreamingPartialSession(engine: engine, label: "You", startsAtSegmentBoundary: false)
        session.onFailure = { _ in failures.withLock { $0 += 1 } }
        await session.connect()
        transport.sockets[0].drop()
        #expect(await eventually { failures.withLock { $0 } == 1 })
        try await Task.sleep(for: .milliseconds(50))
        #expect(failures.withLock { $0 } == 1)
    }

    // MARK: SWITCHING DURING A MEETING
    private func meetingSession(config: AppConfig = AppConfig(), producer: ContractProducer = ContractProducer(useQueue: true),
                                system: ContractSystemAudio = ContractSystemAudio()) -> MeetingSession {
        MeetingSession(title: "synthetic", calendarEventID: nil, backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: FileManager.default.temporaryDirectory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: config, templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: TranscriptionCoordinator(),
            meetingMicRecorder: RouteAwareMeetingMicRecorder(systemDefaultRecorder:
                StreamingMeetingMicRecorderAdapter(recorder: producer, kind: .systemDefaultStreaming)),
            systemAudioCapture: system,
            aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor()), microphoneClock: { 1000 })
    }

    /// One live session over the real Nemotron engine. A model stand-in hears each numbered word.
    @available(macOS 15, *)
    private func nemotronSession(joinsLate: Bool, model: SpokenNemotronModel = SpokenNemotronModel()) async throws -> MeetingStreamingPartialSession {
        let transcriber = Nemotron35StreamingTranscriber(modelLoader: { _, _ in model.models }, revision: { "test" })
        try await transcriber.loadModels()
        let engine = Nemotron35MeetingPartialEngine(transcriber: transcriber, label: "You")
        try await engine.prepare()
        let session = MeetingStreamingPartialSession(engine: engine, label: "You", backend: .nemotron35, startsAtSegmentBoundary: !joinsLate,
                                                     // A busy machine must not turn a slow answer into a fallback.
                                                     finalizationTimeoutNanoseconds: 600_000_000_000)
        await session.connect()
        return session
    }

    /// Cuts the open part and answers what the meeting saves for it.
    private func cut(_ live: MeetingStreamingPartialSession, in session: MeetingSession, recorded: String? = "The recording") async -> [String] {
        let id = UUID()
        live.markSegmentBoundary(id: id)
        let segments = recorded.map { [SpeechSegment(start: 0, end: 5, text: $0)] } ?? []
        defer { live.commitSegment(id: id) }
        return await session.segmentsUsingStreamingTranscript(segments, partialSession: live, segmentID: id, start: 0, end: 5).map(\.text)
    }

    @available(macOS 15, *)
    @Test("a chunk takes its text from the session it was cut from, and never from half of it")
    func chunksAroundASwitch() async throws {
        let session = meetingSession()
        // The meeting already names the new model while the old captions still run.
        session.setLiveModel(.backend(.nemotron35), mistral: nil)
        let captions = MeetingStreamingPartialSession(engine: SpokenPartialEngine(words: ["english caption"]), label: "You", backend: .parakeetRealtimeEOU)
        await captions.connect()
        let shown = OSAllocatedUnfairLock(initialState: false)
        captions.onPartialUpdate = { tail in if !tail.isEmpty { shown.withLock { $0 = true } } }
        captions.enqueue(SpokenNemotronModel.audio(1))
        #expect(await eventually { shown.withLock { $0 } })
        #expect(await cut(captions, in: session) == ["The recording"])
        captions.stop()

        let joined = try await nemotronSession(joinsLate: true)
        joined.enqueue(SpokenNemotronModel.audio(1, 2))
        #expect(await cut(joined, in: session) == ["The recording"], "it only heard the end")
        joined.enqueue(SpokenNemotronModel.audio(3))
        #expect(await cut(joined, in: session) == ["w3"], "the words the recording already gave are not written again")
        joined.stop()
        let alone = try await nemotronSession(joinsLate: true)
        alone.enqueue(SpokenNemotronModel.audio(1))
        #expect(await cut(alone, in: session, recorded: nil) == ["w1"], "a part is better than nothing")
        alone.stop()
    }

    @available(macOS 15, *)
    @Test("no word from before a cut, a pause or a break is written again after it")
    func chunkAfterAPause() async throws {
        let session = meetingSession()
        let live = try await nemotronSession(joinsLate: false)
        defer { live.stop() }
        // Seven words fill one chunk of the model, so most of these are held back at the cut.
        live.enqueue(SpokenNemotronModel.audio(1, 2, 3))
        #expect(await cut(live, in: session) == ["w1 w2 w3"])
        live.enqueue(SpokenNemotronModel.audio(4, 5, 6, 7, 8, 9, 10, 11, 12))
        #expect(await cut(live, in: session) == ["w4 w5 w6 w7 w8 w9 w10 w11 w12"])

        // A pause cuts first. The recording writes that part, so nothing of it may come back.
        live.enqueue(SpokenNemotronModel.audio(13, 14))
        live.markSegmentBoundary(id: UUID())
        live.suspend()
        live.resume()
        live.enqueue(SpokenNemotronModel.audio(15))
        #expect(await cut(live, in: session) == ["w15"])

        live.enqueue(SpokenNemotronModel.audio(16, 17))
        live.resetAfterSourceRestart()
        live.enqueue(SpokenNemotronModel.audio(18))
        #expect(await cut(live, in: session) == ["The recording"])
        live.enqueue(SpokenNemotronModel.audio(19))
        #expect(await cut(live, in: session) == ["w19"])
        #expect(await cut(live, in: session) == ["The recording"], "no words leave the choice to the recording")
    }

    @available(macOS 15, *)
    @Test("a chunk that is being read at the pause adds nothing after it", arguments: [true, false])
    func chunkReadDuringAPause(isClosing: Bool) async throws {
        let session = meetingSession()
        let model = SpokenNemotronModel(holdsFirstChunk: true)
        let live = try await nemotronSession(joinsLate: false, model: model)
        defer { live.stop() }
        live.enqueue(SpokenNemotronModel.audio(1, 2, 3, 4, 5, 6))
        if isClosing { live.markSegmentBoundary(id: UUID()) } else { live.enqueue(SpokenNemotronModel.audio(7)) }
        #expect(await eventually { model.isHolding })
        if !isClosing { live.markSegmentBoundary(id: UUID()) }
        live.suspend()
        live.resume()
        model.release()
        live.enqueue(SpokenNemotronModel.audio(8))
        #expect(await cut(live, in: session) == ["w8"])
    }

    @Test("switching the live model keeps the recording whole, and a drop falls back once")
    func switchDuringRecording() async throws {
        var config = AppConfig()
        config.enableLiveStreamingPartials = false
        config.enableScreenContext = false
        let producer = ContractProducer(useQueue: true)
        let system = ContractSystemAudio()
        // A short piece of audio per step, with a value that names the step.
        func speak(_ step: Int) throws {
            try producer.emit(Array(repeating: step, count: 512), at: Int64(1_000 + (step - 1) * 512))
            system.onPCMSamples?(Array(repeating: Int16(step * 100), count: 512))
        }
        let session = meetingSession(config: config, producer: producer, system: system)
        let transport = StubMistralSockets()
        session.mistralTransport = transport
        let shown = OSAllocatedUnfairLock(initialState: [String]())
        session.onPartialTranscript = { speaker, text in shown.withLock { $0.append("\(speaker): \(text)") } }
        let fallbacks = OSAllocatedUnfairLock(initialState: [MeetingLiveModel]())
        session.onLiveModelFallback = { failed, _, _ in fallbacks.withLock { $0.append(failed) } }
        try await session.testingStartCapture()
        #expect(session.liveModel == .off)
        try speak(1)

        session.setLiveModel(.backend(.mistralRealtime), mistral: configuration)
        #expect(await eventually { transport.sockets.count == 2 })
        #expect(session.isRecording)
        try speak(2)
        try await Task.sleep(for: .milliseconds(100))
        transport.sockets.forEach { $0.push(#"{"type":"transcription.text.delta","text":"Live"}"#) }
        #expect(await eventually { shown.withLock { Set($0) }.isSuperset(of: ["You: Live", "Others: Live"]) })

        transport.sockets.forEach { $0.drop() }
        #expect(await eventually { fallbacks.withLock { $0.count } == 1 })
        try await Task.sleep(for: .milliseconds(50))
        #expect(fallbacks.withLock { $0 } == [.backend(.mistralRealtime)])
        #expect(!session.liveModel.isHosted)
        #expect(session.isRecording)
        #expect(session.modelsUsedWhileRecording == [MeetingFinalModel.id(for: .parakeetEnglish)])
        try speak(3)
        session.setLiveModel(.off, mistral: nil)
        #expect(session.liveModel == .off)
        try speak(4)

        let urls = await session.testingFinishCapture()
        let kept = try Data(contentsOf: #require(urls.2)).dropFirst(44).withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        let others = stride(from: 1, to: kept.count, by: 2).map { kept[$0] }.filter { $0 != 0 }
        #expect(others == (1...4).flatMap { Array(repeating: Int16($0 * 100), count: 512) }, "no sample is lost at a switch")
        for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) }
    }
}

/// Writes the next line of its script for each piece of audio, as an engine that works in line.
/// Hears one numbered word per 320 ms of audio, in the place of the Core ML models.
private final class SpokenNemotronModel: Sendable {
    private let holding = OSAllocatedUnfairLock(initialState: false)
    private let gate = AsyncStream<Void>.makeStream()
    private let holdsNext: OSAllocatedUnfairLock<Bool>

    init(holdsFirstChunk: Bool = false) { holdsNext = OSAllocatedUnfairLock(initialState: holdsFirstChunk) }

    var isHolding: Bool { holding.withLock { $0 } }
    func release() { gate.continuation.finish() }

    static func audio(_ words: Int...) -> [Float] {
        words.flatMap { Array(repeating: Float($0), count: MeetingStreamingPartialSession.feedSamples) }
    }

    @available(macOS 15, *)
    var models: Nemotron35StreamingTranscriber.Models {
        .init(revision: "test", tokenizer: Dictionary(uniqueKeysWithValues: (1...40).map { ($0, "▁w\($0)") })) { [self] _, samples, _ in
            if holdsNext.withLock({ held in defer { held = false }; return held }) {
                holding.withLock { $0 = true }
                for await _ in gate.stream {}
            }
            return stride(from: 0, to: samples.count, by: MeetingStreamingPartialSession.feedSamples).map { Int(samples[$0]) }.filter { $0 > 0 }
        }
    }
}

private actor SpokenPartialEngine: MeetingStreamingPartialEngine {
    private var words: [String]
    private var handler: (@Sendable (String) -> Void)?

    init(words: [String]) { self.words = words }

    func setPartialHandler(_ handler: @escaping @Sendable (String) -> Void) async { self.handler = handler }
    func process(samples: [Float]) async throws {
        if !words.isEmpty { handler?(words.removeFirst()) }
    }
    func shutdown() async {}
}
