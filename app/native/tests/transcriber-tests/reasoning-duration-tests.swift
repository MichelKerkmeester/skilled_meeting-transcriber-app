// ───────────────────────────────────────────────────────────────
// MODULE: Reasoning Duration Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import XCTest
@testable import TranscriberApp

final class ReasoningDurationTests: XCTestCase {
    func testSummaryMarkdownRendersEmphasisWithoutActivatingLinks() {
        let text = TranscriberReasoning.summaryInlineContent("**Searching action items** and [reference](https://example.com)")
        XCTAssertEqual(String(text.characters), "Searching action items and reference")
        XCTAssertTrue(text.runs.contains { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
        XCTAssertTrue(text.runs.allSatisfy { $0.link == nil })
    }

    func testMissingOrInvalidHostDurationIsNotDisplayed() {
        XCTAssertNil(TranscriberReasoning.durationLabel(nil))
        XCTAssertNil(TranscriberReasoning.durationLabel(-1))
        XCTAssertNil(TranscriberReasoning.durationLabel(.infinity))
        XCTAssertNil(TranscriberReasoning.durationLabel(.nan))
    }

    func testElapsedTimeDoesNotRoundUpBeforeItPasses() {
        XCTAssertEqual(TranscriberReasoning.durationLabel(0), "00:00")
        XCTAssertEqual(TranscriberReasoning.durationLabel(59.99), "00:59")
        XCTAssertEqual(TranscriberReasoning.durationLabel(60), "01:00")
        XCTAssertEqual(TranscriberReasoning.durationLabel(125.9), "02:05")
        XCTAssertEqual(TranscriberReasoning.durationLabel(3_723), "1:02:03")
    }

    func testUnreasonablyLargeHostDurationCannotOverflow() {
        XCTAssertEqual(TranscriberReasoning.durationLabel(.greatestFiniteMagnitude), "8760:00:00")
    }
}
