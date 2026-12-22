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
        XCTAssertEqual(TranscriberReasoning.durationLabel(0), "0s")
        XCTAssertEqual(TranscriberReasoning.durationLabel(59.99), "59s")
        XCTAssertEqual(TranscriberReasoning.durationLabel(60), "1m 0s")
        XCTAssertEqual(TranscriberReasoning.durationLabel(125.9), "2m 5s")
    }

    func testUnreasonablyLargeHostDurationCannotOverflow() {
        XCTAssertEqual(TranscriberReasoning.durationLabel(.greatestFiniteMagnitude), "525600m 0s")
    }
}
