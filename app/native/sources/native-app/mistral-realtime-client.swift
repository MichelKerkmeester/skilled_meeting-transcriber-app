// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Realtime Client
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import os
import TranscriberCore

// MARK: - 2. CONFIGURATION
struct MistralRealtimeConfiguration: Equatable, Sendable {
    let apiKey: String
    var language: MistralLanguageHint = .automatic
    var biasTerms: [String] = []
    /// How long the model may wait before it commits text. The service takes multiples of 80
    /// from 80 to 1200, or 2400.
    var streamingDelayMilliseconds = 480
}

// MARK: - 3. PROTOCOL
enum MistralRealtimeProtocol {
    static let sampleRate = 16_000
    /// 100 ms of audio, the chunk length the documentation streams with.
    static let chunkSamples = 1_600

    static func request(apiKey: String) throws -> URLRequest {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw MistralTranscriptionError.missingKey }
        var components = URLComponents(url: MistralTranscription.realtimeURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "model", value: MistralTranscription.realtimeModel)]
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 30
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        return request
    }

    static func sessionUpdate(_ configuration: MistralRealtimeConfiguration) throws -> String {
        var session: [String: Any] = [
            "audio_format": ["encoding": "pcm_s16le", "sample_rate": sampleRate] as [String: Any],
            "target_streaming_delay_ms": configuration.streamingDelayMilliseconds,
        ]
        switch configuration.language {
        case .automatic: break
        case .single(let code): session["language"] = code
        case .candidates(let codes): session["languages"] = codes
        }
        let bias = MistralTranscriptionOptions.normalizedBias(configuration.biasTerms)
        if !bias.isEmpty { session["context_bias"] = bias }
        return try encode(["type": "session.update", "session": session])
    }

    static func append(_ pcm: Data) throws -> String {
        try encode(["type": "input_audio.append", "audio": pcm.base64EncodedString()])
    }

    static let end = #"{"type":"input_audio.end"}"#

    static func pcm16(_ samples: [Float]) -> Data {
        var output = Data(capacity: samples.count * 2)
        for sample in samples {
            let clamped = sample.isFinite ? max(-1, min(1, sample)) : 0
            var value = Int16((clamped * (clamped < 0 ? 32_768 : 32_767)).rounded()).littleEndian
            withUnsafeBytes(of: &value) { output.append(contentsOf: $0) }
        }
        return output
    }

    private static func encode(_ object: [String: Any]) throws -> String {
        String(decoding: try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]), as: UTF8.self)
    }
}

// MARK: - 4. SERVER EVENT
enum MistralRealtimeEvent: Equatable {
    case created
    case updated
    case delta(String)
    case done(text: String?)
    case failure(MistralTranscriptionError)
    case other

    static func parse(_ string: String, redacting key: String) throws -> MistralRealtimeEvent {
        guard let json = try? JSONSerialization.jsonObject(with: Data(string.utf8)) as? [String: Any],
              let type = json["type"] as? String else { throw MistralTranscriptionError.unreadableResponse }
        switch type {
        case "session.created": return .created
        case "session.updated": return .updated
        case "transcription.text.delta": return .delta(json["text"] as? String ?? "")
        case "transcription.done": return .done(text: json["text"] as? String)
        case "error":
            let error = json["error"] as? [String: Any]
            return .failure(.rejected(detail: MistralErrorMapping.sanitized(error?["message"] as? String, redacting: key)))
        default: return .other
        }
    }
}

// MARK: - 5. TRANSPORT
/// One open socket. A test supplies its own, so no test ever reaches the service.
protocol MistralRealtimeConnection: Sendable {
    func send(_ text: String) async throws
    func receive() async throws -> String
    func close()
}

protocol MistralRealtimeTransport: Sendable {
    func connect(_ request: URLRequest) -> any MistralRealtimeConnection
}

struct MistralWebSocketTransport: MistralRealtimeTransport {
    func connect(_ request: URLRequest) -> any MistralRealtimeConnection {
        MistralWebSocketConnection(request: request)
    }
}

private final class MistralWebSocketConnection: MistralRealtimeConnection, @unchecked Sendable {
    private let session: URLSession
    private let task: URLSessionWebSocketTask

    init(request: URLRequest) {
        session = URLSession(configuration: .ephemeral)
        task = session.webSocketTask(with: request)
        task.resume()
    }

    func send(_ text: String) async throws {
        do { try await task.send(.string(text)) } catch { throw mapped(error) }
    }

