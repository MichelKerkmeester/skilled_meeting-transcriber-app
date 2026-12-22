// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Browser
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. DICTIONARY SORT
/// The field a dictionary list sorts by, one per column of the Dictionary table.
public enum DictionarySortKey: String, CaseIterable, Identifiable, Sendable {
    case word, replacement, threshold, tags, addedAt

    public var id: String { rawValue }

    /// The column name the table and the sort chip use.
    public var title: String {
        switch self {
        case .word: return "Heard as"
        case .replacement: return "Write as"
        case .threshold: return "Match"
        case .tags: return "Tags"
        case .addedAt: return "Added"
        }
    }

    /// The direction a first click on the column picks: text from A, the strictest match and the
    /// newest word first, as Finder sorts names up and dates down.
    public var defaultAscending: Bool {
        switch self {
        case .word, .replacement, .tags: return true
        case .threshold, .addedAt: return false
        }
    }

    public func directionTitle(ascending: Bool) -> String {
        switch self {
        case .word, .replacement, .tags: return ascending ? "A to Z" : "Z to A"
        case .threshold: return ascending ? "Low to high" : "High to low"
        case .addedAt: return ascending ? "Oldest first" : "Newest first"
        }
    }
}

/// A sort of the dictionary: a field and a direction. The four named values are the sorts the
/// list offered before every column could sort, kept so stored queries and the command line
/// read the same.
public struct DictionarySort: Hashable, Sendable {
    public var key: DictionarySortKey
    public var ascending: Bool

    public init(key: DictionarySortKey, ascending: Bool) {
        self.key = key
        self.ascending = ascending
    }

    public init(key: DictionarySortKey) {
        self.init(key: key, ascending: key.defaultAscending)
    }

    public static let newest = DictionarySort(key: .addedAt, ascending: false)
    public static let oldest = DictionarySort(key: .addedAt, ascending: true)
    public static let alphabetical = DictionarySort(key: .word, ascending: true)
    public static let reverseAlphabetical = DictionarySort(key: .word, ascending: false)

    /// "Heard as, A to Z".
    public var title: String { "\(key.title), \(key.directionTitle(ascending: ascending))" }

    /// The sort after a click on a column header: the same column reverses, another column
    /// starts in its own first direction.
    public func clicked(_ column: DictionarySortKey) -> DictionarySort {
        column == key ? DictionarySort(key: key, ascending: !ascending) : DictionarySort(key: column)
    }
}

// MARK: - 3. DICTIONARY REPLACEMENT FILTER
public enum DictionaryReplacementFilter: String, CaseIterable, Identifiable, Sendable {
    case all, withReplacement, plain

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all: return "All words"
        case .withReplacement: return "With replacement"
        case .plain: return "Plain words"
        }
    }
}

// MARK: - 4. DICTIONARY THRESHOLD FILTER
public enum DictionaryThresholdFilter: String, CaseIterable, Identifiable, Sendable {
    case all, strict, standard, loose

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all: return "Any threshold"
        case .strict: return "Strict, above 85%"
        case .standard: return "Default, 85%"
        case .loose: return "Loose, below 85%"
        }
    }
}

// MARK: - 5. DICTIONARY TAG FILTER
public enum DictionaryTagFilter: Hashable, Sendable {
    case all
    case untagged
    case tag(String)
}

// MARK: - 6. DICTIONARY TAG COUNT
public struct DictionaryTagCount: Equatable, Sendable {
    public let tag: String
    public let count: Int

    public init(tag: String, count: Int) {
        self.tag = tag
        self.count = count
    }
}

// MARK: - 7. DICTIONARY QUERY
public struct DictionaryQuery: Equatable, Sendable {
    public var search = ""
    public var sort: DictionarySort = .newest
    public var replacement: DictionaryReplacementFilter = .all
    public var threshold: DictionaryThresholdFilter = .all
    public var tag: DictionaryTagFilter = .all

    public init() {}

    public var isFiltering: Bool {
        !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || replacement != .all || threshold != .all || tag != .all
    }

