// ───────────────────────────────────────────────────────────────
// MODULE: UI Inspection
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. CHANNEL AND GATE
/// The shared contract of `muesli-cli ui`: the command line posts one request as a distributed
/// notice, the running app does the capture or the input itself, because only the app holds the
/// Screen Recording and Accessibility grants, and writes its reply into a private folder the
/// command line made. The reply never travels in a notice, since every process of the user can
/// read those, and a tree or a focus line can name a meeting.
public enum UIInspection {
    public static let requestNotification = Notification.Name("com.muesli.uiInspection.request")
    /// The userInfo key that carries the JSON of a request.
    public static let payloadKey = "payload"
    /// Either switch turns the feature on, and the app reads both once at launch.
    public static let environmentKey = "MUESLI_UI_INSPECTION"
    public static let defaultsKey = "MuesliUIInspection"
    /// The folder name prefix and the file name a reply may be written to.
    public static let replyFolderPrefix = "muesli-ui-"
    public static let replyFileName = "reply.json"

    public static func isEnabled(environment: [String: String], defaultsValue: Bool) -> Bool {
        if let value = environment[environmentKey]?.trimmingCharacters(in: .whitespaces).lowercased(),
           ["1", "true", "yes", "on"].contains(value) {
            return true
        }
        return defaultsValue
    }

    /// A reply path the app accepts: absolute, named `reply.json`, inside an existing folder whose
    /// name starts with the prefix and that is a real folder, not a link to one somewhere else.
    public static func isAcceptableReplyPath(_ path: String, fileManager: FileManager = .default) -> Bool {
        guard path.hasPrefix("/") else { return false }
        let url = URL(fileURLWithPath: path).standardizedFileURL
        guard url.lastPathComponent == replyFileName else { return false }
        let folder = url.deletingLastPathComponent()
        guard folder.lastPathComponent.hasPrefix(replyFolderPrefix),
              let attributes = try? fileManager.attributesOfItem(atPath: folder.path),
              attributes[.type] as? FileAttributeType == .typeDirectory else { return false }
        return true
    }
}

// MARK: - 3. REQUEST
public struct UIInspectionRequest: Codable, Equatable, Sendable {
    public enum Command: String, Codable, Sendable, CaseIterable {
        case snapshot, tree, focus, key, click, navigate, windows
    }

    public var id: String
    public var command: Command
    public var replyPath: String
    public var window: String?
    public var out: String?
    public var overwrite: Bool?
    public var combo: String?
    public var identifier: String?
    public var label: String?
    public var point: UIPoint?
    public var screen: String?
    /// The bundle id of the one app meant, such as a dev lane's, when more than one Muesli runs.
    /// Without it every running Muesli takes the request and the first reply wins.
    public var bundleID: String?

    public init(id: String = UUID().uuidString, command: Command, replyPath: String, window: String? = nil,
                out: String? = nil, overwrite: Bool? = nil, combo: String? = nil, identifier: String? = nil,
                label: String? = nil, point: UIPoint? = nil, screen: String? = nil, bundleID: String? = nil) {
        self.id = id
        self.command = command
        self.replyPath = replyPath
        self.window = window
        self.out = out
        self.overwrite = overwrite
        self.combo = combo
        self.identifier = identifier
        self.label = label
        self.point = point
        self.screen = screen
        self.bundleID = bundleID
    }

    public func userInfo() throws -> [String: String] {
        let data = try JSONEncoder().encode(self)
        return [UIInspection.payloadKey: String(decoding: data, as: UTF8.self)]
    }

    public static func decode(userInfo: [AnyHashable: Any]?) -> UIInspectionRequest? {
        guard let text = userInfo?[UIInspection.payloadKey] as? String else { return nil }
        return try? JSONDecoder().decode(UIInspectionRequest.self, from: Data(text.utf8))
    }
}

// MARK: - 4. REPLY
public struct UIInspectionReply: Codable, Equatable, Sendable {
    public struct Failure: Codable, Equatable, Sendable {
        public let code: String
        public let message: String
        public let fix: String?

        public init(code: String, message: String, fix: String? = nil) {
            self.code = code
            self.message = message
            self.fix = fix
        }
    }

    public let id: String
    public let ok: Bool
    public let failure: Failure?
    public let snapshot: UISnapshotResult?
    public let tree: UITreeNode?
    public let focus: UIFocusResult?
    public let action: UIActionResult?
    public let windows: [UIWindowInfo]?

    public init(id: String, failure: Failure) {
        self.init(id: id, ok: false, failure: failure)
    }

    public init(id: String, ok: Bool = true, failure: Failure? = nil, snapshot: UISnapshotResult? = nil,
                tree: UITreeNode? = nil, focus: UIFocusResult? = nil, action: UIActionResult? = nil,
                windows: [UIWindowInfo]? = nil) {
        self.id = id
        self.ok = ok
        self.failure = failure
        self.snapshot = snapshot
        self.tree = tree
        self.focus = focus
        self.action = action
        self.windows = windows
    }

