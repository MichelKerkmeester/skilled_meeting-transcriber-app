// ───────────────────────────────────────────────────────────────
// MODULE: UI Command
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import ArgumentParser
import Foundation
import TranscriberCore

// MARK: - 2. UI COMMAND
/// `transcriber-cli ui` asks the running Transcriber to picture, describe or drive its own windows. The app
/// does the work, so no helper needs a screen or accessibility grant and macOS shows no window
/// picker. The app answers only when UI inspection was switched on before it launched.
struct UICommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ui",
        abstract: "Inspect and drive the running Skilled Transcriber window (off unless UI inspection is on).",
        subcommands: [UISnapshotCommand.self, UITreeCommand.self, UIFocusCommand.self, UIKeyCommand.self,
                      UIClickCommand.self, UINavigateCommand.self, UIWindowsCommand.self]
    )

    /// The `spec` entries of the group.
    static let specEntries: [CommandSpecPayload.SpecCommand] = [
        .init(name: "ui snapshot", usage: "transcriber-cli ui snapshot --out <path.png> [--window main|search|sheet|settings|key|front|#<number>] [--force] [--json] [--timeout <seconds, above 0 and at most 120>] [--app <bundle-id>]", summary: "The running Skilled Transcriber draws its own window, title bar included, into a PNG and prints the pixel size and the window frame. No screen capture, no window picker. Needs UI inspection on. The picture can show real meetings: keep it out of repositories and never upload it.", examples: ["transcriber-cli ui snapshot --out \"$TMPDIR/transcriber-main.png\"", "transcriber-cli ui snapshot --out \"$TMPDIR/transcriber-search.png\" --window search"]),
        .init(name: "ui tree", usage: "transcriber-cli ui tree [--window main|search|sheet|settings|key|front|#<number>] [--json] [--timeout <seconds, above 0 and at most 120>] [--app <bundle-id>]", summary: "Print a window's accessibility tree: role, label, identifier, frame in points from the window's top-left corner, focused and selected. Needs UI inspection on.", examples: ["transcriber-cli ui tree", "transcriber-cli ui tree --json"]),
        .init(name: "ui focus", usage: "transcriber-cli ui focus [--window key|main|search|sheet|settings|front|#<number>] [--json] [--timeout <seconds, above 0 and at most 120>] [--app <bundle-id>]", summary: "Print what holds keyboard focus, the AppKit responder and whether AppKit draws a focus ring. Needs UI inspection on.", examples: ["transcriber-cli ui focus", "transcriber-cli ui focus --json"]),
        .init(name: "ui key", usage: "transcriber-cli ui key <combo> [--window key|main|search|sheet|settings|front|#<number>] [--json] [--timeout <seconds, above 0 and at most 120>] [--app <bundle-id>]", summary: "Press a key combo inside Skilled Transcriber, such as cmd+k, return or esc. Brings Skilled Transcriber to the front. Needs UI inspection on.", examples: ["transcriber-cli ui key cmd+k", "transcriber-cli ui key esc"]),
        .init(name: "ui click", usage: "transcriber-cli ui click (--id <identifier> | --label <text> | --point <x,y>) [--window key|main|search|sheet|settings|front|#<number>] [--json] [--timeout <seconds, above 0 and at most 120>] [--app <bundle-id>]", summary: "Press an element by accessibility identifier or label, or click a point in points from the window's top-left corner. Brings Skilled Transcriber to the front. Needs UI inspection on.", examples: ["transcriber-cli ui click --label Ask", "transcriber-cli ui click --point 120,48"]),
        .init(name: "ui navigate", usage: "transcriber-cli ui navigate <dictations|insights|meetings|templates|chat|people|dictionary|models|shortcuts|settings|about> [--json] [--timeout <seconds, above 0 and at most 120>] [--app <bundle-id>]", summary: "Open a sidebar destination of the main window, as its sidebar row does. models, shortcuts, settings and about open the Settings page on their section. timeline opens meetings and meeting-chat opens chat. Needs UI inspection on.", examples: ["transcriber-cli ui navigate chat"]),
        .init(name: "ui windows", usage: "transcriber-cli ui windows [--json] [--timeout <seconds, above 0 and at most 120>] [--app <bundle-id>]", summary: "List Skilled Transcriber's windows with their names, numbers and frames. Needs UI inspection on.", examples: ["transcriber-cli ui windows"]),
    ]
}

// MARK: - 3. FAILURE
struct UICLIFailure: Error, Equatable {
    let code: String
    let message: String
    let fix: String?

