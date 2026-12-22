// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber List Keyboard
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Keyboard selection for list screens: moving a selection, keeping it through a refresh, and
// deciding which key presses a list takes from the window and which it leaves alone.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. SELECTION
enum TranscriberListSelection {
    /// The item one step up or down. With nothing selected, down picks the first item and up the
    /// last; at either end the selection stays put.
    static func moved<ID: Hashable>(_ current: ID?, in order: [ID], by offset: Int) -> ID? {
        guard !order.isEmpty else { return nil }
        guard let current, let index = order.firstIndex(of: current) else {
            return offset >= 0 ? order.first : order.last
        }
        return order[min(max(index + offset, 0), order.count - 1)]
    }

    /// The selection after the list refreshed. A surviving item stays selected; a removed one
    /// passes the selection to the item that took its place, or the one before it at the end.
    static func reconciled<ID: Hashable>(_ current: ID?, previousOrder: [ID], newOrder: [ID]) -> ID? {
        guard !newOrder.isEmpty else { return nil }
        guard let current else { return newOrder.first }
        if newOrder.contains(current) { return current }
        if let oldIndex = previousOrder.firstIndex(of: current) {
            let survivors = Set(newOrder)
            if let after = previousOrder[(oldIndex + 1)...].first(where: survivors.contains) { return after }
            if let before = previousOrder[..<oldIndex].last(where: survivors.contains) { return before }
        }
        return newOrder.first
    }
}

// MARK: - 3. KEY ROUTING
enum TranscriberListCommand: Equatable {
    /// The contextMenu command opens the anchored item menu for the selected item.
    case moveUp, moveDown, activate, escape, itemMenu
    case shortcut(TranscriberShortcut)
}

enum TranscriberKeyRouting {
    /// What holds the keyboard when a key is pressed.
    enum Focus: Equatable {
        /// No text input: a button, the list or the window itself.
        case none
        /// A one-line field such as the search field, which keeps typing and editing keys.
        case singleLineField
        /// A multi-line editor such as the chat composer, which keeps every key.
        case multiLineEditor
    }

    /// The list command a key press is, or nil to let the window handle it as it would anyway.
    /// A key the menu bar owns is never taken. A multi-line editor gives up only the shortcuts
    /// in `editorShortcuts`, so a panel can still be closed from inside it. A one-line field keeps
    /// a bare Space unless `fieldTakesSpace` says the screen's selected stop needs it, such as a
    /// disclosure that toggles while the search field still holds the focus. The bare left and
    /// right arrows move a field's caret, so a screen takes them only with `takesSideArrows`, as a
    /// table that folds rows in and out does while its search field is empty.
    static func command(
        for shortcut: TranscriberShortcut,
        focus: Focus,
        menuOwnsShortcut: Bool,
        hasMarkedText: Bool = false,
        editorShortcuts: Set<TranscriberShortcut> = [],
        fieldTakesSpace: Bool = false,
        takesSideArrows: Bool = false
    ) -> TranscriberListCommand? {
        // Candidate selection belongs to the input method until the field commits its marked text.
        if menuOwnsShortcut || hasMarkedText { return nil }
        if focus == .multiLineEditor {
            return editorShortcuts.contains(shortcut) ? .shortcut(shortcut) : nil
        }
        // Shift-F10 is the keyboard context-menu key on keyboards without a Menu key.
        if shortcut.key == .f10, shortcut.modifiers == [.shift] { return .itemMenu }
        if shortcut.key == .menuKey { return .itemMenu }
        switch (shortcut.key, shortcut.modifiers.isEmpty) {
        case (.upArrow, true): return .moveUp
        case (.downArrow, true): return .moveDown
        case (.returnKey, true): return .activate
        case (.character(" "), true) where focus == .none || (fieldTakesSpace && focus == .singleLineField):
            return .shortcut(shortcut)
        case (.leftArrow, true) where takesSideArrows, (.rightArrow, true) where takesSideArrows:
            return .shortcut(shortcut)
        case (.escape, true): return .escape
        case (.delete, _):
            // Delete edits text in a field; the list never takes it.
            return nil
        default:
            break
        }
        let held = shortcut.modifiers.intersection([.command, .control])
        guard !held.isEmpty else { return nil }
        return .shortcut(shortcut)
    }

    @MainActor
    static func focus(of responder: NSResponder?) -> Focus {
        guard let textView = responder as? NSTextView else { return .none }
        return textView.isFieldEditor ? .singleLineField : .multiLineEditor
    }
}

