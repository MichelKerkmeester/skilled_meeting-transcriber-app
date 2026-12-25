// ───────────────────────────────────────────────────────────────
// MODULE: Window Resize Settings Pane Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Observation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

// What a width step may rebuild on the Settings page. The page is hosted on its own in a window
// far outside every screen that is never ordered in, with a store, a home and defaults of this
// test's own, inside the page container the app wraps around it so the page width is published as
// it is in the app. Ten steps inside one layout class must run the open pane zero times.
//
// Counting bodies cannot prove that what the pane shows still reaches the drawing, so after steps
// across the stacking width and back, and after a change of the zoom, of a setting in the config,
// of the selected section and of the page's own state and render fixtures, the hosted page is
// compared with a freshly hosted page of the same state and width, by its accessibility nodes
// with their frames and by its bitmap. A pane that stayed old differs from the fresh one and
// fails.

@Suite("Window resize settings pane", .serialized)
struct WindowResizeSettingsPaneTests {
    @Test("the settings pane runs zero times on a width step inside one layout class")
    @MainActor
    func settingsPaneRunsZeroTimesOnWidthSteps() async throws {
        let fixture = try SettingsPaneResizeFixture()
        defer { fixture.close() }
        try fixture.prepare()
        let state = fixture.state
        state.selectedTab = .settings
        state.selectedSettingsPane = .general
        let controls = SettingsPaneControls()
        let scope = fixture.home.path
        let page = AnyView(SettingsPaneHost(appState: state, controller: fixture.controller,
                                            scope: scope, controls: controls))
        fixture.host(page, width: 1_000)
        fixture.draw()
        try await fixture.settle(1_000)
        fixture.draw()
        // Let the initial permission snapshot and model availability scan settle, so neither can
        // run the pane during the width steps.
        var before = -1
        var still = 0
        for _ in 0..<400 where still < 30 {
            try await fixture.settle(50)
            fixture.draw()
            let runs = PerformanceCounters.value(.settingsPaneRuns, scope: scope)
            let isBusy = state.interactionPermissionSnapshot == nil || state.settingsAvailabilityScanInFlight
            still = runs == before && !isBusy ? still + 1 : 0
            before = runs
        }
        try #require(still >= 30, "the page never came to rest")
        try #require(before > 0, "the settings pane is not counted")

        // Ten steps of 8 points inside one layout class.
        for step in 1...10 {
            fixture.setWidth(1_000 - CGFloat(8 * step))
            fixture.draw()
            try await fixture.settle()
        }
        fixture.draw()
        try await fixture.settle(200)
        #expect(PerformanceCounters.value(.settingsPaneRuns, scope: scope) == before,
                "a width step ran the settings pane")
    }

    @Test("the settings pane still follows every change the person can make")
    @MainActor
    func settingsPaneMatchesFreshHostAfterChanges() async throws {
        let fixture = try SettingsPaneResizeFixture()
        defer { fixture.close() }
        try fixture.prepare()
        let state = fixture.state
        let controller: TranscriberController = fixture.controller
        state.selectedTab = .settings
        state.selectedSettingsPane = .general
        let controls = SettingsPaneControls()
        func page() -> AnyView {
            AnyView(SettingsPaneHost(appState: state, controller: controller, scope: "", controls: controls))
        }
        fixture.host(page(), width: 1_000)
        fixture.draw()
        try await fixture.settle(1_000)
        fixture.draw()
        try await fixture.settle(200)
        try await fixture.expectMatchesFreshHost(page(), label: "general initial")

        // Down across the stacking width and back.
        try await fixture.stepWidths(from: 1_000, through: 400, by: -8)
        try await fixture.expectMatchesFreshHost(page(), label: "general narrow")
        try await fixture.stepWidths(from: 400, through: 1_000, by: 8)
        try await fixture.expectMatchesFreshHost(page(), label: "general back")

        // The selected section.
        state.selectedSettingsPane = .dictation
        fixture.draw()
        try await fixture.settle(400)
        fixture.draw()
        try #require(try await fixture.showsLabel(containing: "Speech recognition"),
                     "the selected section did not reach the drawing")
        try await fixture.expectMatchesFreshHost(page(), label: "dictation selected")

        // A setting in the config that adds a visible row.
        controller.updateConfig { $0.enablePostProcessor = true }
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try #require(try await fixture.showsLabel(containing: "Cleanup source"),
                     "the dictation config change did not reach the drawing")
        try await fixture.expectMatchesFreshHost(page(), label: "dictation config change")

        // A zoom change, and back.
        let zoom = TranscriberTheme.zoom
        let restingScale = zoom.scale
        defer { zoom.setScale(restingScale) }
        zoom.setScale(restingScale == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "dictation zoomed")
        zoom.setScale(restingScale)
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "dictation rest")

        state.selectedSettingsPane = .experimental
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try #require(try await fixture.showsLabel(containing: "Computer Use"),
                     "the experimental section did not reach the drawing")
        try await fixture.expectMatchesFreshHost(page(), label: "experimental selected")

        // Meetings loads its calendar sources on appear, which is a change of its own state.
        state.selectedSettingsPane = .meetings
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try #require(try await fixture.showsLabel(containing: "Jump to section"),
                     "the meetings section did not reach the drawing")
        try await fixture.expectMatchesFreshHost(page(), label: "meetings selected")

        // The jump panel, page state opened by its own trigger, on the hosted page and a fresh one.
        try #require(pressJumpTrigger(in: fixture.host), "no jump trigger on the meetings pane")
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try #require(try await fixture.showsLabel(containing: "Sections"), "the jump panel did not open")
        try await fixture.expectMatchesFreshHost(page(), label: "meetings jump open") { freshHost in
            _ = pressJumpTrigger(in: freshHost)
        }
        try #require(pressJumpTrigger(in: fixture.host))
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meetings jump closed")

        // A render fixture read from the environment, and back.
        controls.calendarRender = SettingsCalendarRenderState(macAccess: true)
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meetings calendar fixture")
        controls.calendarRender = nil
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meetings calendar fixture cleared")

        // A disclosure state the page keeps, changed through its own control.
        controller.updateConfig {
            $0.meetingSummaryBackend = MeetingSummaryBackendOption.openAI.backend
            $0.openAIAPIKey = "synthetic-settings-pane-key"
        }
        state.selectedMeetingSummaryBackend = .openAI
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "meetings summary provider")
        let closedNodes = SettingsPaneNode.all(fixture.host).count
        try #require(pressLabel(containing: "Advanced", in: fixture.host),
                     "no advanced disclosure on the meetings summary rows")
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        // The row inside carries its words as a value and not as a label, so the count shows it.
        for _ in 0..<60 where SettingsPaneNode.all(fixture.host).count <= closedNodes {
            try await fixture.settle(50)
            fixture.draw()
        }
        try #require(SettingsPaneNode.all(fixture.host).count > closedNodes,
                     "the advanced summary rows did not open")
        try await fixture.expectMatchesFreshHost(page(), label: "meetings summary advanced") { freshHost in
            _ = pressLabel(containing: "Advanced", in: freshHost)
        }
    }
}

