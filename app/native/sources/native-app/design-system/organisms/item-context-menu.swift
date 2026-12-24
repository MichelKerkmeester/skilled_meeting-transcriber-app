// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Item Context Menu
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The secondary-click path for every list item that has item actions: one window-level
// registry for right clicks and Control-clicks, one placement rule, one presenter and one
// modifier that surfaces hand only their own item sections.
// MARK: - 1. IMPORTS
import AppKit
import Observation
import SwiftUI

// MARK: - 2. REQUEST AND PLACEMENT
/// One open anchored menu: the item it belongs to, the sections it shows, where the item sits
/// in the window's top-left space and the click point's x for the panel's left edge.
struct TranscriberContextMenuRequest: Identifiable {
    let id = UUID()
    let itemID: String
    let title: String
    let sections: [TranscriberActionSection]
    let anchor: CGRect
    let pointX: CGFloat
    var onClose: (() -> Void)? = nil
    /// The field prompt on the first page, such as "Search models…".
    var placeholder: String = "Search actions…"
    /// The key line under the list.
    var footer: String? = nil
    /// A wider panel in unzoomed points, for rows that carry badges, such as a model picker.
    var width: CGFloat? = nil
    /// A first-run tip above the list.
    var notice: TranscriberActionPanelNotice? = nil
    /// The filter field's VoiceOver name.
    var queryLabel: String = "Search for actions"
    /// What the list says when the filter matches nothing.
    var emptyMessage: String = TranscriberActionPanelEmpty.defaultMessage
    /// True for an item of a floating surface, whose menu keeps the size of 100 percent.
    var staysActualSize = false
}

/// Where the anchored panel sits and whether it flipped above its item.
struct TranscriberContextMenuPlacement: Equatable {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat
    let isFlipped: Bool
}

/// The anchored panel placement: below the item with a small gap, flipped above when only there
/// is room, else cut to the larger side, and always inside the window.
enum TranscriberContextMenuLayout {
    static let gap: CGFloat = 2
    static let margin: CGFloat = 12

    static func place(
        anchor: CGRect,
        container: CGRect,
        pointX: CGFloat,
        measuredHeight: CGFloat? = nil,
        panelWidth: CGFloat = TranscriberListMetrics.actionPanelWidth,
        panelMaxHeight: CGFloat = TranscriberListMetrics.actionPanelMaxHeight
    ) -> TranscriberContextMenuPlacement {
        let height = min(max(measuredHeight ?? panelMaxHeight, 0), panelMaxHeight)
        let minX = container.minX + margin
        let maxX = max(minX, container.maxX - margin - panelWidth)
        let x = min(max(pointX, minX), maxX)
        let below = anchor.maxY + gap
        let top = container.minY + margin
        let roomBelow = container.maxY - margin - below
        let roomAbove = anchor.minY - gap - top
        func placed(_ y: CGFloat, _ height: CGFloat, flipped: Bool) -> TranscriberContextMenuPlacement {
            TranscriberContextMenuPlacement(x: x, y: y, width: panelWidth, height: height, isFlipped: flipped)
        }
        if height <= roomBelow { return placed(below, height, flipped: false) }
        if height <= roomAbove { return placed(anchor.minY - gap - height, height, flipped: true) }
        // Neither side holds it, so the list scrolls on the larger one and leaves its item free.
        if max(roomBelow, roomAbove) >= TranscriberListMetrics.minimumActionPanelListHeight {
            return roomBelow >= roomAbove ? placed(below, roomBelow, flipped: false)
                : placed(top, roomAbove, flipped: true)
        }
        return placed(top, max(min(height, container.height - 2 * margin), 0), flipped: true)
    }

    /// The panel's height before it is measured, from its rows, headers and dividers, so the first
    /// placement already knows whether a short menu fits below and never flips and then drops back.
    static func estimatedHeight(of sections: [TranscriberActionSection], hasNotice: Bool = false) -> CGFloat {
        let scroll = TranscriberActionPanelLogic.estimatedListHeight(of: sections)
        return TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline + scroll
            + extraHeight(of: sections, hasNotice: hasNotice)
    }

    /// The parts outside the scrolling list: the notice above it and the preview under it. They
    /// raise the panel's height cap too, so a tip never pushes rows out of the cap.
    static func extraHeight(of sections: [TranscriberActionSection], hasNotice: Bool) -> CGFloat {
        let preview = sections.contains { $0.actions.contains { $0.preview != nil } }
        return (hasNotice ? TranscriberListMetrics.actionPanelNoticeHeight : 0)
            + (preview ? TranscriberListMetrics.actionPanelPreviewHeight : 0)
    }

    /// A group header line: metadata text with its top and bottom padding.
    static let headerHeight: CGFloat = 23
    /// The padding the panel draws above and below a hairline, so expected row edges match drawn ones.
    static let dividerPadding: CGFloat = TranscriberListMetrics.actionPanelPadding

    /// A scroll closes the menu unless it lands on the panel itself, whose own list scrolls.
    static func scrollDismisses(at point: CGPoint, panelFrame: CGRect?) -> Bool {
        guard let panelFrame else { return true }
        return !panelFrame.contains(point)
    }
}

