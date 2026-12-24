// ───────────────────────────────────────────────────────────────
// MODULE: App Delegate
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import CloudKit
import Foundation
import Sparkle
import TranscriberCore
#if DEBUG
import SwiftUI
#endif

// MARK: - 2. APP DELEGATE
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate {
    var controller: TranscriberController?
    /// The window that has the keyboard. Tests name one, since a hidden window never becomes key.
    var keyWindow: () -> NSWindow? = { NSApp.keyWindow }
    /// The process-wide zoom. Tests inject an isolated model so they never change it.
    var zoom: TranscriberZoom = TranscriberTheme.zoom
    static let zoomLevelTag = 0x5A4F
    static let sidebarDestinationTag = 0x5344
    /// Where the saved sidebar order is read. Tests inject an isolated suite.
    var sidebarOrderDefaults: UserDefaults = .standard
    private var menuSidebarOrder: String?
    private var sidebarOrderObserver: NSObjectProtocol?
    private var terminationTask: Task<Void, Never>?
    private(set) var updaterController: SPUStandardUpdaterController?
    private let sparkleUpdateDelegate = SparkleUpdateDelegate()
#if DEBUG
    private var componentsWindow: NSWindow?
#endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Before the controller opens the main window, so its first frame has the right scale.
        zoom.followsWindowWidth = true
        TranscriberFocusModality.shared.start()
        installStandardEditMenu()

        TranscriberTelemetry.initialize()
        // Always drain a pending marker; signals now stay local to the Mac.
        DiarizerPreloadDiagnostics().reportInterruptedAttemptIfNeeded()

        do {
            let runtime = try RuntimePaths.resolve()
            AppFonts.registerIfNeeded(runtime: runtime)
            if let appIcon = runtime.appIcon, let image = NSImage(contentsOf: appIcon) {
                NSApplication.shared.applicationIconImage = image
            }
            let controller = LaunchProfiling.measure("controller") { TranscriberController(runtime: runtime) }
            controller.applyAppThemeAppearance()
            sparkleUpdateDelegate.appState = controller.appState
            if Self.hasConfiguredSparkleFeed {
                let updaterController = LaunchProfiling.measure("updater") {
                    SPUStandardUpdaterController(
                        startingUpdater: true,
                        updaterDelegate: sparkleUpdateDelegate,
                        userDriverDelegate: sparkleUpdateDelegate
                    )
                }
                controller.updaterController = updaterController
                self.updaterController = updaterController
            }
            self.controller = controller
            LaunchProfiling.measure("start") { controller.start() }
            // The first frame follows the next turn of the run loop.
            DispatchQueue.main.async { LaunchProfiling.finish() }
            UIInspectionServer.start(controller: controller)
            if controller.appState.config.hasCompletedOnboarding,
               let destination = PermissionRestartResumeStore.shared.consume(
                   fallbackToPermissions: ProcessInfo.processInfo.arguments.contains(ApplicationRelaunch.permissionsArgument)
               ) {
                controller.restorePermissionRestartDestination(destination)
            }
            NSApplication.shared.registerForRemoteNotifications()
        } catch {
            let alert = NSAlert()
            alert.messageText = "\(AppIdentity.displayName) failed to start"
            alert.informativeText = error.localizedDescription
            alert.runModal()
            ApplicationTermination.request()
        }
    }

    func application(
        _ application: NSApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        fputs("[transcriber-native] registered for remote notifications\n", stderr)
    }

    func application(
        _ application: NSApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        fputs("[transcriber-native] failed to register for remote notifications: \(error)\n", stderr)
    }

    func application(_ application: NSApplication, didReceiveRemoteNotification userInfo: [String: Any]) {
        controller?.handleICloudRemoteNotification(userInfo: userInfo)
    }

    /// Best-effort cleanup budget, not a measured duration or the deadlock fix.
    /// The run-loop handoff in ApplicationTermination lets this deadline run.
    private static let shutdownDeadline: TimeInterval = 8

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if terminationTask != nil {
            return .terminateLater
        }
        if let controller {
            if controller.isRelaunchRequested {
                guard controller.prepareRequestedRelaunch() else { return .terminateCancel }
            } else if !controller.shouldTerminateApplication() {
                return .terminateCancel
            }
        }
        guard let controller else { return .terminateNow }

        terminationTask = Task { @MainActor [weak self] in
            let finished = await ShutdownDeadline.run(seconds: Self.shutdownDeadline) {
                await controller.shutdown()
            }
            if !finished {
                fputs("[transcriber-native] shutdown still waiting on step=\(controller.shutdownStep) after \(Self.shutdownDeadline) s; quitting anyway\n", stderr)
            }
            self?.terminationTask = nil
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        Self.handleReopen(
            hasVisibleWindows: flag,
            isMeetingRecording: controller?.appState.isMeetingRecording == true,
            openActiveNotes: { self.controller?.openActiveMeetingNotes() ?? false },
            openHistory: { self.controller?.openHistoryWindow() }
        )
    }

    static func handleReopen(
        hasVisibleWindows: Bool,
        isMeetingRecording: Bool,
        openActiveNotes: () -> Bool,
        openHistory: () -> Void
    ) -> Bool {
        // Preserve the user's current tab when AppKit can bring a window forward.
        guard !hasVisibleWindows else { return true }
        // This menu-bar app manages history manually; AppKit has no untitled
        // document to create when every window is closed.
        guard isMeetingRecording else {
            openHistory()
            return false
        }
        // During native shutdown the recording flag can outlive the active ID.
        if !openActiveNotes() { openHistory() }
        // The meeting reopen has been handled here.
        return false
    }

    private static var hasConfiguredSparkleFeed: Bool {
        guard let feedURL = Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String else {
            return false
        }
        return !feedURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @objc func openPreferences(_ sender: Any?) {
        controller?.openSettingsTab()
    }

    @objc func showAbout(_ sender: Any?) {
        controller?.openSettings(.about)
    }

#if DEBUG
    @objc func showComponentsScreen(_ sender: Any?) {
        if let componentsWindow {
            componentsWindow.makeKeyAndOrderFront(nil)
            return
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: ComponentsScreen()))
        window.title = "Components"
        window.setContentSize(NSSize(width: 960, height: 720))
        window.isReleasedWhenClosed = false
        window.center()
        componentsWindow = window
        window.makeKeyAndOrderFront(nil)
    }