// MARK: - The page host

/// The environment the page reads that has no observable owner in the app, driven by a test.
@MainActor
@Observable
private final class SettingsPaneControls {
    var meetingsJumpRender: String?
    var keyOwner: SettingsKeyOwner = .section
    var calendarRender: SettingsCalendarRenderState?
}

/// One Settings page inside the container that publishes the page width as the app does.
@MainActor
private struct SettingsPaneHost: View {
    let appState: AppState
    let controller: TranscriberController
    let scope: String
    let controls: SettingsPaneControls

    var body: some View {
        // The app's page reads the zoom around the form, so a zoom step renews the pane's stored
        // control width as it does in the app.
        let _ = TranscriberTheme.zoom.factor
        SettingsView(appState: appState, controller: controller, counterScope: scope)
            .environment(\.settingsMeetingsJumpRender, controls.meetingsJumpRender)
            .environment(\.settingsKeyOwner, controls.keyOwner)
            .environment(\.settingsCalendarRenderState, controls.calendarRender)
            .transcriberPageContainer()
    }
}

// MARK: - The fixture

/// One node of a hosted page's accessibility tree, read through the selectors the rendered view
/// probe uses, plus the identifier and the label the probe reads.
@MainActor
private struct SettingsPaneNode {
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

    /// Runs the control's own press action.
    func press() -> Bool {
        let selector = NSSelectorFromString("accessibilityPerformPress")
        guard node.responds(to: selector) else { return false }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> Bool).self)
        return method(node, selector)
    }

    static func all(_ node: Any) -> [SettingsPaneNode] {
        guard let node = node as? NSObject else { return [] }
        let element = SettingsPaneNode(node: node)
        return [element] + element.children.flatMap { all($0) }
    }
}

