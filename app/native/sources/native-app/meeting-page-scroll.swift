// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Page Scroll
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A meeting page too low for its document scrolls as a whole. The page always stands in one scroll
// view, so nothing is rebuilt when the window crosses that point. The parts inside it take their
// whole height then, and these helpers hand them the wheel and bring their targets into view.
import AppKit
import SwiftUI

// MARK: - 1. PAGE SCROLL VIEW

enum MeetingPageScroll {
    static let identifier = NSUserInterfaceItemIdentifier("meeting.page.scroll")

    /// The page's scroll view around a view, past any scroll view of the part it stands in.
    @MainActor
    static func page(around view: NSView) -> NSScrollView? {
        var next = view.superview
        while let current = next {
            if let scroll = current as? NSScrollView, scroll.identifier == identifier { return scroll }
            next = current.superview
        }
        return nil
    }

    /// Whether a scroll view holds more than it shows, so it has a use for the wheel.
    @MainActor
    static func canScroll(_ scroll: NSScrollView) -> Bool {
        guard let document = scroll.documentView else { return false }
        return document.frame.height + scroll.contentInsets.bottom > scroll.contentView.bounds.height + 1
    }

    /// Scrolls the page so a part of a view stands at the top of it, or in its middle. A page that
    /// holds everything does not move.
    @MainActor
    static func bring(_ rect: NSRect, of view: NSView, centred: Bool, in page: NSScrollView, animated: Bool = false) {
        guard canScroll(page), let document = page.documentView else { return }
        let target = view.convert(rect, to: document)
        let clip = page.contentView
        let top = centred ? target.midY - clip.bounds.height / 2 : target.minY
        let wanted = NSRect(origin: NSPoint(x: clip.bounds.minX, y: top), size: clip.bounds.size)
        let origin = clip.constrainBoundsRect(wanted).origin
        if animated {
            clip.animator().setBoundsOrigin(origin)
        } else {
            clip.scroll(to: origin)
        }
        page.reflectScrolledClipView(clip)
    }

    /// Scrolls the page to its foot.
    @MainActor
    static func scrollToEnd(_ page: NSScrollView) {
        guard let document = page.documentView else { return }
        let clip = page.contentView
        let past = NSRect(origin: NSPoint(x: clip.bounds.minX, y: document.frame.maxY), size: clip.bounds.size)
        clip.scroll(to: clip.constrainBoundsRect(past).origin)
        page.reflectScrolledClipView(clip)
    }

    /// Whether a wheel turn over a scroll view inside the page belongs to the page: that view has
    /// nothing of its own to scroll, the page has, and the turn is mostly up or down.
    static func handsOn(deltaX: CGFloat, deltaY: CGFloat, innerCanScroll: Bool, pageCanScroll: Bool) -> Bool {
        // The events that only open or close a gesture move nothing and go the same way as the rest.
        pageCanScroll && !innerCanScroll && abs(deltaY) >= abs(deltaX)
    }
}

// MARK: - 2. WHEEL

/// Stands behind the page's content and marks its scroll view. A scroll view inside the page that
/// holds all of its content would still keep the wheel, so the turn goes on to the page.
struct MeetingPageWheelPass: NSViewRepresentable {
    func makeNSView(context: Context) -> MarkerView { MarkerView() }

    func updateNSView(_ view: MarkerView, context: Context) { view.markPage() }

    static func dismantleNSView(_ view: MarkerView, coordinator: ()) { view.stop() }

    final class MarkerView: NSView {
        private var monitor: Any?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard window != nil else {
                stop()
                return
            }
            markPage()
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self else { return event }
                return MainActor.assumeIsolated { self.passOn(event) ? nil : event }
            }
        }

        func markPage() {
            enclosingScrollView?.identifier = MeetingPageScroll.identifier
        }

        func stop() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        private func passOn(_ event: NSEvent) -> Bool {
            guard let window, event.window === window, let page = enclosingScrollView,
                  let content = window.contentView else { return false }
            let point = content.superview?.convert(event.locationInWindow, from: nil) ?? event.locationInWindow
            var next = content.hitTest(point)
            // The nearest scroll view under the pointer, and only one that lies inside the page.
            while let current = next, !(current is NSScrollView) { next = current.superview }
            guard let inner = next as? NSScrollView, inner !== page, inner.isDescendant(of: page),
                  MeetingPageScroll.handsOn(deltaX: event.scrollingDeltaX, deltaY: event.scrollingDeltaY,
                                            innerCanScroll: MeetingPageScroll.canScroll(inner),
                                            pageCanScroll: MeetingPageScroll.canScroll(page)) else { return false }
            page.scrollWheel(with: event)
            return true
        }
    }
}

// MARK: - 3. TARGET

/// Brings the view it stands behind into the middle of a page that scrolls, once for each serial.
/// A scroll proxy only reaches the scroll view of its own list, which has nothing to scroll then.
struct MeetingPageRevealer: NSViewRepresentable {
    let serial: Int
    var animated = false

    func makeNSView(context: Context) -> MarkerView { MarkerView() }

    func updateNSView(_ view: MarkerView, context: Context) { view.reveal(serial, animated: animated) }

    final class MarkerView: NSView {
        private var serial: Int?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        func reveal(_ serial: Int, animated: Bool) {
            guard serial != self.serial else { return }
            self.serial = serial
            // Two turns: the view has its place only after the layout that made it, and the page
            // its length one turn later.
            DispatchQueue.main.async {
                DispatchQueue.main.async { [weak self] in
                    guard let self, let page = MeetingPageScroll.page(around: self) else { return }
                    MeetingPageScroll.bring(bounds, of: self, centred: true, in: page, animated: animated)
                }
            }
        }
    }
}