    public mutating func clearFilters() {
        search = ""
        replacement = .all
        threshold = .all
        tag = .all
    }

    public func resolved(against words: [CustomWord]) -> DictionaryQuery {
        guard case let .tag(name) = tag else { return self }
        let key = name.lowercased()
        guard !words.contains(where: { $0.tags.contains { $0.lowercased() == key } }) else { return self }
        var copy = self
        copy.tag = .all
        return copy
    }
}

// MARK: - 8. DICTIONARY BROWSER
public enum DictionaryBrowser {
    public static let defaultThresholdPercent = 85

    public static func foldedKey(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    public static func matches(_ word: CustomWord, query: DictionaryQuery) -> Bool {
        let needle = foldedKey(query.search.trimmingCharacters(in: .whitespacesAndNewlines))
        if !needle.isEmpty,
           !foldedKey(word.word).contains(needle),
           !foldedKey(word.replacement ?? "").contains(needle) {
            return false
        }
        let hasReplacement = !(word.replacement ?? "").isEmpty
        switch query.replacement {
        case .all: break
        case .withReplacement: if !hasReplacement { return false }
        case .plain: if hasReplacement { return false }
        }
        let percent = Int((word.matchingThreshold * 100).rounded())
        switch query.threshold {
        case .all: break
        case .strict: if percent <= defaultThresholdPercent { return false }
        case .standard: if percent != defaultThresholdPercent { return false }
        case .loose: if percent >= defaultThresholdPercent { return false }
        }
        switch query.tag {
        case .all: break
        case .untagged: if !word.tags.isEmpty { return false }
        case let .tag(name):
            let key = name.lowercased()
            if !word.tags.contains(where: { $0.lowercased() == key }) { return false }
        }
        return true
    }

    public static func sorted(_ words: [CustomWord], by sort: DictionarySort) -> [CustomWord] {
        let indexed = Array(words.enumerated())
        switch sort.key {
        case .addedAt:
            let oldest = indexed.sorted { a, b in
                switch (a.element.addedAt, b.element.addedAt) {
                case (nil, nil): return a.offset < b.offset
                case (nil, _): return true
                case (_, nil): return false
                case let (x?, y?): return x == y ? a.offset < b.offset : x < y
                }
            }.map(\.element)
            return sort.ascending ? oldest : Array(oldest.reversed())
        case .word:
            let keyed = indexed.map { (offset: $0.offset, element: $0.element, key: foldedKey($0.element.word)) }
            return keyed.sorted { a, b in
                if a.key == b.key { return a.offset < b.offset }
                return sort.ascending ? a.key < b.key : a.key > b.key
            }.map(\.element)
        case .replacement:
            return sortedMissingLast(indexed, ascending: sort.ascending) { word in
                word.replacement.flatMap { $0.isEmpty ? nil : foldedKey($0) }
            }
        case .tags:
            return sortedMissingLast(indexed, ascending: sort.ascending) { word in
                word.tags.first.map(foldedKey)
            }
        case .threshold:
            return sortedMissingLast(indexed, ascending: sort.ascending) { word in
                Int((word.matchingThreshold * 100).rounded())
            }
        }
    }

    /// Sorts by a value some words lack. Words without one go last in either direction, so a
    /// reversed column still opens on the words that have it. Equal values keep their order.
    private static func sortedMissingLast<Value: Comparable>(
        _ indexed: [(offset: Int, element: CustomWord)],
        ascending: Bool,
        value: (CustomWord) -> Value?
    ) -> [CustomWord] {
        let keyed = indexed.map { (offset: $0.offset, element: $0.element, key: value($0.element)) }
        return keyed.sorted { a, b in
            switch (a.key, b.key) {
            case (nil, nil): return a.offset < b.offset
            case (nil, _): return false
            case (_, nil): return true
            case let (x?, y?): return x == y ? a.offset < b.offset : (ascending ? x < y : x > y)
            }
        }.map(\.element)
    }

    public static func visible(_ words: [CustomWord], query: DictionaryQuery) -> [CustomWord] {
        let resolved = query.resolved(against: words)
        return sorted(words.filter { matches($0, query: resolved) }, by: resolved.sort)
    }

    public static func tagCounts(in words: [CustomWord]) -> [DictionaryTagCount] {
        var spelling: [String: String] = [:]
        var counts: [String: Int] = [:]
        for word in words {
            for tag in word.tags {
                let key = tag.lowercased()
                if spelling[key] == nil { spelling[key] = tag }
                counts[key, default: 0] += 1
            }
        }
        return counts.keys
            .sorted { foldedKey($0) < foldedKey($1) }
            .map { DictionaryTagCount(tag: spelling[$0] ?? $0, count: counts[$0] ?? 0) }
    }

    public static func displayedTagFilter(_ filter: DictionaryTagFilter, tagCounts: [DictionaryTagCount]) -> DictionaryTagFilter {
        guard case let .tag(name) = filter else { return filter }
        let key = name.lowercased()
        guard let match = tagCounts.first(where: { $0.tag.lowercased() == key }) else { return .all }
        return .tag(match.tag)
    }

    public static func canonicalTag(_ raw: String, existing: [String]) -> String? {
        guard let cleaned = CustomWord.normalizedTags([raw]).first else { return nil }
        let key = cleaned.lowercased()
        return existing.first { $0.lowercased() == key } ?? cleaned
    }

    public static func countLabel(visible: Int, total: Int) -> String {
        let noun = total == 1 ? "word" : "words"
        return visible == total ? "\(total) \(noun)" : "\(visible) of \(total) \(noun)"
    }

    public static func effectiveSelection(_ selection: Set<UUID>, visible: [CustomWord]) -> Set<UUID> {
        selection.intersection(visible.map(\.id))
    }

    public static func deleteTitle(count: Int) -> String {
        count == 1 ? "Delete 1 word?" : "Delete \(count) words?"
    }
}

// MARK: - 9. DICTIONARY EDITS
public enum DictionaryEdits {
    public static func adding(tag: String, to ids: Set<UUID>, in words: [CustomWord]) -> [CustomWord] {
        let existing = DictionaryBrowser.tagCounts(in: words).map(\.tag)
        guard let canonical = DictionaryBrowser.canonicalTag(tag, existing: existing) else { return words }
        return words.map { word in
            guard ids.contains(word.id) else { return word }
            var copy = word
            copy.tags = CustomWord.normalizedTags(word.tags + [canonical])
            return copy
        }
    }