    static func invalid(_ message: String, fix: String? = "Run `transcriber-cli spec` for valid usage.") -> UICLIFailure {
        UICLIFailure(code: "invalid_input", message: message, fix: fix)
    }

    /// The exit status of each code, so a script can tell a refused call from an app that is off.
    var exitCode: Int32 {
        switch code {
        case "invalid_input": return 4
        case UIInspectionReply.notFoundCode: return 3
        case "app_unavailable": return 9
        case UIInspectionReply.disabledCode: return 10
        default: return 11
        }
    }

    var body: ErrorBody { ErrorBody(code: code, message: message, fix: fix) }
}

// MARK: - 4. CLIENT
/// Posts one request and waits for the app's reply file in a folder only this user can read.
struct UIInspectionClient {
    var timeout: TimeInterval
    var pollInterval: TimeInterval = 0.05
    var post: (UIInspectionRequest) throws -> Void = UIInspectionClient.postAcrossProcesses
    var temporaryDirectory: URL = FileManager.default.temporaryDirectory
    /// The bundle id `--app` named, so the fix of a timeout names the app that was asked.
    var app: String?

    static func postAcrossProcesses(_ request: UIInspectionRequest) throws {
        // Immediate delivery, because Transcriber sits inactive in the menu bar while the command runs.
        DistributedNotificationCenter.default().postNotificationName(
            UIInspection.requestNotification, object: nil, userInfo: try request.userInfo(), deliverImmediately: true)
    }

    func send(_ build: (String) throws -> UIInspectionRequest) throws -> UIInspectionReply {
        let folder = temporaryDirectory.appendingPathComponent(UIInspection.replyFolderPrefix + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: folder) }
        let replyURL = folder.appendingPathComponent(UIInspection.replyFileName)
        let request = try build(replyURL.path)
        try post(request)
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if let data = try? Data(contentsOf: replyURL) {
                guard let reply = try? JSONDecoder().decode(UIInspectionReply.self, from: data), reply.id == request.id else {
                    throw UICLIFailure(code: "ui_failed", message: "Skilled Transcriber wrote a reply this command cannot read.", fix: "Update transcriber-cli and Skilled Transcriber to the same build.")
                }
                if let failure = reply.failure, !reply.ok {
                    throw UICLIFailure(code: failure.code, message: failure.message, fix: failure.fix)
                }
                return reply
            }
            Thread.sleep(forTimeInterval: pollInterval)
        } while Date() < deadline
        throw UICLIFailure(
            code: "app_unavailable",
            message: "Skilled Transcriber did not answer within \(UIRect.number(timeout)) seconds.",
            fix: "Open Skilled Transcriber after setting \(UIInspection.environmentKey)=1, true, yes or on, or after `defaults write \(app ?? "com.skilled.transcriber") \(UIInspection.defaultsKey) -bool true`. Environment case and surrounding whitespace are ignored. Any other environment value leaves the default to decide."
        )
    }
}

// MARK: - 5. SHARED OPTIONS
struct UIOutputOptions: ParsableArguments {
    @Flag(name: .long, help: "Print the JSON envelope instead of text.") var json = false
    @Option(name: .long, help: "Seconds to wait for Skilled Transcriber's reply, above 0 and at most 120 seconds.") var timeout: Double = 5
    @Option(name: .long, help: "The bundle id of the Skilled Transcriber to ask, such as com.skilled.transcriber.dev.b, when more than one runs.") var app: String?

    func client() throws -> UIInspectionClient {
        guard timeout > 0, timeout <= 120 else { throw UICLIFailure.invalid("--timeout must be greater than 0 and at most 120 seconds.") }
        return UIInspectionClient(timeout: timeout, app: app)
    }
}

/// Runs one subcommand: builds the request, sends it, prints the reply as text or as the JSON
/// envelope, and turns a failure into the failure envelope with the exit status of its code.
enum UICLI {
    static func run(name: String, output: UIOutputOptions, request: (String) throws -> UIInspectionRequest,
                    text: (UIInspectionReply) -> [String]) {
        let command = "transcriber-cli ui \(name)"
        do {
            let reply = try output.client().send { replyPath in
                var built = try request(replyPath)
                built.bundleID = output.app
                return built
            }
            if output.json {
                emitSuccess(command: command, data: UIReplyPayload(reply), dbPath: nil)
            } else {
                print(text(reply).joined(separator: "\n"))
            }
        } catch let failure as UICLIFailure {
            emitFailure(command: command, error: failure.body, dbPath: nil)
            Foundation.exit(failure.exitCode)
        } catch {
            let failure = UICLIFailure(code: "ui_failed", message: error.localizedDescription, fix: nil)
            emitFailure(command: command, error: failure.body, dbPath: nil)
            Foundation.exit(failure.exitCode)
        }
    }

