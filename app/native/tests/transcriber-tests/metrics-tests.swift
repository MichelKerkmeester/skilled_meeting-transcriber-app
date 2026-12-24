// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Metrics Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

// Every case builds its own `TranscriberMetrics` value, so the process-wide zoom is only read, never
// set, except in the one share-image case gated behind TRANSCRIBER_ZOOM_GLOBAL_TESTS.

@Suite("Zoom metrics")
struct TranscriberMetricsTests {
    private static let sweep: [CGFloat] = [0, -0.0, -4, 0.5, 1, 1.25, 13, 26, 720, 1_000, .leastNonzeroMagnitude]

    @Test("rem at actual size returns every value bit for bit")
    func remAtActualSizeIsIdentity() {
        let metrics = TranscriberMetrics(factor: TranscriberZoomStep.actualSize.factor)
        for value in Self.sweep {
            #expect(metrics.rem(value).bitPattern == value.bitPattern)
        }
        let size = CGSize(width: 13, height: 0.5)
        #expect(metrics.rem(size) == size)
        #expect(TranscriberMetrics.fixed == metrics)
    }

    @Test("rem scales lengths by the factor")
    func remScales() {
        let double = TranscriberMetrics(factor: 2)
        for value in Self.sweep {
            #expect(double.rem(value) == value * 2)
        }
        #expect(double.rem(CGSize(width: 260, height: 300)) == CGSize(width: 520, height: 600))
        #expect(TranscriberMetrics(factor: 1.25).spacing8 == 10)
        #expect(TranscriberMetrics(factor: 0.5).cornerMedium == 4)
    }

    @Test("layout tokens keep their values at actual size and scale with the factor")
    func layoutTokens() {
        let actual = TranscriberMetrics.fixed
        let expected: [(KeyPath<TranscriberMetrics, CGFloat>, CGFloat)] = [
            (\.pageTop, 8), (\.pageInset, 24), (\.readingWidth, 720),
            (\.spacing2, 2), (\.spacing3, 3), (\.spacing4, 4), (\.spacing5, 5),
            (\.spacing6, 6), (\.spacing8, 8), (\.spacing9, 9), (\.spacing10, 10),
            (\.spacing12, 12), (\.spacing14, 14), (\.spacing16, 16),
            (\.spacing20, 20), (\.spacing24, 24), (\.spacing32, 32),
            (\.cornerMicro, 1), (\.cornerTiny, 4), (\.cornerSmall, 6), (\.cornerSelection, 8),
            (\.cornerMedium, 8), (\.cornerPanel, 12), (\.cornerLarge, 16), (\.cornerXL, 20),
        ]
        let double = TranscriberMetrics(factor: 2)
        for (path, value) in expected {
            #expect(actual[keyPath: path].bitPattern == value.bitPattern)
            #expect(double[keyPath: path] == value * 2)
        }
    }

    @Test("page width tokens are 960 and 1240 at actual size and scale with the factor")
    func pageWidthTokens() {
        let actual = TranscriberMetrics.fixed
        let expected: [(KeyPath<TranscriberMetrics, CGFloat>, CGFloat)] = [
            (\.pageMaxWidth, 960), (\.pageWideMaxWidth, 1240),
        ]
        let double = TranscriberMetrics(factor: 2)
        for (path, value) in expected {
            #expect(actual[keyPath: path].bitPattern == value.bitPattern)
            #expect(double[keyPath: path] == value * 2)
        }
    }

    @Test("the page grid holds the lines every page stands on, in plain points")
    func pageGridValues() {
        #expect(TranscriberPageGrid.barHeight == 38 && TranscriberPageGrid.barTitleInset == 12)
        #expect(TranscriberPageGrid.pathRowHeight == 40)
        #expect(TranscriberPageGrid.actionsRowHeight == 36 && TranscriberPageGrid.searchRowHeight == 48)
        #expect(TranscriberPageGrid.gutter == 24 && TranscriberPageGrid.contentTop == 20 && TranscriberPageGrid.cardGap == 16)
        #expect(TranscriberPageGrid.listPlateInset == 6 && TranscriberPageGrid.listTextInset == 16)
        #expect(TranscriberPageGrid.sideListInset == 12)
        #expect(TranscriberPageGrid.readingColumn == 760 && TranscriberPageGrid.readingText == 720)
        #expect(TranscriberPageGrid.formColumn == 784)
        #expect(TranscriberPageGrid.wideColumn == 1240 && TranscriberPageGrid.mainListMinimum == 400)
        #expect(TranscriberPageGrid.previewCompact == 284 && TranscriberPageGrid.preview == 344)
        #expect(TranscriberPageGrid.previewMaximum == 520)
        #expect(TranscriberMetrics.fixed.pageInset == TranscriberPageGrid.gutter)
    }

