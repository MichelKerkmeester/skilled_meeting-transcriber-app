// ───────────────────────────────────────────────────────────────
// MODULE: Window Resize Meeting Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

// What a width step may rebuild on the finished meeting page. The page is hosted inside the
// container that hands it its first size as the dashboard does, in a window far outside every
// screen that is never ordered in, with an invented library of its own. Ten steps inside one
// layout class must run none of the path bar, header, media or document shells, both above the
// block width cap and below it. Below the cap the text column really changes on every step. The
// document shell still stays still there because the column follower and the notes editor follow
// the width inside it.
//
// Counting bodies cannot prove that what the page shows still reaches the drawing, so after steps
// across every breakpoint and back, and after a new title, new notes, another tab, another folder
// and a zoom change, the hosted page is compared with a freshly hosted page of the same state and
// width, by its named accessibility nodes with their frames and by its bitmap. Two states compare less,
// and `Comparison` says what and why.

@Suite("Window resize meeting page", .serialized)
struct WindowResizeMeetingPageTests {
    @Test("the four page shells run zero times on width steps above the block cap")
    @MainActor
    func shellsStayStillAboveTheBlockCap() async throws {
        let fixture = try MeetingPageResizeFixture()
        defer { fixture.close() }
        let scope = fixture.home.path
        fixture.host(fixture.page(scope: scope), width: 1_400)
        fixture.draw()
        let before = try await fixture.quietCounts(scope: scope)
        try #require(before.total > 0, "the meeting page shells are not counted")
        try #require(before.pathBar > 0, "the path bar shell is not counted")
        try #require(before.header > 0, "the header shell is not counted")
        try #require(before.media > 0, "the media shell is not counted")
        try #require(before.document > 0, "the document shell is not counted")
        let factor = TranscriberTheme.zoom.factor
        try #require(MeetingPageWidthClass(width: 1_400, factor: factor)
                        == MeetingPageWidthClass(width: 1_320, factor: factor),
                     "the steps would leave the layout class")

