// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Zoom Panel Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import Testing
@testable import TranscriberApp

/// Menu panel rows, app buttons and list check boxes measured at actual size and at 150 percent.
/// Part of the process-wide zoom suite, so its tests never run beside one that reads actual size.
extension TranscriberZoomGlobalTests {
    private func measured<Content: View>(_ content: Content) async -> CGSize {
        let (window, view) = host(content.fixedSize())
        defer { window.contentView = nil }
        await settle(view)
        return view.fittingSize
    }

    private func atBothSizes<Content: View>(
        _ content: () -> Content
    ) async -> (actual: CGSize, zoomed: CGSize) {
        setGlobalZoom(.actualSize)
        let actual = await measured(content())
        setGlobalZoom(.percent150)
        let zoomed = await measured(content())
        setGlobalZoom(.actualSize)
        return (actual, zoomed)
    }

    /// System faces tighten their tracking as they grow, so a text width lands near the factor
    /// rather than on it. Text left at actual size gives a ratio close to one.
    private func expectHalfAsLargeAgain(_ zoomed: CGFloat, _ actual: CGFloat,
                                        sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(zoomed / actual > 1.4 && zoomed / actual < 1.6,
                "\(actual) grew to \(zoomed)", sourceLocation: sourceLocation)
    }

    private struct PanelRow: View {
        let title: String
        var subtitle: String? = nil
        var query = ""

        var body: some View {
            TranscriberActionRow(
                action: TranscriberAction(id: "row", title: title, symbol: "", subtitle: subtitle,
                                          highlightsQuery: !query.isEmpty),
                isSelected: false, highlightQuery: query, onRun: {})
        }
    }

    @Test("menu panel names and descriptions grow with the zoom, filtered or not")
    func menuPanelTextFollowsZoom() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        let name = "A rather long model name that fills its whole row"
        let detail = "A description line that is far longer than the short name above it"
        for query in ["", "long"] {
            let named = await atBothSizes { PanelRow(title: name, query: query) }
            expectHalfAsLargeAgain(named.zoomed.width, named.actual.width)
            let described = await atBothSizes { PanelRow(title: "Name", subtitle: detail, query: query) }
            expectHalfAsLargeAgain(described.zoomed.width, described.actual.width)
        }

