// ───────────────────────────────────────────────────────────────
// MODULE: Zoom Dashboard Window Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

// The dashboard follows the zoom model it is given, so each case hands it an isolated model and the
// process-wide `TranscriberTheme.zoom` never changes here.

@MainActor
@Suite("Dashboard window zoom", .serialized)
struct ZoomDashboardWindowTests {
    private func isolatedZoom(_ step: TranscriberZoomStep = .percent100) throws -> (TranscriberZoom, String) {
        let name = "ZoomDashboardWindowTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.set(step.rawValue, forKey: TranscriberZoom.preferenceKey)
        return (TranscriberZoom(defaults: defaults), name)
    }

    private func makeDashboard(zoom: TranscriberZoom, directory: URL,
                               frames: DashboardFrameStore? = nil) throws -> RecentHistoryWindowController {
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory))
        // Avoid the Timeline's first-run bridge onboarding and its telemetry in this UI fixture.
        controller.appState.selectedTab = .shortcuts
        // A store of its own keeps this Mac's saved window out of the test.
        let isolated = try #require(UserDefaults(suiteName: "ZoomDashboardWindowTests-frames"))
        isolated.removePersistentDomain(forName: "ZoomDashboardWindowTests-frames")
        return RecentHistoryWindowController(store: store, controller: controller, zoom: zoom,
                                             frames: frames ?? DashboardFrameStore(defaults: isolated))
    }

    @Test("the dashboard window minimum follows the zoom model it was given and no other")
    func minimumFollowsItsOwnModel() throws {
        _ = NSApplication.shared
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let (zoom, name) = try isolatedZoom()
        let (other, otherName) = try isolatedZoom()
        defer {
            UserDefaults(suiteName: name)?.removePersistentDomain(forName: name)
            UserDefaults(suiteName: otherName)?.removePersistentDomain(forName: otherName)
        }
        let dashboard = try makeDashboard(zoom: zoom, directory: directory)
        dashboard.show()
        defer { dashboard.close() }
        let window = try #require(dashboard.presentationWindow)
        let base = DashboardWindowLayout.baseContentSize
        #expect(window.contentMinSize == base)

        zoom.set(.percent150)
        let raised = window.contentMinSize
        #expect(raised.width > base.width, "a zoom step did not reach the open dashboard window")
        let content = window.contentRect(forFrameRect: window.frame).size
        #expect(content.width >= raised.width && content.height >= raised.height)

        // A change in another model is not this window's business.
        other.set(.percent200)
        #expect(window.contentMinSize == raised)

        zoom.reset()
        #expect(window.contentMinSize == base)
    }

    @Test("the main window reports its content width, and its minimum takes the step alone")
    func mainWindowDrivesTheScale() throws {
        _ = NSApplication.shared
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let (zoom, name) = try isolatedZoom()
        defer { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        zoom.followsWindowWidth = true
        let dashboard = try makeDashboard(zoom: zoom, directory: directory)
        dashboard.show()
        defer { dashboard.close() }
        let window = try #require(dashboard.presentationWindow)
        let opened = window.contentRect(forFrameRect: window.frame).width
        #expect(zoom.scale == TranscriberFluidScale.scale(width: opened))

        var frame = window.frame
        frame.size.width = 1000
        window.setFrame(frame, display: false)
        #expect(zoom.scale == 0.9)
        #expect(window.contentMinSize == DashboardWindowLayout.baseContentSize)

        dashboard.close()
        #expect(zoom.scale == 0.9, "closing the window dropped the last scale")
    }

    // MARK: - 2. SAVED FRAME

    /// Fails when a saved window comes back on a screen that is gone, hangs over an edge, or when
    /// the first start changes.
    @Test("the window opens where it was, or centred when its screen is gone")
    func openingFrame() {
        let first = NSRect(x: 180, y: 140, width: 1120, height: 818)
        let main = NSRect(x: 0, y: 0, width: 1512, height: 944)
        let side = NSRect(x: 1512, y: 0, width: 2560, height: 1415)
        let saved = NSRect(x: 1700, y: 100, width: 1800, height: 1200)
        #expect(DashboardFrameStore.opening(saved: nil, firstStart: first, screens: [main], active: main) == first)
        #expect(DashboardFrameStore.opening(saved: saved, firstStart: first, screens: [main, side], active: main) == saved)

        let centred = NSRect(x: 196, y: 63, width: 1120, height: 818)
        #expect(DashboardFrameStore.opening(saved: saved, firstStart: first, screens: [main], active: main) == centred)

        let hanging = NSRect(x: 900, y: 40, width: 900, height: 700)
        #expect(DashboardFrameStore.opening(saved: hanging, firstStart: first, screens: [main], active: main)
                == NSRect(x: 612, y: 40, width: 900, height: 700))
        let tooTall = NSRect(x: 0, y: 0, width: 900, height: 1300)
        #expect(DashboardFrameStore.opening(saved: tooTall, firstStart: first, screens: [main], active: main) == centred)
    }

    /// Fails when the size a person gave the window is lost at the next start, when the narrow frame
    /// beside a call replaces it, when a resize without a drag of the edge leaves that narrow frame
    /// in charge, or when a saved size undercuts the minimum of a large zoom.
    @Test("a new window takes the saved frame, never the narrow one, and at least the zoomed minimum")
    func frameSurvivesARestart() throws {
        _ = NSApplication.shared
        let screen = try #require(NSScreen.main).visibleFrame
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let (zoom, name) = try isolatedZoom()
        let framesName = "\(name)-frames"
        let frames = DashboardFrameStore(defaults: try #require(UserDefaults(suiteName: framesName)))
        defer {
            try? FileManager.default.removeItem(at: directory)
            UserDefaults(suiteName: name)?.removePersistentDomain(forName: name)
            UserDefaults(suiteName: framesName)?.removePersistentDomain(forName: framesName)
        }

        let first = try makeDashboard(zoom: zoom, directory: directory, frames: frames)
        first.show()
        let window = try #require(first.presentationWindow)
        #expect(frames.saved == nil, "opening the window counted as a move")
        // The delegate hears a move the same way whether a hand or the test makes it.
        let least = window.frameRect(forContentRect: NSRect(origin: .zero, size: window.contentMinSize)).size
        let chosen = NSRect(x: screen.minX + 10, y: screen.minY + 10, width: least.width, height: least.height)
        window.setFrame(chosen, display: false)
        #expect(frames.saved == chosen)

        first.show(presentation: .compactMeetingTrailing)
        #expect(frames.saved == chosen, "the narrow frame beside a call was kept")
        window.setFrameOrigin(NSPoint(x: screen.minX + 40, y: screen.minY + 10))
        #expect(frames.saved == chosen)
        // The zoom button and the tiling commands resize without a drag of the edge.
        let widened = NSRect(x: screen.minX + 40, y: screen.minY + 10, width: least.width + 80, height: least.height)
        window.setFrame(widened, display: false)
        #expect(frames.saved == widened, "a resize without a drag kept the narrow frame in charge")
        let moved = widened.offsetBy(dx: 20, dy: 0)
        window.setFrameOrigin(moved.origin)
        #expect(frames.saved == moved, "nothing was saved after the narrow frame ended")
        first.close()

        let second = try makeDashboard(zoom: zoom, directory: directory, frames: frames)
        second.show()
        #expect(second.presentationWindow?.frame == moved)
        second.close()

        zoom.set(.percent200)
        let third = try makeDashboard(zoom: zoom, directory: directory, frames: frames)
        third.show()
        let large = try #require(third.presentationWindow)
        let content = large.contentRect(forFrameRect: large.frame).size
        #expect(content.width >= large.contentMinSize.width && content.height >= large.contentMinSize.height)
        #expect(frames.saved == moved, "growing to the zoomed minimum counted as a resize")
        third.close()
    }
}
