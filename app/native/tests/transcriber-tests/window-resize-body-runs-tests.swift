// ───────────────────────────────────────────────────────────────
// MODULE: Window Resize Body Runs Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

// What a width step may rebuild. The dashboard is hosted over an invented library in a window far
// outside every screen that is never ordered in, the way the resize measuring suite hosts it,
// with a store, a home and defaults of this test's own. Ten steps inside one layout class must
// run neither the sidebar body nor the chat body on the Dictations page, where the composer is
// mounted but folded away at height zero.
//
// What the sidebar shows must still reach the drawing, and counting bodies cannot prove it:
// SwiftUI follows what a content closure reads in that closure's own scope, so the rows redraw
// without a run of the outer body. After each change the hosted sidebar column is compared with
// a freshly hosted dashboard of the same state and size, by its accessibility nodes and by its
// bitmap, so a sidebar that stayed old fails the check. A zoom change must still run the chat
// body, because the chat reads the zoom directly, and the unfolded composer must draw where a
// fresh host of the same width draws it.

@Suite("Window resize body runs", .serialized)
struct WindowResizeBodyRunsTests {
    @Test("width steps rebuild neither the sidebar nor the folded chat")
    @MainActor
    func widthStepsRebuildNeither() async throws {
        let fixture = try ResizeBodyFixture()
        defer { fixture.close() }
        try fixture.prepare()

        // The widths stay in one layout class, the regular one, and wide enough that the detail
        // column keeps the composer at its capped width, so no step changes anything either body
        // draws. The floor is the composer cap plus the inline sidebar and its hairline.
        let factor = TranscriberTheme.zoom.factor
        let columnFloor = ChatPopoverMetrics.live.messageColumnMaximumWidth
            + DashboardWindowLayout.inlineWidth(for: .inline) + TranscriberTheme.hairline
        let firstWidth = (columnFloor + 10 * 8 + 40).rounded(.up)
        try #require(firstWidth >= DashboardWindowLayout.sidebarOverlayBreakpoint * factor,
                     "the steps would leave the regular layout class")
        let chrome = MeetingsListChrome()
        fixture.hostDashboard(width: firstWidth, chrome: chrome, opensChat: false)
        // The Dictations page, where the composer is mounted but folded away at height zero.
        fixture.state.meetingsNavigationState = .browser
        fixture.state.selectedTab = .dictations
        fixture.draw()
        try await fixture.settle(1_000)
        fixture.draw()

        let sidebarBefore = PerformanceCounters.value(.sidebarBodyRuns)
        let chatBefore = PerformanceCounters.value(.chatBodyRuns)
        // A release build counts nothing and a wrong name would pass every limit below.
        try #require(sidebarBefore > 0, "the sidebar body is not counted")
        try #require(chatBefore > 0, "the chat body is not counted")

