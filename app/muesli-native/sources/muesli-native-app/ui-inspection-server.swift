// ───────────────────────────────────────────────────────────────
// MODULE: UI Inspection Server
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import MuesliCore

// MARK: - 2. SERVER
/// Answers `muesli-cli ui` from inside the running app. The app draws its own windows into a PNG,
/// reads their accessibility tree and posts key and mouse events into its own queue, so no helper
/// process needs Screen Recording or Accessibility and macOS shows no window picker. It listens on
/// the distributed notices the command line already uses and opens no port. Off unless
/// `MUESLI_UI_INSPECTION=1` or the `MuesliUIInspection` default was set when the app launched;
/// while off it answers every request with `ui_inspection_disabled` and touches no window.
@MainActor
final class UIInspectionServer {
    struct Hooks {
        var mainWindow: @MainActor () -> NSWindow?
        var navigate: @MainActor (UIInspectionScreen) -> Void
        /// How long a key press or a click is given to settle before the reply goes out, so a
        /// `ui focus` that follows reads the state the input led to.
        var settleDelay: TimeInterval = 0.25
        /// How long an app that is off waits before it says so, so that when a second Muesli
        /// with inspection on also runs, that app's answer lands first.
        var disabledDelay: TimeInterval = 0.5
        var bundleIdentifier: String? = Bundle.main.bundleIdentifier
        /// Activates the app and makes the window key. A test passes a stand-in, because a test
        /// process cannot activate.
        var bringForward: @MainActor (NSWindow) -> Void = { UIInspector.bringForward($0) }
    }

    let isEnabled: Bool
    private let hooks: Hooks
    private let distributed: DistributedNotificationCenter
    private var observer: NSObjectProtocol?

    init(isEnabled: Bool, hooks: Hooks, distributed: DistributedNotificationCenter = .default()) {
        self.isEnabled = isEnabled
        self.hooks = hooks
        self.distributed = distributed
        observer = distributed.addObserver(forName: UIInspection.requestNotification, object: nil, queue: .main) { [weak self] note in
            let request = UIInspectionRequest.decode(userInfo: note.userInfo)
            MainActor.assumeIsolated {
                guard let self, let request else { return }
                self.handle(request) { reply in
                    Self.write(reply, to: request.replyPath)
                }
            }
        }
    }

    private static var running: UIInspectionServer?

    /// Starts the one server of the app. The main window is the dashboard window, found by its
    /// window controller, so the server needs nothing the controller keeps private.
    static func start(controller: MuesliController) {
        running?.stop()
        running = UIInspectionServer(isEnabled: enabledAtLaunch(), hooks: .init(
            mainWindow: { NSApp.windows.first { $0.delegate is RecentHistoryWindowController } },
            navigate: { [weak controller] screen in controller?.openSidebarDestination(DashboardTab(inspectionScreen: screen)) }
        ))
    }

    /// Reads both switches the way the app does at launch.
    static func enabledAtLaunch(environment: [String: String] = ProcessInfo.processInfo.environment,
                                defaults: UserDefaults = .standard) -> Bool {
        UIInspection.isEnabled(environment: environment, defaultsValue: defaults.bool(forKey: UIInspection.defaultsKey))
    }

    deinit {
        if let observer { distributed.removeObserver(observer) }
    }

    func stop() {
        if let observer {
            distributed.removeObserver(observer)
            self.observer = nil
        }
    }