@MainActor
private func pressControl(identifier: String, in host: NSView) -> Bool {
    NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
    for node in SettingsPaneNode.all(host) where node.identifier == identifier {
        if node.press() { return true }
    }
    return false
}

@MainActor
private func pressJumpTrigger(in host: NSView) -> Bool {
    if pressControl(identifier: "settings.meetings.jump", in: host) { return true }
    return pressLabel(containing: SettingsMeetingsCopy.jumpTitle, in: host)
}

@MainActor
private func pressLabel(containing text: String, in host: NSView) -> Bool {
    NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
    for node in SettingsPaneNode.all(host) where (node.label ?? "").contains(text) {
        if node.press() { return true }
    }
    return false
}

/// One accessibility node of a hosted page, with its frame relative to the window.
private struct SettingsPaneSnapshotNode: Equatable {
    let label: String?
    let identifier: String?
    let frame: CGRect
}

/// The complete content of one hosted page: its accessibility nodes and its bitmap.
private struct SettingsPaneSnapshot {
    let nodes: [SettingsPaneSnapshotNode]
    let bitmap: NSBitmapImageRep
}

@MainActor
private final class SettingsPaneResizeFixture {
    let home: URL
    private(set) var controller: TranscriberController!
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private var contentHeight: CGFloat = 800
    private var previousDefaults: [String: Any]?
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    var state: AppState { controller.appState }

    init() throws {
        home = FileManager.default.temporaryDirectory
            .appendingPathComponent("settings-pane-widths-\(UUID().uuidString)", isDirectory: true)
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

    /// Hosts one page in a window far outside every screen that is never ordered in.
    func host(_ content: AnyView, width: CGFloat) {
        host = NSHostingView(rootView: content)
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

    /// Waits until a label is drawn, at most three seconds, so a busy machine does not fail.
    func showsLabel(containing text: String) async throws -> Bool {
        let deadline = ContinuousClock.now + .seconds(3)
        while label(containing: text) == nil {
            guard ContinuousClock.now < deadline else { return false }
            try await settle(50)
            draw()
        }
        return true
    }

    /// A label in the hosted window's accessibility tree that contains the given words.
    func label(containing words: String) -> String? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        return SettingsPaneNode.all(host).compactMap(\.label).first { $0.contains(words) }
    }

    /// The whole hosting view, with every finite accessibility frame relative to the window.
    func snapshot(host: NSView, window: NSWindow) -> SettingsPaneSnapshot? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        let origin = window.contentRect(forFrameRect: window.frame).origin
        var nodes: [SettingsPaneSnapshotNode] = []
        for element in SettingsPaneNode.all(host) {
            let screen = element.frame
            guard screen.minX.isFinite, screen.maxX.isFinite,
                  screen.minY.isFinite, screen.maxY.isFinite else { continue }
            nodes.append(SettingsPaneSnapshotNode(label: element.label, identifier: element.identifier,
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
        return SettingsPaneSnapshot(nodes: nodes, bitmap: bitmap)
    }

    func nodesEqual(_ a: [SettingsPaneSnapshotNode], _ b: [SettingsPaneSnapshotNode]) -> Bool {
        guard a.count == b.count else { return false }
        for (left, right) in zip(a, b) {
            guard left.label == right.label, left.identifier == right.identifier else { return false }
            guard framesEqual(left.frame, right.frame) else { return false }
        }
        return true
    }

    func framesEqual(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 0.5) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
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
    /// bitmap. `driveFresh` runs the same control on the fresh page before comparing. Polls until
    /// they agree, at most three seconds, so a busy machine does not fail.
    func expectMatchesFreshHost(_ content: AnyView, label: String,
                                driveFresh: ((NSView) throws -> Void)? = nil) async throws {
        let freshHost = NSHostingView(rootView: content)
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
        let deadline = ContinuousClock.now + .seconds(3)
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
                nodesEqual = self.nodesEqual(mine.nodes, theirs.nodes)
                bitmapEqual = bitmapsEqual(mine.bitmap, theirs.bitmap)
                let pair = zip(mine.nodes, theirs.nodes).first {
                    $0.label != $1.label || $0.identifier != $1.identifier || !framesEqual($0.frame, $1.frame)
                }
                difference = "\(mine.nodes.count) and \(theirs.nodes.count) nodes, first \(String(describing: pair))"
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
        NSApp.accessibilitySetValue(previousEnhanced, forAttribute: enhancedAttribute)
        try? FileManager.default.removeItem(at: home)
    }
}