    func receive() async throws -> String {
        do {
            switch try await task.receive() {
            case .string(let text): return text
            case .data(let data): return String(decoding: data, as: UTF8.self)
            @unknown default: throw MistralTranscriptionError.unreadableResponse
            }
        } catch { throw mapped(error) }
    }

    func close() {
        task.cancel(with: .normalClosure, reason: nil)
        session.invalidateAndCancel()
    }

    /// A refused handshake surfaces as a generic socket error. The HTTP status behind it says
    /// whether the key, the account or the network is at fault.
    private func mapped(_ error: Error) -> Error {
        if let response = task.response as? HTTPURLResponse, response.statusCode != 101 {
            let headers = response.allHeaderFields.reduce(into: [String: String]()) { result, entry in
                if let name = entry.key as? String { result[name] = "\(entry.value)" }
            }
            return MistralErrorMapping.error(status: response.statusCode, headers: headers, body: Data(), redacting: "")
        }
        return MistralErrorMapping.error(for: error)
    }
}

// MARK: - 6. SESSION
/// One realtime transcription, from handshake to final text. Text arrives as deltas that only
/// ever append, so the session keeps the running transcript.
actor MistralRealtimeSession {
    private let configuration: MistralRealtimeConfiguration
    private let transport: any MistralRealtimeTransport
    private let onText: @Sendable (String) -> Void
    private let onFailure: @Sendable (Error) -> Void
    private var connection: (any MistralRealtimeConnection)?
    private var receiveTask: Task<Void, Never>?
    private var readyContinuation: CheckedContinuation<Void, Error>?
    private var finalContinuation: CheckedContinuation<String, Error>?
    private var timeoutTask: Task<Void, Never>?
    private var transcript = ""
    private var finalText: String?
    private var isEnding = false
    private var terminalError: Error?

    init(
        configuration: MistralRealtimeConfiguration,
        transport: any MistralRealtimeTransport = MistralWebSocketTransport(),
        onText: @escaping @Sendable (String) -> Void = { _ in },
        onFailure: @escaping @Sendable (Error) -> Void = { _ in }
    ) {
        self.configuration = configuration
        self.transport = transport
        self.onText = onText
        self.onFailure = onFailure
    }

    func start(timeout: Duration = .seconds(30)) async throws {
        if let terminalError { throw terminalError }
        let request = try MistralRealtimeProtocol.request(apiKey: configuration.apiKey)
        connection = transport.connect(request)
        try await withCheckedThrowingContinuation { continuation in
            readyContinuation = continuation
            receiveTask = Task { [weak self] in await self?.receiveLoop() }
            armTimeout(timeout)
        }
    }

    func append(_ pcm: Data) async throws {
        guard !pcm.isEmpty else { return }
        if let terminalError { throw terminalError }
        guard let connection else { throw MistralTranscriptionError.connectionLost }
        do {
            try await connection.send(MistralRealtimeProtocol.append(pcm))
        } catch {
            fail(error)
            throw terminalError ?? error
        }
    }

    /// Ends the audio and waits for the text of everything sent.
    func finish(timeout: Duration = .seconds(30)) async throws -> String {
        if let terminalError { throw terminalError }
        guard let connection else { throw MistralTranscriptionError.connectionLost }
        isEnding = true
        do {
            try await connection.send(MistralRealtimeProtocol.end)
        } catch {
            fail(error)
            throw terminalError ?? error
        }
        // The actor is free during the send, so the closing event can already be here.
        if let terminalError { throw terminalError }
        if let finalText { return finalText }
        return try await withCheckedThrowingContinuation { continuation in
            finalContinuation = continuation
            armTimeout(timeout)
        }
    }

    func cancel() {
        guard terminalError == nil else { return close() }
        terminalError = CancellationError()
        resumeWaiters(throwing: CancellationError())
        close()
    }

    private func close() {
        timeoutTask?.cancel()
        timeoutTask = nil
        receiveTask?.cancel()
        receiveTask = nil
        connection?.close()
        connection = nil
    }

    private func armTimeout(_ timeout: Duration) {
        timeoutTask?.cancel()
        timeoutTask = Task { [weak self] in
            do { try await Task.sleep(for: timeout) } catch { return }
            await self?.fail(MistralTranscriptionError.timedOut)
        }
    }

    private func receiveLoop() async {
        while !Task.isCancelled, let connection {
            do {
                try await handle(MistralRealtimeEvent.parse(connection.receive(), redacting: configuration.apiKey))
            } catch {
                fail(error)
                return
            }
            if finalText != nil { return }
        }
    }

    private func handle(_ event: MistralRealtimeEvent) async throws {
        switch event {
        case .created:
            try await connection?.send(MistralRealtimeProtocol.sessionUpdate(configuration))
        case .updated:
            timeoutTask?.cancel()
            timeoutTask = nil
            readyContinuation?.resume()
            readyContinuation = nil
        case .delta(let text):
            transcript += text
            onText(transcript)
        case .done(let text):
            // An end nobody asked for would leave the rest of the audio without text and without
            // a word about it, so it counts as a dropped connection.
            guard isEnding else { throw MistralTranscriptionError.connectionLost }
            let complete = (text ?? transcript).trimmingCharacters(in: .whitespacesAndNewlines)
            finalText = complete
            finalContinuation?.resume(returning: complete)
            finalContinuation = nil
            close()
        case .failure(let error):
            throw error
        case .other:
            break
        }
    }

    private func fail(_ error: Error) {
        guard terminalError == nil, finalText == nil else { return }
        let mapped = MistralErrorMapping.error(for: error)
        terminalError = mapped
        resumeWaiters(throwing: mapped)
        close()
        if !(mapped is CancellationError) { onFailure(mapped) }
    }

    private func resumeWaiters(throwing error: Error) {
        readyContinuation?.resume(throwing: error)
        readyContinuation = nil
        finalContinuation?.resume(throwing: error)
        finalContinuation = nil
    }
}

