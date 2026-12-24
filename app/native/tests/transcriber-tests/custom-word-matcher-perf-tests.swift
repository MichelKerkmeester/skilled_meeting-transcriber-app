// ───────────────────────────────────────────────────────────────
// MODULE: Custom Word Matcher Perf Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
import Foundation
@testable import TranscriberCore

/// The plain matching algorithm, copied into this file so the matcher in the source
/// tree is checked against the reference rather than against itself. Every step keeps its own
/// order, so a score compares bit for bit and a tie keeps the same winner.
private enum ReferenceMatcher {
    struct Entry {
        let id: UUID
        let word: String
        let replacement: String
        let matchingThreshold: Double
        let tokens: [String]
        let normalizedPhrase: String

        init?(id: UUID, word: String, replacement: String, matchingThreshold: Double) {
            let tokens = Self.normalizedTokens(in: word)
            guard !tokens.isEmpty else { return nil }
            self.id = id
            self.word = word
            self.replacement = replacement
            self.matchingThreshold = matchingThreshold
            self.tokens = tokens
            normalizedPhrase = tokens.joined(separator: " ")
        }

        private static func normalizedTokens(in text: String) -> [String] {
            ReferenceMatcher.spacedWords(in: text).words
                .compactMap { ReferenceMatcher.tokenParts(for: $0)?.core.lowercased() }
        }
    }

    struct TokenParts {
        let prefix: String
        let core: String
        let suffix: String
    }

    struct Match {
        let text: String
        let consumed: Int
        let entry: Entry
        let similarity: Double
        let kind: CustomWordReplacement.Kind
    }

    static let boundaryPunctuation = CharacterSet(charactersIn: ".,!?;:\"'()[]{}")

