// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notes Checkbox Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

@Suite("Notes checkbox toggle")
struct MeetingNotesCheckboxTests {

    private let actionItems = "## Action items\n- [ ] Send the deck\n- [x] Book the room"

    @Test("An open checkbox on a line is checked")
    func openCheckboxBecomesChecked() {
        let updated = MeetingNotesCheckbox.toggled(actionItems, line: 1)
        #expect(updated == "## Action items\n- [x] Send the deck\n- [x] Book the room")
    }

    @Test("A checked checkbox on a line is unchecked")
    func checkedCheckboxBecomesOpen() {
        let updated = MeetingNotesCheckbox.toggled(actionItems, line: 2)
        #expect(updated == "## Action items\n- [ ] Send the deck\n- [ ] Book the room")
    }

    @Test("Leading spaces and tabs stay exactly where they were")
    func indentationIsKept() {
        #expect(MeetingNotesCheckbox.toggled("  - [ ] nested", line: 0) == "  - [x] nested")
        #expect(MeetingNotesCheckbox.toggled("\t- [ ] nested", line: 0) == "\t- [x] nested")
    }

    @Test("A checkbox marked with an upper case X is unchecked")
    func upperCaseCheckboxBecomesOpen() {
        #expect(MeetingNotesCheckbox.toggled("- [X] Upper", line: 0) == "- [ ] Upper")
    }

    @Test("A line that is not a checkbox gives no replacement")
    func plainLinesHaveNoReplacement() {
        #expect(MeetingNotesCheckbox.toggled(actionItems, line: 0) == nil)
        #expect(MeetingNotesCheckbox.toggled("- a plain bullet", line: 0) == nil)
        #expect(MeetingNotesCheckbox.toggled("", line: 0) == nil)
    }

    @Test("An index past the last line gives no replacement")
    func indexOutOfRangeHasNoReplacement() {
        #expect(MeetingNotesCheckbox.toggled(actionItems, line: 9) == nil)
        #expect(MeetingNotesCheckbox.toggled(actionItems, line: -1) == nil)
    }

    @Test("Every line other than the toggled one is unchanged")
    func otherLinesAreUnchanged() {
        let source = "## Action items\n- [ ] Send the deck\n- [x] Book the room\n- [ ] Draft the agenda"
        guard let updated = MeetingNotesCheckbox.toggled(source, line: 1) else {
            Issue.record("Expected the checkbox on line 1 to toggle")
            return
        }
        let before = source.components(separatedBy: "\n")
        let after = updated.components(separatedBy: "\n")
        #expect(before.count == after.count)
        for index in before.indices where index != 1 {
            #expect(after[index] == before[index])
        }
    }

    @Test("A line ending keeps its carriage return")
    func carriageReturnIsKept() {
        let source = "- [ ] Send the deck\r\n- [ ] Book the room"
        let updated = MeetingNotesCheckbox.toggled(source, line: 0)
        #expect(updated == "- [x] Send the deck\r\n- [ ] Book the room")
    }

    @Test("A checkbox under a star or a plus bullet toggles and keeps its marker")
    func starAndPlusCheckboxes() {
        #expect(MeetingNotesCheckbox.toggled("* [ ] Send the deck", line: 0) == "* [x] Send the deck")
        #expect(MeetingNotesCheckbox.toggled("    + [x] Book the room", line: 0) == "    + [ ] Book the room")
        #expect(MeetingNotesCheckbox.toggled("- [ ]", line: 0) == "- [x]")
        // A box the renderer does not draw as a checkbox is left alone.
        #expect(MeetingNotesCheckbox.toggled("-[ ] no space", line: 0) == nil)
        #expect(MeetingNotesCheckbox.toggled("- [ ]tight", line: 0) == nil)
        #expect(MeetingNotesCheckbox.toggled("1. [ ] ordered", line: 0) == nil)
    }

    @Test("The line a checkbox row reports is the stored line the toggle flips")
    func renderedLineMatchesStoredLine() {
        let notes = "## Actions\r\n```\r\n- [ ] in code\r\n```\r\n* [ ] Send the deck\r\n  + [x] Book the room"
        let tasks = TranscriberMarkdownBlock.parseLocated(notes).filter {
            if case .listItem(let item) = $0.block, case .task = item.marker { return true }
            return false
        }
        #expect(tasks.map(\.lines.lowerBound) == [4, 5])
        #expect(MeetingNotesCheckbox.toggled(notes, line: 4)?.contains("* [x] Send the deck\r\n") == true)
        #expect(MeetingNotesCheckbox.toggled(notes, line: 5)?.hasSuffix("  + [ ] Book the room") == true)
    }

