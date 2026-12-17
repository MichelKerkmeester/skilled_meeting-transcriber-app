// ───────────────────────────────────────────────────────────────
// MODULE: Markdown Block Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import XCTest
@testable import AIElementsSwift

final class MarkdownBlockTests: XCTestCase {
    func testTablesPreserveEscapedPipesAndCodeSpans() {
        let markdown = "| Name | Value |\n| :--- | ---: |\n| A \\| B | ``a`|b`` |\n| C | `x|y` |"
        XCTAssertEqual(AIMarkdownBlock.parse(markdown), [.table(AIMarkdownTable(
            header: ["Name", "Value"], alignments: [.leading, .trailing],
            rows: [["A | B", "``a`|b``"], ["C", "`x|y`"]]
        ))])
    }

    func testFenceLengthAndCharacterProtectCodeContents() {
        XCTAssertEqual(AIMarkdownBlock.parse("````swift\n```\nA | B\n--- | ---\n````"), [.code(language: "swift", text: "```\nA | B\n--- | ---")])
        XCTAssertEqual(AIMarkdownBlock.parse("~~~text\n```\n~~~"), [.code(language: "text", text: "```")])
        XCTAssertEqual(AIMarkdownBlock.parse("```\nunclosed"), [.code(language: nil, text: "unclosed")])
    }

    func testPartialTablesAndHTMLStayInertText() {
        XCTAssertEqual(AIMarkdownBlock.parse("A | B\nnot a separator\n<script>alert('x')</script>"), [
            .paragraph("A | B"), .paragraph("not a separator"), .paragraph("<script>alert('x')</script>")
        ])
    }

    func testSingleColumnTableAndOtherBlockMarkersSurvive() {
        XCTAssertEqual(AIMarkdownBlock.parse("# Heading\n- [x] Done\n> Quote\n| Only |\n| --- |\n| Cell |"), [
            .heading(level: 1, text: "Heading"),
            .listItem(AIMarkdownListItem(depth: 0, marker: .task(checked: true), text: "Done")),
            .quote("Quote"),
            .table(AIMarkdownTable(header: ["Only"], alignments: [.leading], rows: [["Cell"]]))
        ])
    }

    func testEscapedTrailingPipeIsContentRatherThanDelimiter() {
        XCTAssertEqual(AIMarkdownBlock.parse("A | B\n--- | ---\nx | y\\|"), [
            .table(AIMarkdownTable(header: ["A", "B"], alignments: [.leading, .leading], rows: [["x", "y|"]]))
        ])
    }

    func testQuotesHoldBlocksAndTablesInterruptListItems() {
        let located = AIMarkdownBlock.parseLocated("> - [ ] a\n> ## h\n- Budget\n  | A | B |\n  | - | - |\n  | 1 | 2 |")
        XCTAssertEqual(located.map(\.block), [
            .listItem(AIMarkdownListItem(depth: 0, marker: .task(checked: false), text: "a")),
            .heading(level: 2, text: "h"),
            .listItem(AIMarkdownListItem(depth: 0, marker: .bullet, text: "Budget")),
            .table(AIMarkdownTable(header: ["A", "B"], alignments: [.leading, .leading], rows: [["1", "2"]]))
        ])
        XCTAssertEqual(located.map(\.quoteDepth), [1, 1, 0, 0])
    }

    func testRulesSetextHeadingsAndNestedLists() {
        XCTAssertEqual(AIMarkdownBlock.parse("Title\n---\n\n***\n* one\n  + two\n    1. three"), [
            .heading(level: 2, text: "Title"), .blank, .rule,
            .listItem(AIMarkdownListItem(depth: 0, marker: .bullet, text: "one")),
            .listItem(AIMarkdownListItem(depth: 1, marker: .bullet, text: "two")),
            .listItem(AIMarkdownListItem(depth: 2, marker: .ordered("1."), text: "three"))
        ])
    }

    func testLooseItemParagraphBelongsToItsItem() {
        let located = AIMarkdownBlock.parseLocated("1. **Decision**: x\n\n   Details here.\n2. next")
        XCTAssertEqual(located.map(\.block), [
            .listItem(AIMarkdownListItem(depth: 0, marker: .ordered("1."), text: "**Decision**: x")), .blank,
            .paragraph("Details here."),
            .listItem(AIMarkdownListItem(depth: 0, marker: .ordered("2."), text: "next"))
        ])
        XCTAssertEqual(located.map(\.listDepth), [nil, nil, 0, nil])
    }

    func testIndentedCodeUnderNestedItemCarriesItsDepth() {
        let located = AIMarkdownBlock.parseLocated("- a\n  - b\n\n    ```\n    let x = 1\n    ```\nout")
        XCTAssertEqual(located.map(\.block).dropFirst(3).first, .code(language: nil, text: "let x = 1"))
        XCTAssertEqual(located.map(\.listDepth), [nil, nil, nil, 1, nil])
    }

    func testBackslashEndingAListItemIsText() {
        XCTAssertEqual(AIMarkdownBlock.parse("- C:\\"), [.listItem(AIMarkdownListItem(depth: 0, marker: .bullet, text: "C:\\"))])
    }

    func testEmptyItemKeepsItsListAndPipelessLineStaysATableRow() {
        XCTAssertEqual(AIMarkdownBlock.parse("- a\n- \n- b"), [
            .listItem(AIMarkdownListItem(depth: 0, marker: .bullet, text: "a")),
            .listItem(AIMarkdownListItem(depth: 0, marker: .bullet, text: "")),
            .listItem(AIMarkdownListItem(depth: 0, marker: .bullet, text: "b"))
        ])
        XCTAssertEqual(AIMarkdownBlock.parse("A | B\n--- | ---\nno pipes"), [
            .table(AIMarkdownTable(header: ["A", "B"], alignments: [.leading, .leading], rows: [["no pipes", ""]]))
        ])
    }

    func testListLayoutDropsBlanksInsideALooseItemAndSizesNumberColumns() {
        let blocks = AIMarkdownBlock.parseLocated("9. a\n\n   more\n10. b\n\nout")
        let layout = AIMarkdownListLayout(blocks)
        // Blocks: item, blank, held paragraph, item, blank, paragraph.
        XCTAssertEqual(layout.itemBlanks, [1])
        XCTAssertEqual(layout.drawnIndices(count: blocks.count), [0, 2, 3, 4, 5])
        XCTAssertEqual(layout.heldEnds, [2])
        XCTAssertEqual(layout.numberColumns, [0: "10.", 2: "10.", 3: "10."])
    }

    func testColumnWidthsNarrowTheLongColumnFirstThenShareInProportion() {
        // One column of long text gives up the room alone, and the short columns keep their width.
        let alone = AIMarkdownTableLayout.columnWidths(natural: [80, 60, 180, 70], longestWords: [80, 60, 60, 40],
                                                       minColumnWidth: 40, offered: 294)
        XCTAssertEqual(alone[0], 80)
        XCTAssertEqual(alone[1], 60)
        XCTAssertEqual(alone[3], 70)
        XCTAssertEqual(alone.reduce(0, +), 294, accuracy: 0.001)
        // Narrower still, two columns have to give, each in proportion to how far it can.
        let shared = AIMarkdownTableLayout.columnWidths(natural: [80, 60, 180, 70], longestWords: [80, 60, 60, 40],
                                                        minColumnWidth: 40, offered: 260)
        XCTAssertEqual(shared.reduce(0, +), 260, accuracy: 0.001)
        XCTAssertEqual((shared[2] - 60) / (shared[3] - 40), 120 / 30, accuracy: 0.001)
    }
}
