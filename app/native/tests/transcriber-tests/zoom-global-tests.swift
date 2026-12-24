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

    @Test("the shared atoms and molecules scale every length once")
    func foundationFilesScaleOnce() throws {
        let sources = try DesignSystemConventionTests.mainWindowSources()
        let named = try DesignSystemConventionTests.ScaledNames(in: try DesignSystemConventionTests.allSources())
        let twice = try DesignSystemConventionTests.scan(sources, named: named)["doubleScale"] ?? [:]
        for path in ["atoms/time-link", "molecules/action-item-row", "molecules/notice", "molecules/pane-header"] {
            let file = "design-system/\(path).swift"
            #expect(sources[file] != nil, "\(file) left the scan")
            #expect(twice[file] == nil, "\(file) scales \(twice[file] ?? 0) lengths twice")
        }
        // Sizes that go into a font stay the same at every zoom, the font does the scaling.
        defer { setGlobalZoom(.actualSize) }
        setGlobalZoom(.percent200)
        #expect(TranscriberPaneHeaderMetrics.crumbSize == 12 && TranscriberPaneHeaderMetrics.currentCrumbSize == 13)
        #expect(TranscriberNoticeMetrics.rowGap == 24)
    }

    @Test("the theme tokens, rem and the live metrics all follow the process-wide zoom")
    func themeTokensFollowTheLiveZoom() {
        defer { setGlobalZoom(.actualSize) }
        let tokens: [(String, () -> CGFloat, CGFloat)] = [
            ("pageTop", { TranscriberTheme.pageTop }, 8), ("pageInset", { TranscriberTheme.pageInset }, 24),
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

// MARK: - FIXED SURFACES
extension TranscriberZoomGlobalTests {
    /// The Quill answer panel as the notch draws it, with Markdown that reads every chat metric.
    private func quillPixels(at step: TranscriberZoomStep) async throws -> (content: CGFloat, pixels: Data) {
        setGlobalZoom(step)
        let answer = "## Beta\nThe beta ships on Friday.\n\n- Keep the old export path\n- Collect feedback\n\n```\nship beta\n```"
        let question = "What did we decide about the beta?"
        let content = QuillAssistantLayout.contentHeight(answer: answer, question: question, width: 460)
        let size = NSSize(width: 460, height: QuillAssistantLayout.height(contentHeight: content))
        let panel = QuillAssistantView(answer: answer, question: question,
                                       contentHeight: size.height - QuillAssistantLayout.chromeHeight,
                                       onFollowUp: {}, onDismiss: {})
            .frame(width: size.width, height: size.height)
        let (window, view) = host(panel)
        defer { window.contentView = nil }
        window.setContentSize(size)
        await settle(view)
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return (content, try #require(bitmap.representation(using: .png, properties: [:])))
    }

    @Test("the Quill answer panel draws the same picture at 100 and 150 percent")
    func quillAnswerStaysAtActualSize() async throws {
        defer { setGlobalZoom(.actualSize) }
        let actual = try await quillPixels(at: .actualSize)
        let zoomed = try await quillPixels(at: .percent150)
        #expect(actual.content == zoomed.content)
        #expect(actual.pixels == zoomed.pixels)
    }
}

// MARK: - NOTES EDITOR
extension TranscriberZoomGlobalTests {
    /// The page hands the editor a column in window points. Scaling it again drew a 1287 point
    /// editor in an 858 point column, cut on both sides.
    @Test("the notes editor keeps a zoomed column: its text, toolbar and grouped tasks are not scaled again",
          arguments: [false, true])
    func notesEditorKeepsAZoomedColumn(grouped: Bool) async {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let column: CGFloat = 858
        let editor = NotesBlockEditor(markdown: "## Action items\n- [ ] Draft the release note\n",
                                      columnWidth: column, hidesChapterLines: false,
                                      renderState: NotesEditorRenderState(grouped: grouped))
        let fitting = NSHostingController(rootView: editor).sizeThatFits(in: CGSize(width: 1400, height: 900))
        #expect(fitting.width == column)

        let probe = RenderedViewProbe(editor, width: 1400, height: 900)
        await probe.settle()
        defer { probe.close() }
        let widths = probe.scrollViews.map(\.frame.width)
        #expect(!widths.isEmpty)
        #expect(widths.allSatisfy { $0 <= column }, "scroll views are \(widths) wide")

        // The column of a small window. The bar moves tools into More instead of passing its edge.
        let toolbar = NSHostingController(rootView: TranscriberNotesToolbar(model: NotesToolbarModel(), onCommand: { _ in }))
        let bar = toolbar.sizeThatFits(in: CGSize(width: 420, height: 900))
        #expect(bar.width <= 420)
        #expect(bar.height == NotesEditorMetrics.toolbarHeight * 1.5)
    }
}

// MARK: - MEETING TABS ROW
extension TranscriberZoomGlobalTests {
    @Test("a zoomed meeting's tabs row is as tall on Transcript as on Notes")
    func meetingTabsRowKeepsOneFormWhenZoomed() {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        // The column of a 1225 point window at 150 percent.
        #expect(MeetingPageTests.tabsRowHeight(.notes, width: 858)
            == MeetingPageTests.tabsRowHeight(.transcript, width: 858))
    }
}

// MARK: - TEMPLATE LAYOUT BOX
extension TranscriberZoomGlobalTests {
    // Guards a freeze: insets of 66.15 and 16.2 points added up to a hair more than the box, which
    // took the text's width in return, so the two never settled. A box that does so again never
    // comes back from here, and the run ends on its time limit.
    @Test("the layout of a template settles at every width of a narrow zoomed window")
    func templateLayoutSettlesWhenZoomed() async {
        setGlobalZoom(.percent150)
        TranscriberTheme.zoom.setScale(0.9)
        defer {
            TranscriberTheme.zoom.setScale(1)
            setGlobalZoom(.actualSize)
        }
        let layout = "# {{title}}\n\n## Summary\n\n{{summary}}\n\n## Action items\n\n{{action_items}}\n"
        for width: CGFloat in [420, 512, 525.5, 548, 571.25, 594, 720] {
            let probe = RenderedViewProbe(
                TemplateLayoutBox(text: layout, documentID: "probe-\(width)", isReadOnly: true, menuArea: .zero)
                    .frame(maxHeight: .infinity, alignment: .top),
                width: width, height: 900)
            await probe.settle(3)
            let widths = probe.scrollViews.map(\.frame.width)
            #expect(!widths.isEmpty, "no editor at \(width)")
            #expect(widths.allSatisfy { $0 > 0 && $0 < width }, "the editor is \(widths) wide in \(width)")
            probe.close()
        }
    }
}