    // MARK: - 3. REQUEST HANDLING
    /// Runs one request and hands its reply to `completion`, at once or, for input, after the
    /// settle delay. A request whose reply path the app would not write to is dropped unanswered.
    func handle(_ request: UIInspectionRequest, completion: @escaping @MainActor (UIInspectionReply) -> Void) {
        guard UIInspection.isAcceptableReplyPath(request.replyPath) else { return }
        if let wanted = request.bundleID, wanted != hooks.bundleIdentifier { return }
        guard isEnabled else {
            let bundle = hooks.bundleIdentifier ?? "com.muesli.app"
            after(hooks.disabledDelay) { completion(UIInspectionReply(id: request.id, failure: .init(
                code: UIInspectionReply.disabledCode,
                message: "UI inspection is off in the running \(AppIdentity.displayName).",
                fix: "Quit \(AppIdentity.displayName), run `defaults write \(bundle) \(UIInspection.defaultsKey) -bool true` (or launch it with \(UIInspection.environmentKey)=1), then open it again."
            ))) }
            return
        }
        do {
            switch request.command {
            case .windows:
                completion(UIInspectionReply(id: request.id, windows: UIInspector.windows(main: hooks.mainWindow())))
            case .navigate:
                guard let screen = request.screen.flatMap(UIInspectionScreen.parse) else {
                    throw UIInspector.Failure.invalid("Unknown screen \(request.screen ?? "").")
                }
                hooks.navigate(screen)
                after(hooks.settleDelay) {
                    completion(UIInspectionReply(id: request.id, action: .init(performed: "navigate \(screen.rawValue)", method: "sidebar destination")))
                }
            case .snapshot, .tree, .focus, .key, .click:
                let (window, name) = try resolve(request.window)
                try run(request, window: window, name: name, completion: completion)
            }
        } catch let failure as UIInspector.Failure {
            completion(UIInspectionReply(id: request.id, failure: failure.replyFailure))
        } catch {
            completion(UIInspectionReply(id: request.id, failure: .init(code: UIInspectionReply.failedCode, message: error.localizedDescription)))
        }
    }

    private func run(_ request: UIInspectionRequest, window: NSWindow, name: String,
                     completion: @escaping @MainActor (UIInspectionReply) -> Void) throws {
        switch request.command {
        case .snapshot:
            guard let out = request.out else { throw UIInspector.Failure.invalid("snapshot needs --out <path.png>.") }
            let result = try UIInspector.snapshot(window, to: out, overwrite: request.overwrite == true)
            completion(UIInspectionReply(id: request.id, snapshot: result))
        case .tree:
            completion(UIInspectionReply(id: request.id, tree: UIInspector.tree(of: window)))
        case .focus:
            completion(UIInspectionReply(id: request.id, focus: UIInspector.focus(in: window, name: name)))
        case .key:
            guard let combo = request.combo.flatMap(UIKeyCombo.parse) else {
                throw UIInspector.Failure.invalid("Unknown key combo \(request.combo ?? "").")
            }
            let events = UIInspector.keyEvents(combo, in: window)
            post(events, to: window, request: request, completion: completion) {
                UIActionResult(performed: "key \(combo.canonical)", method: "posted key events", window: name)
            }
        case .click:
            switch try UIInspector.clickTarget(request, in: window, name: name) {
            case let .press(element, target):
                // The press runs after the reply, so a press that opens a modal alert, which
                // holds the main thread until it closes, cannot make the command time out.
                completion(UIInspectionReply(id: request.id, action: .init(
                    performed: "press", method: "accessibility press, run after this reply", window: name, target: target)))
                let bringForward = hooks.bringForward
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        bringForward(window)
                        _ = AXReader.press(element)
                    }
                }
            case let .mouse(point, target):
                post(UIInspector.mouseEvents(at: point, in: window), to: window, request: request, completion: completion) {
                    UIActionResult(performed: "click \(UIRect.number(point.x)),\(UIRect.number(point.y))",
                                   method: target == nil ? "posted mouse events" : "posted mouse events at the element's center",
                                   window: name, target: target)
                }
            }
        case .windows, .navigate:
            break
        }
    }

    /// Brings the window forward and waits for it to become key before posting, because AppKit
    /// sends key and mouse events to the key window, and an app the system did not activate has
    /// none. A window that is still not key gets no events and the reply says so.
    private func post(_ events: [NSEvent], to window: NSWindow, request: UIInspectionRequest,
                      completion: @escaping @MainActor (UIInspectionReply) -> Void,
                      result: @escaping @MainActor () -> UIActionResult) {
        hooks.bringForward(window)
        let settle = hooks.settleDelay
        after(settle) { [weak self] in
            guard window.isKeyWindow else {
                completion(UIInspectionReply(id: request.id, failure: .init(
                    code: UIInspectionReply.failedCode,
                    message: "\(AppIdentity.displayName) could not make the window key, so no input was sent.",
                    fix: "Click \(AppIdentity.displayName)'s window once, or check that no other app holds the focus, then run the command again.")))
                return
            }
            for event in events { NSApp.postEvent(event, atStart: false) }
            self?.after(settle) { completion(UIInspectionReply(id: request.id, action: result())) }
        }
    }

    private func resolve(_ text: String?) throws -> (NSWindow, String) {
        guard let selector = UIWindowSelector.parse(text) else {
            throw UIInspector.Failure.invalid("Unknown window \(text ?? ""). Use one of \(UIWindowSelector.names.joined(separator: ", ")).")
        }
        guard let window = UIInspector.window(selector, main: hooks.mainWindow()) else {
            throw UIInspector.Failure.notFound("No \(selector.name) window is open.",
                fix: selector == .search ? "Press Command-K or click Search first."
                    : selector == .settings ? "Run `muesli-cli ui navigate settings` to open the Settings window."
                    : "Run `muesli-cli ui navigate meetings` to open the main window, or `muesli-cli ui windows`.")
        }
        // An inactive app has no key window, so `key` falls back to the main window.
        if selector == .key, NSApp.keyWindow == nil { return (window, "main") }
        return (window, selector.name)
    }

    private func after(_ delay: TimeInterval, _ body: @escaping @MainActor () -> Void) {
        guard delay > 0 else { body(); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { MainActor.assumeIsolated { body() } }
    }

    // MARK: - 4. REPLY FILE
    /// Writes the reply beside its final name and renames it, so the waiting command never reads
    /// half a file, and never over a reply already there, so the first app to answer wins. The
    /// file is readable by the user alone.
    @discardableResult
    static func write(_ reply: UIInspectionReply, to path: String) -> Bool {
        guard UIInspection.isAcceptableReplyPath(path) else { return false }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(reply) else { return false }
        let temporary = path + "." + UUID().uuidString + ".partial"
        guard FileManager.default.createFile(atPath: temporary, contents: data, attributes: [.posixPermissions: 0o600]) else { return false }
        guard renamex_np(temporary, path, UInt32(RENAME_EXCL)) == 0 else {
            unlink(temporary)
            return false
        }
        return true
    }
}