    static func applyReporting(text: String, customWords: [CustomWord]) -> CustomWordReport {
        guard !text.isEmpty, !customWords.isEmpty else { return CustomWordReport(text: text, replacements: []) }

        let entries = customWords.compactMap {
            Entry(id: $0.id, word: $0.word, replacement: $0.targetWord, matchingThreshold: $0.matchingThreshold)
        }
        guard !entries.isEmpty else { return CustomWordReport(text: text, replacements: []) }

        let entriesByTokenCount = Dictionary(grouping: entries, by: { $0.tokens.count })
        let tokenCounts = entriesByTokenCount.keys.sorted(by: >)
        let (words, separators) = spacedWords(in: text)
        var result = ""
        var replacements: [CustomWordReplacement] = []
        var index = 0

        while index < words.count {
            guard let match = bestMatch(in: words, separators: separators, startingAt: index, tokenCounts: tokenCounts, entriesByTokenCount: entriesByTokenCount) else {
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

    static func spacedWords(in text: String) -> (words: [String], separators: [Character]) {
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

    static func bestMatch(
        in words: [String],
        separators: [Character],
        startingAt index: Int,
        tokenCounts: [Int],
        entriesByTokenCount: [Int: [Entry]]
    ) -> Match? {
        for count in tokenCounts {
            guard count > 0, index + count <= words.count, let entries = entriesByTokenCount[count] else { continue }
            // A phrase stands on one line. A match over the end of a line would join two lines.
            guard !separators[index..<(index + count - 1)].contains(where: \.isNewline) else { continue }
            let window = Array(words[index..<(index + count)])
            let parts = window.compactMap(tokenParts)
            guard parts.count == count else { continue }
            guard preservesPhraseBoundaryPunctuation(parts) else { continue }

            let candidateTokens = parts.map { $0.core.lowercased() }
            let candidate = candidateTokens.joined(separator: " ")
            if let exact = entries.first(where: { $0.normalizedPhrase == candidate }) {
                return Match(
                    text: parts[0].prefix + exact.replacement + parts[count - 1].suffix,
                    consumed: count,
                    entry: exact,
                    similarity: 1.0,
                    kind: .exact
                )
            }

            var bestEntry: Entry?
            var bestScore = 0.0
            for entry in entries {
                guard let score = similarity(candidateTokens: candidateTokens, entry: entry) else { continue }
                if score > bestScore {
                    bestScore = score
                    bestEntry = entry
                }
            }

            if let bestEntry {
                return Match(
                    text: parts[0].prefix + bestEntry.replacement + parts[count - 1].suffix,
                    consumed: count,
                    entry: bestEntry,
                    similarity: bestScore,
                    kind: .fuzzy
                )
            }
        }

        return nil
    }

    static func preservesPhraseBoundaryPunctuation(_ parts: [TokenParts]) -> Bool {
        guard parts.count > 1 else { return true }

        for i in 0..<parts.count {
            if i > 0, !parts[i].prefix.isEmpty { return false }
            if i < parts.count - 1, !parts[i].suffix.isEmpty { return false }
        }

        return true
    }

    static func similarity(candidateTokens: [String], entry: Entry) -> Double? {
        guard candidateTokens.count == entry.tokens.count else { return nil }

        if entry.tokens.count == 1 {
            let score = jaroWinklerSimilarity(candidateTokens[0], entry.tokens[0])
            return score >= entry.matchingThreshold ? score : nil
        }

        let tokenScores = zip(candidateTokens, entry.tokens).map(jaroWinklerSimilarity)
        guard tokenScores.allSatisfy({ $0 >= entry.matchingThreshold }) else { return nil }
        return tokenScores.reduce(0, +) / Double(tokenScores.count)
    }

    static func tokenParts(for token: String) -> TokenParts? {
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

    static func isBoundaryPunctuation(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy { boundaryPunctuation.contains($0) }
    }

    static func jaroWinklerSimilarity(_ s1: String, _ s2: String) -> Double {
        let jaro = jaroSimilarity(s1, s2)
        guard jaro > 0 else { return 0 }

        // Winkler modification: boost for common prefix (up to 4 chars)
        let chars1 = Array(s1)
        let chars2 = Array(s2)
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

    static func jaroSimilarity(_ s1: String, _ s2: String) -> Double {
        let chars1 = Array(s1)
        let chars2 = Array(s2)

        if chars1.isEmpty && chars2.isEmpty { return 1.0 }
        if chars1.isEmpty || chars2.isEmpty { return 0.0 }
        if chars1 == chars2 { return 1.0 }

        let matchWindow = max(chars1.count, chars2.count) / 2 - 1
        guard matchWindow >= 0 else { return 0.0 }

        var s1Matches = [Bool](repeating: false, count: chars1.count)
        var s2Matches = [Bool](repeating: false, count: chars2.count)

        var matches: Double = 0
        var transpositions: Double = 0

        // Find matches
        for i in 0..<chars1.count {
            let start = max(0, i - matchWindow)
            let end = min(chars2.count - 1, i + matchWindow)
            guard start <= end else { continue }

            for j in start...end {
                if s2Matches[j] || chars1[i] != chars2[j] { continue }
                s1Matches[i] = true
                s2Matches[j] = true
                matches += 1
                break
            }
        }

        guard matches > 0 else { return 0.0 }

        // Count transpositions
        var k = 0
        for i in 0..<chars1.count {
            guard s1Matches[i] else { continue }
            while !s2Matches[k] { k += 1 }
            if chars1[i] != chars2[k] { transpositions += 1 }
            k += 1
        }

        let m = matches
        let t = transpositions / 2.0
        return (m / Double(chars1.count) + m / Double(chars2.count) + (m - t) / m) / 3.0
    }
}

/// A seeded generator of its own, so a failing sequence replays from its index.
private struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    /// SplitMix64. The same seed gives the same sequence on every run.
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func nextInt(_ upperBound: Int) -> Int {
        precondition(upperBound > 0)
        return Int(next() % UInt64(upperBound))
    }

    mutating func nextInt(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + nextInt(range.upperBound - range.lowerBound + 1)
    }

    mutating func pick<T>(from items: [T]) -> T {
        items[nextInt(items.count)]
    }

    mutating func chance(_ numerator: Int, _ denominator: Int) -> Bool {
        nextInt(denominator) < numerator
    }
}

/// Every word here is invented for the test.
private let plainWords = [
    "brindlemark", "costervane", "dunnock", "elmwick", "farrowgate",
    "glimmerholt", "harthaven", "iskra", "juniperfall", "kestrelmoor",
    "larkspur", "mossgrove", "nettlebed", "orchardlane", "pellow",
    "quillbrook", "rowanmere", "sablewood", "thistledown", "umberleigh",
    "valebrook", "wrenfield", "yarrowgate", "zephyrine",
]

private let accentedWords = [
    "élanvire", "österlund", "brontë", "cafébrume", "sãoprime",
    "zoëlinde", "épine", "überfall", "e" + String(UnicodeScalar(0x0301)!) + "claire", "a" + String(UnicodeScalar(0x0308)!) + "delheid",
]

private let emojiWords = [
    "🚀brindle", "coster🎉vane", "dunnock🌟", "⚡️elmwick", "farrow🧭gate", "🌈",
]

private let letters = Array("abcdefghijklmnopqrstuvwxyz")

private let leftWraps = ["", "(", "[", "{", "\"", "'", "...", "«", "¿"]
private let rightWraps = ["", ")", "]", "}", "\"", "'", "!", "?", ".", ",", ";", ":", "»"]

private let gapWords = [" ", " ", " ", " ", "  ", "\n", "\t", "\r\n", String(UnicodeScalar(0x00A0)!)]

private let thresholdValues = [0.70, 0.75, 0.80, 0.85, 0.85, 0.90, 0.95, 0.99, 0.50]

/// The invented sequences and the workload, all drawn from one seeded generator.
private struct Generator {
    var random: SeededRandom

    /// A word one edit away from the given word: one letter swapped, dropped or added.
    mutating func nearMiss(of word: String) -> String {
        let characters = Array(word)
        guard !characters.isEmpty else { return word }
        let position = random.nextInt(characters.count)
        var copy = characters
        switch random.nextInt(3) {
        case 0:
            copy[position] = random.pick(from: letters)
        case 1:
            copy.remove(at: position)
        default:
            copy.insert(random.pick(from: letters), at: position)
        }
        return String(copy)
    }

    /// The same word in another case.
    mutating func caseVariant(of word: String) -> String {
        switch random.nextInt(3) {
        case 0:
            return word.lowercased()
        case 1:
            return word.uppercased()
        default:
            return word.prefix(1).uppercased() + word.dropFirst().lowercased()
        }
    }

    /// The word inside boundary punctuation or other marks.
    mutating func wrapped(_ word: String) -> String {
        random.pick(from: leftWraps) + word + random.pick(from: rightWraps)
    }

    /// One entry token, drawn from the inventory the mode asks for.
    mutating func makeToken(mode: Int) -> String {
        switch mode {
        case 4:
            return random.chance(1, 2) ? random.pick(from: accentedWords) : random.pick(from: plainWords)
        case 5:
            return random.chance(1, 2) ? random.pick(from: emojiWords) : random.pick(from: plainWords)
        default:
            return random.pick(from: plainWords)
        }
    }

    /// One dictionary entry. A tie mode reuses an earlier phrase in another case, and
    /// the threshold sometimes sits outside the range so the clamping applies.
    mutating func makeEntry(mode: Int, earlierWords: [String]) -> CustomWord {
        let word: String
        if mode == 2, !earlierWords.isEmpty, random.chance(2, 3) {
            word = caseVariant(of: random.pick(from: earlierWords))
        } else if random.chance(1, 12) {
            // A punctuation-only word, which the entry building drops or keeps whole.
            word = random.pick(from: ["...", "!!!", "---"])
        } else {
            let tokenCount = mode == 7 ? random.nextInt(2...4) : random.nextInt(1...3)
            var tokens: [String] = []
            for _ in 0..<tokenCount {
                tokens.append(makeToken(mode: mode))
            }
            if random.chance(1, 8), let last = tokens.indices.last {
                tokens[last] += "."
            }
            word = tokens.joined(separator: " ")
        }

        let replacement: String?
        switch random.nextInt(6) {
        case 0, 1:
            replacement = nil
        case 2:
            replacement = word
        case 3:
            replacement = caseVariant(of: word)
        case 4:
            replacement = word + " " + random.pick(from: plainWords)
        default:
            replacement = ""
        }

        let threshold = mode == 8
            ? random.pick(from: [0.70, 0.95, 0.99, 0.50])
            : random.pick(from: thresholdValues)
        return CustomWord(word: word, replacement: replacement, matchingThreshold: threshold)
    }

    /// The gap between two words. The line break modes favor breaks, so a phrase can
    /// stand across a line and must not match there.
    mutating func makeSeparator(mode: Int) -> String {
        if mode == 10 {
            return random.pick(from: ["\n", "\r\n", "\t", " "])
        }
        return random.pick(from: gapWords)
    }

    /// One word of the text, shaped by the mode with a base pool under every mode.
    mutating func makeTextWord(mode: Int, entryTokens: [String]) -> String {
        let roll = random.nextInt(10)
        switch mode {
        case 0:
            if !entryTokens.isEmpty, roll < 6 { return caseVariant(of: random.pick(from: entryTokens)) }
        case 1:
            if !entryTokens.isEmpty, roll < 6 { return nearMiss(of: random.pick(from: entryTokens)) }
        case 2:
            if !entryTokens.isEmpty, roll < 6 { return random.pick(from: entryTokens) }
        case 3:
            if !entryTokens.isEmpty, roll < 6 { return wrapped(random.pick(from: entryTokens)) }
        case 4:
            if roll < 4 { return random.pick(from: accentedWords) }
            if !entryTokens.isEmpty, roll < 7 { return caseVariant(of: random.pick(from: entryTokens)) }
        case 5:
            if roll < 4 { return random.pick(from: emojiWords) }
            if !entryTokens.isEmpty, roll < 7 { return random.pick(from: entryTokens) + random.pick(from: ["🎉", "🚀", "🌟"]) }
        case 6:
            if roll < 2 { return "" }
            if roll < 4 { return random.pick(from: ["...", "!!!", "---", "???", "''"]) }
        case 7, 8, 10:
            if !entryTokens.isEmpty, roll < 6 {
                return mode == 8 ? nearMiss(of: random.pick(from: entryTokens)) : random.pick(from: entryTokens)
            }
        case 11:
            if roll < 3 { return random.pick(from: ["a", "I", "x", "Z", "...", "---", "''"]) }
        default:
            break
        }

        switch random.nextInt(10) {
        case 0, 1, 2, 3:
            return random.pick(from: plainWords)
        case 4:
            return random.pick(from: accentedWords)
        case 5:
            return random.pick(from: emojiWords)
        case 6:
            return wrapped(random.pick(from: plainWords))
        case 7:
            return nearMiss(of: random.pick(from: plainWords))
        case 8:
            return caseVariant(of: random.pick(from: plainWords))
        default:
            if !entryTokens.isEmpty { return random.pick(from: entryTokens) }
            return random.pick(from: plainWords)
        }
    }

    /// One invented text for the entries, shaped by the mode.
    mutating func makeText(mode: Int, entryWords: [String]) -> String {
        if mode == 6 {
            switch random.nextInt(4) {
            case 0:
                return ""
            case 1:
                return random.pick(from: [" ", "\n", "  ", "\t", "\r\n"])
            default:
                break
            }
        }

        // A whole entry phrase stands in the text for the phrase modes: in another
        // case, with one token near-missed, or split by a line break.
        if [0, 7, 10].contains(mode), !entryWords.isEmpty, random.chance(1, 2) {
            let phrase = random.pick(from: entryWords)
            if mode == 0 {
                return caseVariant(of: phrase)
            }
            var tokens = phrase.split(separator: " ").map(String.init)
            if mode == 7, tokens.count > 1, random.chance(1, 2) {
                let position = random.nextInt(tokens.count)
                tokens[position] = nearMiss(of: tokens[position])
            }
            let joined = mode == 10 && random.chance(1, 2)
                ? tokens.joined(separator: random.pick(from: ["\n", "\t", "\r\n"]))
                : tokens.joined(separator: " ")
            let before = (0..<random.nextInt(0...4)).map { _ in random.pick(from: plainWords) }
            let after = (0..<random.nextInt(0...4)).map { _ in random.pick(from: plainWords) }
            return (before + [joined] + after).joined(separator: " ")
        }

        let entryTokens = entryWords.flatMap { $0.split(separator: " ").map(String.init) }
        let wordCount = random.nextInt(3...30)
        var words: [String] = []
        var gaps: [String] = []
        for wordIndex in 0..<wordCount {
            words.append(makeTextWord(mode: mode, entryTokens: entryTokens))
            if wordIndex < wordCount - 1 {
                gaps.append(makeSeparator(mode: mode))
            }
        }
        if random.chance(1, 6) {
            gaps.append(makeSeparator(mode: mode))
        }

        // A leading or trailing gap leaves an empty word at that end of the text.
        var text = random.chance(1, 6) ? makeSeparator(mode: mode) : ""
        for index in words.indices {
            text += words[index]
            if index < gaps.count {
                text += gaps[index]
            }
        }
        return text
    }

    /// One invented sequence: a text and the dictionary that goes with it. The mode
    /// cycles through the feature list, so each feature fills a fixed share of the
    /// sequences.
    mutating func sequence(at index: Int) -> (text: String, words: [CustomWord]) {
        let mode = index % 12
        let entryCount: Int
        if mode == 6, random.chance(1, 4) {
            entryCount = 0
        } else {
            entryCount = random.nextInt(1...8)
        }

        var words: [CustomWord] = []
        var entryWords: [String] = []
        for _ in 0..<entryCount {
            let entry = makeEntry(mode: mode, earlierWords: entryWords)
            words.append(entry)
            entryWords.append(entry.word)
        }
        return (makeText(mode: mode, entryWords: entryWords), words)
    }
}

/// The wall time of one run in milliseconds, on a monotonic clock.
private func timeMilliseconds(_ body: () -> Void) -> Double {
    let clock = ContinuousClock()
    let start = clock.now
    body()
    let elapsed = start.duration(to: clock.now)
    return Double(elapsed.components.seconds) * 1000 + Double(elapsed.components.attoseconds) / 1e15
}

/// The timing workload: 5,000 words and 200 entries, with exact hits, near misses and
/// plain words mixed in, so both matchers walk the same matching paths.
private func makeWorkload() -> (text: String, words: [CustomWord], wordCount: Int) {
    var generator = Generator(random: SeededRandom(seed: 0xC0FF_EE00_1234_5678))

    var words: [CustomWord] = []
    var entryTokens: [String] = []
    for _ in 0..<200 {
        let tokenCount = generator.random.nextInt(1...3)
        var tokens: [String] = []
        for _ in 0..<tokenCount {
            tokens.append(generator.random.pick(from: plainWords))
        }
        let word = tokens.joined(separator: " ")
        entryTokens += tokens
        let replacement: String?
        switch generator.random.nextInt(3) {
        case 0:
            replacement = nil
        case 1:
            replacement = word
        default:
            replacement = generator.caseVariant(of: word)
        }
        let threshold = generator.random.pick(from: [0.70, 0.80, 0.85, 0.90, 0.95])
        words.append(CustomWord(word: word, replacement: replacement, matchingThreshold: threshold))
    }

    let wordCount = 5_000
    var pieces: [String] = []
    for index in 0..<wordCount {
        let word: String
        switch generator.random.nextInt(10) {
        case 0, 1, 2, 3:
            word = generator.random.pick(from: plainWords)
        case 4, 5:
            word = generator.caseVariant(of: generator.random.pick(from: entryTokens))
        case 6, 7:
            word = generator.nearMiss(of: generator.random.pick(from: entryTokens))
        case 8:
            word = generator.wrapped(generator.random.pick(from: entryTokens))
        default:
            word = generator.random.pick(from: plainWords) + generator.random.pick(from: ["", "!", "🎉"])
        }
        pieces.append(word)
        if index < wordCount - 1 {
            pieces.append(generator.random.chance(1, 50) ? "\n" : " ")
        }
    }

    return (pieces.joined(), words, wordCount)
}

@Suite("Custom word matcher performance", .serialized)
struct CustomWordMatcherPerfTests {

    /// The matcher reports exactly what the reference reports, replacements
    /// included, on generated sequences that hold several tokens per entry, equal
    /// phrases in another case, near misses, ties, punctuation at the borders, accents,
    /// emoji, empty strings and a range of thresholds.
    @Test("the matcher equals the reference on 3072 generated sequences")
    func equalsReferenceOnGeneratedSequences() {
        var generator = Generator(random: SeededRandom(seed: 0x5EED_1234_ABCD_5678))
        var mismatches = 0
        for index in 0..<3_072 {
            let (text, words) = generator.sequence(at: index)
            let expected = ReferenceMatcher.applyReporting(text: text, customWords: words)
            let actual = CustomWordMatcher.applyReporting(text: text, customWords: words)
            if actual != expected {
                mismatches += 1
                if mismatches <= 5 {
                    Issue.record("sequence \(index) diverged for text \(text.debugDescription) and entries \(words.map(\.word).debugDescription)")
                }
            }
        }
        #expect(mismatches == 0, "\(mismatches) of 3072 sequences diverged")
    }

    /// The matcher on 5,000 words against 200 entries, timed against the
    /// reference over the best of three runs each. The printed line starts with WORDS
    /// so a run log can be searched for it.
    @Test("the matcher takes at most half the reference time on 5000 words and 200 entries")
    func takesAtMostHalfTheReferenceTime() {
        let (text, words, wordCount) = makeWorkload()
        #expect(wordCount == 5_000)
        #expect(words.count == 200)

        // One untimed run each, so both sides start warm and agree on the workload.
        let expected = ReferenceMatcher.applyReporting(text: text, customWords: words)
        let actual = CustomWordMatcher.applyReporting(text: text, customWords: words)
        #expect(actual == expected)

        var referenceMS = Double.infinity
        var newMS = Double.infinity
        for _ in 0..<3 {
            referenceMS = min(referenceMS, timeMilliseconds {
                _ = ReferenceMatcher.applyReporting(text: text, customWords: words)
            })
            newMS = min(newMS, timeMilliseconds {
                _ = CustomWordMatcher.applyReporting(text: text, customWords: words)
            })
        }

        print("WORDS reference_ms=\(String(format: "%.1f", referenceMS)) new_ms=\(String(format: "%.1f", newMS))")
        #expect(newMS <= referenceMS / 2, "matcher took \(newMS) ms against \(referenceMS) ms for the reference")
    }
}
