// ───────────────────────────────────────────────────────────────
// MODULE: Action Bar Header Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared action bar is the first row of every list page, joined to the page header under it,
// while floating panels and document pages keep it as their foot. Its label uses the secondary
// heading role, so it never scales twice with the window zoom.
import Foundation
import SwiftUI
import Testing
@testable import MuesliNativeApp

// MARK: - 1. SOURCES
private enum ActionBarHeaderSources {
    static func source(_ name: String) throws -> String {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app")
        return try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
    }
}

// MARK: - 2. PLACEMENT
@Suite("Action bar as a page header")
struct ActionBarHeaderTests {
    @Test("A header joins the page header with no rule, a lone header closes itself, a footer keeps its top rule")
    func placementRules() {
        #expect(MuesliActionBar(title: "People").placement == .header)
        #expect(MuesliActionBarPlacement.header.ruleEdge == nil)
        #expect(MuesliActionBarPlacement.headerWithRule.ruleEdge == .bottom)
        #expect(MuesliActionBarPlacement.footer.ruleEdge == .top)
        #expect(MuesliActionBarPlacement.header.isHeader && MuesliActionBarPlacement.headerWithRule.isHeader)
        #expect(!MuesliActionBarPlacement.footer.isHeader)
    }

    @Test("The Actions panel drops from the header bar and rises from a footer bar")
    func panelFollowsTheBar() {
        #expect(MuesliActionBarPlacement.header.panelAlignment == .topTrailing)
        #expect(MuesliActionBarPlacement.headerWithRule.panelAlignment == .topTrailing)
        #expect(MuesliActionBarPlacement.footer.panelAlignment == .bottomTrailing)
    }

    @Test("The bar label uses the secondary heading role instead of a pre-zoomed size")
    func labelUsesTheSecondaryHeading() throws {
        let bar = try ActionBarHeaderSources.source("design-system/organisms/muesli-action-bar.swift")
        #expect(bar.contains(".font(MuesliTheme.calloutSemibold())"))
        // A size already multiplied by the zoom, passed to a font that multiplies again, drew the
        // label at the square of the zoom factor.
        #expect(!bar.contains("MuesliActionBarMetrics"))
    }

    @Test("The dashboard draws the list screens' bar along the top and keeps only the composer at the foot")
    func hostDrawsTheBarOnTop() throws {
        let host = try ActionBarHeaderSources.source("dashboard-root-view.swift")
        #expect(host.contains(".safeAreaInset(edge: .top, spacing: 0) {\n                        headerBar"))
        let bottomStart = try #require(host.range(of: "private var bottomEdge: some View {"))
        let headerStart = try #require(host.range(of: "private var headerBar: some View {"))
        let bottomBody = host[bottomStart.upperBound..<headerStart.lowerBound]
        #expect(!bottomBody.contains("MuesliActionBar("))
    }

    @Test("Pages that draw their own bar put it first, and panels and documents keep a footer")
    func pagesPlaceTheirBar() throws {
        for (file, first) in [("dictionary-view.swift", "if !state.marked.isEmpty {"),
                              ("shortcuts-view.swift", "actionBar(state)\n            searchRow(state)"),
                              ("insights-view.swift", "actionBar\n                header(narrow: narrow)"),
                              ("models-view.swift", "actionBar(state)\n            GeometryReader")] {
            let text = try ActionBarHeaderSources.source(file)
            #expect(text.contains(first), "\(file) does not lead with its action bar")
        }
        let templates = try ActionBarHeaderSources.source("meeting-templates-view.swift")
        #expect(templates.contains("placement: .headerWithRule"))
        for file in ["global-search-panel.swift", "meeting-detail-view.swift", "chat-popover-chrome.swift"] {
            let text = try ActionBarHeaderSources.source(file)
            #expect(text.contains("placement: .footer"), "\(file) should keep its bar at the foot")
        }
    }
}
