// ───────────────────────────────────────────────────────────────
// MODULE: Hotkey Shortcut Recorder
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import Observation

// MARK: - 2. HOTKEY SHORTCUT CAPTURE STATE
/// Records either one bare modifier or a modifier chord, and completes only after
/// every recorded key is released so resumed global monitors never see its tail.
struct HotkeyShortcutCaptureState {
    let target: ShortcutAssignment
    let requiresCombination: Bool
    private(set) var completed: HotkeyConfig?
    private(set) var rejectedChord = false
    private var bareModifierKeyCode: UInt16?
    private var pendingCombination: HotkeyConfig?
    private var combinationKeyIsDown = false

    init(target: ShortcutAssignment, requiresCombination: Bool = false) {
        self.target = target
        self.requiresCombination = requiresCombination
    }

    private static let heldModifierFlags: NSEvent.ModifierFlags = [.command, .control, .option, .shift, .function]

    @discardableResult
    mutating func keyDown(keyCode: UInt16, flags: NSEvent.ModifierFlags, isRepeat: Bool) -> Bool {
        bareModifierKeyCode = nil
        if pendingCombination != nil {
            return combinationKeyIsDown && pendingCombination?.combinationKeyCode == keyCode
        }
        guard !isRepeat else { return false }
        let modifiers = HotkeyConfig.supportedCombinationModifiers(from: flags)
        guard !modifiers.isEmpty else { return false }
        let candidate = HotkeyConfig.combination(modifiers: modifiers, keyCode: keyCode)
        guard ShortcutHotkeyPolicy.allowsCombination(candidate, action: target) else {
            rejectedChord = true
            return false
        }
        rejectedChord = false
        pendingCombination = candidate
        combinationKeyIsDown = true
        return true
    }

    @discardableResult
    mutating func keyUp(keyCode: UInt16, flags: NSEvent.ModifierFlags) -> Bool {
        let captured = combinationKeyIsDown && pendingCombination?.combinationKeyCode == keyCode
        if captured { combinationKeyIsDown = false }
        completeCombinationIfReleased(flags: flags)
        return captured
    }

    mutating func flagsChanged(keyCode: UInt16, flags: NSEvent.ModifierFlags) {
        defer { completeCombinationIfReleased(flags: flags) }
        guard pendingCombination == nil, let label = HotkeyConfig.label(for: keyCode) else { return }
        let otherModifiers = flags.intersection(Self.heldModifierFlags)
            .subtracting(Self.modifierFlag(for: keyCode))
        if Self.isModifierDown(keyCode: keyCode, flags: flags) {
            // Only a modifier pressed on its own can become a bare-modifier shortcut.
            bareModifierKeyCode = otherModifiers.isEmpty ? keyCode : nil
        } else if bareModifierKeyCode == keyCode {
            bareModifierKeyCode = nil
            if otherModifiers.isEmpty {
                if requiresCombination {
                    rejectedChord = true
                } else {
                    completed = HotkeyConfig(keyCode: keyCode, label: label)
                }
            }
        } else {
            bareModifierKeyCode = nil
        }
    }

    private mutating func completeCombinationIfReleased(flags: NSEvent.ModifierFlags) {
        guard let pendingCombination, !combinationKeyIsDown,
              HotkeyConfig.supportedCombinationModifiers(from: flags).isEmpty else { return }
        completed = pendingCombination
    }

    private static func modifierFlag(for keyCode: UInt16) -> NSEvent.ModifierFlags {
        HotkeyConfig.modifierFlag(for: keyCode)
    }

    private static func isModifierDown(keyCode: UInt16, flags: NSEvent.ModifierFlags) -> Bool {
        HotkeyConfig.isModifierKeyDown(keyCode: keyCode, flags: flags)
    }
}

extension HotkeyConfig {
    /// The modifier flag a key code carries, so recorders and previews share one mapping.
    static func modifierFlag(for keyCode: UInt16) -> NSEvent.ModifierFlags {
        switch keyCode {
        case 55, 54: return .command
        case 56, 60: return .shift
        case 58, 61: return .option
        case 59, 62: return .control
        case 63: return .function
        default: return []
        }
    }

    static func isModifierKeyDown(keyCode: UInt16, flags: NSEvent.ModifierFlags) -> Bool {
        let flag = modifierFlag(for: keyCode)
        return !flag.isEmpty && flags.contains(flag)
    }

    /// Keeps the tracked modifier key codes whose flags are still held so a combination
    /// key press never replaces a real left or right modifier with a canonical one.
    static func reconciledModifierKeyCodes(
        _ pressedKeyCodes: Set<UInt16>,
        flags: NSEvent.ModifierFlags
    ) -> Set<UInt16> {
        pressedKeyCodes.filter { keyCode in
            let flag = modifierFlag(for: keyCode)
            return !flag.isEmpty && flags.contains(flag)
        }
    }
}

// MARK: - 3. CLICKS WHILE RECORDING
/// A recorder takes every key press, so a click that puts the caret in a text field ends the
/// recording and the field gets what is typed next.
@MainActor
enum ShortcutCaptureClick {
    static func landsInTextField(_ event: NSEvent) -> Bool {
        guard let content = event.window?.contentView else { return false }
        return isTextField(at: event.locationInWindow, in: content)
    }