// MARK: - 7. AUDIO STREAM
/// Takes audio from a capture callback without ever blocking it. A background task turns the
/// samples into 100 ms messages. A network that cannot keep up ends the stream instead of
/// growing memory, and the recording on disk stays the source of truth.
final class MistralRealtimeStream: @unchecked Sendable {
    static let maximumPendingBuffers = 256

    private let session: MistralRealtimeSession
    private let continuation: AsyncStream<[Float]>.Continuation
    private let readyTask: Task<Void, Error>
    private let uploadTask: Task<Void, Error>
    private let onFailure: @Sendable (Error) -> Void
    private let lock = NSLock()
    private var overflowed = false

    init(
        configuration: MistralRealtimeConfiguration,
        transport: any MistralRealtimeTransport = MistralWebSocketTransport(),
        onText: @escaping @Sendable (String) -> Void = { _ in },
        onFailure: @escaping @Sendable (Error) -> Void = { _ in }
    ) {
        let session = MistralRealtimeSession(
            configuration: configuration, transport: transport, onText: onText, onFailure: onFailure
        )
        self.session = session
        self.onFailure = onFailure
        let pair = AsyncStream<[Float]>.makeStream(bufferingPolicy: .bufferingOldest(Self.maximumPendingBuffers))
        continuation = pair.continuation
        let readyTask = Task { try await session.start() }
        self.readyTask = readyTask
        uploadTask = Task {
            try await readyTask.value
            var pending: [Float] = []
            for await samples in pair.stream {
                try Task.checkCancellation()
                pending.append(contentsOf: samples)
                guard pending.count >= MistralRealtimeProtocol.chunkSamples else { continue }
                try await session.append(MistralRealtimeProtocol.pcm16(pending))
                pending.removeAll(keepingCapacity: true)
            }
            try Task.checkCancellation()
            try await session.append(MistralRealtimeProtocol.pcm16(pending))
        }
    }

    func start() async throws { try await readyTask.value }

    func append(_ samples: [Float]) {
        guard case .dropped = continuation.yield(samples) else { return }
        let isFirst = lock.withLock { () -> Bool in
            defer { overflowed = true }
            return !overflowed
        }
        if isFirst { onFailure(MistralTranscriptionError.audioBackpressure) }
    }

    func finish() async throws -> String {
        continuation.finish()
        try await uploadTask.value
        guard !lock.withLock({ overflowed }) else { throw MistralTranscriptionError.audioBackpressure }
        return try await session.finish()
    }

    func cancel() {
        continuation.finish()
        readyTask.cancel()
        uploadTask.cancel()
        Task { [session] in await session.cancel() }
    }
}

// MARK: - 8. DICTATION SESSION
final class MistralHostedDictationSession: HostedDictationSession {
    private let stream: MistralRealtimeStream
    private let isStopped = OSAllocatedUnfairLock(initialState: false)
    let acceptsLiveAudio = true