// MARK: - 5. INSPECTOR
/// The window work behind each command, kept apart from the notices so a test can run it on a
/// window of its own.
@MainActor
enum UIInspector {
    enum Failure: Error, Equatable {
        case invalid(String)
        case notFound(String, fix: String? = nil)
        case failed(String)

        var replyFailure: UIInspectionReply.Failure {
            switch self {
            case .invalid(let message): return .init(code: UIInspectionReply.invalidCode, message: message)
            case .notFound(let message, let fix): return .init(code: UIInspectionReply.notFoundCode, message: message, fix: fix)
            case .failed(let message): return .init(code: UIInspectionReply.failedCode, message: message)
            }
        }
    }

    static let maximumDepth = 80
    static let maximumNodes = 6000

    // MARK: - 5.1 WINDOWS
    static func window(_ selector: UIWindowSelector, main: NSWindow?) -> NSWindow? {
        switch selector {
        case .main: return main
        case .search: return main?.attachedSheet
        case .settings: return NSApp.windows.first { $0.identifier == SettingsWindowController.windowIdentifier && $0.isVisible }
        case .key: return NSApp.keyWindow ?? main
        case .front: return NSApp.orderedWindows.first { $0.isVisible }
        case .number(let number): return NSApp.windows.first { $0.windowNumber == number }
        }
    }

    static func windows(main: NSWindow?) -> [UIWindowInfo] {
        NSApp.windows.map { window in
            let name: String
            if window === main { name = "main" }
            else if let main, window === main.attachedSheet { name = "search" }
            else if window.identifier == SettingsWindowController.windowIdentifier { name = "settings" }
            else { name = "#\(window.windowNumber)" }
            return UIWindowInfo(name: name, number: window.windowNumber, title: window.title,
                                className: String(describing: type(of: window)), frame: screenRect(window.frame),
                                visible: window.isVisible, key: window.isKeyWindow)
        }
    }