    /// `point` is in window coordinates.
    static func isTextField(at point: NSPoint, in content: NSView) -> Bool {
        let hit = content.hitTest(content.superview?.convert(point, from: nil) ?? point)
        return (hit as? NSTextField)?.isEditable == true || (hit as? NSTextView)?.isEditable == true
    }
}

// MARK: - 4. HOTKEY SHORTCUT RECORDER
/// Owns one Shortcuts-page capture: global hotkey monitors stay suspended from
/// start until commit, Escape, or teardown, and are resumed before saving.
@MainActor @Observable
final class HotkeyShortcutRecorder {
    static let busyMessage = "Finish recording or processing before changing shortcuts."
    static let installFailedMessage = "Could not start shortcut recording. Try again."

    private(set) var target: ShortcutAssignment?
    private(set) var rejectedChord = false
    private(set) var requiresCombination = false
    /// The modifiers held right now while capturing, so the recorder cell can show them live.
    private(set) var heldModifiers: NSEvent.ModifierFlags = []
    /// The window that was key when capture started; only its resignation ends capture.
    private(set) weak var window: NSWindow?
    private var state: HotkeyShortcutCaptureState?
    private var monitor: Any?
    private var timeoutTask: Task<Void, Never>?
    private var release: (() -> Void)?
    private var clear: (() -> Void)?
    private let addMonitor: (@escaping (NSEvent) -> NSEvent?) -> Any?
    private let removeMonitor: (Any) -> Void
    private let keyWindow: @MainActor () -> NSWindow?
    private let timeout: Duration

    init(
        addMonitor: @escaping (@escaping (NSEvent) -> NSEvent?) -> Any? = {
            NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged, .leftMouseDown], handler: $0)
        },
        removeMonitor: @escaping (Any) -> Void = { NSEvent.removeMonitor($0) },
        keyWindow: @escaping @MainActor () -> NSWindow? = { NSApp?.keyWindow },
        timeout: Duration = .seconds(30)
    ) {
        self.addMonitor = addMonitor
        self.removeMonitor = removeMonitor
        self.keyWindow = keyWindow
        self.timeout = timeout
    }

    /// Returns a message when capture could not start.
    func start(
        _ target: ShortcutAssignment,
        requiresCombination: Bool = false,
        acquire: () -> Bool,
        release: @escaping () -> Void,
        clear: (() -> Void)? = nil,
        commit: @escaping (HotkeyConfig) -> Void
    ) -> String? {
        cancel()
        guard acquire() else { return Self.busyMessage }
        self.release = release
        self.clear = clear
        self.target = target
        let capture = HotkeyShortcutCaptureState(target: target, requiresCombination: requiresCombination)
        self.requiresCombination = capture.requiresCombination
        window = keyWindow()
        state = capture
        monitor = addMonitor { [weak self] event in
            guard let self else { return event }
            return self.handle(event, commit: commit) ? nil : event
        }
        guard monitor != nil else {
            cancel()
            return Self.installFailedMessage
        }
        // Every global shortcut stays paused while capture is open.
        timeoutTask = Task { [weak self, timeout] in
            do { try await Task.sleep(for: timeout) } catch { return }
            self?.cancel()
        }
        return nil
    }

    func windowDidResignKey(_ resigned: NSWindow?) {
        guard let window, resigned === window else { return }
        cancel()
    }

    func cancel() {
        if let monitor { removeMonitor(monitor) }
        monitor = nil
        timeoutTask?.cancel()
        timeoutTask = nil
        target = nil
        window = nil
        state = nil
        rejectedChord = false
        requiresCombination = false
        heldModifiers = []
        clear = nil
        let finish = release
        release = nil
        finish?()
    }

    /// Returns true when the event belongs to the recorder and must not reach the app.
    private func handle(_ event: NSEvent, commit: (HotkeyConfig) -> Void) -> Bool {
        guard var state else { return false }
        switch event.type {
        case .keyDown:
            if event.keyCode == 53 {
                cancel()
                return true
            }
            // Delete pressed alone is never a shortcut key, so it clears the shortcut instead.
            if event.keyCode == 51, let clear,
               HotkeyConfig.supportedCombinationModifiers(from: event.modifierFlags).isEmpty {
                cancel()
                clear()
                return true
            }
            state.keyDown(keyCode: event.keyCode, flags: event.modifierFlags, isRepeat: event.isARepeat)
        case .keyUp:
            state.keyUp(keyCode: event.keyCode, flags: event.modifierFlags)
        case .flagsChanged:
            state.flagsChanged(keyCode: event.keyCode, flags: event.modifierFlags)
        case .leftMouseDown:
            if ShortcutCaptureClick.landsInTextField(event) { cancel() }
            return false
        default:
            return false
        }
        self.state = state
        rejectedChord = state.rejectedChord
        // Arrow and function keys carry the fn flag; only a fn press of its own shows it held.
        heldModifiers = HotkeyConfig.supportedCombinationModifiers(from: event.modifierFlags)
            .union(event.type == .flagsChanged ? event.modifierFlags.intersection(.function) : [])
        if let hotkey = state.completed {
            // Resume monitors before saving; saving may reconfigure and start them.
            cancel()
            commit(hotkey)
        }
        return event.type != .flagsChanged
    }
}