        // Ten steps of 8 points inside the one layout class.
        for step in 1...10 {
            fixture.setWidth(firstWidth - CGFloat(8 * step))
            fixture.draw()
            try await fixture.settle()
        }
        fixture.draw()
        try await fixture.settle(200)
        #expect(PerformanceCounters.value(.sidebarBodyRuns) == sidebarBefore,
                "a width step ran the sidebar body")
        #expect(PerformanceCounters.value(.chatBodyRuns) == chatBefore,
                "a width step ran the folded chat body")

        // What the sidebar shows must still reach the drawing. Each proof hosts a fresh dashboard
        // of the same state and size next to the hosted one and compares the sidebar column, so
        // a hosted sidebar that stayed old differs from the fresh one and fails.

        // A new folder in appState, whose name must appear in the hosted tree.
        fixture.state.folders.append(MeetingFolder(id: 9_001, name: "Invented later folder",
                                                   parentID: nil, createdAt: "2026-01-01"))
        try await fixture.expectSidebarMatchesFreshHost()
        try #require(fixture.sidebarLabel(containing: "Invented later folder") != nil,
                     "the new folder's name is not in the sidebar's accessibility tree")

        // A folder renamed.
        if let index = fixture.state.folders.firstIndex(where: { $0.id == 9_001 }) {
            fixture.state.folders[index].name = "Invented renamed folder"
        }
        try await fixture.expectSidebarMatchesFreshHost()
        try #require(fixture.sidebarLabel(containing: "Invented renamed folder") != nil,
                     "the renamed folder's name is not in the sidebar's accessibility tree")

        // The selected tab, and back. People keeps the composer mounted and folded.
        fixture.state.selectedTab = .people
        try await fixture.expectSidebarMatchesFreshHost()
        fixture.state.selectedTab = .dictations
        try await fixture.expectSidebarMatchesFreshHost()

        // A count the sidebar shows beside the folder.
        fixture.state.meetingCountsByFolder[9_001] = 2
        try await fixture.expectSidebarMatchesFreshHost()
        try #require(fixture.sidebarLabel(containing: ", 2 meetings") != nil,
                     "the folder's new count is not in the sidebar's accessibility tree")

        // The zoom scale, and back. The chat body still runs on a zoom change, because the chat
        // reads the zoom directly in its own body rather than through a compared description.
        // The counter is read before any fresh host mounts, whose own composer would count too.
        let zoom = TranscriberTheme.zoom
        let restingScale = zoom.scale
        defer { zoom.setScale(restingScale) }
        let chatBeforeZoom = PerformanceCounters.value(.chatBodyRuns)
        zoom.setScale(restingScale == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settle(200)
        #expect(PerformanceCounters.value(.chatBodyRuns) > chatBeforeZoom,
                "a zoom change did not run the chat body")
        try await fixture.expectSidebarMatchesFreshHost()
        zoom.setScale(restingScale)
        try await fixture.expectSidebarMatchesFreshHost()

        // The sidebar folded to the rail, and back.
        DashboardSidebarCommand.perform(fixture.presentation)
        try await fixture.expectSidebarMatchesFreshHost(foldedToRail: true)
        DashboardSidebarCommand.perform(fixture.presentation)
        try await fixture.expectSidebarMatchesFreshHost()

        // The Meetings page with an open meeting. Opening the chat panel unfolds the composer.
        fixture.controller.showMeetingDocument(id: fixture.meetingID)
        fixture.draw()
        try await fixture.settle(500)

        // The open page stays still while the pane around it grows inside one width class.
        // Well inside one class, because the widths above end beside a breakpoint of the page.
        let restingWidth = fixture.window.frame.width
        fixture.setWidth(restingWidth + 60)
        // What the page loads after it opened may describe it once more, so that comes first.
        var settledRuns = -1
        for _ in 0..<40 where settledRuns != PerformanceCounters.value(.meetingPageRuns) {
            settledRuns = PerformanceCounters.value(.meetingPageRuns)
            fixture.setWidth(fixture.window.frame.width + 2)
            fixture.draw()
            try await fixture.settle(150)
        }
        let pageBefore = PerformanceCounters.value(.meetingPageRuns)
        try #require(pageBefore > 0, "the meeting page is not counted")
        let tabsBefore = PerformanceCounters.value(.meetingTabsRuns)
        try #require(tabsBefore > 0, "the row over the document is not counted")
        for _ in 0..<5 {
            fixture.setWidth(fixture.window.frame.width + 8)
            fixture.draw()
            try await fixture.settle()
        }
        #expect(PerformanceCounters.value(.meetingPageRuns) == pageBefore,
                "a width step described the whole meeting page again")
        #expect(PerformanceCounters.value(.meetingTabsRuns) == tabsBefore,
                "a width step described the tabs and actions again")
        fixture.setWidth(restingWidth)
        fixture.draw()
        try await fixture.settle(200)

        chrome.toggleChatPanel()
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()

        // It draws inside the window at the width the window has now. The send button sits at the
        // trailing edge inside the window.
        let send = try #require(fixture.node(identifier: ChatPopoverIdentifiers.send),
                                "the unfolded composer drew no send button")
        let windowMaxX = fixture.window.frame.maxX
        #expect(send.frame.width > 0, "the send button drew no width")
        #expect(send.frame.maxX <= windowMaxX + 1, "the composer draws past the window")
        #expect(send.frame.minY >= fixture.window.frame.minY, "the composer is still folded away")
        #expect(send.frame.maxX >= windowMaxX - 160,
                "the composer does not draw at the window's trailing edge")

        // One more step while shown. The panel keeps its width here, so the body need not run, and
        // the composer still draws inside the window.
        fixture.setWidth(fixture.window.frame.width - 8)
        fixture.draw()
        try await fixture.settle(200)
        fixture.draw()
        let movedSend = try #require(fixture.node(identifier: ChatPopoverIdentifiers.send),
                                     "the shown composer drew no send button after the step")
        #expect(movedSend.frame.maxX <= fixture.window.frame.maxX + 1,
                "the composer draws past the window after the step")

        // Where the trailing edge stands at this width is set by the layout code, not by a fixed
        // step. ChatPopoverMetrics caps the panel inside the visible column that
        // visibleDetailWidth returns, and the detail column never goes below the window minimum,
        // so an 8 point step does not move the edge by a fixed 8 points. The proof compares the
        // drawn place with a freshly hosted dashboard of this width.
        try await fixture.expectSendMatchesFreshHost()

        // Narrow enough that the panel gives up width, step by step as a drag does.
        for _ in 0..<12 {
            fixture.setWidth(fixture.window.frame.width - 24)
            fixture.draw()
            try await fixture.settle(16)
        }
        try await fixture.expectSendMatchesFreshHost()
    }

    @Test("folder navigation adds no root run for its bar")
    @MainActor
    func folderNavigationAddsNoRootRunForBar() async throws {
        let fixture = try ResizeBodyFixture()
        defer { fixture.close() }
        try fixture.prepare()
        fixture.controller.showMeetingsHome()
        let chrome = MeetingsListChrome()
        fixture.hostDashboard(width: 1_400, chrome: chrome)
        fixture.draw()
        try await fixture.settle(1_000)
        fixture.draw()
        try await fixture.settle(200)

        let initialRuns = PerformanceCounters.value(.dashboardBodyRuns)
        try #require(initialRuns > 0, "the dashboard root body is not counted")
        let beforeBar = PerformanceCounters.value(.dashboardBodyRuns)
        chrome.bar = MeetingsActionBarContent(title: "Invented replacement bar")
        fixture.draw()
        try await fixture.settle(200)
        fixture.draw()
        #expect(PerformanceCounters.value(.dashboardBodyRuns) == beforeBar,
                "a bar write ran the dashboard root body")
        #expect(fixture.sidebarLabel(containing: "Invented replacement bar") != nil,
                "the replacement bar did not reach the drawing")

        let folderID = try #require(fixture.state.folders.first?.id)
        // The folder page publishes its bar from onChange and onAppear during this navigation.
        // The root keeps only its layout read of the navigation state, which can describe it once.
        let beforeOpen = PerformanceCounters.value(.dashboardBodyRuns)
        fixture.controller.openFolderBrowser(.folder(folderID))
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try await fixture.settle(200)
        let openRuns = PerformanceCounters.value(.dashboardBodyRuns) - beforeOpen
        #expect(openRuns <= 1, "opening a folder ran the root body \(openRuns) times")
        try await fixture.expectWindowMatchesFreshHost()

        fixture.draw()
        try await fixture.settle(200)
        let beforeBack = PerformanceCounters.value(.dashboardBodyRuns)
        fixture.controller.showMeetingsHome()
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try await fixture.settle(200)
        let backRuns = PerformanceCounters.value(.dashboardBodyRuns) - beforeBack
        #expect(backRuns <= 1, "returning to the list ran the root body \(backRuns) times")
        try await fixture.expectWindowMatchesFreshHost()
    }
}