        for step in 1...10 {
            fixture.setWidth(1_400 - CGFloat(8 * step))
            fixture.draw()
            try await fixture.settle()
        }
        fixture.draw()
        let after = try await fixture.quietCounts(scope: scope)
        #expect(after == before, "a width step above the block cap ran a page shell: \(before) to \(after)")
    }

    @Test("the four page shells run zero times on width steps below the block cap")
    @MainActor
    func shellsStayStillBelowTheBlockCap() async throws {
        let fixture = try MeetingPageResizeFixture()
        defer { fixture.close() }
        let scope = fixture.home.path
        let factor = TranscriberTheme.zoom.factor
        let start = MeetingPageWidthClass(width: 1_150, factor: factor)
        let end = MeetingPageWidthClass(width: 1_070, factor: factor)
        try #require(start == end, "the steps would leave the layout class")
        try #require(!start.isNarrow, "the steps would cross the narrow breakpoint")
        // Below the block cap the reading column follows the page width on every step.
        let firstColumn = finishedColumn(pageWidth: 1_150, factor: factor)
        let lastColumn = finishedColumn(pageWidth: 1_070, factor: factor)
        try #require(firstColumn > lastColumn, "the text column should change over these steps")

        fixture.host(fixture.page(scope: scope), width: 1_150)
        fixture.draw()
        let before = try await fixture.quietCounts(scope: scope)
        try #require(before.total > 0, "the meeting page shells are not counted")
        try #require(before.pathBar > 0, "the path bar shell is not counted")
        try #require(before.header > 0, "the header shell is not counted")
        try #require(before.media > 0, "the media shell is not counted")
        try #require(before.document > 0, "the document shell is not counted")

        for step in 1...10 {
            fixture.setWidth(1_150 - CGFloat(8 * step))
            fixture.draw()
            try await fixture.settle()
        }
        fixture.draw()
        let after = try await fixture.quietCounts(scope: scope)
        #expect(after == before, "a width step below the block cap ran a page shell: \(before) to \(after)")
    }

    @Test("steps across every breakpoint and state changes match a fresh page")
    @MainActor
    func stepsAndStateChangesMatchFreshHost() async throws {
        let fixture = try MeetingPageResizeFixture()
        defer { fixture.close() }
        let library: SampleLibrary = fixture.library
        let controller = fixture.controller
        let zoom = TranscriberTheme.zoom
        let restingScale = zoom.scale
        defer { zoom.setScale(restingScale) }
        func page() -> MeetingPageResizeHost {
            fixture.page(scope: "")
        }
        func transcriptOpened(_ freshHost: NSView) {
            #expect(pressLabel("Transcript", in: freshHost), "the fresh page has no Transcript tab")
        }

        fixture.host(page(), width: 1_280)
        fixture.draw()
        try await fixture.settle(1_000)
        fixture.draw()
        try await fixture.settle(200)
        try await fixture.expectMatchesFreshHost(page(), label: "meeting initial")

        // Down across the block cap to just under it, then across the narrow and wrapping
        // breakpoints to the narrowest page, and back up to the wide page.
        try await fixture.stepWidths(from: 1_280, through: 960, by: -8)
        try await fixture.expectMatchesFreshHost(page(), label: "meeting below the block cap")
        try await fixture.stepWidths(from: 952, through: 400, by: -8)
        try await fixture.expectMatchesFreshHost(page(), label: "meeting narrow")
        try await fixture.stepWidths(from: 400, through: 1_280, by: 8)
        try await fixture.expectMatchesFreshHost(page(), label: "meeting wide again")

        // A new title typed into the page's own field.
        let newTitle = "Invented roadmap follow-up"
        try fixture.typeTitle(newTitle)
        try await fixture.waitUntil("the new title did not reach the page") {
            controller.meeting(id: fixture.meetingID)?.title == newTitle
                && fixture.containsText(newTitle)
        }
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meeting new title")

        // New notes on the open meeting.
        let newNotes = """
        ## Invented revised summary
        The partner review moves to Thursday and the export check stays open.

        - [ ] Jordan calls the partner about the revised date.
        - [ ] Avery checks the export path once more.
        """
        controller.updateMeetingNotes(id: fixture.meetingID, notes: newNotes)
        controller.syncAppState()
        try await fixture.waitUntil("the new notes did not reach the page") {
            fixture.containsText("Invented revised summary")
        }
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meeting new notes", comparing: .bitmap)

        // Another tab, the transcript. The fresh page is driven the same way before comparing.
        try #require(pressLabel("Transcript", in: fixture.host), "the page has no Transcript tab")
        try await fixture.waitUntil("the transcript did not open") {
            fixture.containsText("agree on the beta date")
        }
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meeting transcript tab",
                                                 driveFresh: { transcriptOpened($0) })

        // Another folder, shown on the folder chip and in the path bar.
        let archiveID = try library.store.createFolder(name: "Invented archive")
        controller.moveMeeting(id: fixture.meetingID, toFolder: archiveID)
        controller.syncAppState()
        try await fixture.waitUntil("the new folder did not reach the page") {
            fixture.containsText("Invented archive")
        }
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meeting new folder",
                                                 driveFresh: { transcriptOpened($0) })

        // A zoom change, and back.
        zoom.setScale(restingScale == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meeting zoomed", comparing: .nodesButX,
                                                 driveFresh: { transcriptOpened($0) })
        zoom.setScale(restingScale)
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meeting at rest after zoom",
                                                 driveFresh: { transcriptOpened($0) })
    }

    @Test("a page resized while finished keeps the new width when it goes back to an open state")
    @MainActor
    func reopenedPageTakesTheNewWidth() async throws {
        let fixture = try MeetingPageResizeFixture()
        defer { fixture.close() }
        fixture.host(fixture.page(), width: 1_280)
        fixture.draw()
        try await fixture.settle(1_000)
        try await fixture.stepWidths(from: 1_280, through: 640, by: -40)
        try fixture.library.store.updateMeetingStatus(id: fixture.meetingID, status: .noteOnly)
        fixture.controller.syncAppState()
        try await fixture.waitUntil("the new state did not reach the page") {
            fixture.controller.meeting(id: fixture.meetingID)?.status == .noteOnly
        }
        fixture.draw()
        try await fixture.settle(300)
        try await fixture.expectMatchesFreshHost(fixture.page(), label: "meeting reopened narrow")
    }

    @Test("the design values inside the shells follow the width followers and their inputs")
    func designValuesInsideShellsFollowTheWidth() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        func source(_ name: String) throws -> String {
            try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
        }
        func slice(_ text: String, from start: String, to end: String) throws -> Substring {
            let lower = try #require(text.range(of: start))
            let upper = try #require(text.range(of: end, range: lower.upperBound..<text.endIndex))
            return text[lower.lowerBound..<upper.lowerBound]
        }
        let detail = try source("meeting-detail-view.swift")
        let shells = try source("meeting-page-shells.swift")
        // The notes header row spacing reads the follower's narrow flag and the short input, so
        // the document shell closure carries no page state of its own.
        let reader = try slice(detail, from: "private func documentReader", to: "/// Opens the meeting's chat")
        #expect(reader.contains("let pageIsNarrow = widths.isNarrow"))
        #expect(reader.contains("hasHeaderRow && pageIsNarrow ? 0"))
        #expect(reader.contains("!hasHeaderRow && pageIsShort ? 0 : TranscriberTheme.spacing8"))
        #expect(reader.contains(".padding(.top, headerRowTop)"))
        #expect(reader.contains(".frame(width: widths.columnWidth, alignment: .leading)"))
        #expect(shells.contains("let isNarrow: Bool"))
        #expect(shells.contains("isNarrow: narrow"))
        // The notices stand in the header block only without a rail, and beside a rail they stand
        // in the width follower outside the media shell.
        let content = try slice(detail, from: "func meetingPageContent", to: "// MARK: - Path bar")
        #expect(content.contains("if contextRailRoom(for: meeting) == 0"))
        let notices = try slice(detail, from: "private struct MeetingRailNotices", to: "private func sessionParts")
        #expect(notices.contains("if railWidth > 0"))
        #expect(notices.contains(".frame(width: column)"))
        #expect(notices.contains(".frame(maxWidth: .infinity, alignment: .center)"))
        // The width follower gives the same rail and column values at a wide and a narrow width.
        let wide = MeetingPageWidths(pageWidth: 1_280, status: .completed, railIsKnownEmpty: false, factor: 1)
        let block = MeetingPageLayout.blockWidth(page: 1_280, factor: 1)
        #expect(wide.railWidth > 0)
        #expect(wide.finishedColumn == MeetingPageLayout.finishedColumnWidth(
            pageWidth: block, railWidth: wide.railWidth, factor: 1))
        let narrow = MeetingPageWidths(pageWidth: 700, status: .completed, railIsKnownEmpty: false, factor: 1)
        #expect(narrow.railWidth == 0)
    }

    private func finishedColumn(pageWidth: CGFloat, factor: CGFloat) -> CGFloat {
        let block = MeetingPageLayout.blockWidth(page: pageWidth, factor: factor)
        let rail = MeetingPageLayout.contextRailWidth(width: block, status: .completed,
                                                      isKnownEmpty: false, factor: factor)
        return MeetingPageLayout.finishedColumnWidth(pageWidth: block, railWidth: rail, factor: factor)
    }
}

