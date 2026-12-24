// ───────────────────────────────────────────────────────────────
// MODULE: Update Failure Guidance Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import AppKit
import Sparkle
import Testing
@testable import TranscriberApp

@Suite("Update failure guidance")
struct UpdateFailureGuidanceTests {
    @Test("classifies Sparkle no-update errors as up to date")
    func classifiesNoUpdateErrorCode() {
        let error = NSError(domain: SUSparkleErrorDomain, code: 1001)

        #expect(UpdateFailureGuidance.isNoUpdateError(error))
    }

    @Test("classifies Sparkle no-update reason as up to date")
    func classifiesNoUpdateReason() {
        let error = NSError(
            domain: SUSparkleErrorDomain,
            code: 1002,
            userInfo: [SPUNoUpdateFoundReasonKey: 1]
        )

        #expect(UpdateFailureGuidance.isNoUpdateError(error))
    }

    @Test("does not classify localized text alone as up to date")
    func rejectsLocalizedTextWithoutSparkleSignal() {
        let error = NSError(
            domain: SUSparkleErrorDomain,
            code: 1002,
            userInfo: [NSLocalizedDescriptionKey: "You’re up to date!"]
        )

        #expect(!UpdateFailureGuidance.isNoUpdateError(error))
    }

    @Test("does not classify unrelated Sparkle errors as up to date")
    func rejectsUnrelatedSparkleErrors() {
        let error = NSError(
            domain: SUSparkleErrorDomain,
            code: 2001,
            userInfo: [NSLocalizedDescriptionKey: "The network connection was lost."]
        )

        #expect(!UpdateFailureGuidance.isNoUpdateError(error))
    }

    @Test(
        "shows fallback for Sparkle installation failures",
        arguments: [4000, 4001, 4002, 4003, 4004, 4005, 4009, 4010, 4012, 4013]
    )
    func showsFallbackForInstallationFailures(code: Int) {
        let error = NSError(domain: SUSparkleErrorDomain, code: code)

        #expect(UpdateFailureGuidance.shouldShowFallback(for: error))
    }

    @Test(
        "does not show fallback for non-install Sparkle errors",
        arguments: [1001, 3001, 3002, 4006, 4007, 4008, 4011]
    )
    func hidesFallbackForNonInstallSparkleErrors(code: Int) {
        let error = NSError(domain: SUSparkleErrorDomain, code: code)

        #expect(!UpdateFailureGuidance.shouldShowFallback(for: error))
    }

    @Test("does not show fallback for unrelated errors")
    func hidesFallbackForUnrelatedErrors() {
        let error = NSError(domain: NSURLErrorDomain, code: NSURLErrorTimedOut)

        #expect(!UpdateFailureGuidance.shouldShowFallback(for: error))
    }
}

@Suite("Update action routing")
struct UpdateActionRoutingTests {
    @Test("status-bar update action enters the standard Sparkle UI")
    func statusBarUpdateActionUsesStandardSparkleFlow() throws {
        let text = try source("controller.swift")
        let statusBarSource = try source("status-bar-controller.swift")

        #expect(text.contains("SparkleUpdatePresentation.afterMenuTracking { [weak self] in"))
        #expect(text.contains("self?.presentStandardUpdateCheck()"))
        #expect(statusBarSource.contains("#selector(TranscriberController.checkForUpdates)"))
        #expect(statusBarSource.contains("item.target = controller"))
        #expect(statusBarSource.contains("content.checkForUpdates = controller.updaterController == nil ? nil :"))
        #expect(!statusBarSource.contains("#selector(SPUStandardUpdaterController.checkForUpdates(_:))"))
        #expect(!text.contains("func retryUpdateCheck()"))
        #expect(!text.contains("checkForUpdateInformation()"))
    }

