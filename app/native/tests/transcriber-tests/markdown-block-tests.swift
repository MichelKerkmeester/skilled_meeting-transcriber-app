// ───────────────────────────────────────────────────────────────
// MODULE: Markdown Block Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import XCTest
@testable import TranscriberApp

final class MarkdownBlockTests: XCTestCase {
    func testTablesPreserveEscapedPipesAndCodeSpans() {
        let markdown = "| Name | Value |\n| :--- | ---: |\n| A \\| B | ``a`|b`` |\n| C | `x|y` |"
        XCTAssertEqual(TranscriberMarkdownBlock.parse(markdown), [.table(TranscriberMarkdownTable(
            header: ["Name", "Value"], alignments: [.leading, .trailing],
            rows: [["A | B", "``a`|b``"], ["C", "`x|y`"]]
        ))])
    }

    func testFenceLengthAndCharacterProtectCodeContents() {
        XCTAssertEqual(TranscriberMarkdownBlock.parse("````swift\n```\nA | B\n--- | ---\n````"), [.code(language: "swift", text: "```\nA | B\n--- | ---")])
        XCTAssertEqual(TranscriberMarkdownBlock.parse("~~~text\n```\n~~~"), [.code(language: "text", text: "```")])
        XCTAssertEqual(TranscriberMarkdownBlock.parse("```\nunclosed"), [.code(language: nil, text: "unclosed")])
    }

    func testPartialTablesAndHTMLStayInertText() {
        XCTAssertEqual(TranscriberMarkdownBlock.parse("A | B\nnot a separator\n<script>alert('x')</script>"), [
            .paragraph("A | B"), .paragraph("not a separator"), .paragraph("<script>alert('x')</script>")
        ])
    }

