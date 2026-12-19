// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Search Highlight Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import MuesliNativeApp

/// The one shared search highlight: its term rules, matching, merged ranges, explicit range
/// and attributed content input, preserved links and styles, and the one match count wording.
@Suite("Muesli search highlight")
struct MuesliSearchHighlightTests {
    // MARK: - Terms and ranges

    @Test("Query terms keep two or more letters or digits, lowercase, deduplicate and lead with the longest")
    func queryTerms() {
        #expect(MuesliSearchHighlightLogic.terms(in: "Quillet  beta q") == ["quillet", "beta"])
        #expect(MuesliSearchHighlightLogic.terms(in: "   ") == [])
        #expect(MuesliSearchHighlightLogic.terms(in: "a 1 ab") == ["ab"])
        #expect(MuesliSearchHighlightLogic.terms(in: "Follow-up notes") == ["follow-up", "follow", "notes", "up"])
    }

    @Test("Every occurrence of every term becomes a range in text order")
    func matchRanges() {
        let text = "Ship the Quillet beta; quillet!"
        let ranges = MuesliSearchHighlightLogic.ranges(in: text, terms: ["quillet", "beta"])
        #expect(ranges.count == 3)
        #expect(ranges.map { String(text[$0]) } == ["Quillet", "beta", "quillet"])
        #expect(ranges.map { text.distance(from: text.startIndex, to: $0.lowerBound) } == [9, 17, 23])
    }

    @Test("Matching ignores case and diacritics")
    func diacriticAndCaseInsensitiveMatch() {
        let text = "Résumé RESUME résumé"
        let ranges = MuesliSearchHighlightLogic.ranges(in: text, terms: ["resume"])
        #expect(ranges.count == 3)
        #expect(ranges.map { String(text[$0]) } == ["Résumé", "RESUME", "résumé"])
    }

    @Test("Overlapping and touching terms become one merged range")
    func overlappingAndTouchingTermsMerge() {
        let text = "roadmap"
        #expect(MuesliSearchHighlightLogic.ranges(in: text, terms: ["road", "roadmap"]).count == 1)
        #expect(MuesliSearchHighlightLogic.ranges(in: text, terms: ["road", "roadmap"]).first == text.startIndex..<text.endIndex)
        let touching = MuesliSearchHighlightLogic.ranges(in: "ab", terms: ["a", "b"])
        #expect(touching.count == 1)
    }

    @Test("A hyphen or apostrophe joining two words tints as one run from a joined query or from its parts")
    func joinedWordHasNoGap() {
        let text = "Send the follow-up and the team\u{2019}s sign\u{2011}off"
        for query in ["follow-up", "follow up"] {
            let ranges = MuesliSearchHighlightLogic.ranges(in: text, terms: MuesliSearchHighlightLogic.terms(in: query))
            #expect(ranges.map { String(text[$0]) } == ["follow-up"], "query \(query)")
        }
        let team = MuesliSearchHighlightLogic.ranges(in: text, terms: MuesliSearchHighlightLogic.terms(in: "team's"))
        #expect(team.map { String(text[$0]) } == ["team\u{2019}s"])
        let signOff = MuesliSearchHighlightLogic.ranges(in: text, terms: MuesliSearchHighlightLogic.terms(in: "sign off"))
        #expect(signOff.map { String(text[$0]) } == ["sign\u{2011}off"])
        let apart = MuesliSearchHighlightLogic.ranges(in: "beta; quillet", terms: ["beta", "quillet"])
        #expect(apart.count == 2)
    }

    @Test("Explicit match ranges are accepted and merged like term matches")
    func explicitRanges() {
        let text = "Ship the Quillet beta"
        let lower = text.range(of: "Quillet")!
        let beta = text.range(of: "beta")!
        let attributed = MuesliSearchHighlightLogic.attributed(text, ranges: [lower, beta])
        #expect(String(attributed.characters) == text)
        let tinted = attributed.runs.filter { $0.backgroundColor != nil }.map { String(attributed[$0.range].characters) }
        #expect(tinted == ["Quillet", "beta"])
        let merged = MuesliSearchHighlightLogic.ranges(in: text, explicit: [lower, text.range(of: "Qui")!])
        #expect(merged.count == 1)
        #expect(merged.first.map { String(text[$0]) } == "Quillet")
    }