    static func screenRect(_ rect: NSRect) -> UIRect {
        UIRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height)
    }

    /// A screen rectangle in the window's top-left point space, the space of a snapshot.
    static func windowRect(_ rect: NSRect, in window: NSWindow) -> UIRect {
        let frame = window.frame
        return UIRect(x: rect.minX - frame.minX, y: frame.maxY - rect.maxY, width: rect.width, height: rect.height)
    }

    static func bringForward(_ window: NSWindow) {
        if !NSApp.isActive { NSApp.activate() }
        if !window.isKeyWindow { window.makeKeyAndOrderFront(nil) }
    }

    // MARK: - 5.2 SNAPSHOT
    /// Draws the window's frame view, title bar and traffic lights included, into a PNG at the
    /// window's backing scale. The app draws its own views, so nothing is read from the screen
    /// and no other window can show through.
    static func snapshot(_ window: NSWindow, to path: String, overwrite: Bool) throws -> UISnapshotResult {
        guard path.hasPrefix("/"), path.lowercased().hasSuffix(".png") else {
            throw Failure.invalid("The snapshot path must be absolute and end in .png.")
        }
        let url = URL(fileURLWithPath: path)
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.deletingLastPathComponent().path, isDirectory: &isFolder), isFolder.boolValue else {
            throw Failure.invalid("The folder of \(path) does not exist.")
        }
        if !overwrite, FileManager.default.fileExists(atPath: path) {
            throw Failure.invalid("\(path) exists. Pass --force to replace it.")
        }
        guard let content = window.contentView else { throw Failure.failed("The window has no content view.") }
        let view = content.superview ?? content
        view.layoutSubtreeIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            throw Failure.failed("The window could not be drawn into a bitmap.")
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            throw Failure.failed("The bitmap could not be encoded as PNG.")
        }
        try writePrivately(png, to: path, overwrite: overwrite)
        return UISnapshotResult(path: path, pixelWidth: bitmap.pixelsWide, pixelHeight: bitmap.pixelsHigh,
                                scale: window.backingScaleFactor, windowFrame: screenRect(window.frame),
                                windowNumber: window.windowNumber, includesChrome: view !== content)
    }

    /// Writes the picture readable by the user alone, since it can show meetings. Without
    /// overwrite the file is created exclusively and a link at the path is refused rather than
    /// followed. With overwrite a private file beside it is renamed over the path, which replaces
    /// a link instead of writing through it.
    static func writePrivately(_ data: Data, to path: String, overwrite: Bool) throws {
        let target = overwrite ? path + "." + UUID().uuidString + ".partial" : path
        let fd = open(target, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
        guard fd >= 0 else {
            let reason = String(cString: strerror(errno))
            throw Failure.invalid("\(path) could not be created: \(reason). Pass --force to replace an existing file.")
        }
        let written = data.withUnsafeBytes { buffer in write(fd, buffer.baseAddress, buffer.count) }
        let closed = close(fd)
        guard written == data.count, closed == 0 else {
            unlink(target)
            throw Failure.failed("Writing \(path) failed.")
        }
        if overwrite, rename(target, path) != 0 {
            let reason = String(cString: strerror(errno))
            unlink(target)
            throw Failure.failed("Replacing \(path) failed: \(reason).")
        }
    }

    // MARK: - 5.3 TREE
    static func tree(of window: NSWindow) -> UITreeNode {
        var budget = maximumNodes
        let children = roots(of: window).compactMap { node(for: $0, in: window, depth: 1, budget: &budget) }
        return UITreeNode(role: "AXWindow", subrole: AXReader.string(window, .subrole), title: window.title,
                          frame: windowRect(window.frame, in: window), focused: window.isKeyWindow, children: children)
    }

    /// The window's accessibility children, or, for a window AppKit does not expose yet (one that
    /// was never on screen), those of its frame view and then of its content view.
    static func roots(of window: NSWindow) -> [Any] {
        let direct = AXReader.children(of: window)
        if !direct.isEmpty { return direct }
        for view in [window.contentView?.superview, window.contentView].compactMap({ $0 }) {
            let children = AXReader.children(of: view)
            if !children.isEmpty { return children }
        }
        return []
    }

    static func node(for element: Any, in window: NSWindow, depth: Int, budget: inout Int) -> UITreeNode? {
        guard budget > 0 else { return nil }
        budget -= 1
        var children: [UITreeNode] = []
        if depth < maximumDepth {
            for child in AXReader.children(of: element) {
                if let node = node(for: child, in: window, depth: depth + 1, budget: &budget) { children.append(node) }
            }
        }
        return describe(element, in: window, children: children)
    }

    static func describe(_ element: Any, in window: NSWindow, children: [UITreeNode] = []) -> UITreeNode {
        UITreeNode(
            role: AXReader.string(element, .role) ?? String(describing: type(of: element)),
            subrole: AXReader.string(element, .subrole),
            label: AXReader.string(element, .label),
            title: AXReader.string(element, .title),
            value: AXReader.string(element, .value),
            identifier: AXReader.string(element, .identifier),
            frame: AXReader.frame(element).map { windowRect($0, in: window) },
            focused: AXReader.bool(element, .focused),
            selected: AXReader.bool(element, .selected),
            enabled: AXReader.bool(element, .enabled),
            children: children
        )
    }

    /// The first element, depth first, whose identifier or whose label or title matches.
    static func find(in window: NSWindow, identifier: String?, label: String?) -> Any? {
        var budget = maximumNodes
        func search(_ element: Any, depth: Int) -> Any? {
            guard budget > 0, depth <= maximumDepth else { return nil }
            budget -= 1
            if let identifier, AXReader.string(element, .identifier) == identifier { return element }
            if let label, AXReader.string(element, .label) == label || AXReader.string(element, .title) == label { return element }
            for child in AXReader.children(of: element) {
                if let hit = search(child, depth: depth + 1) { return hit }
            }
            return nil
        }
        return roots(of: window).lazy.compactMap { search($0, depth: 1) }.first
    }

    // MARK: - 5.4 FOCUS
    static func focus(in window: NSWindow, name: String) -> UIFocusResult {
        let responder = window.firstResponder
        let fieldEditor = (responder as? NSTextView).map(\.isFieldEditor) ?? false
        let owner: NSView? = fieldEditor ? ((responder as? NSTextView)?.delegate as? NSView) : responder as? NSView
        let ringDrawn = window.isKeyWindow && NSApp.isActive && owner.map(drawsFocusRing) == true
        var element: UITreeNode?
        if let focused = deepestFocused(in: tree(of: window)) {
            element = focused
        } else if let owner, owner !== window.contentView {
            element = describe(owner, in: window)
        }
        return UIFocusResult(window: name, windowIsKey: window.isKeyWindow, appIsActive: NSApp.isActive,
                             responderClass: responder.map { String(describing: type(of: $0)) },
                             isFieldEditor: fieldEditor, focusRingDrawn: ringDrawn, element: element)
    }

    /// AppKit draws a ring only for a view whose ring type is not none and whose ring mask has an
    /// area; a plain NSView, a SwiftUI host and a field with the ring turned off have neither.
    static func drawsFocusRing(_ view: NSView) -> Bool {
        view.focusRingType != .none && !view.focusRingMaskBounds.isEmpty
    }

    static func deepestFocused(in node: UITreeNode) -> UITreeNode? {
        for child in node.children ?? [] {
            if let hit = deepestFocused(in: child) { return hit }
        }
        guard node.focused == true, node.role != "AXWindow" else { return nil }
        var leaf = node
        leaf.children = nil
        return leaf
    }

    // MARK: - 5.5 INPUT
    static func modifierFlags(_ modifiers: UIKeyCombo.Modifiers) -> NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers.contains(.command) { flags.insert(.command) }
        if modifiers.contains(.shift) { flags.insert(.shift) }
        if modifiers.contains(.option) { flags.insert(.option) }
        if modifiers.contains(.control) { flags.insert(.control) }
        return flags
    }

    static func keyEvents(_ combo: UIKeyCombo, in window: NSWindow) -> [NSEvent] {
        var flags = modifierFlags(combo.modifiers)
        if combo.isFunctionKey { flags.formUnion([.function, .numericPad]) }
        let time = ProcessInfo.processInfo.systemUptime
        return [NSEvent.EventType.keyDown, .keyUp].compactMap { type in
            NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: time,
                             windowNumber: window.windowNumber, context: nil, characters: combo.characters,
                             charactersIgnoringModifiers: combo.characters, isARepeat: false, keyCode: combo.keyCode)
        }
    }

    /// A left click at a point in the window's top-left point space.
    static func mouseEvents(at point: UIPoint, in window: NSWindow) -> [NSEvent] {
        let location = NSPoint(x: point.x, y: window.frame.height - point.y)
        let time = ProcessInfo.processInfo.systemUptime
        return [NSEvent.EventType.leftMouseDown, .leftMouseUp].compactMap { type in
            NSEvent.mouseEvent(with: type, location: location, modifierFlags: [], timestamp: time,
                               windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
        }
    }

    enum ClickTarget {
        case press(Any, UITreeNode)
        case mouse(UIPoint, UITreeNode?)
    }

    /// Where a click goes: the element's press action when it has one, otherwise a mouse click
    /// at the point given or at the element's center.
    static func clickTarget(_ request: UIInspectionRequest, in window: NSWindow, name: String) throws -> ClickTarget {
        if let point = request.point {
            guard point.x.isFinite, point.y.isFinite, point.x >= 0, point.y >= 0,
                  point.x <= window.frame.width, point.y <= window.frame.height else {
                throw Failure.invalid("The point \(Int(point.x)),\(Int(point.y)) lies outside the window of \(Int(window.frame.width))x\(Int(window.frame.height)) points.")
            }
            return .mouse(point, nil)
        }
        guard request.identifier != nil || request.label != nil else {
            throw Failure.invalid("click needs --id, --label or --point.")
        }
        guard let element = find(in: window, identifier: request.identifier, label: request.label) else {
            let what = request.identifier.map { "identifier \($0)" } ?? "label \(request.label ?? "")"
            throw Failure.notFound("No element with \(what) in the \(name) window.", fix: "Run `muesli-cli ui tree --window \(name)` to list the elements.")
        }
        let target = describe(element, in: window)
        if AXReader.canPress(element) { return .press(element, target) }
        guard let frame = target.frame else { throw Failure.failed("The element has no frame and no press action.") }
        return .mouse(UIPoint(x: frame.x + frame.width / 2, y: frame.y + frame.height / 2), target)
    }
}

