// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Zoom Global Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// Changes the process-wide `TranscriberTheme.zoom`, so it runs only in its own process
/// (`TRANSCRIBER_ZOOM_GLOBAL_TESTS=1`). In the parallel core run it would race every pixel and size
/// assertion that expects actual size.
@MainActor
@Suite(
    "Process-wide zoom",
    .serialized,
    .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_ZOOM_GLOBAL_TESTS"] == "1")
)
struct TranscriberZoomGlobalTests {
    /// Reads sizes the way pages do: a type token, a spacing token, a corner token, `rem` and a
    /// system text style.
    private struct TokenProbe: View {
        var body: some View {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                PageTitle("Zoom probe")
                Text("Body text").font(TranscriberTheme.body())
                Text("Caption text").font(TranscriberTheme.textStyle(.caption))
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .fill(Color.blue)
                    .frame(width: rem(120), height: rem(24))
            }
            .padding(TranscriberTheme.spacing16)
            .fixedSize()
            .font(TranscriberTheme.body())
        }
    }

    /// Sets the live zoom without leaving it in the test runner's defaults, so a crash here never
    /// starts a later run at another zoom.
    func setGlobalZoom(_ step: TranscriberZoomStep) {
        TranscriberTheme.zoom.set(step)
        UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
    }

    func host<Content: View>(_ content: Content) -> (NSWindow, NSHostingView<Content>) {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: content)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 400),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = host
        return (window, host)
    }

    func settle(_ view: NSView) async {
        for _ in 0..<10 {
            view.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    @Test("a live zoom resizes the same hosted view to what a fresh view at that zoom measures")
    func liveZoomEqualsFreshBuild() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }

        let (liveWindow, live) = host(TokenProbe())
        defer { liveWindow.contentView = nil }
        await settle(live)
        let actualSize = live.fittingSize

        setGlobalZoom(.percent150)
        await settle(live)
        let zoomedLive = live.fittingSize

        let (freshWindow, fresh) = host(TokenProbe())
        defer { freshWindow.contentView = nil }
        await settle(fresh)
        let zoomedFresh = fresh.fittingSize

        #expect(zoomedLive == zoomedFresh)
        #expect(zoomedLive.width > actualSize.width * 1.3)
        #expect(zoomedLive.height > actualSize.height * 1.3)

        setGlobalZoom(.actualSize)
        await settle(live)
        #expect(live.fittingSize == actualSize)
    }

    @Test("a fixed-scale view keeps its size at every zoom")
    func fixedMetricsIgnoreZoom() async {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        let probe = Text("Notch label")
            .font(TranscriberTheme.fixed.body())
            .padding(TranscriberTheme.fixed.spacing8)
            .fixedSize()
        let (window, view) = host(probe)
        defer { window.contentView = nil }
        await settle(view)
        let actualSize = view.fittingSize
        setGlobalZoom(.percent200)
        await settle(view)
        #expect(view.fittingSize == actualSize)
    }

    @Test("the theme tokens, rem and the live metrics all follow the process-wide zoom")
    func themeTokensFollowTheLiveZoom() {
        defer { setGlobalZoom(.actualSize) }
        let tokens: [(String, () -> CGFloat, CGFloat)] = [
            ("pageTop", { TranscriberTheme.pageTop }, 8), ("pageInset", { TranscriberTheme.pageInset }, 32),
            ("readingWidth", { TranscriberTheme.readingWidth }, 720),
            ("spacing2", { TranscriberTheme.spacing2 }, 2),
            ("spacing4", { TranscriberTheme.spacing4 }, 4), ("spacing8", { TranscriberTheme.spacing8 }, 8),
            ("spacing12", { TranscriberTheme.spacing12 }, 12), ("spacing16", { TranscriberTheme.spacing16 }, 16),
            ("spacing20", { TranscriberTheme.spacing20 }, 20), ("spacing24", { TranscriberTheme.spacing24 }, 24),
            ("spacing32", { TranscriberTheme.spacing32 }, 32),
            ("cornerSmall", { TranscriberTheme.cornerSmall }, 6), ("cornerMedium", { TranscriberTheme.cornerMedium }, 8),
            ("cornerLarge", { TranscriberTheme.cornerLarge }, 16), ("cornerXL", { TranscriberTheme.cornerXL }, 20),
            ("rem", { rem(14) }, 14),
            ("live metrics", { TranscriberTheme.metrics.rem(14) }, 14),
        ]
        for step in [TranscriberZoomStep.actualSize, .percent200, .percent67] {
            setGlobalZoom(step)
            for (name, read, base) in tokens {
                #expect(read() == base * step.factor, "\(name) at \(step.rawValue)%")
            }
            #expect(TranscriberTheme.fixed.spacing8 == 8, "the fixed scale moved at \(step.rawValue)%")
        }
    }
}