    func testSingleColumnTableAndOtherBlockMarkersSurvive() {
        XCTAssertEqual(TranscriberMarkdownBlock.parse("# Heading\n- [x] Done\n> Quote\n| Only |\n| --- |\n| Cell |"), [
            .heading(level: 1, text: "Heading"),
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .task(checked: true), text: "Done")),
            .quote("Quote"),
            .table(TranscriberMarkdownTable(header: ["Only"], alignments: [.leading], rows: [["Cell"]]))
        ])
    }

    func testEscapedTrailingPipeIsContentRatherThanDelimiter() {
        XCTAssertEqual(TranscriberMarkdownBlock.parse("A | B\n--- | ---\nx | y\\|"), [
            .table(TranscriberMarkdownTable(header: ["A", "B"], alignments: [.leading, .leading], rows: [["x", "y|"]]))
        ])
    }

    func testQuotesHoldBlocksAndTablesInterruptListItems() {
        let located = TranscriberMarkdownBlock.parseLocated("> - [ ] a\n> ## h\n- Budget\n  | A | B |\n  | - | - |\n  | 1 | 2 |")
        XCTAssertEqual(located.map(\.block), [
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .task(checked: false), text: "a")),
            .heading(level: 2, text: "h"),
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .bullet, text: "Budget")),
            .table(TranscriberMarkdownTable(header: ["A", "B"], alignments: [.leading, .leading], rows: [["1", "2"]]))
        ])
        XCTAssertEqual(located.map(\.quoteDepth), [1, 1, 0, 0])
    }

    func testRulesSetextHeadingsAndNestedLists() {
        XCTAssertEqual(TranscriberMarkdownBlock.parse("Title\n---\n\n***\n* one\n  + two\n    1. three"), [
            .heading(level: 2, text: "Title"), .blank, .rule,
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .bullet, text: "one")),
            .listItem(TranscriberMarkdownListItem(depth: 1, marker: .bullet, text: "two")),
            .listItem(TranscriberMarkdownListItem(depth: 2, marker: .ordered("1."), text: "three"))
        ])
    }

    func testLooseItemParagraphBelongsToItsItem() {
        let located = TranscriberMarkdownBlock.parseLocated("1. **Decision**: x\n\n   Details here.\n2. next")
        XCTAssertEqual(located.map(\.block), [
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .ordered("1."), text: "**Decision**: x")), .blank,
            .paragraph("Details here."),
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .ordered("2."), text: "next"))
        ])
        XCTAssertEqual(located.map(\.listDepth), [nil, nil, 0, nil])
    }

    func testIndentedCodeUnderNestedItemCarriesItsDepth() {
        let located = TranscriberMarkdownBlock.parseLocated("- a\n  - b\n\n    ```\n    let x = 1\n    ```\nout")
        XCTAssertEqual(located.map(\.block).dropFirst(3).first, .code(language: nil, text: "let x = 1"))
        XCTAssertEqual(located.map(\.listDepth), [nil, nil, nil, 1, nil])
    }

    func testBackslashEndingAListItemIsText() {
        XCTAssertEqual(TranscriberMarkdownBlock.parse("- C:\\"), [.listItem(TranscriberMarkdownListItem(depth: 0, marker: .bullet, text: "C:\\"))])
    }

    func testEmptyItemKeepsItsListAndPipelessLineStaysATableRow() {
        XCTAssertEqual(TranscriberMarkdownBlock.parse("- a\n- \n- b"), [
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .bullet, text: "a")),
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .bullet, text: "")),
            .listItem(TranscriberMarkdownListItem(depth: 0, marker: .bullet, text: "b"))
        ])
        XCTAssertEqual(TranscriberMarkdownBlock.parse("A | B\n--- | ---\nno pipes"), [
            .table(TranscriberMarkdownTable(header: ["A", "B"], alignments: [.leading, .leading], rows: [["no pipes", ""]]))
        ])
    }

    func testListLayoutDropsBlanksInsideALooseItemAndSizesNumberColumns() {
        let blocks = TranscriberMarkdownBlock.parseLocated("9. a\n\n   more\n10. b\n\nout")
        let layout = TranscriberMarkdownListLayout(blocks)
        // Blocks: item, blank, held paragraph, item, blank, paragraph.
        XCTAssertEqual(layout.itemBlanks, [1])
        XCTAssertEqual(layout.drawnIndices(count: blocks.count), [0, 2, 3, 4, 5])
        XCTAssertEqual(layout.heldEnds, [2])
        XCTAssertEqual(layout.numberColumns, [0: "10.", 2: "10.", 3: "10."])
    }

    func testColumnWidthsNarrowTheLongColumnFirstThenShareInProportion() {
        // One column of long text gives up the room alone, and the short columns keep their width.
        let alone = TranscriberMarkdownTableLayout.columnWidths(natural: [80, 60, 180, 70], longestWords: [80, 60, 60, 40],
                                                       minColumnWidth: 40, offered: 294)
        XCTAssertEqual(alone[0], 80)
        XCTAssertEqual(alone[1], 60)
        XCTAssertEqual(alone[3], 70)
        XCTAssertEqual(alone.reduce(0, +), 294, accuracy: 0.001)
        // Narrower still, two columns have to give, each in proportion to how far it can.
        let shared = TranscriberMarkdownTableLayout.columnWidths(natural: [80, 60, 180, 70], longestWords: [80, 60, 60, 40],
                                                        minColumnWidth: 40, offered: 260)
        XCTAssertEqual(shared.reduce(0, +), 260, accuracy: 0.001)
        XCTAssertEqual((shared[2] - 60) / (shared[3] - 40), 120 / 30, accuracy: 0.001)
    }

    func testColumnOfLongTextKeepsItsFloorFromTheRoomTheShortColumnsCanSpare() {
        // The fourth column's header is wider than its word, and keeping it whole starves the third.
        func widths(_ offered: CGFloat, floor: CGFloat) -> [CGFloat] {
            TranscriberMarkdownTableLayout.columnWidths(natural: [100, 56, 192, 84], longestWords: [87, 56, 70, 40],
                                                       headers: [48, 56, 58, 78], minColumnWidth: 40,
                                                       offered: offered, longColumnFloor: floor)
        }
        XCTAssertLessThan(widths(294, floor: 0)[2], 80)
        let kept = widths(294, floor: 90)
        XCTAssertEqual(kept[2], 90, accuracy: 0.001)
        XCTAssertLessThan(kept[3], 78)
        XCTAssertEqual(kept.reduce(0, +), 294, accuracy: 0.001)
        // Where the words leave less than the floor, the long column takes all they can spare and
        // the table still does not scroll.
        let tight = widths(270, floor: 90)
        XCTAssertEqual(tight[0], 87, accuracy: 0.001)
        XCTAssertEqual(tight[2], 87, accuracy: 0.001)
        XCTAssertEqual(tight[3], 40, accuracy: 0.001)
        XCTAssertEqual(tight.reduce(0, +), 270, accuracy: 0.001)
    }

    func testTableLayoutKeepsItsFloorsUnlessANaturalWidthIsAsked() {
        // The default keeps every existing host on the floor widths, and only a host that
        // scrolls a wide table sideways opts into the natural columns.
        let plain = TranscriberMarkdownTableLayout(columns: 2, maxColumnWidth: 260, minColumnWidth: 72)
        XCTAssertFalse(plain.prefersNaturalWidth)
        let scrolling = TranscriberMarkdownTableLayout(columns: 2, maxColumnWidth: 260, minColumnWidth: 72,
                                                       prefersNaturalWidth: true)
        XCTAssertTrue(scrolling.prefersNaturalWidth)
    }
}
