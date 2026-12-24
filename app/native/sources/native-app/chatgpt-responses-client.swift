// ───────────────────────────────────────────────────────────────
// MODULE: ChatGPT Responses Client
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. CHATGPT RESPONSES ERROR
enum ChatGPTResponsesError: LocalizedError {
    case backendFailed(statusCode: Int, message: String)
    /// The reply stopped before its own end, so the text misses words.
    case incompleteReply(ProviderStopReason)
    /// The stream closed before the answer was finished, so nothing says the text is whole.
    case streamEnded
    /// The connection was lost or timed out inside the answer. The cause stays with it,
    /// because a timeout has its own retry limit and its own message.
    case connectionLost(URLError)
    /// The provider reported a failure after it had accepted the request.
    case replyFailed(code: String?, message: String)

    var errorDescription: String? {
        switch self {
        case let .backendFailed(statusCode, message):
            return "ChatGPT failed with status \(statusCode). \(message)"
        case .incompleteReply(.lengthLimit):
            return "ChatGPT reached its length limit before the text was finished, so the reply was not used."
        case .incompleteReply:
            return "ChatGPT stopped before the text was finished, so the reply was not used."
        case .streamEnded, .connectionLost:
            return "The connection to ChatGPT ended before the text was finished, so the reply was not used."
        case let .replyFailed(_, message):
            return "ChatGPT could not finish its reply. \(message)"
        }
    }
}

// MARK: - 3. CHATGPT RESPONSES TRANSPORT
/// Shared request construction for ChatGPT-authenticated Responses calls.
///
/// Skilled Transcriber routes its existing ChatGPT OAuth credentials to the Codex
/// inference lane. That direct third-party contract is compatibility-sensitive, so
/// keep request metadata centralized and the client identity honest: these headers
/// describe Skilled Transcriber and never impersonate an official Codex client. WHAM
/// remains available only as an explicit, process-level emergency rollback.
enum ChatGPTResponsesTransport {
    enum Backend: Equatable {
        case codex
        case wham

        var responsesURL: URL {
            switch self {
            case .codex:
                return URL(string: "https://chatgpt.com/backend-api/codex/responses")!
            case .wham:
                return URL(string: "https://chatgpt.com/backend-api/wham/responses")!
            }
        }
    }

    static let environmentKey = "TRANSCRIBER_CHATGPT_TRANSPORT"
    static let requestTimeout: TimeInterval = 120
    static let resourceTimeout: TimeInterval = 180
    static let originator = "skilled-transcriber"

    static func sessionConfiguration() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = requestTimeout
        // Request timeout alone resets as bytes arrive: SSE heartbeats can otherwise
        // hold a chat open for the system default resource timeout of seven days.
        configuration.timeoutIntervalForResource = resourceTimeout
        configuration.urlCache = nil
        configuration.waitsForConnectivity = false
        return configuration
    }

    static func selectedBackend(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> Backend {
        let requested = environment[environmentKey]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return requested == "wham" ? .wham : .codex
    }

    static func makeRequest(
        body: [String: Any],
        token: String,
        accountId: String,
        appVersion: String = AppIdentity.marketingVersion,
        sessionID: UUID = UUID(),
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) throws -> URLRequest {
        let backend = selectedBackend(environment: environment)
        var request = URLRequest(url: backend.responsesURL)
        request.timeoutInterval = requestTimeout
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if !accountId.isEmpty {
            request.setValue(accountId, forHTTPHeaderField: "ChatGPT-Account-Id")
        }
        if backend == .codex {
            request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
            request.setValue(originator, forHTTPHeaderField: "originator")
            request.setValue("\(AppIdentity.displayName)/\(appVersion)", forHTTPHeaderField: "User-Agent")
            request.setValue(sessionID.uuidString.lowercased(), forHTTPHeaderField: "session_id")
        }
        var supportedBody = body
        if backend == .codex {
            // ChatGPT's Codex endpoint rejects this public Responses API field.
            supportedBody.removeValue(forKey: "max_output_tokens")
        }
        request.httpBody = try ChatFileReader.requestData(supportedBody)
        return request
    }
}

