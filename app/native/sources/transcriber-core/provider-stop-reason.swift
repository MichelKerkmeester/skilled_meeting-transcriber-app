// ───────────────────────────────────────────────────────────────
// MODULE: Provider Stop Reason
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Tells whether a hosted or local server finished its reply or cut it short.
///
/// Each reply format names the reason in its own field. A server that names no
/// reason counts as finished, because many compatible servers leave it out.
public enum ProviderStopReason: Equatable, Sendable {
    case finished
    /// The reply ended at a token limit, so the text misses its end.
    case lengthLimit
    /// The reply ended for another reason than its own end, such as a content filter
    /// or a refusal. The text before it, if any, is not the whole reply.
    case interrupted
    /// The provider broke off while it was writing, such as after a lost connection
    /// or a server fault. The same request can succeed when it is sent again.
    case failed

    public static func openAIResponses(_ payload: [String: Any]) -> ProviderStopReason {
        // A refusal is a part of the output, and the status still reads completed.
        let output = payload["output"] as? [[String: Any]] ?? []
        let refused = output.contains { item in
            (item["content"] as? [[String: Any]] ?? []).contains { $0["type"] as? String == "refusal" }
        }
        switch payload["status"] as? String {
        case "incomplete": break
        case "failed", "cancelled": return .failed
        default: return refused ? .interrupted : .finished
        }
        let details = payload["incomplete_details"] as? [String: Any]
        return (details?["reason"] as? String) == "max_output_tokens" ? .lengthLimit : .interrupted
    }

    /// Reads the first choice, the one every caller takes its text from.
    ///
    /// The reasons for a broken reply come from the documentation of Mistral,
    /// OpenRouter, DeepSeek and vLLM. An unknown reason such as `eos` counts as
    /// finished, so a whole reply from another compatible server is not refused.
    public static func chatCompletions(_ payload: [String: Any]) -> ProviderStopReason {
        let choice = (payload["choices"] as? [[String: Any]])?.first
        switch choice?["finish_reason"] as? String {
        case "length", "max_tokens", "model_length": return .lengthLimit
        case "content_filter", "refusal": return .interrupted
        case "error", "abort", "aborted", "insufficient_system_resource", "repetition": return .failed
        default:
            // OpenRouter puts the fault next to the part of the text that arrived.
            if let error = choice?["error"], !(error is NSNull) { return .failed }
            // A refusal has its own field, and the reason still reads stop.
            let refusal = (choice?["message"] as? [String: Any])?["refusal"] as? String ?? ""
            return refusal.isEmpty ? .finished : .interrupted
        }
    }

    public static func anthropicMessages(_ payload: [String: Any]) -> ProviderStopReason {
        switch payload["stop_reason"] as? String {
        case "max_tokens", "model_context_window_exceeded": return .lengthLimit
        case "refusal": return .interrupted
        default: return .finished
        }
    }

    public static func ollama(_ payload: [String: Any]) -> ProviderStopReason {
        (payload["done_reason"] as? String) == "length" ? .lengthLimit : .finished
    }
}
