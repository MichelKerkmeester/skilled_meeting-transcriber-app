// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Transcription
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. MODELS AND LIMITS
/// The Mistral speech models the app can send audio to, with the documented limits every
/// caller checks before it sends anything.
public enum MistralTranscription {
    public static let providerID = "mistral"
    public static let providerLabel = "Mistral"

    /// Finished recordings: one request, whole file, speaker labels and segment times.
    public static let fileModel = "voxtral-small-transcribe-3-1"
    public static let fileModelLabel = "Voxtral Small 3.1"
    /// Live text: a WebSocket session that streams text while audio is still arriving.
    public static let realtimeModel = "voxtral-mini-transcribe-realtime-3-1"
    public static let realtimeModelLabel = "Voxtral Realtime 3.1"

    public static let host = "api.mistral.ai"
    public static let transcriptionsURL = URL(string: "https://api.mistral.ai/v1/audio/transcriptions")!
    public static let modelsURL = URL(string: "https://api.mistral.ai/v1/models")!
    public static let realtimeURL = URL(string: "wss://api.mistral.ai/v1/audio/transcriptions/realtime")!

    /// The API refuses a larger file with HTTP 413, so a caller stops before the upload.
    public static let maximumFileBytes: Int64 = 2_000_000_000
    public static let minimumCandidateLanguages = 2
    public static let maximumCandidateLanguages = 5
    /// Bias entries share the model's context with the audio, so the list stays short.
    public static let maximumBiasEntries = 256

    /// Codes the file model accepts as a single `language`.
    public static let fileLanguages: Set<String> = [
        "ar", "bn", "bg", "my", "yue", "ca", "zh", "cs", "da", "nl", "en", "et", "tl", "fi", "fr",
        "de", "el", "gu", "hi", "hu", "is", "id", "it", "ja", "kn", "km", "ko", "lv", "lt", "lb",
        "mk", "ms", "ml", "mt", "mr", "no", "or", "fa", "pl", "pt", "pa", "ro", "ru", "sr", "sk",
        "sl", "es", "sv", "ta", "te", "th", "tr", "uk", "vi",
    ]
    /// Codes the documentation excludes from the `languages` candidate list.
    public static let candidateExclusions: Set<String> = ["hi", "ur", "pa", "mr", "gu"]
}

// MARK: - 3. LANGUAGE HINT
/// What a request says about the spoken language. `language` and `languages` exclude each other.
public enum MistralLanguageHint: Equatable, Sendable {
    case automatic
    case single(String)
    case candidates([String])

    /// Reduces the languages a person named to what one request may carry. Codes the model does
    /// not list are dropped, because sending one fails the whole request.
    public static func resolve(_ codes: [String]) -> MistralLanguageHint {
        var seen: Set<String> = []
        let known = codes
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { MistralTranscription.fileLanguages.contains($0) && seen.insert($0).inserted }
        if known.count == 1 { return .single(known[0]) }
        let candidates = known.filter { !MistralTranscription.candidateExclusions.contains($0) }
        // A named language that cannot be a candidate would silently be ruled out by a list
        // without it, so detection stays open instead.
        guard candidates.count == known.count,
              candidates.count >= MistralTranscription.minimumCandidateLanguages else { return .automatic }
        return .candidates(Array(candidates.prefix(MistralTranscription.maximumCandidateLanguages)))
    }
}

// MARK: - 4. REQUEST OPTIONS
public struct MistralTranscriptionOptions: Equatable, Sendable {
    public var language: MistralLanguageHint
    public var biasTerms: [String]
    public var diarize: Bool

    public init(language: MistralLanguageHint = .automatic, biasTerms: [String] = [], diarize: Bool = false) {
        self.language = language
        self.biasTerms = biasTerms
        self.diarize = diarize
    }

    /// The form fields of one request, in a fixed order. Lists repeat their field name.
    public var formFields: [(name: String, value: String)] {
        var fields: [(name: String, value: String)] = [
            ("model", MistralTranscription.fileModel),
            // Speaker labels are refused without segment times, and every caller needs the times.
            ("timestamp_granularities", "segment"),
            ("diarize", diarize ? "true" : "false"),
        ]
        switch language {
        case .automatic: break
        case .single(let code): fields.append(("language", code))
        case .candidates(let codes): fields.append(contentsOf: codes.map { ("languages", $0) })
        }
        fields.append(contentsOf: Self.normalizedBias(biasTerms).map { ("context_bias", $0) })
        return fields
    }

    public static func normalizedBias(_ terms: [String]) -> [String] {
        var seen: Set<String> = []
        var result: [String] = []
        for term in terms {
            let entry = term.split(whereSeparator: \.isNewline).joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !entry.isEmpty, seen.insert(entry.lowercased()).inserted else { continue }
            result.append(entry)
            if result.count == MistralTranscription.maximumBiasEntries { break }
        }
        return result
    }
}

