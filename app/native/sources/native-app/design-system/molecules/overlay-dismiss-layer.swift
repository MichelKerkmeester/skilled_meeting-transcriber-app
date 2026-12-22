// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Overlay Dismiss Layer
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The reusable dismissal layer for overlays inside a window: an outside click or Escape closes
// the overlay, and a click inside the protected content passes through to the content.
import AppKit
import SwiftUI

// MARK: - 1. TRIGGER
enum TranscriberOverlayDismissTrigger: String, CaseIterable {
    case outsideClick
    case escape
}

// MARK: - 2. GEOMETRY
enum TranscriberOverlayDismissGeometry {
    /// Whether a point in the layer's coordinate space lies outside the protected content.
    static func isOutside(point: CGPoint, protectedFrame: CGRect) -> Bool {
        !protectedFrame.contains(point)
    }

    /// Whether a text input should take Escape before the overlay does. A composition in
    /// progress cancels first, and a text field being edited inside the overlay cancels its
    /// edit first, as the innermost layer owns Escape. A text input outside the overlay never
    /// holds Escape back, because the overlay is the top layer there.
    static func textInputTakesEscape(isComposing: Bool, editorCenter: CGPoint?, protectedFrame: CGRect) -> Bool {
        if isComposing { return true }
        guard let editorCenter else { return false }
        return protectedFrame.contains(editorCenter)
    }
}

// MARK: - 3. DISMISS LAYER
/// A full-size AppKit layer behind an overlay's content. It takes a mouse-down outside the
/// protected frame and a local Escape key press in its host window, and installs nothing while
/// inactive so a closed overlay never intercepts input.
struct TranscriberOverlayDismissLayer: NSViewRepresentable {
    let isActive: Bool
    var triggers: Set<TranscriberOverlayDismissTrigger> = [.outsideClick, .escape]
    let protectedFrame: (CGSize) -> CGRect
    let onDismiss: (TranscriberOverlayDismissTrigger) -> Void

    func makeNSView(context: Context) -> OverlayDismissView {
        let view = OverlayDismissView()
        view.configure(isActive: isActive, triggers: triggers, protectedFrame: protectedFrame, onDismiss: onDismiss)
        return view
    }

    func updateNSView(_ nsView: OverlayDismissView, context: Context) {
        nsView.configure(isActive: isActive, triggers: triggers, protectedFrame: protectedFrame, onDismiss: onDismiss)
    }

    static func dismantleNSView(_ nsView: OverlayDismissView, coordinator: ()) {
        nsView.tearDown()
    }
}

// MARK: - 4. APPKIT VIEW
final class OverlayDismissView: NSView {
    private var isActive = false
    private var triggers: Set<TranscriberOverlayDismissTrigger> = []
    private var protectedFrame: (CGSize) -> CGRect = { _ in .zero }
    private var onDismiss: (TranscriberOverlayDismissTrigger) -> Void = { _ in }
    private var keyMonitor: Any?

    override var isFlipped: Bool { true }

    func configure(
        isActive: Bool,
        triggers: Set<TranscriberOverlayDismissTrigger>,
        protectedFrame: @escaping (CGSize) -> CGRect,
        onDismiss: @escaping (TranscriberOverlayDismissTrigger) -> Void
    ) {
        self.isActive = isActive
        self.triggers = triggers
        self.protectedFrame = protectedFrame
        self.onDismiss = onDismiss
        syncMonitor()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        syncMonitor()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard isActive, triggers.contains(.outsideClick), !isHidden, alphaValue > 0 else { return nil }
        guard let parent = superview else { return nil }
        let local = convert(point, from: parent)
        guard bounds.contains(local) else { return nil }
        return isOutside(local) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        handleOutsideClick()
    }

    override func rightMouseDown(with event: NSEvent) {
        handleOutsideClick()
    }

    override func otherMouseDown(with event: NSEvent) {
        handleOutsideClick()
    }

    private func handleOutsideClick() {
        guard isActive, triggers.contains(.outsideClick) else { return }
        onDismiss(.outsideClick)
    }

    private func isOutside(_ point: CGPoint) -> Bool {
        TranscriberOverlayDismissGeometry.isOutside(point: point, protectedFrame: protectedFrame(bounds.size))
    }

    private func syncMonitor() {
        if isActive, triggers.contains(.escape), window != nil {
            installMonitor()
        } else {
            removeMonitor()
        }
    }

    private func installMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self else { return event }
                return self.handleKey(event) ? nil : event
            }
        }
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        guard isActive, triggers.contains(.escape), let window, event.window === window,
              window.attachedSheet == nil, event.keyCode == 53,
              !textInputTakesEscape(in: window) else { return false }
        onDismiss(.escape)
        return true
    }

    private func textInputTakesEscape(in window: NSWindow) -> Bool {
        guard let editor = window.firstResponder as? NSTextView else { return false }
        var center: CGPoint?
        if editor.isFieldEditor {
            let rect = convert(editor.bounds, from: editor)
            center = CGPoint(x: rect.midX, y: rect.midY)
        }
        return TranscriberOverlayDismissGeometry.textInputTakesEscape(
            isComposing: editor.hasMarkedText(),
            editorCenter: center,
            protectedFrame: protectedFrame(bounds.size)
        )
    }

    func removeMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    func tearDown() {
        removeMonitor()
        isActive = false
    }
}