    init(configuration: MistralRealtimeConfiguration, transport: any MistralRealtimeTransport = MistralWebSocketTransport()) {
        stream = MistralRealtimeStream(configuration: configuration, transport: transport)
    }

    func append(_ samples: [Float]) { stream.append(samples) }

    func finish(recordedWAVURL _: URL) async throws -> HostedDictationResult {
        let text: String
        do {
            text = try await stream.finish()
        } catch {
            // A plain cancellation means the person dropped the dictation, and this is not that.
            if isStopped.withLock({ $0 }) { throw MistralTranscriptionError.connectionLost }
            throw error
        }
        guard !text.isEmpty else { throw MistralTranscriptionError.noSpeech }
        return HostedDictationResult(text: text, backend: "mistral-realtime",
            model: MistralTranscription.realtimeModel, endpoint: MistralTranscription.realtimeURL.absoluteString)
    }

    func cancel() { stream.cancel() }

    /// Stops sending while the dictation goes on, so its recording is written on this Mac.
    func cancelForLocalFallback() {
        isStopped.withLock { $0 = true }
        stream.cancel()
    }
}

// MARK: - 9. MEETING LIVE TEXT ENGINE
/// Live text for one audio source of a meeting. One socket stays open across speech boundaries
/// and pauses, because a new handshake per sentence would lose its first words.
actor MistralMeetingPartialEngine: MeetingStreamingPartialEngine {
    nonisolated let partialDeliveryMode = MeetingStreamingPartialDeliveryMode.continuous
    /// The saved recording is what the finished transcript comes from, so live text never is.
    nonisolated let canSupplyFinalTranscript = false

    private struct Handlers: Sendable {
        var partial: (@Sendable (String) -> Void)?
        var failure: (@Sendable (Error) -> Void)?
        var earlyFailure: Error?
    }
    private final class HandlerBox: @unchecked Sendable {
        private let lock = NSLock()
        private var handlers = Handlers()

        func setPartial(_ handler: (@Sendable (String) -> Void)?) { lock.withLock { handlers.partial = handler } }

        /// A failure between the handshake and the hand-over is kept and delivered here.
        func setFailure(_ handler: (@Sendable (Error) -> Void)?) {
            let early = lock.withLock { () -> Error? in
                handlers.failure = handler
                guard handler != nil else { return nil }
                defer { handlers.earlyFailure = nil }
                return handlers.earlyFailure
            }
            if let early { handler?(early) }
        }

        func deliver(_ text: String) { lock.withLock { handlers.partial }?(text) }

        func fail(_ error: Error) {
            let handler = lock.withLock { () -> (@Sendable (Error) -> Void)? in
                if handlers.failure == nil { handlers.earlyFailure = error }
                return handlers.failure
            }
            handler?(error)
        }
    }

    private let box: HandlerBox
    private let stream: MistralRealtimeStream

    init(configuration: MistralRealtimeConfiguration, transport: any MistralRealtimeTransport = MistralWebSocketTransport()) {
        let box = HandlerBox()
        self.box = box
        stream = MistralRealtimeStream(
            configuration: configuration, transport: transport,
            onText: { box.deliver($0) }, onFailure: { box.fail($0) }
        )
    }

    func prepare() async throws { try await stream.start() }

    func setPartialHandler(_ handler: @escaping @Sendable (String) -> Void) async { box.setPartial(handler) }
    func setFailureHandler(_ handler: @escaping @Sendable (Error) -> Void) async { box.setFailure(handler) }

    func process(samples: [Float]) async throws { stream.append(samples) }

    func shutdown() async {
        box.setPartial(nil)
        box.setFailure(nil)
        stream.cancel()
    }

    static func makePair(
        configuration: MistralRealtimeConfiguration,
        transport: any MistralRealtimeTransport = MistralWebSocketTransport()
    ) async throws -> (mic: MeetingStreamingPartialEngine, system: MeetingStreamingPartialEngine) {
        let mic = MistralMeetingPartialEngine(configuration: configuration, transport: transport)
        let system = MistralMeetingPartialEngine(configuration: configuration, transport: transport)
        do {
            async let micReady: Void = mic.prepare()
            async let systemReady: Void = system.prepare()
            _ = try await (micReady, systemReady)
            return (mic, system)
        } catch {
            await mic.shutdown()
            await system.shutdown()
            throw error
        }
    }
}