// MARK: - 3. SECONDARY CLICK REGISTRY
/// Every visible secondary-click region of one window registers here. One local event monitor
/// per window resolves the topmost region under the press, so a long list keeps no per-row monitor.
@MainActor
final class TranscriberSecondaryClickRegistry {
    static let shared = TranscriberSecondaryClickRegistry()

    struct Registration {
        let id: UUID
        let itemID: String
        var frame: CGRect
        var windowID: ObjectIdentifier?
        var frameProvider: (@MainActor () -> CGRect?)?
        var onPress: (CGRect, CGPoint) -> Void

        @MainActor
        func currentFrame() -> CGRect? {
            frameProvider?() ?? frame
        }
    }

    private struct WeakWindow {
        weak var value: NSWindow?
        init(_ value: NSWindow) { self.value = value }
    }

    private(set) var registrations: [Registration] = []
    private var monitors: [ObjectIdentifier: (window: WeakWindow, token: Any)] = [:]

    /// A right press while the primary button is already down belongs to a drag, not a menu.
    var isDragSessionActive: () -> Bool = {
        NSEvent.pressedMouseButtons & 0x1 != 0
    }

    static func contentHeight(of window: NSWindow) -> CGFloat {
        window.contentView?.bounds.height ?? window.contentRect(forFrameRect: window.frame).height
    }

    @discardableResult
    func register(
        id: UUID = UUID(),
        itemID: String = "",
        frame: CGRect,
        window: NSWindow? = nil,
        frameProvider: (@MainActor () -> CGRect?)? = nil,
        onPress: @escaping (CGRect, CGPoint) -> Void
    ) -> UUID {
        let windowID = window.map { ObjectIdentifier($0) }
        let registration = Registration(id: id, itemID: itemID, frame: frame, windowID: windowID,
                                        frameProvider: frameProvider, onPress: onPress)
        if let index = registrations.firstIndex(where: { $0.id == id }) {
            registrations[index] = registration
        } else {
            registrations.append(registration)
        }
        if let window { attach(to: window) }
        return id
    }

    func unregister(_ id: UUID) {
        guard let index = registrations.firstIndex(where: { $0.id == id }) else { return }
        let windowID = registrations[index].windowID
        registrations.remove(at: index)
        if registrations.isEmpty {
            removeAllMonitors()
        } else if let windowID {
            removeMonitorIfUnused(windowID)
        }
    }

    func unregister(itemID: String) {
        for registration in registrations where registration.itemID == itemID {
            unregister(registration.id)
        }
    }

    /// The topmost region under a point: later registrations win over earlier ones.
    func topmostRegion(at point: CGPoint, in window: NSWindow? = nil) -> Registration? {
        let windowID = window.map { ObjectIdentifier($0) }
        return registrations.last { registration in
            if let windowID, registration.windowID != windowID { return false }
            return registration.currentFrame()?.contains(point) ?? false
        }
    }

    /// Runs the topmost region under a press. A press during a drag or in no region is ignored.
    @discardableResult
    func press(at point: CGPoint, in window: NSWindow? = nil, isSecondaryButton: Bool = true) -> Bool {
        if isSecondaryButton, isDragSessionActive() { return false }
        guard let region = topmostRegion(at: point, in: window),
              let frame = region.currentFrame() else { return false }
        region.onPress(frame, point)
        return true
    }

    /// Opens the menu of an item from its accessibility custom action, anchored at its leading edge.
    @discardableResult
    func trigger(itemID: String) -> Bool {
        guard let region = registrations.last(where: { $0.itemID == itemID }),
              let frame = region.currentFrame() else { return false }
        region.onPress(frame, CGPoint(x: frame.minX, y: frame.midY))
        return true
    }

    func attach(to window: NSWindow) {
        let key = ObjectIdentifier(window)
        guard monitors[key] == nil else { return }
        let token = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { [weak self, weak window] event in
            guard let self, let window, event.window === window else { return event }
            return MainActor.assumeIsolated {
                self.handle(event, in: window) ? nil : event
            }
        }
        monitors[key] = (WeakWindow(window), token)
    }

    private func removeAllMonitors() {
        for entry in monitors.values {
            NSEvent.removeMonitor(entry.token)
        }
        monitors.removeAll()
    }

    private func removeMonitorIfUnused(_ windowID: ObjectIdentifier) {
        guard !registrations.contains(where: { $0.windowID == windowID }) else { return }
        if let entry = monitors.removeValue(forKey: windowID) {
            NSEvent.removeMonitor(entry.token)
        }
    }

    private func handle(_ event: NSEvent, in window: NSWindow) -> Bool {
        let isRightClick = event.type == .rightMouseDown
        let isControlClick = event.type == .leftMouseDown && event.modifierFlags.contains(.control)
        guard isRightClick || isControlClick else { return false }
        if Self.isTextRange(at: event.locationInWindow, in: window) { return false }
        let height = Self.contentHeight(of: window)
        let point = CGPoint(x: event.locationInWindow.x, y: height - event.locationInWindow.y)
        return press(at: point, in: window, isSecondaryButton: isRightClick)
    }