    @Test("a breakpoint grows with the zoom, so 930 points at 150 percent are a narrow page")
    func breakpointsFollowTheZoom() {
        let narrow = TranscriberPageGrid.narrowBreakpoint
        #expect(!TranscriberPageGrid.isBelow(narrow, width: 930, factor: 1))
        #expect(TranscriberPageGrid.isBelow(narrow, width: 930, factor: 1.5))
        #expect(!TranscriberPageGrid.isBelow(narrow, width: narrow * 2, factor: 2))
    }

    @Test("the width sweep accepts the shared page column and finds each kind of fault")
    func widthSweep() {
        // The column of `transcriberPage`: the window without its two gutters, capped and centred.
        let column = PageGridSweep.findings(page: "page column", breakpoints: []) { window, factor in
            let gutter = TranscriberFluidLength.pageGutter.points(width: window, factor: factor)
            return .init(gutter: gutter, list: min(window - 2 * gutter, TranscriberPageGrid.wideColumn * factor), others: [])
        }
        #expect(column.isEmpty, "\(column.prefix(3).joined(separator: "; "))")

        let edge = PageGridSweep.findings(page: "edge", breakpoints: []) { window, _ in
            .init(gutter: 32, list: window - 64, others: [])
        }
        #expect(edge.contains { $0.contains("gutter") })
        let shrinking = PageGridSweep.findings(page: "shrinking", breakpoints: []) { window, factor in
            .init(gutter: nil, list: window < 900 * factor ? window : window - 300, others: [])
        }
        #expect(shrinking.contains { $0.contains("narrower") })
        let named = PageGridSweep.findings(page: "named", breakpoints: [900]) { window, factor in
            .init(gutter: nil, list: window < 900 * factor ? window : window - 300, others: [])
        }
        #expect(named.isEmpty, "\(named.prefix(3).joined(separator: "; "))")
        let crowded = PageGridSweep.findings(page: "crowded", breakpoints: []) { window, factor in
            .init(gutter: nil, list: window - 344 * factor, others: [344 * factor])
        }
        #expect(crowded.contains { $0.contains("beside other panes") })
        let negative = PageGridSweep.findings(page: "negative", breakpoints: []) { window, factor in
            .init(gutter: nil, list: window - 600 * factor, others: [])
        }
        #expect(negative.contains { $0.contains("negative") })
    }

    @Test("the 6 pt spacing step is 6 at actual size and scales with the factor")
    func spacingSixToken() {
        #expect(TranscriberMetrics.fixed.spacing6.bitPattern == CGFloat(6).bitPattern)
        #expect(TranscriberMetrics(factor: 2).spacing6 == 12)
        #expect(TranscriberTheme.spacing6 == TranscriberMetrics.fixed.spacing6)
    }

    @Test("the opacity set rises in fixed steps from faint to heavy")
    func opacitySet() {
        let values = [
            TranscriberTheme.opacityFaint, TranscriberTheme.opacitySubtle, TranscriberTheme.opacityLight,
            TranscriberTheme.opacityMedium, TranscriberTheme.opacityStrong, TranscriberTheme.opacityHeavy,
        ]
        #expect(values == [0.05, 0.10, 0.20, 0.40, 0.60, 0.80])
    }

    @Test("the theme's static tokens read the live zoom, which tests leave at actual size")
    func themeTokensMatchLiveMetrics() {
        let live = TranscriberMetrics.live
        #expect(live.factor == TranscriberTheme.zoom.factor)
        #expect(TranscriberTheme.spacing8 == live.spacing8)
        #expect(TranscriberTheme.pageInset == live.pageInset)
        #expect(TranscriberTheme.readingWidth == live.readingWidth)
        #expect(TranscriberTheme.cornerXL == live.cornerXL)
        #expect(rem(14) == live.rem(14))
        #expect(TranscriberTheme.fixed == .fixed)
    }