// MARK: - 6. SCREEN DESTINATIONS
extension DashboardTab {
    /// The destination a `ui navigate` screen name opens. Models, Shortcuts, Settings and About
    /// open the Settings window on their tab, through the same route as the sidebar.
    init(inspectionScreen screen: UIInspectionScreen) {
        switch screen {
        case .timeTurner: self = .timeTurner
        case .dictations: self = .dictations
        case .vidshots: self = .vidshots
        case .insights: self = .insights
        case .meetings: self = .meetings
        case .chat: self = .meetingChat
        case .people: self = .people
        case .dictionary: self = .dictionary
        case .models: self = .models
        case .shortcuts: self = .shortcuts
        case .settings: self = .settings
        case .about: self = .about
        }
    }
}

// MARK: - 7. ACCESSIBILITY READER
/// Reads accessibility values from any element in this process. Views and AppKit elements answer
/// the getters of the accessibility protocol, and SwiftUI's elements may answer only the older
/// attribute call, so each read checks what the element responds to before it asks, because an
/// unknown key would raise.
@MainActor
enum AXReader {
    enum Attribute {
        case role, subrole, label, title, value, identifier, focused, selected, enabled

        var getter: String {
            switch self {
            case .role: return "accessibilityRole"
            case .subrole: return "accessibilitySubrole"
            case .label: return "accessibilityLabel"
            case .title: return "accessibilityTitle"
            case .value: return "accessibilityValue"
            case .identifier: return "accessibilityIdentifier"
            case .focused: return "isAccessibilityFocused"
            case .selected: return "isAccessibilitySelected"
            case .enabled: return "isAccessibilityEnabled"
            }
        }

