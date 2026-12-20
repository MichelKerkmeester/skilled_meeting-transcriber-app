// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Service
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// A failed read is not proof that a source was deleted. Never publish unverified text.
public enum GlobalSearchRead<Value> {
    case available(Value)
    case missing
    case unavailable

    public static func perform(_ read: () throws -> Value?) throws -> Self {
        try Task.checkCancellation()
        do {
            let value = try read()
            try Task.checkCancellation()
            return value.map(Self.available) ?? .missing
        } catch is CancellationError { throw CancellationError() }
        catch GlobalSearchError.changedSources { throw GlobalSearchError.changedSources }
        catch { try Task.checkCancellation(); return .unavailable }
    }

    public func value(for kinds: Set<GlobalSearchKind>) throws -> Value? {
        switch self {
        case .available(let value): return value
        case .missing: return nil
        case .unavailable: throw GlobalSearchError.unavailableSources(kinds)
        }
    }
}
extension GlobalSearchRead: Sendable where Value: Sendable {}

/// Completeness is explicit, including when there are zero verified matches.
public struct GlobalSearchResponse: Sendable {
    public var results: [GlobalSearchResult]
    public var unavailableKinds: Set<GlobalSearchKind>
    public init(results: [GlobalSearchResult] = [], unavailableKinds: Set<GlobalSearchKind> = []) {
        self.results = results; self.unavailableKinds = unavailableKinds
    }
    public func matches() throws -> [GlobalSearchResult] {
        if results.isEmpty, !unavailableKinds.isEmpty { throw GlobalSearchError.unavailableSources(unavailableKinds) }
        return results
    }
}

/// One typed search boundary; source-owned stores retain deletion and retention responsibility.
/// This first-page API is bounded to 200 validated hits per source. A durable cross-source cursor is a later UI integration step.
public final class GlobalSearchService: @unchecked Sendable {
    private let databaseURL: URL
    private var index: GlobalSearchIndex?
    private let lock = NSRecursiveLock()
    public init(databaseURL: URL) throws {
        self.databaseURL = databaseURL
    }

    public func search(_ query: GlobalSearchQuery, validateDerived: ((GlobalSearchKind, String) throws -> Bool)? = nil) throws -> [GlobalSearchResult] {
        try searchResponse(query, validateDerived: validateDerived).matches()
    }

    /// Source queries and evidence reads share the same failure boundary. Only
    /// cancellation and repeated concurrent-source mutations abort federation.
    public func searchResponse(_ query: GlobalSearchQuery,
                               validateDerived: ((GlobalSearchKind, String) throws -> Bool)? = nil) throws -> GlobalSearchResponse {
        lock.lock(); defer { lock.unlock() }
        guard !query.kinds.isEmpty, query.from < query.until else { return .init() }
        let text = query.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (!text.isEmpty || query.person != nil), text.utf8.count <= 4096 else { return .init() }
        var candidateQuery = query
        candidateQuery.limit = query.person == nil ? 200 : query.limit
        var results: [GlobalSearchResult] = []
        var unavailable: Set<GlobalSearchKind> = []
        let mainKinds = query.person == nil ? query.kinds : query.kinds.intersection([.meeting])
        if !mainKinds.isEmpty {
            let mainRead = try GlobalSearchRead<[GlobalSearchResult]>.perform {
                if index == nil { index = try GlobalSearchIndex(databaseURL: databaseURL) }
                let validator: ((GlobalSearchKind, String) throws -> Bool)? = validateDerived.map { validate in
                    { kind, id in
                        switch try GlobalSearchRead<Bool>.perform({ try validate(kind, id) }) {
                        case .available(let valid): return valid
                        case .missing: return false
                        case .unavailable: unavailable.insert(kind); return false
                        }
                    }
                }
                return try index!.search(candidateQuery, validateDerived: validator)
            }
            switch mainRead {
            case .available(let matches): results = matches
            case .missing: break
            case .unavailable: unavailable.formUnion(mainKinds); index = nil
            }
        }
        // The page shows the index snippet until the count pass brings the match sentence, so a
        // snippet line that lists attendees or email addresses is left out from the start.
        results = results.map { result in
            var result = result
            result.excerpt = GlobalSearchMatchText.withoutListLines(result.excerpt)
            return result
        }
        // Person queries are paginated by the index; preserve its order across page boundaries.
        if query.person != nil {
            return GlobalSearchResponse(results: results, unavailableKinds: unavailable)
        }
        // BM25 scores from independent corpora cannot be compared. Use shared title-match tiers,
        // then recency and a stable identity. Source-local FTS still bounds the candidate set.
        let terms = GlobalSearchIndex.searchTerms(for: text)
        func inTitleTier(_ title: String) -> Bool {
            !terms.isEmpty && terms.allSatisfy { title.localizedCaseInsensitiveContains($0) }
        }
        let page = Array(results.sorted { lhs, rhs in
            let a = inTitleTier(lhs.title), b = inTitleTier(rhs.title)
            if a != b { return a }
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.id < rhs.id
        }.prefix(max(1, min(200, query.limit))))
        return GlobalSearchResponse(results: page, unavailableKinds: unavailable)
    }

    /// How often the query matches in each result of `text` and the sentence its row shows, read
    /// from the index in one query for the page alone, never a scan per row as the list draws.
    public func matchSummaries(text: String, resultIDs: [String]) throws -> [String: GlobalSearchMatchSummary] {
        lock.lock(); defer { lock.unlock() }
        if index == nil { index = try GlobalSearchIndex(databaseURL: databaseURL) }
        return try index!.matchSummaries(text: text, resultIDs: resultIDs)
    }

    /// The page a search returned with each result's match count and sentence filled in. A
    /// search returns its page with the index snippet first and the panel calls this in a second,
    /// cancellable pass, so results never wait on the count read. A failed read leaves the page
    /// as it was: the results are already verified, and only their counts are missing.
    public func summarized(_ results: [GlobalSearchResult], text: String) throws -> [GlobalSearchResult] {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !results.isEmpty else { return results }
        let indexed = results.map(\.id)
        guard !indexed.isEmpty else { return results }
        let summaries: [String: GlobalSearchMatchSummary]
        do {
            summaries = try matchSummaries(text: text, resultIDs: indexed)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return results
        }
        return Self.applying(summaries, to: results)
    }

    /// Puts each summary's count and sentence on its result.
    public static func applying(_ summaries: [String: GlobalSearchMatchSummary],
                                to results: [GlobalSearchResult]) -> [GlobalSearchResult] {
        results.map { result in
            guard let summary = summaries[result.id] else { return result }
            var result = result
            result.matchCount = summary.count
            result.excerpt = summary.excerpt
            return result
        }
    }

    private static func excerpt(_ text: String, matching query: String) -> String {
        let match = text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive])?.lowerBound ?? text.startIndex
        let start = text.index(match, offsetBy: -70, limitedBy: text.startIndex) ?? text.startIndex
        let end = text.index(start, offsetBy: 240, limitedBy: text.endIndex) ?? text.endIndex
        return (start == text.startIndex ? "" : "… ") + String(text[start..<end]) + (end == text.endIndex ? "" : " …")
    }
}