// MARK: - The fixture

/// One node of a hosted window's accessibility tree, read through the selectors the rendered
/// view probe uses, plus the identifier and the label the probe reads.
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

    /// The element's frame in screen coordinates.
    var frame: CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.responds(to: selector) else { return .null }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return method(node, selector)
    }

    static func all(_ node: Any) -> [HostedNode] {
        guard let node = node as? NSObject else { return [] }
        let element = HostedNode(node: node)
        return [element] + element.children.flatMap { all($0) }
    }
}

/// One accessibility node of the sidebar column, with its frame relative to the window.
private struct SidebarNode: Equatable {
    let label: String?
    let identifier: String?
    let frame: CGRect
}

/// The sidebar column as one host draws it: its accessibility nodes and its bitmap.
private struct SidebarColumn {
    let nodes: [SidebarNode]
    let bitmap: NSBitmapImageRep
}

/// The complete content of one hosted window, using the same node value as the column probe.
private struct WindowSnapshot {
    let nodes: [SidebarNode]
    let bitmap: NSBitmapImageRep
}

@MainActor
private final class ResizeBodyFixture {
    let home: URL
    private(set) var controller: TranscriberController!
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private(set) var meetingID: Int64 = 0
    /// The sidebar model of the hosted dashboard, held here so a check can fold it to the rail.
    let presentation = DashboardSidebarPresentation()
    private var contentHeight: CGFloat = 800
    private var previousDefaults: [String: Any]?
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    var state: AppState { controller.appState }

