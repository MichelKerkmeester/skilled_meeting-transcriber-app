// ───────────────────────────────────────────────────────────────
// MODULE: Search Excerpt Highlight Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
@testable import MuesliNativeApp

@Suite("Search excerpt highlight")
struct SearchExcerptHighlightTests {
    @Test("Query terms drop short words, lowercase, deduplicate and lead with the longest")
    func queryTerms() {
        #expect(SearchExcerptHighlight.terms(in: "Quillet  beta q") == ["quillet", "beta"])
        #expect(SearchExcerptHighlight.terms(in: "   ") == [])
    }

    @Test("Every occurrence of every term becomes a range in text order")
    func matchRanges() {
        let text = "Ship the Quillet beta; quillet!"
        let ranges = SearchExcerptHighlight.ranges(in: text, terms: ["quillet", "beta"])
        #expect(ranges.count == 3)
        #expect(ranges.map { String(text[$0]) } == ["Quillet", "beta", "quillet"])
        #expect(ranges.map { text.distance(from: text.startIndex, to: $0.lowerBound) } == [9, 17, 23])
    }

    @Test("A term matches text that carries different diacritics")
    func diacriticInsensitiveMatch() {
        let text = "Résumé"
        let ranges = SearchExcerptHighlight.ranges(in: text, terms: ["resume"])
        #expect(ranges.count == 1)
        #expect(ranges.first.map { String(text[$0]) } == "Résumé")
    }

    @Test("Overlapping terms become one merged range")
    func overlappingTermsMerge() {
        let text = "roadmap"
        let ranges = SearchExcerptHighlight.ranges(in: text, terms: ["road", "roadmap"])
        #expect(ranges.count == 1)
        #expect(ranges.first == text.startIndex..<text.endIndex)
    }

    @Test("A hyphenated word tints as one run, from a joined query or from its parts")
    func hyphenatedMatchHasNoGap() {
        #expect(SearchExcerptHighlight.terms(in: "Follow-up notes") == ["follow-up", "follow", "notes", "up"])
        let text = "Send the follow-up and the sign\u{2011}off"
        for query in ["follow-up", "follow up"] {
            let ranges = SearchExcerptHighlight.ranges(in: text, terms: SearchExcerptHighlight.terms(in: query))
            #expect(ranges.map { String(text[$0]) } == ["follow-up"], "query \(query)")
        }
        let signOff = SearchExcerptHighlight.ranges(in: text, terms: SearchExcerptHighlight.terms(in: "sign off"))
        #expect(signOff.map { String(text[$0]) } == ["sign\u{2011}off"])
        // Words that a space or other punctuation keeps apart stay two runs.
        let apart = SearchExcerptHighlight.ranges(in: "beta; quillet", terms: ["beta", "quillet"])
        #expect(apart.count == 2)
    }

    @Test("No terms leave the text untouched")
    func emptyTermsLeaveTextAlone() {
        let text = "Ship the Quillet beta"
        #expect(SearchExcerptHighlight.ranges(in: text, terms: []).isEmpty)
        let attributed = SearchExcerptHighlight.attributed(text, terms: [], background: .red)
        #expect(String(attributed.characters) == text)
        #expect(attributed.runs.allSatisfy { $0.backgroundColor == nil })
    }

    @Test("The attributed text keeps its characters and tints each match")
    func attributedTextTintsMatches() {
        let text = "Ship the Quillet beta; quillet!"
        let attributed = SearchExcerptHighlight.attributed(text, terms: ["quillet", "beta"], background: .red)
        #expect(String(attributed.characters) == text)
        let firstMatch = SearchExcerptHighlight.ranges(in: text, terms: ["quillet", "beta"]).first
        let firstTinted = attributed.runs.first { $0.backgroundColor != nil }
        #expect(firstTinted.map { String(attributed[$0.range].characters) } == "Quillet")
        #expect(firstTinted?.range.lowerBound == firstMatch.flatMap { AttributedString.Index($0.lowerBound, within: attributed) })
    }

    @Test("A match stays visible on the selected row as well as on a plain one")
    func matchTintSurvivesSelection() {
        let tint = MuesliTheme.defaultAccentHex
        let opacity = MuesliTheme.searchMatchOpacity
        for surface in [MuesliTheme.surfaceSelectedHex, MuesliTheme.backgroundRaisedHex, MuesliTheme.backgroundBaseHex] {
            let behindMatch = MuesliContrast.composite(tint, opacity: opacity, over: surface)
            #expect(MuesliContrast.ratio(behindMatch, surface) >= 1.5)
            #expect(MuesliContrast.ratio(MuesliTheme.textPrimaryHex, behindMatch) >= 4.5)
        }
        let attributed = SearchExcerptHighlight.attributed("Ship the beta", terms: ["beta"])
        let match = attributed.runs.first { $0.backgroundColor != nil }
        #expect(match?.foregroundColor == MuesliTheme.textPrimary)
    }
}