// MARK: - 5. RESPONSE
public struct MistralTranscript: Decodable, Equatable, Sendable {
    public struct Segment: Decodable, Equatable, Sendable {
        public let text: String
        public let start: Double
        public let end: Double
        /// A label such as `speaker_1` that only means something inside this transcript.
        public let speakerID: String?

        private enum CodingKeys: String, CodingKey {
            case text, start, end
            case speakerID = "speaker_id"
        }

        public init(text: String, start: Double, end: Double, speakerID: String? = nil) {
            self.text = text
            self.start = start
            self.end = end
            self.speakerID = speakerID
        }

        public init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            text = try values.decode(String.self, forKey: .text)
            start = try values.decodeIfPresent(Double.self, forKey: .start) ?? 0
            end = try values.decodeIfPresent(Double.self, forKey: .end) ?? start
            speakerID = try values.decodeIfPresent(String.self, forKey: .speakerID)
        }
    }

    public let model: String
    public let text: String
    /// The language the service heard, when it says so.
    public let language: String?
    public let segments: [Segment]

    private enum CodingKeys: String, CodingKey { case model, text, language, segments }

    public init(model: String = MistralTranscription.fileModel, text: String, language: String? = nil, segments: [Segment] = []) {
        self.model = model
        self.language = language
        self.text = text
        self.segments = segments
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        model = try values.decodeIfPresent(String.self, forKey: .model) ?? MistralTranscription.fileModel
        text = try values.decode(String.self, forKey: .text)
        language = try values.decodeIfPresent(String.self, forKey: .language)
        segments = try values.decodeIfPresent([Segment].self, forKey: .segments) ?? []
    }

    /// The transcript as lines, one per speaker turn, for a caller that has no speaker model.
    public var speakerLines: [String] {
        var lines: [(speaker: String, start: Double, text: String)] = []
        for segment in segments {
            let speaker = segment.speakerID ?? ""
            if let last = lines.last, last.speaker == speaker {
                lines[lines.count - 1].text += segment.text
            } else {
                lines.append((speaker, segment.start, segment.text))
            }
        }
        return lines.map { line in
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            return line.speaker.isEmpty ? text : "\(line.speaker): \(text)"
        }
    }
}

// MARK: - 6. ERRORS
/// Every way a Mistral request fails, in words a person can act on. No case carries a key, an
/// audio path or transcript text.
public enum MistralTranscriptionError: Error, Equatable, LocalizedError, Sendable {
    case missingKey
    case refusedKey
    case noAccess
    case billing(detail: String?)
    /// `freeMode` is a limit of zero requests per minute, which no wait can clear.
    case rateLimited(retryAfter: TimeInterval?, freeMode: Bool)
    case offline
    case connectionLost
    case timedOut
    case unsupportedFile
    case fileTooLarge
    case recordingTooLong
    case rejected(detail: String?)
    case service(status: Int)
    case unreadableResponse
    case noSpeech
    case audioBackpressure

    public var errorDescription: String? {
        switch self {
        case .missingKey:
            return "No Mistral key is set up. Connect Mistral in Settings → Dictation."
        case .refusedKey:
            return "Mistral refused the key. Check it in Settings → Dictation and paste a current one."
        case .noAccess:
            return "This Mistral key has no access to the transcription model."
        case .billing(let detail):
            return "Mistral needs payment before it transcribes. Add credit or a plan in your Mistral account."
                + Self.suffix(detail)
        case .rateLimited(_, let freeMode):
            return freeMode
                ? "This Mistral workspace is in Free mode, which allows no transcription requests. Turn on billing in your Mistral account."
                : "Mistral is limiting requests right now. Try again in a minute."
        case .offline:
            return "Mistral could not be reached because this Mac is offline."
        case .connectionLost:
            return "The connection to Mistral dropped."
        case .timedOut:
            return "Mistral did not answer in time."
        case .unsupportedFile:
            return "Mistral could not read this audio file."
        case .fileTooLarge:
            return "This recording is larger than Mistral accepts (2 GB)."
        case .recordingTooLong:
            return "This recording is too long for one Mistral request. Use a model on this Mac."
        case .rejected(let detail):
            return "Mistral could not process the request." + Self.suffix(detail)
        case .service(let status):
            return "Mistral had a problem on its side (HTTP \(status)). Try again later."
        case .unreadableResponse:
            return "Mistral sent an answer the app could not read."
        case .noSpeech:
            return "Mistral found no speech in this audio."
        case .audioBackpressure:
            return "The network could not keep up with the audio sent to Mistral."
        }
    }

    private static func suffix(_ detail: String?) -> String {
        guard let detail, !detail.isEmpty else { return "" }
        return " Mistral says: \(detail)"
    }

