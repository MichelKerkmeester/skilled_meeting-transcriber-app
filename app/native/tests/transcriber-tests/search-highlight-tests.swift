// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Search Highlight Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// The one shared search highlight: its term rules, matching, merged ranges, explicit range
/// and attributed content input, preserved links and styles, and the one match count wording.
@Suite("Transcriber search highlight")
struct TranscriberSearchHighlightTests {
    // MARK: - Terms and ranges

    @Test("Query terms keep two or more letters or digits, lowercase, deduplicate and lead with the longest")
    func queryTerms() {
        #expect(TranscriberSearchHighlightLogic.terms(in: "Quillet  beta q") == ["quillet", "beta"])
        #expect(TranscriberSearchHighlightLogic.terms(in: "   ") == [])
        #expect(TranscriberSearchHighlightLogic.terms(in: "a 1 ab") == ["ab"])
        #expect(TranscriberSearchHighlightLogic.terms(in: "Follow-up notes") == ["follow-up", "follow", "notes", "up"])
    }

    @Test("Every occurrence of every term becomes a range in text order")
    func matchRanges() {
        let text = "Ship the Quillet beta; quillet!"
        let ranges = TranscriberSearchHighlightLogic.ranges(in: text, terms: ["quillet", "beta"])
        #expect(ranges.count == 3)
        #expect(ranges.map { String(text[$0]) } == ["Quillet", "beta", "quillet"])
        #expect(ranges.map { text.distance(from: text.startIndex, to: $0.lowerBound) } == [9, 17, 23])
    }

    @Test("Matching ignores case and diacritics")
    func diacriticAndCaseInsensitiveMatch() {
        let text = "Résumé RESUME résumé"
        let ranges = TranscriberSearchHighlightLogic.ranges(in: text, terms: ["resume"])
        #expect(ranges.count == 3)
        #expect(ranges.map { String(text[$0]) } == ["Résumé", "RESUME", "résumé"])
    }

    @Test("Overlapping and touching terms become one merged range")
    func overlappingAndTouchingTermsMerge() {
        let text = "roadmap"
        #expect(TranscriberSearchHighlightLogic.ranges(in: text, terms: ["road", "roadmap"]).count == 1)
        #expect(TranscriberSearchHighlightLogic.ranges(in: text, terms: ["road", "roadmap"]).first == text.startIndex..<text.endIndex)
        let touching = TranscriberSearchHighlightLogic.ranges(in: "ab", terms: ["a", "b"])
        #expect(touching.count == 1)
    }

    @Test("A hyphen or apostrophe joining two words tints as one run from a joined query or from its parts")
    func joinedWordHasNoGap() {
        let text = "Send the follow-up and the team\u{2019}s sign\u{2011}off"
        for query in ["follow-up", "follow up"] {
            let ranges = TranscriberSearchHighlightLogic.ranges(in: text, terms: TranscriberSearchHighlightLogic.terms(in: query))
            #expect(ranges.map { String(text[$0]) } == ["follow-up"], "query \(query)")
        }
        let team = TranscriberSearchHighlightLogic.ranges(in: text, terms: TranscriberSearchHighlightLogic.terms(in: "team's"))
        #expect(team.map { String(text[$0]) } == ["team\u{2019}s"])
        let signOff = TranscriberSearchHighlightLogic.ranges(in: text, terms: TranscriberSearchHighlightLogic.terms(in: "sign off"))
        #expect(signOff.map { String(text[$0]) } == ["sign\u{2011}off"])
        let apart = TranscriberSearchHighlightLogic.ranges(in: "beta; quillet", terms: ["beta", "quillet"])
        #expect(apart.count == 2)
    }