    @Test("standard update presentation does not preflight canCheckForUpdates")
    func standardUpdatePresentationLetsSparkleRefocusExistingUI() throws {
        let text = try source("controller.swift")

        #expect(text.contains("updaterController.checkForUpdates(nil)"))
        #expect(text.contains("focusUpdaterWindowsAfterUpdateAction()"))
        #expect(try index(of: "updaterController.checkForUpdates(nil)", in: text) <
            index(of: "focusUpdaterWindowsAfterUpdateAction()", in: text))
        #expect(text.contains("activateApplicationForSparkle()"))
        #expect(!text.contains("canCheckForUpdates"))
        #expect(!text.contains("func installAvailableUpdate()"))
        #expect(!text.contains("restoreStaleUpdateCheck(generation: generation, to: restoreStatus)"))
        #expect(!text.contains("""
        DispatchQueue.main.async { [weak self] in
            updaterController.checkForUpdates(nil)
        """))
    }

    @Test("About page does not expose unreliable in-app install controls")
    func aboutPageUsesMenuBarGuidanceOnly() throws {
        let text = try source("about-view.swift")

        #expect(text.contains("Use Check for Updates in the menu bar icon to try again."))
        #expect(!text.contains("let controller: TranscriberController"))
        #expect(!text.contains("controller.checkForUpdates()"))
        #expect(!text.contains("Install Update"))
        #expect(!text.contains("Finish Update"))
        #expect(!text.contains("retryUpdateCheck()"))
        #expect(!text.contains("installAvailableUpdate()"))
        #expect(!text.contains("performUpdateAction"))
    }

    @Test("Sidebar update badge is status-only and does not start updates")
    func sidebarUpdateBadgeIsStatusOnly() throws {
        let text = try source("design-system/organisms/sidebar-view.swift")
        let badge = try source("design-system/atoms/update-badge.swift")

        #expect(text.contains("TranscriberUpdateBadge.status(sparkle: appState.sparkleUpdateStatus"))
        #expect(text.contains("settingsUpdateStatus?.settingsDestination"))
        #expect(text.contains("TranscriberUpdateBadge(state: status.state, destination: status.destination)"))
        #expect(badge.contains("case .available: return \"Update\""))
        #expect(badge.contains("Open About to update"))
        #expect(badge.contains("Open Models to update the cleanup model"))
        #expect(!text.contains("UpdateCTA"))
        #expect(!text.contains("Update Now"))
        #expect(!text.contains("controller.checkForUpdates()"))
        #expect(!badge.contains("checkForUpdates"))
        #expect(!badge.contains("Open About to install the update"))
        #expect(!badge.contains("Open About to finish installing the update"))
    }

    @Test("manual update checks wait until menu tracking ends")
    @MainActor
    func manualCheckWaitsForDefaultRunLoop() {
        var calls = 0
        SparkleUpdatePresentation.afterMenuTracking { calls += 1 }
        #expect(calls == 0)
        RunLoop.main.run(mode: .eventTracking, before: Date().addingTimeInterval(0.02))
        #expect(calls == 0)
        let deadline = Date().addingTimeInterval(1)
        while calls == 0, Date() < deadline {
            RunLoop.main.run(mode: .default, before: deadline)
        }
        #expect(calls == 1)
    }

    @Test("updater ownership uses the framework rather than window titles or class-name fragments")
    @MainActor
    func updaterWindowOwnership() {
        #expect(Bundle(for: SPUStandardUpdaterController.self) != Bundle.main)
        #expect(SparkleUpdatePresentation.belongsToSparkle(SPUStandardUpdaterController.self))
        #expect(!SparkleUpdatePresentation.belongsToSparkle(NSWindowController.self))
        let window = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let controller = NSWindowController(window: window)
        defer { controller.close() }
        for title in ["Update", "New version available", "Software Updater"] {
            window.title = title
            window.orderFront(nil)
            #expect(!SparkleUpdatePresentation.isUpdaterWindow(window))
        }
    }

    @Test("focus recovery stops at the first successful presentation")
    @MainActor
    func focusRecoveryStopsAfterSuccess() async {
        let recovery = SparkleUpdateFocusRecovery()
        var attempts = 0
        var delays: [UInt64] = []
        let task = recovery.start(sleep: { delays.append($0) }) {
            attempts += 1
            return attempts == 2
        }
        await task.value
        #expect(attempts == 2)
        #expect(delays == [80_000_000, 160_000_000])
    }

    @Test("focus recovery exhausts its bounded budget when no window appears")
    @MainActor
    func focusRecoveryIsBounded() async {
        let recovery = SparkleUpdateFocusRecovery()
        var attempts = 0
        var totalDelay: UInt64 = 0
        await recovery.start(sleep: { totalDelay += $0 }) {
            attempts += 1
            return false
        }.value
        #expect(attempts == 5)
        #expect(totalDelay == 2_500_000_000)
    }

    @Test("a new check cancels an older pending focus even if its sleep ignores cancellation")
    @MainActor
    func newerCheckCancelsOldFocus() async {
        let recovery = SparkleUpdateFocusRecovery()
        let sleeping = AsyncStream<Void>.makeStream()
        var resume: CheckedContinuation<Void, Never>?
        var oldAttempts = 0
        let old = recovery.start(sleep: { _ in
            await withCheckedContinuation { continuation in
                resume = continuation
                sleeping.continuation.yield(())
            }
        }) {
            oldAttempts += 1
            return true
        }
        for await _ in sleeping.stream { break }
        var newAttempts = 0
        await recovery.start(sleep: { _ in }) {
            newAttempts += 1
            return true
        }.value
        resume?.resume()
        await old.value
        #expect(oldAttempts == 0)
        #expect(newAttempts == 1)
    }

    @Test("Sparkle delegate cannot leave the About UI checking forever")
    func sparkleDelegateRestoresStaleCheckingState() throws {
        let text = try source("app-delegate.swift")

        #expect(text.contains("private var updateCycleGeneration = 0"))
        #expect(text.contains("let restoreStatus = recoverableUpdateStatus(appState?.sparkleUpdateStatus ?? .idle)"))
        #expect(text.contains("finishUpdateCheck(with:"))
        #expect(text.contains("30_000_000_000"))
        #expect(text.contains("self.updateCycleGeneration == generation"))
        #expect(text.contains("guard case .checking = self.appState?.sparkleUpdateStatus else { return }"))
        #expect(text.contains("self.finishUpdateCheck(with: restoreStatus)"))
    }

    @Test("Sparkle focus handling activates without manually ordering app windows")
    func sparkleFocusHandlingDoesNotOrderApplicationWindows() throws {
        let text = try source("app-delegate.swift")

        #expect(text.contains("activateBeforeSparklePresentsUI()"))
        #expect(text.contains("DispatchQueue.main.sync"))
        #expect(text.contains("Complete activation before returning"))
        #expect(!text.contains("DispatchSemaphore(value: 0)"))
        #expect(!text.contains("activationCompleted.wait(timeout:"))
        #expect(text.contains("NSApplication.shared.activate(ignoringOtherApps: true)"))
        #expect(!text.contains("orderFrontRegardless()"))
    }

    private func index(of needle: String, in haystack: String) throws -> String.Index {
        guard let range = haystack.range(of: needle) else {
            throw TestFailure("Could not find \(needle)")
        }
        return range.lowerBound
    }
}

@Suite("Sidebar hit areas")
struct SidebarHitAreaTests {
    @Test("primary sidebar rows use their full highlighted surface as the hit target")
    func primarySidebarRowsExpandBeforeApplyingHitShape() throws {
        let text = try source("design-system/organisms/sidebar-view.swift")
        let sidebarItem = try sourceSection(
            in: text,
            from: "private func sidebarItem",
            to: "private var navigationAnimation"
        )

        #expect(sidebarItem.contains(".frame(maxWidth: .infinity, alignment: .leading)"))
        #expect(sidebarItem.contains(".background("))
        #expect(sidebarItem.contains(".contentShape(Rectangle())"))
        #expect(try index(of: ".frame(maxWidth: .infinity, alignment: .leading)", in: sidebarItem) <
            index(of: ".contentShape(Rectangle())", in: sidebarItem))
    }

    @Test("the sidebar lists the nested folder tree under Meetings and opens a folder in the browser")
    func sidebarRestoresFolderTree() throws {
        let sidebar = try source("design-system/organisms/sidebar-view.swift")
        #expect(sidebar.contains("private func meetingFilterRow("))
        #expect(sidebar.contains("private func folderRenameField"))
        #expect(sidebar.contains("ForEach(folderTree.visibleFolders)"))
        #expect(sidebar.contains("controller.openFolderBrowser(.folder(folder.id))"))
        #expect(sidebar.contains("FolderDropDelegate("))
        #expect(sidebar.contains(".onDrop(of: [FolderDragSession.type]"))
        let browser = try source("meetings-view.swift")
        #expect(browser.contains("func pinnedScopes("))
    }

    private func sourceSection(in source: String, from start: String, to end: String) throws -> String {
        guard let startRange = source.range(of: start),
              let endRange = source[startRange.upperBound...].range(of: end) else {
            throw TestFailure("Could not find source section from \(start) to \(end)")
        }
        return String(source[startRange.lowerBound..<endRange.lowerBound])
    }

    private func index(of needle: String, in haystack: String) throws -> String.Index {
        guard let range = haystack.range(of: needle) else {
            throw TestFailure("Could not find \(needle)")
        }
        return range.lowerBound
    }
}

private func source(_ file: String) throws -> String {
    let testFileURL = URL(fileURLWithPath: #filePath)
    let packageRoot = testFileURL
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
    let fileURL = packageRoot
        .appendingPathComponent("sources")
        .appendingPathComponent("native-app")
        .appendingPathComponent(file)
    return try String(contentsOf: fileURL, encoding: .utf8)
}

private struct TestFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}
