// ───────────────────────────────────────────────────────────────
// MODULE: Custom Word Matcher
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// A user-defined dictionary entry: a word or phrase Transcriber's ASR output should be
/// corrected to, applied post-transcription by `CustomWordMatcher`.
public struct CustomWord: Codable, Equatable, Identifiable, Sendable {
    public var id = UUID()
    public var word: String
    public var replacement: String?
    public var matchingThreshold: Double = 0.85
    public var addedAt: Date?
    public var tags: [String] = []

    enum CodingKeys: String, CodingKey {
        case id
        case word
        case replacement
        case matchingThreshold = "matching_threshold"
        case addedAt = "added_at"
        case tags
    }

    public init(id: UUID = UUID(), word: String, replacement: String?, matchingThreshold: Double = 0.85, addedAt: Date? = nil, tags: [String] = []) {
        self.id = id
        self.word = word
        self.replacement = replacement
        self.matchingThreshold = Self.clampedThreshold(matchingThreshold)
        self.addedAt = addedAt.map(Self.wholeSecond)
        self.tags = Self.normalizedTags(tags)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        word = try c.decode(String.self, forKey: .word)
        replacement = try c.decodeIfPresent(String.self, forKey: .replacement)
        matchingThreshold = Self.clampedThreshold(try c.decodeIfPresent(Double.self, forKey: .matchingThreshold) ?? 0.85)
        addedAt = (try? c.decode(String.self, forKey: .addedAt)).flatMap(Self.date(fromAddedAt:))
        tags = Self.normalizedTags((try? c.decode([String].self, forKey: .tags)) ?? [])
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(word, forKey: .word)
        try c.encodeIfPresent(replacement, forKey: .replacement)
        try c.encode(matchingThreshold, forKey: .matchingThreshold)
        try c.encodeIfPresent(addedAt.map(Self.addedAtString(from:)), forKey: .addedAt)
        if !tags.isEmpty { try c.encode(tags, forKey: .tags) }
    }

    public var displayLabel: String {
        if let replacement, !replacement.isEmpty {
            return "\(word) → \(replacement)"
        }
        return word
    }

    public var targetWord: String {
        replacement ?? word
    }

    /// The single range the model, the slider and the text field share.
    public static let thresholdRange: ClosedRange<Double> = 0.70...0.95

    private static func clampedThreshold(_ value: Double) -> Double {
        min(max(value, thresholdRange.lowerBound), thresholdRange.upperBound)
    }
}

/// Post-processing step that replaces transcribed words with entries from
/// the user's personal dictionary using fuzzy matching.
///
/// Matching stages (first match wins):
/// 1. Exact case-insensitive match
/// 2. Jaro-Winkler similarity >= the entry's configured threshold
public struct CustomWordMatcher {

    struct Entry {
        let id: UUID
        let word: String
        let replacement: String
        let matchingThreshold: Double
        let tokens: [String]
        let tokenCharacters: [[Character]]
        let normalizedPhrase: String

        init?(id: UUID, word: String, replacement: String, matchingThreshold: Double) {
            let tokens = Self.normalizedTokens(in: word)
            guard !tokens.isEmpty else { return nil }
            self.id = id
            self.word = word
            self.replacement = replacement
            self.matchingThreshold = matchingThreshold
            self.tokens = tokens
            // The characters of each token stay on the entry, so a comparison works on
            // ready characters rather than splitting the token string.
            tokenCharacters = tokens.map { Array($0) }
            normalizedPhrase = tokens.joined(separator: " ")
        }

        private static func normalizedTokens(in text: String) -> [String] {
            CustomWordMatcher.spacedWords(in: text).words
                .compactMap { CustomWordMatcher.tokenParts(for: $0)?.core.lowercased() }
        }
    }

    /// Apply custom word replacements to transcribed text.
    public static func apply(text: String, customWords: [CustomWord]) -> String {
        applyReporting(text: text, customWords: customWords).text
    }

