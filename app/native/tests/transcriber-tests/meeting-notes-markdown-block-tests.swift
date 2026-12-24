// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notes Markdown Block Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// The shared block parser the meeting notes, the Meetings list pane and Chat answers all draw
/// from: every block a model summary emits, and the lines each block came from.
@Suite("Notes markdown blocks")
struct MeetingNotesMarkdownBlockTests {
    private func parse(_ markdown: String) -> [TranscriberMarkdownBlock] {
        TranscriberMarkdownBlock.parse(markdown)
    }

    private func bullet(_ text: String, depth: Int = 0) -> TranscriberMarkdownBlock {
        .listItem(TranscriberMarkdownListItem(depth: depth, marker: .bullet, text: text))
    }

    private func ordered(_ marker: String, _ text: String, depth: Int = 0) -> TranscriberMarkdownBlock {
        .listItem(TranscriberMarkdownListItem(depth: depth, marker: .ordered(marker), text: text))
    }

    private func task(_ text: String, checked: Bool, depth: Int = 0) -> TranscriberMarkdownBlock {
        .listItem(TranscriberMarkdownListItem(depth: depth, marker: .task(checked: checked), text: text))
    }

    @Test("Headings run from level one to six, and seven hashes or no space stay text")
    func headings() {
        #expect(parse("# One\n## Two\n### Three\n#### Four\n##### Five\n###### Six") == [
            .heading(level: 1, text: "One"), .heading(level: 2, text: "Two"), .heading(level: 3, text: "Three"),
            .heading(level: 4, text: "Four"), .heading(level: 5, text: "Five"), .heading(level: 6, text: "Six"),
        ])
        #expect(parse("####### Seven\n#hashtag") == [.paragraph("####### Seven"), .paragraph("#hashtag")])
        // A closing run of hashes is dropped. A hash that ends a word is kept.
        #expect(parse("## Title ##\n# C#") == [.heading(level: 2, text: "Title"), .heading(level: 1, text: "C#")])
    }

    @Test("A line underlined by === or --- is a heading, and a --- on its own is a rule")
    func setextAgainstRule() {
        #expect(parse("Launch plan\n===\nRollout\n---") == [
            .heading(level: 1, text: "Launch plan"), .heading(level: 2, text: "Rollout"),
        ])
        #expect(parse("Text\n\n---") == [.paragraph("Text"), .blank, .rule])
        // After a list item the line is a rule, since only a paragraph takes an underline.
        #expect(parse("- item\n---") == [bullet("item"), .rule])
    }

    @Test("Three or more -, * or _ alone on a line are a rule, spaced or not, never a list")
    func thematicBreaks() {
        #expect(parse("---\n***\n___\n- - -\n* * *") == [.rule, .rule, .rule, .rule, .rule])
        #expect(parse("**bold** start\n--") == [.paragraph("**bold** start"), .paragraph("--")])
    }

    @Test("Bullets take -, * and +, and each takes a checkbox")
    func bulletsAndCheckboxes() {
        #expect(parse("- dash\n* star\n+ plus") == [bullet("dash"), bullet("star"), bullet("plus")])
        #expect(parse("- [ ] open\n* [x] done\n+ [X] upper") == [
            task("open", checked: false), task("done", checked: true), task("upper", checked: true),
        ])
        // A marker with no space after it, or nothing after it outside a list, is text.
        #expect(parse("+1 vote\n-\n*emphasis*") == [.paragraph("+1 vote"), .paragraph("-"), .paragraph("*emphasis*")])
    }

    @Test("Indentation of two or four spaces nests, and ordered and unordered lists mix")
    func nestedLists() {
        #expect(parse("- one\n  - two\n    1. three\n    1. four\n  - five\n- six") == [
            bullet("one"), bullet("two", depth: 1), ordered("1.", "three", depth: 2), ordered("2.", "four", depth: 2),
            bullet("five", depth: 1), bullet("six"),
        ])
        #expect(parse("1. one\n    - [ ] nested task\n2. two") == [
            ordered("1.", "one"), task("nested task", checked: false, depth: 1), ordered("2.", "two"),
        ])
    }

    @Test("An ordered list counts on from its first number, and a new delimiter starts a new list")
    func orderedNumbering() {
        #expect(parse("1. a\n1. b\n1. c") == [ordered("1.", "a"), ordered("2.", "b"), ordered("3.", "c")])
        #expect(parse("3) a\n4) b\n1. c") == [ordered("3)", "a"), ordered("4)", "b"), ordered("1.", "c")])
        #expect(parse("2025 was busy\n1.") == [.paragraph("2025 was busy"), .paragraph("1.")])
    }

    @Test("A table reads its header, the alignment of each column and its rows")
    func tables() {
        let parsed = parse("| Area | Owner | Rate |\n| :--- | :---: | ---: |\n| Export | Avery | 0.4% |")
        #expect(parsed == [.table(TranscriberMarkdownTable(
            header: ["Area", "Owner", "Rate"], alignments: [.leading, .center, .trailing],
            rows: [["Export", "Avery", "0.4%"]]
        ))])
    }

    @Test("Escaped pipes and pipes in code spans stay inside their cell, and inline markdown is kept")
    func tableCellContent() {
        let parsed = parse("A | B\n--- | ---\nSync \\| Backup | `a|b` and **bold**")
        #expect(parsed == [.table(TranscriberMarkdownTable(
            header: ["A", "B"], alignments: [.leading, .leading], rows: [["Sync | Backup", "`a|b` and **bold**"]]
        ))])
        // A backtick that never closes is plain text, so its row still splits.
        let apostrophe = parse("A | B\n--- | ---\nit`s | fine")
        #expect(apostrophe == [.table(TranscriberMarkdownTable(header: ["A", "B"], alignments: [.leading, .leading], rows: [["it`s", "fine"]]))])
    }

    @Test("Rows are padded or cut to the header, and a long cell is kept whole")
    func tableRowShape() {
        let long = String(repeating: "word ", count: 120).trimmingCharacters(in: .whitespaces)
        let parsed = parse("| A | B |\n| --- | --- |\n| one |\n| x | y | z |\n| \(long) | b |")
        #expect(parsed == [.table(TranscriberMarkdownTable(
            header: ["A", "B"], alignments: [.leading, .leading], rows: [["one", ""], ["x", "y"], [long, "b"]]
        ))])
    }

    @Test("A table without a delimiter row, or with a delimiter row of another width, stays text")
    func tablesNeedADelimiterRow() {
        #expect(parse("A | B\nnot a divider") == [.paragraph("A | B"), .paragraph("not a divider")])
        #expect(parse("A | B | C\n--- | ---\n") == [.paragraph("A | B | C"), .paragraph("--- | ---"), .blank])
    }

    @Test("A fence keeps its lines verbatim with its language, and backticks and tildes do not close each other")
    func fencedCode() {
        #expect(parse("```swift\n# not a heading\n- not a list\n| a | b |\n```") == [
            .code(language: "swift", text: "# not a heading\n- not a list\n| a | b |"),
        ])
        #expect(parse("~~~\n```\n~~~\nafter") == [.code(language: nil, text: "```"), .paragraph("after")])
        // A one-line code span is no fence.
        #expect(parse("```inline``` text") == [.paragraph("```inline``` text")])
    }

    @Test("An unclosed fence runs to the end of the notes")
    func unclosedFence() {
        #expect(parse("Before\n```\nopen\n## still code") == [.paragraph("Before"), .code(language: nil, text: "open\n## still code")])
    }

    @Test("A trailing backslash or two spaces break the line without showing")
    func hardBreaks() {
        #expect(parse("first\\\nsecond  \nthird") == [.paragraph("first"), .paragraph("second"), .paragraph("third")])
        // A backslash that ends the notes, or an escaped one, is text.
        #expect(parse("C:\\\\\nend\\") == [.paragraph("C:\\\\"), .paragraph("end\\")])
        // A backslash that ends a list item is text too.
        #expect(parse("- C:\\") == [bullet("C:\\")])
        #expect(parse("- C:\\\nnext") == [bullet("C:\\"), .paragraph("next")])
    }

    @Test("A <br> in a paragraph breaks its line, except inside code, and a line of pipes is no heading")
    func paragraphLineBreaksAndPipeLines() {
        #expect(parse("one<br>two `a<br>b`") == [.paragraph("one\ntwo `a<br>b`")])
        #expect(parse("open ` one<BR/>two") == [.paragraph("open ` one\ntwo")])
        #expect(parse("|\n---") == [.paragraph("|"), .rule])
    }

    @Test("A block indented under a list item after a blank line belongs to the item")
    func looseListItems() {
        let located = TranscriberMarkdownBlock.parseLocated("1. **Decision**: x\n\n   Details here.\n2. next")
        #expect(located.map(\.block) == [ordered("1.", "**Decision**: x"), .blank, .paragraph("Details here."), ordered("2.", "next")])
        #expect(located.map(\.listDepth) == [nil, nil, 0, nil])
        // Code, a quote and a heading under a nested item carry that item's depth, and a deeper
        // list ends where a block steps back out to its parent's text.
        let nested = TranscriberMarkdownBlock.parseLocated("- a\n  - b\n\n    ```\n    let x = 1\n    ```\n\n    > said\n  back at a\n  1. new\nout")
        #expect(nested.map(\.block) == [
            bullet("a"), bullet("b", depth: 1), .blank, .code(language: nil, text: "let x = 1"), .blank,
            .quote("said"), .paragraph("back at a"), ordered("1.", "new", depth: 1), .paragraph("out"),
        ])
        #expect(nested.map(\.listDepth) == [nil, nil, nil, 1, nil, 1, 0, nil, nil])
        #expect(nested[5].quoteDepth == 1)
        // A loose list keeps one list block: the held paragraph reads as part of the list and the
        // next item takes no new list margin.
        let rhythm = MeetingNotesRhythm.self
        let kinds = located.map(rhythm.kind)
        #expect(kinds == [.list, .blank, .list, .list])
        #expect(rhythm.spacing(at: 0, kinds: kinds).bottom == rhythm.lineBoxPadding)
        #expect(rhythm.spacing(at: 3, kinds: kinds).top == rhythm.lineBoxPadding)
        // Code an item holds keeps a box's margins, and the item after it no list margin.
        let boxed = MeetingNotesDocument(markdown: "- a\n  ```\n  x\n  ```\n- b")
        #expect(boxed.blocks.map(rhythm.kind) == [.list, .listBox, .list])
        #expect(boxed.spacings[1] == (rhythm.boxMargin, rhythm.boxMargin))
        #expect(boxed.spacings[2].top == rhythm.lineBoxPadding)
        // A list of another kind after a held paragraph still stands apart.
        let mixed = TranscriberMarkdownBlock.parseLocated("- a\n\n  more\n\n1. b")
        #expect(rhythm.startsSeparateList(at: 4, blocks: mixed.map(\.block), held: mixed.map { $0.listDepth != nil }))
    }

    @Test("Off the page edge a blank before a block an item holds takes no room, and the loose item keeps a blank line below")
    func looseItemBlanksOffPageEdge() {
        let document = MeetingNotesDocument(markdown: "1. Freeze.\n\n   Hold merges.\n2. Send.\n\n3. Collect.")
        // Blocks: item, blank, held paragraph, item, blank, item.
        #expect(document.lists.itemBlanks == [1])
        #expect(document.lists.drawnIndices(count: document.blocks.count) == [0, 2, 3, 4, 5])
        // The held paragraph takes the blank line's room below it instead, and a blank line
        // between two items keeps its own room.
        #expect(document.lists.heldEnds == [2])
        // A page draws every block, since its rhythm gives blank lines no room.
        #expect(document.allIndices == Array(0..<6))
        // A blank between two plain paragraphs keeps its room.
        #expect(MeetingNotesDocument(markdown: "a\n\nb").lists.itemBlanks.isEmpty)
    }

    @Test("Every number of a list takes the column of its widest number, and so does a block the item holds")
    func numberColumns() {
        let items = (1...10).map { "\($0). step" }.joined(separator: "\n")
        let document = MeetingNotesDocument(markdown: items + "\n\n    more\n- bullet\n\n  under the bullet\n\n1. new list")
        // Blocks: ten items, blank, held paragraph, bullet, blank, held paragraph, blank, item.
        #expect((0..<10).allSatisfy { document.lists.numberColumns[$0] == "10." })
        #expect(document.lists.numberColumns[11] == "10.")
        // A bullet, the block it holds and a new numbered list after it keep their own columns.
        #expect(document.lists.numberColumns[12] == nil)
        #expect(document.lists.numberColumns[14] == nil)
        #expect(document.lists.numberColumns[16] == "1.")
    }

    @Test("A marker alone inside a list is an empty item that keeps the list going")
    func emptyListItems() {
        #expect(parse("- a\n- \n- b") == [bullet("a"), bullet(""), bullet("b")])
        #expect(parse("1. a\n2.\n3. c") == [ordered("1.", "a"), ordered("2.", ""), ordered("3.", "c")])
        // A dash run still reads as a rule, and a dash glued to text is still text.
        #expect(parse("---\n-a") == [.rule, .paragraph("-a")])
    }

    @Test("A body line with no pipe stays a row of the table, as GFM has it, until a blank line")
    func pipelessTableRow() {
        #expect(parse("Header | Two\n--- | ---\nrow without pipes\n\nafter") == [
            .table(TranscriberMarkdownTable(header: ["Header", "Two"], alignments: [.leading, .leading], rows: [["row without pipes", ""]])),
            .blank, .paragraph("after"),
        ])
    }

    @Test("An indented line straight after a list item continues it")
    func listContinuation() {
        #expect(parse("- item\n  continued\\\n  more\n- next") == [bullet("item\ncontinued\nmore"), bullet("next")])
    }

    @Test("Quotes read nested markers as one quote, and a > inside text is no quote")
    func quotes() {
        #expect(parse("> one\n> > two\n>\n3 > 2 holds") == [.quote("one"), .quote("two"), .quote(""), .paragraph("3 > 2 holds")])
    }

    @Test("A quote holds lists, checkboxes, headings and code, each block named by its own source line")
    func quotesHoldBlocks() {
        let located = TranscriberMarkdownBlock.parseLocated("> - [ ] a\n> ## h\n> 1. one\n> ```\n> # code\n> ```\n>\n> > deeper\nafter")
        #expect(located.map(\.block) == [
            task("a", checked: false), .heading(level: 2, text: "h"), ordered("1.", "one"),
            .code(language: nil, text: "# code"), .quote(""), .quote("deeper"), .paragraph("after"),
        ])
        #expect(located.map(\.lines) == [0..<1, 1..<2, 2..<3, 3..<6, 6..<7, 7..<8, 8..<9])
        #expect(located.map(\.quoteDepth) == [1, 1, 1, 1, 1, 2, 0])
        // The notes bridge a bar to the next block only while it is quoted.
        let document = MeetingNotesDocument(markdown: "> a\n> > b\nc")
        #expect(document.quoteDepth(after: 0) == 2)
        #expect(document.quoteDepth(after: 1) == 0)
        // A quoted checkbox is drawn, not ticked: its stored line is no checkbox line.
        #expect(MeetingNotesCheckbox.toggled("> - [ ] a", line: 0) == nil)
    }

    @Test("A table indented under a list item is a table of its own, and the list goes on after it")
    func tableUnderListItem() {
        let table = TranscriberMarkdownBlock.table(TranscriberMarkdownTable(header: ["Item", "Cost"], alignments: [.leading, .trailing], rows: [["A", "1"]]))
        #expect(parse("- Budget:\n  | Item | Cost |\n  | --- | ---: |\n  | A | 1 |\n- Next") == [bullet("Budget:"), table, bullet("Next")])
        #expect(parse("1. Budget\n   | Item | Cost |\n   | --- | ---: |\n   | A | 1 |\n2. Next") == [ordered("1.", "Budget"), table, ordered("2.", "Next")])
        // A pipe in an item's text with no delimiter row under it still continues the item.
        #expect(parse("- a\n  b | c") == [bullet("a\nb | c")])
    }

    @Test("A <br> in a table cell breaks the line inside the cell, except inside code")
    func tableCellLineBreaks() {
        #expect(parse("| A | B |\n| - | - |\n| one<br>two | x<BR />y `a<br>b` |") == [.table(TranscriberMarkdownTable(
            header: ["A", "B"], alignments: [.leading, .leading], rows: [["one\ntwo", "x\ny `a<br>b`"]]
        ))])
        #expect(parse("| A |\n| - |\n| a <b>bold</b> |") == [.table(TranscriberMarkdownTable(
            header: ["A"], alignments: [.leading], rows: [["a <b>bold</b>"]]
        ))])
    }

    @Test("A Chat answer reaches the parser as written, and the link and tag policy spares code")
    func chatAnswerPolicySparesCode() {
        // The parser reads the raw answer, so a <br> breaks a cell and the inline policy drops the rest.
        let table = parse("| A |\n| - |\n| one<br/>two <b>bold</b> |").first
        #expect(table == .table(TranscriberMarkdownTable(header: ["A"], alignments: [.leading], rows: [["one\ntwo <b>bold</b>"]])))
        #expect(String(MeetingChatView.attributedAnswer("one\ntwo <b>bold</b>", citations: []).characters) == "one\ntwo bold")
        // Fenced code keeps its angle brackets, comparisons and link-like text.
        let fenced = "```swift\nlet a: Array<Int> = []\nif a < b && c > d {}\n[x](y)\n```"
        #expect(MeetingChatClient.displayText(fenced) == fenced)
        #expect(parse(fenced) == [.code(language: "swift", text: "let a: Array<Int> = []\nif a < b && c > d {}\n[x](y)")])
        #expect(MeetingChatClient.displayText("> ```\n> Array<Int>\n> ```") == "> ```\n> Array<Int>\n> ```")
        // An inline code span stays whole, and the text around it still loses links and tags.
        #expect(MeetingChatClient.displayText("Use `Result<T, E>` and `[x](y)` <b>now</b>, see [doc](file:///x)")
                == "Use `Result<T, E>` and `[x](y)` now, see doc")
        #expect(String(MeetingChatView.attributedAnswer("Use `Result<T, E>`", citations: []).characters) == "Use Result<T, E>")
        // A link whose text is code still goes, and an unclosed backtick is plain text.
        #expect(MeetingChatClient.displayText("[`a`](file:///x) and `open <i>tag</i>") == "`a` and `open tag")
        // Text after a fence is prose again.
        #expect(MeetingChatClient.displayText("```\n<T>\n```\nText<br>more") == "```\n<T>\n```\nTextmore")
    }

    @Test("Table columns keep their widths when they fit, share the room when they do not, and stop at a floor")
    func tableColumnWidths() {
        let natural: [CGFloat] = [90, 70, 200, 85]
        func widths(_ offered: CGFloat?, words: [CGFloat] = [0, 0, 0, 0]) -> [CGFloat] {
            TranscriberMarkdownTableLayout.columnWidths(natural: natural, longestWords: words, minColumnWidth: 72, offered: offered)
        }
        #expect(widths(600) == natural)
        // A 294 point pane: more than one column has to narrow, so the column already at its
        // floor keeps its width and the other three share the room past their floors in
        // proportion to what each asks for, so the column of long text keeps the most.
        let shared = widths(294)
        #expect(shared[1] == 70)
        #expect(abs(shared.reduce(0, +) - 294) < 0.001)
        #expect(abs((shared[2] - 72) / (shared[0] - 72) - (200 - 72) / (90 - 72)) < 0.001)
        #expect(shared[2] > shared[0] && shared[0] > shared[3])
        // When the long column alone can give up the room, the short columns keep their width.
        let alone = widths(400)
        #expect(alone[0] == 90 && alone[1] == 70 && alone[3] == 85)
        #expect(abs(alone[2] - 155) < 0.001)
        // With no width offered, as a scroll view asks, the table is every column at its floor,
        // and below the floors it overflows by as little as it can.
        #expect(widths(nil) == [72, 70, 72, 72])
        #expect(widths(200) == [72, 70, 72, 72])
        // A column never narrows past its widest word, so a table whose words do not fit scrolls.
        #expect(widths(nil, words: [86, 50, 60, 40]) == [86, 70, 72, 72])
        let wordBound = widths(320, words: [86, 50, 60, 40])
        #expect(wordBound[0] >= 86 && wordBound[1] == 70)
        #expect(abs(wordBound.reduce(0, +) - 320) < 0.001)
        #expect(TranscriberMarkdownTable(header: ["Area", "Note"], alignments: [.leading, .leading],
                                rows: [["Onboarding", "**On** track", "Onboarding"]]).probeWords
                == ["Area\nOnboarding", "Note\nOn\ntrack"])
    }

    @Test("Each block names the source lines it came from, with Windows line endings counted alike")
    func sourceLines() {
        let located = TranscriberMarkdownBlock.parseLocated("Title\n===\r\n- [ ] a\r\n```\r\ncode\r\n```\r\n| A |\n| - |\n| b |")
        #expect(located.map(\.lines) == [0..<2, 2..<3, 3..<6, 6..<9])
        #expect(located[1].block == task("a", checked: false))
        #expect(located[2].block == .code(language: nil, text: "code"))
    }

    @Test("The notes document finds the block that holds a line and bridges quote bars")
    func notesDocument() {
        let document = MeetingNotesDocument(markdown: "## Head\n> one\n> two\n```\nx\n```\nend")
        #expect(document.blockIndex(containing: 0) == 0)
        #expect(document.blockIndex(containing: 4) == 3)
        #expect(document.blockIndex(containing: 6) == 4)
        #expect(document.blockIndex(containing: 9) == nil)
        #expect(document.continuesQuote(after: 1))
        #expect(!document.continuesQuote(after: 2))
    }

    @Test("A long summary parses into one block per line in a single pass")
    func longDocument() {
        let section = "## Section\n- [ ] task\n  - nested\n1. one\n| A | B |\n| --- | ---: |\n| x | y |\n```\ncode\n```\n> quote\n---\nText with **bold**\n"
        let markdown = String(repeating: section, count: 154)
        let lines = TranscriberMarkdownBlock.lines(of: markdown).count
        let blocks = TranscriberMarkdownBlock.parseLocated(markdown)
        #expect(lines == 2_003)
        // Per section: heading, task, nested bullet, ordered item, table, code, quote, rule, text.
        #expect(blocks.count == 154 * 9 + 1)
        #expect(blocks.last?.block == .blank)
        // Every line belongs to exactly one block, in order.
        #expect(blocks.map(\.lines.count).reduce(0, +) == lines)
    }

    @Test("A four column table of short words fits the Meetings list pane without scrolling")
    @MainActor func compactTableFitsPane() {
        guard case .table(let table)? = parse(MeetingNotesMarkdownFixture.table).first else {
            Issue.record("The fixture table did not parse as a table")
            return
        }
        #expect(table.header.count == 4)
        // Each floor is the hidden word probe the pane draws, measured as SwiftUI lays it out.
        let words = table.probeWords.map { word in
            NSHostingView(rootView: MeetingNotesView.tableWordProbe(word, onPage: true, compact: true)).fittingSize.width
        }
        let floors = TranscriberMarkdownTableLayout.columnWidths(
            natural: Array(repeating: .greatestFiniteMagnitude, count: 4), longestWords: words,
            minColumnWidth: MeetingNotesView.tableColumnMinWidth(compact: true), offered: nil)
        // The pane is 330 points wide with 18 points of padding on each side.
        #expect(floors.reduce(0, +) <= 330 - 2 * 18)
    }

    @Test("In a 270 point pane the long Status cell takes what the short columns can spare")
    @MainActor func compactTableFeedsTheLongColumn() throws {
        guard case .table(let table)? = parse(MeetingNotesMarkdownFixture.table).first else {
            Issue.record("The fixture table did not parse as a table")
            return
        }
        // Widths as the hidden probe draws them, so they follow the pane's own font and padding.
        func width(_ text: String) -> CGFloat {
            NSHostingView(rootView: MeetingNotesView.tableWordProbe(text, onPage: true, compact: true)).fittingSize.width
        }
        let cap = MeetingNotesRhythm.compactTableCellMaxWidth
            + 2 * MeetingNotesRhythm.compactTableCellHorizontalPadding
        let words = table.probeWords.map(width)
        let natural = table.header.indices.map { column in
            min(cap, ([table.header] + table.rows).map { row in
                width(row[column].filter { !"*~`".contains($0) }.replacingOccurrences(of: "<br>", with: " "))
            }.max() ?? 0)
        }
        let widths = TranscriberMarkdownTableLayout.columnWidths(
            natural: natural, longestWords: words, headers: table.header.map(width),
            minColumnWidth: MeetingNotesView.tableColumnMinWidth(compact: true), offered: 270,
            longColumnFloor: MeetingNotesRhythm.compactTableLongColumnFloor)
        #expect(widths.reduce(0, +) <= 270 + 0.001, "the table fits without a sideways scroll: \(widths)")
        let spare = 270 - words[0] - words[1] - words[3]
        #expect(widths[2] >= min(MeetingNotesRhythm.compactTableLongColumnFloor, spare) - 0.001, "\(widths)")
        #expect(zip(widths, words).allSatisfy { $0 >= $1 - 0.001 })
    }

    @Test("The Meetings preview pane wraps a long code line, and elsewhere the line stays as written")
    @MainActor func previewWrapsCode() async throws {
        let code = "let report = exporter.write(everyMeeting: true, into: folder, keeping: transcripts, and: summaries)"
        for compact in [true, false] {
            let notes = MeetingNotesView(markdown: "```\n\(code)\n```", alignsToPageEdge: true, compact: compact)
            let probe = RenderedViewProbe(notes, width: 300, height: 400)
            defer { probe.close() }
            await probe.settle()
            let line = try #require(probe.nodes.first { $0.value == code || $0.label == code })
            #expect((line.frame.width <= 300) == compact, "compact \(compact): \(line.frame)")
        }
    }

    @Test("Rows that draw their own hairlines meet without the page rhythm between them")
    func decisionRowsMeet() {
        let spacing: (top: CGFloat, bottom: CGFloat) = (2, 13)
        let alone = MeetingNotesRhythm.joiningRows(spacing, follows: false, leads: false)
        #expect(alone.top == 2 && alone.bottom == 13)
        let after = MeetingNotesRhythm.joiningRows(spacing, follows: true, leads: false)
        #expect(after.top == 0 && after.bottom == 13)
        let before = MeetingNotesRhythm.joiningRows(spacing, follows: false, leads: true)
        #expect(before.top == 2 && before.bottom == 0)
    }

    @Test("A column's floor is its widest word as drawn, not its word of most letters")
    @MainActor func tableProbeTakesWidestDrawnWord() {
        func width(_ text: String) -> CGFloat {
            NSHostingView(rootView: MeetingNotesView.tableWordProbe(text, onPage: true, compact: true)).fittingSize.width
        }
        let table = TranscriberMarkdownTable(header: ["Code"], alignments: [.leading], rows: [["illlll"], ["WWWW"]])
        #expect(width("WWWW") > width("illlll"))
        #expect(abs(width(table.probeWords[0]) - width("WWWW")) < 0.5)
    }

    @Test("The six heading levels each read as a step of their own on a page and in the reading type")
    func headingScaleSteps() {
        for onPage in [true, false] {
            let steps = (1...6).map { MeetingNotesHeadingScale.step(level: $0, onPage: onPage) }
            #expect(Set(steps).count == 6)
            // Sizes never grow as the level deepens.
            #expect(zip(steps, steps.dropFirst()).allSatisfy { $0.size >= $1.size })
        }
        // In the reading type the first four levels stay at the 16 point body size or above.
        #expect((1...4).allSatisfy { MeetingNotesHeadingScale.step(level: $0, onPage: false).size >= 16 })
        // No heading matches the 16 point primary body in both size and ink, and the fourth level
        // reads apart from the third by ink, as it does on a page.
        for onPage in [true, false] {
            let third = MeetingNotesHeadingScale.step(level: 3, onPage: onPage)
            let fourth = MeetingNotesHeadingScale.step(level: 4, onPage: onPage)
            #expect(!third.secondaryInk && fourth.secondaryInk)
        }
        #expect((4...6).allSatisfy { MeetingNotesHeadingScale.step(level: $0, onPage: false).secondaryInk })
        #expect(MeetingNotesHeadingScale.step(level: 9, onPage: true) == MeetingNotesHeadingScale.step(level: 6, onPage: true))
    }

    @Test("Blank lines beside a rule, code or a table add no height of their own")
    func blanksBesideBoxes() {
        let document = MeetingNotesDocument(markdown: "a\n\n---\n\n\nb\n\nc\n\n```\nx\n```")
        // Blocks: a, blank, rule, blank, blank, b, blank, c, blank, code.
        #expect(document.quietBlanks == [1, 3, 4, 8])
    }

    @Test("Empty notes and a lone carriage return parse to one blank line")
    func emptyInput() {
        #expect(parse("") == [.blank])
        #expect(parse("\r") == [.blank])
    }
}

/// The table of the reference notes, kept here so the layout test reads the same words.
enum MeetingNotesMarkdownFixture {
    static let table = """
    | Area | Owner | Status | Crash rate |
    | :--- | :---: | :--- | ---: |
    | Export | Avery | **On track** | 0.4% |
    | Import | Jordan | Needs the `a|b` fix<br>then a rerun | 1.2% |
    | Sync \\| Backup | Sam | ~~Blocked~~ Ready | 0.0% |
    | Onboarding | Riley | A long cell that wraps, because the checklist has many steps and the partner list is still growing | 2.1% |
    """
}