        var key: String {
            switch self {
            case .focused: return "accessibilityFocused"
            case .selected: return "accessibilitySelected"
            case .enabled: return "accessibilityEnabled"
            default: return getter
            }
        }

        var legacyName: String {
            switch self {
            case .role: return "AXRole"
            case .subrole: return "AXSubrole"
            case .label: return "AXDescription"
            case .title: return "AXTitle"
            case .value: return "AXValue"
            case .identifier: return "AXIdentifier"
            case .focused: return "AXFocused"
            case .selected: return "AXSelected"
            case .enabled: return "AXEnabled"
            }
        }
    }

    private static let legacySelector = NSSelectorFromString("accessibilityAttributeValue:")

    static func raw(_ element: Any, getter: String, key: String, legacy: String) -> Any? {
        guard let object = element as? NSObject else { return nil }
        if object.responds(to: NSSelectorFromString(getter)) {
            return object.value(forKey: key)
        }
        if object.responds(to: legacySelector) {
            return object.perform(legacySelector, with: legacy)?.takeUnretainedValue()
        }
        return nil
    }

    /// A control's cell stands for it in the tree, while an identifier or a label is often set on
    /// the control, so a cell without one answers with its control's.
    static func value(_ element: Any, _ attribute: Attribute) -> Any? {
        let own = raw(element, getter: attribute.getter, key: attribute.key, legacy: attribute.legacyName)
        if own == nil || (own as? String)?.isEmpty == true, attribute == .identifier || attribute == .label,
           let control = (element as? NSCell)?.controlView {
            return raw(control, getter: attribute.getter, key: attribute.key, legacy: attribute.legacyName)
        }
        return own
    }