    @Test("fonts at actual size are the same values the theme built before zoom existed")
    func fontsAtActualSize() {
        let metrics = TranscriberMetrics.fixed
        #expect(metrics.font(size: 14) == TranscriberTheme.unscaledFont(size: 14, weight: .regular, design: .default))
        #expect(metrics.title1() == TranscriberTheme.unscaledFont(size: 24, weight: .medium, design: .default))
        #expect(metrics.metadata() == TranscriberTheme.unscaledFont(size: 11, weight: .medium, design: .default))
        #expect(metrics.metadataMonospaced() == TranscriberTheme.unscaledFont(size: 11, weight: .medium, design: .monospaced))
        #expect(metrics.font(size: 12, design: .monospaced) == Font.system(size: 12, weight: .regular, design: .monospaced))
        #expect(metrics.inlineCode() == Font.system(size: 14, weight: .regular, design: .monospaced))
        #expect(TranscriberMetrics(factor: 2).inlineCode() == TranscriberTheme.unscaledFont(size: 28, weight: .regular, design: .monospaced))
        #expect(TranscriberMetrics(factor: 2).body() == TranscriberTheme.unscaledFont(size: 28, weight: .regular, design: .default))
        #expect(TranscriberMetrics(factor: 2).body() != metrics.body())
    }

    @Test("system text styles stay the call site's own style at actual size")
    func textStylesAtActualSize() {
        let metrics = TranscriberMetrics.fixed
        let styles: [(Font.TextStyle, Font)] = [
            (.largeTitle, .largeTitle), (.title, .title), (.title2, .title2), (.title3, .title3),
            (.headline, .headline), (.subheadline, .subheadline), (.body, .body), (.callout, .callout),
            (.footnote, .footnote), (.caption, .caption), (.caption2, .caption2),
        ]
        for (style, font) in styles {
            #expect(metrics.textStyle(style) == font)
        }
        #expect(TranscriberMetrics(factor: 2).textStyle(.caption) != Font.caption)
    }

    @Test("a menu label symbol is the plain symbol at actual size and grows with the factor above it")
    @MainActor
    func menuLabelSymbolFollowsFactor() {
        func width(_ image: Image) -> CGFloat {
            let host = NSHostingView(rootView: image)
            host.layoutSubtreeIfNeeded()
            return host.fittingSize.width
        }
        let plain = width(Image(systemName: "ellipsis"))
        #expect(plain > 0)
        #expect(width(TranscriberMetrics.fixed.menuLabelSymbol("ellipsis")) == plain)
        let doubled = width(TranscriberMetrics(factor: 2).menuLabelSymbol("ellipsis"))
        #expect(doubled > plain * 1.6, "a zoomed menu symbol stayed at \(doubled) against \(plain)")
        #expect(width(TranscriberMetrics(factor: 0.67).menuLabelSymbol("ellipsis")) < plain)
    }

    @Test("native controls step through the control sizes instead of scaling")
    func controlSizes() {
        #expect(TranscriberMetrics.fixed.controlSize(.small) == .small)
        #expect(TranscriberMetrics.fixed.controlSize(.regular) == .regular)
        #expect(TranscriberMetrics(factor: 1.1).controlSize(.small) == .small)
        #expect(TranscriberMetrics(factor: 0.9).controlSize(.small) == .small)
        #expect(TranscriberMetrics(factor: 1.25).controlSize(.small) == .regular)
        #expect(TranscriberMetrics(factor: 1.5).controlSize(.small) == .regular)
        #expect(TranscriberMetrics(factor: 1.75).controlSize(.small) == .large)
        #expect(TranscriberMetrics(factor: 2).controlSize(.regular) == .extraLarge)
        #expect(TranscriberMetrics(factor: 2).controlSize(.large) == .extraLarge)
        #expect(TranscriberMetrics(factor: 0.75).controlSize(.regular) == .small)
        #expect(TranscriberMetrics(factor: 0.67).controlSize(.small) == .mini)
        #expect(TranscriberMetrics(factor: 0.67).controlSize(.mini) == .mini)
    }

    @Test("the dashboard minimum is the base at actual size on every screen")
    func dashboardMinimumAtActualSize() {
        let screens: [CGSize?] = [nil, CGSize(width: 400, height: 300), CGSize(width: 1440, height: 875),
                                  CGSize(width: 6016, height: 3384)]
        for visible in screens {
            let minimum = DashboardWindowLayout.minimumContentSize(factor: TranscriberZoomStep.actualSize.factor, visible: visible)
            #expect(minimum == CGSize(width: 520, height: 600))
        }
        for step in TranscriberZoomStep.allCases where step <= .actualSize {
            #expect(DashboardWindowLayout.minimumContentSize(factor: step.factor, visible: nil) == CGSize(width: 520, height: 600))
        }
    }

