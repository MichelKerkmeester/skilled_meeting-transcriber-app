// ───────────────────────────────────────────────────────────────
// MODULE: Veil Keyboard
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import ApplicationServices

// MARK: - 2. RULE
/// One window on screen, front to back in the list it came from, with its frame in AppKit's space.
struct VeilScreenWindow: Equatable {
    var number: Int
    var owner: pid_t
    var level: Int
    var frame: CGRect
}

/// What Accessibility says about the keyboard. `element` and `window` belong to the element that
/// takes the keys. `appWindow` is the window the app in front names as its own focused one, which
/// it keeps naming while a panel of another app takes the keys.
struct VeilKeyboardFocus: Equatable, Sendable {
    var element: CGRect?
    var window: CGRect?
    var appWindow: CGRect?
}

/// A click beside the veil on a window the window order says nothing about: the desktop or a
/// floating panel. It counts until its app or that app's document changes.
struct VeilOutsideClick: Equatable {
    var point: CGPoint
    var window: Int
    var app: pid_t
    var documents: [pid_t: Int]
}

/// What a mouse press beside the veil tells about the keyboard.
enum VeilClickReading: Equatable {
    /// The menu bar, a menu or a notification takes no keys, so an earlier click still tells.
    case passesThrough
    /// Takes the place of the earlier click, with nil when the window order says enough by itself.
    case replaces(VeilOutsideClick?)
}

/// Finds the window that has the keyboard while the veil does not, so the veil takes it back from
/// a covered window and leaves it to a visible one. The highest window of the app in front is not
/// the answer: a floating video lies above the document that takes the keys, the desktop is no
/// window of any app, and a search panel can take the keys while another app stays in front.
enum VeilKeyboardRule {
    private static let dockLevel = Int(CGWindowLevelForKey(.dockWindow))

    /// The best known place of the keyboard, or nil when nothing tells. The surest sign comes
    /// first: the focused element, then a click that still counts, then the focused window of the
    /// app in front, then its frontmost document and only then one of its floating windows.
    static func frame(focus: VeilKeyboardFocus?, click: VeilOutsideClick?, front: pid_t?,
                      windows: [VeilScreenWindow], veil: CGRect) -> CGRect? {
        if let window = focus?.window, tells(window, veil: veil) { return window }
        if let element = focus?.element, tells(element, veil: veil) { return element }
        if let click, counts(click, front: front, windows: windows) {
            return CGRect(origin: click.point, size: .zero)
        }
        if let window = focus?.appWindow, tells(window, veil: veil) { return window }
        guard let front else { return nil }
        return (document(of: front, in: windows)
            ?? windows.first { $0.owner == front && (1..<MeetingDisplayPanel.veilLevel.rawValue).contains($0.level) })?.frame
    }

    /// The reading of a click on `number`. The window order already follows a click on a document,
    /// while one above the level of the Dock only passes through. A click on the Dock drops the
    /// earlier click, because it can bring a covered window of the same app forward and nothing else
    /// tells. The desktop can belong to several system processes, while the Finder always takes its
    /// keys.
    static func click(at point: CGPoint, on number: Int, windows: [VeilScreenWindow], finder: pid_t?) -> VeilClickReading {
        guard let window = windows.first(where: { $0.number == number }) else { return .replaces(nil) }
        guard window.level <= dockLevel else { return .passesThrough }
        guard window.level != 0, window.level != dockLevel,
              let app = window.level < 0 ? finder : window.owner else { return .replaces(nil) }
        let documents = windows.reversed().reduce(into: [pid_t: Int]()) { found, window in
            if window.level == 0 { found[window.owner] = window.number }
        }
        return .replaces(VeilOutsideClick(point: point, window: number, app: app, documents: documents))
    }

    private static func counts(_ click: VeilOutsideClick, front: pid_t?, windows: [VeilScreenWindow]) -> Bool {
        guard windows.contains(where: { $0.number == click.window }) else { return false }
        guard let front else { return true }
        return document(of: front, in: windows)?.number == click.documents[front]
    }

    private static func document(of app: pid_t, in windows: [VeilScreenWindow]) -> VeilScreenWindow? {
        windows.first { $0.owner == app && $0.level == 0 }
    }

    /// A frame that holds the whole veil and more, such as a desktop drawn across all displays,
    /// does not tell which display has the keyboard.
    private static func tells(_ frame: CGRect, veil: CGRect) -> Bool {
        !frame.isEmpty && (frame == veil || !frame.contains(veil))
    }
}

// MARK: - 3. SYSTEM READS
enum VeilKeyboardReader {
    /// An app that does not answer in this time leaves the veil with the other signs.
    private static let timeout: TimeInterval = 0.3
    private static let requestTimeout: Float = 0.1

    /// Every visible window from front to back, the desktop included. Needs no permission.
    static func windows() -> [VeilScreenWindow] {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { info in
            guard (info[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let number = info[kCGWindowNumber as String] as? Int,
                  let owner = info[kCGWindowOwnerPID as String] as? pid_t,
                  let level = info[kCGWindowLayer as String] as? Int,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds) else { return nil }
            return VeilScreenWindow(number: number, owner: owner, level: level, frame: appKitFrame(frame))
        }
    }

    /// The reading of a click that went to another app, from the window the system names there.
    static func click(at point: CGPoint) -> VeilClickReading {
        VeilKeyboardRule.click(
            at: point, on: NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0), windows: windows(),
            finder: NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first?.processIdentifier)
    }

    /// The keyboard focus as Accessibility reports it, or nil without that permission. The
    /// requests run on `worker`, because an app that hangs would otherwise hold the main thread.
    static func focus(front: pid_t?, worker: LiveDictationAXWorker) async -> VeilKeyboardFocus? {
        guard AXIsProcessTrusted() else { return nil }
        return await worker.run(timeout: timeout) {
            // The system-wide element is the only one that also names a panel of an app that is
            // not in front. Some apps never answer it.
            let element = child(kAXFocusedUIElementAttribute, of: AXUIElementCreateSystemWide())
            let app = front.map(AXUIElementCreateApplication)
            return VeilKeyboardFocus(element: element.flatMap(frame),
                                     window: element.flatMap { child(kAXWindowAttribute, of: $0) }.flatMap(frame),
                                     appWindow: app.flatMap { child(kAXFocusedWindowAttribute, of: $0) }.flatMap(frame))
        }
    }

    private static func child(_ attribute: String, of element: AXUIElement) -> AXUIElement? {
        guard let value = value(attribute, of: element), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    private static func frame(of element: AXUIElement) -> CGRect? {
        var origin = CGPoint.zero, size = CGSize.zero
        guard let position = value(kAXPositionAttribute, of: element), CFGetTypeID(position) == AXValueGetTypeID(),
              let extent = value(kAXSizeAttribute, of: element), CFGetTypeID(extent) == AXValueGetTypeID(),
              AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(extent as! AXValue, .cgSize, &size) else { return nil }
        return appKitFrame(CGRect(origin: origin, size: size))
    }

    private static func value(_ attribute: String, of element: AXUIElement) -> CFTypeRef? {
        // A timeout on the system-wide element would change it for every request of this app.
        if !CFEqual(element, AXUIElementCreateSystemWide()) { AXUIElementSetMessagingTimeout(element, requestTimeout) }
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success ? value : nil
    }

    /// Both sources measure down from the top of the main display, AppKit up from its bottom.
    private static func appKitFrame(_ frame: CGRect) -> CGRect {
        CGRect(x: frame.minX, y: CGDisplayBounds(CGMainDisplayID()).height - frame.maxY,
               width: frame.width, height: frame.height)
    }
}