    // MARK: - Treatment

    @Test("A match draws textPrimary at medium weight on the searchHighlight background")
    func treatmentIsPinned() {
        #expect(MuesliSearchHighlightLogic.matchInk == MuesliTheme.textPrimary)
        #expect(MuesliSearchHighlightLogic.matchBackground == MuesliTheme.searchHighlight)
        #expect(MuesliSearchHighlightLogic.matchWeight == .medium)
        #expect(MuesliTheme.searchHighlightOpacity == MuesliTheme.accentTintHover)
        let attributed = MuesliSearchHighlightLogic.attributed("Ship the beta", terms: ["beta"])
        let runs = attributed.runs.filter { $0.backgroundColor != nil }
        #expect(runs.count == 1)
        let run = runs[0]
        #expect(run.backgroundColor == MuesliTheme.searchHighlight)
        #expect(run.foregroundColor == MuesliTheme.textPrimary)
        #expect(run.muesliSearchHighlightWeight == .medium)
        #expect(String(attributed[run.range].characters) == "beta")
    }

    @Test("The attributed builder sets a medium font when one is given")
    func fontWeightIsApplied() {
        let attributed = MuesliSearchHighlightLogic.attributed("Ship the beta", terms: ["beta"], font: MuesliTheme.callout())
        let run = attributed.runs.first { $0.backgroundColor != nil }
        #expect(run?.font != nil)
    }

    @Test("Existing attributed content keeps its links, inline styles and other attributes")
    func attributedContentPreservesLinksAndStyles() {
        var content = AttributedString("Read the beta notes")
        let linkRange = content.range(of: "beta")!
        content[linkRange].link = URL(string: "https://example.invalid/beta")
        content[linkRange].underlineStyle = .single
        let before = content[linkRange].link
        let highlighted = MuesliSearchHighlightLogic.highlighted(content, terms: ["beta", "notes"])
        #expect(String(highlighted.characters) == "Read the beta notes")
        #expect(highlighted[linkRange].link == before)
        #expect(highlighted[linkRange].underlineStyle == .single)
        #expect(highlighted[linkRange].backgroundColor == MuesliTheme.searchHighlight)
        #expect(highlighted[linkRange].foregroundColor == MuesliTheme.textPrimary)
        #expect(highlighted[linkRange].muesliSearchHighlightWeight == .medium)
        let notes = highlighted.runs.first { String(highlighted[$0.range].characters) == "notes" }
        #expect(notes?.backgroundColor == MuesliTheme.searchHighlight)
    }

    @Test("Emoji and composed graphemes keep the indices aligned and the text intact")
    func graphemeBoundariesAndEmoji() {
        let text = "👩‍👩‍👧‍👦 team café"
        let ranges = MuesliSearchHighlightLogic.ranges(in: text, terms: ["team", "cafe"])
        #expect(ranges.map { String(text[$0]) } == ["team", "café"])
        let attributed = MuesliSearchHighlightLogic.attributed(text, terms: ["team", "cafe"])
        #expect(String(attributed.characters) == text)
        #expect(attributed.runs.filter { $0.backgroundColor != nil }.count == 2)
    }

    @Test("A match inside a truncated FTS snippet highlights inside the snippet markers")
    func truncatedFTSSnippet() {
        let snippet = "…the beta launch and the road…"
        let attributed = MuesliSearchHighlightLogic.attributed(snippet, terms: MuesliSearchHighlightLogic.terms(in: "road map beta"))
        #expect(String(attributed.characters) == snippet)
        let tinted = attributed.runs.filter { $0.backgroundColor != nil }.map { String(attributed[$0.range].characters) }
        #expect(tinted == ["beta", "road"])
    }

