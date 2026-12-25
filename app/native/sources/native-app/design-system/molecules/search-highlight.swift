// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Search Highlight
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one search highlight of the app: one term extractor, one range merger, one attributed
// treatment and one view. Every search surface draws its matches through this component so a
// result reads the same in a title, a subtitle, an excerpt, a note and an answer.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. MATCH WEIGHT ATTRIBUTE
/// The weight a search match draws in. AttributedString has no built-in weight attribute that
/// carries across SwiftUI's text renderer, so the shared highlight records its own so the
/// treatment can be read back and pinned by a test beside the colour and background.
enum TranscriberSearchHighlightWeight: String, Codable, Hashable, Sendable {
    case medium
}

struct TranscriberSearchHighlightWeightAttribute: AttributedStringKey {
    typealias Value = TranscriberSearchHighlightWeight
    static let name = "transcriberSearchHighlightWeight"
}

extension AttributeScopes {
    struct TranscriberSearchHighlightAttributes: AttributeScope {
        let transcriberSearchHighlightWeight: TranscriberSearchHighlightWeightAttribute
    }

    var transcriberSearchHighlight: TranscriberSearchHighlightAttributes.Type { TranscriberSearchHighlightAttributes.self }
}

extension AttributeDynamicLookup {
    subscript<T: AttributedStringKey>(
        dynamicMember keyPath: KeyPath<AttributeScopes.TranscriberSearchHighlightAttributes, T>
    ) -> T {
        self[T.self]
    }
}

// MARK: - 3. MATCHING LOGIC
/// Pure matching rules behind the highlight, free of views so a screen, a table cell and a test
/// can build the same ranges and attributed text without drawing anything.
enum TranscriberSearchHighlightLogic {
    /// Marks that join two words into one, as in "follow-up" or "team's": a match on each side
    /// of one of these reads as one word, so the tint runs through the mark.
    static let joiners: Set<Character> = ["-", "\u{2010}", "\u{2011}", "\u{2013}", "'", "\u{2019}"]

    /// The one match weight, the one match foreground and the one match background.
    static let matchWeight: Font.Weight = .medium
    static let matchInk: Color = TranscriberTheme.textPrimary
    static let matchBackground: Color = TranscriberTheme.searchHighlight

    /// The query's words of 2 or more letters, lowercased, without duplicates, longest first. A
    /// joined word such as "follow-up" also counts whole, so the text's own "follow-up" tints as
    /// one run, while its parts still find "follow up" written apart.
    static func terms(in query: String) -> [String] {
        var seen = Set<String>()
        for word in query.split(whereSeparator: { !($0.isLetter || $0.isNumber) }) {
            let term = word.lowercased()
            guard term.count >= 2 else { continue }
            seen.insert(term)
        }
        for token in query.split(whereSeparator: \.isWhitespace) {
            let trimmed = token.drop { !($0.isLetter || $0.isNumber) }
            let whole = String(trimmed.reversed().drop { !($0.isLetter || $0.isNumber) }.reversed()).lowercased()
            guard whole.contains(where: joiners.contains), whole.count >= 2 else { continue }
            seen.insert(whole)
        }
        return seen.sorted { left, right in
            left.count == right.count ? left < right : left.count > right.count
        }
    }