#endif

    @objc func focusSearch(_ sender: Any?) {
        controller?.find(from: keyWindow())
    }

    @objc func toggleDashboardSidebar(_ sender: Any?) {
        controller?.toggleDashboardSidebar()
    }

    @objc func showWhatsNew(_ sender: Any?) {
        controller?.showWhatsNew()
    }

    @objc func checkForUpdates(_ sender: Any?) {
        controller?.checkForUpdates()
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(AppDelegate.stopMeeting(_:)) {
            return Self.meetingCommandsEnabled(isMeetingRecording: controller?.appState.isMeetingRecording == true)
        }
        if menuItem.action == #selector(AppDelegate.discardMeeting(_:)) {
            let isRecording = controller?.appState.isMeetingRecording == true
            menuItem.title = Self.discardMenuTitle(isMeetingRecording: isRecording)
            return Self.discardCommandEnabled(isMeetingRecording: isRecording,
                                              canDiscardProcessing: controller?.latestDiscardableStopMeetingID != nil)
        }
        if menuItem.action == #selector(AppDelegate.toggleDashboardSidebar(_:)) {
            let presentation = controller?.keyDashboardSidebarPresentation
            menuItem.title = DashboardSidebarCommand.menuTitle(isShown: presentation?.isShown ?? true)
            return presentation?.canToggle == true
        }
        if menuItem.action == #selector(AppDelegate.focusSearch(_:)) {
            return controller.map { $0.findOwner(of: keyWindow()) != .nobody } ?? true
        }
        if menuItem.action == #selector(AppDelegate.checkForUpdates(_:)) {
            return updaterController != nil
        }
        // AppKit validates key equivalents too, so the shortcuts stop at the ends of the ladder.
        if menuItem.action == #selector(AppDelegate.zoomIn(_:)) { return zoom.canZoomIn }
        if menuItem.action == #selector(AppDelegate.zoomOut(_:)) { return zoom.canZoomOut }
        if menuItem.action == #selector(AppDelegate.resetZoom(_:)) { return !zoom.isActualSize }
        return true
    }

    static func zoomLevelTitle(_ step: TranscriberZoomStep) -> String { "Zoom Level: \(step.rawValue)%" }

    @objc func zoomIn(_ sender: Any?) {
        zoom.zoomIn()
    }

    @objc func zoomOut(_ sender: Any?) {
        zoom.zoomOut()
    }

    @objc func resetZoom(_ sender: Any?) {
        zoom.reset()
    }

    /// Refreshes the zoom level line each time the View menu opens.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.item(withTag: Self.zoomLevelTag)?.title = Self.zoomLevelTitle(zoom.step)
    }

    @objc func showDictations(_ sender: Any?) {
        controller?.openHistoryWindow(tab: .dictations)
    }

    @objc func showMeetings(_ sender: Any?) {
        controller?.openHistoryWindow(tab: .meetings)
    }

    @objc func showSidebarDestination(_ sender: Any?) {
        guard let raw = (sender as? NSMenuItem)?.representedObject as? String,
              let tab = DashboardTab.restored(raw) else { return }
        controller?.openSidebarDestination(tab)
    }

    static func meetingCommandsEnabled(isMeetingRecording: Bool) -> Bool {
        // Command-period belongs to modal cancellation while an alert is open.
        isMeetingRecording && NSApp.modalWindow == nil
            && !NSApp.windows.contains { $0.attachedSheet != nil }
    }

    @objc func stopMeeting(_ sender: Any?) {
        guard Self.meetingCommandsEnabled(isMeetingRecording: controller?.appState.isMeetingRecording == true) else { return }
        controller?.requestStopMeetingRecording()
    }

    /// While a recording runs the item stops and discards it. After a plain Stop, until the
    /// meeting's notes are saved, the same item discards it and stops its processing.
    static func discardMenuTitle(isMeetingRecording: Bool) -> String {
        isMeetingRecording ? MeetingDiscardCopy.menuTitle : MeetingDiscardCopy.processingMenuTitle
    }

    static func discardCommandEnabled(isMeetingRecording: Bool, canDiscardProcessing: Bool) -> Bool {
        meetingCommandsEnabled(isMeetingRecording: isMeetingRecording || canDiscardProcessing)
    }

    @objc func discardMeeting(_ sender: Any?) {
        let isRecording = controller?.appState.isMeetingRecording == true
        let processingID = controller?.latestDiscardableStopMeetingID
        guard Self.discardCommandEnabled(isMeetingRecording: isRecording, canDiscardProcessing: processingID != nil) else { return }
        if isRecording {
            controller?.discardMeetingWithConfirmation()
        } else if let processingID {
            controller?.discardProcessingMeetingWithConfirmation(id: processingID)
        }
    }

    private func installStandardEditMenu() {
        let menus = standardMenus()
        NSApp.windowsMenu = menus.windowMenu
        NSApp.mainMenu = menus.mainMenu
        // A drag in the sidebar saves a new order; the View menu keys follow it.
        sidebarOrderObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshDestinationItems() }
        }
    }

    /// Renumbers the View menu's destination items when the saved sidebar order changed.
    func refreshDestinationItems(in mainMenu: NSMenu? = NSApp.mainMenu) {
        guard currentSidebarOrder != menuSidebarOrder,
              let viewMenu = mainMenu?.item(withTitle: "View")?.submenu else { return }
        addDestinationItems(to: viewMenu)
    }

    private var currentSidebarOrder: String {
        sidebarOrderDefaults.string(forKey: SidebarOrder.preferenceKey) ?? ""
    }

    func standardMenus() -> (mainMenu: NSMenu, windowMenu: NSMenu) {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        let aboutItem = NSMenuItem(
            title: "About \(AppIdentity.displayName)",
            action: #selector(AppDelegate.showAbout(_:)),
            keyEquivalent: ""
        )
        aboutItem.target = self
        appMenu.addItem(aboutItem)
        let whatsNewItem = NSMenuItem(
            title: "What's New in \(AppIdentity.displayName)",
            action: #selector(AppDelegate.showWhatsNew(_:)),
            keyEquivalent: ""
        )
        whatsNewItem.target = self
        appMenu.addItem(whatsNewItem)
        let updatesItem = NSMenuItem(
            title: "Check for Updates…",
            action: #selector(AppDelegate.checkForUpdates(_:)),
            keyEquivalent: ""
        )
        updatesItem.target = self
        appMenu.addItem(updatesItem)
        appMenu.addItem(.separator())
        let settingsItem = NSMenuItem(
            title: "Settings…",
            action: #selector(AppDelegate.openPreferences(_:)),
            keyEquivalent: ","
        )
        settingsItem.target = self
        appMenu.addItem(settingsItem)
        appMenu.addItem(.separator())
        let servicesMenu = NSMenu(title: "Services")
        NSApplication.shared.servicesMenu = servicesMenu
        let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
        servicesItem.submenu = servicesMenu
        appMenu.addItem(servicesItem)
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "Hide \(AppIdentity.displayName)",
            action: #selector(NSApplication.hide(_:)),
            keyEquivalent: "h"
        )
        let hideOthersItem = NSMenuItem(
            title: "Hide Others",
            action: #selector(NSApplication.hideOtherApplications(_:)),
            keyEquivalent: "h"
        )
        hideOthersItem.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthersItem)
        appMenu.addItem(
            withTitle: "Show All",
            action: #selector(NSApplication.unhideAllApplications(_:)),
            keyEquivalent: ""
        )
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "Quit \(AppIdentity.displayName)",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")

        let redo = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(redo)

        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Delete", action: #selector(NSText.delete(_:)), keyEquivalent: "")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenu.addItem(.separator())
        let findItem = NSMenuItem(
            title: "Find",
            action: #selector(AppDelegate.focusSearch(_:)),
            keyEquivalent: "f"
        )
        findItem.target = self
        editMenu.addItem(findItem)

        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        let viewMenuItem = NSMenuItem(title: "View", action: nil, keyEquivalent: "")
        let viewMenu = NSMenu(title: "View")
        addDestinationItems(to: viewMenu)
        addSidebarItem(to: viewMenu)
        addZoomItems(to: viewMenu)