    /// Whether the person has to change something before the same request can succeed.
    public var needsSetup: Bool {
        switch self {
        case .missingKey, .refusedKey, .noAccess, .billing: return true
        case .rateLimited(_, let freeMode): return freeMode
        default: return false
        }
    }
}

// MARK: - 7. ERROR MAPPING
public enum MistralErrorMapping {
    private static let detailLimit = 200

    public static func error(
        status: Int,
        headers: [String: String],
        body: Data,
        redacting key: String
    ) -> MistralTranscriptionError {
        let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
        let type = json?["type"] as? String
        let detail = safeDetail(from: json, redacting: key)
        switch status {
        case 401: return .refusedKey
        case 402: return .billing(detail: detail)
        case 403: return .noAccess
        case 408: return .timedOut
        case 413: return .fileTooLarge
        case 415: return .unsupportedFile
        case 429:
            let lowered = Dictionary(headers.map { ($0.key.lowercased(), $0.value) }, uniquingKeysWith: { $1 })
            return .rateLimited(
                retryAfter: lowered["retry-after"].flatMap(TimeInterval.init).map { max(0, $0) },
                freeMode: lowered["x-ratelimit-limit-req-minute"].flatMap(Double.init) == 0
            )
        case 500...599: return .service(status: status)
        default:
            if type == "invalid_request_prompt_too_long" { return .recordingTooLong }
            return .rejected(detail: detail)
        }
    }

    public static func error(for error: Error) -> Error {
        if error is CancellationError || error is MistralTranscriptionError { return error }
        guard let urlError = error as? URLError else { return MistralTranscriptionError.connectionLost }
        switch urlError.code {
        case .cancelled: return CancellationError()
        case .notConnectedToInternet, .dataNotAllowed, .cannotFindHost, .dnsLookupFailed, .internationalRoamingOff:
            return MistralTranscriptionError.offline
        case .timedOut: return MistralTranscriptionError.timedOut
        case .userAuthenticationRequired: return MistralTranscriptionError.refusedKey
        default: return MistralTranscriptionError.connectionLost
        }
    }

    /// The service's own sentence, shortened, on one line and without the key. Validation
    /// failures list objects whose `input` can echo what was sent, so only `msg` is read.
    static func safeDetail(from json: [String: Any]?, redacting key: String) -> String? {
        guard let json else { return nil }
        let raw = (json["message"] as? String)
            ?? (json["detail"] as? String)
            ?? ((json["detail"] as? [[String: Any]])?.compactMap { $0["msg"] as? String }.joined(separator: ", "))
            ?? ((json["message"] as? [String: Any])?["detail"] as? [[String: Any]])?
                .compactMap { $0["msg"] as? String }.joined(separator: ", ")
        return sanitized(raw, redacting: key)
    }

    public static func sanitized(_ raw: String?, redacting key: String) -> String? {
        guard var text = raw?.split(whereSeparator: \.isNewline).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        if !key.isEmpty { text = text.replacingOccurrences(of: key, with: "[key]") }
        return text.count > detailLimit ? String(text.prefix(detailLimit)) + "…" : text
    }
}

// MARK: - 8. RETRY POLICY
/// Only failures a wait can clear are retried, and only a few times. A payment, key or request
/// problem fails at once, so no loop ever repeats a refused charge.
public struct MistralRetryPolicy: Sendable {
    public var maximumAttempts: Int
    public var baseDelay: TimeInterval
    public var maximumDelay: TimeInterval

    public init(maximumAttempts: Int = 4, baseDelay: TimeInterval = 2, maximumDelay: TimeInterval = 60) {
        self.maximumAttempts = maximumAttempts
        self.baseDelay = baseDelay
        self.maximumDelay = maximumDelay
    }

    /// Seconds to wait before the next attempt, or nil when the failure is final.
    public func delay(after error: Error, attempt: Int) -> TimeInterval? {
        guard attempt < maximumAttempts, let error = error as? MistralTranscriptionError else { return nil }
        let backoff = min(baseDelay * pow(2, Double(attempt - 1)), maximumDelay)
        switch error {
        case .rateLimited(_, true): return nil
        case .rateLimited(let retryAfter, false):
            guard let retryAfter else { return backoff }
            // A wait longer than the cap would leave a person watching a stalled bar.
            return retryAfter > maximumDelay ? nil : max(retryAfter, backoff)
        case .service, .connectionLost, .timedOut: return backoff
        default: return nil
        }
    }
}

// MARK: - 9. LOG TEXT
extension MistralTranscriptionError: ServiceAnswerError {
    public var logReason: String? {
        switch self {
        case .billing: return "Mistral billing"
        case .rejected: return "Mistral rejected the request"
        default: return nil
        }
    }
}