    /// Apply custom word replacements and report each match in reading order, so a
    /// caller can show what the dictionary changed without a second matcher.
    public static func applyReporting(text: String, customWords: [CustomWord]) -> CustomWordReport {
        guard !text.isEmpty, !customWords.isEmpty else { return CustomWordReport(text: text, replacements: []) }

        let entries = customWords.compactMap {
            Entry(id: $0.id, word: $0.word, replacement: $0.targetWord, matchingThreshold: $0.matchingThreshold)
        }
        guard !entries.isEmpty else { return CustomWordReport(text: text, replacements: []) }

        let run = Run(text: text, entries: entries)
        let words = run.words
        let separators = run.separators
        var result = ""
        var replacements: [CustomWordReplacement] = []
        var index = 0

        while index < words.count {
            guard let match = run.bestMatch(at: index) else {
                result += words[index]
                if index < separators.count { result.append(separators[index]) }
                index += 1
                continue
            }

            result += match.text
            let last = index + match.consumed - 1
            let heard = (index..<last).reduce(into: "") { heard, word in
                heard += words[word]
                heard.append(separators[word])
            } + words[last]
            replacements.append(CustomWordReplacement(
                heard: heard,
                entryID: match.entry.id,
                entry: match.entry.word,
                written: match.text,
                similarity: match.similarity,
                kind: match.kind
            ))
            if last < separators.count { result.append(separators[last]) }
            index = last + 1
        }

        return CustomWordReport(text: result, replacements: replacements)
    }

    /// The words of a text and the white space between them, one character for each gap. A line break
    /// or a tab ends a word as a space does, and stays in the text whatever happens to the words.
    private static func spacedWords(in text: String) -> (words: [String], separators: [Character]) {
        var words: [String] = []
        var separators: [Character] = []
        var start = text.startIndex
        for index in text.indices where text[index].isWhitespace {
            words.append(String(text[start..<index]))
            separators.append(text[index])
            start = text.index(after: index)
        }
        words.append(String(text[start...]))
        return (words, separators)
    }

    private struct TokenParts {
        let prefix: String
        let core: String
        let suffix: String
    }

    private struct Match {
        let text: String
        let consumed: Int
        let entry: Entry
        let similarity: Double
        let kind: CustomWordReplacement.Kind
    }

    /// One transcript word with what the matcher works out from it once per pass, so a
    /// window that holds the word reuses it. `parts` is nil when the word is only
    /// boundary punctuation and has no core.
    private struct PreparedWord {
        let parts: TokenParts?
        let core: String
        let characters: [Character]
    }

    /// The entries that share a token count, in dictionary order, with the exact match
    /// index beside them.
    private struct EntryGroup {
        private(set) var entries: [Entry] = []
        private(set) var firstEntryByPhrase: [String: Entry] = [:]

        init() {}

        mutating func append(_ entry: Entry) {
            entries.append(entry)
            // A phrase that two entries share goes to the entry that stands first in
            // the dictionary, which is the entry the exact match reports.
            if firstEntryByPhrase[entry.normalizedPhrase] == nil {
                firstEntryByPhrase[entry.normalizedPhrase] = entry
            }
        }
    }

    private static let boundaryPunctuation = CharacterSet(charactersIn: ".,!?;:\"'()[]{}")

    /// One apply pass over a text. Each transcript word keeps its parts, its lowercased
    /// core and the characters of the core from a single preparation, the exact match is
    /// a dictionary lookup per token count, and one pair of Jaro flag buffers serves
    /// every comparison.
    private final class Run {
        let words: [String]
        let separators: [Character]
        let prepared: [PreparedWord]
        let tokenCounts: [Int]
        let groups: [Int: EntryGroup]
        var candidateFlags: [Bool]
        var entryFlags: [Bool]

        init(text: String, entries: [Entry]) {
            let (words, separators) = CustomWordMatcher.spacedWords(in: text)
            self.words = words
            self.separators = separators
            prepared = words.map { word in
                let parts = CustomWordMatcher.tokenParts(for: word)
                let core = parts?.core.lowercased() ?? ""
                return PreparedWord(parts: parts, core: core, characters: Array(core))
            }

            var groups: [Int: EntryGroup] = [:]
            for entry in entries {
                groups[entry.tokens.count, default: EntryGroup()].append(entry)
            }
            self.groups = groups
            tokenCounts = groups.keys.sorted(by: >)

            // Each buffer holds the longest side it serves, so every pair fits and a
            // pair clears only the range it reads.
            let longestCandidate = prepared.map { $0.characters.count }.max() ?? 0
            let longestEntryToken = entries.map { entry in entry.tokenCharacters.map { $0.count }.max() ?? 0 }.max() ?? 0
            candidateFlags = [Bool](repeating: false, count: longestCandidate)
            entryFlags = [Bool](repeating: false, count: longestEntryToken)
        }

