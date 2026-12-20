// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Custom Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The floating Menu panel surface for the app's custom picker content: the speaker picker, the
// tag picker, the template icon grid and any choice list whose body is not rows alone. It uses
// the same borderless panel window, anchors and close triggers as the Menu panel host.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. SURFACE
/// The Menu panel's drawn surface around arbitrary content: raised fill, twelve point corner,
/// Slate edge, the top highlight and the one floating shadow.
struct MuesliFloatingPanelSurface<Content: View>: View {
    var width: CGFloat? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .frame(width: width.map { rem($0) })
            .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliCustomPanelMetrics.panelCorner))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliCustomPanelMetrics.panelCorner)
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(MuesliTheme.textPrimary.opacity(MuesliListMetrics.topHighlightOpacity))
                    .frame(height: 1)
                    .padding(.top, MuesliCustomPanelMetrics.topHighlightOffset)
                    .padding(.horizontal, MuesliTheme.spacing12)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: MuesliCustomPanelMetrics.panelCorner))
            .shadow(color: .black.opacity(0.8), radius: rem(25), y: rem(18))
    }
}

// MARK: - 3. HOST
@MainActor
final class MuesliCustomPanelHost {
    static let shared = MuesliCustomPanelHost()
    static let shadowMargin: CGFloat = 32
    private(set) var window: MuesliMenuPanelWindow?
    private var hostingView: NSView?
    private var parentWindow: NSWindow?
    private var parentWasKey = false
    private var observers: [NSObjectProtocol] = []
    private var keyMonitor: Any?
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var onDismiss: (() -> Void)?
    private var isClosing = false

    var isOpen: Bool { window != nil }

    /// Shows `content` on the Menu panel surface in `width` points below or above `anchor`.
    func present<Content: View>(width: CGFloat, anchor: MuesliMenuPanelAnchor, parent: NSWindow?,
                                onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> Content) {
        close(notify: false)
        self.onDismiss = onDismiss
        self.parentWindow = parent
        self.parentWasKey = parent?.isKeyWindow ?? false
        let widthPoints = rem(width)
        let root = MuesliFloatingPanelSurface(width: width) { content() }
            .padding(Self.shadowMargin)
        let hosting = NSHostingView(rootView: root)
        hosting.layoutSubtreeIfNeeded()
        let fitted = hosting.fittingSize
        let margin = Self.shadowMargin
        let height = max((fitted.height.isFinite && fitted.height > 0 ? fitted.height : 0) - 2 * margin, rem(80))
        let panelSize = CGSize(width: widthPoints, height: height)
        let visible = MuesliMenuPanelLayout.visibleFrame(
            for: anchor,
            screens: NSScreen.screens.map { ($0.frame, $0.visibleFrame) },
            parentVisibleFrame: parent?.screen?.visibleFrame
        )
        let frame = MuesliMenuPanelLayout.place(anchor: anchor, panelSize: panelSize,
                                                visibleFrame: visible, zoom: MuesliTheme.zoom.factor)
        let panelWindow = MuesliMenuPanelWindow()
        let windowFrame = NSRect(x: frame.origin.x - margin, y: frame.origin.y - margin,
                                 width: panelSize.width + 2 * margin, height: panelSize.height + 2 * margin)
        panelWindow.setFrame(windowFrame, display: false)
        hosting.frame = NSRect(origin: .zero, size: windowFrame.size)
        hosting.autoresizingMask = [.width, .height]
        panelWindow.contentView = hosting
        self.window = panelWindow
        self.hostingView = hosting
        if let parent { parent.addChildWindow(panelWindow, ordered: .above) }
        panelWindow.makeKeyAndOrderFront(nil)
        installMonitors(for: panelWindow, parent: parent)
    }

    private func installMonitors(for panelWindow: NSWindow, parent: NSWindow?) {
        let host = self
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
            MainActor.assumeIsolated {
                if event.window !== panelWindow { host.close(notify: true) }
            }
            return event
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
            Task { @MainActor in host.close(notify: true) }
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated {
                guard event.window === panelWindow else { return event }
                if event.keyCode == 53 {
                    host.close(notify: true)
                    return nil
                }
                return event
            }
        }
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.willSleepNotification,
                     NSApplication.didChangeScreenParametersNotification, NSApplication.didHideNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                Task { @MainActor in host.close(notify: true) }
            })
        }
        if let parent {
            for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification, NSWindow.willBeginSheetNotification] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: parent, queue: .main) { _ in
                    Task { @MainActor in host.close(notify: true) }
                })
            }
        }
        observers.append(NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification,
                                                                object: panelWindow, queue: .main) { [weak host] _ in
            Task { @MainActor in
                guard let host, host.window === panelWindow, panelWindow.isVisible else { return }
                host.close(notify: true)
            }
        })
    }

    func close(notify: Bool) {
        guard let panelWindow = window, !isClosing else { return }
        isClosing = true
        defer { isClosing = false }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        keyMonitor = nil
        localMonitor = nil
        globalMonitor = nil
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        if let parent = parentWindow, panelWindow.parent != nil {
            parent.removeChildWindow(panelWindow)
        }
        panelWindow.orderOut(nil)
        panelWindow.contentView = nil
        let restoreParent = parentWindow
        let shouldRestore = parentWasKey && restoreParent?.isVisible == true && !(restoreParent?.isKeyWindow ?? true)
        window = nil
        hostingView = nil
        parentWindow = nil
        parentWasKey = false
        let callback = notify ? onDismiss : nil
        onDismiss = nil
        if shouldRestore { restoreParent?.makeKey() }
        callback?()
    }
}

// MARK: - MUESLI CUSTOM PANEL METRICS
/// Local metrics for the floating Menu panel surface. The theme applies the window zoom when it
/// reads a zoomed length; the top highlight offset stays at actual size.
private enum MuesliCustomPanelMetrics {
    static let topHighlightOffset: CGFloat = 1

    static var panelCorner: CGFloat { rem(12) }
}