    public static let disabledCode = "ui_inspection_disabled"
    public static let notFoundCode = "not_found"
    public static let invalidCode = "invalid_input"
    public static let failedCode = "ui_failed"
}

// MARK: - 5. GEOMETRY
public struct UIPoint: Codable, Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    /// Reads `x,y` in points from the window's top-left corner, the corner a snapshot starts at.
    public static func parse(_ text: String) -> UIPoint? {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 2, let x = Double(parts[0]), let y = Double(parts[1]),
              x.isFinite, y.isFinite, x >= 0, y >= 0 else { return nil }
        return UIPoint(x: x, y: y)
    }
}

/// A rectangle in points with its origin at the window's top-left corner, so it lines up with a
/// snapshot once multiplied by the snapshot's scale. A window frame uses screen points instead.
public struct UIRect: Codable, Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var maxX: Double { x + width }
    public var maxY: Double { y + height }

    public var text: String {
        "\(Self.number(x)),\(Self.number(y)) \(Self.number(width))x\(Self.number(height))"
    }

    public static func number(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }
}

// MARK: - 6. RESULTS
public struct UISnapshotResult: Codable, Equatable, Sendable {
    public let path: String
    public let pixelWidth: Int
    public let pixelHeight: Int
    public let scale: Double
    public let windowFrame: UIRect
    public let windowNumber: Int
    public let includesChrome: Bool

    public init(path: String, pixelWidth: Int, pixelHeight: Int, scale: Double, windowFrame: UIRect,
                windowNumber: Int, includesChrome: Bool) {
        self.path = path
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.scale = scale
        self.windowFrame = windowFrame
        self.windowNumber = windowNumber
        self.includesChrome = includesChrome
    }
}

/// One element of a window's accessibility tree. Empty strings and false flags are left out of
/// the JSON, so a deep tree stays readable.
public struct UITreeNode: Codable, Equatable, Sendable {
    public var role: String
    public var subrole: String?
    public var label: String?
    public var title: String?
    public var value: String?
    public var identifier: String?
    public var frame: UIRect?
    public var focused: Bool?
    public var selected: Bool?
    public var enabled: Bool?
    public var children: [UITreeNode]?

    public init(role: String, subrole: String? = nil, label: String? = nil, title: String? = nil,
                value: String? = nil, identifier: String? = nil, frame: UIRect? = nil, focused: Bool? = nil,
                selected: Bool? = nil, enabled: Bool? = nil, children: [UITreeNode]? = nil) {
        self.role = role
        self.subrole = Self.present(subrole)
        self.label = Self.present(label)
        self.title = Self.present(title)
        self.value = Self.present(value)
        self.identifier = Self.present(identifier)
        self.frame = frame
        self.focused = focused == true ? true : nil
        self.selected = selected == true ? true : nil
        self.enabled = enabled == false ? false : nil
        self.children = children?.isEmpty == false ? children : nil
    }

    private static func present(_ text: String?) -> String? {
        guard let text, !text.isEmpty else { return nil }
        return text
    }

    /// One line per element, indented two spaces per level:
    /// `AXButton "Ask" #actionBar.ask [12,700 60x28] focused selected`.
    public func textLines(depth: Int = 0) -> [String] {
        var line = String(repeating: "  ", count: depth) + role
        if let subrole { line += "/" + subrole }
        if let name = label ?? title { line += " \"" + Self.oneLine(name) + "\"" }
        if let value, value != (label ?? title) { line += " =\"" + Self.oneLine(value) + "\"" }
        if let identifier { line += " #" + identifier }
        if let frame { line += " [" + frame.text + "]" }
        if focused == true { line += " focused" }
        if selected == true { line += " selected" }
        if enabled == false { line += " disabled" }
        return [line] + (children ?? []).flatMap { $0.textLines(depth: depth + 1) }
    }

    /// Every element in depth-first order, this one first.
    public var flattened: [UITreeNode] {
        [self] + (children ?? []).flatMap(\.flattened)
    }

    static func oneLine(_ text: String) -> String {
        let flat = text.replacingOccurrences(of: "\n", with: " ")
        return flat.count > 80 ? String(flat.prefix(79)) + "…" : flat
    }
}

/// What holds keyboard focus. `focusRingDrawn` reports what AppKit can see: a responder with a
/// focus ring type other than none in the key window. A SwiftUI ring drawn by `.focusEffect` is
/// not an AppKit ring and does not show here, so a snapshot settles what is painted.
public struct UIFocusResult: Codable, Equatable, Sendable {
    public let window: String
    public let windowIsKey: Bool
    public let appIsActive: Bool
    public let responderClass: String?
    public let isFieldEditor: Bool
    public let focusRingDrawn: Bool
    public let element: UITreeNode?

