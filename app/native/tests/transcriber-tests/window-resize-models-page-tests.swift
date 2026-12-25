// ───────────────────────────────────────────────────────────────
// MODULE: Window Resize Models Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Observation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

// What a width step may rebuild on the Models page. The page is hosted on its own in a window far
// outside every screen that is never ordered in, with a store, a home and defaults of this test's
// own. Ten steps inside one layout class with the pane beside the list must run neither the list
// nor the pane.
//
// Counting bodies cannot prove that what the page shows still reaches the drawing, so the cases
// after it compare the hosted page with a freshly hosted page of the same state and width, by its
// accessibility nodes with their frames and by its bitmap. Where a fresh host would choose a
// selection or scroll place of its own, the test sets the same state or initial selection on both.

@Suite("Window resize models page", .serialized)
struct WindowResizeModelsPageTests {
    @Test("the models list and details pane run zero times on a width step inside one layout class")
    @MainActor
    func widthStepsRunNeitherListNorPane() async throws {
        let fixture = try ModelsPageWidthFixture()
        defer { fixture.close() }
        try fixture.prepare()
        let scope = fixture.home.path
        let factor = TranscriberTheme.zoom.factor
        try #require(ModelsPageLayout.showsPaneBeside(width: 1_200, factor: factor))
        try #require(ModelsPageLayout.showsPaneBeside(width: 1_120, factor: factor))
        try #require(ModelsPageLayout.listWidth(1_120, factor: factor)
                        >= TranscriberPageGrid.mainListMinimum * factor)

        fixture.host(fixture.page(counterScope: scope), width: 1_200)
        fixture.draw()
        let before = try await fixture.quietCounts(scope: scope)
        try #require(before.list > 0, "the models list is not counted")
        try #require(before.pane > 0, "the models pane is not counted")

        for step in 1...10 {
            fixture.setWidth(1_200 - CGFloat(8 * step))
            fixture.draw()
            try await fixture.settle()
        }
        fixture.draw()
        let after = try await fixture.quietCounts(scope: scope)
        #expect(after.list == before.list, "a width step ran the models list")
        #expect(after.pane == before.pane, "a width step ran the models pane")
    }

    @Test("stepping across every breakpoint and back matches a fresh host")
    @MainActor
    func breakpointStepsMatchFreshHost() async throws {
        let fixture = try ModelsPageWidthFixture()
        defer { fixture.close() }
        try fixture.prepare()
        fixture.host(fixture.page(), width: 1_200)
        fixture.draw()
        try await fixture.settleInitial()

        try await fixture.stepWidths(from: 1_192, through: 392, by: -8)
        // The rows' chips came from the wide form, and SwiftUI leaves the names of three of them in
        // the accessibility tree. The page did so before its list stood still as well.
        // The rows below the window are not built yet, so the lazy list estimates their height, here
        // from rows it built in the wide form. Only the length of the scroll bar's knob follows that.
        try await fixture.expectMatchesFreshHost(fixture.page(), label: "models narrow", leavingOut: ["Language"],
                                                 comparesScrollerKnob: false)
        try await fixture.stepWidths(from: 400, through: 1_200, by: 8)
        try await fixture.expectMatchesFreshHost(fixture.page(), label: "models wide again")
    }

    @Test("a zoom change matches a fresh host")
    @MainActor
    func zoomChangeMatchesFreshHost() async throws {
        let fixture = try ModelsPageWidthFixture()
        defer { fixture.close() }
        try fixture.prepare()
        fixture.host(fixture.page(), width: 1_200)
        fixture.draw()
        try await fixture.settleInitial()

        let zoom = TranscriberTheme.zoom
        let resting = zoom.scale
        defer { zoom.setScale(resting) }
        zoom.setScale(resting == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settle(400)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(fixture.page(), label: "models zoomed")
        zoom.setScale(resting)
        fixture.draw()
        try await fixture.settle(400)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(fixture.page(), label: "models at rest")
    }

    @Test("a search change matches a fresh host")
    @MainActor
    func searchChangeMatchesFreshHost() async throws {
        let fixture = try ModelsPageWidthFixture()
        defer { fixture.close() }
        try fixture.prepare()
        fixture.host(fixture.page(), width: 1_200)
        fixture.draw()
        try await fixture.settleInitial()

        fixture.search.text = "Whisper"
        fixture.draw()
        try await fixture.settle(400)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(fixture.page(), label: "models search")
    }

    @Test("a selection change matches a fresh host")
    @MainActor
    func selectionChangeMatchesFreshHost() async throws {
        let fixture = try ModelsPageWidthFixture()
        defer { fixture.close() }
        try fixture.prepare()
        fixture.host(fixture.page(), width: 1_200)
        fixture.draw()
        try await fixture.settleInitial()

        fixture.state.selectedModelsCategory = .streaming
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(fixture.page(), label: "models selection")
    }

    @Test("a download state change matches a fresh host")
    @MainActor
    func downloadStateChangeMatchesFreshHost() async throws {
        let fixture = try ModelsPageWidthFixture()
        defer { fixture.close() }
        try fixture.prepare()
        fixture.host(fixture.page(initialSelection: .family(.whisper)), width: 1_200)
        fixture.draw()
        try await fixture.settleInitial()

        let modelID = BackendOption.whisperSmall.model
        fixture.state.modelLibrary.downloadingModels.insert(modelID)
        fixture.state.modelLibrary.downloadProgress[modelID] = 0.42
        fixture.state.modelLibrary.downloadSnapshots[modelID] = ModelDownloadProgress(
            modelID: modelID, phase: .downloading, currentFile: "encoder/weights.bin",
            completedBytes: 42_000_000, totalBytes: 100_000_000,
            currentFileCompletedBytes: 42_000_000, currentFileTotalBytes: 100_000_000,
            bytesPerSecond: 12_000_000, estimatedSecondsRemaining: 5, retryCount: 1,
            completedFileCount: 1, totalFileCount: 4, message: nil)
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(fixture.page(initialSelection: .family(.whisper)),
                                                 label: "models downloading")

        fixture.state.modelLibrary.downloadingModels.remove(modelID)
        fixture.state.modelLibrary.downloadProgress.removeValue(forKey: modelID)
        fixture.state.modelLibrary.downloadSnapshots.removeValue(forKey: modelID)
        fixture.state.modelLibrary.downloadedModels.insert(modelID)
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(fixture.page(initialSelection: .family(.whisper)),
                                                 label: "models downloaded")
    }
}