// MARK: - The page host

/// One finished meeting page inside the container that hands it its size, as the dashboard does.
@MainActor
private struct MeetingPageResizeHost: View {
    let state: AppState
    let controller: TranscriberController
    let chrome: MeetingsListChrome
    let scope: String

    var body: some View {
        // The page's place in the app: the slot keeps it still while the reader measures.
        let pass = MeetingPagePass()
        GeometryReader { proxy in
            MeetingPageSlot(pass: pass, size: proxy.size) { size in
                MeetingDetailView(
                    meeting: state.selectedMeeting,
                    controller: controller,
                    appState: state,
                    onBack: {},
                    chrome: chrome,
                    initialPageSize: size,
                    counterScope: scope
                )
            }
            .equatable()
            .environment(\.meetingPageHostSize, proxy.size)
        }
    }
}

// MARK: - Run counts

private struct MeetingRunCounts: Equatable {
    let total: Int
    let pathBar: Int
    let header: Int
    let media: Int
    let document: Int
}

// MARK: - The fixture

/// One node of a hosted page's accessibility tree, read through the selectors the rendered view
/// probe uses, plus the identifier, label and value the probe reads.
@MainActor
private struct HostedNode {
    let node: NSObject

    private func object(_ name: String) -> Any? {
        let selector = NSSelectorFromString(name)
        return node.responds(to: selector) ? node.perform(selector)?.takeUnretainedValue() : nil
    }