    /// A right click on selectable text keeps the system menu with Copy and Select All.
    private static func isTextRange(at windowPoint: NSPoint, in window: NSWindow) -> Bool {
        guard let content = window.contentView else { return false }
        let point = content.convert(windowPoint, from: nil)
        var view = content.hitTest(point)
        while let current = view {
            if current is NSTextView || current is NSTextField { return true }
            view = current.superview
        }
        return false
    }
}

// MARK: - 4. SECONDARY CLICK REGION
/// A background AppKit view that reports its window frame to the registry but takes no hit test,
/// so primary clicks, double clicks and drags still reach the SwiftUI row underneath.
struct TranscriberSecondaryClickRegion: NSViewRepresentable {
    let itemID: String
    let onPress: (CGRect, CGPoint, NSWindow?) -> Void

    func makeNSView(context: Context) -> RegionView {
        let view = RegionView()
        view.itemID = itemID
        view.onPress = onPress
        return view
    }

    func updateNSView(_ view: RegionView, context: Context) {
        view.itemID = itemID
        view.onPress = onPress
        view.syncRegistration()
    }

    static func dismantleNSView(_ view: RegionView, coordinator: ()) {
        view.tearDown()
    }

    @MainActor
    final class RegionView: NSView {
        var itemID = ""
        var onPress: ((CGRect, CGPoint, NSWindow?) -> Void)?
        private var registrationID: UUID?
        private weak var registeredWindow: NSWindow?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            syncRegistration()
        }

        override func layout() {
            super.layout()
            syncRegistration()
        }

        func syncRegistration() {
            guard let window, let onPress else {
                tearDown()
                return
            }
            let rect = convert(bounds, to: nil)
            let height = TranscriberSecondaryClickRegistry.contentHeight(of: window)
            let frame = CGRect(x: rect.minX, y: height - rect.maxY, width: rect.width, height: rect.height)
            let id = registrationID ?? UUID()
            registrationID = id
            registeredWindow = window
            let provider: @MainActor () -> CGRect? = { [weak self] in
                guard let self, let window = self.window else { return nil }
                let live = self.convert(self.bounds, to: nil)
                let liveHeight = TranscriberSecondaryClickRegistry.contentHeight(of: window)
                return CGRect(x: live.minX, y: liveHeight - live.maxY, width: live.width, height: live.height)
            }
            // The press carries the region's own window, so the menu opens in that window's coordinator.
            let press: (CGRect, CGPoint) -> Void = { [weak self] anchor, point in
                onPress(anchor, point, self?.window)
            }
            TranscriberSecondaryClickRegistry.shared.register(id: id, itemID: itemID, frame: frame, window: window,
                                                         frameProvider: provider, onPress: press)
        }

        func tearDown() {
            if let registrationID {
                TranscriberSecondaryClickRegistry.shared.unregister(registrationID)
            }
            registrationID = nil
            registeredWindow = nil
        }
    }
}

// MARK: - 5. COORDINATOR
/// The one open anchored menu of a window: a single optional request and the shared action
/// panel state. Opening a second request replaces the first. Each window has its own, so a menu
/// opened in the chat window or a sheet draws there and nowhere else.
@MainActor
@Observable
final class TranscriberContextMenuCoordinator {
    /// The coordinator of a window, made on first use. A view not yet in a window gets a detached
    /// one that no region can open.
    static func coordinator(for window: NSWindow?) -> TranscriberContextMenuCoordinator {
        TranscriberContextMenuCoordinators.coordinator(for: window)
    }

    /// True while any window shows an anchored menu, so list keys yield to the menu's own keys.
    static var isAnyOpen: Bool {
        TranscriberContextMenuCoordinators.all.contains { $0.isOpen }
    }

    static func closeAll() {
        for coordinator in TranscriberContextMenuCoordinators.all {
            coordinator.close()
        }
    }

    private(set) var request: TranscriberContextMenuRequest?
    var panel = TranscriberActionPanelState()
    /// The window this coordinator belongs to, which turns the press point into screen space.
    weak var hostWindow: NSWindow?

    var isOpen: Bool {
        request != nil && panel.isOpen
    }

    var selectedID: String? {
        guard let request = request else { return nil }
        return panel.selectedID(root: request.sections)
    }

    func open(_ newRequest: TranscriberContextMenuRequest) {
        if let previous = request {
            request = nil
            panel.close()
            previous.onClose?()
        }
        request = newRequest
        panel.open()
        panel.selection = TranscriberActionPanelLogic.startID(in: newRequest.sections, query: "")
    }

    func close() {
        guard request != nil else { return }
        let onClose = request?.onClose
        panel.close()
        request = nil
        onClose?()
    }

    func back() {
        guard request != nil else { return }
        panel.back()
        if !panel.isOpen {
            let onClose = request?.onClose
            request = nil
            onClose?()
        }
    }

    func setQuery(_ query: String) {
        guard panel.query != query else { return }
        panel.query = query
        panel.selection = nil
    }

    /// Runs an action through the panel state. A page stays open and returns nil; a leaf action
    /// closes the menu once and returns the action for the surface to perform.
    @discardableResult
    func run(_ action: TranscriberAction) -> TranscriberAction? {
        guard isOpen else { return nil }
        guard let performed = panel.run(action) else { return nil }
        let onClose = request?.onClose
        request = nil
        onClose?()
        return performed
    }