    @Test("Whole words leaves a match inside a longer word unmarked, and part of a word marks without it")
    func wholeWordsOnly() {
        let text = "Check whether the theme fits, then the2 and (the) end of the."
        func marked(_ terms: [String], wholeWords: Bool) -> [String] {
            TranscriberSearchHighlightLogic.ranges(in: text, terms: terms, wholeWords: wholeWords).map { String(text[$0]) }
        }
        #expect(marked(["the"], wholeWords: true) == ["the", "the", "the"])
        #expect(marked(["the"], wholeWords: false).count == 7)
        // A half typed word has no whole match, so the list that filters by substring asks for parts.
        #expect(marked(["wheth"], wholeWords: false) == ["wheth"])
        #expect(marked(["wheth"], wholeWords: true).isEmpty)
        let tinted = TranscriberSearchHighlightLogic.attributed("whether the end", terms: ["the"], wholeWords: true)
        #expect(tinted.runs.filter { $0.backgroundColor != nil }.map { String(tinted[$0.range].characters) } == ["the"])
        let joined = "the team\u{2019}s follow-up"
        let terms = TranscriberSearchHighlightLogic.terms(in: "team's follow up")
        #expect(TranscriberSearchHighlightLogic.ranges(in: joined, terms: terms, wholeWords: true)
            .map { String(joined[$0]) } == ["team\u{2019}s", "follow-up"])
    }

    @Test("A list row marks whole words in its title only when its caller asks")
    @MainActor
    func rowTitleWholeWords() throws {
        func pixels(_ terms: [String], wholeWords: Bool) throws -> Data {
            let row = TranscriberListRow(icon: nil, title: "whether", titleHighlights: terms,
                                         titleMatchesWholeWords: wholeWords, isSelected: false,
                                         onSelect: {}, onActivate: {})
            let renderer = ImageRenderer(content: row.frame(width: 240))
            return try #require(renderer.cgImage?.dataProvider?.data) as Data
        }
        let plain = try pixels([], wholeWords: false)
        #expect(try pixels(["the"], wholeWords: false) != plain)
        #expect(try pixels(["the"], wholeWords: true) == plain)
    }

    @Test("Explicit match ranges are accepted and merged like term matches")
    func explicitRanges() {
        let text = "Ship the Quillet beta"
        let lower = text.range(of: "Quillet")!
        let beta = text.range(of: "beta")!
        let attributed = TranscriberSearchHighlightLogic.attributed(text, ranges: [lower, beta])
        #expect(String(attributed.characters) == text)
        let tinted = attributed.runs.filter { $0.backgroundColor != nil }.map { String(attributed[$0.range].characters) }
        #expect(tinted == ["Quillet", "beta"])
        let merged = TranscriberSearchHighlightLogic.ranges(in: text, explicit: [lower, text.range(of: "Qui")!])
        #expect(merged.count == 1)
        #expect(merged.first.map { String(text[$0]) } == "Quillet")
    }

    // MARK: - Treatment

    @Test("A match draws textPrimary at medium weight on the searchHighlight background")
    func treatmentIsPinned() {
        #expect(TranscriberSearchHighlightLogic.matchInk == TranscriberTheme.textPrimary)
        #expect(TranscriberSearchHighlightLogic.matchBackground == TranscriberTheme.searchHighlight)
        #expect(TranscriberSearchHighlightLogic.matchWeight == .medium)
        #expect(TranscriberTheme.searchHighlightOpacity == TranscriberTheme.accentTintHover)
        let attributed = TranscriberSearchHighlightLogic.attributed("Ship the beta", terms: ["beta"])
        let runs = attributed.runs.filter { $0.backgroundColor != nil }
        #expect(runs.count == 1)
        let run = runs[0]
        #expect(run.backgroundColor == TranscriberTheme.searchHighlight)
        #expect(run.foregroundColor == TranscriberTheme.textPrimary)
        #expect(run.transcriberSearchHighlightWeight == .medium)
        #expect(String(attributed[run.range].characters) == "beta")
    }

    @Test("The attributed builder sets a medium font when one is given")
    func fontWeightIsApplied() {
        let attributed = TranscriberSearchHighlightLogic.attributed("Ship the beta", terms: ["beta"], font: TranscriberTheme.callout())
        let run = attributed.runs.first { $0.backgroundColor != nil }
        #expect(run?.font != nil)
    }

    @Test("The attributed content route sets a medium font when one is given")
    func highlightedFontWeightIsApplied() {
        let content = AttributedString("Read the beta notes")
        let highlighted = TranscriberSearchHighlightLogic.highlighted(content, terms: ["beta"], font: TranscriberTheme.callout())
        let run = highlighted.runs.first { $0.backgroundColor != nil }
        #expect(run?.font != nil)
        #expect(String(highlighted[run!.range].characters) == "beta")
        let without = TranscriberSearchHighlightLogic.highlighted(content, terms: ["beta"])
        #expect(without.runs.first { $0.backgroundColor != nil }?.font == nil)
    }

    @Test("The view draws the words outside a match in the passed font, on every input route")
    @MainActor
    func passedFontReachesEveryWord() throws {
        func size(_ view: some View) throws -> CGSize {
            let image = try #require(ImageRenderer(content: view).cgImage)
            return CGSize(width: image.width, height: image.height)
        }
        let large = Font.system(size: 24)
        let small = Font.system(size: 10)
        let text = "Ship the beta"
        let expected = try size(Text(text).font(large))
        // With no match, only the view's own font can make the words large inside a small context.
        #expect(try size(TranscriberSearchHighlight(text, terms: [], font: large).font(small)) == expected)
        #expect(try size(TranscriberSearchHighlight(text, explicitRanges: [], font: large).font(small)) == expected)
        #expect(try size(TranscriberSearchHighlight(attributed: AttributedString(text), terms: [], font: large)
            .font(small)) == expected)
        // Without a font the caller's still reaches the line.
        #expect(try size(TranscriberSearchHighlight(text, terms: []).font(large)) == expected)
    }

    @Test("Existing attributed content keeps its links, inline styles and other attributes")
    func attributedContentPreservesLinksAndStyles() {
        var content = AttributedString("Read the beta notes")
        let linkRange = content.range(of: "beta")!
        content[linkRange].link = URL(string: "https://example.invalid/beta")
        content[linkRange].underlineStyle = .single
        let before = content[linkRange].link
        let highlighted = TranscriberSearchHighlightLogic.highlighted(content, terms: ["beta", "notes"])
        #expect(String(highlighted.characters) == "Read the beta notes")
        #expect(highlighted[linkRange].link == before)
        #expect(highlighted[linkRange].underlineStyle == .single)
        #expect(highlighted[linkRange].backgroundColor == TranscriberTheme.searchHighlight)
        #expect(highlighted[linkRange].foregroundColor == TranscriberTheme.textPrimary)
        #expect(highlighted[linkRange].transcriberSearchHighlightWeight == .medium)
        let notes = highlighted.runs.first { String(highlighted[$0.range].characters) == "notes" }
        #expect(notes?.backgroundColor == TranscriberTheme.searchHighlight)
    }

    @Test("Emoji and composed graphemes keep the indices aligned and the text intact")
    func graphemeBoundariesAndEmoji() {
        let text = "👩‍👩‍👧‍👦 team café"
        let ranges = TranscriberSearchHighlightLogic.ranges(in: text, terms: ["team", "cafe"])
        #expect(ranges.map { String(text[$0]) } == ["team", "café"])
        let attributed = TranscriberSearchHighlightLogic.attributed(text, terms: ["team", "cafe"])
        #expect(String(attributed.characters) == text)
        #expect(attributed.runs.filter { $0.backgroundColor != nil }.count == 2)
    }

    @Test("A match inside a truncated FTS snippet highlights inside the snippet markers")
    func truncatedFTSSnippet() {
        let snippet = "…the beta launch and the road…"
        let attributed = TranscriberSearchHighlightLogic.attributed(snippet, terms: TranscriberSearchHighlightLogic.terms(in: "road map beta"))
        #expect(String(attributed.characters) == snippet)
        let tinted = attributed.runs.filter { $0.backgroundColor != nil }.map { String(attributed[$0.range].characters) }
        #expect(tinted == ["beta", "road"])
    }

    @Test("No terms or no match leave the text untouched, and clearing keeps focus")
    func noMatchAndClearing() {
        let text = "Ship the Quillet beta"
        #expect(TranscriberSearchHighlightLogic.ranges(in: text, terms: []).isEmpty)
        #expect(TranscriberSearchHighlightLogic.ranges(in: text, terms: ["zebra"]).isEmpty)
        let untouched = TranscriberSearchHighlightLogic.attributed(text, terms: [])
        #expect(String(untouched.characters) == text)
        #expect(untouched.runs.allSatisfy { $0.backgroundColor == nil && $0.transcriberSearchHighlightWeight == nil })
        let cleared = TranscriberSearchFieldLogic.cleared()
        #expect(cleared.text.isEmpty)
        #expect(cleared.keepsFocus)
    }

    @Test("A search match never sets selection or link style that belongs to another state")
    func selectionAndCitationStylesAreExcluded() {
        let attributed = TranscriberSearchHighlightLogic.attributed("Ship the beta", terms: ["beta"])
        #expect(attributed.runs.allSatisfy { $0.link == nil })
        #expect(attributed.runs.filter { $0.backgroundColor != nil }.allSatisfy {
            $0.foregroundColor == TranscriberTheme.textPrimary && $0.transcriberSearchHighlightWeight == .medium
        })
    }

    // MARK: - Route parity

    @Test("Plain term input, explicit ranges and attributed content render the same runs")
    func routeParityAcrossInputs() {
        let text = "Ship the Quillet beta and the follow-up"
        let terms = TranscriberSearchHighlightLogic.terms(in: "quillet follow up beta")
        let fromTerms = TranscriberSearchHighlightLogic.attributed(text, terms: terms)
        let fromRanges = TranscriberSearchHighlightLogic.attributed(text, ranges: TranscriberSearchHighlightLogic.ranges(in: text, terms: terms))
        let fromAttributed = TranscriberSearchHighlightLogic.highlighted(AttributedString(text), terms: terms)
        func runs(_ attributed: AttributedString) -> [String] {
            attributed.runs.filter { $0.backgroundColor != nil }.map { String(attributed[$0.range].characters) }
        }
        #expect(runs(fromTerms) == runs(fromRanges))
        #expect(runs(fromTerms) == runs(fromAttributed))
        #expect(runs(fromTerms) == ["Quillet", "beta", "follow-up"])
    }

    // MARK: - Counts

    @Test("Counts read as 1 match and N matches and count occurrences, not records")
    func singularAndPluralCountWording() {
        #expect(TranscriberMatchCount.label(1) == "1 match")
        #expect(TranscriberMatchCount.label(2) == "2 matches")
        #expect(TranscriberMatchCount.accessory(1) == .column("1 match", .matchCount))
        #expect(TranscriberMatchCount.accessory(0) == nil)
        #expect(TranscriberMatchCount.total([1, 1, 1]) == "3 matches")
        #expect(TranscriberMatchCount.total([Int]()) == nil)
        let text = "beta beta beta"
        #expect(TranscriberSearchHighlightLogic.occurrenceCount(in: text, terms: ["beta"]) == 3)
        #expect(TranscriberSearchHighlightLogic.occurrenceCount(in: "beta", terms: ["beta"]) == 1)
    }

    @Test("The highlight view and the shared call sites use the one component")
    func componentIsShared() throws {
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let row = try String(contentsOf: repo.appendingPathComponent("native/sources/native-app/design-system/molecules/list-row.swift"), encoding: .utf8)
        #expect(row.contains("TranscriberSearchHighlightLogic.attributed"))
        #expect(!row.contains("SearchExcerptHighlight"))
        let fields = try String(contentsOf: repo.appendingPathComponent("native/sources/native-app/design-system/atoms/field-style.swift"), encoding: .utf8)
        #expect(fields.contains("restingText"))
        #expect(fields.contains("TranscriberSearchHighlight"))
        let table = try String(contentsOf: repo.appendingPathComponent("native/sources/native-app/design-system/organisms/editable-table.swift"), encoding: .utf8)
        #expect(table.contains("restingText"))
        #expect(table.contains("TranscriberSearchHighlight"))
        let sources = repo.appendingPathComponent("native/sources/native-app")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }.sorted()
        var sharedCallSites = 0
        for path in paths {
            let text = try String(contentsOf: sources.appendingPathComponent(path), encoding: .utf8)
            #expect(!text.contains("SearchExcerptHighlight"), "\(path) keeps a private excerpt highlight")
            if text.contains("TranscriberSearchHighlightLogic") { sharedCallSites += 1 }
        }
        #expect(sharedCallSites >= 4)
        let response = try String(contentsOf: repo.appendingPathComponent("native/sources/native-app/meeting-chat-response-view.swift"), encoding: .utf8)
        #expect(response.contains("TranscriberSearchHighlightLogic.highlighted"))
    }
}