#if DEBUG
        viewMenu.addItem(.separator())
        let componentsItem = NSMenuItem(title: "Design System Components", action: #selector(showComponentsScreen(_:)), keyEquivalent: "")
        componentsItem.target = self
        viewMenu.addItem(componentsItem)
#endif
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        let meetingMenuItem = NSMenuItem(title: "Meeting", action: nil, keyEquivalent: "")
        let meetingMenu = NSMenu(title: "Meeting")
        let stopMeetingItem = NSMenuItem(
            title: "Stop Recording",
            action: #selector(AppDelegate.stopMeeting(_:)),
            keyEquivalent: "."
        )
        stopMeetingItem.keyEquivalentModifierMask = [.command]
        stopMeetingItem.target = self
        meetingMenu.addItem(stopMeetingItem)
        // Discard sits apart from Stop behind a separator and is never an Option alternate of
        // it, which would draw it in Stop's own slot while Option is held.
        meetingMenu.addItem(.separator())
        let discardMeetingItem = NSMenuItem(
            title: MeetingDiscardCopy.menuTitle,
            action: #selector(AppDelegate.discardMeeting(_:)),
            keyEquivalent: "."
        )
        discardMeetingItem.keyEquivalentModifierMask = [.command, .option]
        discardMeetingItem.target = self
        meetingMenu.addItem(discardMeetingItem)
        meetingMenuItem.submenu = meetingMenu
        mainMenu.addItem(meetingMenuItem)

        let windowMenuItem = NSMenuItem(title: "Window", action: nil, keyEquivalent: "")
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(
            withTitle: "Minimize",
            action: #selector(NSWindow.performMiniaturize(_:)),
            keyEquivalent: "m"
        )
        windowMenu.addItem(
            withTitle: "Zoom",
            action: #selector(NSWindow.performZoom(_:)),
            keyEquivalent: ""
        )
        windowMenu.addItem(.separator())
        windowMenu.addItem(
            withTitle: "Close Window",
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        windowMenu.addItem(.separator())
        windowMenu.addItem(
            withTitle: "Bring All to Front",
            action: #selector(NSApplication.arrangeInFront(_:)),
            keyEquivalent: ""
        )
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)
        return (mainMenu, windowMenu)
    }

    /// One item per numbered sidebar row, in sidebar order, with the key the row shows on hover.
    /// Dictations and Meetings keep their own commands; the rest open their destination as the
    /// row does. A rebuild replaces the earlier items in place, at the top of the menu.
    private func addDestinationItems(to viewMenu: NSMenu) {
        let saved = currentSidebarOrder
        menuSidebarOrder = saved
        viewMenu.items.filter { $0.tag == Self.sidebarDestinationTag }.forEach(viewMenu.removeItem)
        for (index, (tab, shortcut)) in SidebarShortcuts.destinations(in: saved).enumerated() {
            guard case .character(let key) = shortcut.key else { continue }
            let action: Selector
            switch tab {
            case .dictations: action = #selector(AppDelegate.showDictations(_:))
            case .meetings: action = #selector(AppDelegate.showMeetings(_:))
            default: action = #selector(AppDelegate.showSidebarDestination(_:))
            }
            let item = NSMenuItem(title: tab.sidebarLabel, action: action, keyEquivalent: key)
            item.keyEquivalentModifierMask = [.command]
            item.representedObject = tab.rawValue
            item.target = self
            item.tag = Self.sidebarDestinationTag
            viewMenu.insertItem(item, at: index)
        }
    }

    /// Show or hide the dashboard sidebar, with the macOS Control-Command-S key. It sits below
    /// the destinations, so a destination rebuild that inserts at the top leaves it in place.
    private func addSidebarItem(to viewMenu: NSMenu) {
        viewMenu.addItem(.separator())
        let item = NSMenuItem(
            title: DashboardSidebarCommand.menuTitle(isShown: true),
            action: #selector(AppDelegate.toggleDashboardSidebar(_:)),
            keyEquivalent: DashboardSidebarCommand.menuKeyEquivalent
        )
        item.keyEquivalentModifierMask = DashboardSidebarCommand.menuModifierMask
        item.target = self
        viewMenu.addItem(item)
    }

    /// Browser zoom commands. None is titled "Zoom", which stays the Window menu's resize command.
    private func addZoomItems(to viewMenu: NSMenu) {
        viewMenu.addItem(.separator())

        // Shown as Command +, typed as Command Shift = on a US layout.
        let zoomInItem = NSMenuItem(title: "Zoom In", action: #selector(AppDelegate.zoomIn(_:)), keyEquivalent: "+")
        zoomInItem.keyEquivalentModifierMask = [.command]
        zoomInItem.target = self
        viewMenu.addItem(zoomInItem)

        // Command = without Shift, the way browsers accept it, through a hidden alternate.
        let zoomInPlainItem = NSMenuItem(title: "Zoom In", action: #selector(AppDelegate.zoomIn(_:)), keyEquivalent: "=")
        zoomInPlainItem.keyEquivalentModifierMask = [.command]
        zoomInPlainItem.isHidden = true
        zoomInPlainItem.allowsKeyEquivalentWhenHidden = true
        zoomInPlainItem.target = self
        viewMenu.addItem(zoomInPlainItem)

        let zoomOutItem = NSMenuItem(title: "Zoom Out", action: #selector(AppDelegate.zoomOut(_:)), keyEquivalent: "-")
        zoomOutItem.keyEquivalentModifierMask = [.command]
        zoomOutItem.target = self
        viewMenu.addItem(zoomOutItem)

        let actualSizeItem = NSMenuItem(title: "Actual Size", action: #selector(AppDelegate.resetZoom(_:)), keyEquivalent: "0")
        actualSizeItem.keyEquivalentModifierMask = [.command]
        actualSizeItem.target = self
        viewMenu.addItem(actualSizeItem)

        let levelItem = NSMenuItem(title: Self.zoomLevelTitle(zoom.step), action: nil, keyEquivalent: "")
        levelItem.isEnabled = false
        levelItem.tag = Self.zoomLevelTag
        viewMenu.addItem(levelItem)
        viewMenu.delegate = self
    }
}

// MARK: - 3. SPARKLE UPDATE DELEGATE
@MainActor
final class SparkleUpdateDelegate: NSObject, SPUUpdaterDelegate, SPUStandardUserDriverDelegate {
    weak var appState: AppState?
    private var lastPresentedAt: Date?
    private var updateCycleGeneration = 0

    func updater(_ updater: SPUUpdater, mayPerform updateCheck: SPUUpdateCheck) throws {
        updateCycleGeneration += 1
        let generation = updateCycleGeneration
        let restoreStatus = recoverableUpdateStatus(appState?.sparkleUpdateStatus ?? .idle)
        appState?.sparkleUpdateStatus = .checking
        restoreStaleUpdateCheck(generation: generation, to: restoreStatus)
    }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        finishUpdateCheck(with: .available(version: item.displayVersionString))
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: Error) {
        let nsError = error as NSError
        if UpdateFailureGuidance.isNoUpdateError(nsError) {
            finishUpdateCheck(with: .upToDate)
        } else {
            finishUpdateCheck(with: .failed(message: nsError.localizedDescription))
        }
    }

    func updater(_ updater: SPUUpdater, didDownloadUpdate item: SUAppcastItem) {
        finishUpdateCheck(with: .downloaded(version: item.displayVersionString))
    }

    func updater(_ updater: SPUUpdater, willInstallUpdate item: SUAppcastItem) {
        finishUpdateCheck(with: .installing(version: item.displayVersionString))
    }

    func updater(_ updater: SPUUpdater, userDidMake choice: SPUUserUpdateChoice, forUpdate item: SUAppcastItem, state: SPUUserUpdateState) {
        switch choice {
        case .install:
            finishUpdateCheck(with: .installing(version: item.displayVersionString))
        case .dismiss where state.stage == .downloaded:
            finishUpdateCheck(with: .downloaded(version: item.displayVersionString))
        case .dismiss:
            finishUpdateCheck(with: .available(version: item.displayVersionString))
        case .skip:
            finishUpdateCheck(with: .idle)
        @unknown default:
            finishUpdateCheck(with: .available(version: item.displayVersionString))
        }
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        let nsError = error as NSError
        if UpdateFailureGuidance.isNoUpdateError(nsError) {
            finishUpdateCheck(with: .upToDate)
            return
        }

        finishUpdateCheck(with: .failed(message: nsError.localizedDescription))
        guard UpdateFailureGuidance.shouldShowFallback(for: nsError) else { return }

        // Sparkle shows its own error alert first. Delay briefly so this
        // recovery path appears after the generic updater failure alert.
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            self?.showManualInstallGuidance()
        }
    }

    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: Error?) {
        appState?.sparkleLastCheckedAt = Date()
        guard let error else { return }
        let nsError = error as NSError
        // didAbortWithError is the primary error callback; this keeps the
        // final-cycle handler self-contained for any Sparkle path that ends here.
        if UpdateFailureGuidance.isNoUpdateError(nsError) {
            finishUpdateCheck(with: .upToDate)
        } else {
            finishUpdateCheck(with: .failed(message: nsError.localizedDescription))
        }
    }

    private func finishUpdateCheck(with status: SparkleUpdateStatus) {
        updateCycleGeneration += 1
        appState?.sparkleUpdateStatus = status
    }

    private func restoreStaleUpdateCheck(generation: Int, to restoreStatus: SparkleUpdateStatus) {
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard let self, self.updateCycleGeneration == generation else { return }
            guard case .checking = self.appState?.sparkleUpdateStatus else { return }
            self.finishUpdateCheck(with: restoreStatus)
        }
    }

    private func recoverableUpdateStatus(_ status: SparkleUpdateStatus) -> SparkleUpdateStatus {
        switch status {
        case .checking, .busy:
            return .idle
        default:
            return status
        }
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool,
        forUpdate update: SUAppcastItem,
        state: SPUUserUpdateState
    ) {
        guard handleShowingUpdate else { return }
        activateBeforeSparklePresentsUI()
    }

    nonisolated func standardUserDriverWillShowModalAlert() {
        activateBeforeSparklePresentsUI()
    }

    private func showManualInstallGuidance() {
        if let lastPresentedAt, Date().timeIntervalSince(lastPresentedAt) < 60 {
            return
        }
        lastPresentedAt = Date()

        let alert = NSAlert()
        alert.messageText = "Update did not finish"
        alert.informativeText = UpdateFailureGuidance.message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open Download Page")
        alert.addButton(withTitle: "OK")

        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: UpdateFailureGuidance.downloadPageURLString) {
            NSWorkspace.shared.open(url)
        }
    }

    private nonisolated func activateBeforeSparklePresentsUI() {
        if Thread.isMainThread {
            MainActor.assumeIsolated {
                Self.activateApplicationForSparkle()
            }
        } else {
            // Sparkle calls this immediately before presenting update UI.
            // Complete activation before returning so LSUIElement update
            // prompts are ordered in front of the current app. This block only
            // performs AppKit activation and does not wait on Sparkle work.
            DispatchQueue.main.sync {
                MainActor.assumeIsolated {
                    Self.activateApplicationForSparkle()
                }
            }
        }
    }

    @MainActor
    private static func activateApplicationForSparkle() {
        // Sparkle UI is opened from an LSUIElement menu-bar app. This is a
        // user-initiated update action, so use strong activation even though
        // AppKit deprecated the argumented API on macOS 14.
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}

