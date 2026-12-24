// ───────────────────────────────────────────────────────────────
// MODULE: Ollama Context Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Chooses the context size a request sends to an Ollama server.
///
/// Without `num_ctx` the server uses its own default and drops the start of a
/// longer prompt without a word, so a long text needs a size that holds it.
public enum OllamaContextPolicy {
    /// What `/api/show` says about a model. Both values can be missing.
    public struct Limits: Equatable, Sendable {
        public let maximum: Int?
        public let configured: Int?

        public init(maximum: Int? = nil, configured: Int? = nil) {
            self.maximum = maximum
            self.configured = configured
        }
    }

    /// A request that fits this size is sent without one, as before, because a
    /// changed size makes the server load the model again.
    public static let smallestServerDefault = 4_096
    private static let step = 4_096
    private static let templateReserve = 256
    private static let unspecifiedOutputReserve = 8_192

    /// Timestamps and names take many tokens for few letters, so this counts
    /// two and a half bytes per token instead of the usual four.
    public static func estimatedTokens(utf8Bytes: Int) -> Int {
        (max(utf8Bytes, 0) * 2 + 4) / 5
    }

    /// Room for the reply. A small model keeps three quarters for the prompt.
    public static func outputReserve(requested: Int?, limits: Limits) -> Int {
        let wanted = MeetingSummaryOutputPolicy.normalizedLimit(requested) ?? unspecifiedOutputReserve
        guard let maximum = limits.maximum else { return wanted }
        return min(wanted, maximum / 4)
    }

    /// The size that holds the prompt and the reply, or nil when the model has no such size.
    public static func contextTokens(promptBytes: Int, outputTokens: Int, limits: Limits) -> Int? {
        let needed = estimatedTokens(utf8Bytes: promptBytes) + outputTokens + templateReserve
        if let maximum = limits.maximum, needed > maximum { return nil }
        let rounded = max((needed + step - 1) / step * step, limits.configured ?? 0)
        return min(rounded, limits.maximum ?? rounded)
    }

    /// The context and the output limit for a caller that asks for more room than it needs.
    /// A model too small for the wanted reply gets its whole size, as long as the smallest
    /// useful reply fits beside the prompt. The limit then ends at the context, because a
    /// server that runs past it drops the start of the prompt instead of reporting a stop.
    public static func room(
        promptBytes: Int, wantedOutput: Int, minimumOutput: Int, limits: Limits
    ) -> (contextTokens: Int, outputTokens: Int)? {
        if let context = contextTokens(promptBytes: promptBytes, outputTokens: wantedOutput, limits: limits) {
            return (context, wantedOutput)
        }
        guard let maximum = limits.maximum else { return nil }
        let left = maximum - estimatedTokens(utf8Bytes: promptBytes) - templateReserve
        return left >= max(minimumOutput, 1) ? (maximum, left) : nil
    }

    /// The longest prompt that fits, or nil when the model names no maximum.
    public static func maximumPromptBytes(outputTokens: Int, limits: Limits) -> Int? {
        limits.maximum.map { max(0, $0 - outputTokens - templateReserve) * 5 / 2 }
    }

    public static func limits(from payload: [String: Any]) -> Limits {
        let info = payload["model_info"] as? [String: Any] ?? [:]
        let named = (info["general.architecture"] as? String).flatMap { info[$0 + ".context_length"] as? Int }
        let maximum = named ?? info.filter { $0.key.hasSuffix(".context_length") }.values.compactMap { $0 as? Int }.min()
        let configured = (payload["parameters"] as? String ?? "").split(separator: "\n").compactMap { line -> Int? in
            let words = line.split(whereSeparator: \.isWhitespace)
            return words.count == 2 && words[0] == "num_ctx" ? Int(words[1]) : nil
        }.last
        return Limits(maximum: maximum.flatMap { $0 > 0 ? $0 : nil }, configured: configured.flatMap { $0 > 0 ? $0 : nil })
    }

    /// Asks the server for the limits. A server that does not answer this gives
    /// none, and the request that follows reports what is wrong with the server.
    public static func limits(
        model: String,
        chatURL: URL,
        send: (URLRequest) async throws -> (Data, URLResponse)
    ) async throws -> Limits {
        var request = URLRequest(url: chatURL.deletingLastPathComponent().appendingPathComponent("show"))
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["model": model])
        do {
            let (data, response) = try await send(request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return Limits() }
            return limits(from: payload)
        } catch {
            try Task.checkCancellation()
            return Limits()
        }
    }
}
