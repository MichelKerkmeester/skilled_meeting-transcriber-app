// ───────────────────────────────────────────────────────────────
// MODULE: UI Inspection Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberCLI
@testable import TranscriberApp

@MainActor
@Suite("UIInspection", .serialized)
struct UIInspectionTests {

    private func scratchFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ui-inspection-tests-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func replyPath() throws -> String {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UIInspection.replyFolderPrefix + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent(UIInspection.replyFileName).path
    }

    /// A small window with a titled button, a field and an identifier on each, drawn off screen.
    private func probeWindow() -> (NSWindow, NSButton, NSTextField) {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 100, y: 200, width: 320, height: 200),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 200))
        let button = NSButton(title: "Ask", target: nil, action: nil)
        button.frame = NSRect(x: 20, y: 20, width: 80, height: 30)
        button.setAccessibilityIdentifier("probe.ask")
        let field = NSTextField(frame: NSRect(x: 20, y: 120, width: 200, height: 24))
        field.setAccessibilityIdentifier("probe.field")
        field.setAccessibilityLabel("Search")
        field.focusRingType = .none
        content.addSubview(button)
        content.addSubview(field)
        window.contentView = content
        return (window, button, field)
    }

    @Test("The gate accepts explicit true values and otherwise uses the default")
    func gate() {
        #expect(!UIInspection.isEnabled(environment: [:], defaultsValue: false))
        #expect(UIInspection.isEnabled(environment: [:], defaultsValue: true))
        for value in ["1", "true", " TRUE ", "yes", " On "] {
            #expect(UIInspection.isEnabled(environment: ["TRANSCRIBER_UI_INSPECTION": value], defaultsValue: false))
        }
        for value in ["0", "false", "off", "unknown"] {
            #expect(!UIInspection.isEnabled(environment: ["TRANSCRIBER_UI_INSPECTION": value], defaultsValue: false))
            #expect(UIInspection.isEnabled(environment: ["TRANSCRIBER_UI_INSPECTION": value], defaultsValue: true))
        }
        let defaults = UserDefaults(suiteName: "ui-inspection-tests-\(UUID().uuidString)")!
        #expect(!UIInspectionServer.enabledAtLaunch(environment: [:], defaults: defaults))
        defaults.set(true, forKey: UIInspection.defaultsKey)
        #expect(UIInspectionServer.enabledAtLaunch(environment: [:], defaults: defaults))
    }

    @Test("A reply goes only to reply.json inside a real transcriber-ui folder")
    func replyPathRule() throws {
        let good = try replyPath()
        #expect(UIInspection.isAcceptableReplyPath(good))
        let folder = URL(fileURLWithPath: good).deletingLastPathComponent()
        #expect(!UIInspection.isAcceptableReplyPath(folder.appendingPathComponent("other.json").path))
        #expect(!UIInspection.isAcceptableReplyPath("reply.json"))
        let plain = try scratchFolder()
        #expect(!UIInspection.isAcceptableReplyPath(plain.appendingPathComponent(UIInspection.replyFileName).path))
        let link = FileManager.default.temporaryDirectory.appendingPathComponent(UIInspection.replyFolderPrefix + "link-" + UUID().uuidString)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: plain)
        #expect(!UIInspection.isAcceptableReplyPath(link.appendingPathComponent(UIInspection.replyFileName).path))
    }

    @Test("A request survives the notice's userInfo, and a broken one reads as nothing")
    func requestRoundTrip() throws {
        let request = UIInspectionRequest(command: .click, replyPath: "/tmp/x/reply.json", window: "key", point: UIPoint(x: 3, y: 4))
        #expect(UIInspectionRequest.decode(userInfo: try request.userInfo()) == request)
        #expect(UIInspectionRequest.decode(userInfo: [UIInspection.payloadKey: "{"]) == nil)
        #expect(UIInspectionRequest.decode(userInfo: nil) == nil)
    }

    @Test("A server that is off answers disabled and touches no window; a bad reply path gets no answer")
    func serverOff() throws {
        var touched = false
        let server = UIInspectionServer(isEnabled: false, hooks: .init(
            mainWindow: { touched = true; return nil }, navigate: { _ in touched = true }, disabledDelay: 0))
        defer { server.stop() }
        var replies: [UIInspectionReply] = []
        server.handle(UIInspectionRequest(command: .navigate, replyPath: try replyPath(), screen: "chat")) { replies.append($0) }
        #expect(replies.count == 1)
        #expect(replies.first?.ok == false)
        #expect(replies.first?.failure?.code == UIInspectionReply.disabledCode)
        #expect(!touched)
        server.handle(UIInspectionRequest(command: .tree, replyPath: "/etc/reply.json")) { replies.append($0) }
        #expect(replies.count == 1)
    }

    @Test("Without a key window the default target is the main window; input to a window that stays not key is refused, focus still answers")
    func inactiveApp() throws {
        let (window, _, _) = probeWindow()
        defer { window.close() }
        #expect(!window.isKeyWindow)
        var forwarded = 0
        let server = UIInspectionServer(isEnabled: true, hooks: .init(
            mainWindow: { window }, navigate: { _ in }, settleDelay: 0, bringForward: { _ in forwarded += 1 }))
        defer { server.stop() }
        var replies: [UIInspectionReply] = []
        server.handle(UIInspectionRequest(command: .focus, replyPath: try replyPath(), window: "key")) { replies.append($0) }
        server.handle(UIInspectionRequest(command: .key, replyPath: try replyPath(), window: "key", combo: "cmd+k")) { replies.append($0) }
        server.handle(UIInspectionRequest(command: .click, replyPath: try replyPath(), window: "key", point: UIPoint(x: 10, y: 40))) { replies.append($0) }
        server.handle(UIInspectionRequest(command: .click, replyPath: try replyPath(), window: "key", point: UIPoint(x: -1, y: 4))) { replies.append($0) }
        #expect(replies.count == 4)
        #expect(replies[0].ok)
        #expect(replies[0].focus?.window == "main")
        #expect(replies[1].failure?.code == UIInspectionReply.failedCode)
        #expect(replies[2].failure?.code == UIInspectionReply.failedCode)
        #expect(replies[3].failure?.code == UIInspectionReply.invalidCode)
        #expect(forwarded == 2)
    }

    @Test("A press by label answers before it runs, so a press that opens a modal cannot hold the reply")
    func pressAnswersFirst() async throws {
        let (window, button, _) = probeWindow()
        defer { window.close() }
        final class Target: NSObject { var hits = 0; @objc func hit(_ sender: Any?) { hits += 1 } }
        let target = Target()
        button.target = target
        button.action = #selector(Target.hit(_:))
        let server = UIInspectionServer(isEnabled: true, hooks: .init(
            mainWindow: { window }, navigate: { _ in }, settleDelay: 0, bringForward: { _ in }))
        defer { server.stop() }
        var replies: [UIInspectionReply] = []
        server.handle(UIInspectionRequest(command: .click, replyPath: try replyPath(), window: "main", label: "Ask")) { replies.append($0) }
        #expect(replies.first?.action?.method == "accessibility press, run after this reply")
        #expect(target.hits == 0)
        try await Task.sleep(nanoseconds: 200_000_000)
        #expect(target.hits == 1)
    }

    @Test("A request for another app's bundle id gets no answer, and the first reply written wins")
    func targetingAndFirstReply() throws {
        let (window, _, _) = probeWindow()
        defer { window.close() }
        let server = UIInspectionServer(isEnabled: true, hooks: .init(
            mainWindow: { window }, navigate: { _ in }, settleDelay: 0, bundleIdentifier: "com.skilled.transcriber.dev.b"))
        defer { server.stop() }
        var replies: [UIInspectionReply] = []
        server.handle(UIInspectionRequest(command: .windows, replyPath: try replyPath(), bundleID: "com.skilled.transcriber")) { replies.append($0) }
        #expect(replies.isEmpty)
        server.handle(UIInspectionRequest(command: .windows, replyPath: try replyPath(), bundleID: "com.skilled.transcriber.dev.b")) { replies.append($0) }
        #expect(replies.count == 1)
        let path = try replyPath()
        #expect(UIInspectionServer.write(UIInspectionReply(id: "first", windows: []), to: path))
        #expect(!UIInspectionServer.write(UIInspectionReply(id: "second", failure: .init(code: "x", message: "y")), to: path))
        let stored = try JSONDecoder().decode(UIInspectionReply.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        #expect(stored.id == "first")
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: URL(fileURLWithPath: path).deletingLastPathComponent().path)
        #expect(leftovers == [UIInspection.replyFileName])
    }

    @Test("A server that is on reads the tree of the window its hook names and navigates by screen name")
    func serverOn() throws {
        let (window, _, _) = probeWindow()
        defer { window.close() }
        var opened: [UIInspectionScreen] = []
        let server = UIInspectionServer(isEnabled: true, hooks: .init(
            mainWindow: { window }, navigate: { opened.append($0) }, settleDelay: 0))
        defer { server.stop() }
        var replies: [UIInspectionReply] = []
        server.handle(UIInspectionRequest(command: .tree, replyPath: try replyPath(), window: "main")) { replies.append($0) }
        server.handle(UIInspectionRequest(command: .navigate, replyPath: try replyPath(), screen: "chat")) { replies.append($0) }
        server.handle(UIInspectionRequest(command: .tree, replyPath: try replyPath(), window: "search")) { replies.append($0) }
        #expect(replies.count == 3)
        let ids = replies[0].tree?.flattened.compactMap(\.identifier) ?? []
        #expect(ids.contains("probe.ask"))
        #expect(opened == [.chat])
        #expect(replies[2].failure?.code == UIInspectionReply.notFoundCode)
        #expect(DashboardTab(inspectionScreen: .chat) == .meetingChat)
        #expect(DashboardTab(inspectionScreen: .templates) == .templates)
        #expect(DashboardTab(inspectionScreen: .dictionary) == .dictionary)
    }

    @Test("The tree reports roles, identifiers and frames from the window's top-left corner")
    func treeFrames() throws {
        let (window, _, _) = probeWindow()
        defer { window.close() }
        let tree = UIInspector.tree(of: window)
        let nodes = tree.flattened
        let button = try #require(nodes.first { $0.identifier == "probe.ask" })
        #expect(button.role == "AXButton")
        #expect(button.title == "Ask" || button.label == "Ask")
        let frame = try #require(button.frame)
        let titleBar = window.frame.height - window.contentLayoutRect.height
        #expect(abs(frame.x - 20) < 2)
        #expect(abs(frame.y - (titleBar + 200 - 50)) < 2)
        #expect(nodes.first { $0.identifier == "probe.field" }?.label == "Search")
        #expect(UIInspector.find(in: window, identifier: nil, label: "Ask") != nil)
        #expect(UIInspector.find(in: window, identifier: "missing", label: nil) == nil)
    }

    @Test("A snapshot draws the window with its title bar at the backing scale and never overwrites by default")
    func snapshot() throws {
        let (window, _, _) = probeWindow()
        defer { window.close() }
        let folder = try scratchFolder()
        let path = folder.appendingPathComponent("shot.png").path
        let result = try UIInspector.snapshot(window, to: path, overwrite: false)
        #expect(result.includesChrome)
        #expect(result.pixelWidth == Int((window.frame.width * window.backingScaleFactor).rounded()))
        #expect(result.pixelHeight == Int((window.frame.height * window.backingScaleFactor).rounded()))
        #expect(result.windowFrame == UIRect(x: window.frame.minX, y: window.frame.minY, width: window.frame.width, height: window.frame.height))
        let mode = try #require(FileManager.default.attributesOfItem(atPath: path)[.posixPermissions] as? NSNumber)
        #expect(mode.intValue & 0o777 == 0o600)
        let image = try #require(NSBitmapImageRep(data: try Data(contentsOf: URL(fileURLWithPath: path))))
        #expect(image.pixelsWide == result.pixelWidth)
        #expect(throws: UIInspector.Failure.self) { try UIInspector.snapshot(window, to: path, overwrite: false) }
        _ = try UIInspector.snapshot(window, to: path, overwrite: true)
        let forced = try #require(FileManager.default.attributesOfItem(atPath: path)[.posixPermissions] as? NSNumber)
        #expect(forced.intValue & 0o777 == 0o600)
        let link = folder.appendingPathComponent("link.png").path
        try FileManager.default.createSymbolicLink(atPath: link, withDestinationPath: folder.appendingPathComponent("elsewhere.png").path)
        #expect(throws: UIInspector.Failure.self) { try UIInspector.snapshot(window, to: link, overwrite: false) }
        #expect(!FileManager.default.fileExists(atPath: folder.appendingPathComponent("elsewhere.png").path))
        #expect(throws: UIInspector.Failure.self) { try UIInspector.snapshot(window, to: "relative.png", overwrite: false) }
        #expect(throws: UIInspector.Failure.self) { try UIInspector.snapshot(window, to: folder.appendingPathComponent("shot.jpg").path, overwrite: false) }
    }

    @Test("Focus names the field editor's field and reports no ring for a field with the ring off")
    func focusEncoding() throws {
        let (window, _, field) = probeWindow()
        defer { window.close() }
        #expect(window.makeFirstResponder(field))
        let focus = UIInspector.focus(in: window, name: "main")
        #expect(focus.window == "main")
        #expect(focus.isFieldEditor)
        #expect(!focus.focusRingDrawn)
        #expect(!UIInspector.drawsFocusRing(field))
        #expect(!UIInspector.drawsFocusRing(NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))))
        let encoded = String(decoding: try JSONEncoder().encode(focus), as: UTF8.self)
        #expect(encoded.contains("\"focusRingDrawn\":false"))
        #expect(focus.textLines.contains("focusRing: none"))
    }

    @Test("Key and mouse events carry the window, the key code and points flipped to AppKit's origin")
    func inputEvents() throws {
        let (window, _, _) = probeWindow()
        defer { window.close() }
        let combo = try #require(UIKeyCombo.parse("cmd+k"))
        let keys = UIInspector.keyEvents(combo, in: window)
        #expect(keys.map(\.type) == [.keyDown, .keyUp])
        #expect(keys.first?.keyCode == 40)
        #expect(keys.first?.modifierFlags.contains(.command) == true)
        #expect(keys.first?.windowNumber == window.windowNumber)
        let up = try #require(UIKeyCombo.parse("up"))
        #expect(UIInspector.keyEvents(up, in: window).first?.modifierFlags.contains(.function) == true)
        let clicks = UIInspector.mouseEvents(at: UIPoint(x: 10, y: 30), in: window)
        #expect(clicks.map(\.type) == [.leftMouseDown, .leftMouseUp])
        #expect(clicks.first?.locationInWindow == NSPoint(x: 10, y: window.frame.height - 30))
    }

    @Test("A tree node drops empty text and false flags and prints one indented line per element")
    func treeEncoding() throws {
        let child = UITreeNode(role: "AXButton", label: "Ask", title: "", identifier: "bar.ask",
                               frame: UIRect(x: 12, y: 700, width: 60, height: 28), focused: true, selected: false, enabled: true)
        let root = UITreeNode(role: "AXWindow", title: "Skilled Transcriber", children: [child])
        let json = String(decoding: try JSONEncoder().encode(child), as: UTF8.self)
        #expect(!json.contains("title"))
        #expect(!json.contains("selected"))
        #expect(!json.contains("enabled"))
        #expect(json.contains("\"focused\":true"))
        #expect(root.textLines() == ["AXWindow \"Skilled Transcriber\"", "  AXButton \"Ask\" #bar.ask [12,700 60x28] focused"])
        #expect(UITreeNode(role: "AXRow", selected: true, enabled: false).textLines() == ["AXRow selected disabled"])
        #expect(UIInspector.deepestFocused(in: root)?.identifier == "bar.ask")
    }

    @Test("Key combos parse modifiers in any order and refuse unknown or repeated parts")
    func keyCombos() throws {
        let find = try #require(UIKeyCombo.parse("Shift+Cmd+F"))
        #expect(find.modifiers == [.shift, .command])
        #expect(find.characters == "F")
        #expect(find.canonical == "shift+cmd+f")
        #expect(UIKeyCombo.parse("esc")?.keyCode == 53)
        #expect(UIKeyCombo.parse("enter")?.characters == "\r")
        #expect(UIKeyCombo.parse("f12")?.isFunctionKey == true)
        #expect(UIKeyCombo.parse("ctrl+opt+cmd+,")?.canonical == "ctrl+opt+cmd+,")
        #expect(UIKeyCombo.parse("shift+1")?.characters == "!")
        for bad in ["", "cmd+", "cmd+cmd+k", "hyper+k", "cmd+kk"] {
            #expect(UIKeyCombo.parse(bad) == nil)
        }
    }

    @Test("Points, windows and screens parse their documented forms only")
    func selectors() {
        #expect(UIPoint.parse("120, 48") == UIPoint(x: 120, y: 48))
        #expect(UIPoint.parse("-1,2") == nil)
        #expect(UIPoint.parse("1") == nil)
        #expect(UIWindowSelector.parse(nil) == .main)
        #expect(UIWindowSelector.parse("sheet") == .search)
        #expect(UIWindowSelector.parse("settings") == .settings)
        #expect(UIWindowSelector.parse("Preferences") == .settings)
        #expect(UIWindowSelector.parse("#42") == .number(42))
        #expect(UIWindowSelector.parse("nowhere") == nil)
        #expect(UIInspectionScreen.parse("Meeting Chat") == .chat)
        #expect(UIInspectionScreen.parse("templates") == .templates)
        #expect(UIInspectionScreen.parse("Dictionary") == .dictionary)
        #expect(UIInspectionScreen.parse("Widgets") == nil)
        #expect(UIInspectionScreen.parse("nowhere") == nil)
    }

    @Test("The CLI builds each request from its arguments and refuses bad ones before posting")
    func cliRequests() throws {
        let folder = try scratchFolder()
        let out = folder.appendingPathComponent("main.png").path
        let snapshot = try UISnapshotCommand.parse(["--out", out]).makeRequest(replyPath: "/r")
        #expect(snapshot.command == .snapshot)
        #expect(snapshot.out == out)
        #expect(snapshot.window == "main")
        #expect(snapshot.overwrite == false)
        #expect(throws: UICLIFailure.self) { try UISnapshotCommand.parse(["--out", folder.appendingPathComponent("x.jpg").path]).makeRequest(replyPath: "/r") }
        #expect(throws: UICLIFailure.self) { try UISnapshotCommand.parse(["--out", "/no/such/folder/x.png"]).makeRequest(replyPath: "/r") }
        FileManager.default.createFile(atPath: out, contents: Data())
        #expect(throws: UICLIFailure.self) { try UISnapshotCommand.parse(["--out", out]).makeRequest(replyPath: "/r") }
        #expect(try UISnapshotCommand.parse(["--out", out, "--force"]).makeRequest(replyPath: "/r").overwrite == true)
        #expect(try UIKeyCommand.parse(["cmd+K"]).makeRequest(replyPath: "/r").combo == "cmd+k")
        #expect(throws: UICLIFailure.self) { try UIKeyCommand.parse(["cmd+hyper"]).makeRequest(replyPath: "/r") }
        #expect(try UIFocusCommand.parse([]).makeRequest(replyPath: "/r").window == "key")
        #expect(throws: UICLIFailure.self) { try UITreeCommand.parse(["--window", "nowhere"]).makeRequest(replyPath: "/r") }
        #expect(try UIClickCommand.parse(["--point", "10,20"]).makeRequest(replyPath: "/r").point == UIPoint(x: 10, y: 20))
        #expect(throws: UICLIFailure.self) { try UIClickCommand.parse(["--id", "a", "--point", "1,2"]).makeRequest(replyPath: "/r") }
        #expect(throws: UICLIFailure.self) { try UIClickCommand.parse([]).makeRequest(replyPath: "/r") }
        #expect(throws: UICLIFailure.self) { try UIClickCommand.parse(["--point", "x"]).makeRequest(replyPath: "/r") }
        #expect(try UINavigateCommand.parse(["Chat"]).makeRequest(replyPath: "/r").screen == "chat")
        #expect(try UINavigateCommand.parse(["templates"]).makeRequest(replyPath: "/r").screen == "templates")
        #expect(try UINavigateCommand.parse(["dictionary"]).makeRequest(replyPath: "/r").screen == "dictionary")
        #expect(throws: UICLIFailure.self) { try UINavigateCommand.parse(["widgets"]).makeRequest(replyPath: "/r") }
        #expect(throws: UICLIFailure.self) { try UINavigateCommand.parse(["nowhere"]).makeRequest(replyPath: "/r") }
    }

    @Test("The client returns the app's reply, maps a refusal to its exit status and times out with app_unavailable")
    func clientRoundTrip() throws {
        var client = UIInspectionClient(timeout: 2, pollInterval: 0.01)
        var folderSeen: String?
        client.post = { request in
            folderSeen = URL(fileURLWithPath: request.replyPath).deletingLastPathComponent().path
            #expect(UIInspectionServer.write(UIInspectionReply(id: request.id, windows: []), to: request.replyPath))
        }
        let reply = try client.send { UIInspectionRequest(command: .windows, replyPath: $0) }
        #expect(reply.ok)
        #expect(reply.windows == [])
        #expect(folderSeen.map { !FileManager.default.fileExists(atPath: $0) } == true)

        client.post = { request in
            UIInspectionServer.write(UIInspectionReply(id: request.id, failure: .init(code: UIInspectionReply.disabledCode, message: "off")), to: request.replyPath)
        }
        do {
            _ = try client.send { UIInspectionRequest(command: .tree, replyPath: $0) }
            Issue.record("A disabled reply must throw.")
        } catch let failure as UICLIFailure {
            #expect(failure.code == UIInspectionReply.disabledCode)
            #expect(failure.exitCode == 10)
        }

        var silent = UIInspectionClient(timeout: 0.1, pollInterval: 0.01)
        silent.post = { _ in }
        do {
            _ = try silent.send { UIInspectionRequest(command: .focus, replyPath: $0) }
            Issue.record("No reply must throw.")
        } catch let failure as UICLIFailure {
            #expect(failure.code == "app_unavailable")
            #expect(failure.exitCode == 9)
            #expect(failure.fix?.contains("1, true, yes or on") == true)
            #expect(failure.fix?.contains("Any other environment value leaves the default to decide.") == true)
        }
        #expect(UICLIFailure.invalid("x").exitCode == 4)
        #expect(UICLIFailure(code: UIInspectionReply.notFoundCode, message: "x", fix: nil).exitCode == 3)
    }

    @Test("spec lists every ui command with an example")
    func specEntries() {
        let entries = TranscriberCLI.specPayload().commands.filter { $0.name.hasPrefix("ui ") }
        #expect(Set(entries.map(\.name)) == ["ui snapshot", "ui tree", "ui focus", "ui key", "ui click", "ui navigate", "ui windows"])
        #expect(entries.allSatisfy { !$0.examples.isEmpty })
        #expect(Set(UICommand.configuration.subcommands.map { $0.configuration.commandName ?? "" }) == Set(entries.map { String($0.name.dropFirst(3)) }))
    }

    @Test("The --window help and the spec usages name sheet, which the selector accepts")
    func windowHelpNamesSheet() {
        let helps: [(String, String)] = [
            ("snapshot", UISnapshotCommand.helpMessage()),
            ("tree", UITreeCommand.helpMessage()),
            ("focus", UIFocusCommand.helpMessage()),
            ("key", UIKeyCommand.helpMessage()),
            ("click", UIClickCommand.helpMessage()),
        ]
        for (name, help) in helps {
            #expect(help.contains("sheet"), "The --window help of ui \(name) omits sheet")
        }
        let windowed = UICommand.specEntries.filter { $0.usage.contains("--window") }
        #expect(!windowed.isEmpty)
        for entry in windowed {
            #expect(entry.usage.contains("sheet"), "The spec usage of \(entry.name) omits sheet")
        }
        #expect(UIWindowSelector.names.contains("sheet"))
    }

    @Test("The ui navigate usage names every screen the enum accepts, so the help cannot drift from the list")
    func navigateUsageNamesEveryScreen() throws {
        let entry = try #require(UICommand.specEntries.first { $0.name == "ui navigate" })
        let list = UIInspectionScreen.allCases.map(\.rawValue).joined(separator: "|")
        #expect(entry.usage.contains("<\(list)>"), "The ui navigate usage does not list every screen")
    }

    @Test("The --timeout refusal words the range the guard accepts")
    func timeoutRefusalWording() throws {
        for value in ["0", "121"] {
            let options = try UIWindowsCommand.parse(["--timeout", value]).output
            do {
                _ = try options.client()
                Issue.record("A timeout of \(value) must be refused.")
            } catch let failure as UICLIFailure {
                #expect(failure.code == "invalid_input")
                #expect(failure.message == "--timeout must be greater than 0 and at most 120 seconds.")
            }
        }
        #expect(try UIWindowsCommand.parse(["--timeout", "120"]).output.client().timeout == 120)
        #expect(try UIWindowsCommand.parse([]).output.client().timeout == 5)
    }

    @Test("The --timeout help and the spec usages state the range the guard accepts")
    func timeoutHelpStatesRange() {
        #expect(UIWindowsCommand.helpMessage().contains("above 0 and at most 120"), "The --timeout help omits the range the guard accepts")
        for entry in UICommand.specEntries {
            #expect(entry.usage.contains("[--timeout <seconds, above 0 and at most 120>]"), "The spec usage of \(entry.name) omits the timeout range")
        }
    }
}
