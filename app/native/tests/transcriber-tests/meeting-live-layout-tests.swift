// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Live Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Hosts the live and finished meeting page at the widths the window can give it and measures that
// no part leaves its pane. The zoomed sizes change the process-wide zoom, so they run only with
// TRANSCRIBER_ZOOM_GLOBAL_TESTS=1.
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

// MARK: - 1. SIZES
/// One window: its content size, the zoom and whether the reader folded the sidebar.
struct MeetingPageWindowCase: CustomTestStringConvertible {
    let width: CGFloat
    let height: CGFloat
    var zoom: TranscriberZoomStep = .percent100
    var sidebarFolded = false

    var testDescription: String {
        "\(Int(width))x\(Int(height)) at \(zoom.rawValue) percent\(sidebarFolded ? ", sidebar folded" : "")"
    }

    /// The width the page gets beside the sidebar, by the dashboard's own rules.
    @MainActor
    var pageWidth: CGFloat {
        let factor = zoom.factor
        if width < DashboardWindowLayout.compactQuickNotesThreshold * factor { return width }
        let rail = sidebarFolded || DashboardWindowLayout.usesCompactSidebar(width: width, factor: factor)
        return DashboardWindowLayout.detailWidth(windowWidth: width, style: rail ? .rail : .inline,
                                                 hairline: 1, factor: factor)
    }

    static let actualSize: [MeetingPageWindowCase] = [
        .init(width: 520, height: 600),
        .init(width: 600, height: 600),
        .init(width: 957, height: 600),
        .init(width: 957, height: 600, sidebarFolded: true),
        .init(width: 1_225, height: 800),
        .init(width: 1_225, height: 800, sidebarFolded: true),
    ]

    static let zoomed: [MeetingPageWindowCase] = [
        .init(width: 780, height: 780, zoom: .percent150),
        .init(width: 1_225, height: 800, zoom: .percent150),
        .init(width: 1_410, height: 690, zoom: .percent150),
        .init(width: 1_410, height: 690, zoom: .percent150, sidebarFolded: true),
        .init(width: 2_159, height: 1_100, zoom: .percent150),
        .init(width: 1_040, height: 780, zoom: .percent200),
        .init(width: 1_225, height: 800, zoom: .percent200),
        .init(width: 1_520, height: 900, zoom: .percent200),
    ]
}

// MARK: - 2. PAGE HOST
@MainActor
private struct HostedMeetingPage {
    let probe: RenderedViewProbe<AnyView>
    let size: NSSize

    static func make(_ window: MeetingPageWindowCase, recording: Bool, paused: Bool = false,
                     transcript: String = "",
                     documentMode: MeetingDocumentMode? = nil) async throws -> (HostedMeetingPage, URL) {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-live-layout-\(UUID().uuidString)", isDirectory: true)
        let library = try SampleLibrary.make(support: support, vault: TestCredentialVault.forDirectory(support))
        let controller = library.controller
        let id = recording ? library.recordingMeetingID : library.openMeetingID
        let appState = controller.appState
        if recording {
            try library.store.updateMeetingStatus(id: id, status: .recording)
            try library.store.updateMeetingManualNotes(id: id, manualNotes: "Ship the beta list this afternoon.\n")
        }
        controller.syncAppState()
        if recording {
            appState.isMeetingRecording = true
            appState.isMeetingRecordingPaused = paused
            appState.activeMeetingCaptureID = id
            appState.activeMeetingCaptureMode = .call
            appState.liveMeetingTranscriptOwnerID = id
            appState.liveMeetingTranscript = transcript
        }
        let meeting = try #require(try library.store.meeting(id: id))
        let size = NSSize(width: window.pageWidth, height: window.height)
        let view = AnyView(
            MeetingDetailView(meeting: meeting, controller: controller, appState: appState, onBack: {})
                .environment(\.meetingRecordingElapsedText, recording ? "1:21:09" : nil)
                .environment(\.meetingPageRenderDocumentMode, documentMode)
                .frame(width: size.width, height: size.height, alignment: .topLeading)
        )
        let probe = RenderedViewProbe(view, width: size.width, height: size.height)
        await probe.settle(20)
        return (HostedMeetingPage(probe: probe, size: size), support)
    }

