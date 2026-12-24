// ───────────────────────────────────────────────────────────────
// MODULE: Recent History Window Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import Foundation
import SwiftUI
import TranscriberCore

// MARK: - 2. DASHBOARD PRESENTATION READINESS
struct DashboardPresentationReadiness<Action> {
    private(set) var isReady = false
    private(set) var isInitialLayoutScheduled = false
    private var queuedActions: [Action] = []

    mutating func enqueue(_ action: Action) -> [Action] {
        guard !isReady else { return [action] }
        queuedActions.append(action)
        return []
    }

    mutating func requestInitialLayout() -> Bool {
        guard !isReady, !isInitialLayoutScheduled else { return false }
        isInitialLayoutScheduled = true
        return true
    }

    mutating func completeInitialLayout() -> [Action] {
        isInitialLayoutScheduled = false
        isReady = true
        let actions = queuedActions
        queuedActions.removeAll()
        return actions
    }

    mutating func cancelInitialLayout() {
        isInitialLayoutScheduled = false
    }
}

// MARK: - 3. DASHBOARD WINDOW PRESENTATION
enum DashboardWindowPresentation: Equatable {
    case restored
    case compactMeetingTrailing
}

// MARK: - 4. DASHBOARD WINDOW PLACEMENT
enum DashboardWindowPlacement {
    static func compactTrailingFrame(
        currentFrame: NSRect,
        visibleFrame: NSRect,
        targetFrameWidth: CGFloat
    ) -> NSRect {
        let width = min(targetFrameWidth, visibleFrame.width)
        let height = min(currentFrame.height, visibleFrame.height)
        return NSRect(
            x: visibleFrame.maxX - width,
            y: visibleFrame.maxY - height,
            width: width,
            height: height
        )
    }
}

// MARK: - 5. DASHBOARD FRAME STORE
/// The size and place the person gave the main window, kept for the next start.
struct DashboardFrameStore {
    static let preferenceKey = "dashboard.window.frame.v1"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var saved: NSRect? {
        guard let raw = defaults.string(forKey: Self.preferenceKey) else { return nil }
        let frame = NSRectFromString(raw)
        return frame.width >= 1 && frame.height >= 1 ? frame : nil
    }

    func save(_ frame: NSRect) {
        defaults.set(NSStringFromRect(frame), forKey: Self.preferenceKey)
    }

    /// A frame is kept only for a change the person made and finished. A drag on the top or left
    /// edge moves the window at every step of a live resize, and writing the preference on each
    /// step persists a frame the drag has not finished. The last step saves through
    /// `windowDidEndLiveResize`, so the next launch reads the same frame as before.
    static func savesFrame(isPlacingWindow: Bool, isFullScreen: Bool,
                           holdsCompactFrame: Bool, inLiveResize: Bool) -> Bool {
        !isPlacingWindow && !isFullScreen && !holdsCompactFrame && !inLiveResize
    }

    /// Where the window opens. Without a saved frame it keeps the first start's own. A saved frame
    /// returns to the screen it was on, moved inside when it hangs over an edge. When that screen
    /// is gone or too small, the first start's size is centred on the active screen.
    static func opening(saved: NSRect?, firstStart: NSRect, screens: [NSRect], active: NSRect?) -> NSRect {
        guard let saved else { return firstStart }
        func overlap(_ screen: NSRect) -> CGFloat {
            let shared = screen.intersection(saved)
            return shared.isNull ? 0 : shared.width * shared.height
        }
        if let screen = screens.max(by: { overlap($0) < overlap($1) }), overlap(screen) > 0,
           saved.width <= screen.width, saved.height <= screen.height {
            return ChatWindowFrameStore.clamped(saved, inside: screen)
        }
        guard let active else { return firstStart }
        let size = NSSize(width: min(firstStart.width, active.width), height: min(firstStart.height, active.height))
        return NSRect(x: active.midX - size.width / 2, y: active.midY - size.height / 2,
                      width: size.width, height: size.height)
    }
}

// MARK: - 6. RECENT HISTORY WINDOW CONTROLLER
@MainActor
final class RecentHistoryWindowController: NSObject, NSWindowDelegate {
    typealias ReadyAction = () -> Void

    private let store: DictationStore
    private let controller: TranscriberController
    /// The zoom this window follows. Tests inject an isolated model, so they never touch the live one.
    private let zoom: TranscriberZoom
    private let frames: DashboardFrameStore
    private var window: NSWindow?
    /// True while this controller places the window itself, so only the person's own changes are kept.
    private var isPlacingWindow = false
    /// The narrow frame beside a call holds until the person resizes the window.
    private var holdsCompactFrame = false
    private var isFullScreen = false
    private var keyMonitor: Any?
    private var presentationReadiness = DashboardPresentationReadiness<ReadyAction>()
    /// The dashboard sidebar's one presentation model. The window owns it, so the View menu
    /// command and the window's own toggle buttons change the same state, and it lasts as long
    /// as the window does.
    let sidebarPresentation = DashboardSidebarPresentation()