    @Test("No terms or no match leave the text untouched, and clearing keeps focus")
    func noMatchAndClearing() {
        let text = "Ship the Quillet beta"
        #expect(MuesliSearchHighlightLogic.ranges(in: text, terms: []).isEmpty)
        #expect(MuesliSearchHighlightLogic.ranges(in: text, terms: ["zebra"]).isEmpty)
        let untouched = MuesliSearchHighlightLogic.attributed(text, terms: [])
        #expect(String(untouched.characters) == text)
        #expect(untouched.runs.allSatisfy { $0.backgroundColor == nil && $0.muesliSearchHighlightWeight == nil })
        let cleared = MuesliSearchFieldLogic.cleared()
        #expect(cleared.text.isEmpty)
        #expect(cleared.keepsFocus)
    }

    @Test("A search match never sets selection or link style that belongs to another state")
    func selectionAndCitationStylesAreExcluded() {
        let attributed = MuesliSearchHighlightLogic.attributed("Ship the beta", terms: ["beta"])
        #expect(attributed.runs.allSatisfy { $0.link == nil })
        #expect(attributed.runs.filter { $0.backgroundColor != nil }.allSatisfy {
            $0.foregroundColor == MuesliTheme.textPrimary && $0.muesliSearchHighlightWeight == .medium
        })
    }

    // MARK: - Route parity

    @Test("Plain term input, explicit ranges and attributed content render the same runs")
    func routeParityAcrossInputs() {
        let text = "Ship the Quillet beta and the follow-up"
        let terms = MuesliSearchHighlightLogic.terms(in: "quillet follow up beta")
        let fromTerms = MuesliSearchHighlightLogic.attributed(text, terms: terms)
        let fromRanges = MuesliSearchHighlightLogic.attributed(text, ranges: MuesliSearchHighlightLogic.ranges(in: text, terms: terms))
        let fromAttributed = MuesliSearchHighlightLogic.highlighted(AttributedString(text), terms: terms)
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
        #expect(MuesliMatchCount.label(1) == "1 match")
        #expect(MuesliMatchCount.label(2) == "2 matches")
        #expect(MuesliMatchCount.accessory(1) == .text("1 match"))
        #expect(MuesliMatchCount.accessory(0) == nil)
        #expect(MuesliMatchCount.total([1, 1, 1]) == "3 matches")
        #expect(MuesliMatchCount.total([Int]()) == nil)
        let text = "beta beta beta"
        #expect(MuesliSearchHighlightLogic.occurrenceCount(in: text, terms: ["beta"]) == 3)
        #expect(MuesliSearchHighlightLogic.occurrenceCount(in: "beta", terms: ["beta"]) == 1)
    }

    @Test("The highlight view and the shared call sites use the one component")
    func componentIsShared() throws {
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let row = try String(contentsOf: repo.appendingPathComponent("muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift"), encoding: .utf8)
        #expect(row.contains("MuesliSearchHighlightLogic.attributed"))
        #expect(!row.contains("SearchExcerptHighlight"))
        let fields = try String(contentsOf: repo.appendingPathComponent("muesli-native/sources/muesli-native-app/design-system/atoms/muesli-field-style.swift"), encoding: .utf8)
        #expect(fields.contains("restingText"))
        #expect(fields.contains("MuesliSearchHighlight"))
        let table = try String(contentsOf: repo.appendingPathComponent("muesli-native/sources/muesli-native-app/design-system/organisms/muesli-editable-table.swift"), encoding: .utf8)
        #expect(table.contains("restingText"))
        #expect(table.contains("MuesliSearchHighlight"))
        let sources = repo.appendingPathComponent("muesli-native/sources/muesli-native-app")
        let enumerator = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)
        var sharedCallSites = 0
        while let file = enumerator?.nextObject() as? URL where file.pathExtension == "swift" {
            let text = try String(contentsOf: file, encoding: .utf8)
            #expect(!text.contains("SearchExcerptHighlight"), "\(file.lastPathComponent) keeps a private excerpt highlight")
            if text.contains("MuesliSearchHighlightLogic") { sharedCallSites += 1 }
        }
        #expect(sharedCallSites >= 4)
        let response = try String(contentsOf: repo.appendingPathComponent("muesli-native/sources/muesli-native-app/meeting-chat-response-view.swift"), encoding: .utf8)
        #expect(response.contains("MuesliSearchHighlightLogic.highlighted"))
    }
}
