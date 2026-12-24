// ───────────────────────────────────────────────────────────────
// MODULE: Menu Panel Zoom Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import Testing
@testable import TranscriberApp

extension TranscriberZoomGlobalTests {
    private var menuSections: [TranscriberActionSection] {
        [TranscriberActionSection(id: "sort", title: "Sort by", actions: [
            TranscriberAction(id: "newest", title: "Newest first", symbol: "clock"),
            TranscriberAction(id: "title", title: "Title", symbol: "textformat"),
            TranscriberAction(id: "longest", title: "Longest first", symbol: "timer"),
        ])]
    }

    private func fittingSize<Content: View>(_ content: Content) async -> CGSize {
        let (window, view) = host(content.fixedSize())
        defer { window.contentView = nil }
        await settle(view)
        return view.fittingSize
    }

    /// An open menu as the floating host draws it, less the room left for its shadow.
    private func openMenuSize() async -> CGSize {
        let model = TranscriberMenuPanelModel(request: TranscriberMenuPanelRequest(
            title: "Sort by", sections: menuSections, variant: .list))
        model.open()
        let size = await fittingSize(TranscriberMenuPanelHostedView(model: model))
        let margin = 2 * TranscriberElevation.windowMargin(model.request.metrics)
        return CGSize(width: size.width - margin, height: size.height - margin)
    }

    @Test("an open menu is one and a half times its size at 150 percent, so it sits where its window is")
    func openMenuScalesExactlyOnce() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        let actual = await openMenuSize()
        setGlobalZoom(.percent150)
        let zoomed = await openMenuSize()
        #expect(abs(zoomed.width - actual.width * 1.5) <= 3, "menu width \(actual.width) -> \(zoomed.width)")
        #expect(abs(zoomed.height - actual.height * 1.5) <= 4, "menu height \(actual.height) -> \(zoomed.height)")
    }

    @Test("the window of a floating panel holds its whole shadow at every zoom step")
    func shadowStaysInsideItsWindow() {
        defer { setGlobalZoom(.actualSize) }
        let shadow = TranscriberElevation.overlay
        for step in [TranscriberZoomStep.actualSize, .percent150, .percent200] {
            setGlobalZoom(step)
            #expect(TranscriberElevation.windowMargin(.live) >= rem(shadow.radius) + rem(shadow.y), "\(step)")
            #expect(TranscriberElevation.windowMargin(.fixed) == shadow.radius + shadow.y, "\(step)")
        }
    }

    @Test("the words of a menu row grow with the row")
    func menuRowWordsFollowTheZoom() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        let action = TranscriberAction(id: "row", title: "Move this meeting to another folder", symbol: "")
        func width() async -> CGFloat {
            await fittingSize(TranscriberActionRow(action: action, isSelected: false, onRun: {})).width
        }
        let actual = await width()
        setGlobalZoom(.percent150)
        let zoomed = await width()
        // The system face sets larger type a little tighter, so the words grow by somewhat less than
        // the row. Words that kept their size would leave the row under 1.1 times as wide.
        #expect(zoomed > actual * 1.35 && zoomed <= actual * 1.5 + 4, "row width \(actual) -> \(zoomed)")
    }

    @Test("a row without room for its key cap drops the cap and keeps its word whole")
    func keyCapLeavesBeforeTheWord() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        func row(_ shortcut: TranscriberShortcut?) -> TranscriberActionRow {
            TranscriberActionRow(action: TranscriberAction(id: "move", title: "Move this meeting to another folder",
                                                           symbol: "folder", shortcut: shortcut),
                                 isSelected: false, onRun: {})
        }
        // The width at which the row without a key cap is exactly whole.
        let width = await fittingSize(row(nil)).width
        func picture(_ shortcut: TranscriberShortcut?) async throws -> Data {
            let probe = RenderedViewProbe(row(shortcut), width: width, height: 60)
            defer { probe.close() }
            await probe.settle()
            let view = try #require(probe.window.contentView)
            let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: bitmap)
            return try #require(bitmap.tiffRepresentation)
        }
        let tight = try await picture(TranscriberShortcut("m", [.shift, .command]))
        let plain = try await picture(nil)
        #expect(tight == plain)
    }

    @Test("a menu of a floating surface keeps the size of 100 percent")
    func floatingMenuKeepsActualSize() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        func size() async -> CGSize {
            let model = TranscriberMenuPanelModel(request: TranscriberMenuPanelRequest(
                title: "Sort by", sections: menuSections, variant: .listWithField, staysActualSize: true))
            model.open()
            return await fittingSize(TranscriberMenuPanelHostedView(model: model))
        }
        let actual = await size()
        setGlobalZoom(.percent150)
        #expect(await size() == actual)
    }

    @Test("a capped panel stays 16 u inside the visible width, and a nil cap keeps the shared width")
    func cappedPanelStaysInsideTheWindow() {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let metrics = TranscriberMetrics.live
        // 520 drawn points at 150 percent leave 520 - 2 * 24 = 472, so the panel takes 472 / 1.5.
        #expect(abs(TranscriberActionPanelLogic.cappedWidth(maximum: 330, visibleWidth: 520, metrics: metrics) - 472 / 1.5) < 0.01)
        // A wide window leaves the cap itself, in unzoomed points.
        #expect(TranscriberActionPanelLogic.cappedWidth(maximum: 330, visibleWidth: 1_200, metrics: metrics) == 330)
        // No cap keeps the shared width whatever the window.
        #expect(TranscriberActionPanelLogic.cappedWidth(maximum: nil, visibleWidth: 520, metrics: metrics)
            == TranscriberListMetrics.actionPanelWidth)
    }
}