    func handleKey(_ command: TranscriberListCommand) -> Bool {
        guard let request = request, isOpen else { return false }
        let root = request.sections
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return true
        case .activate:
            guard let current = selectedID,
                  let action = TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) else { return true }
            if let performed = run(action) { performed.perform() }
            return true
        case .escape:
            back()
            return true
        case .itemMenu:
            return true
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.actionsShortcut {
                close()
                return true
            }
            let selected = selectedID.flatMap { id in
                TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first { $0.id == id }
            }
            // Command-Return runs the highlighted row's second command, such as "make default".
            if shortcut == TranscriberShortcut(key: .returnKey, [.command]) {
                guard let selected, selected.isEnabled, let alternate = selected.alternate else { return true }
                close()
                alternate.perform()
                return true
            }
            // Right opens the highlighted row's page and Left comes back, the submenu keys of a
            // menu. They arrive only while the field is empty, so a query keeps its caret keys.
            if shortcut == TranscriberShortcut(key: .rightArrow) {
                guard let selected, selected.isEnabled else { return true }
                if let detail = selected.detail {
                    panel.openPage(title: detail.title, sections: detail.sections)
                } else if let children = selected.children {
                    panel.openPage(title: selected.title.replacingOccurrences(of: "…", with: ""), sections: children,
                                   filtersPage: selected.filtersPage)
                }
                return true
            }
            if shortcut == TranscriberShortcut(key: .leftArrow) {
                if !panel.pages.isEmpty { panel.back() }
                return true
            }
            if let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) {
                if let performed = run(action) { performed.perform() }
                return true
            }
            return false
        }
    }
}

/// The table of coordinators by window. A closed window's entry is dropped on the next lookup.
@MainActor
enum TranscriberContextMenuCoordinators {
    private struct Entry {
        weak var window: NSWindow?
        let coordinator: TranscriberContextMenuCoordinator
    }

    private static var entries: [ObjectIdentifier: Entry] = [:]
    private static let detached = TranscriberContextMenuCoordinator()

    static var all: [TranscriberContextMenuCoordinator] {
        [detached] + entries.values.filter { $0.window != nil }.map(\.coordinator)
    }

    static func coordinator(for window: NSWindow?) -> TranscriberContextMenuCoordinator {
        guard let window else { return detached }
        entries = entries.filter { $0.value.window != nil }
        let key = ObjectIdentifier(window)
        if let entry = entries[key], entry.window === window { return entry.coordinator }
        let coordinator = TranscriberContextMenuCoordinator()
        coordinator.hostWindow = window
        entries[key] = Entry(window: window, coordinator: coordinator)
        return coordinator
    }
}

// MARK: - 6. DISMISS OBSERVER
/// Closes an open anchored menu on a scroll, window resize, window resign or sheet presentation.
struct TranscriberContextMenuDismissObserver: NSViewRepresentable {
    let isActive: Bool
    /// The panel in the window's top-left space; a scroll over it scrolls its list instead.
    var panelFrame: CGRect? = nil
    let onDismiss: () -> Void

    func makeNSView(context: Context) -> ObserverView {
        let view = ObserverView()
        view.isActive = isActive
        view.panelFrame = panelFrame
        view.onDismiss = onDismiss
        return view
    }

    func updateNSView(_ view: ObserverView, context: Context) {
        view.isActive = isActive
        view.panelFrame = panelFrame
        view.onDismiss = onDismiss
        view.sync()
    }

    static func dismantleNSView(_ view: ObserverView, coordinator: ()) {
        view.tearDown()
    }

    @MainActor
    final class ObserverView: NSView {
        var isActive = false
        var panelFrame: CGRect?
        var onDismiss: (() -> Void)?
        private var scrollMonitor: Any?
        private var observers: [NSObjectProtocol] = []
        private weak var observedWindow: NSWindow?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            sync()
        }

        func sync() {
            if isActive, let window {
                attach(to: window)
            } else {
                tearDown()
            }
        }

        private func attach(to window: NSWindow) {
            if observedWindow === window, scrollMonitor != nil { return }
            tearDown()
            observedWindow = window
            for name in [NSWindow.didResignKeyNotification, NSWindow.didResizeNotification, NSWindow.willBeginSheetNotification] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    Task { @MainActor in self?.dismiss() }
                })
            }
            scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self, weak window] event in
                guard let self, let window, event.window === window else { return event }
                MainActor.assumeIsolated {
                    let height = TranscriberSecondaryClickRegistry.contentHeight(of: window)
                    let point = CGPoint(x: event.locationInWindow.x, y: height - event.locationInWindow.y)
                    if TranscriberContextMenuLayout.scrollDismisses(at: point, panelFrame: self.panelFrame) {
                        self.dismiss()
                    }
                }
                return event
            }
        }

        private func dismiss() {
            guard isActive else { return }
            onDismiss?()
        }

        func tearDown() {
            for observer in observers {
                NotificationCenter.default.removeObserver(observer)
            }
            observers.removeAll()
            if let scrollMonitor {
                NSEvent.removeMonitor(scrollMonitor)
            }
            scrollMonitor = nil
            observedWindow = nil
        }
    }
}