    /// An element's frame from the page's top leading corner.
    func frame(_ node: RenderedAccessibilityNode) -> CGRect? {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.node.responds(to: selector) else { return nil }
        let read = unsafeBitCast(node.node.method(for: selector),
                                 to: (@convention(c) (AnyObject, Selector) -> NSRect).self)
        let screen = read(node.node, selector)
        guard screen.width > 0, screen.height > 0 else { return nil }
        let local = probe.window.convertFromScreen(screen)
        return CGRect(x: local.minX, y: size.height - local.maxY, width: local.width, height: local.height)
    }

    /// The floating bar's controls, on the one-row toolbar or the two-row bubble a wide column draws.
    var toolbarFrames: [(id: String, frame: CGRect)] {
        probe.nodes.compactMap { node in
            let selector = NSSelectorFromString("accessibilityIdentifier")
            guard node.node.responds(to: selector),
                  let id = node.node.perform(selector)?.takeUnretainedValue() as? String,
                  id.hasPrefix("notes-toolbar-") || id.hasPrefix("selection-bubble-"),
                  let frame = frame(node) else { return nil }
            return (id, frame)
        }
    }

    /// Selects the first word of the notes, which brings up the floating toolbar.
    func selectWord() async {
        func find(_ view: NSView) -> NSTextView? {
            if let text = view as? NSTextView, !text.isFieldEditor, text.textContainer?.textLayoutManager != nil { return text }
            return view.subviews.lazy.compactMap(find).first
        }
        probe.window.contentView.flatMap(find)?.setSelectedRange(NSRange(location: 0, length: 4))
        await probe.settle(20)
    }

    func button(_ label: String) -> CGRect? {
        probe.nodes.first { ($0.label == label || $0.help == label) && $0.role == "AXButton" }.flatMap(frame)
    }

    func text(_ value: String) -> CGRect? {
        probe.nodes.first { ($0.label == value || $0.value == value) }.flatMap(frame)
    }

    var textViews: [CGRect] {
        func find(_ view: NSView) -> [NSTextView] {
            ((view as? NSTextView).map { [$0] } ?? []) + view.subviews.flatMap(find)
        }
        guard let host = probe.window.contentView else { return [] }
        return find(host).filter { !$0.isFieldEditor && $0.textContainer?.textLayoutManager != nil }
            .map { view in
                let local = view.convert(view.bounds, to: nil)
                return CGRect(x: local.minX, y: size.height - local.maxY, width: local.width, height: local.height)
            }
    }

    func close() { probe.close() }
}

// MARK: - 3. CHECKS
@MainActor
private func expectLivePageStaysInItsPanes(_ window: MeetingPageWindowCase, paused: Bool) async throws {
    let factor = window.zoom.factor
    let (page, support) = try await HostedMeetingPage.make(window, recording: true, paused: paused,
                                                           transcript: "[10:00:00] You: One short line.")
    defer {
        page.close()
        try? FileManager.default.removeItem(at: support)
    }
    let width = page.size.width
    let sideBySide = !MeetingPageLayout.recordingFallsBackToSinglePane(width: width, factor: factor)
    let notesPane = sideBySide ? (width - 1) / 2 : width

    let pause = try #require(page.button(paused ? "Resume" : "Pause") ?? page.button(paused ? "Resume recording" : "Pause recording"))
    let stop = try #require(page.button("Stop") ?? page.button("Stop recording"))
    for control in [pause, stop] {
        #expect(control.minX >= 0 && control.maxX <= width + 0.5, "\(control) leaves the page of \(width)")
        #expect(control.width >= 40 * factor, "\(control) is squeezed")
    }
    #expect(pause.maxX <= stop.minX)

    #expect(page.toolbarFrames.isEmpty, "a toolbar stands over notes with no selection")
    await page.selectWord()
    let tools = page.toolbarFrames
    #expect(tools.contains { $0.id == "notes-toolbar-block-type" || $0.id == "selection-bubble-block-type" },
            "no toolbar was measured")
    for tool in tools {
        #expect(tool.frame.minX >= -0.5 && tool.frame.maxX <= notesPane + 0.5,
                "\(tool.id) at \(tool.frame) leaves the notes pane of \(notesPane)")
    }
    let shown = Set(tools.map(\.id))
    #expect((shown.contains("notes-toolbar-more-formatting") || shown.contains("selection-bubble-skill-improveWriting"))
            && (shown.contains("notes-toolbar-ask") || shown.contains("selection-bubble-ask")))

    for editor in page.textViews {
        #expect(editor.minX >= -0.5 && editor.maxX <= notesPane + 0.5,
                "the notes text \(editor) leaves the notes pane of \(notesPane)")
    }

    for node in page.probe.nodes {
        guard let frame = page.frame(node) else { continue }
        #expect(frame.minX >= -0.5 && frame.maxX <= width + 0.5,
                "\(node.label ?? node.value ?? node.role ?? "an element") at \(frame) leaves the page of \(width)")
    }

    if sideBySide {
        let notes = try #require(page.text("My notes"))
        let live = try #require(page.text("Live transcript"))
        // The notes header reads as one element, hairline included, so the top edges are compared.
        #expect(abs(notes.minY - live.minY) <= 1, "the two headers sit on different lines")
        #expect(live.minX >= notesPane)
    }
}