    /// Ranges in `text` that match any term, case and diacritic insensitive, merged where they
    /// overlap, touch or sit across one joining mark, in text order. `wholeWords` keeps only the
    /// matches that are words of their own, for a surface whose count was made word by word.
    static func ranges(in text: String, terms: [String], wholeWords: Bool = false) -> [Range<String.Index>] {
        var found: [Range<String.Index>] = []
        for term in terms where !term.isEmpty {
            var start = text.startIndex
            if term.contains(where: joiners.contains) {
                // A joined term matches any hyphen or apostrophe variant of its joining mark,
                // so "team's" finds "team\u{2019}s" and "follow-up" finds "follow\u{2011}up".
                let joinerClass = "[" + joiners.map { $0 == "-" ? "\\-" : String($0) }.joined() + "]"
                let pattern = term.map { character -> String in
                    joiners.contains(character) ? joinerClass : NSRegularExpression.escapedPattern(for: String(character))
                }.joined()
                while start < text.endIndex,
                      let match = text.range(of: pattern, options: [.regularExpression, .caseInsensitive, .diacriticInsensitive],
                                             range: start..<text.endIndex) {
                    guard match.lowerBound < match.upperBound else { break }
                    found.append(match)
                    start = match.upperBound
                }
            } else {
                while start < text.endIndex,
                    let match = text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive],
                        range: start..<text.endIndex) {
                    found.append(match)
                    start = match.upperBound
                }
            }
        }
        // Each match is judged before the merge, so a word inside another never widens a run.
        if wholeWords { found.removeAll { !standsAlone($0, in: text) } }
        return merged(found, in: text)
    }

    /// Merges explicit match ranges the same way term matches merge, so a caller that already
    /// computed its ranges, such as an index hit or a transcript find, draws one run per match.
    static func ranges(in text: String, explicit ranges: [Range<String.Index>]) -> [Range<String.Index>] {
        let valid = ranges.filter { $0.lowerBound >= text.startIndex && $0.upperBound <= text.endIndex && $0.lowerBound <= $0.upperBound }
        return merged(valid, in: text)
    }

    /// Builds an AttributedString of `text` with every matching range drawn in primary text at
    /// medium weight on the search highlight background, which stays visible on a selected row
    /// as well as on a plain one. Passing `font` also sets a medium weight font on each match so
    /// a SwiftUI `Text` draws the weight directly.
    static func attributed(_ text: String, terms: [String], font: Font? = nil,
                           background: Color = TranscriberTheme.searchHighlight,
                           wholeWords: Bool = false) -> AttributedString {
        attributed(text, ranges: ranges(in: text, terms: terms, wholeWords: wholeWords), font: font,
                   background: background)
    }

    static func attributed(_ text: String, ranges explicitRanges: [Range<String.Index>], font: Font? = nil,
                           background: Color = TranscriberTheme.searchHighlight) -> AttributedString {
        var attributed = AttributedString(text)
        for range in ranges(in: text, explicit: explicitRanges) where range.lowerBound < range.upperBound {
            guard let lower = AttributedString.Index(range.lowerBound, within: attributed),
                let upper = AttributedString.Index(range.upperBound, within: attributed) else { continue }
            attributed[lower..<upper].backgroundColor = background
            attributed[lower..<upper].foregroundColor = matchInk
            attributed[lower..<upper].transcriberSearchHighlightWeight = .medium
            if let font { attributed[lower..<upper].font = font.weight(matchWeight) }
        }
        return attributed
    }

    /// Highlights every match in existing attributed content, keeping its links, inline markdown
    /// styles and other attributes, and applying the same foreground, weight and background.
    /// Passing `font` also sets a medium weight font on each match, as the attributed builder
    /// does, so the match draws medium even where the custom weight attribute cannot reach.
    static func highlighted(_ attributed: AttributedString, terms: [String], font: Font? = nil,
                            background: Color = TranscriberTheme.searchHighlight) -> AttributedString {
        guard !terms.isEmpty else { return attributed }
        var result = attributed
        let plain = String(attributed.characters)
        for range in ranges(in: plain, terms: terms) {
            guard let lower = AttributedString.Index(range.lowerBound, within: attributed),
                  let upper = AttributedString.Index(range.upperBound, within: attributed) else { continue }
            apply(to: &result, range: lower..<upper, background: background, font: font)
        }
        return result
    }

    static func highlighted(_ attributed: AttributedString, explicitRanges: [Range<AttributedString.Index>],
                            font: Font? = nil,
                            background: Color = TranscriberTheme.searchHighlight) -> AttributedString {
        var result = attributed
        for range in explicitRanges where range.lowerBound < range.upperBound {
            apply(to: &result, range: range, background: background, font: font)
        }
        return result
    }

    /// The ranges of every term in existing attributed content, in text order, merged where
    /// they overlap or touch, computed over its characters so they match the string form.
    static func matchRanges(in attributed: AttributedString, terms: [String]) -> [Range<AttributedString.Index>] {
        let plain = String(attributed.characters)
        return ranges(in: plain, terms: terms).compactMap { range in
            guard let lower = AttributedString.Index(range.lowerBound, within: attributed),
                  let upper = AttributedString.Index(range.upperBound, within: attributed) else { return nil }
            return lower..<upper
        }
    }

    /// How many occurrences of the terms a text holds, the number `TranscriberMatchCount` names.
    static func occurrenceCount(in text: String, terms: [String]) -> Int {
        ranges(in: text, terms: terms).count
    }

    private static func apply(to result: inout AttributedString, range: Range<AttributedString.Index>,
                              background: Color, font: Font?) {
        result[range].backgroundColor = background
        result[range].foregroundColor = matchInk
        result[range].transcriberSearchHighlightWeight = .medium
        // The custom weight attribute does not reach SwiftUI's text renderer, so a passed font
        // also sets the medium weight on the range directly, as the attributed builder does.
        if let font { result[range].font = font.weight(matchWeight) }
    }

    /// Whether no letter or number stands directly before or after the match.
    private static func standsAlone(_ range: Range<String.Index>, in text: String) -> Bool {
        func isWordCharacter(_ character: Character) -> Bool { character.isLetter || character.isNumber }
        if range.lowerBound > text.startIndex, isWordCharacter(text[text.index(before: range.lowerBound)]) {
            return false
        }
        return range.upperBound == text.endIndex || !isWordCharacter(text[range.upperBound])
    }

    /// Whether one joining mark alone sits between two matches, as the hyphen of "follow-up"
    /// does when the query wrote "follow up".
    private static func joins(_ left: Range<String.Index>, _ right: Range<String.Index>, in text: String) -> Bool {
        guard left.upperBound < right.lowerBound, text.index(after: left.upperBound) == right.lowerBound else {
            return false
        }
        return joiners.contains(text[left.upperBound])
    }

    /// Sorts the ranges and folds the ones that touch, overlap or sit across one joining mark, so
    /// a term that contains another leaves one tinted run instead of two stacked fills, and a
    /// joined word never shows a gap at its hyphen.
    private static func merged(_ ranges: [Range<String.Index>], in text: String) -> [Range<String.Index>] {
        let ordered = ranges.sorted { left, right in
            left.lowerBound == right.lowerBound
                ? left.upperBound > right.upperBound : left.lowerBound < right.lowerBound
        }
        var result: [Range<String.Index>] = []
        for range in ordered {
            if let last = result.last, range.lowerBound <= last.upperBound || joins(last, range, in: text) {
                result[result.count - 1] = last.lowerBound..<Swift.max(last.upperBound, range.upperBound)
            } else {
                result.append(range)
            }
        }
        return result
    }
}