// MARK: - 7. PRESENTER
/// Drawn once in every window that hosts an item with a menu. It watches the window's
/// coordinator and shows its request in the one floating Menu panel host at the pointer, so a
/// context menu can cross the window edge as a native one does.
struct TranscriberItemContextMenuPresenter: View {
    /// Set by tests; the live presenter follows the coordinator of the window it is in.
    var coordinator: TranscriberContextMenuCoordinator? = nil
    @State private var window: NSWindow?

    var body: some View {
        let resolved = coordinator ?? TranscriberContextMenuCoordinator.coordinator(for: window)
        Group {
            if let request = resolved.request {
                TranscriberContextMenuHostBridge(coordinator: resolved, request: request, window: window)
            }
        }
        .background(
            TranscriberHostWindowReader { window = $0 }
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        )
    }
}

/// One request's lifetime in the floating host: opens when it appears, closes the host when the
/// coordinator dropped the request elsewhere, and hands focus back through the coordinator.
private struct TranscriberContextMenuHostBridge: View {
    let coordinator: TranscriberContextMenuCoordinator
    let request: TranscriberContextMenuRequest
    let window: NSWindow?

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .onAppear { present() }
            .onDisappear {
                if TranscriberMenuPanelHost.shared.currentRequestID == request.id {
                    TranscriberMenuPanelHost.shared.close(notify: false)
                }
            }
    }

    private func present() {
        let panelRequest = TranscriberMenuPanelRequest(
            title: request.title,
            sections: request.sections,
            variant: .context,
            selectedID: coordinator.panel.selection,
            placeholder: request.placeholder,
            footer: request.footer,
            width: request.width,
            queryLabel: request.queryLabel,
            emptyMessage: request.emptyMessage,
            notice: request.notice,
            keepsSectionTitles: true,
            staysActualSize: request.staysActualSize,
            onClose: { [weak coordinator] in coordinator?.close() }
        )
        let point = request.screenPointer(in: window)
        TranscriberMenuPanelHost.shared.present(panelRequest, anchor: .pointer(point), parent: window)
    }
}

extension TranscriberContextMenuRequest {
    /// The press point in screen coordinates. A request made without a window (a test or a
    /// detached surface) falls back to the item's own leading edge.
    @MainActor
    func screenPointer(in window: NSWindow?) -> CGPoint {
        guard let window else { return CGPoint(x: anchor.minX, y: anchor.minY) }
        let height = TranscriberSecondaryClickRegistry.contentHeight(of: window)
        let windowPoint = CGPoint(x: pointX, y: height - anchor.minY)
        return window.convertPoint(toScreen: windowPoint)
    }
}

/// Reports the window a view is in, so a presenter finds its window's coordinator.
struct TranscriberHostWindowReader: NSViewRepresentable {
    let onWindow: (NSWindow?) -> Void

    func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.onWindow = onWindow
        return view
    }

    func updateNSView(_ view: ReaderView, context: Context) {
        view.onWindow = onWindow
    }

    @MainActor
    final class ReaderView: NSView {
        var onWindow: ((NSWindow?) -> Void)?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let window = self.window
            Task { @MainActor [weak self] in self?.onWindow?(window) }
        }
    }
}

// MARK: - 8. MODIFIER
extension View {
    /// Opens the shared action panel anchored to this item on a secondary click, Control-click,
    /// Shift-F10 or the context-menu key, with only the sections given here.
    @ViewBuilder
    func transcriberItemContextMenu(
        itemID: String,
        title: String,
        sections: [TranscriberActionSection],
        isEnabled: Bool = true,
        keepsSectionTitles: Bool = false,
        placeholder: String = "Search actions…",
        footer: String? = nil,
        width: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        notice: TranscriberActionPanelNotice? = nil,
        queryLabel: String = "Search for actions",
        emptyMessage: String = TranscriberActionPanelEmpty.defaultMessage,
        onSelect: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil
    ) -> some View {
        if isEnabled, !sections.isEmpty {
            modifier(TranscriberItemContextMenuModifier(itemID: itemID, title: title, sections: { sections },
                                                   keepsSectionTitles: keepsSectionTitles, placeholder: placeholder,
                                                   footer: footer, width: width, cornerRadius: cornerRadius, notice: notice, queryLabel: queryLabel,
                                                   emptyMessage: emptyMessage, onSelect: onSelect, onClose: onClose))
        } else {
            self
        }
    }

    /// The same menu with its sections built only when the menu opens, for rows and headers whose
    /// actions are expensive to assemble and unused until a secondary click.
    @ViewBuilder
    func transcriberItemContextMenu(
        itemID: String,
        title: String,
        lazySections: @escaping () -> [TranscriberActionSection],
        isEnabled: Bool = true,
        keepsSectionTitles: Bool = false,
        cornerRadius: CGFloat? = nil,
        onSelect: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil
    ) -> some View {
        if isEnabled {
            modifier(TranscriberItemContextMenuModifier(itemID: itemID, title: title, sections: lazySections,
                                                   keepsSectionTitles: keepsSectionTitles, cornerRadius: cornerRadius,
                                                   onSelect: onSelect, onClose: onClose))
        } else {
            self
        }
    }
}