    @Test("the zoomed dashboard minimum grows with the zoom and stops at 90% of the screen")
    func dashboardMinimumZoomed() {
        let laptop = CGSize(width: 1440, height: 900)
        #expect(DashboardWindowLayout.minimumContentSize(factor: 2, visible: laptop) == CGSize(width: 1040, height: 810))
        #expect(DashboardWindowLayout.minimumContentSize(factor: 1.5, visible: laptop) == CGSize(width: 780, height: 810))
        #expect(DashboardWindowLayout.minimumContentSize(factor: 2, visible: nil) == CGSize(width: 1040, height: 1200))
        #expect(DashboardWindowLayout.minimumContentSize(factor: 2, visible: CGSize(width: 6016, height: 3384))
            == CGSize(width: 1040, height: 1200))
    }

    @Test("secondary windows share the same clamp")
    func secondaryWindowMinimum() {
        let base = CGSize(width: 540, height: 400)
        let laptop = CGSize(width: 1440, height: 900)
        #expect(TranscriberZoomWindowSizing.contentSize(base: base, factor: 1, visible: laptop) == base)
        #expect(TranscriberZoomWindowSizing.contentSize(base: base, factor: 2, visible: laptop) == CGSize(width: 1080, height: 800))
        #expect(TranscriberZoomWindowSizing.contentSize(base: base, factor: 0.67, visible: laptop) == base)
        // A screen smaller than the base never pushes the minimum below the designed base.
        #expect(TranscriberZoomWindowSizing.contentSize(base: base, factor: 2, visible: CGSize(width: 300, height: 200)) == base)
    }

    @Test("the save image card keeps its fixed points at every zoom step",
          .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_ZOOM_GLOBAL_TESTS"] == "1"))
    @MainActor
    func shareImageFixedPointsAtEveryZoom() {
        // Walks the process-wide zoom, so it runs only under the same switch as the zoom global
        // suite: in the ordinary parallel run it would race every size assertion that expects
        // actual size. The preference key is cleared after every step, so a run that stops
        // between steps leaves the persisted zoom at actual size.
        func setZoom(_ step: TranscriberZoomStep) {
            TranscriberTheme.zoom.set(step)
            UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
        }
        defer { setZoom(.percent100) }
        for step in TranscriberZoomStep.allCases {
            setZoom(step)
            #expect(InsightsShareRenderer.size == CGSize(width: 1200, height: 630))
        }
    }

    @Test("a window at actual size keeps its frame and the base minimum")
    @MainActor
    func windowMinimumAtActualSize() {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 180, y: 140, width: 1120, height: 790),
                              styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let frame = window.frame
        window.applyZoomedContentMinimum(base: DashboardWindowLayout.baseContentSize, factor: TranscriberZoomStep.actualSize.factor)
        #expect(window.contentMinSize == NSSize(width: 520, height: 600))
        #expect(window.frame == frame)
    }

    @Test("a zoomed window raises its minimum and grows to it, keeping its top edge")
    @MainActor
    func windowGrowsToZoomedMinimum() {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 540, height: 610),
                              styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        // Start just under the top of the screen, so growing downward never needs the bottom clamp.
        if let visible = (window.screen ?? NSScreen.main)?.visibleFrame {
            window.setFrameTopLeftPoint(NSPoint(x: visible.minX + 40, y: visible.maxY - 20))
        }
        let top = window.frame.maxY
        window.applyZoomedContentMinimum(base: DashboardWindowLayout.baseContentSize, factor: 1.5)
        let minimum = window.contentMinSize
        #expect(minimum.width > 520)
        #expect(minimum.height >= 600)
        let content = window.contentRect(forFrameRect: window.frame)
        #expect(content.width >= minimum.width)
        #expect(content.height >= minimum.height)
        #expect(window.frame.maxY == top)
    }

    @Test("the compact quick notes breakpoint compares in unzoomed points")
    func compactBreakpointAtActualSize() {
        #expect(DashboardWindowLayout.usesCompactQuickNotes(width: 599, hasOpenMeeting: true))
        #expect(!DashboardWindowLayout.usesCompactQuickNotes(width: 600, hasOpenMeeting: true))
        #expect(!DashboardWindowLayout.usesCompactQuickNotes(width: 1199, hasOpenMeeting: false))
    }

    @Test("surfaces are zoomable unless an exempt host says otherwise")
    func exemptionKeyDefaultsToZoomable() {
        var environment = EnvironmentValues()
        #expect(!environment.transcriberZoomExempt)
        environment.transcriberZoomExempt = true
        #expect(environment.transcriberZoomExempt)
    }
}