    static func window(_ text: String?) throws -> String {
        guard let selector = UIWindowSelector.parse(text) else {
            throw UICLIFailure.invalid("Unknown window \(text ?? ""). Use one of \(UIWindowSelector.names.joined(separator: ", ")).")
        }
        return selector.name
    }

    static func actionLines(_ reply: UIInspectionReply) -> [String] {
        guard let action = reply.action else { return ["ok"] }
        var line = "ok: \(action.performed) (\(action.method))"
        if let window = action.window { line += " in \(window)" }
        if let target = action.target { line += " on " + (target.textLines().first ?? target.role) }
        return [line]
    }
}

/// The data of a success envelope: only the part of the reply the command asked for.
struct UIReplyPayload: Encodable {
    let snapshot: UISnapshotResult?
    let tree: UITreeNode?
    let focus: UIFocusResult?
    let action: UIActionResult?
    let windows: [UIWindowInfo]?

    init(_ reply: UIInspectionReply) {
        snapshot = reply.snapshot
        tree = reply.tree
        focus = reply.focus
        action = reply.action
        windows = reply.windows
    }
}

// MARK: - 6. SNAPSHOT
struct UISnapshotCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "snapshot", abstract: "Have Skilled Transcriber draw one of its windows into a PNG.")
    @Option(name: .long, help: "The PNG file to write, such as \"$TMPDIR/transcriber-main.png\". It is readable by you alone.") var out: String
    @Option(name: .long, help: "main, search, sheet, settings, key, front or #<window number>.") var window: String?
    @Flag(name: .long, help: "Replace a file that already exists.") var force = false
    @OptionGroup var output: UIOutputOptions

    static let privacyWarning = "warning: the snapshot can show real meeting data. It stays only at the path given; never commit or upload it."

    func outputPath(currentDirectory: String = FileManager.default.currentDirectoryPath) throws -> String {
        let expanded = (out as NSString).expandingTildeInPath
        let url = expanded.hasPrefix("/") ? URL(fileURLWithPath: expanded) : URL(fileURLWithPath: currentDirectory).appendingPathComponent(expanded)
        let path = url.standardizedFileURL.path
        guard path.lowercased().hasSuffix(".png") else { throw UICLIFailure.invalid("--out must end in .png.") }
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.deletingLastPathComponent().path, isDirectory: &isFolder), isFolder.boolValue else {
            throw UICLIFailure.invalid("The folder of --out does not exist.", fix: "Create the folder first, outside any repository.")
        }
        if !force, FileManager.default.fileExists(atPath: path) {
            throw UICLIFailure.invalid("\(path) exists.", fix: "Pass --force to replace it, or choose a new path.")
        }
        return path
    }

    func makeRequest(replyPath: String) throws -> UIInspectionRequest {
        UIInspectionRequest(command: .snapshot, replyPath: replyPath, window: try UICLI.window(window),
                            out: try outputPath(), overwrite: force)
    }

    func run() throws {
        FileHandle.standardError.write(Data((Self.privacyWarning + "\n").utf8))
        UICLI.run(name: "snapshot", output: output, request: makeRequest) { reply in
            guard let shot = reply.snapshot else { return ["ok"] }
            let frame = shot.windowFrame
            let points = "\(UIRect.number(Double(shot.pixelWidth) / shot.scale))x\(UIRect.number(Double(shot.pixelHeight) / shot.scale)) pt"
            return [
                "wrote \(shot.path)",
                "size: \(shot.pixelWidth)x\(shot.pixelHeight) px (\(points) at \(UIRect.number(shot.scale))x)",
                "window: #\(shot.windowNumber) frame \(frame.text) (screen points, bottom-left origin), chrome \(shot.includesChrome ? "included" : "not included")",
            ]
        }
    }
}

// MARK: - 7. TREE
struct UITreeCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "tree", abstract: "Print a window's accessibility tree with frames, focus and selection.")
    @Option(name: .long, help: "main, search, sheet, settings, key, front or #<window number>.") var window: String?
    @OptionGroup var output: UIOutputOptions

    func makeRequest(replyPath: String) throws -> UIInspectionRequest {
        UIInspectionRequest(command: .tree, replyPath: replyPath, window: try UICLI.window(window))
    }

    func run() throws {
        UICLI.run(name: "tree", output: output, request: makeRequest) { $0.tree?.textLines() ?? [] }
    }
}