// MARK: - Invented search

/// The page's search text, held where the test can change it and the hosted page can follow.
@MainActor
@Observable
private final class ModelsSearchText {
    var text = ""

    var binding: Binding<String> {
        Binding(get: { self.text }, set: { self.text = $0 })
    }
}

/// Holds the page the way the settings page does: it owns the search text, so a letter describes
/// the page again and the page sees the new text.
@MainActor
private struct ModelsPageHost: View {
    let state: AppState
    let controller: TranscriberController
    let search: ModelsSearchText
    let counterScope: String

    var body: some View {
        let _ = search.text
        page
    }

    private var page: ModelsView {
        var view = ModelsView(appState: state, controller: controller, counterScope: counterScope)
        view.pageQuery = search.binding
        return view
    }
}

// MARK: - Run counts

private struct ModelsRunCounts: Equatable {
    let list: Int
    let pane: Int
}

// MARK: - The fixture

/// One node of a hosted page's accessibility tree, read through the selectors the rendered view
/// probe uses, plus the identifier and the label the probe reads.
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

/// One accessibility node of a hosted page, with its frame relative to the window.
private struct PageNode: Equatable {
    let label: String?
    let identifier: String?
    let frame: CGRect
    /// The class of the node, for the words of a failure.
    var kind = ""
}

/// The complete content of one hosted page: its accessibility nodes and its bitmap.
private struct PageSnapshot {
    let nodes: [PageNode]
    let bitmap: NSBitmapImageRep
}

@MainActor
private final class ModelsPageWidthFixture {
    let home: URL
    let search = ModelsSearchText()
    private(set) var controller: TranscriberController!
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private var contentHeight: CGFloat = 800
    private var previousDefaults: [String: Any]?
    private var previousScale: CGFloat = 1
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    var state: AppState { controller.appState }

    init() throws {
        home = FileManager.default.temporaryDirectory
            .appendingPathComponent("models-page-widths-\(UUID().uuidString)", isDirectory: true)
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
        // The page's scan of model availability stays invented, so it reads nothing on this Mac.
        controller.settingsAvailabilityScan = { _ in SettingsModelAvailability() }
        controller.settingsAvailabilityFolderLook = { [:] }
        controller.syncAppState()
        // The cleanup catalog check stays local, so the page never reaches the network.
        state.modelLibrary.cleanupCatalogCheckedAt = Date()
    }

