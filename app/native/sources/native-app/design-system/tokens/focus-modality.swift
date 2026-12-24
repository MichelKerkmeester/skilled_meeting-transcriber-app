// ───────────────────────────────────────────────────────────────
// MODULE: Skilled Transcriber Focus Modality
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Observation
import SwiftUI

/// Which input last moved focus. The shared focus ring follows this value so a pointer press
/// never leaves a control looking focused and keyboard navigation keeps its visible ring.
enum TranscriberFocusInput: Equatable, Sendable {
    case keyboard
    case pointer
}

/// The pure rules behind the shared focus ring.
enum TranscriberFocusModalityLogic {
    /// How the window's first responder treats a key event.
    enum Responder: Equatable, Sendable {
        /// A control or container where the navigation keys move focus.
        case control
        /// A single-line field editor, where only Tab moves focus out.
        case fieldEditor
        /// A multi-line text editor, where typing edits its text and only Tab moves focus out.
        case textEditor
    }

    /// Keys that move or activate focus under full keyboard access and Tab navigation.
    static let keyboardKeyCodes: Set<UInt16> = [
        36, 48, 49, 76,
        115, 116, 119, 121,
        123, 124, 125, 126,
    ]

    /// The Tab key that moves focus out of a field editor.
    static let tabKeyCode: UInt16 = 48

    /// The input a raw event reports, or nil when the event does not move focus. Typing inside
    /// a text field or editor is not focus navigation, so it leaves the modality untouched,
    /// while Tab leaving either editor still arms keyboard focus for the next control.
    static func input(
        for eventType: NSEvent.EventType,
        keyCode: UInt16? = nil,
        responder: Responder = .control
    ) -> TranscriberFocusInput? {
        switch eventType {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            return .pointer
        case .keyDown:
            guard let keyCode, keyboardKeyCodes.contains(keyCode) else { return nil }
            switch responder {
            case .control:
                return .keyboard
            case .fieldEditor, .textEditor:
                return keyCode == tabKeyCode ? .keyboard : nil
            }
        default:
            return nil
        }
    }

    /// Whether a control draws the shared focus ring. Forced gallery focus draws it, and a real
    /// focus draws it only when the keyboard moved focus there.
    static func showsFocusRing(isFocused: Bool, keyboardNavigation: Bool, forced: Bool = false) -> Bool {
        forced || (isFocused && keyboardNavigation)
    }
}

/// The app-wide input modality for custom focus rings. One local event monitor records whether
/// the last focus movement came from the pointer or the keyboard. The observable value re-runs
/// only the controls reading it, so a mouse click clears every stuck ring at once.
@Observable
final class TranscriberFocusModality {
    static let shared = TranscriberFocusModality()

    /// Starts in pointer so opening a window never draws a keyboard ring before any navigation.
    private(set) var lastInput: TranscriberFocusInput = .pointer
    @ObservationIgnored private var monitor: Any?

    init() {}

    /// Installs the local event monitor once. Called at app launch, before any window opens.
    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown]) { [weak self] event in
            self?.apply(event)
            return event
        }
    }

    func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
    }

    func apply(_ event: NSEvent) {
        let responder = event.type == .keyDown ? Self.responder(for: event) : .control
        apply(event, responder: responder)
    }

    /// Applies an event to a known key target, so a caller that already knows the responder
    /// does not fall back to another window's first responder.
    func apply(_ event: NSEvent, responder: TranscriberFocusModalityLogic.Responder) {
        // Reading keyCode from a mouse event raises in AppKit, so only key events carry that value.
        let keyCode: UInt16? = event.type == .keyDown ? event.keyCode : nil
        guard let input = TranscriberFocusModalityLogic.input(for: event.type, keyCode: keyCode, responder: responder) else { return }
        lastInput = input
    }

    /// How a key event target treats its keys. Typing keeps its keys out of the focus modality
    /// so writing in a field or editor never moves the ring state.
    static func responder(for firstResponder: NSResponder?) -> TranscriberFocusModalityLogic.Responder {
        if let textView = firstResponder as? NSTextView {
            return textView.isFieldEditor ? .fieldEditor : .textEditor
        }
        if firstResponder is NSTextField { return .fieldEditor }
        return .control
    }

    /// The responder receiving a key event. An event with no window of its own falls back to
    /// the key window's first responder.
    static func responder(for event: NSEvent) -> TranscriberFocusModalityLogic.Responder {
        responder(for: event.window?.firstResponder ?? NSApp?.keyWindow?.firstResponder)
    }

    /// Sets the input modality directly, for a test or a render host.
    func setInput(_ input: TranscriberFocusInput) {
        lastInput = input
    }
}

// MARK: - TAB BUTTON FOCUS
private struct TranscriberTabButtonsTakeFocusKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True only in a render host. macOS gives a button focus only with the system's keyboard
    /// navigation setting on, so a host turns this on to focus a real tab on any machine.
    var transcriberTabButtonsTakeFocus: Bool {
        get { self[TranscriberTabButtonsTakeFocusKey.self] }
        set { self[TranscriberTabButtonsTakeFocusKey.self] = newValue }
    }
}

private struct TranscriberTabButtonFocus<ID: Hashable>: ViewModifier {
    let focusedTab: FocusState<ID?>.Binding
    let id: ID
    @Environment(\.transcriberTabButtonsTakeFocus) private var takesFocus

    @ViewBuilder
    private func target(_ content: Content) -> some View {
        if takesFocus { content.focusable() } else { content }
    }

    func body(content: Content) -> some View {
        target(content).focused(focusedTab, equals: id)
    }
}

extension View {
    /// Binds one tab button to its row's focus state, so the row knows which tab holds focus and
    /// draws a single ring.
    func transcriberTabButtonFocus<ID: Hashable>(_ focusedTab: FocusState<ID?>.Binding, equals id: ID) -> some View {
        modifier(TranscriberTabButtonFocus(focusedTab: focusedTab, id: id))
    }
}