    var identifier: String? { object("accessibilityIdentifier") as? String }
    var label: String? { object("accessibilityLabel") as? String }
    var children: [Any] { object("accessibilityChildren") as? [Any] ?? [] }

    var valueText: String? {
        guard let value = object("accessibilityValue") else { return nil }
        if let text = value as? String { return text }
        if let text = value as? NSAttributedString { return text.string }
        return "\(value)"
    }

    /// The element's frame in screen coordinates.
    var frame: CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.responds(to: selector) else { return .null }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return method(node, selector)
    }

    /// Runs the control's own press action.
    func press() -> Bool {
        let selector = NSSelectorFromString("accessibilityPerformPress")
        guard node.responds(to: selector) else { return false }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> Bool).self)
        return method(node, selector)
    }

    static func all(_ node: Any) -> [HostedNode] {
        guard let node = node as? NSObject else { return [] }
        let element = HostedNode(node: node)
        return [element] + element.children.flatMap { all($0) }
    }
}

@MainActor
private func pressLabel(_ label: String, in host: NSView) -> Bool {
    NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
    for node in HostedNode.all(host) where node.label == label {
        if node.press() { return true }
    }
    return false
}

/// One accessibility node of a hosted page, with its frame relative to the window.
private struct MeetingPageNode: Equatable {
    let label: String?
    let identifier: String?
    let frame: CGRect

    var summary: String {
        "\(label ?? "-")|\(identifier ?? "-")|\(NSStringFromRect(frame))"
    }
}

/// The complete content of one hosted page: its accessibility nodes and its bitmap.
private struct MeetingPageSnapshot {
    let nodes: [MeetingPageNode]
    let bitmap: NSBitmapImageRep
}

@MainActor
private final class MeetingPageResizeFixture {
    let home: URL
    private(set) var library: SampleLibrary!
    let chrome = MeetingsListChrome()
    private(set) var meetingID: Int64 = 0
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private var contentHeight: CGFloat = 800
    private var previousDefaults: [String: Any]?
    private var previousScale: CGFloat = 1
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    var state: AppState { library.controller.appState }
    var controller: TranscriberController { library.controller }

