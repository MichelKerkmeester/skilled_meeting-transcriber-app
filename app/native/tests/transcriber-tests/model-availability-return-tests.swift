// ───────────────────────────────────────────────────────────────
// MODULE: Model Availability Return Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

/// The model availability scan on a return to the app: it runs only when the Settings page
/// shows its Models section or a model folder moved since the last scan, and the folder look
/// itself is one stat per folder off the main thread. Every folder and scan here is invented.
private struct ScanBox {
    var scans = 0
    var looks = 0
    var dates: [URL: Date] = [:]
}

@MainActor
@Suite("Model availability on return", .serialized)
struct ModelAvailabilityReturnTests {
    private func makeController(root: URL) throws -> TranscriberController {
        let database = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
        try database.migrateIfNeeded()
        let config = makeTestConfigStore(supportDirectory: root)
        config.save(AppConfig())
        let runtime = RuntimePaths(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil)
        return TranscriberController(runtime: runtime, dictationStore: database, configStore: config)
    }

    private func waitUntil(_ condition: @MainActor () -> Bool, rounds: Int = 500) async -> Bool {
        for _ in 0..<rounds {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    @Test("ten returns scan only when a folder moved or Models is open")
    func returnsScanOnlyWhenDue() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("model-return-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let controller = try makeController(root: root)
        let box = OSAllocatedUnfairLock(initialState: ScanBox())
        let folderA = root.appendingPathComponent("models-a", isDirectory: true)
        let folderB = root.appendingPathComponent("models-b", isDirectory: true)
        box.withLock { $0.dates = [folderA: Date(timeIntervalSince1970: 1_000), folderB: Date(timeIntervalSince1970: 1_000)] }
        controller.settingsAvailabilityScan = { _ in
            let scan = box.withLock { value in
                value.scans += 1
                return value.scans
            }
            return SettingsModelAvailability(backendIDs: ["scan-\(scan)"])
        }
        controller.settingsAvailabilityFolderLook = {
            box.withLock { value in
                value.looks += 1
                return value.dates
            }
        }

        // The scan at launch records the folder dates it sampled, so the look has run once.
        controller.refreshSettingsModelAvailability()
        let launchLanded = await waitUntil { controller.appState.settingsModelAvailability.backendIDs == ["scan-1"] }
        #expect(launchLanded)
        #expect(box.withLock { $0.scans } == 1)
        #expect(box.withLock { $0.looks } == 1)

        // Ten returns with nothing moved and no Models open: the look runs, no scan follows.
        for _ in 0..<10 { controller.recheckSettingsModelAvailabilityOnReturn() }
        let tenLooks = await waitUntil { box.withLock { $0.looks } == 11 }
        #expect(tenLooks)
        try await Task.sleep(for: .milliseconds(50))
        #expect(box.withLock { $0.scans } == 1)

        // A folder moved: the next return scans once and records the new dates. The return looks
        // once and the scan that follows looks once more.
        box.withLock { $0.dates[folderB] = Date(timeIntervalSince1970: 2_000) }
        controller.recheckSettingsModelAvailabilityOnReturn()
        let movedLanded = await waitUntil { controller.appState.settingsModelAvailability.backendIDs == ["scan-2"] }
        #expect(movedLanded)
        #expect(box.withLock { $0.scans } == 2)
        #expect(box.withLock { $0.looks } == 13)

        // Ten more returns with nothing moved: no scan.
        for _ in 0..<10 { controller.recheckSettingsModelAvailabilityOnReturn() }
        let twentyThreeLooks = await waitUntil { box.withLock { $0.looks } == 23 }
        #expect(twentyThreeLooks)
        try await Task.sleep(for: .milliseconds(50))
        #expect(box.withLock { $0.scans } == 2)

        // Models open: a return scans at once. The return itself does not look, so the only new
        // look is the one the scan samples.
        controller.appState.selectedTab = .settings
        controller.appState.selectedSettingsTab = .models
        let looksBefore = box.withLock { $0.looks }
        controller.recheckSettingsModelAvailabilityOnReturn()
        let modelsLanded = await waitUntil { controller.appState.settingsModelAvailability.backendIDs == ["scan-3"] }
        #expect(modelsLanded)
        #expect(box.withLock { $0.scans } == 3)
        #expect(box.withLock { $0.looks } == looksBefore + 1)

        // Settings open on a pane that is not Models: the look runs, no scan follows.
        controller.appState.selectedSettingsTab = .general
        controller.recheckSettingsModelAvailabilityOnReturn()
        let paneLook = await waitUntil { box.withLock { $0.looks } == looksBefore + 2 }
        #expect(paneLook)
        try await Task.sleep(for: .milliseconds(50))
        #expect(box.withLock { $0.scans } == 3)
    }
}

/// The cheap look at the model folders' modification dates, on invented folders.
@Suite("Model availability folders")
struct ModelAvailabilityFoldersTests {
    @Test("a look that matches the recorded dates asks for no scan")
    func unchangedLookAsksForNoScan() {
        let a = URL(fileURLWithPath: "/tmp/invented-a", isDirectory: true)
        let b = URL(fileURLWithPath: "/tmp/invented-b", isDirectory: true)
        let c = URL(fileURLWithPath: "/tmp/invented-c", isDirectory: true)
        let dates = [a: Date(timeIntervalSince1970: 1_000), b: Date(timeIntervalSince1970: 2_000)]
        #expect(!ModelAvailabilityFolders.changed(since: dates, now: dates))
        // Nothing recorded yet asks for a scan, so no change is ever missed.
        #expect(ModelAvailabilityFolders.changed(since: nil, now: dates))
        // A folder went away.
        #expect(ModelAvailabilityFolders.changed(since: dates, now: [a: Date(timeIntervalSince1970: 1_000)]))
        // A folder moved.
        #expect(ModelAvailabilityFolders.changed(since: dates, now: [a: Date(timeIntervalSince1970: 1_000), b: Date(timeIntervalSince1970: 3_000)]))
        // A folder appeared.
        #expect(ModelAvailabilityFolders.changed(since: dates, now: dates.merging([c: Date(timeIntervalSince1970: 1_000)]) { _, new in new }))
    }

    @Test("the look sees a file arrive in a watched model folder")
    func lookSeesAFileArrive() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("folder-look-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let model = root.appendingPathComponent("model-one", isDirectory: true)
        try FileManager.default.createDirectory(at: model, withIntermediateDirectories: true)
        // An old date, so the arriving file moves it past any doubt.
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_000)], ofItemAtPath: model.path)
        let folders = ModelAvailabilityFolders.folders(under: [root])
        // The listing names the temporary folder by its real path, without the link in front of it.
        #expect(folders.map { $0.resolvingSymlinksInPath().path } == [root, model].map { $0.resolvingSymlinksInPath().path })
        let before = ModelAvailabilityFolders.modificationDates(of: folders)
        #expect(before.count == 2)
        #expect(!ModelAvailabilityFolders.changed(since: before, now: before))
        try Data("invented".utf8).write(to: model.appendingPathComponent("weights.bin"))
        let after = ModelAvailabilityFolders.modificationDates(of: ModelAvailabilityFolders.folders(under: [root]))
        #expect(ModelAvailabilityFolders.changed(since: before, now: after))
    }
}