/// Where a pane header's hairline is drawn, read from the picture: the row under the title that
/// differs from the page fill at the pane's leading edge has to differ at its trailing edge too.
@MainActor
private func expectHeaderHairlinesSpanTheirPanes(_ window: MeetingPageWindowCase) async throws {
    let factor = window.zoom.factor
    let (page, support) = try await HostedMeetingPage.make(window, recording: true)
    defer {
        page.close()
        try? FileManager.default.removeItem(at: support)
    }
    let host = try #require(page.probe.window.contentView)
    let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
    host.cacheDisplay(in: host.bounds, to: bitmap)
    let scale = CGFloat(bitmap.pixelsWide) / host.bounds.width
    func pixel(_ x: CGFloat, _ row: Int) -> NSColor? { bitmap.colorAt(x: Int(x * scale), y: row) }
    let width = page.size.width
    let middle = (width - 1) / 2
    let label = try #require(page.text("Live transcript"))
    let first = Int((label.maxY + 2 * factor) * scale)
    let last = Int((label.minY + MeetingPageMetrics.paneHeaderHeight * factor) * scale)
    for (title, leading, trailing) in [("My notes", CGFloat(4), middle - 6), ("Live transcript", middle + 6, width - 4)] {
        let fill = pixel(leading, first)
        let row = (first...last).first { pixel(leading, $0) != fill }
        let line = try #require(row, "no hairline under \(title)")
        #expect(pixel(trailing, line) == pixel(leading, line), "the \(title) header stops short of its pane")
    }
}

@MainActor
private func expectFinishedPageToolbarStaysInItsColumn(_ window: MeetingPageWindowCase) async throws {
    let (page, support) = try await HostedMeetingPage.make(window, recording: false)
    defer {
        page.close()
        try? FileManager.default.removeItem(at: support)
    }
    let width = page.size.width
    let factor = window.zoom.factor
    let rail = MeetingPageLayout.contextRailWidth(width: width, status: .completed, isKnownEmpty: false, factor: factor)
    #expect(page.toolbarFrames.isEmpty, "a toolbar stands over notes with no selection")
    await page.selectWord()
    let tools = page.toolbarFrames
    #expect(tools.contains { $0.id == "notes-toolbar-block-type" || $0.id == "selection-bubble-block-type" },
            "no toolbar was measured")
    for tool in tools {
        #expect(tool.frame.minX >= -0.5 && tool.frame.maxX <= width - rail + 0.5,
                "\(tool.id) at \(tool.frame) leaves the document of \(width - rail)")
    }
    for editor in page.textViews {
        #expect(editor.minX >= -0.5 && editor.maxX <= width - rail + 0.5,
                "the notes text \(editor) leaves the document of \(width - rail)")
    }
    for label in ["Notes", "Transcript", "Choose a meeting template", "Export the meeting"] {
        let control = try #require(page.button(label) ?? page.text(label), "\(label) is missing")
        #expect(control.minX >= -0.5 && control.maxX <= width - rail + 0.5,
                "\(label) at \(control) leaves the document of \(width - rail)")
    }
}