// MARK: - 8. FOCUS
struct UIFocusCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "focus", abstract: "Print what holds keyboard focus and whether AppKit draws a focus ring.")
    @Option(name: .long, help: "main, search, sheet, settings, key, front or #<window number>.") var window: String?
    @OptionGroup var output: UIOutputOptions

    func makeRequest(replyPath: String) throws -> UIInspectionRequest {
        UIInspectionRequest(command: .focus, replyPath: replyPath, window: try UICLI.window(window ?? "key"))
    }

    func run() throws {
        UICLI.run(name: "focus", output: output, request: makeRequest) { $0.focus?.textLines ?? [] }
    }
}

// MARK: - 9. KEY
struct UIKeyCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "key", abstract: "Press a key combo in a Skilled Transcriber window, such as cmd+k or return.")
    @Argument(help: "Modifiers and a key joined by +: cmd, shift, opt, ctrl; a-z, 0-9, return, esc, tab, space, delete, arrows, f1-f12.") var combo: String
    @Option(name: .long, help: "main, search, sheet, settings, key, front or #<window number>.") var window: String?
    @OptionGroup var output: UIOutputOptions

    func makeRequest(replyPath: String) throws -> UIInspectionRequest {
        guard let parsed = UIKeyCombo.parse(combo) else {
            throw UICLIFailure.invalid("Unknown key combo \(combo).", fix: "Write modifiers and one key joined by +, such as cmd+k, shift+cmd+f or esc.")
        }
        return UIInspectionRequest(command: .key, replyPath: replyPath, window: try UICLI.window(window ?? "key"), combo: parsed.canonical)
    }

    func run() throws {
        UICLI.run(name: "key", output: output, request: makeRequest, text: UICLI.actionLines)
    }
}

// MARK: - 10. CLICK
struct UIClickCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "click", abstract: "Press an element by accessibility identifier or label, or click a point.")
    @Option(name: .customLong("id"), help: "The accessibility identifier of the element.") var identifier: String?
    @Option(name: .long, help: "The accessibility label or title of the element.") var label: String?
    @Option(name: .long, help: "x,y in points from the window's top-left corner.") var point: String?
    @Option(name: .long, help: "main, search, sheet, settings, key, front or #<window number>.") var window: String?
    @OptionGroup var output: UIOutputOptions

    func makeRequest(replyPath: String) throws -> UIInspectionRequest {
        let given = [identifier, label, point].compactMap { $0 }
        guard given.count == 1 else {
            throw UICLIFailure.invalid("click takes exactly one of --id, --label and --point.")
        }
        var parsedPoint: UIPoint?
        if let point {
            guard let value = UIPoint.parse(point) else {
                throw UICLIFailure.invalid("--point must be x,y in points, such as 120,48.")
            }
            parsedPoint = value
        }
        return UIInspectionRequest(command: .click, replyPath: replyPath, window: try UICLI.window(window ?? "key"),
                                   identifier: identifier, label: label, point: parsedPoint)
    }

    func run() throws {
        UICLI.run(name: "click", output: output, request: makeRequest, text: UICLI.actionLines)
    }
}

// MARK: - 11. NAVIGATE
struct UINavigateCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "navigate", abstract: "Open a sidebar destination, or a section of the Settings page.")
    @Argument(help: "One of \(UIInspectionScreen.allCases.map(\.rawValue).joined(separator: ", ")).") var screen: String
    @OptionGroup var output: UIOutputOptions

    func makeRequest(replyPath: String) throws -> UIInspectionRequest {
        guard let parsed = UIInspectionScreen.parse(screen) else {
            throw UICLIFailure.invalid("Unknown screen \(screen).", fix: "Use one of \(UIInspectionScreen.allCases.map(\.rawValue).joined(separator: ", ")).")
        }
        return UIInspectionRequest(command: .navigate, replyPath: replyPath, screen: parsed.rawValue)
    }

    func run() throws {
        UICLI.run(name: "navigate", output: output, request: makeRequest, text: UICLI.actionLines)
    }
}

// MARK: - 12. WINDOWS
struct UIWindowsCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "windows", abstract: "List Skilled Transcriber's windows with their numbers and frames.")
    @OptionGroup var output: UIOutputOptions

    func makeRequest(replyPath: String) throws -> UIInspectionRequest {
        UIInspectionRequest(command: .windows, replyPath: replyPath)
    }

    func run() throws {
        UICLI.run(name: "windows", output: output, request: makeRequest) { reply in
            (reply.windows ?? []).map { window in
                "\(window.name) #\(window.number) \"\(window.title)\" \(window.className) [\(window.frame.text)]"
                    + (window.visible ? " visible" : " hidden") + (window.key ? " key" : "")
            }
        }
    }
}
