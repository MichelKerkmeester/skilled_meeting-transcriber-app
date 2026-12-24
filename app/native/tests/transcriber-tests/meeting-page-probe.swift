// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Page Probe
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Hosts the whole meeting page over an invented library, so a test finds a part where the reader
// finds it and not only in the helper behind it.
import AppKit
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
struct MeetingPageProbe {
    let library: SampleLibrary
    let meetingID: Int64
    let chrome: MeetingsListChrome
    private let size: PageSize
    private let probe: RenderedViewProbe<AnyView>

    /// The page's height, which a test changes as a resized window does.
    @Observable
    final class PageSize {
        var height: CGFloat
        init(height: CGFloat) { self.height = height }
    }

    /// Reads the record from the app state on every draw, as the dashboard does.
    private struct Page: View {
        let library: SampleLibrary
        let meetingID: Int64
        let chrome: MeetingsListChrome
        let width: CGFloat
        let size: PageSize

        var body: some View {
            Group {
                if let record = library.controller.appState.selectedMeetingRecord {
                    MeetingDetailView(meeting: record, controller: library.controller, appState: library.controller.appState,
                                      onBack: {}, chrome: chrome)
                }
            }
            .frame(width: width, height: size.height, alignment: .topLeading)
        }
    }

    /// `width` and `height` are the page's own size in points as drawn. A test that changes a
    /// remembered choice passes `choices`, so it never writes into the run's own defaults.
    static func make(width: CGFloat = 1_225, height: CGFloat = 790, recording: Bool = false,
                     choices: UserDefaults = .standard,
                     meeting pick: @MainActor (SampleLibrary) -> Int64 = { $0.openMeetingID },
                     prepare: @MainActor (SampleLibrary, Int64) async throws -> Void = { _, _ in }) async throws -> MeetingPageProbe {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-page-probe-\(UUID().uuidString)", isDirectory: true)
        let library = try SampleLibrary.make(support: support, vault: TestCredentialVault.forDirectory(support))
        let id = pick(library)
        let appState = library.controller.appState
        if recording { try library.store.updateMeetingStatus(id: id, status: .recording) }
        try await prepare(library, id)
        appState.selectedMeetingID = id
        library.controller.syncAppState()
        // The sync clears the live state while no capture runs, so it is set afterwards.
        if recording {
            appState.isMeetingRecording = true
            appState.activeMeetingCaptureID = id
            appState.activeMeetingCaptureMode = .call
            appState.liveMeetingTranscriptOwnerID = id
        }
        let chrome = MeetingsListChrome()
        let size = PageSize(height: height)
        let page = AnyView(Page(library: library, meetingID: id, chrome: chrome, width: width, size: size)
            .environment(\.meetingRecordingElapsedText, recording ? "1:21:09" : nil)
            .defaultAppStorage(choices))
        let probe = RenderedViewProbe(page, width: width, height: height)
        await probe.settle(20)
        return MeetingPageProbe(library: library, meetingID: id, chrome: chrome, size: size, probe: probe)
    }

    func setHeight(_ height: CGFloat) async {
        size.height = height
        await probe.settle(20)
    }

    /// The scroll view of the whole page.
    var pageScroll: NSScrollView? {
        probe.scrollViews.first { $0.identifier == MeetingPageScroll.identifier }
    }

    /// The scroll views of the page's parts that are on screen.
    var innerScrolls: [NSScrollView] {
        guard let page = pageScroll else { return [] }
        return probe.scrollViews.filter { $0 !== page && $0.isDescendant(of: page) && $0.frame.height > 1 }
    }

    var record: MeetingRecord? { library.controller.meeting(id: meetingID) }

    func has(_ text: String) -> Bool { probe.strings.contains { $0.contains(text) } }

    /// Whether some element says exactly these words, as its label or its value.
    func says(_ text: String) -> Bool { probe.strings.contains { $0 == text } }

