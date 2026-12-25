// ───────────────────────────────────────────────────────────────
// MODULE: Drag Hand Cursor
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

// MARK: - 1. POINTER STATE

enum DragHandCursorPointer: Equatable, Sendable {
    case arrow
    case openHand
    case closedHand

    // AppKit has both hands on macOS 14.2, while the SwiftUI grab styles need macOS 15.
    var appKitCursor: NSCursor {
        switch self {
        case .arrow: NSCursor.arrow
        case .openHand: NSCursor.openHand
        case .closedHand: NSCursor.closedHand
        }
    }
}

/// One owner arbitrates the pointer between handles and coalesces ordinary state changes.
@MainActor
final class DragHandCursorOwner {
    static let shared = DragHandCursorOwner()

    private struct HandleState {
        var isHovered = false
        var isDragging = false
        var isVisible = true
        var windowIsKey = true
    }

    private let setPointer: @MainActor @Sendable (DragHandCursorPointer) -> Void
    private var states: [String: HandleState] = [:]
    private var activeHandle: String?
    private var systemDragHandle: String?
    private var lastPointer: DragHandCursorPointer?

    init(setPointer: @escaping @MainActor @Sendable (DragHandCursorPointer) -> Void = { pointer in
        let cursor = pointer.appKitCursor
        if NSCursor.current !== cursor { cursor.set() }
    }) {
        self.setPointer = setPointer
    }

    func setHovered(_ isHovered: Bool, for identifier: String) {
        var state = states[identifier] ?? HandleState()
        if isHovered, let current = activeHandle, current != identifier {
            // A held drag keeps its pointer even when another handle moves under it.
            if systemDragHandle != nil || states[current]?.isDragging == true {
                state.isHovered = true
                states[identifier] = state
                return
            }
        }
        state.isHovered = isHovered
        states[identifier] = state
        if isHovered {
            activeHandle = identifier
        } else if activeHandle == identifier, !state.isDragging, systemDragHandle != identifier {
            activeHandle = nil
        }
        apply()
    }

    func setDragging(_ isDragging: Bool, for identifier: String) {
        if isDragging, let system = systemDragHandle, system != identifier { return }
        var state = states[identifier] ?? HandleState()
        let wasDragging = state.isDragging
        state.isDragging = isDragging
        if isDragging {
            activeHandle = identifier
        } else if wasDragging {
            // A release returns the arrow until a fresh hover event answers otherwise.
            state.isHovered = false
        }
        states[identifier] = state
        if !isDragging, wasDragging, activeHandle == identifier {
            activeHandle = nil
        }
        apply()
    }

    func setVisible(_ isVisible: Bool, for identifier: String) {
        var state = states[identifier] ?? HandleState()
        state.isVisible = isVisible
        if !isVisible {
            state.isHovered = false
            state.isDragging = false
        }
        states[identifier] = state
        if !isVisible {
            if systemDragHandle == identifier { systemDragHandle = nil }
            if activeHandle == identifier { activeHandle = nil }
        }
        apply()
    }

    func setWindowKey(_ isKey: Bool, for identifier: String) {
        var state = states[identifier] ?? HandleState()
        state.windowIsKey = isKey
        states[identifier] = state
        apply()
    }

    func cancel(identifier: String) {
        guard activeHandle == identifier else { return }
        var state = states[identifier] ?? HandleState()
        state.isHovered = false
        state.isDragging = false
        states[identifier] = state
        activeHandle = nil
        if systemDragHandle == identifier { systemDragHandle = nil }
        apply()
    }

    func remove(identifier: String) {
        states.removeValue(forKey: identifier)
        if activeHandle == identifier { activeHandle = nil }
        if systemDragHandle == identifier { systemDragHandle = nil }
        apply()
    }

    func beginSystemDrag(identifier: String) {
        guard states[identifier]?.isVisible == true else { return }
        if let system = systemDragHandle, system != identifier { return }
        if let current = activeHandle, current != identifier, states[current]?.isDragging == true { return }
        var state = states[identifier] ?? HandleState()
        state.isHovered = false
        state.isDragging = false
        states[identifier] = state
        activeHandle = identifier
        systemDragHandle = identifier
        apply()
    }

    func endSystemDrag(identifier: String) {
        guard systemDragHandle == identifier else { return }
        var state = states[identifier] ?? HandleState()
        state.isHovered = false
        state.isDragging = false
        states[identifier] = state
        systemDragHandle = nil
        if activeHandle == identifier { activeHandle = nil }
        apply()
    }

    func pointer(for identifier: String) -> DragHandCursorPointer {
        guard activeHandle == identifier else { return .arrow }
        return desiredPointer()
    }

    /// Cursor updates and drag events can undo AppKit's arrow between state changes.
    func reassert(identifier: String) {
        guard activeHandle == identifier, systemDragHandle == nil else { return }
        let pointer = desiredPointer()
        lastPointer = pointer
        setPointer(pointer)
    }