    static func string(_ element: Any, _ attribute: Attribute) -> String? {
        switch value(element, attribute) {
        case let text as String: return text
        case let text as NSAttributedString: return text.string
        case let number as NSNumber where attribute == .value: return number.stringValue
        default: return nil
        }
    }

    static func bool(_ element: Any, _ attribute: Attribute) -> Bool? {
        (value(element, attribute) as? NSNumber)?.boolValue
    }

    static func frame(_ element: Any) -> NSRect? {
        guard let value = raw(element, getter: "accessibilityFrame", key: "accessibilityFrame", legacy: "AXFrame") as? NSValue else { return nil }
        let rect = value.rectValue
        return rect.isEmpty && rect.origin == .zero ? nil : rect
    }

    static func children(of element: Any) -> [Any] {
        (raw(element, getter: "accessibilityChildren", key: "accessibilityChildren", legacy: "AXChildren") as? [Any]) ?? []
    }

    /// Whether the element has a press action, asked without running it.
    static func canPress(_ element: Any) -> Bool {
        if let element = element as? NSAccessibilityProtocol, element.responds(to: #selector(NSAccessibilityProtocol.accessibilityPerformPress)) {
            return true
        }
        guard let object = element as? NSObject else { return false }
        let names = NSSelectorFromString("accessibilityActionNames")
        guard object.responds(to: names), let actions = object.perform(names)?.takeUnretainedValue() as? [String] else { return false }
        return actions.contains("AXPress")
    }

    /// Runs the element's press action, the action VoiceOver runs. False when it has none.
    static func press(_ element: Any) -> Bool {
        if let element = element as? NSAccessibilityProtocol, element.responds(to: #selector(NSAccessibilityProtocol.accessibilityPerformPress)) {
            return element.accessibilityPerformPress()
        }
        guard let object = element as? NSObject else { return false }
        let selector = NSSelectorFromString("accessibilityPerformAction:")
        let names = NSSelectorFromString("accessibilityActionNames")
        guard object.responds(to: selector), object.responds(to: names),
              let actions = object.perform(names)?.takeUnretainedValue() as? [String], actions.contains("AXPress") else { return false }
        _ = object.perform(selector, with: "AXPress")
        return true
    }
}