    init() throws {
        home = FileManager.default.temporaryDirectory
            .appendingPathComponent("resize-body-\(UUID().uuidString)", isDirectory: true)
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
        // The accessibility tree of a window that is never shown, read the way the rendered view
        // probe reads it.
        _ = NSApplication.shared
        previousEnhanced = NSApp.accessibilityAttributeValue(enhancedAttribute)
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
    }

    func prepare() throws {
        // Nothing of the person's may be read: every path resolves under the temporary home.
        let support = home.appendingPathComponent("library", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let folderID = try store.createFolder(name: "Invented resize folder")
        let when = Date(timeIntervalSince1970: 1_750_000_000)
        meetingID = try store.insertMeeting(
            title: "Invented resize meeting", calendarEventID: nil,
            startTime: when, endTime: when.addingTimeInterval(1_800),
            rawTranscript: "You: an invented sentence about the agenda.\nOthers: a second invented sentence.\n",
            formattedNotes: "## Summary\n\nInvented notes.\n",
            micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil, folderID: folderID)
        let configStore = makeTestConfigStore(supportDirectory: support)
        var config = AppConfig()
        config.hasCompletedOnboarding = true
        configStore.save(config)
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore, downloadedBackendOptions: { [] })
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.syncAppState()
    }

    /// Hosts the dashboard in a window far outside every screen that is never ordered in. The
    /// door opens the chat panel as a meeting page appears, the same door the screenshot
    /// reference uses. No meetings list mounts before the meeting page, so the door opens there.
    func hostDashboard(width: CGFloat, chrome: MeetingsListChrome? = nil, opensChat: Bool = true) {
        let dashboard: DashboardRootView
        if let chrome {
            dashboard = DashboardRootView(appState: state, controller: controller,
                                          sidebarPresentation: presentation,
                                          meetingsChrome: chrome)
        } else {
            dashboard = DashboardRootView(appState: state, controller: controller,
                                          sidebarPresentation: presentation)
        }
        let root = dashboard.environment(\.meetingsListOpenPanel, opensChat ? .chat : .none)
        host = NSHostingView(rootView: AnyView(root))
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
        let frame = NSRect(x: -20_000, y: -20_000, width: width, height: contentHeight)
        window.setFrame(frame, display: false)
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: frame).size)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func settle(_ milliseconds: Int = 60) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    func node(identifier: String) -> HostedNode? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        return HostedNode.all(host).first { $0.identifier == identifier }
    }

    /// A label in the hosted window's accessibility tree that contains the given words.
    func sidebarLabel(containing words: String) -> String? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        return HostedNode.all(host).compactMap { $0.label }.first { $0.contains(words) }
    }

    /// The frame of a node relative to the window's content origin, so two windows at different
    /// places compare equal when they draw the same.
    func windowRelativeFrame(_ frame: CGRect, window: NSWindow) -> CGRect {
        let origin = window.contentRect(forFrameRect: window.frame).origin
        return CGRect(x: frame.minX - origin.x, y: frame.minY - origin.y,
                      width: frame.width, height: frame.height)
    }

    func framesEqual(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 0.5) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }

    /// The sidebar column of one host: the accessibility nodes whose frames lie inside the
    /// column, with frames relative to the window, and a bitmap of the column.
    func sidebarColumn(host: NSView, window: NSWindow, columnWidth: CGFloat) -> SidebarColumn? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        let origin = window.contentRect(forFrameRect: window.frame).origin
        var nodes: [SidebarNode] = []
        for element in HostedNode.all(host) {
            let screen = element.frame
            guard screen.width > 0, screen.height > 0,
                  screen.minX.isFinite, screen.maxX.isFinite,
                  screen.minY.isFinite, screen.maxY.isFinite else { continue }
            let frame = CGRect(x: screen.minX - origin.x, y: screen.minY - origin.y,
                               width: screen.width, height: screen.height)
            guard frame.minX >= -0.5, frame.maxX <= columnWidth + 0.5 else { continue }
            nodes.append(SidebarNode(label: element.label, identifier: element.identifier, frame: frame))
        }
        nodes.sort { a, b in
            if a.frame.minY != b.frame.minY { return a.frame.minY < b.frame.minY }
            if a.frame.minX != b.frame.minX { return a.frame.minX < b.frame.minX }
            if (a.identifier ?? "") != (b.identifier ?? "") {
                return (a.identifier ?? "") < (b.identifier ?? "")
            }
            return (a.label ?? "") < (b.label ?? "")
        }
        let rect = NSRect(x: 0, y: 0, width: columnWidth, height: host.bounds.height)
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        host.cacheDisplay(in: rect, to: bitmap)
        return SidebarColumn(nodes: nodes, bitmap: bitmap)
    }

    /// The whole hosting view, with every finite accessibility frame relative to the window.
    func windowSnapshot(host: NSView, window: NSWindow) -> WindowSnapshot? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        var nodes: [SidebarNode] = []
        for element in HostedNode.all(host) {
            let screen = element.frame
            guard screen.minX.isFinite, screen.maxX.isFinite,
                  screen.minY.isFinite, screen.maxY.isFinite else { continue }
            nodes.append(SidebarNode(label: element.label, identifier: element.identifier,
                                     frame: windowRelativeFrame(screen, window: window)))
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
        return WindowSnapshot(nodes: nodes, bitmap: bitmap)
    }

    /// Two node lists of the sidebar column, equal in label, identifier and frame within half a
    /// point of the window.
    func sidebarNodesEqual(_ a: [SidebarNode], _ b: [SidebarNode]) -> Bool {
        guard a.count == b.count else { return false }
        for (left, right) in zip(a, b) {
            guard left.label == right.label, left.identifier == right.identifier else { return false }
            guard framesEqual(left.frame, right.frame) else { return false }
        }
        return true
    }

    /// Two bitmaps of the sidebar column, equal within a small tolerance per pixel. A few pixels
    /// may differ, which is what a clock hand or an animation frame changes. A column that stayed
    /// old differs by whole rows, far past the allowance.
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

    /// Hosts a fresh dashboard of the same state and size next to the hosted one and checks that
    /// the hosted sidebar column draws the same, by its accessibility nodes and by its bitmap.
    /// Polls until they agree, at most three seconds, so a busy machine does not fail the check.
    /// `foldedToRail` folds the fresh host's own sidebar model before it mounts, for the check
    /// that folds the hosted sidebar to the rail.
    func expectSidebarMatchesFreshHost(foldedToRail: Bool = false) async throws {
        let fresh = FreshHost(fixture: self, foldedToRail: foldedToRail)
        defer { fresh.close() }
        let deadline = ContinuousClock.now + .seconds(3)
        var nodesEqual = false
        var bitmapEqual = false
        while true {
            draw()
            fresh.draw()
            let columnWidth = DashboardWindowLayout.inlineWidth(for: presentation.style)
            let freshWidth = DashboardWindowLayout.inlineWidth(for: fresh.presentation.style)
            if let mine = sidebarColumn(host: host, window: window, columnWidth: columnWidth),
               let theirs = sidebarColumn(host: fresh.host, window: fresh.window, columnWidth: freshWidth) {
                nodesEqual = sidebarNodesEqual(mine.nodes, theirs.nodes)
                bitmapEqual = bitmapsEqual(mine.bitmap, theirs.bitmap)
            }
            if nodesEqual && bitmapEqual { return }
            if ContinuousClock.now >= deadline { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(nodesEqual, "the hosted sidebar did not draw the nodes a fresh host draws")
        #expect(bitmapEqual, "the hosted sidebar did not draw the bitmap a fresh host draws")
    }

    /// Compares the complete hosted window with a fresh dashboard of the same state and size.
    func expectWindowMatchesFreshHost() async throws {
        let fresh = FreshHost(fixture: self, foldedToRail: presentation.isCollapsed)
        defer { fresh.close() }
        let deadline = ContinuousClock.now + .seconds(3)
        var nodesEqual = false
        var bitmapEqual = false
        var difference = ""
        while true {
            draw()
            fresh.draw()
            if let mine = windowSnapshot(host: host, window: window),
               let theirs = windowSnapshot(host: fresh.host, window: fresh.window) {
                nodesEqual = sidebarNodesEqual(mine.nodes, theirs.nodes)
                bitmapEqual = bitmapsEqual(mine.bitmap, theirs.bitmap)
                let pair = zip(mine.nodes, theirs.nodes).first { !sidebarNodesEqual([$0], [$1]) }
                difference = "\(mine.nodes.count) and \(theirs.nodes.count) nodes, first \(String(describing: pair))"
            }
            if nodesEqual && bitmapEqual { return }
            if ContinuousClock.now >= deadline { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(nodesEqual, "the hosted window did not draw the nodes a fresh host draws: \(difference)")
        #expect(bitmapEqual, "the hosted window did not draw the bitmap a fresh host draws")
    }

    /// The shown composer must draw where a freshly hosted dashboard of this width draws it. The
    /// layout code caps the panel inside the visible column and never lets the detail column go
    /// below the window minimum, so a width step does not move the trailing edge by a fixed
    /// number of points. Polls until the two send buttons agree, at most three seconds.
    func expectSendMatchesFreshHost() async throws {
        let fresh = FreshHost(fixture: self, foldedToRail: presentation.isCollapsed)
        defer { fresh.close() }
        let deadline = ContinuousClock.now + .seconds(3)
        var equal = false
        var places = "no send button"
        while true {
            draw()
            fresh.draw()
            if let mine = node(identifier: ChatPopoverIdentifiers.send),
               let theirs = fresh.node(identifier: ChatPopoverIdentifiers.send) {
                equal = framesEqual(windowRelativeFrame(mine.frame, window: window),
                                    windowRelativeFrame(theirs.frame, window: fresh.window))
                places = "\(windowRelativeFrame(mine.frame, window: window)) and \(windowRelativeFrame(theirs.frame, window: fresh.window)), windows \(window.frame.size) and \(fresh.window.frame.size)"
            }
            if equal { return }
            if ContinuousClock.now >= deadline { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(equal, "the shown composer did not draw where a fresh host of this width draws it: \(places)")
    }

    func close() {
        if let window {
            window.contentView = nil
            window.close()
        }
        if let previousDefaults {
            UserDefaults.standard.setVolatileDomain(previousDefaults, forName: UserDefaults.argumentDomain)
        }
        NSApp.accessibilitySetValue(previousEnhanced, forAttribute: enhancedAttribute)
        try? FileManager.default.removeItem(at: home)
    }
}

/// A second dashboard of the same state and size, hosted beside the fixture's own window at the
/// same off-screen place, with a sidebar model of its own. A fresh host draws the current state
/// from its first layout, so it holds no stale drawing the hosted one could hide behind.
@MainActor
private final class FreshHost {
    let window: NSWindow
    let host: NSHostingView<AnyView>
    let presentation: DashboardSidebarPresentation
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")

    init(fixture: ResizeBodyFixture, foldedToRail: Bool) {
        presentation = DashboardSidebarPresentation()
        // In the regular mode the toggle remembers the collapsed choice, so the fresh host draws
        // the rail from its first layout.
        if foldedToRail { presentation.toggle() }
        let root = DashboardRootView(appState: fixture.state, controller: fixture.controller,
                                     sidebarPresentation: presentation)
            .environment(\.meetingsListOpenPanel, .chat)
        host = NSHostingView(rootView: AnyView(root))
        let size = fixture.window.contentRect(forFrameRect: fixture.window.frame).size
        window = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: size.width, height: size.height),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: size)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func node(identifier: String) -> HostedNode? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        return HostedNode.all(host).first { $0.identifier == identifier }
    }

    func close() {
        window.contentView = nil
        window.close()
    }
}