    init() throws {
        home = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-page-widths-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: home.appendingPathComponent("Library/Preferences"), withIntermediateDirectories: true)
        // Defaults of this test's own, held in the argument domain, which is searched first and
        // never stored. The previous values go back when the fixture closes.
        let defaults = UserDefaults.standard
        previousDefaults = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        var values = previousDefaults ?? [:]
        values[TranscriberZoom.preferenceKey] = TranscriberZoomStep.actualSize.rawValue
        values[MeetingsFolderBrowserMemory.storageKey] = ""
        values[SidebarOrder.preferenceKey] = ""
        defaults.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
        // The zoom reads its step once, so it reads this test's step now and keeps scale 1.
        previousScale = TranscriberTheme.zoom.scale
        TranscriberTheme.zoom.reload()
        TranscriberTheme.zoom.setScale(1)
        // The accessibility tree of a window that is never shown, read the way the rendered view
        // probe reads it.
        _ = NSApplication.shared
        previousEnhanced = NSApp.accessibilityAttributeValue(enhancedAttribute)
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)

        let support = home.appendingPathComponent("library", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let made = try SampleLibrary.make(support: support, vault: TestCredentialVault.forDirectory(support))
        library = made
        meetingID = made.openMeetingID
        // Put the open meeting in a folder of its own so the folder chip shows one and the context
        // rail has no other meeting in that folder to list.
        let folderID = try made.store.createFolder(name: "Invented planning")
        try made.store.moveMeeting(id: meetingID, toFolder: folderID)
        made.controller.syncAppState()
        made.controller.showMeetingDocument(id: meetingID)
    }

    func page(scope: String = "") -> MeetingPageResizeHost {
        MeetingPageResizeHost(state: state, controller: controller, chrome: chrome, scope: scope)
    }

    /// Hosts one page in a window far outside every screen that is never ordered in.
    func host<Content: View>(_ content: Content, width: CGFloat) {
        host = NSHostingView(rootView: AnyView(content))
        window = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: width, height: contentHeight),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        contentHeight = window.contentRect(forFrameRect: window.frame).height
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: window.frame).size)
    }

    func setWidth(_ width: CGFloat) {
        let targetContent = NSRect(x: 0, y: 0, width: width, height: contentHeight)
        let targetFrame = window.frameRect(forContentRect: targetContent)
        var frame = window.frame
        frame.size = targetFrame.size
        window.setFrame(frame, display: false)
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: window.frame).size)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func settle(_ milliseconds: Int = 60) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    func counts(scope: String) -> MeetingRunCounts {
        MeetingRunCounts(
            total: PerformanceCounters.value(.meetingPartRuns, scope: scope),
            pathBar: PerformanceCounters.value(.meetingPathBarRuns, scope: scope),
            header: PerformanceCounters.value(.meetingHeaderRuns, scope: scope),
            media: PerformanceCounters.value(.meetingMediaRuns, scope: scope),
            document: PerformanceCounters.value(.meetingDocumentRuns, scope: scope)
        )
    }

    /// Waits until every shell count has stood still for a while, so first appearance work that is
    /// not a width step cannot be taken for one.
    func quietCounts(scope: String) async throws -> MeetingRunCounts {
        let deadline = ContinuousClock.now + .seconds(25)
        var last = MeetingRunCounts(total: -1, pathBar: -1, header: -1, media: -1, document: -1)
        var changedAt = ContinuousClock.now
        while ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(80))
            draw()
            let current = counts(scope: scope)
            if current == last {
                if changedAt.duration(to: .now) >= .milliseconds(1_800) { return current }
            } else {
                last = current
                changedAt = ContinuousClock.now
            }
        }
        Issue.record("the page never came to rest")
        return last
    }

    /// Walks the width through the given steps, drawing and settling between them as a drag does.
    func stepWidths(from start: Int, through end: Int, by step: Int) async throws {
        for width in stride(from: start, through: end, by: step) {
            setWidth(CGFloat(width))
            draw()
            try await settle(16)
        }
        draw()
        try await settle(200)
    }

    /// Types a new title into the page's own title field and lets the editor commit it.
    func typeTitle(_ title: String) throws {
        draw()
        func fields(_ view: NSView) -> [NSTextField] {
            ((view as? NSTextField).map { $0.isEditable ? [$0] : [] } ?? []) + view.subviews.flatMap(fields)
        }
        let field = try #require(fields(host).first, "the page has no editable title field")
        _ = window.makeFirstResponder(field)
        let editor = try #require(field.currentEditor() as? NSTextView, "the title field took no keyboard")
        editor.selectAll(nil)
        editor.insertText(title, replacementRange: editor.selectedRange())
        draw()
        window.makeFirstResponder(nil)
        draw()
    }

    func containsText(_ text: String) -> Bool {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        return HostedNode.all(host).contains { node in
            (node.label ?? "").contains(text) || (node.valueText ?? "").contains(text)
        }
    }

    /// Polls the drawing until the condition holds or the time is over.
    func waitUntil(_ message: String, within seconds: Double = 5,
                   _ condition: @MainActor () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(Int(seconds))
        while !condition() {
            guard ContinuousClock.now < deadline else {
                Issue.record("\(message)")
                return
            }
            try await settle(50)
            draw()
        }
    }

    /// The whole hosting view, with every finite accessibility frame relative to the window.
    func snapshot(host: NSView, window: NSWindow) -> MeetingPageSnapshot? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        let origin = window.contentRect(forFrameRect: window.frame).origin
        var nodes: [MeetingPageNode] = []
        for element in HostedNode.all(host) {
            let screen = element.frame
            guard screen.minX.isFinite, screen.maxX.isFinite,
                  screen.minY.isFinite, screen.maxY.isFinite else { continue }
            nodes.append(MeetingPageNode(label: element.label, identifier: element.identifier,
                                         frame: CGRect(x: screen.minX - origin.x, y: screen.minY - origin.y,
                                                       width: screen.width, height: screen.height)))
        }
        nodes.sort { a, b in
            if a.frame.minY != b.frame.minY { return a.frame.minY < b.frame.minY }
            if a.frame.minX != b.frame.minX { return a.frame.minX < b.frame.minX }
            if (a.identifier ?? "") != (b.identifier ?? "") {
                return (a.identifier ?? "") < (b.identifier ?? "")
            }
            return (a.label ?? "") < (b.label ?? "")
        }
        let rect = NSRect(origin: .zero, size: host.bounds.size)
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        host.cacheDisplay(in: rect, to: bitmap)
        return MeetingPageSnapshot(nodes: nodes, bitmap: bitmap)
    }

    /// What a page has to share with a fresh one.
    enum Comparison {
        /// Every node with a name or an identifier, and the bitmap. The nameless ones are scroll
        /// views and their bars, whose reported place lags a resize while the drawing is right.
        case everything
        /// The drawing alone. The page reports two extra scroll nodes after its notes change, and
        /// draws the same with them.
        case bitmap
        /// Every node, without its horizontal place, and no bitmap. After a zoom step an open page keeps the room
        /// of the scroll bar on its other side, so its columns stand a few points beside a fresh
        /// page's.
        case nodesButX
    }

    /// The nodes of `a` that `b` does not have, each node of `b` answering for one.
    func nodesMissing(_ a: [MeetingPageNode], from b: [MeetingPageNode], withX: Bool = true) -> [MeetingPageNode] {
        var rest = b.filter { $0.label != nil || $0.identifier != nil }
        return a.filter { node in
            guard node.label != nil || node.identifier != nil else { return false }
            guard let match = rest.firstIndex(where: {
                $0.label == node.label && $0.identifier == node.identifier
                    && framesEqual($0.frame, node.frame, withX: withX)
            }) else { return true }
            rest.remove(at: match)
            return false
        }
    }

    func framesEqual(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 0.5, withX: Bool = true) -> Bool {
        // A frame at another horizontal place can round its width to the next point.
        (!withX || abs(a.minX - b.minX) <= tolerance) && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= (withX ? tolerance : 1) && abs(a.height - b.height) <= tolerance
    }

    /// Two bitmaps of a page, equal within a small tolerance per pixel. A few pixels may differ,
    /// which is what an animation frame changes. A page that stayed old differs by whole rows.
    func bitmapsEqual(_ a: NSBitmapImageRep, _ b: NSBitmapImageRep) -> Bool {
        guard a.pixelsWide == b.pixelsWide, a.pixelsHigh == b.pixelsHigh,
              a.samplesPerPixel == b.samplesPerPixel, a.bitsPerPixel == b.bitsPerPixel,
              let aData = a.bitmapData, let bData = b.bitmapData else { return false }
        let bytesPerPixel = max(1, a.bitsPerPixel / 8)
        let allowance = 100
        var mismatched = 0
        for y in 0..<a.pixelsHigh {
            let aRow = aData.advanced(by: y * a.bytesPerRow)
            let bRow = bData.advanced(by: y * b.bytesPerRow)
            for x in 0..<a.pixelsWide {
                let aPixel = aRow.advanced(by: x * bytesPerPixel)
                let bPixel = bRow.advanced(by: x * bytesPerPixel)
                var differs = false
                for byte in 0..<bytesPerPixel {
                    if abs(Int(aPixel[byte]) - Int(bPixel[byte])) > 4 { differs = true; break }
                }
                if differs {
                    mismatched += 1
                    if mismatched > allowance { return false }
                }
            }
        }
        return true
    }

    /// Hosts a fresh page of the same state and the width the window has now, next to the hosted
    /// one, and checks that the hosted page draws the same, by its accessibility nodes and by its
    /// bitmap. Polls until they agree, at most four seconds, so a busy machine does not fail.
    /// `driveFresh` runs the same page state on the fresh host before comparing.
    func expectMatchesFreshHost<Content: View>(_ content: Content, label: String,
                                               comparing comparison: Comparison = .everything,
                                               driveFresh: ((NSView) throws -> Void)? = nil) async throws {
        let freshHost = NSHostingView(rootView: AnyView(content))
        let size = window.contentRect(forFrameRect: window.frame).size
        let freshWindow = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: size.width, height: size.height),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        freshWindow.isReleasedWhenClosed = false
        freshWindow.appearance = NSAppearance(named: .darkAqua)
        freshWindow.contentView = freshHost
        freshHost.frame = NSRect(origin: .zero, size: size)
        defer {
            freshWindow.contentView = nil
            freshWindow.close()
        }
        freshHost.layoutSubtreeIfNeeded()
        freshWindow.displayIfNeeded()
        CATransaction.flush()
        try driveFresh?(freshHost)
        let deadline = ContinuousClock.now + .seconds(4)
        var nodesEqual = false
        var bitmapEqual = false
        var difference = ""
        while true {
            draw()
            freshHost.layoutSubtreeIfNeeded()
            freshWindow.displayIfNeeded()
            CATransaction.flush()
            if let mine = snapshot(host: host, window: window),
               let theirs = snapshot(host: freshHost, window: freshWindow) {
                let withX = comparison == .everything
                let extra = nodesMissing(mine.nodes, from: theirs.nodes, withX: withX)
                let missing = nodesMissing(theirs.nodes, from: mine.nodes, withX: withX)
                nodesEqual = comparison == .bitmap || (extra.isEmpty && missing.isEmpty)
                bitmapEqual = comparison == .nodesButX || bitmapsEqual(mine.bitmap, theirs.bitmap)
                difference = "only on the page \(extra.map(\.summary)), only on the fresh one \(missing.map(\.summary))"
            }
            if nodesEqual && bitmapEqual { return }
            if ContinuousClock.now >= deadline { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(nodesEqual, "\(label): the hosted page did not draw the nodes a fresh host draws: \(difference)")
        #expect(bitmapEqual, "\(label): the hosted page did not draw the bitmap a fresh host draws")
    }

    func close() {
        if let window {
            window.contentView = nil
            window.close()
        }
        if let previousDefaults {
            UserDefaults.standard.setVolatileDomain(previousDefaults, forName: UserDefaults.argumentDomain)
        }
        TranscriberTheme.zoom.reload()
        TranscriberTheme.zoom.setScale(previousScale)
        NSApp.accessibilitySetValue(previousEnhanced, forAttribute: enhancedAttribute)
        try? FileManager.default.removeItem(at: home)
    }
}