private struct TranscriberItemContextMenuModifier: ViewModifier {
    let itemID: String
    let title: String
    let sections: () -> [TranscriberActionSection]
    var keepsSectionTitles = false
    var placeholder = "Search actions…"
    var footer: String? = nil
    var width: CGFloat? = nil
    /// The item's own corner, where it is a card and not a list row.
    var cornerRadius: CGFloat? = nil
    var notice: TranscriberActionPanelNotice? = nil
    var queryLabel = "Search for actions"
    var emptyMessage = TranscriberActionPanelEmpty.defaultMessage
    let onSelect: (() -> Void)?
    let onClose: (() -> Void)?
    @State private var isMenuOpen = false
    @Environment(\.transcriberZoomExempt) private var exempt

    /// The anchored menu uses the item title as its first group header, unless its groups are
    /// named lists of their own, such as a model picker's providers.
    private func anchoredSections() -> [TranscriberActionSection] {
        let sections = sections()
        if keepsSectionTitles { return sections }
        guard let first = sections.first else { return sections }
        var updated = sections
        updated[0] = TranscriberActionSection(id: first.id, title: title, actions: first.actions, note: first.note)
        // The anchored menu labels only the item group; later root groups keep their hairlines but no headers.
        for index in updated.indices.dropFirst() {
            updated[index].title = nil
        }
        return updated
    }

    func body(content: Content) -> some View {
        content
            .overlay {
                if isMenuOpen {
                    // A 1 point Mist outline shows which item the open menu acts on, as Finder does.
                    RoundedRectangle(cornerRadius: cornerRadius ?? TranscriberTheme.cornerSmall)
                        .strokeBorder(TranscriberTheme.defaultAccent, lineWidth: 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .background(TranscriberSecondaryClickRegion(itemID: itemID) { anchor, point, window in
                let resolved = anchoredSections()
                guard !resolved.isEmpty else {
                    onClose?()
                    return
                }
                onSelect?()
                isMenuOpen = true
                TranscriberContextMenuCoordinator.coordinator(for: window).open(
                    TranscriberContextMenuRequest(itemID: itemID, title: title, sections: resolved,
                                             anchor: anchor, pointX: point.x,
                                             onClose: {
                                                 isMenuOpen = false
                                                 onClose?()
                                             },
                                             placeholder: placeholder, footer: footer, width: width,
                                             notice: notice, queryLabel: queryLabel, emptyMessage: emptyMessage,
                                             staysActualSize: exempt)
                )
            })
            .accessibilityAction(.showMenu) {
                _ = TranscriberSecondaryClickRegistry.shared.trigger(itemID: itemID)
            }
    }
}

/// The trigger of the anchored Menu panel, as Untitled UI's Dropdown trigger and React Aria's
/// MenuTrigger are to their menus. A primary click and keyboard activation use the same live
/// window anchor as a secondary click. Each instance owns its registration so identical
/// controls in two windows stay independent.
struct TranscriberPanelButton<Label: View>: View {
    let title: String
    let sections: [TranscriberActionSection]
    /// Nil keeps the label's own chrome, as a scope chip draws. A bar action passes its kind so
    /// it hovers and presses like the plain buttons beside it.
    var kind: TranscriberButtonStyle.Kind? = nil
    /// The face drawn behind a label that has none. It wins over `kind`.
    var face: TranscriberTriggerFace? = nil
    @ViewBuilder let label: () -> Label
    @State private var itemID = "panel-button-" + UUID().uuidString
    @State private var isOpen = false
    @Environment(\.transcriberZoomExempt) private var exempt

    var body: some View {
        TranscriberTriggerButton(face: face, kind: kind, isOpen: isOpen, action: {
            _ = TranscriberSecondaryClickRegistry.shared.trigger(itemID: itemID)
        }, label: label)
        .accessibilityLabel(title)
        // A plain button reads as a button only, so say that it opens choices, as the
        // native pop-up button it replaces did.
        .accessibilityHint("Opens a menu")
        .background(TranscriberSecondaryClickRegion(itemID: itemID) { anchor, point, window in
            TranscriberContextMenuCoordinator.coordinator(for: window).open(
                TranscriberContextMenuRequest(itemID: itemID, title: title, sections: sections,
                                         anchor: anchor, pointX: point.x, onClose: { isOpen = false },
                                         staysActualSize: exempt)
            )
            // After the open, which closes a panel this same trigger may already show.
            isOpen = true
        })
    }
}

/// The button under a menu or panel trigger. It draws the face the caller asks for, or the
/// button style of a bar action, or nothing around a label with chrome of its own, and tells the
/// label while the panel is open.
private struct TranscriberTriggerButton<Label: View>: View {
    var face: TranscriberTriggerFace?
    var kind: TranscriberButtonStyle.Kind?
    var isOpen: Bool
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        if let kind, face == nil {
            Button(action: action) { openAwareLabel }
                .buttonStyle(.transcriber(kind))
        } else {
            // The press style draws nothing and, unlike the system's plain style, dims nothing: a
            // label that is off mutes its own inks, once, and a page behind a panel keeps its look.
            Button(action: action) { openAwareLabel }
                .transcriberTriggerPress()
        }
    }

    private var openAwareLabel: some View {
        Group {
            if let face {
                label().transcriberTriggerChrome(face)
            } else {
                label().contentShape(Rectangle())
            }
        }
        .environment(\.transcriberTriggerIsOpen, isOpen)
    }
}

// MARK: - 9. MENU BUTTON
/// A pull-down button that opens the Menu panel's List variant below itself on a primary click,
/// Return or Space: the app's own dropdown, used where a SwiftUI `Menu` would draw a native
/// pop-up. The trailing chevron says the button opens a list, as Untitled UI's dropdown trigger
/// and React Aria's MenuTrigger do.
struct TranscriberMenuButton: View {
    /// The registry id the panel opens by. Unique in the window.
    let itemID: String
    let title: String
    let sections: [TranscriberActionSection]
    var kind: TranscriberButtonStyle.Kind = .quiet
    var keepsSectionTitles = true
    @State private var anchorModel = TranscriberMenuAnchorModel()
    @State private var isOpen = false
    /// A trigger on a floating surface opens its panel at actual size too.
    @Environment(\.transcriberZoomExempt) private var exempt

    var body: some View {
        // The chip face answers the pointer itself, so a quiet style would add a second hover
        // and ring on top of it.
        TranscriberTriggerButton(face: nil, kind: kind == .quiet ? nil : kind, isOpen: isOpen, action: open) {
            Text(title)
                .transcriberMenuLabel(variant: .chip)
        }
        .fixedSize()
        .transcriberMenuAnchor(anchorModel, itemID: itemID, onOpen: open)
        // Down opens a pull-down, as on the native control.
        .onKeyPress(.downArrow) { open(); return .handled }
        .accessibilityLabel(title)
        .accessibilityHint("Opens a menu")
        .onAppear { anchorModel.update(frame: anchorModel.screenFrame, window: anchorModel.window) }
    }

    private func open() {
        let triggerFrame = anchorModel.screenFrame
        let request = TranscriberMenuPanelRequest(title: title, sections: sections, variant: .list,
                                             triggerWidth: TranscriberMenuTriggerLayout.unzoomedWidth(of: triggerFrame, zoom: (exempt ? TranscriberMetrics.fixed : .live).factor),
                                             keepsSectionTitles: keepsSectionTitles,
                                             staysActualSize: exempt,
                                             onClose: { isOpen = false })
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: triggerFrame),
                                           parent: anchorModel.window)
        isOpen = true
    }
}