// MARK: - 4. KEY MONITOR
/// Watches key presses in the window that hosts it and hands list commands to `handler`, with
/// what held the keyboard. The handler answers whether it used the command; an unused key goes
/// on to the window unchanged.
/// Sheets, alerts and other windows never reach it, and it stands aside under a floating panel.
struct TranscriberKeyMonitor: NSViewRepresentable {
    var isActive: Bool
    var editorShortcuts: Set<TranscriberShortcut> = []
    var fieldTakesSpace = false
    var takesSideArrows = false
    /// Type-to-select in a keyboard list or grid: a bare letter or digit while nothing holds the
    /// keyboard. Answers whether the key was used; an unused one goes on to the window unchanged.
    var onTypeSelect: ((String) -> Bool)? = nil
    var handler: (TranscriberListCommand, TranscriberKeyRouting.Focus) -> Bool

    /// Whether the monitor takes keys: its page must want it active and its environment must not
    /// be suspended under a floating panel.
    static func isActive(_ requested: Bool, suspended: Bool) -> Bool {
        requested && !suspended
    }

    func makeNSView(context: Context) -> MonitorView {
        let view = MonitorView()
        view.configuration = (Self.isActive(isActive, suspended: context.environment.transcriberKeyMonitorsSuspended),
                              editorShortcuts, fieldTakesSpace, takesSideArrows, onTypeSelect, handler)
        return view
    }

    func updateNSView(_ view: MonitorView, context: Context) {
        view.configuration = (Self.isActive(isActive, suspended: context.environment.transcriberKeyMonitorsSuspended),
                              editorShortcuts, fieldTakesSpace, takesSideArrows, onTypeSelect, handler)
    }

    static func dismantleNSView(_ view: MonitorView, coordinator: ()) {
        view.removeMonitor()
    }

    final class MonitorView: NSView {
        var configuration: (isActive: Bool, editorShortcuts: Set<TranscriberShortcut>, fieldTakesSpace: Bool,
                            takesSideArrows: Bool, onTypeSelect: ((String) -> Bool)?,
                            handler: (TranscriberListCommand, TranscriberKeyRouting.Focus) -> Bool)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeMonitor()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                return MainActor.assumeIsolated { self.handle(event) ? nil : event }
            }
        }

        func removeMonitor() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        @MainActor
        private func handle(_ event: NSEvent) -> Bool {
            guard let configuration, configuration.isActive,
                  let window, event.window === window, window.attachedSheet == nil,
                  let shortcut = TranscriberShortcut(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers,
                                                flags: event.modifierFlags) else { return false }
            let focus = TranscriberKeyRouting.focus(of: window.firstResponder)
            if focus == .none, let onTypeSelect = configuration.onTypeSelect,
               shortcut.modifiers.intersection([.command, .control, .option]).isEmpty,
               let characters = event.charactersIgnoringModifiers, !characters.isEmpty,
               characters.unicodeScalars.allSatisfy({ CharacterSet.alphanumerics.contains($0) || $0 == " " }),
               onTypeSelect(characters) {
                return true
            }
            let command = TranscriberKeyRouting.command(
                for: shortcut,
                focus: focus,
                menuOwnsShortcut: shortcut.isOwned(by: NSApp.mainMenu),
                hasMarkedText: TranscriberSearchFieldLogic.isComposing(in: window),
                editorShortcuts: configuration.editorShortcuts,
                fieldTakesSpace: configuration.fieldTakesSpace,
                takesSideArrows: configuration.takesSideArrows
            )
            guard let command else { return false }
            return configuration.handler(command, focus)
        }
    }
}

// MARK: - 5. SUSPENSION
private struct TranscriberKeyMonitorsSuspendedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True under a panel that floats over the window, such as global search: the screens
    /// beneath it leave every key to the panel, as they would to a sheet.
    var transcriberKeyMonitorsSuspended: Bool {
        get { self[TranscriberKeyMonitorsSuspendedKey.self] }
        set { self[TranscriberKeyMonitorsSuspendedKey.self] = newValue }
    }
}

extension View {
    /// Routes list keys in this view's window to `handler` while `isActive` is true.
    func transcriberKeyMonitor(
        isActive: Bool,
        editorShortcuts: Set<TranscriberShortcut> = [],
        fieldTakesSpace: Bool = false,
        takesSideArrows: Bool = false,
        onTypeSelect: ((String) -> Bool)? = nil,
        handler: @escaping (TranscriberListCommand, TranscriberKeyRouting.Focus) -> Bool
    ) -> some View {
        background(
            TranscriberKeyMonitor(isActive: isActive, editorShortcuts: editorShortcuts, fieldTakesSpace: fieldTakesSpace,
                             takesSideArrows: takesSideArrows, onTypeSelect: onTypeSelect, handler: handler)
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        )
    }
}