@MainActor
private func expectFinishedTranscriptStaysInItsColumn(_ window: MeetingPageWindowCase) async throws {
    let (page, support) = try await HostedMeetingPage.make(window, recording: false, documentMode: .transcript)
    defer {
        page.close()
        try? FileManager.default.removeItem(at: support)
    }
    let width = page.size.width
    let factor = window.zoom.factor
    let rail = MeetingPageLayout.contextRailWidth(width: width, status: .completed, isKnownEmpty: false, factor: factor)
    for label in ["Transcript", "Export the meeting"] {
        let control = try #require(page.button(label), "\(label) is missing")
        #expect(control.minX >= -0.5 && control.maxX <= width - rail + 0.5,
                "\(label) at \(control) leaves the document of \(width - rail)")
    }
    for node in page.probe.nodes {
        guard let frame = page.frame(node) else { continue }
        // AppKit reports a scroll bar one point larger on every side than it is drawn.
        let slack: CGFloat = node.role == "AXScrollBar" ? 1.5 : 0.5
        #expect(frame.minX >= -slack && frame.maxX <= width + slack,
                "\(node.label ?? node.value ?? node.role ?? "an element") at \(frame) leaves the page of \(width)")
    }
}

// MARK: - 4. SUITES
@MainActor
@Suite("Meeting live page layout", .serialized)
struct MeetingLiveLayoutTests {
    @Test("the live page keeps every part in its pane", arguments: MeetingPageWindowCase.actualSize)
    func liveStaysInItsPanes(_ window: MeetingPageWindowCase) async throws {
        try await expectLivePageStaysInItsPanes(window, paused: false)
    }

    @Test("a paused page keeps every part in its pane")
    func pausedStaysInItsPanes() async throws {
        try await expectLivePageStaysInItsPanes(.init(width: 957, height: 600), paused: true)
    }

    @Test("both pane headers span their panes")
    func headersSpanTheirPanes() async throws {
        try await expectHeaderHairlinesSpanTheirPanes(.init(width: 1_225, height: 800))
    }

    @Test("the finished page keeps its notes toolbar in its column", arguments: MeetingPageWindowCase.actualSize)
    func finishedToolbarStaysInItsColumn(_ window: MeetingPageWindowCase) async throws {
        try await expectFinishedPageToolbarStaysInItsColumn(window)
    }

    @Test("the finished transcript tab stays in its column", arguments: MeetingPageWindowCase.actualSize)
    func finishedTranscriptStaysInItsColumn(_ window: MeetingPageWindowCase) async throws {
        try await expectFinishedTranscriptStaysInItsColumn(window)
    }

    @Test("every step of a shrinking toolbar keeps each command on the row or in More", arguments: [false, true])
    func toolbarStepsKeepEveryCommand(compact: Bool) throws {
        let model = NotesToolbarModel(isCompact: compact)
        let every = Set(NotesToolbarModel().allCommands.map(\.id))
        let steps = model.fittingSteps
        for step in steps {
            let row = step.primaryCommands.map(\.id)
            let more = step.overflowCommands.map(\.id)
            #expect(row.contains("more-formatting"))
            #expect(Set(row).union(more) == every)
            #expect(Set(row).isDisjoint(with: more))
            #expect(step.overflowSections.flatMap(\.actions).map(\.id) == step.overflowCommands.map(NotesToolbarModel.overflowID))
        }
        let last = try #require(steps.last)
        #expect(last.primaryCommands.map(\.id) == ["block-type", "more-formatting", "ask"])
    }