    private func desiredPointer() -> DragHandCursorPointer {
        guard let activeHandle, let state = states[activeHandle] else { return .arrow }
        guard state.isVisible, state.windowIsKey else { return .arrow }
        if systemDragHandle == activeHandle || state.isDragging { return .closedHand }
        return state.isHovered ? .openHand : .arrow
    }

    private func apply() {
        let pointer = desiredPointer()
        guard activeHandle != nil || lastPointer != nil else { return }
        guard pointer != lastPointer else { return }
        lastPointer = pointer
        setPointer(pointer)
    }
}

// MARK: - 2. SHARED MODIFIER

struct TranscriberDragHandCursorModifier: ViewModifier {
    let identifier: String?
    let isDragging: Binding<Bool>
    let isVisible: Bool
    let resetsBinding: Bool
    @State private var generatedIdentifier = UUID().uuidString

    init(identifier: String?, isDragging: Binding<Bool>, isVisible: Bool, resetsBinding: Bool) {
        self.identifier = identifier
        self.isDragging = isDragging
        self.isVisible = isVisible
        self.resetsBinding = resetsBinding
    }

    private var resolvedIdentifier: String { identifier ?? generatedIdentifier }

    func body(content: Content) -> some View {
        let identifier = resolvedIdentifier
        return content
            .overlay {
                DragHandCursorRepresentable(
                    identifier: identifier,
                    isDragging: isDragging,
                    isVisible: isVisible,
                    resetsBinding: resetsBinding
                )
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .onDisappear {
                DragHandCursorOwner.shared.remove(identifier: identifier)
            }
    }
}

extension View {
    func dragHandCursor(identifier: String? = nil, isDragging: Bool = false,
                        isVisible: Bool = true) -> some View {
        modifier(TranscriberDragHandCursorModifier(
            identifier: identifier,
            isDragging: .constant(isDragging),
            isVisible: isVisible,
            resetsBinding: false
        ))
    }

    func dragHandCursor(identifier: String? = nil, isDragging: Binding<Bool>,
                        isVisible: Bool = true) -> some View {
        modifier(TranscriberDragHandCursorModifier(
            identifier: identifier,
            isDragging: isDragging,
            isVisible: isVisible,
            resetsBinding: true
        ))
    }
}

// MARK: - 3. APPKIT TRACKING

private struct DragHandCursorRepresentable: NSViewRepresentable {
    let identifier: String
    let isDragging: Binding<Bool>
    let isVisible: Bool
    let resetsBinding: Bool

    func makeNSView(context: Context) -> DragHandCursorView {
        DragHandCursorView(identifier: identifier, owner: .shared, dragBinding: isDragging,
                           resetsBinding: resetsBinding)
    }

    func updateNSView(_ nsView: DragHandCursorView, context: Context) {
        nsView.update(isDragging: isDragging.wrappedValue, isVisible: isVisible)
    }

    static func dismantleNSView(_ nsView: DragHandCursorView, coordinator: ()) {
        nsView.remove()
    }
}

@MainActor
private final class DragHandCursorView: NSView {
    private let identifier: String
    private let owner: DragHandCursorOwner
    private let dragBinding: Binding<Bool>
    private let resetsBinding: Bool
    private var trackingArea: NSTrackingArea?
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var observers: [NSObjectProtocol] = []
    private var isDragging = false
    private var isHovered = false
    private var isVisible = true
    private var monitorsDrag = false
    private var needsDragReset = false
    private var isRemoved = false

    init(identifier: String, owner: DragHandCursorOwner, dragBinding: Binding<Bool>,
         resetsBinding: Bool) {
        self.identifier = identifier
        self.owner = owner
        self.dragBinding = dragBinding
        self.resetsBinding = resetsBinding
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    isolated deinit {
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        owner.remove(identifier: identifier)
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func update(isDragging: Bool, isVisible: Bool) {
        guard !isRemoved else { return }
        if !isDragging { needsDragReset = false }
        self.isDragging = isDragging
        self.isVisible = isVisible
        if !isVisible, isDragging, !needsDragReset {
            needsDragReset = true
            notifyDragReset()
        }
        syncOwnerState()
        updateMonitors()
        invalidateCursorRects()
    }

    func remove() {
        guard !isRemoved else { return }
        isRemoved = true
        stopMonitors()
        removeObservers()
        if let trackingArea { removeTrackingArea(trackingArea) }
        trackingArea = nil
        owner.remove(identifier: identifier)
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if isDragging {
            needsDragReset = true
            notifyDragReset()
        }
        removeObservers()
        stopMonitors()
        owner.cancel(identifier: identifier)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        removeObservers()
        if let window {
            for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification] {
                observers.append(NotificationCenter.default.addObserver(
                    forName: name, object: window, queue: .main
                ) { [weak self] _ in
                    Task { @MainActor in self?.windowKeyChanged() }
                })
            }
        }
        syncOwnerState()
        updateMonitors()
        invalidateCursorRects()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .mouseMoved, .cursorUpdate, .activeInKeyWindow,
                      .inVisibleRect, .enabledDuringMouseDrag],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
        syncOwnerState()
        updateMonitors()
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        guard !visibleRect.isEmpty else { return }
        guard hasVisibleAlpha else { return }
        addCursorRect(visibleRect, cursor: owner.pointer(for: identifier).appKitCursor)
    }