        // The overlay panels sit inside the dashboard, whose body font must not leak into the
        // row, which names its own. Two names are measured, so the row's own
        // padding and spacing cancel out.
        setGlobalZoom(.percent150)
        let longRow = await measured(PanelRow(title: name).font(TranscriberTheme.body()))
        let shortRow = await measured(PanelRow(title: "Name").font(TranscriberTheme.body()))
        let longText = await measured(Text(name).font(TranscriberTheme.calloutMedium()))
        let shortText = await measured(Text("Name").font(TranscriberTheme.calloutMedium()))
        let rowDifference = longRow.width - shortRow.width
        let textDifference = longText.width - shortText.width
        #expect(abs(rowDifference - textDifference) <= 2, "\(textDifference) drawn as \(rowDifference)")
    }

    private struct PlainButton: View {
        var setsControlSize = false

        var body: some View {
            if setsControlSize {
                button.controlSize(TranscriberTheme.controlSize(.regular))
            } else {
                button
            }
        }

        private var button: some View {
            Button("Jump to a section far down the page") {}
                .buttonStyle(.transcriber(.secondary))
        }
    }

    @Test("a button without a font of its own grows with the zoom and keeps its actual size")
    func buttonTextFollowsZoom() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        let untouched = await measured(Text("Jump to a section far down the page"))
        for setsControlSize in [false, true] {
            let button = await atBothSizes { PlainButton(setsControlSize: setsControlSize) }
            // The plate keeps its own height, so only the width is the text's.
            #expect(button.actual.width == untouched.width)
            expectHalfAsLargeAgain(button.zoomed.width, button.actual.width)
            expectHalfAsLargeAgain(button.zoomed.height, button.actual.height)
        }
        let own = await atBothSizes {
            Button {} label: {
                Text("A label with its own font keeps it").font(TranscriberTheme.caption())
            }
            .buttonStyle(.transcriber(.secondary))
        }
        expectHalfAsLargeAgain(own.zoomed.width, own.actual.width)
    }

    /// Review access is drawn at the regular control size. A caller that steps that size with the
    /// zoom has the style resize the body face on top, which is scaled twice.
    @Test("a small app button grows with the zoom once")
    func smallButtonTextFollowsZoom() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        for step in [TranscriberZoomStep.percent150, .percent200] {
            setGlobalZoom(step)
            let button = await measured(TranscriberSettingControl.InlineRecoveryAction(
                title: "Review access", action: {}))
            // The shared label adds the side room of its size, so the words are measured without it.
            let words = button.width - 2 * rem(TranscriberControlSize.regular.sidePadding)
            let once = await measured(Text("Review access").font(TranscriberControlSize.regular.font()))
            #expect(abs(words - once.width) <= 1, "\(once.width) drawn as \(words) at \(step)")
        }
    }

    private func frame(of node: RenderedAccessibilityNode) -> CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.node.responds(to: selector) else { return .zero }
        let read = unsafeBitCast(node.node.method(for: selector),
                                 to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return read(node.node, selector)
    }

    @Test("the new contact sheet's Cancel button grows with the zoom")
    func contactSheetCancelFollowsZoom() async throws {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        var sizes: [CGSize] = []
        for step in [TranscriberZoomStep.actualSize, .percent150] {
            setGlobalZoom(step)
            let probe = RenderedViewProbe(NewMeetingContactView(onCreated: { _ in }),
                                          width: rem(430), height: rem(276))
            await probe.settle()
            sizes.append(frame(of: try #require(probe.node(label: NewMeetingContactCopy.cancel))).size)
            probe.close()
        }
        expectHalfAsLargeAgain(sizes[1].height, sizes[0].height)
        #expect(sizes[1].width > sizes[0].width * 1.2)
    }

    /// The height in points of what the row draws where its check box sits, between the drag
    /// handle and the empty title.
    private func checkBoxHeight(_ view: NSView) throws -> CGFloat {
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let scale = CGFloat(bitmap.pixelsWide) / view.bounds.width
        let start = rem(TranscriberListMetrics.reorderHandleWidth) + TranscriberTheme.spacing6
        let columns = Int(start * scale)..<Int((start + rem(18)) * scale)
        let ground = try #require(bitmap.colorAt(x: bitmap.pixelsWide - 2, y: bitmap.pixelsHigh / 2))
        let rows = (0..<bitmap.pixelsHigh).filter { y in
            columns.contains { x in
                guard let pixel = bitmap.colorAt(x: x, y: y) else { return false }
                return abs(pixel.redComponent - ground.redComponent)
                    + abs(pixel.greenComponent - ground.greenComponent)
                    + abs(pixel.blueComponent - ground.blueComponent) > 0.08
            }
        }
        return CGFloat((rows.last ?? 0) - (rows.first ?? 0) + 1) / scale
    }

    @MainActor
    private final class Checked {
        var value = true
    }

    @Test("a reorderable row's check box grows with the zoom and stays a check box")
    func reorderableCheckBoxFollowsZoom() async throws {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        var heights: [CGFloat] = []
        for step in [TranscriberZoomStep.actualSize, .percent150] {
            setGlobalZoom(step)
            let checked = Checked()
            let row = TranscriberReorderableRow(
                title: "", isSelected: false, isDropTarget: false,
                isChecked: Binding(get: { checked.value }, set: { checked.value = $0 }),
                checkLabel: "In menu, Example"
            )
            // The ground fills the window, so only the row's own marks stand out from it.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(TranscriberTheme.backgroundBase)
            let probe = RenderedViewProbe(row, width: rem(240), height: rem(40))
            defer { probe.close() }
            await probe.settle()
            heights.append(try checkBoxHeight(try #require(probe.window.contentView)))
            let box = try #require(probe.node(containing: "In menu, Example"))
            #expect(box.role == NSAccessibility.Role.checkBox.rawValue)
            #expect(box.press())
            await probe.settle()
            #expect(!checked.value)
        }
        expectHalfAsLargeAgain(heights[1], heights[0])
    }
}