    @Test("no word leaves the bar before its control")
    func wordsStayWithTheirControls() {
        #expect(NotesToolbarModel(isCompact: true).fittingSteps.map(\.primaryCommands)
            == NotesToolbarModel().fittingSteps.map(\.primaryCommands))
    }

    @Test("a narrow page offers one pane at a time by name")
    func narrowPageOffersNamedPanes() {
        #expect(RecordingLayoutMode.choices(width: 759, factor: 1) == [.notesOnly, .transcriptOnly])
        #expect(RecordingLayoutMode.choices(width: 1_139, factor: 1.5) == [.notesOnly, .transcriptOnly])
        #expect(RecordingLayoutMode.choices(width: 760, factor: 1) == RecordingLayoutMode.allCases)
        #expect([RecordingLayoutMode.notesOnly, .transcriptOnly].map(\.paneTitle) == ["Notes", "Transcript"])
    }

    @Test("the document column keeps the page margin on both sides")
    func documentColumnKeepsItsGutters() {
        #expect(MeetingPageLayout.documentColumnWidth(available: 1_200, factor: 1) == 760)
        #expect(MeetingPageLayout.documentColumnWidth(available: 379, factor: 1) == 347)
        #expect(MeetingPageLayout.documentColumnWidth(available: 930, factor: 1.5) == 858)
        #expect(MeetingPageLayout.documentColumnWidth(available: 40, factor: 1) == 8)
        #expect(MeetingPageLayout.paneNotesColumnWidth(pane: 513, inset: 49, factor: 1) == 440)
        #expect(MeetingPageLayout.paneNotesColumnWidth(pane: 2_000, inset: 49, factor: 1) == 760)
    }
}

// MARK: - 5. RECORDING BAR ORDER
/// The bar alone at one width, with what a test reads of it: its height and its controls' frames.
@MainActor
private struct HostedRecordingBar {
    let height: CGFloat
    let buttons: [String: CGRect]

    static func make(width: CGFloat, pageWidth: CGFloat = 0, levels: [CGFloat]? = nil) async -> HostedRecordingBar {
        let mode = TranscriberActionSection(id: "mode", actions: [TranscriberAction(id: "mode", title: "Live meeting", symbol: "mic") {}])
        let bar = TranscriberRecordingBar(elapsed: "21:09", captureMode: "Live meeting", captureSections: [mode],
                                          onMark: {}, onTogglePause: {}, onStop: {})
            .frame(width: width)
            .environment(\.transcriberPageWidth, pageWidth)
            .environment(\.meetingRecordingRenderLevels, levels)
        let height = NSHostingController(rootView: bar).sizeThatFits(in: NSSize(width: width, height: 2_000)).height
        let probe = RenderedViewProbe(bar, width: width, height: height)
        defer { probe.close() }
        await probe.settle(20)
        var buttons: [String: CGRect] = [:]
        for node in probe.nodes {
            // Static text carries its words in the value.
            guard let label = node.label.flatMap({ $0.isEmpty ? nil : $0 }) ?? node.value else { continue }
            let key = label.hasPrefix("Capture mode") ? "mode" : label.hasPrefix("Pause") ? "Pause"
                : label.hasPrefix("Stop") ? "Stop" : label
            let selector = NSSelectorFromString("accessibilityFrame")
            guard ["mode", "Mark", "Pause", "Stop", TranscriberRecordingBarLogic.quietText].contains(key),
                  node.node.responds(to: selector) else { continue }
            let read = unsafeBitCast(node.node.method(for: selector),
                                     to: (@convention(c) (AnyObject, Selector) -> NSRect).self)
            let screen = read(node.node, selector)
            guard screen.width > 0 else { continue }
            let local = probe.window.convertFromScreen(screen)
            buttons[key] = CGRect(x: local.minX, y: height - local.maxY, width: local.width, height: local.height)
        }
        return HostedRecordingBar(height: height, buttons: buttons)
    }
}

/// The widths tell the words of the mode and of Mark from their glyphs.
@MainActor
@Suite("Recording bar order", .serialized)
struct RecordingBarOrderTests {
    /// The frame of a control holds the room for the click around its fill, and the fill is what
    /// stands on the gutter.
    private static let clickRoom = TranscriberButtonStyle.hitOutset(size: MeetingPageMetrics.recordingControlSize, extendsHitArea: true)