// MARK: - 4. UPDATE FAILURE GUIDANCE
enum UpdateFailureGuidance {
    private static let noUpdateErrorCode = 1001

    static let downloadPageURLString = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app/releases"

    static let message = """
    Please quit \(AppIdentity.displayName), reopen it from Applications, and try the update once more.

    If this keeps happening, download the latest DMG and replace \(AppIdentity.displayName) manually. This can happen when the local updater cannot finish preparing or replacing the app.
    """

    static func isNoUpdateError(_ error: NSError) -> Bool {
        guard error.domain == SUSparkleErrorDomain else { return false }
        if error.code == noUpdateErrorCode { return true }
        return error.userInfo[SPUNoUpdateFoundReasonKey] != nil
    }

    static func shouldShowFallback(for error: NSError) -> Bool {
        guard error.domain == SUSparkleErrorDomain else { return false }

        let installStageCodes: Set<Int> = [
            // SUFileCopyFailure
            4000,
            // SUAuthenticationFailure
            4001,
            // SUMissingUpdateError
            4002,
            // SUMissingInstallerToolError
            4003,
            // SURelaunchError
            4004,
            // SUInstallationError
            4005,
            // SUNotValidUpdateError
            4009,
            // SUAgentInvalidationError
            4010,
            // SUInstallationWriteNoPermissionError
            4012,
            // SUInstallationTranslocationError
            4013,
        ]

        return installStageCodes.contains(error.code)
    }
}
