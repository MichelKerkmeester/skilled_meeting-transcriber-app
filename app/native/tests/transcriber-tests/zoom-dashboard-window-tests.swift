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

    private func makeDashboard(zoom: TranscriberZoom, directory: URL) throws -> RecentHistoryWindowController {
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory))
        // Avoid the Timeline's first-run bridge onboarding and its telemetry in this UI fixture.
        controller.appState.selectedTab = .shortcuts
        return RecentHistoryWindowController(store: store, controller: controller, zoom: zoom)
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
}