// MARK: - 4. CHATGPT REASONING SUMMARY ACCUMULATOR
/// Collect only provider-designated reasoning summaries. Raw reasoning text,
/// encrypted reasoning, and unrelated output events never enter this display channel.
struct ChatGPTReasoningSummaryAccumulator {
    private struct Key: Hashable {
        let itemID: String
        let summaryIndex: Int
    }
    private struct Part {
        let outputIndex: Int
        var text: String
        var isDone: Bool
    }
    private var parts: [Key: Part] = [:]
    private var completedItems: Set<String> = []
    private(set) var text = ""

    mutating func apply(_ payload: [String: Any]) -> Bool {
        guard let type = payload["type"] as? String,
              let outputIndex = payload["output_index"] as? Int, outputIndex >= 0 else { return false }
        if type == "response.output_item.done" {
            guard let item = payload["item"] as? [String: Any], item["type"] as? String == "reasoning",
                  let itemID = item["id"] as? String, !itemID.isEmpty,
                  let summary = item["summary"] as? [[String: Any]],
                  completedItems.contains(itemID) || completedItems.count < 32 else { return false }
            // The final item contains only public summary_text parts here. Never
            // consult content (raw reasoning) or encrypted_content.
            parts = parts.filter { $0.key.itemID != itemID }
            for (index, entry) in summary.prefix(32).enumerated() {
                guard entry["type"] as? String == "summary_text", let fragment = entry["text"] as? String else { continue }
                store(itemID: itemID, index: index, outputIndex: outputIndex, fragment: fragment, isDelta: false)
            }
            completedItems.insert(itemID)
        } else {
            guard let itemID = payload["item_id"] as? String, !itemID.isEmpty,
                  let index = payload["summary_index"] as? Int, (0..<32).contains(index),
                  !completedItems.contains(itemID) else { return false }
            let fragment: String
            let isDelta = type == "response.reasoning_summary_text.delta"
            switch type {
            case "response.reasoning_summary_text.delta", "response.reasoning_summary_text.done":
                guard let value = payload[isDelta ? "delta" : "text"] as? String else { return false }
                fragment = value
            case "response.reasoning_summary_part.done":
                guard let part = payload["part"] as? [String: Any], part["type"] as? String == "summary_text",
                      let value = part["text"] as? String else { return false }
                fragment = value
            default: return false
            }
            store(itemID: itemID, index: index, outputIndex: outputIndex, fragment: fragment, isDelta: isDelta)
        }
        let updated = String(parts.sorted {
            if $0.value.outputIndex != $1.value.outputIndex { return $0.value.outputIndex < $1.value.outputIndex }
            if $0.key.summaryIndex != $1.key.summaryIndex { return $0.key.summaryIndex < $1.key.summaryIndex }
            return $0.key.itemID < $1.key.itemID
        }.map { $0.value.text }.filter { !$0.isEmpty }.joined(separator: "\n\n").prefix(6_000))
        guard updated != text else { return false }
        text = updated
        return true
    }

    private mutating func store(itemID: String, index: Int, outputIndex: Int, fragment: String, isDelta: Bool) {
        let key = Key(itemID: itemID, summaryIndex: index)
        let previous = parts[key]
        guard previous != nil || parts.count < 32,
              previous == nil || previous?.outputIndex == outputIndex,
              !isDelta || previous?.isDone != true else { return }
        let bounded = String(fragment.prefix(6_000))
        let content = isDelta ? String(((previous?.text ?? "") + bounded).prefix(6_000)) : bounded
        parts[key] = Part(outputIndex: outputIndex, text: content, isDone: !isDelta)
    }
}

// MARK: - 5. CHATGPT ANSWER ITEMS
/// Collects the finished messages of a stream. The server closes each message with
/// its own event that carries the whole text, so an answer can be known to be whole
/// when the event that closes the reply never arrives.
struct ChatGPTAnswerItems {
    private var messages: [[String: Any]] = []
    /// True while the last thing the stream did was finish an answer message.
    private(set) var endsWithWholeAnswer = false
    /// True when the server closed an answer message and called it unfinished.
    private(set) var hasCutMessage = false