    @Test("at 620 the bar is one row and keeps the word of the mode and of Mark")
    func wordsStayAt620() async throws {
        let bar = await HostedRecordingBar.make(width: 620)
        #expect(bar.height <= MeetingPageMetrics.recordingBarHeight + 1)
        #expect(try #require(bar.buttons["mode"]).width > 90)
        #expect(try #require(bar.buttons["Mark"]).width > 50)
        #expect(try #require(bar.buttons["Stop"]).maxX <= 620)
    }

    @Test("at 520 the bar is still one row and the two words have left")
    func glyphsAt520() async throws {
        let bar = await HostedRecordingBar.make(width: 520)
        #expect(bar.height <= MeetingPageMetrics.recordingBarHeight + 1)
        #expect(try #require(bar.buttons["mode"]).width < 70)
        #expect(try #require(bar.buttons["Mark"]).width < 40)
        #expect(try #require(bar.buttons["Pause"]).width > 50)
        #expect(try #require(bar.buttons["Stop"]).maxX <= 520)
    }

    @Test("under 520 the bar takes two lines, keeps the words and ends on Stop")
    func twoLinesAt460() async throws {
        let bar = await HostedRecordingBar.make(width: 460)
        #expect(bar.height > MeetingPageMetrics.recordingBarHeight + 1)
        let mode = try #require(bar.buttons["mode"])
        let mark = try #require(bar.buttons["Mark"])
        let stop = try #require(bar.buttons["Stop"])
        #expect(mode.width > 90 && mark.width > 50)
        #expect(mode.maxY <= stop.minY + 0.5)
        #expect(abs(stop.maxX - Self.clickRoom - (460 - TranscriberFluidLength.pageGutter.points(width: 0))) <= 1)
    }

    @Test("on two lines the silent wave and its words stand between Pause and Stop, and on the first line where they do not fit")
    func quietWaveStandsBetweenPauseAndStop() async throws {
        let silent = Array(repeating: CGFloat(0), count: 120)
        let wide = await HostedRecordingBar.make(width: 460, levels: silent)
        let words = try #require(wide.buttons[TranscriberRecordingBarLogic.quietText])
        let pause = try #require(wide.buttons["Pause"])
        let stop = try #require(wide.buttons["Stop"])
        #expect(words.minX >= pause.maxX && words.maxX <= stop.minX)
        #expect(abs(words.midY - stop.midY) < 3)
        let narrow = await HostedRecordingBar.make(width: 360, levels: silent)
        let raised = try #require(narrow.buttons[TranscriberRecordingBarLogic.quietText])
        let below = try #require(narrow.buttons["Stop"])
        #expect(raised.maxY <= below.minY + 0.5)
    }

    @Test("on a narrow page the bar ends on the page gutter, as the header above it does")
    func endsOnThePageGutter() async throws {
        let bar = await HostedRecordingBar.make(width: 460, pageWidth: 460)
        let gutter = TranscriberFluidLength.pageGutter.points(width: 460)
        #expect(gutter < TranscriberFluidLength.pageGutter.points(width: 0))
        #expect(abs(try #require(bar.buttons["Stop"]).maxX - Self.clickRoom - (460 - gutter)) <= 1)
    }

    @Test("a model name shortens after its version and keeps a name without one whole")
    func modelNameKeepsItsVersion() {
        #expect(MeetingModelControl.nameThroughVersion("Nemotron 3.5 Multilingual") == "Nemotron 3.5")
        #expect(MeetingModelControl.nameThroughVersion("Voxtral Small 3.1") == "Voxtral Small 3.1")
        #expect(MeetingModelControl.nameThroughVersion("Parakeet Unified") == nil)
        // A crowded chip cuts between words, and only where a word stands between the first and the version.
        #expect(MeetingModelControl.nameCutAtWords("Voxtral Small 3.1") == "Voxtral… 3.1")
        #expect(MeetingModelControl.nameCutAtWords("Nemotron 3.5 Multilingual") == nil)
        #expect(MeetingModelControl.nameCutAtWords("Parakeet Unified") == nil)
    }