        func bestMatch(at index: Int) -> Match? {
            for count in tokenCounts {
                guard count > 0, index + count <= words.count, let group = groups[count] else { continue }
                // A phrase stands on one line. A match over the end of a line would join two lines.
                guard !separators[index..<(index + count - 1)].contains(where: \.isNewline) else { continue }
                let window = prepared[index..<(index + count)]
                // A word without a core makes the window something other than a phrase.
                guard window.allSatisfy({ $0.parts != nil }) else { continue }
                guard CustomWordMatcher.preservesPhraseBoundaryPunctuation(in: window) else { continue }
                guard let firstParts = window.first?.parts, let lastParts = window.last?.parts else { continue }

                let candidate = window.map { $0.core }.joined(separator: " ")
                if let exact = group.firstEntryByPhrase[candidate] {
                    return Match(
                        text: firstParts.prefix + exact.replacement + lastParts.suffix,
                        consumed: count,
                        entry: exact,
                        similarity: 1.0,
                        kind: .exact
                    )
                }

                // The entries keep their dictionary order and the comparison stays
                // strict, so a tie keeps the first entry that reached the best score.
                var bestEntry: Entry?
                var bestScore = 0.0
                for entry in group.entries {
                    guard let score = similarity(at: index, count: count, entry: entry, bestScore: bestScore) else { continue }
                    if score > bestScore {
                        bestScore = score
                        bestEntry = entry
                    }
                }

                if let bestEntry {
                    return Match(
                        text: firstParts.prefix + bestEntry.replacement + lastParts.suffix,
                        consumed: count,
                        entry: bestEntry,
                        similarity: bestScore,
                        kind: .fuzzy
                    )
                }
            }

            return nil
        }

        /// The score of one entry against the window that starts at `index`, or nil when
        /// the entry does not match. A pair whose upper bound stays under the threshold
        /// cannot match, and one whose bound stays under the best score cannot win, so
        /// both skip the comparison. `upperBound` carries the proof.
        private func similarity(at index: Int, count: Int, entry: Entry, bestScore: Double) -> Double? {
            let entryTokens = entry.tokenCharacters
            guard entryTokens.count == count else { return nil }

            if count == 1 {
                let candidate = prepared[index].characters
                let bound = CustomWordMatcher.upperBound(candidate, entryTokens[0])
                if bound < entry.matchingThreshold - CustomWordMatcher.boundSlack { return nil }
                if bound <= bestScore - CustomWordMatcher.boundSlack { return nil }
                let score = CustomWordMatcher.jaroWinkler(candidate, entryTokens[0], flags1: &candidateFlags, flags2: &entryFlags)
                return score >= entry.matchingThreshold ? score : nil
            }

            // Every token must reach the threshold, so one bounded token under it ends
            // the entry, and the mean of the bounds must be able to beat the best score.
            var boundSum = 0.0
            for tokenIndex in 0..<count {
                let bound = CustomWordMatcher.upperBound(prepared[index + tokenIndex].characters, entryTokens[tokenIndex])
                if bound < entry.matchingThreshold - CustomWordMatcher.boundSlack { return nil }
                boundSum += bound
            }
            if boundSum / Double(count) <= bestScore - CustomWordMatcher.boundSlack { return nil }

            var sum = 0.0
            for tokenIndex in 0..<count {
                let candidate = prepared[index + tokenIndex].characters
                let score = CustomWordMatcher.jaroWinkler(candidate, entryTokens[tokenIndex], flags1: &candidateFlags, flags2: &entryFlags)
                guard score >= entry.matchingThreshold else { return nil }
                sum += score
            }
            return sum / Double(count)
        }
    }

    private static func preservesPhraseBoundaryPunctuation(in window: ArraySlice<PreparedWord>) -> Bool {
        guard window.count > 1 else { return true }

        for (offset, word) in window.enumerated() {
            // The caller allows only words with a core into a window.
            guard let parts = word.parts else { return false }
            if offset > 0, !parts.prefix.isEmpty { return false }
            if offset < window.count - 1, !parts.suffix.isEmpty { return false }
        }

        return true
    }

    private static func tokenParts(for token: String) -> TokenParts? {
        var start = token.startIndex
        var end = token.endIndex

        while start < end, isBoundaryPunctuation(token[start]) {
            start = token.index(after: start)
        }

        while start < end {
            let beforeEnd = token.index(before: end)
            guard isBoundaryPunctuation(token[beforeEnd]) else { break }
            end = beforeEnd
        }

        let core = String(token[start..<end])
        guard !core.isEmpty else { return nil }

        return TokenParts(
            prefix: String(token[..<start]),
            core: core,
            suffix: String(token[end...])
        )
    }

    private static func isBoundaryPunctuation(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy { boundaryPunctuation.contains($0) }
    }

    // MARK: - 1. JARO-WINKLER SIMILARITY

