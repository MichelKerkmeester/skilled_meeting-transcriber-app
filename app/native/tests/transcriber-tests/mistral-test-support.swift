// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Test Support
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stand-ins for the Mistral service. Every answer here is written by hand and every sound is a
// generated tone, so no test sends audio or needs a key.
import AVFoundation
import Foundation
import TranscriberCore
@testable import TranscriberApp

let mistralTestKey = "synthetic-key-0000"

/// Answers HTTP requests from a script and keeps what was sent.
final class StubMistralHTTP: MistralHTTPTransport, @unchecked Sendable {
    struct Sent: Sendable {
        let url: URL?
        let method: String?
        let authorization: String?
        let contentType: String?
        let body: Data
        var text: String { String(decoding: body, as: UTF8.self) }
    }

    private let lock = NSLock()
    private var answers: [Result<MistralHTTPResponse, Error>]
    private var requests: [Sent] = []
    /// Runs while a request is on its way, for an edit or a stop in the middle of one.
    var whileSending: (@Sendable () async throws -> Void)?
    var sent: [Sent] { lock.withLock { requests } }

    init(_ answers: [Result<MistralHTTPResponse, Error>]) { self.answers = answers }

    convenience init(json: String...) {
        self.init(json.map { .success(MistralHTTPResponse(status: 200, body: Data($0.utf8))) })
    }

    func send(_ request: URLRequest, bodyFile: URL?, onUpload: @escaping @Sendable (Double) -> Void) async throws -> MistralHTTPResponse {
        let body = try bodyFile.map { try Data(contentsOf: $0) } ?? Data()
        onUpload(0.5)
        defer { onUpload(1) }
        let answer = lock.withLock { () -> Result<MistralHTTPResponse, Error> in
            requests.append(Sent(url: request.url, method: request.httpMethod,
                                 authorization: request.value(forHTTPHeaderField: "Authorization"),
                                 contentType: request.value(forHTTPHeaderField: "Content-Type"), body: body))
            return answers.isEmpty ? .failure(URLError(.badServerResponse)) : answers.removeFirst()
        }
        try await whileSending?()
        return try answer.get()
    }

    static func status(_ status: Int, headers: [String: String] = [:], body: String = "{}") -> Result<MistralHTTPResponse, Error> {
        .success(MistralHTTPResponse(status: status, headers: headers, body: Data(body.utf8)))
    }
}

/// One scripted socket. It greets, confirms the settings and lets a test push any event.
final class StubMistralSocket: MistralRealtimeConnection, @unchecked Sendable {
    private let lock = NSLock()
    private var messages: [String] = []
    private var isClosed = false
    private let stream: AsyncThrowingStream<String, Error>
    private let continuation: AsyncThrowingStream<String, Error>.Continuation
    private let answersEnd: String?
    var sent: [String] { lock.withLock { messages } }
    var closed: Bool { lock.withLock { isClosed } }

    init(answersEnd: String? = nil) {
        self.answersEnd = answersEnd
        (stream, continuation) = AsyncThrowingStream<String, Error>.makeStream()
        continuation.yield(#"{"type":"session.created"}"#)
    }

    func push(_ event: String) { continuation.yield(event) }
    func drop() { continuation.finish(throwing: URLError(.networkConnectionLost)) }

    func send(_ text: String) async throws {
        lock.withLock { messages.append(text) }
        if text.contains("session.update") { continuation.yield(#"{"type":"session.updated"}"#) }
        if text.contains("input_audio.end"), let answersEnd { continuation.yield(answersEnd) }
    }

    func receive() async throws -> String {
        for try await message in stream { return message }
        throw URLError(.networkConnectionLost)
    }

    func close() {
        lock.withLock { isClosed = true }
        continuation.finish()
    }
}

final class StubMistralSockets: MistralRealtimeTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var opened: [StubMistralSocket] = []
    private var requested: [URLRequest] = []
    private let answersEnd: String?
    var sockets: [StubMistralSocket] { lock.withLock { opened } }
    var requests: [URLRequest] { lock.withLock { requested } }

    init(answersEnd: String? = nil) { self.answersEnd = answersEnd }

    func connect(_ request: URLRequest) -> any MistralRealtimeConnection {
        let socket = StubMistralSocket(answersEnd: answersEnd)
        lock.withLock { opened.append(socket); requested.append(request) }
        return socket
    }
}

enum MistralTestAudio {
    /// A stereo or mono WAV of plain tones. A level of zero writes true silence.
    static func write(levels: [Float], seconds: Double = 1, in directory: URL) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("tone-\(UUID().uuidString).wav")
        let format = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: AVAudioChannelCount(levels.count))!
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = AVAudioFrameCount(16_000 * seconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        for (channel, level) in levels.enumerated() {
            for frame in 0..<Int(frames) {
                buffer.floatChannelData![channel][frame] = level * sin(Float(frame) * 440 * 2 * .pi / 16_000)
            }
        }
        try file.write(from: buffer)
        return url
    }
}

/// Polls without a fixed sleep, for work that finishes on another task.
// Returns as soon as the condition holds. The long limit is for a machine that runs other
// builds next to the tests, where a pass of a second can take most of a minute.
func eventually(_ seconds: Double = 120, _ condition: @MainActor () -> Bool) async -> Bool {
    let end = Date().addingTimeInterval(seconds)
    while Date() < end {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return await condition()
}