    func control(_ label: String) -> RenderedAccessibilityNode? {
        probe.nodes.first { $0.label == label && $0.role != "AXStaticText" }
    }

    /// A page action is spoken by its title, so this finds one by what its help says it does.
    func action(_ help: String) -> RenderedAccessibilityNode? {
        probe.nodes.first { $0.help == help && $0.role == "AXButton" }
    }

    /// Everything on the page that is more than plain text.
    var controls: [RenderedAccessibilityNode] { probe.nodes.filter { $0.role != "AXStaticText" } }

    /// How many controls carry this label, for a part that may stand on the page once.
    func controlCount(_ label: String) -> Int {
        probe.nodes.filter { $0.label == label && $0.role != "AXStaticText" }.count
    }

    /// How many elements say exactly these words, as their label or as their value.
    func textCount(_ text: String) -> Int {
        probe.nodes.filter { $0.text.contains(text) }.count
    }

    /// The place of the first element that says exactly these words, plain text included.
    func textFrame(_ text: String) -> CGRect? { probe.nodes.first { $0.text.contains(text) }.flatMap { frame($0) } }

    /// Scrolls every part of the page that holds more than it shows to where the wheel would stop,
    /// which counts the room a scroll view keeps under its document.
    func scrollToEnd() async throws {
        func find(_ view: NSView) -> [NSScrollView] {
            ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(find)
        }
        let scrolling = (probe.window.contentView.map(find) ?? []).filter { MeetingPageScroll.canScroll($0) }
        try #require(!scrolling.isEmpty, "nothing on the page scrolls")
        for scroll in scrolling { MeetingPageScroll.scrollToEnd(scroll) }
        await probe.settle()
    }

    /// Presses the control with this label and lets the page answer.
    func press(_ label: String) async throws {
        let node = try #require(control(label), "no control named \(label)")
        #expect(node.press(), "\(label) did not take the press")
        await probe.settle()
    }

    /// A control's place from the page's top leading corner.
    func frame(_ label: String) -> CGRect? { control(label).flatMap { frame($0) } }

    func frame(_ found: RenderedAccessibilityNode) -> CGRect? {
        let node = found.node
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.responds(to: selector) else { return nil }
        let read = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> NSRect).self)
        let local = probe.window.convertFromScreen(read(node, selector))
        return CGRect(x: local.minX, y: probe.window.frame.height - local.maxY, width: local.width, height: local.height)
    }

    /// The text view of the notes editor.
    var editor: NSTextView? {
        func find(_ view: NSView) -> NSTextView? {
            if let text = view as? NSTextView, !text.isFieldEditor, text.isEditable { return text }
            return view.subviews.lazy.compactMap(find).first
        }
        return probe.window.contentView.flatMap(find)
    }

    /// What the sheet over the page says.
    var sheetText: [String] {
        guard let contentView = probe.window.attachedSheet?.contentView else { return [] }
        contentView.layoutSubtreeIfNeeded()
        return renderedText(contentView)
    }

    /// Orders the probe window on screen, since a sheet only presents on a visible window and the
    /// page's first tasks only run once it appears. The window stays outside every display.
    func show() async {
        probe.window.setFrameOrigin(NSPoint(x: -10_000, y: -10_000))
        probe.window.makeKeyAndOrderFront(nil)
        await probe.settle(20)
    }

    /// Waits for the page to offer a control with this label, up to the deadline.
    func waitForControl(_ label: String, within seconds: Double = 5) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while control(label) == nil, Date() < deadline {
            await probe.settle(1)
        }
        return control(label) != nil
    }

    /// Waits for the sheet over the page to hold text that satisfies `check`.
    func waitForSheet(where check: ([String]) -> Bool, within seconds: Double = 5) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            if check(sheetText) { return true }
            await probe.settle(1)
        }
        return check(sheetText)
    }

    func settle(_ rounds: Int = 8) async { await probe.settle(rounds) }

    func close() {
        probe.close()
        try? FileManager.default.removeItem(at: library.support)
    }
}