    var presentationWindow: NSWindow? {
        window
    }

    init(store: DictationStore, controller: TranscriberController, zoom: TranscriberZoom = TranscriberTheme.zoom,
         frames: DashboardFrameStore = DashboardFrameStore()) {
        self.store = store
        self.controller = controller
        self.zoom = zoom
        self.frames = frames
        super.init()
        // The View menu changes the zoom through the model; the window follows what the model posts,
        // the same way the onboarding and feedback windows do, so no caller has to remember to push it.
        NotificationCenter.default.addObserver(
            self, selector: #selector(zoomDidChange(_:)),
            name: TranscriberZoom.didChangeNotification, object: zoom
        )
    }

    @objc private func zoomDidChange(_ notification: Notification) {
        applyZoom()
    }

    func show(
        whenReady readyAction: ReadyAction? = nil,
        presentation: DashboardWindowPresentation = .restored
    ) {
        loadWindow()
        guard let window else { return }
        applyAppearance(to: window)
        controller.syncAppState()
        apply(presentation, to: window)
        if !window.isVisible {
            controller.noteWindowOpened()
        }

        if let readyAction {
            run(presentationReadiness.enqueue(readyAction))
        }
        // A hidden app unhides first and a minimized window comes back before it can become key.
        if NSApplication.shared.isHidden {
            NSApplication.shared.unhide(nil)
        }
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        place {
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
        scheduleInitialOrderedLayoutIfNeeded(for: window)
    }

    private func apply(_ presentation: DashboardWindowPresentation, to window: NSWindow) {
        guard presentation == .compactMeetingTrailing else { return }
        guard let screen = activeScreen(for: window) else { return }

        let currentContentWidth = window.contentRect(forFrameRect: window.frame).width
        let frameChromeWidth = max(0, window.frame.width - currentContentWidth)
        // The window minimum already carries the zoom, so the compact width follows it.
        let targetFrame = DashboardWindowPlacement.compactTrailingFrame(
            currentFrame: window.frame,
            visibleFrame: screen.visibleFrame,
            targetFrameWidth: window.contentMinSize.width + frameChromeWidth
        )
        place { window.setFrame(targetFrame, display: true, animate: window.isVisible) }
        holdsCompactFrame = true
    }

    private func activeScreen(for window: NSWindow?) -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(mouseLocation) } ?? window?.screen ?? NSScreen.main
    }

    /// Runs a change of the window's frame that the person did not make.
    private func place(_ change: () -> Void) {
        let wasPlacing = isPlacingWindow
        isPlacingWindow = true
        defer { isPlacingWindow = wasPlacing }
        change()
    }

    private func saveFrame() {
        guard let window,
              DashboardFrameStore.savesFrame(isPlacingWindow: isPlacingWindow, isFullScreen: isFullScreen,
                                             holdsCompactFrame: holdsCompactFrame, inLiveResize: window.inLiveResize)
        else { return }
        frames.save(window.frame)
    }

    func windowDidMove(_ notification: Notification) { saveFrame() }

    /// A drag of the edge ends in `windowDidEndLiveResize`. This one hears the zoom button and the
    /// tiling commands of the system.
    func windowDidResize(_ notification: Notification) {
        // Every step of a drag, the zoom button, tiling and full screen all end here.
        if let window { reportContentWidth(of: window, frame: window.frame) }
        if window?.inLiveResize != true { keepResize() }
    }

    /// A live resize begins. The width reports of the drag still arrive one by one, but the scale
    /// they add is published once when the drag ends, so the tree is not re-read at every step of
    /// the curve.
    func windowWillStartLiveResize(_ notification: Notification) {
        zoom.liveResizeBegan()
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        zoom.liveResizeEnded()
        keepResize()
    }

    /// Any resize this controller did not make ends the narrow frame beside a call.
    private func keepResize() {
        guard !isPlacingWindow, !isFullScreen else { return }
        holdsCompactFrame = false
        saveFrame()
    }

    func windowWillEnterFullScreen(_ notification: Notification) { isFullScreen = true }
    func windowDidExitFullScreen(_ notification: Notification) { isFullScreen = false }
    func windowDidFailToEnterFullScreen(_ window: NSWindow) { isFullScreen = false }

    func reload() {
        applyThemeAppearance()
        controller.syncAppState()
    }

    /// Called when the theme preference changes, without rebuilding the window.
    func applyThemeAppearance() {
        guard let window else { return }
        applyAppearance(to: window)
    }

    /// Called after a View menu zoom and when the window changes screen. SwiftUI content follows
    /// the observable zoom by itself; only the AppKit minimum, and the window when it is now too
    /// small, needs a push. Never rebuilds the window or its hosting view.
    func applyZoom() {
        // The step alone: see `applyZoomedContentMinimum`.
        place { window?.applyZoomedContentMinimum(base: DashboardWindowLayout.baseContentSize, factor: zoom.step.factor) }
    }

    /// The one place the fluid scale hears a width, so only this window drives it. It is the whole
    /// content width: hiding the sidebar changes nothing, and full screen counts as its own width.
    private func reportContentWidth(of window: NSWindow, frame: NSRect) {
        zoom.windowWidthChanged(to: window.contentRect(forFrameRect: frame).width)
    }

    func windowDidChangeScreen(_ notification: Notification) {
        applyZoom()
    }

    /// AppKit owns appearance for both chrome and hosted SwiftUI content, and the window is
    /// always dark. Do not add a SwiftUI preferredColorScheme override: a second override can
    /// leave the hosting window pinned to a stale appearance.
    ///
    /// No saved appearance is read. The window takes the one dark appearance and the deep window
    /// background, so its chrome and hosted content always match the app.
    private func applyAppearance(to window: NSWindow) {
        window.backgroundColor = TranscriberTheme.backgroundDeepNSColor
        window.appearance = NSAppearance(named: TranscriberTheme.appKitAppearanceName)
    }

    func close() {
        window?.close()
    }

    /// The chosen models changed or became ready. No library row depends on them.
    func updateBackendLabel() {
        controller.publishSettingsState()
    }

    func windowWillClose(_ notification: Notification) {
        // A close in the middle of a drag must not leave the scale held for a resize that ended.
        zoom.liveResizeEnded()
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        controller.noteWindowClosed()
    }

    /// Builds the window and its key monitor without showing it.
    func loadWindow() {
        if window == nil { buildWindow() }
        installKeyMonitor()
    }

    private func buildWindow() {
        let window = NSWindow(
            contentRect: NSRect(x: 180, y: 140, width: 1120, height: 790),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = AppIdentity.displayName
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentMinSize = NSSize(
            width: DashboardWindowLayout.minimumContentWidth,
            height: DashboardWindowLayout.minimumContentHeight
        )
        // A see-through titlebar over a full-size content view: the sidebar and detail columns
        // draw their own backgrounds up to the top edge, so the window has no gray title strip,
        // only the traffic lights over the sidebar, as Raycast's window has. The window is
        // dark-only, so nothing under the titlebar follows a light OS theme.
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.titleVisibility = .hidden
        window.backgroundColor = TranscriberTheme.backgroundDeepNSColor
        applyAppearance(to: window)

        let rootView = DashboardRootView(
            appState: controller.appState,
            controller: controller,
            sidebarPresentation: sidebarPresentation
        )
        let opening = DashboardFrameStore.opening(
            saved: frames.saved, firstStart: window.frame, screens: NSScreen.screens.map(\.visibleFrame),
            active: activeScreen(for: nil)?.visibleFrame)
        // Reported before the content exists, so its first layout already has the right scale.
        reportContentWidth(of: window, frame: opening)
        window.contentView = NSHostingView(rootView: rootView)
        window.setFrame(opening, display: false)

        self.window = window
        // A zoom saved by an earlier launch raises the minimum before the window first shows.
        applyZoom()
    }

    /// Closing the window removes the monitor and keeps the window, so every reopen asks for it again.
    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Shift-Command F arrives as a capital F, and it has to reach the same decision
            // as the plain shortcut does. A shortcut recorder keeps every key.
            guard let self, !self.controller.isCapturingShortcut,
                  event.modifierFlags.contains(.command),
                  event.charactersIgnoringModifiers?.lowercased() == "f",
                  let window = event.window,
                  self.controller.find(from: window, everywhere: event.modifierFlags.contains(.shift)) else {
                return event
            }
            return nil
        }
    }

    private func scheduleInitialOrderedLayoutIfNeeded(for window: NSWindow) {
        guard presentationReadiness.requestInitialLayout() else { return }

        DispatchQueue.main.async { [weak self, weak window] in
            guard let self else { return }
            guard let window, self.window === window else {
                self.presentationReadiness.cancelInitialLayout()
                return
            }

            // An ordered AppKit window can report isVisible == false while a
            // different full-screen Space is active. Its hosting hierarchy is
            // still ready for layout, and feature UI must not wait on occlusion.
            window.contentView?.layoutSubtreeIfNeeded()
            window.contentView?.displayIfNeeded()
            let actions = self.presentationReadiness.completeInitialLayout()
            self.run(actions)
        }
    }

    private func run(_ actions: [ReadyAction]) {
        for action in actions {
            action()
        }
    }
}