    /// The text of the finished answer messages, without commentary.
    var text: String {
        ChatGPTResponsesClient.extractOutputText(from: ["output": messages]) ?? ""
    }

    mutating func apply(_ payload: [String: Any]) throws {
        switch payload["type"] as? String {
        case "response.output_item.done":
            endsWithWholeAnswer = false
            // Commentary comes before the answer and is not the answer.
            guard let item = payload["item"] as? [String: Any], item["type"] as? String == "message",
                  item["phase"] as? String != "commentary" else { return }
            // The message itself says when it was refused, before the reply closes.
            guard ProviderStopReason.openAIResponses(["output": [item]]) == .finished else {
                throw ChatGPTResponsesError.incompleteReply(.interrupted)
            }
            // A message without a status counts as finished, as a reply without a reason does.
            guard ["completed", nil].contains(item["status"] as? String) else {
                hasCutMessage = true
                return
            }
            guard messages.count < 256 else { return }
            messages.append(item)
            endsWithWholeAnswer = !text.isEmpty
        case "response.output_item.added", "response.output_text.delta":
            endsWithWholeAnswer = false
        default:
            break
        }
    }
}

// MARK: - 6. CHATGPT RESPONSES CLIENT
enum ChatGPTResponsesClient {
    static func respond(
        systemPrompt: String,
        userPrompt: String,
        model: String,
        maxOutputTokens: Int? = nil,
        reasoningEffort: ReasoningEffort? = nil,
        sessionID: UUID = UUID(),
        onReasoningSummary: (@Sendable (String) async -> Void)? = nil,
        images: [ChatImageInput] = [],
        needsWholeAnswer: Bool = false,
        logCategory: String
    ) async throws -> String {
        try Task.checkCancellation()
        let (token, accountId) = try await ChatGPTAuthManager.shared.validAccessToken()
        try Task.checkCancellation()
        let body = requestBody(
            systemPrompt: systemPrompt,
            userPrompt: userPrompt,
            model: model,
            maxOutputTokens: maxOutputTokens,
            reasoningEffort: reasoningEffort,
            includeReasoningSummary: onReasoningSummary != nil, images: images
        )

        let request = try ChatGPTResponsesTransport.makeRequest(
            body: body,
            token: token,
            accountId: accountId,
            sessionID: sessionID
        )

        let session = URLSession(configuration: ChatGPTResponsesTransport.sessionConfiguration())
        defer { session.invalidateAndCancel() }
        let (bytes, response) = try await session.bytes(for: request)
        let httpStatus = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard httpStatus == 200 else {
            var errorData = Data()
            for try await byte in bytes {
                try Task.checkCancellation()
                guard errorData.count < 8_192 else { break }
                errorData.append(byte)
            }
            let message = extractErrorMessage(from: errorData)
                ?? String(data: errorData, encoding: .utf8)
                ?? "(unknown)"
            fputs("[\(logCategory)] ChatGPT Responses: HTTP \(httpStatus)\n", stderr)
            throw ChatGPTResponsesError.backendFailed(statusCode: httpStatus, message: message)
        }

        let text = try await collectReply(
            from: bytes.lines, httpStatus: httpStatus, needsWholeAnswer: needsWholeAnswer,
            onReasoningSummary: onReasoningSummary
        )
        fputs("[\(logCategory)] ChatGPT Responses: collected \(text.count) chars\n", stderr)
        return text
    }