    func page(counterScope: String = "",
              initialSelection: ModelsListEntry.Kind? = nil) -> some View {
        ModelsPageHost(state: state, controller: controller, search: search, counterScope: counterScope)
            .environment(\.modelsListInitialSelection, initialSelection)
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
        let frame = NSRect(x: -20_000, y: -20_000, width: width, height: contentHeight)
        window.setFrame(frame, display: false)
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: frame).size)
    }

    func setHeight(_ height: CGFloat) {
        contentHeight = height
        setWidth(window.frame.width)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func settle(_ milliseconds: Int = 60) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    /// Lets the page's first appearance work finish before one check reads it.
    func settleInitial() async throws {
        try await settle(1_500)
        draw()
        try await settle(300)
        draw()
    }

    /// Waits until both run counts have stood still for a while, so first appearance work that is
    /// not a width step cannot be taken for one.
    func quietCounts(scope: String) async throws -> ModelsRunCounts {
        let deadline = ContinuousClock.now + .seconds(20)
        var last = ModelsRunCounts(list: -1, pane: -1)
        var changedAt = ContinuousClock.now
        while ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(80))
            draw()
            let current = ModelsRunCounts(
                list: PerformanceCounters.value(.modelsListRuns, scope: scope),
                pane: PerformanceCounters.value(.modelsPaneRuns, scope: scope))
            if current == last {
                if changedAt.duration(to: .now) >= .milliseconds(1_500), !state.settingsAvailabilityScanInFlight { return current }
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

    /// The whole hosting view, with every finite accessibility frame relative to the window.
    func snapshot(host: NSView, window: NSWindow) -> PageSnapshot? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        let origin = window.contentRect(forFrameRect: window.frame).origin
        var nodes: [PageNode] = []
        for element in HostedNode.all(host) {
            let screen = element.frame
            guard screen.minX.isFinite, screen.maxX.isFinite,
                  screen.minY.isFinite, screen.maxY.isFinite else { continue }
            nodes.append(PageNode(label: element.label, identifier: element.identifier,
                                  frame: CGRect(x: screen.minX - origin.x, y: screen.minY - origin.y,
                                                width: screen.width, height: screen.height),
                                  kind: String(describing: type(of: element.node))))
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
        return PageSnapshot(nodes: nodes, bitmap: bitmap)
    }

    func nodesEqual(_ a: [PageNode], _ b: [PageNode]) -> Bool {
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
    /// bitmap. Polls until they agree, at most four seconds, so a busy machine does not fail.
    /// `leavingOut` names labels of nodes without an identifier that both sides skip.
    /// `comparesScrollerKnob` false skips the two parts a scroll bar is divided into by its knob.
    func expectMatchesFreshHost<Content: View>(_ content: Content, label: String,
                                               leavingOut: Set<String> = [],
                                               comparesScrollerKnob: Bool = true) async throws {
        func kept(_ nodes: [PageNode]) -> [PageNode] {
            nodes.filter {
                !(leavingOut.contains($0.label ?? "") && ($0.identifier ?? "").isEmpty)
                    && (comparesScrollerKnob || $0.kind != "NSAccessibilityScrollerPart")
            }
        }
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
                nodesEqual = self.nodesEqual(kept(mine.nodes), kept(theirs.nodes))
                bitmapEqual = bitmapsEqual(mine.bitmap, theirs.bitmap)
                let pair = zip(kept(mine.nodes), kept(theirs.nodes)).first {
                    $0.label != $1.label || $0.identifier != $1.identifier || !framesEqual($0.frame, $1.frame)
                }
                // Counted, because two nodes without a label can stand at one place.
                func words(_ nodes: [PageNode]) -> Set<String> {
                    var seen: [String: Int] = [:]
                    return Set(nodes.map { node in
                        let name = "\(node.kind) \(node.label ?? "no label") at \(node.frame)"
                        seen[name, default: 0] += 1
                        return "\(name) no. \(seen[name, default: 0])"
                    })
                }
                let (hosted, fresh) = (words(kept(mine.nodes)), words(kept(theirs.nodes)))
                difference = "\(mine.nodes.count) and \(theirs.nodes.count) nodes, first \(String(describing: pair)), "
                    + "only hosted \(hosted.subtracting(fresh).sorted()), only fresh \(fresh.subtracting(hosted).sorted())"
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
