// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Transcription Client
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. TEMPORARY AUDIO
/// Where copies of a recording live while they are sent. The app and the command line tool each
/// have their own folder, so the app can empty its own at launch without taking a file away from
/// a command that is still sending.
public enum MistralWorkDirectory {
    public static let appName = "transcriber-mistral-audio"
    static let commandLineName = "transcriber-mistral-command-line"

    public static var app: URL { FileManager.default.temporaryDirectory.appendingPathComponent(appName, isDirectory: true) }
    public static var commandLine: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(commandLineName, isDirectory: true)
    }

    public static func prepare(_ directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
    }

    /// Clears what a crashed command left behind. A day is far longer than any upload may take.
    public static func removeStale(in directory: URL = commandLine, olderThan age: TimeInterval = 24 * 60 * 60, now: Date = Date()) {
        let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.contentModificationDateKey])
        for file in files ?? [] {
            guard let changed = try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
                  now.timeIntervalSince(changed) > age else { continue }
            try? FileManager.default.removeItem(at: file)
        }
    }
}

// MARK: - 3. TRANSPORT
public struct MistralHTTPResponse: Sendable {
    public let status: Int
    public let headers: [String: String]
    public let body: Data

    public init(status: Int, headers: [String: String] = [:], body: Data) {
        self.status = status
        self.headers = headers
        self.body = body
    }
}

/// The only way out of the client, so a test can stand in for the network completely.
public protocol MistralHTTPTransport: Sendable {
    /// Sends the request, streaming `bodyFile` from disk when one is given. `onUpload` receives
    /// the share of the body that has left this Mac, from 0 to 1.
    func send(
        _ request: URLRequest,
        bodyFile: URL?,
        onUpload: @escaping @Sendable (Double) -> Void
    ) async throws -> MistralHTTPResponse
}

// MARK: - 4. URL SESSION TRANSPORT
public final class MistralURLSessionTransport: NSObject, MistralHTTPTransport, URLSessionTaskDelegate, @unchecked Sendable {
    private let configuration: URLSessionConfiguration

    public override init() {
        // Ephemeral keeps audio, answers and the key out of the shared URL cache on disk.
        configuration = .ephemeral
        configuration.waitsForConnectivity = false
        // The service works through the whole recording before its first response byte.
        configuration.timeoutIntervalForRequest = 1_800
        configuration.timeoutIntervalForResource = 7_200
    }

    public func send(
        _ request: URLRequest,
        bodyFile: URL?,
        onUpload: @escaping @Sendable (Double) -> Void
    ) async throws -> MistralHTTPResponse {
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        let delegate = UploadDelegate(onUpload: onUpload)
        let (body, response): (Data, URLResponse)
        if let bodyFile {
            (body, response) = try await session.upload(for: request, fromFile: bodyFile, delegate: delegate)
        } else {
            (body, response) = try await session.data(for: request, delegate: delegate)
        }
        guard let http = response as? HTTPURLResponse else { throw MistralTranscriptionError.unreadableResponse }
        let headers = http.allHeaderFields.reduce(into: [String: String]()) { result, entry in
            if let name = entry.key as? String { result[name] = "\(entry.value)" }
        }
        return MistralHTTPResponse(status: http.statusCode, headers: headers, body: body)
    }

    private final class UploadDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        private let onUpload: @Sendable (Double) -> Void

        init(onUpload: @escaping @Sendable (Double) -> Void) { self.onUpload = onUpload }

        func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64,
                        totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
            guard totalBytesExpectedToSend > 0 else { return }
            onUpload(min(1, Double(totalBytesSent) / Double(totalBytesExpectedToSend)))
        }

        /// A redirect could carry audio and the key to another host, so none is followed.
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest) async -> URLRequest? { nil }
    }
}

// MARK: - 5. PROGRESS
public enum MistralTranscriptionProgress: Equatable, Sendable {
    /// Share of the audio that has been sent, from 0 to 1.
    case sending(Double)
    /// The whole file is there and the service is working on it.
    case transcribing
    case waitingToRetry(seconds: TimeInterval)
}

// MARK: - 6. CLIENT
public struct MistralTranscriptionClient: Sendable {
    private let apiKey: String
    private let transport: any MistralHTTPTransport
    private let retryPolicy: MistralRetryPolicy
    private let workDirectory: URL
    private let sleep: @Sendable (TimeInterval) async throws -> Void

    public init(
        apiKey: String,
        transport: any MistralHTTPTransport = MistralURLSessionTransport(),
        retryPolicy: MistralRetryPolicy = MistralRetryPolicy(),
        workDirectory: URL = MistralWorkDirectory.commandLine,
        sleep: @escaping @Sendable (TimeInterval) async throws -> Void = { seconds in
            try await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
        }
    ) {
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        self.transport = transport
        self.retryPolicy = retryPolicy
        self.workDirectory = workDirectory
        self.sleep = sleep
    }