    /// Reads the event stream and returns its text only when the reply is whole. A
    /// reply that stopped early looks like a finished one, only shorter, and its
    /// caller would replace the dictated words or save half a summary.
    ///
    /// `response.completed` says so for the reply. When the stream ends without it, a
    /// finished answer message with nothing after it says the same. Text that takes the place
    /// of other text needs the event itself, because a second message can follow the first.
    static func collectReply<Lines: AsyncSequence>(
        from lines: Lines,
        httpStatus: Int,
        needsWholeAnswer: Bool = false,
        onReasoningSummary: (@Sendable (String) async -> Void)? = nil
    ) async throws -> String where Lines.Element == String {
        var deltaText = ""
        var finalText = ""
        var isCompleted = false
        var answer = ChatGPTAnswerItems()
        var reasoningSummary = ChatGPTReasoningSummaryAccumulator()
        // Before its first words an answer cannot be cut. The request then simply failed.
        var hasBegun: Bool { !deltaText.isEmpty || !answer.text.isEmpty || answer.hasCutMessage }
        do {
            for try await line in lines {
                try Task.checkCancellation()
                guard line.hasPrefix("data:") else { continue }
                let jsonString = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
                if jsonString == "[DONE]" { break }
                let payload: [String: Any]?
                do {
                    payload = try decodeStreamPayload(jsonString, httpStatus: httpStatus)
                } catch {
                    // The closing event repeats the whole reply, so a connection that
                    // drops there leaves half a line behind a finished answer.
                    if answer.endsWithWholeAnswer { break }
                    // Half a line inside the answer is where the stream was cut.
                    throw hasBegun ? ChatGPTResponsesError.streamEnded : error
                }
                guard let json = payload else { continue }
                isCompleted = try isCompletedEvent(json)

                try Task.checkCancellation()
                if reasoningSummary.apply(json) {
                    await onReasoningSummary?(reasoningSummary.text)
                }
                applyStreamPayload(json, deltaText: &deltaText, finalText: &finalText)
                try answer.apply(json)
                guard deltaText.utf8.count <= 256_000, finalText.utf8.count <= 256_000, answer.text.utf8.count <= 256_000 else {
                    throw ChatGPTResponsesError.backendFailed(statusCode: httpStatus, message: "ChatGPT response exceeded the supported size.")
                }
                if isCompleted { break }
            }
        } catch let error as URLError where error.code != .cancelled && hasBegun {
            // A connection lost after the whole answer takes nothing of it away.
            guard answer.endsWithWholeAnswer else { throw ChatGPTResponsesError.connectionLost(error) }
        }

        try Task.checkCancellation()
        guard !answer.hasCutMessage else { throw ChatGPTResponsesError.incompleteReply(.interrupted) }
        // `[DONE]` or a closed connection alone does not say that the text is whole.
        guard isCompleted || (answer.endsWithWholeAnswer && !needsWholeAnswer) else { throw ChatGPTResponsesError.streamEnded }
        // The closing event can leave the text out. The messages then hold it without
        // the commentary that the loose pieces mix in.
        let messageText = answer.endsWithWholeAnswer ? answer.text : ""
        return accumulatedOutputText(deltaText: deltaText, finalText: finalText.isEmpty ? messageText : finalText)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// True for the event that ends a whole reply. Throws for the events that end
    /// a reply early, and false means the reply goes on.
    private static func isCompletedEvent(_ payload: [String: Any]) throws -> Bool {
        let response = payload["response"] as? [String: Any] ?? [:]
        switch payload["type"] as? String {
        case "response.completed":
            // The status can be left out here. One that is present has to agree.
            if let status = response["status"] as? String, status != "completed" {
                throw ChatGPTResponsesError.incompleteReply(earlyStopReason(response))
            }
            guard ProviderStopReason.openAIResponses(response) == .finished else {
                throw ChatGPTResponsesError.incompleteReply(.interrupted)
            }
            return true
        case "response.incomplete":
            throw ChatGPTResponsesError.incompleteReply(earlyStopReason(response))
        case "response.failed", "error":
            let error = (response["error"] ?? payload["error"]) as? [String: Any] ?? payload
            let message = (error["message"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            throw ChatGPTResponsesError.replyFailed(
                code: error["code"] as? String ?? error["type"] as? String,
                message: String((message ?? "The provider reported a failed response.").prefix(800))
            )
        default:
            return false
        }
    }

    private static func earlyStopReason(_ response: [String: Any]) -> ProviderStopReason {
        var response = response
        response["status"] = "incomplete"
        return ProviderStopReason.openAIResponses(response)
    }

    static func respondNative(_ input: MeetingNativeToolRequest) async throws -> MeetingNativeToolResponse {
        try Task.checkCancellation()
        let (token, accountId) = try await ChatGPTAuthManager.shared.validAccessToken()
        try Task.checkCancellation()
        let body = try MeetingNativeToolTransport.requestBody(input, stream: true)
        let request = try ChatGPTResponsesTransport.makeRequest(body: body, token: token,
            accountId: accountId, sessionID: input.base.sessionID)
        let session = URLSession(configuration: ChatGPTResponsesTransport.sessionConfiguration())
        defer { session.invalidateAndCancel() }
        let (bytes, response) = try await session.bytes(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw MeetingTextGenerationError.failed(status) }
        var summary = ChatGPTReasoningSummaryAccumulator()
        var output = MeetingNativeResponseAccumulator(maximumArgumentBytes: input.maximumArgumentBytes)
        var received = 0
        for try await line in bytes.lines {
            try Task.checkCancellation()
            received += line.utf8.count
            guard received <= 8_388_608, line.utf8.count <= MeetingNativeToolTransport.maximumResponseBytes else {
                throw MeetingTextGenerationError.emptyResponse
            }
            guard line.hasPrefix("data:") else { continue }
            let raw = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            if raw == "[DONE]" { break }
            guard let payload = try decodeStreamPayload(raw, httpStatus: status) else { continue }
            if summary.apply(payload) { await input.base.onReasoningSummary?(summary.text) }
            try Task.checkCancellation()
            if let completed = try output.apply(payload) { return completed }
        }
        // Partial deltas are never a completed native tool call or final answer.
        throw MeetingTextGenerationError.emptyResponse
    }

    static func requestBody(
        systemPrompt: String,
        userPrompt: String,
        model: String,
        maxOutputTokens: Int? = nil,
        reasoningEffort: ReasoningEffort? = nil,
        includeReasoningSummary: Bool = false,
        images: [ChatImageInput] = []
    ) -> [String: Any] {
        var body: [String: Any] = [
            "model": model,
            "store": false,
            "stream": true,
            "instructions": systemPrompt,
            "input": [[
                "role": "user",
                "content": [["type": "input_text", "text": userPrompt]] + images.map(\.responsesContent),
            ] as [String: Any]],
        ]
        if let effort = ReasoningEffortPolicy.apiValue(for: model, preferred: reasoningEffort) {
            var reasoning = ["effort": effort]
            if includeReasoningSummary, effort != "none" { reasoning["summary"] = "auto" }
            body["reasoning"] = reasoning
        }
        if let maxOutputTokens, maxOutputTokens > 0 {
            body["max_output_tokens"] = maxOutputTokens
        }
        return body
    }

    static func applyStreamPayload(_ payload: [String: Any], deltaText: inout String, finalText: inout String) {
        if let delta = extractOutputTextDelta(from: payload) {
            deltaText += delta
            return
        }

        if let outputText = extractOutputText(from: payload), !outputText.isEmpty {
            finalText = outputText
        }
    }

    static func accumulatedOutputText(deltaText: String, finalText: String) -> String {
        finalText.isEmpty ? deltaText : finalText
    }

    static func decodeStreamPayload(_ jsonString: String, httpStatus: Int) throws -> [String: Any]? {
        let trimmed = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if shouldIgnoreNonJSONStreamPayload(trimmed) { return nil }
        guard
            let data = trimmed.data(using: .utf8),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            throw ChatGPTResponsesError.backendFailed(
                statusCode: httpStatus,
                message: "Malformed ChatGPT stream payload."
            )
        }
        return json
    }

    private static func shouldIgnoreNonJSONStreamPayload(_ payload: String) -> Bool {
        switch payload.lowercased() {
        case "ping", "heartbeat", "keep-alive":
            return true
        default:
            return false
        }
    }

    static func extractOutputText(from payload: [String: Any]) -> String? {
        // Codex may emit commentary before its terminal answer. Prefer the
        // declared final assistant message over convenience text that joins both.
        if let finalAnswer = extractFinalAssistantAnswer(from: payload) { return finalAnswer }
        if let outputText = payload["output_text"] as? String, !outputText.isEmpty {
            return outputText
        }
        if let response = payload["response"] as? [String: Any],
           let responseText = extractOutputText(from: response) {
            return responseText
        }
        if let outputText = extractText(fromOutput: payload["output"]) {
            return outputText
        }
        if let contentText = extractText(fromContent: payload["content"]) {
            return contentText
        }
        return nil
    }

    static func extractOutputTextDelta(from payload: [String: Any]) -> String? {
        guard
            (payload["type"] as? String) == "response.output_text.delta",
            let delta = payload["delta"] as? String,
            !delta.isEmpty
        else {
            return nil
        }
        return delta
    }

    private static func extractFinalAssistantAnswer(from payload: [String: Any]) -> String? {
        if let response = payload["response"] as? [String: Any],
           let answer = extractFinalAssistantAnswer(from: response) { return answer }
        let items: [[String: Any]]
        if let output = payload["output"] as? [[String: Any]] { items = output }
        else if let output = payload["output"] as? [String: Any] { items = [output] }
        else { return nil }
        // `phase` is optional in the Codex Responses protocol. When absent,
        // extractOutputText retains the existing legacy response handling.
        guard let item = items.last(where: {
            $0["type"] as? String == "message" &&
            $0["role"] as? String == "assistant" &&
            $0["phase"] as? String == "final_answer"
        }) else { return nil }
        let text = extractText(fromContent: item["content"]) ?? (item["text"] as? String)
        return text.flatMap { $0.isEmpty ? nil : $0 }
    }

    private static func extractText(fromOutput output: Any?) -> String? {
        guard let output else { return nil }
        if let outputText = output as? String, !outputText.isEmpty {
            return outputText
        }
        if let item = output as? [String: Any] {
            guard item["type"] as? String != "reasoning" else { return nil }
            return extractText(fromContent: item["content"]) ?? (item["text"] as? String)
        }
        if let items = output as? [[String: Any]] {
            let parts = items.compactMap { item -> String? in
                guard item["type"] as? String != "reasoning" else { return nil }
                return extractText(fromContent: item["content"]) ?? (item["text"] as? String)
            }
            let joined = parts.joined(separator: "")
            return joined.isEmpty ? nil : joined
        }
        return nil
    }

    private static func extractText(fromContent content: Any?) -> String? {
        guard let content else { return nil }
        if let text = content as? String, !text.isEmpty {
            return text
        }
        if let item = content as? [String: Any] {
            if let text = item["text"] as? String, !text.isEmpty { return text }
            if let text = item["content"] as? String, !text.isEmpty { return text }
            if let nested = item["text"] as? [String: Any],
               let value = nested["value"] as? String,
               !value.isEmpty {
                return value
            }
        }
        if let items = content as? [[String: Any]] {
            let parts = items.compactMap { item -> String? in
                if let text = item["text"] as? String, !text.isEmpty { return text }
                if let text = item["content"] as? String, !text.isEmpty { return text }
                if let nested = item["text"] as? [String: Any],
                   let value = nested["value"] as? String,
                   !value.isEmpty {
                    return value
                }
                return nil
            }
            let joined = parts.joined(separator: "")
            return joined.isEmpty ? nil : joined
        }
        return nil
    }

    private static func extractErrorMessage(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let error = json["error"] as? [String: Any] {
            if let message = error["message"] as? String, !message.isEmpty { return message }
            if let code = error["code"] as? String, !code.isEmpty { return code }
            return String(describing: error)
        }
        if let message = json["message"] as? String, !message.isEmpty { return message }
        if let detail = json["detail"] as? String, !detail.isEmpty { return detail }
        return nil
    }
}