    public static func removing(tag: String, from ids: Set<UUID>, in words: [CustomWord]) -> [CustomWord] {
        let key = tag.lowercased()
        return words.map { word in
            guard ids.contains(word.id) else { return word }
            var copy = word
            copy.tags = word.tags.filter { $0.lowercased() != key }
            return copy
        }
    }

    public static func removing(ids: Set<UUID>, from words: [CustomWord]) -> [CustomWord] {
        words.filter { !ids.contains($0.id) }
    }

    /// Gives every listed word the same threshold, clamped to the range a word may carry.
    public static func setting(threshold: Double, for ids: Set<UUID>, in words: [CustomWord]) -> [CustomWord] {
        let clamped = min(max(threshold, CustomWord.thresholdRange.lowerBound), CustomWord.thresholdRange.upperBound)
        return words.map { word in
            guard ids.contains(word.id) else { return word }
            var copy = word
            copy.matchingThreshold = clamped
            return copy
        }
    }

    /// A copy of one word with a new id and date, placed right after it. Nil when the id is unknown.
    public static func duplicating(id: UUID, in words: [CustomWord], now: Date) -> (words: [CustomWord], copyID: UUID)? {
        guard let index = words.firstIndex(where: { $0.id == id }) else { return nil }
        let original = words[index]
        let copy = CustomWord(word: original.word, replacement: original.replacement,
                              matchingThreshold: original.matchingThreshold, addedAt: now, tags: original.tags)
        var result = words
        result.insert(copy, at: index + 1)
        return (result, copy.id)
    }
}