// MARK: - 4. VIEW
/// The shared search highlight view. Draws text with its matches styled once: `textPrimary` at
/// medium weight on `searchHighlight`. Selection plates, citation ranges and playback tints stay
/// separate states and never use this component.
struct TranscriberSearchHighlight: View {
    let attributed: AttributedString
    /// The line's own font. The unmarked words need it too, or they would inherit another size
    /// than the matches and one line would mix two. Nil leaves the whole line to the caller.
    let font: Font?

    init(_ text: String, terms: [String], font: Font? = nil,
         background: Color = TranscriberTheme.searchHighlight) {
        self.attributed = TranscriberSearchHighlightLogic.attributed(text, terms: terms, font: font, background: background)
        self.font = font
    }

    init(_ text: String, explicitRanges: [Range<String.Index>], font: Font? = nil,
         background: Color = TranscriberTheme.searchHighlight) {
        self.attributed = TranscriberSearchHighlightLogic.attributed(text, ranges: explicitRanges, font: font, background: background)
        self.font = font
    }

    init(attributed: AttributedString, terms: [String], font: Font? = nil,
         background: Color = TranscriberTheme.searchHighlight) {
        self.attributed = TranscriberSearchHighlightLogic.highlighted(attributed, terms: terms, font: font, background: background)
        self.font = font
    }

    var body: some View {
        // No font modifier without a font, so such a caller's own still reaches the line.
        if let font {
            Text(attributed).font(font)
        } else {
            Text(attributed)
        }
    }
}