    public init(window: String, windowIsKey: Bool, appIsActive: Bool, responderClass: String?,
                isFieldEditor: Bool, focusRingDrawn: Bool, element: UITreeNode?) {
        self.window = window
        self.windowIsKey = windowIsKey
        self.appIsActive = appIsActive
        self.responderClass = responderClass
        self.isFieldEditor = isFieldEditor
        self.focusRingDrawn = focusRingDrawn
        self.element = element
    }

    public var textLines: [String] {
        var lines = ["window: \(window) key=\(windowIsKey) appActive=\(appIsActive)"]
        lines.append("responder: \(responderClass ?? "none")\(isFieldEditor ? " (field editor)" : "")")
        lines.append("focusRing: \(focusRingDrawn ? "drawn" : "none")")
        lines.append("element: " + (element?.textLines().first ?? "none"))
        return lines
    }
}

public struct UIActionResult: Codable, Equatable, Sendable {
    public let performed: String
    public let method: String
    public let window: String?
    public let target: UITreeNode?

    public init(performed: String, method: String, window: String? = nil, target: UITreeNode? = nil) {
        self.performed = performed
        self.method = method
        self.window = window
        self.target = target
    }
}

public struct UIWindowInfo: Codable, Equatable, Sendable {
    public let name: String
    public let number: Int
    public let title: String
    public let className: String
    public let frame: UIRect
    public let visible: Bool
    public let key: Bool

    public init(name: String, number: Int, title: String, className: String, frame: UIRect, visible: Bool, key: Bool) {
        self.name = name
        self.number = number
        self.title = title
        self.className = className
        self.frame = frame
        self.visible = visible
        self.key = key
    }
}

// MARK: - 7. WINDOW SELECTOR
/// Which window a request means: the dashboard, the sheet on it (Search is one), the Settings
/// window, the key window, the front window of the app or a window number from `ui windows`.
public enum UIWindowSelector: Equatable, Sendable {
    case main, search, settings, key, front
    case number(Int)

    public static let names = ["main", "search", "sheet", "settings", "key", "front", "#<number>"]

    public static func parse(_ text: String?) -> UIWindowSelector? {
        guard let text = text?.trimmingCharacters(in: .whitespaces).lowercased(), !text.isEmpty else { return .main }
        switch text {
        case "main", "dashboard": return .main
        case "search", "sheet": return .search
        case "settings", "preferences": return .settings
        case "key": return .key
        case "front": return .front
        default:
            let digits = text.hasPrefix("#") ? String(text.dropFirst()) : text
            guard let number = Int(digits), number > 0 else { return nil }
            return .number(number)
        }
    }

    public var name: String {
        switch self {
        case .main: return "main"
        case .search: return "search"
        case .settings: return "settings"
        case .key: return "key"
        case .front: return "front"
        case .number(let number): return "#\(number)"
        }
    }
}

// MARK: - 8. SCREENS
/// The sidebar destinations `ui navigate` opens, by the name a person reads in the sidebar.
public enum UIInspectionScreen: String, CaseIterable, Sendable {
    case timeTurner = "time-turner", dictations, vidshots, insights, meetings, chat, people
    case dictionary, models, shortcuts, settings, about

    public static func parse(_ text: String) -> UIInspectionScreen? {
        let key = text.trimmingCharacters(in: .whitespaces).lowercased()
            .replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "_", with: "-")
        switch key {
        case "timeturner": return .timeTurner
        // The Timeline folded into Meetings; scripts that name it land there.
        case "timeline": return .meetings
        case "meeting-chat": return .chat
        default: return UIInspectionScreen(rawValue: key)
        }
    }
}