    @Test("a saved turn keeps one centre line down to the column of the smallest window at 150 percent")
    func savedTurnsKeepTheGutter() {
        #expect(MeetingTranscriptView.turnLayout(columnWidth: 720, factor: 1.5) == .gutter)
        #expect(MeetingTranscriptView.turnLayout(columnWidth: 495, factor: 1.5) == .compactGutter)
        #expect(MeetingTranscriptView.turnLayout(columnWidth: 447, factor: 1.5) == .compactGutter)
        #expect(MeetingTranscriptView.turnLayout(columnWidth: 287, factor: 1) == .stacked)
    }
}

/// Changes the process-wide zoom, so it runs only in its own process.
@MainActor
@Suite("Meeting live page layout at zoom", .serialized,
       .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_ZOOM_GLOBAL_TESTS"] == "1"))
struct MeetingLiveLayoutZoomTests {
    private func atZoom(_ step: TranscriberZoomStep, _ body: () async throws -> Void) async rethrows {
        TranscriberTheme.zoom.set(step)
        UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
        defer {
            TranscriberTheme.zoom.set(.percent100)
            UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
        }
        try await body()
    }

    @Test("the zoomed live page keeps every part in its pane", arguments: MeetingPageWindowCase.zoomed)
    func liveStaysInItsPanes(_ window: MeetingPageWindowCase) async throws {
        try await atZoom(window.zoom) { try await expectLivePageStaysInItsPanes(window, paused: false) }
    }

    /// No one row holds the bar here, so it takes two lines and loses no control.
    @Test("the smallest window keeps Mark, Pause, Stop and the running time whole", arguments: [
        MeetingPageWindowCase(width: 520, height: 600, zoom: .percent150),
        MeetingPageWindowCase(width: 520, height: 600, zoom: .percent200),
    ])
    func narrowRecordingBarKeepsItsControls(_ window: MeetingPageWindowCase) async throws {
        try await atZoom(window.zoom) {
            let (page, support) = try await HostedMeetingPage.make(window, recording: true)
            defer {
                page.close()
                try? FileManager.default.removeItem(at: support)
            }
            let mark = try #require(page.button("Mark"))
            let pause = try #require(page.button("Pause") ?? page.button("Pause recording"))
            let stop = try #require(page.button("Stop") ?? page.button("Stop recording"))
            let time = try #require(page.text("1:21:09"))
            for part in [mark, pause, stop, time] {
                #expect(part.minX >= -0.5 && part.maxX <= page.size.width + 0.5,
                        "\(part) leaves the page of \(page.size.width)")
            }
            #expect(mark.maxX <= pause.minX && pause.maxX <= stop.minX)
            #expect(time.maxY <= stop.minY + 0.5, "the time stands on the line above the controls")
        }
    }

    /// The row was 102 points high here and 72 on a short page.
    @Test("the recording row stays low at 150 percent, on one line and on two")
    func recordingRowHeightsAtZoom() async throws {
        try await atZoom(.percent150) {
            func height(isShort: Bool, width: CGFloat) -> CGFloat {
                let bar = TranscriberRecordingBar(elapsed: "1:21:09", captureMode: "Live meeting",
                    captureSections: [TranscriberActionSection(id: "mode", actions: [TranscriberAction(id: "mode", title: "Mode", symbol: "mic") {}])],
                    isShort: isShort, onMark: {}, onTogglePause: {}, onStop: {})
                return NSHostingController(rootView: bar.frame(width: width))
                    .sizeThatFits(in: NSSize(width: width, height: 2_000)).height
            }
            #expect(height(isShort: false, width: 1_300) <= 67)
            #expect(height(isShort: true, width: 1_300) <= 55)
            #expect(height(isShort: false, width: 450) <= 95)
        }
    }

    @Test("the zoomed finished transcript tab stays in its column", arguments: MeetingPageWindowCase.zoomed)
    func finishedTranscriptStaysInItsColumn(_ window: MeetingPageWindowCase) async throws {
        try await atZoom(window.zoom) { try await expectFinishedTranscriptStaysInItsColumn(window) }
    }

    @Test("the zoomed finished page keeps its notes toolbar in its column", arguments: MeetingPageWindowCase.zoomed)
    func finishedToolbarStaysInItsColumn(_ window: MeetingPageWindowCase) async throws {
        try await atZoom(window.zoom) { try await expectFinishedPageToolbarStaysInItsColumn(window) }
    }
}