// MARK: - 10. MENU TRIGGER
/// The Menu panel's pull-down trigger with any label: a value chip, a 24 point icon or a settings
/// row. It is `TranscriberMenuButton` without the fixed text label, for a trigger that shows the
/// current value, as Untitled UI's select trigger and React Aria's MenuTrigger around any button
/// do. A click, Return or Space opens the panel below the trigger, and `onOpen` runs first so
/// the surface can keep itself drawn while the panel is open.
struct TranscriberMenuTrigger<Label: View>: View {
    let itemID: String
    /// What VoiceOver names the trigger.
    let title: String
    let sections: [TranscriberActionSection]
    var keepsSectionTitles = false
    var placeholder = "Search actions…"
    var footer: String? = nil
    /// A fixed footer of clickable actions.
    var footerActions: AnyView? = nil
    /// A wider panel in unzoomed points.
    var width: CGFloat? = nil
    /// A first-run tip above the list.
    var notice: TranscriberActionPanelNotice? = nil
    /// The row highlighted when the panel opens, such as the chat's current model.
    var selectedID: String? = nil
    /// A header part above the list, such as the chat model picker's pinned current model.
    var header: AnyView? = nil
    var queryLabel = "Search for actions"
    var emptyMessage = TranscriberActionPanelEmpty.defaultMessage
    var help: String? = nil
    /// The panel variant. Nil picks the List variant when the trigger has no field, and the
    /// List with field variant when it carries a placeholder, footer or tip.
    var variant: TranscriberMenuPanelVariant? = nil
    var onOpen: (() -> Void)? = nil
    var onClose: (() -> Void)? = nil
    /// Runs with the presented request's id once the panel is up, so a surface can tell the menu
    /// it opened itself from any other menu the app shows.
    var onPresent: ((UUID) -> Void)? = nil
    /// A Transcriber button style around the trigger when the label draws no chrome of its own.
    var kind: TranscriberButtonStyle.Kind? = nil
    /// The face drawn behind a label that has none. It wins over `kind`.
    var face: TranscriberTriggerFace? = nil
    /// True lines the panel up with the trigger's right edge, for a trigger at the end of its row.
    var alignsTrailing = false
    @ViewBuilder let label: () -> Label
    @State private var anchorModel = TranscriberMenuAnchorModel()
    @State private var isOpen = false
    /// A trigger on a floating surface opens its panel at actual size too.
    @Environment(\.transcriberZoomExempt) private var exempt

    private var resolvedVariant: TranscriberMenuPanelVariant {
        variant ?? TranscriberMenuPanelVariant.resolved(placeholder: placeholder, footer: footer, notice: notice != nil)
    }

