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
// mounted but folded away at height zero. What the sidebar shows, a zoom change and an unfolded
// composer must still run the bodies again, and the unfolded composer must draw at the width the
// window has then.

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
        fixture.hostDashboard(width: firstWidth)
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

        // What the sidebar shows must still run its body: a new folder in appState.
        fixture.state.folders.append(MeetingFolder(id: 9_001, name: "Invented later folder",
                                                   parentID: nil, createdAt: "2026-01-01"))
        fixture.draw()
        try await fixture.settle(200)
        let sidebarAfterFolder = PerformanceCounters.value(.sidebarBodyRuns)
        #expect(sidebarAfterFolder > sidebarBefore, "a new folder did not run the sidebar body")

        // The selected tab must still run it too. People keeps the composer mounted and folded.
        fixture.state.selectedTab = .people
        fixture.draw()
        try await fixture.settle(200)
        #expect(PerformanceCounters.value(.sidebarBodyRuns) > sidebarAfterFolder,
                "the selected tab did not run the sidebar body")
        fixture.state.selectedTab = .dictations
        fixture.draw()
        try await fixture.settle(200)

        // A zoom change must still run both bodies, because both read the zoom directly rather
        // than through the descriptions the steps repeat.
        let zoom = TranscriberTheme.zoom
        let restingScale = zoom.scale
        defer { zoom.setScale(restingScale) }
        let sidebarBeforeZoom = PerformanceCounters.value(.sidebarBodyRuns)
        let chatBeforeZoom = PerformanceCounters.value(.chatBodyRuns)
        zoom.setScale(restingScale == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settle(300)
        #expect(PerformanceCounters.value(.sidebarBodyRuns) > sidebarBeforeZoom,
                "a zoom change did not run the sidebar body")
        #expect(PerformanceCounters.value(.chatBodyRuns) > chatBeforeZoom,
                "a zoom change did not run the chat body")
        zoom.setScale(restingScale)
        fixture.draw()
        try await fixture.settle(300)

        // The Meetings page with an open meeting. The door the fixture sets opens the chat panel
        // as the page appears, which unfolds the composer as the floating panel.
        let chatBeforeUnfold = PerformanceCounters.value(.chatBodyRuns)
        fixture.controller.showMeetingDocument(id: fixture.meetingID)
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try await fixture.settle(200)
        #expect(PerformanceCounters.value(.chatBodyRuns) > chatBeforeUnfold,
                "unfolding the composer did not run the chat body")

        // It draws at the width the window has now. The send button sits at the trailing edge
        // inside the window, and one more step while shown moves it with the window and runs the
        // body again, because shown the width is stored as before.
        let send = try #require(fixture.node(identifier: ChatPopoverIdentifiers.send),
                                "the unfolded composer drew no send button")
        let windowMaxX = fixture.window.frame.maxX
        #expect(send.frame.width > 0, "the send button drew no width")
        #expect(send.frame.maxX <= windowMaxX + 1, "the composer draws past the window")
        #expect(send.frame.maxX >= windowMaxX - 160,
                "the composer does not draw at the window's trailing edge")
        let chatBeforeShownStep = PerformanceCounters.value(.chatBodyRuns)
        fixture.setWidth(fixture.window.frame.width - 8)
        fixture.draw()
        try await fixture.settle(200)
        fixture.draw()
        let movedSend = try #require(fixture.node(identifier: ChatPopoverIdentifiers.send),
                                     "the shown composer drew no send button after the step")
        #expect(PerformanceCounters.value(.chatBodyRuns) > chatBeforeShownStep,
                "a width step with the composer shown did not run the chat body")
        #expect(abs((movedSend.frame.maxX - send.frame.maxX) + 8) <= 3,
                "the shown composer did not follow the window width")
    }
}

// MARK: - The fixture

/// One node of the hosted window's accessibility tree, read through the selectors the rendered
/// view probe uses, plus the identifier the probe does not read.
@MainActor
private struct HostedNode {
    let node: NSObject

    private func object(_ name: String) -> Any? {
        let selector = NSSelectorFromString(name)
        return node.responds(to: selector) ? node.perform(selector)?.takeUnretainedValue() : nil
    }

    var identifier: String? { object("accessibilityIdentifier") as? String }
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

@MainActor
private final class ResizeBodyFixture {
    let home: URL
    private(set) var controller: TranscriberController!
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private(set) var meetingID: Int64 = 0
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
    func hostDashboard(width: CGFloat) {
        let root = DashboardRootView(appState: state, controller: controller)
            .environment(\.meetingsListOpenPanel, .chat)
        host = NSHostingView(rootView: AnyView(root))
        window = NSWindow(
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