    // MARK: TRANSCRIBE
    public func transcribe(
        fileURL: URL,
        options: MistralTranscriptionOptions = MistralTranscriptionOptions(),
        progress: @escaping @Sendable (MistralTranscriptionProgress) -> Void = { _ in }
    ) async throws -> MistralTranscript {
        guard !apiKey.isEmpty else { throw MistralTranscriptionError.missingKey }
        guard let size = try? FileManager.default.attributesOfItem(atPath: fileURL.path)[.size] as? NSNumber,
              size.int64Value > 0 else { throw MistralTranscriptionError.unsupportedFile }
        guard size.int64Value <= MistralTranscription.maximumFileBytes else {
            throw MistralTranscriptionError.fileTooLarge
        }
        let boundary = "transcriber-\(UUID().uuidString)"
        try MistralWorkDirectory.prepare(workDirectory)
        let body = try MistralMultipartBody.write(fields: options.formFields, fileURL: fileURL, boundary: boundary,
                                                  directory: workDirectory)
        defer { try? FileManager.default.removeItem(at: body) }

        var request = authorizedRequest(MistralTranscription.transcriptionsURL)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        let response = try await perform(request, bodyFile: body, progress: progress)
        guard let transcript = try? JSONDecoder().decode(MistralTranscript.self, from: response.body) else {
            throw MistralTranscriptionError.unreadableResponse
        }
        return transcript
    }

    // MARK: CONNECTION CHECK
    /// Asks which models the key can use. No audio leaves this Mac.
    public func checkConnection() async throws {
        guard !apiKey.isEmpty else { throw MistralTranscriptionError.missingKey }
        let request = authorizedRequest(MistralTranscription.modelsURL)
        let response = try await perform(request, bodyFile: nil, progress: { _ in })
        guard let json = try? JSONSerialization.jsonObject(with: response.body),
              json is [Any] || (json as? [String: Any])?["data"] is [Any] else {
            throw MistralTranscriptionError.unreadableResponse
        }
    }

    // MARK: REQUEST LOOP
    private func authorizedRequest(_ url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private func perform(
        _ request: URLRequest,
        bodyFile: URL?,
        progress: @escaping @Sendable (MistralTranscriptionProgress) -> Void
    ) async throws -> MistralHTTPResponse {
        var attempt = 1
        while true {
            do {
                try Task.checkCancellation()
                if bodyFile != nil { progress(.sending(0)) }
                let response = try await transport.send(request, bodyFile: bodyFile) { fraction in
                    guard bodyFile != nil else { return }
                    progress(fraction >= 1 ? .transcribing : .sending(fraction))
                }
                try Task.checkCancellation()
                guard (200..<300).contains(response.status) else {
                    throw MistralErrorMapping.error(
                        status: response.status, headers: response.headers, body: response.body, redacting: apiKey
                    )
                }
                return response
            } catch {
                try Task.checkCancellation()
                let mapped = MistralErrorMapping.error(for: error)
                guard let delay = retryPolicy.delay(after: mapped, attempt: attempt) else { throw mapped }
                progress(.waitingToRetry(seconds: delay))
                try await sleep(delay)
                attempt += 1
            }
        }
    }
}

// MARK: - 7. MULTIPART BODY
/// Builds the form on disk, because an hour of audio must not be held in memory to be sent.
enum MistralMultipartBody {
    private static let copyBytes = 1 << 20

    static func write(
        fields: [(name: String, value: String)],
        fileURL: URL,
        boundary: String,
        directory: URL
    ) throws -> URL {
        let output = directory.appendingPathComponent("mistral-upload-\(UUID().uuidString)")
        guard FileManager.default.createFile(atPath: output.path, contents: nil,
                                             attributes: [.posixPermissions: 0o600]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        do {
            let writer = try FileHandle(forWritingTo: output)
            defer { try? writer.close() }
            for field in fields {
                try writer.write(contentsOf: Data(
                    "--\(boundary)\r\nContent-Disposition: form-data; name=\"\(field.name)\"\r\n\r\n\(field.value)\r\n".utf8
                ))
            }
            // The real file name can hold a meeting title, so the form only names its type.
            let suffix = fileURL.pathExtension.lowercased()
            let name = suffix.isEmpty ? "audio" : "audio.\(suffix)"
            try writer.write(contentsOf: Data(
                "--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"\(name)\"\r\nContent-Type: \(contentType(suffix))\r\n\r\n".utf8
            ))
            let reader = try FileHandle(forReadingFrom: fileURL)
            defer { try? reader.close() }
            while let chunk = try reader.read(upToCount: copyBytes), !chunk.isEmpty {
                try Task.checkCancellation()
                try writer.write(contentsOf: chunk)
            }
            try writer.write(contentsOf: Data("\r\n--\(boundary)--\r\n".utf8))
            return output
        } catch {
            try? FileManager.default.removeItem(at: output)
            throw error
        }
    }

    static func contentType(_ pathExtension: String) -> String {
        switch pathExtension {
        case "wav": return "audio/wav"
        case "mp3": return "audio/mpeg"
        case "m4a", "mp4": return "audio/mp4"
        case "flac": return "audio/flac"
        case "ogg", "opus": return "audio/ogg"
        case "webm": return "audio/webm"
        default: return "application/octet-stream"
        }
    }
}