// MARK: - 9. KEY COMBO
/// A key press written as modifiers and one key joined by `+`, such as `cmd+k`, `shift+cmd+f`,
/// `return` or `esc`. The key codes are those of a US keyboard, which the app's shortcuts assume.
public struct UIKeyCombo: Equatable, Sendable {
    public struct Modifiers: OptionSet, Sendable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let command = Modifiers(rawValue: 1)
        public static let shift = Modifiers(rawValue: 2)
        public static let option = Modifiers(rawValue: 4)
        public static let control = Modifiers(rawValue: 8)
    }

    public let modifiers: Modifiers
    public let key: String
    public let keyCode: UInt16
    /// The characters the event carries, shifted when Shift is held, as AppKit delivers them.
    public let characters: String
    /// Arrow, page and function keys, which AppKit marks with the function key flag.
    public let isFunctionKey: Bool

    public static func parse(_ text: String) -> UIKeyCombo? {
        let parts = text.trimmingCharacters(in: .whitespaces).lowercased().split(separator: "+", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard let keyName = parts.last, !keyName.isEmpty else { return nil }
        var modifiers: Modifiers = []
        for part in parts.dropLast() {
            guard let modifier = modifierNames[part], !modifiers.contains(modifier) else { return nil }
            modifiers.insert(modifier)
        }
        guard let entry = keyTable[aliases[keyName] ?? keyName] else { return nil }
        var characters = entry.characters
        if modifiers.contains(.shift), let shifted = shiftedCharacters[characters] {
            characters = shifted
        } else if modifiers.contains(.shift), characters.count == 1, characters.first?.isLetter == true {
            characters = characters.uppercased()
        }
        return UIKeyCombo(modifiers: modifiers, key: aliases[keyName] ?? keyName, keyCode: entry.code,
                          characters: characters, isFunctionKey: entry.function)
    }

    /// The combo written back in one fixed order, so a reply names it the same way every time.
    public var canonical: String {
        var names: [String] = []
        if modifiers.contains(.control) { names.append("ctrl") }
        if modifiers.contains(.option) { names.append("opt") }
        if modifiers.contains(.shift) { names.append("shift") }
        if modifiers.contains(.command) { names.append("cmd") }
        return (names + [key]).joined(separator: "+")
    }

    private static let modifierNames: [String: Modifiers] = [
        "cmd": .command, "command": .command, "⌘": .command,
        "shift": .shift, "⇧": .shift,
        "opt": .option, "option": .option, "alt": .option, "⌥": .option,
        "ctrl": .control, "control": .control, "⌃": .control,
    ]

    private static let aliases: [String: String] = [
        "enter": "return", "esc": "escape", "backspace": "delete", "del": "delete",
        "arrowup": "up", "arrowdown": "down", "arrowleft": "left", "arrowright": "right",
        "comma": ",", "period": ".", "slash": "/",
    ]

    private struct Entry {
        let code: UInt16
        let characters: String
        let function: Bool
    }

    private static func function(_ code: UInt16, _ scalar: Int) -> Entry {
        Entry(code: code, characters: String(Character(UnicodeScalar(scalar)!)), function: true)
    }

    private static let keyTable: [String: Entry] = {
        var table: [String: Entry] = [:]
        let printable: [(String, UInt16)] = [
            ("a", 0), ("s", 1), ("d", 2), ("f", 3), ("h", 4), ("g", 5), ("z", 6), ("x", 7), ("c", 8), ("v", 9),
            ("b", 11), ("q", 12), ("w", 13), ("e", 14), ("r", 15), ("y", 16), ("t", 17), ("1", 18), ("2", 19),
            ("3", 20), ("4", 21), ("6", 22), ("5", 23), ("=", 24), ("9", 25), ("7", 26), ("-", 27), ("8", 28),
            ("0", 29), ("]", 30), ("o", 31), ("u", 32), ("[", 33), ("i", 34), ("p", 35), ("l", 37), ("j", 38),
            ("'", 39), ("k", 40), (";", 41), ("\\", 42), (",", 43), ("/", 44), ("n", 45), ("m", 46), (".", 47),
            ("`", 50),
        ]
        for (name, code) in printable { table[name] = Entry(code: code, characters: name, function: false) }
        table["return"] = Entry(code: 36, characters: "\r", function: false)
        table["tab"] = Entry(code: 48, characters: "\t", function: false)
        table["space"] = Entry(code: 49, characters: " ", function: false)
        table["delete"] = Entry(code: 51, characters: "\u{7F}", function: false)
        table["escape"] = Entry(code: 53, characters: "\u{1B}", function: false)
        table["left"] = UIKeyCombo.function(123, 0xF702)
        table["right"] = UIKeyCombo.function(124, 0xF703)
        table["down"] = UIKeyCombo.function(125, 0xF701)
        table["up"] = UIKeyCombo.function(126, 0xF700)
        table["home"] = UIKeyCombo.function(115, 0xF729)
        table["end"] = UIKeyCombo.function(119, 0xF72B)
        table["pageup"] = UIKeyCombo.function(116, 0xF72C)
        table["pagedown"] = UIKeyCombo.function(121, 0xF72D)
        table["forwarddelete"] = UIKeyCombo.function(117, 0xF728)
        let functionCodes: [UInt16] = [122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111]
        for (index, code) in functionCodes.enumerated() {
            table["f\(index + 1)"] = UIKeyCombo.function(code, 0xF704 + index)
        }
        return table
    }()

    private static let shiftedCharacters: [String: String] = [
        "1": "!", "2": "@", "3": "#", "4": "$", "5": "%", "6": "^", "7": "&", "8": "*", "9": "(", "0": ")",
        "-": "_", "=": "+", "[": "{", "]": "}", "\\": "|", ";": ":", "'": "\"", ",": "<", ".": ">", "/": "?",
        "`": "~",
    ]
}