    /// Computes Jaro-Winkler similarity between two strings (0.0 to 1.0).
    public static func jaroWinklerSimilarity(_ s1: String, _ s2: String) -> Double {
        let chars1 = Array(s1)
        let chars2 = Array(s2)
        var flags1 = [Bool](repeating: false, count: chars1.count)
        var flags2 = [Bool](repeating: false, count: chars2.count)
        return jaroWinkler(chars1, chars2, flags1: &flags1, flags2: &flags2)
    }

    /// Jaro-Winkler over prepared characters. The flag buffers serve many pairs, so each
    /// must hold at least as many flags as its side has characters.
    private static func jaroWinkler(_ chars1: [Character], _ chars2: [Character], flags1: inout [Bool], flags2: inout [Bool]) -> Double {
        let jaro = jaroSimilarity(chars1, chars2, flags1: &flags1, flags2: &flags2)
        guard jaro > 0 else { return 0 }

        // Winkler modification: boost for common prefix (up to 4 chars)
        let prefixLen = min(4, min(chars1.count, chars2.count))
        var commonPrefix = 0
        for i in 0..<prefixLen {
            if chars1[i] == chars2[i] {
                commonPrefix += 1
            } else {
                break
            }
        }

        return jaro + Double(commonPrefix) * 0.1 * (1.0 - jaro)
    }

    /// Computes Jaro similarity between two prepared character arrays.
    private static func jaroSimilarity(_ chars1: [Character], _ chars2: [Character], flags1: inout [Bool], flags2: inout [Bool]) -> Double {
        let count1 = chars1.count
        let count2 = chars2.count

        if count1 == 0 && count2 == 0 { return 1.0 }
        if count1 == 0 || count2 == 0 { return 0.0 }
        if chars1 == chars2 { return 1.0 }

        // The buffers hold an earlier pair, so clear the ranges this pair reads.
        for i in 0..<count1 { flags1[i] = false }
        for i in 0..<count2 { flags2[i] = false }

        let matchWindow = max(count1, count2) / 2 - 1
        guard matchWindow >= 0 else { return 0.0 }

        var matches: Double = 0
        var transpositions: Double = 0

        // Find matches
        for i in 0..<count1 {
            let start = max(0, i - matchWindow)
            let end = min(count2 - 1, i + matchWindow)
            guard start <= end else { continue }

            for j in start...end {
                if flags2[j] || chars1[i] != chars2[j] { continue }
                flags1[i] = true
                flags2[j] = true
                matches += 1
                break
            }
        }

        guard matches > 0 else { return 0.0 }

        // Count transpositions
        var k = 0
        for i in 0..<count1 {
            guard flags1[i] else { continue }
            while !flags2[k] { k += 1 }
            if chars1[i] != chars2[k] { transpositions += 1 }
            k += 1
        }

        let m = matches
        let t = transpositions / 2.0
        return (m / Double(count1) + m / Double(count2) + (m - t) / m) / 3.0
    }

    /// The margin a bound comparison keeps, because the bound is exact arithmetic and
    /// rounding moves it by a few ulps. A pair is skipped only when its bound stays this
    /// far below the threshold or the best score.
    private static let boundSlack = 1e-9

    /// An upper bound on the Jaro-Winkler score of a pair, from the two lengths and the
    /// shared prefix. The matches m never exceed the shorter length, so m/c1 and m/c2
    /// stay within shorter/c1 and shorter/c2, and (m - t)/m stays within 1 because the
    /// transpositions t are never negative, which bounds the Jaro step by
    /// (shorter/c1 + shorter/c2 + 1)/3. The Winkler step adds p * 0.1 * (1 - jaro) with
    /// the shared prefix p and grows with jaro while p stays at 4 or less, so the bound
    /// still holds after that step.
    private static func upperBound(_ chars1: [Character], _ chars2: [Character]) -> Double {
        let count1 = chars1.count
        let count2 = chars2.count
        // An empty side scores 0.0, or 1.0 when both sides are empty, and 1.0 covers both.
        guard count1 > 0, count2 > 0 else { return 1.0 }

        let shorter = Double(min(count1, count2))
        let jaroBound = (shorter / Double(count1) + shorter / Double(count2) + 1.0) / 3.0

        var commonPrefix = 0
        let prefixLen = min(4, min(count1, count2))
        for i in 0..<prefixLen {
            if chars1[i] == chars2[i] {
                commonPrefix += 1
            } else {
                break
            }
        }

        return jaroBound + Double(commonPrefix) * 0.1 * (1.0 - jaroBound)
    }
}