    var body: some View {
        TranscriberTriggerButton(face: face, kind: kind, isOpen: isOpen, action: open, label: label)
        .transcriberMenuAnchor(anchorModel, itemID: itemID, onOpen: open)
        // Down opens a pull-down, as on the native control.
        .onKeyPress(.downArrow) { open(); return .handled }
        .help(help ?? title)
        .accessibilityLabel(title)
        .accessibilityHint(spokenHint)
    }

    /// A hint replaces the tooltip for VoiceOver, so what the trigger does is said in it too.
    private var spokenHint: String {
        guard let help, help != title else { return "Opens a menu" }
        return "\(help). Opens a menu"
    }

    private func open() {
        onOpen?()
        let variant = resolvedVariant
        let triggerFrame = anchorModel.screenFrame
        var request = TranscriberMenuPanelRequest(title: title, sections: sections, variant: variant,
                                             selectedID: selectedID,
                                             placeholder: placeholder, footer: footer, width: width,
                                             triggerWidth: TranscriberMenuTriggerLayout.unzoomedWidth(of: triggerFrame, zoom: (exempt ? TranscriberMetrics.fixed : .live).factor),
                                             queryLabel: queryLabel, emptyMessage: emptyMessage,
                                             notice: notice, footerActions: footerActions,
                                             keepsSectionTitles: keepsSectionTitles,
                                             header: header,
                                             staysActualSize: exempt,
                                             onClose: {
                                                 isOpen = false
                                                 onClose?()
                                             })
        if let width { request.width = width }
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: triggerFrame, alignsTrailing: alignsTrailing),
                                           parent: anchorModel.window)
        onPresent?(request.id)
        isOpen = true
    }
}

extension View {
    /// Opens the Menu panel's List variant from any custom label on a primary click, as the
    /// round-three menu button modifier does for a chip or a folder pill.
    func transcriberMenuButton(itemID: String, title: String, sections: [TranscriberActionSection],
                          keepsSectionTitles: Bool = true, placeholder: String = "Search actions…",
                          footer: String? = nil, width: CGFloat? = nil,
                          notice: TranscriberActionPanelNotice? = nil,
                          queryLabel: String = "Search for actions",
                          emptyMessage: String = TranscriberActionPanelEmpty.defaultMessage,
                          help: String? = nil,
                          variant: TranscriberMenuPanelVariant? = nil,
                          onOpen: (() -> Void)? = nil, onClose: (() -> Void)? = nil) -> some View {
        TranscriberMenuTrigger(itemID: itemID, title: title, sections: sections, keepsSectionTitles: keepsSectionTitles,
                          placeholder: placeholder, footer: footer, width: width, notice: notice,
                          queryLabel: queryLabel, emptyMessage: emptyMessage, help: help, variant: variant,
                          onOpen: onOpen, onClose: onClose) { self }
    }
}

// MARK: - TRIGGER LABELS
struct TranscriberMenuFieldLabel: View {
    let glyph: String
    let text: String
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: glyph, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
            Text(text)
                .font(TranscriberTheme.callout())
                .foregroundStyle(isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: TranscriberTheme.spacing4)
            TranscriberIcon(.caretUpDown, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, TranscriberTheme.spacing8)
        .frame(maxWidth: .infinity)
        // A value in a form is a field: the shared face draws it, with the ring and the open state.
        .transcriberTriggerChrome(.field)
    }
}

struct TranscriberMenuChipLabel: View {
    let glyph: String
    let text: String
    @State private var hovering = false
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberTriggerIsOpen) private var isOpen

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
        HStack(spacing: TranscriberMenuChipMetrics.contentSpacing) {
            TranscriberStoredIcon(symbol: glyph, size: TranscriberTheme.glyphSmall)
                .accessibilityHidden(true)
            Text(text)
                .font(TranscriberTheme.metadata())
                .lineLimit(1)
                .truncationMode(.tail)
            TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
        .padding(.horizontal, TranscriberTheme.spacing4)
        .frame(height: TranscriberMenuChipMetrics.height)
        .background((hovering || isOpen) && isEnabled ? TranscriberTheme.backgroundHover : Color.clear, in: shape)
        // The trigger's press style draws nothing, so the chip draws the ring itself.
        .transcriberFocusRing(shape, isFocused: isFocused)
        .contentShape(shape)
        .onHover { hovering = $0 }
    }
}

struct TranscriberMenuIconLabel: View {
    let size: CGFloat
    let icon: TranscriberPhosphorName
    @State private var hovering = false
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    @Environment(\.transcriberTriggerIsOpen) private var isOpen

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
        TranscriberIcon(icon, size: TranscriberTheme.glyphSmall)
            .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
            .frame(width: size, height: size)
            .background((hovering || isOpen) && isEnabled ? TranscriberTheme.backgroundHover : Color.clear, in: shape)
            // Neither the trigger's press style nor a plain button draws the app's ring.
            .transcriberFocusRing(shape, isFocused: isFocused)
            .contentShape(shape)
            .onHover { hovering = $0 }
    }
}

// MARK: - TRANSCRIBER MENU CHIP METRICS
/// Local spacing inside the menu chip label. The theme applies the window zoom when it reads a
/// length.
private enum TranscriberMenuChipMetrics {
    static var contentSpacing: CGFloat { TranscriberTheme.spacing3 }
    static var height: CGFloat { rem(16) }
}
