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
    /// in `editorShortcuts`, so a panel can still be closed from inside it. Escape listed there comes
    /// back as `escape`, the same command it is outside the editor. A one-line field keeps
    /// a bare Space unless `fieldTakesSpace` says the screen's selected stop needs it, such as a
    /// disclosure that toggles while the search field still holds the focus. The bare left and
    /// right arrows move a field's caret, so a screen takes them only with `takesSideArrows`, as a
    /// table that folds rows in and out does while its search field is empty. Delete edits text, so
    /// only a menu that shows it on a row takes it, with `takesDelete`, before anything is typed.
    static func command(
        for shortcut: TranscriberShortcut,
        focus: Focus,
        menuOwnsShortcut: Bool,
        hasMarkedText: Bool = false,
        editorShortcuts: Set<TranscriberShortcut> = [],
        fieldTakesSpace: Bool = false,
        takesSideArrows: Bool = false,
        takesDelete: Bool = false
    ) -> TranscriberListCommand? {
        // Candidate selection belongs to the input method until the field commits its marked text.
        if menuOwnsShortcut || hasMarkedText { return nil }
        if focus == .multiLineEditor {
            guard editorShortcuts.contains(shortcut) else { return nil }
            return shortcut == .escape ? .escape : .shortcut(shortcut)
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
        case (.delete, true) where takesDelete:
            return .shortcut(shortcut)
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

    /// Whether a key drives a list rather than running a command: anything pressed without
    /// Command, Control or Option. A sidebar row that holds the keyboard keeps these for itself.
    static func isListKey(_ shortcut: TranscriberShortcut) -> Bool {
        shortcut.modifiers.intersection([.command, .control, .option]).isEmpty
    }

    /// Whether a key presses the focused control of the page. The window's responder cannot tell a
    /// focused button from a page without focus, so the page reports what its controls hold, and
    /// Space then reaches the button rather than the list's own Space or its type-to-select.
    static func pressesControl(_ shortcut: TranscriberShortcut, focus: Focus, controlHoldsFocus: Bool) -> Bool {
        controlHoldsFocus && focus == .none && shortcut == TranscriberShortcut(" ")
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
/// Sheets, alerts and other windows never reach it, and it stands aside under a floating panel
/// and while a menu drawn inside the page owns the keys of the window.
struct TranscriberKeyMonitor: NSViewRepresentable {
    var isActive: Bool
    var editorShortcuts: Set<TranscriberShortcut> = []
    var fieldTakesSpace = false
    var takesSideArrows = false
    var takesDelete = false
    /// True for the monitor of a menu over its page: every other monitor of the window leaves the
    /// keys to it, so no page has to know that a menu is open.
    var ownsKeys = false
    /// Type-to-select in a keyboard list or grid: a bare letter or digit while nothing holds the
    /// keyboard. Answers whether the key was used; an unused one goes on to the window unchanged.
    var onTypeSelect: ((String) -> Bool)? = nil
    var handler: (TranscriberListCommand, TranscriberKeyRouting.Focus) -> Bool
    /// Command keys the page takes although an input method is composing, such as a save that has
    /// to include that text.
    var composingShortcuts: Set<TranscriberShortcut> = []

    /// Whether the monitor takes keys: its page must want it active and its environment must not
    /// be suspended under a floating panel.
    static func isActive(_ requested: Bool, suspended: Bool) -> Bool {
        requested && !suspended
    }

    func makeNSView(context: Context) -> MonitorView {
        let view = MonitorView()
        view.configuration = (Self.isActive(isActive, suspended: context.environment.transcriberKeyMonitorsSuspended),
                              editorShortcuts, fieldTakesSpace, takesSideArrows, onTypeSelect, handler)
        view.composingShortcuts = composingShortcuts
        view.listKeysSuspended = context.environment.transcriberListKeysSuspended
        view.controlHoldsFocus = context.environment.transcriberControlHoldsFocus
        view.takesDelete = takesDelete
        view.ownsKeys = ownsKeys
        return view
    }

    func updateNSView(_ view: MonitorView, context: Context) {
        view.configuration = (Self.isActive(isActive, suspended: context.environment.transcriberKeyMonitorsSuspended),
                              editorShortcuts, fieldTakesSpace, takesSideArrows, onTypeSelect, handler)
        view.composingShortcuts = composingShortcuts
        view.listKeysSuspended = context.environment.transcriberListKeysSuspended
        view.controlHoldsFocus = context.environment.transcriberControlHoldsFocus
        view.takesDelete = takesDelete
        view.ownsKeys = ownsKeys
    }

    static func dismantleNSView(_ view: MonitorView, coordinator: ()) {
        view.removeMonitor()
    }

    final class MonitorView: NSView {
        var configuration: (isActive: Bool, editorShortcuts: Set<TranscriberShortcut>, fieldTakesSpace: Bool,
                            takesSideArrows: Bool, onTypeSelect: ((String) -> Bool)?,
                            handler: (TranscriberListCommand, TranscriberKeyRouting.Focus) -> Bool)?
        var listKeysSuspended = false
        var controlHoldsFocus = false
        var takesDelete = false
        var ownsKeys = false {
            didSet {
                guard ownsKeys != oldValue else { return }
                Self.owners.removeAll { $0.view == nil || $0.view === self }
                if ownsKeys { Self.owners.append(Owner(view: self)) }
            }
        }
        private var monitor: Any?
        var composingShortcuts: Set<TranscriberShortcut> = []

        private struct Owner {
            weak var view: MonitorView?
        }

        /// The menus that own the keys of their window, the one opened last at the end.
        private static var owners: [Owner] = []

        /// The monitor that owns the keys of `window`, or nil while no menu stands over its page.
        static func owner(in window: NSWindow) -> MonitorView? {
            owners.last { $0.view?.window === window && $0.view?.configuration?.isActive == true }?.view
        }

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
            if let owner = Self.owner(in: window), owner !== self { return false }
            // A held Delete goes on editing and never runs a row.
            if shortcut.key == .delete, event.isARepeat { return false }
            if listKeysSuspended, !ownsKeys, TranscriberKeyRouting.isListKey(shortcut) { return false }
            let focus = TranscriberKeyRouting.focus(of: window.firstResponder)
            if TranscriberKeyRouting.pressesControl(shortcut, focus: focus, controlHoldsFocus: controlHoldsFocus) { return false }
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
                hasMarkedText: !composingShortcuts.contains(shortcut)
                    && TranscriberSearchFieldLogic.isComposing(in: window),
                editorShortcuts: configuration.editorShortcuts,
                fieldTakesSpace: configuration.fieldTakesSpace,
                takesSideArrows: configuration.takesSideArrows,
                takesDelete: takesDelete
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

private struct TranscriberListKeysSuspendedKey: EnvironmentKey {
    static let defaultValue = false
}

private struct TranscriberControlHoldsFocusKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True under a panel that floats over the window, such as global search: the screens
    /// beneath it leave every key to the panel, as they would to a sheet.
    var transcriberKeyMonitorsSuspended: Bool {
        get { self[TranscriberKeyMonitorsSuspendedKey.self] }
        set { self[TranscriberKeyMonitorsSuspendedKey.self] = newValue }
    }

    /// True while the sidebar holds the keyboard: a page keeps its Command shortcuts and leaves
    /// the arrows, Return, Space and Escape to the focused sidebar row.
    var transcriberListKeysSuspended: Bool {
        get { self[TranscriberListKeysSuspendedKey.self] }
        set { self[TranscriberListKeysSuspendedKey.self] = newValue }
    }

    /// True while something inside the page holds the keyboard, so Space presses a focused button.
    var transcriberControlHoldsFocus: Bool {
        get { self[TranscriberControlHoldsFocusKey.self] }
        set { self[TranscriberControlHoldsFocusKey.self] = newValue }
    }
}

extension View {
    /// Routes list keys in this view's window to `handler` while `isActive` is true.
    func transcriberKeyMonitor(
        isActive: Bool,
        editorShortcuts: Set<TranscriberShortcut> = [],
        fieldTakesSpace: Bool = false,
        takesSideArrows: Bool = false,
        takesDelete: Bool = false,
        ownsKeys: Bool = false,
        onTypeSelect: ((String) -> Bool)? = nil,
        composingShortcuts: Set<TranscriberShortcut> = [],
        handler: @escaping (TranscriberListCommand, TranscriberKeyRouting.Focus) -> Bool
    ) -> some View {
        background(
            TranscriberKeyMonitor(isActive: isActive, editorShortcuts: editorShortcuts, fieldTakesSpace: fieldTakesSpace,
                             takesSideArrows: takesSideArrows, takesDelete: takesDelete, ownsKeys: ownsKeys,
                             onTypeSelect: onTypeSelect, handler: handler, composingShortcuts: composingShortcuts)
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        )
    }
}
