// ───────────────────────────────────────────────────────────────
// MODULE: Design System Component Logic Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliNativeApp

/// The pure behaviour models behind the shared design-system components: the radio group keys
/// of the merged segmented control, the tag group's focus and overflow rules, the underline
/// tabs' keys and the table text measurement that feeds the content-aware column layout. None of
/// these need a window, so the contracts are proven headless.
@Suite("Design system components")
struct DesignSystemComponentsTests {
    // MARK: - Segmented control

    @Test("Segmented control arrows move and wrap and Home and End jump to the ends")
    func segmentedControlRadioKeys() {
        let options = ["One", "Two", "Three"]
        #expect(MuesliSegmentedControlLogic.target(from: "One", in: options, by: 1) == "Two")
        #expect(MuesliSegmentedControlLogic.target(from: "Three", in: options, by: 1) == "One")
        #expect(MuesliSegmentedControlLogic.target(from: "One", in: options, by: -1) == "Three")
        #expect(MuesliSegmentedControlLogic.target(from: "Two", in: options, by: -1) == "One")
        #expect(MuesliSegmentedControlLogic.edge(in: options, last: false) == "One")
        #expect(MuesliSegmentedControlLogic.edge(in: options, last: true) == "Three")
        #expect(MuesliSegmentedControlLogic.target(from: "Missing", in: options, by: 1) == nil)
        #expect(MuesliSegmentedControlLogic.target(from: "One", in: [], by: 1) == nil)
        #expect(MuesliSegmentedControlLogic.edge(in: [String](), last: false) == nil)
    }

    // MARK: - Tag group

    @Test("Tag group arrows clamp inside the tags and removal focuses the next or last tag")
    func tagGroupFocusAndRemoval() {
        #expect(MuesliTagGroupLogic.steppedIndex(from: 0, by: -1, count: 3) == 0)
        #expect(MuesliTagGroupLogic.steppedIndex(from: 1, by: 1, count: 3) == 2)
        #expect(MuesliTagGroupLogic.steppedIndex(from: 2, by: 1, count: 3) == 2)
        #expect(MuesliTagGroupLogic.steppedIndex(from: 0, by: 1, count: 0) == nil)
        #expect(MuesliTagGroupLogic.steppedIndex(from: 3, by: 1, count: 3) == nil)
        #expect(MuesliTagGroupLogic.indexAfterRemoving(0, remaining: 2) == 0)
        #expect(MuesliTagGroupLogic.indexAfterRemoving(2, remaining: 2) == 1)
        #expect(MuesliTagGroupLogic.indexAfterRemoving(0, remaining: 0) == nil)
        let visible = MuesliTagGroupLogic.visible(["A", "B", "C", "D"], limit: 3)
        #expect(visible.shown == ["A", "B", "C"] && visible.overflow == 1)
        let all = MuesliTagGroupLogic.visible(["A", "B"], limit: 3)
        #expect(all.shown == ["A", "B"] && all.overflow == 0)
        #expect(MuesliTagGroupLogic.visible(["A"], limit: 0).shown.isEmpty)
        #expect(MuesliTagGroupLogic.visible(["A"], limit: 0).overflow == 1)
    }

    // MARK: - Underline tabs

    @Test("Underline tab keys walk the tabs with wrap and Home and End jump to the ends")
    func underlineTabKeys() {
        let tabs = ["Notes", "Transcript"]
        #expect(MuesliUnderlineTabsLogic.target(.next, from: "Notes", in: tabs) == "Transcript")
        #expect(MuesliUnderlineTabsLogic.target(.next, from: "Transcript", in: tabs) == "Notes")
        #expect(MuesliUnderlineTabsLogic.target(.previous, from: "Notes", in: tabs) == "Transcript")
        #expect(MuesliUnderlineTabsLogic.target(.first, from: "Transcript", in: tabs) == "Notes")
        #expect(MuesliUnderlineTabsLogic.target(.last, from: "Notes", in: tabs) == "Transcript")
        #expect(MuesliUnderlineTabsLogic.target(.next, from: "Notes", in: [String]()) == nil)
        #expect(MuesliUnderlineTabsLogic.moved(from: 2, count: 0, key: .next) == 0)
    }

    // MARK: - Table measurement

    @Test("Table text measurement grows with the text and includes the cell inset")
    func tableTextMeasurement() {
        #expect(MuesliTableMeasurement.textWidth("", size: 13) == 0)
        let short = MuesliTableMeasurement.textWidth("Plans", size: 13)
        let long = MuesliTableMeasurement.textWidth("Launch readiness review", size: 13)
        #expect(long > short)
        #expect(MuesliTableMeasurement.textWidth("Plans", size: 20) > short)

        let headerOnly = MuesliTableMeasurement.preferredWidth(header: "Name", values: [])
        let one = MuesliTableMeasurement.preferredWidth(header: "Name", values: ["Plans"])
        let wide = MuesliTableMeasurement.preferredWidth(header: "Name", values: ["Plans", "Launch readiness review"])
        #expect(headerOnly > 0 && one >= headerOnly && wide > one)
        // The arrow a sortable header draws leaves room beyond the plain header.
        let sortable = MuesliTableMeasurement.preferredWidth(header: "Name", values: [], sortable: true)
        #expect(sortable > headerOnly)
        // Extra chrome and depth widen the cell need.
        let withChrome = MuesliTableMeasurement.preferredWidth(header: "Name", values: ["Plans"], extra: 40, maxDepth: 2, depthStep: 16)
        #expect(withChrome == one + rem(72))
    }
}