    @Test("On a meeting page a heading hugs what follows, sections stand apart and a list block has margins")
    func pageRhythm() {
        let kinds = TranscriberMarkdownBlock.parse("## Decisions\nShip on Friday.\n\n## Actions\n- Draft the note\n- Book the room\nThanks all.")
            .map(MeetingNotesRhythm.kind)
        #expect(kinds == [.heading, .body, .blank, .heading, .list, .list, .body])
        let rhythm = MeetingNotesRhythm.self
        #expect(rhythm.spacing(at: 0, kinds: kinds) == (rhythm.headingTop, rhythm.headingBottom))
        #expect(rhythm.spacing(at: 2, kinds: kinds) == (0, 0))
        #expect(rhythm.spacing(at: 3, kinds: kinds).top == rhythm.headingTop)
        #expect(rhythm.spacing(at: 4, kinds: kinds) == (rhythm.listBlockTop + rhythm.lineBoxPadding, rhythm.lineBoxPadding))
        #expect(rhythm.spacing(at: 5, kinds: kinds) == (rhythm.lineBoxPadding, rhythm.listBlockBottom + rhythm.lineBoxPadding))
        // A heading after a list takes only its own gap; the list adds none before it.
        let headingAfterList = TranscriberMarkdownBlock.parse("- one\n\n## Next").map(MeetingNotesRhythm.kind)
        #expect(rhythm.spacing(at: 0, kinds: headingAfterList).bottom == rhythm.lineBoxPadding)
        #expect(MeetingNotesRhythm.kind(.listItem(TranscriberMarkdownListItem(depth: 0, marker: .ordered("12."), text: "Numbered"))) == .list)
        #expect(MeetingNotesRhythm.kind(.paragraph("2025 was busy")) == .body)
        // List text starts 40 points in, after the 14 point marker column, for a bullet and a number.
        #expect(rhythm.listLeadingInset + rhythm.markerColumnWidth + rhythm.listMarkerSpacing == 40)
        #expect(rhythm.numberedLeadingInset + rhythm.numberColumnWidth + 8 == 40)
        // In a narrow pane a number's text starts where a bullet's does too.
        #expect(rhythm.compactNumberColumnWidth == rhythm.compactListLeadingInset + rhythm.markerColumnWidth)
    }

    @Test("A list of another kind after a blank line stands apart from the list before it")
    func separateLists() {
        let rhythm = MeetingNotesRhythm.self
        let blocks = TranscriberMarkdownBlock.parse("- [ ] a\n  - nested\n\n1. b\n2. c\n\n- d\n- e\n1. f")
        #expect(rhythm.startsSeparateList(at: 3, blocks: blocks))
        // The next item of the same list, a list of the same kind and a list with no blank line before it stay together.
        #expect(!rhythm.startsSeparateList(at: 4, blocks: blocks))
        #expect(rhythm.startsSeparateList(at: 6, blocks: blocks))
        #expect(!rhythm.startsSeparateList(at: 7, blocks: blocks))
        #expect(!rhythm.startsSeparateList(at: 8, blocks: blocks))
        #expect(!rhythm.startsSeparateList(at: 2, blocks: TranscriberMarkdownBlock.parse("- a\n\n- b")))
        let document = MeetingNotesDocument(markdown: "- [ ] a\n\n1. b")
        #expect(document.spacings[2].top == rhythm.listBlockTop + rhythm.lineBoxPadding)
    }

    @Test("A link in the notes is underlined and the text around it is not")
    func linksAreUnderlined() {
        let attributed = MeetingNotesView.inline("See [the doc](https://example.com) now")
        let underlined = attributed.runs.filter { $0[AttributeScopes.SwiftUIAttributes.UnderlineStyleAttribute.self] != nil }
        #expect(underlined.count == 1)
        #expect(underlined.first?.link == URL(string: "https://example.com"))
    }

    @Test("Headings of every level, rules, code and tables take their place in the page rhythm")
    func boxesAndMinorHeadings() {
        let kinds = TranscriberMarkdownBlock.parse("#### Four\n###### Six\nText\n***\n```\nx\n```\n- item\n| A |\n| - |\n| b |\n## Next")
            .map(MeetingNotesRhythm.kind)
        #expect(kinds == [.minorHeading, .minorHeading, .body, .box, .box, .list, .box, .heading])
        let rhythm = MeetingNotesRhythm.self
        // A box stands off the text around it, and leaves the gap before a heading to the heading.
        #expect(rhythm.spacing(at: 3, kinds: kinds) == (rhythm.boxMargin, 0))
        #expect(rhythm.spacing(at: 4, kinds: kinds) == (rhythm.boxMargin, rhythm.boxMargin))
        #expect(rhythm.spacing(at: 6, kinds: kinds) == (rhythm.boxMargin, 0))
        #expect(rhythm.spacing(at: 5, kinds: kinds) == (rhythm.listBlockTop + rhythm.lineBoxPadding, rhythm.lineBoxPadding))
    }

    @Test("A quote line reads as a quote and keeps body rhythm; a greater-than sign inside text does not")
    func quotes() {
        #expect(TranscriberMarkdownBlock.parse("> Ship it on **Friday**") == [.quote("Ship it on **Friday**")])
        #expect(TranscriberMarkdownBlock.parse(">") == [.quote("")])
        #expect(TranscriberMarkdownBlock.parse("3 > 2 holds") == [.paragraph("3 > 2 holds")])
        #expect(MeetingNotesRhythm.kind(.quote("A quote")) == .body)
        // Consecutive quote lines bridge their bar; the last line of a quote does not.
        let document = MeetingNotesDocument(markdown: "> one\n> two\nafter")
        #expect(document.continuesQuote(after: 0))
        #expect(!document.continuesQuote(after: 1))
        #expect(!document.continuesQuote(after: 2))
        // A narrow pane keeps the marker column but drops the document margin.
        #expect(MeetingNotesRhythm.compactListLeadingInset < MeetingNotesRhythm.listLeadingInset)
    }
}