    override func cursorUpdate(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        isHovered = visibleRect.contains(location)
        owner.setHovered(isHovered, for: identifier)
        owner.reassert(identifier: identifier)
        updateMonitors()
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        owner.setHovered(true, for: identifier)
        owner.reassert(identifier: identifier)
        updateMonitors()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        owner.setHovered(false, for: identifier)
        owner.reassert(identifier: identifier)
        updateMonitors()
    }

    override func mouseMoved(with event: NSEvent) {
        isHovered = true
        owner.setHovered(true, for: identifier)
        owner.reassert(identifier: identifier)
        updateMonitors()
    }

    override func mouseDragged(with event: NSEvent) {
        owner.reassert(identifier: identifier)
    }

    private var hasVisibleAlpha: Bool {
        var current: NSView? = self
        while let view = current {
            if view.alphaValue <= 0 { return false }
            current = view.superview
        }
        return true
    }

    private func syncOwnerState() {
        let windowIsKey = window?.isKeyWindow ?? false
        let attached = isVisible && window != nil && !isHiddenOrHasHiddenAncestor && hasVisibleAlpha
        if !attached, isDragging, !needsDragReset {
            needsDragReset = true
            notifyDragReset()
        }
        let visible = attached && !visibleRect.isEmpty
        if !visible { isHovered = false }
        owner.setWindowKey(windowIsKey, for: identifier)
        owner.setVisible(visible, for: identifier)
        owner.setDragging(isDragging && !needsDragReset, for: identifier)
    }

    private func windowKeyChanged() {
        guard !isRemoved, let window else { return }
        owner.setWindowKey(window.isKeyWindow, for: identifier)
        if !window.isKeyWindow {
            // A window that loses the key also releases a held pointer claim.
            if isDragging { notifyDragReset() }
            needsDragReset = isDragging || needsDragReset
            owner.cancel(identifier: identifier)
        }
        updateMonitors()
        invalidateCursorRects()
    }

    private func updateMonitors() {
        let canTrack = isVisible && window?.isKeyWindow == true && !isHiddenOrHasHiddenAncestor
            && hasVisibleAlpha && !visibleRect.isEmpty
        let dragActive = isDragging && !needsDragReset && canTrack
        let hoverActive = !dragActive && isHovered && canTrack
            && owner.pointer(for: identifier) == .openHand
        guard dragActive || hoverActive else {
            stopMonitors()
            return
        }
        if dragActive, localMonitor != nil, globalMonitor != nil, monitorsDrag { return }
        if !dragActive, localMonitor != nil, globalMonitor == nil, !monitorsDrag { return }
        stopMonitors()
        monitorsDrag = dragActive
        let mask: NSEvent.EventTypeMask = dragActive
            ? [.mouseMoved, .leftMouseDragged, .leftMouseUp, .rightMouseUp, .otherMouseUp, .keyDown]
            : [.mouseMoved]
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            guard let self else { return event }
            MainActor.assumeIsolated { self.handleMonitoredEvent(event) }
            return event
        }
        if dragActive {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
                Task { @MainActor in self?.handleMonitoredEvent(event) }
            }
        }
    }

    private func handleMonitoredEvent(_ event: NSEvent) {
        guard !isRemoved else { return }
        switch event.type {
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            finishDrag()
        case .keyDown where event.keyCode == 53:
            // Escape keeps its existing action while the pointer claim ends here.
            finishDrag()
        case .mouseMoved, .leftMouseDragged:
            // Reassert after AppKit dispatches the event and chooses its own cursor.
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.owner.reassert(identifier: self.identifier)
            }
        default:
            break
        }
    }

    private func finishDrag() {
        needsDragReset = true
        owner.cancel(identifier: identifier)
        stopMonitors()
        invalidateCursorRects()
        notifyDragReset()
    }

    private func notifyDragReset() {
        guard resetsBinding else { return }
        Task { @MainActor [weak self] in
            self?.dragBinding.wrappedValue = false
        }
    }

    private func stopMonitors() {
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        localMonitor = nil
        globalMonitor = nil
        monitorsDrag = false
    }

    private func removeObservers() {
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
    }

    private func invalidateCursorRects() {
        window?.invalidateCursorRects(forView: self)
    }
}
