// ───────────────────────────────────────────────────────────────
// MODULE: Connector Protocol Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberCLI

private final class ConnectorCLITestBundle: NSObject {}

/// The stdio JSON-RPC server: initialize, ping, tools list, tools call, notifications, parse
/// errors, line framing and the command and spec registration.
@MainActor
@Suite("Connector protocol", .serialized)
struct ConnectorProtocolTests {
    private func scratchDefaults() throws -> (defaults: UserDefaults, suite: String) {
        let suite = "connector-protocol-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return (defaults, suite)
    }

    private func makeServer() throws -> (server: ConnectorServer, suite: String) {
        let scratch = try scratchDefaults()
        return (ConnectorServer(store: ConnectorThemeStore(defaults: scratch.defaults)), scratch.suite)
    }

    private func rpc(
        _ server: ConnectorServer,
        _ method: String,
        id: Any = 1,
        params: [String: Any] = [:]
    ) -> [String: Any]? {
        server.handle(["jsonrpc": "2.0", "id": id, "method": method, "params": params])
    }

    private func initializeParams(_ version: String) -> [String: Any] {
        ["protocolVersion": version, "capabilities": [:], "clientInfo": ["name": "test", "version": "1.0"]]
    }

    private func textContent(_ result: [String: Any]) -> String {
        let content = result["content"] as? [[String: Any]]
        return content?.first { $0["type"] as? String == "text" }?["text"] as? String ?? ""
    }

    @Test("initialize negotiates the protocol version and reports tools capability and instructions")
    func initializeNegotiatesVersion() throws {
        let (server, suite) = try makeServer()
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        for version in ConnectorServer.protocolVersions {
            let reply = try #require(rpc(server, "initialize", id: 7, params: initializeParams(version)))
            #expect(reply["jsonrpc"] as? String == "2.0")
            #expect(reply["id"] as? Int == 7)
            let result = try #require(reply["result"] as? [String: Any])
            #expect(result["protocolVersion"] as? String == version)
            let capabilities = try #require(result["capabilities"] as? [String: Any])
            let tools = try #require(capabilities["tools"] as? [String: Any])
            #expect(tools["listChanged"] as? Bool == false)
            let info = try #require(result["serverInfo"] as? [String: Any])
            #expect(info["name"] as? String == "skilled-transcriber")
            #expect(info["title"] as? String == "Skilled Transcriber")
            #expect(info["version"] as? String == "1.0")
            let instructions = try #require(result["instructions"] as? String)
            #expect(instructions.contains("get_theme_format"))
            #expect(instructions.contains("local only"))
            #expect(instructions.lowercased().contains("no network call"))
        }

        let unknown = try #require(rpc(server, "initialize", params: initializeParams("2099-01-01")))
        let fallback = try #require(unknown["result"] as? [String: Any])
        #expect(fallback["protocolVersion"] as? String == ConnectorServer.fallbackProtocolVersion)
    }

    @Test("notifications get no reply and ping answers an empty result")
    func notificationsAndPing() throws {
        let (server, suite) = try makeServer()
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let notification: [String: Any] = ["jsonrpc": "2.0", "method": "notifications/initialized"]
        #expect(server.handle(notification) == nil)
        #expect(server.handle(line: #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#) == nil)
        #expect(server.handle(line: "   ") == nil)

        let ping = try #require(rpc(server, "ping", id: "abc"))
        #expect(ping["id"] as? String == "abc")
        let result = try #require(ping["result"] as? [String: Any])
        #expect(result.isEmpty)
    }

    @Test("tools list returns the eight Veil theme tools with complete object schemas")
    func toolsListSchema() throws {
        let (server, suite) = try makeServer()
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let reply = try #require(rpc(server, "tools/list"))
        let result = try #require(reply["result"] as? [String: Any])
        let tools = try #require(result["tools"] as? [[String: Any]])
        let names = tools.compactMap { $0["name"] as? String }
        #expect(names == [
            "get_theme_format", "list_themes", "get_theme", "create_theme",
            "update_theme", "apply_theme", "delete_theme", "preview_theme",
        ])
        let expectedRequired: [String: [String]] = [
            "get_theme_format": [],
            "list_themes": [],
            "get_theme": ["id"],
            "create_theme": ["name"],
            "update_theme": ["id"],
            "apply_theme": ["theme_id"],
            "delete_theme": ["id"],
            "preview_theme": ["id"],
        ]
        for tool in tools {
            let name = try #require(tool["name"] as? String)
            #expect(tool["description"] is String && !(tool["description"] as? String ?? "").isEmpty)
            let schema = try #require(tool["inputSchema"] as? [String: Any])
            #expect(schema["type"] as? String == "object")
            #expect(schema["properties"] is [String: Any])
            #expect(schema["required"] as? [String] == expectedRequired[name])
        }
        let byName = Dictionary(uniqueKeysWithValues: tools.compactMap { tool -> (String, [String: Any])? in
            guard let name = tool["name"] as? String else { return nil }
            return (name, tool)
        })
        let formatAnnotations = try #require(byName["get_theme_format"]?["annotations"] as? [String: Any])
        #expect(formatAnnotations["readOnlyHint"] as? Bool == true)
        let deleteAnnotations = try #require(byName["delete_theme"]?["annotations"] as? [String: Any])
        #expect(deleteAnnotations["destructiveHint"] as? Bool == true)
        let createSchema = try #require(byName["create_theme"]?["inputSchema"] as? [String: Any])
        let createProperties = try #require(createSchema["properties"] as? [String: Any])
        #expect(Set(createProperties.keys) == ["name", "based_on", "style", "apply"])
        let scopeProperty = try #require((byName["apply_theme"]?["inputSchema"] as? [String: Any])?["properties"] as? [String: Any])
        let scope = try #require(scopeProperty["scope"] as? [String: Any])
        #expect(scope["enum"] as? [String] == ["default"])
    }

    @Test("tools call dispatches and unknown tools and methods are refused")
    func toolsCallAndErrors() throws {
        let (server, suite) = try makeServer()
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let format = try #require(rpc(server, "tools/call", params: ["name": "get_theme_format", "arguments": [String: Any]()]))
        let formatResult = try #require(format["result"] as? [String: Any])
        #expect(formatResult["isError"] == nil)
        #expect(textContent(formatResult).contains("BACKGROUND"))

        let listed = try #require(rpc(server, "tools/call", params: ["name": "list_themes", "arguments": [String: Any]()]))
        let listResult = try #require(listed["result"] as? [String: Any])
        let listPayload = try #require(
            JSONSerialization.jsonObject(with: Data(textContent(listResult).utf8)) as? [String: Any]
        )
        #expect(listPayload["in_use"] as? String == "midnight")
        #expect(listPayload["sync"] as? String == "off")
        #expect(listPayload["calendars"] == nil)
        let themes = try #require(listPayload["themes"] as? [[String: Any]])
        #expect(!themes.isEmpty)
        #expect(themes.first { $0["id"] as? String == "midnight" }?["in_use"] as? Bool == true)

        let unknownTool = try #require(rpc(server, "tools/call", params: ["name": "nope", "arguments": [String: Any]()]))
        let unknownResult = try #require(unknownTool["result"] as? [String: Any])
        #expect(unknownResult["isError"] as? Bool == true)
        #expect(textContent(unknownResult) == "Unknown tool nope.")

        let unknownMethod = try #require(rpc(server, "resources/list"))
        let error = try #require(unknownMethod["error"] as? [String: Any])
        #expect(error["code"] as? Int == -32601)
        #expect(error["message"] as? String == "Method not found: resources/list")
    }

    @Test("line framing answers parse errors, skips notifications and keeps serving")
    func lineFramingAndParseErrors() throws {
        let (server, suite) = try makeServer()
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let parseErrorLine = try #require(server.handle(line: "{not json"))
        let parseError = try #require(JSONSerialization.jsonObject(with: Data(parseErrorLine.utf8)) as? [String: Any])
        let error = try #require(parseError["error"] as? [String: Any])
        #expect(error["code"] as? Int == -32700)
        #expect(error["message"] as? String == "Parse error")
        #expect(parseError["id"] is NSNull)

        var lines = [
            "",
            #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#,
            "{not json",
            #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#,
            #"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#,
        ]
        var replies: [String] = []
        server.run(nextLine: { lines.isEmpty ? nil : lines.removeFirst() }, write: { replies.append($0) })
        #expect(replies.count == 3)
        let decoded = try replies.map { line -> [String: Any] in
            try #require(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
        }
        #expect((decoded[0]["error"] as? [String: Any])?["code"] as? Int == -32700)
        #expect(decoded[1]["id"] as? Int == 1)
        #expect(decoded[2]["id"] as? Int == 2)
        #expect((decoded[2]["result"] as? [String: Any])?["tools"] is [[String: Any]])
    }

    @Test("the root command registers the connector subcommand and the spec lists it")
    func commandAndSpecRegistration() throws {
        let parsed = try TranscriberCLI.parseAsRoot(["connector"])
        #expect(parsed is ConnectorCommand)
        let spec = TranscriberCLI.specPayload().commands.first { $0.name == "connector" }
        #expect(spec?.usage.contains("transcriber-cli connector") == true)
        #expect(spec?.summary.contains("themes only") == true)
        #expect(ConnectorCommand.helpMessage().contains("connector"))
    }

    @Test("the built transcriber-cli serves JSON-RPC over stdio and a sample preview from a real process")
    func binaryServesStdio() throws {
        let directory = Bundle(for: ConnectorCLITestBundle.self).bundleURL.deletingLastPathComponent()
        let binary = directory.appendingPathComponent("transcriber-cli")
        try #require(FileManager.default.isExecutableFile(atPath: binary.path))
        // An absolute path, because the child process has no test guard that moves a named domain.
        let suite = FileManager.default.temporaryDirectory.appendingPathComponent("connector-protocol-binary-\(UUID().uuidString)").path
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let process = Process()
        let input = Pipe()
        let output = Pipe()
        let errors = Pipe()
        process.executableURL = binary
        process.arguments = ["connector", "--defaults-suite", suite]
        var environment = ProcessInfo.processInfo.environment
        environment.removeValue(forKey: "TRANSCRIBER_DB_PATH")
        environment.removeValue(forKey: "TRANSCRIBER_SUPPORT_DIR")
        process.environment = environment
        process.standardInput = input
        process.standardOutput = output
        process.standardError = errors
        try process.run()

        let requests = [
            #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}"#,
            #"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#,
            #"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"preview_theme","arguments":{"id":"midnight"}}}"#,
        ]
        input.fileHandleForWriting.write(Data((requests.joined(separator: "\n") + "\n").utf8))
        try input.fileHandleForWriting.close()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        let stderrData = errors.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let stderr = String(decoding: stderrData, as: UTF8.self)
        #expect(process.terminationStatus == 0, "stderr: \(stderr)")
        let lines = String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init)
        #expect(lines.count == 3, "stdout: \(String(decoding: data, as: UTF8.self).prefix(400)) stderr: \(stderr)")
        let decoded = try lines.map { line -> [String: Any] in
            try #require(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any], "\(line.prefix(200))")
        }
        #expect(decoded.map { $0["id"] as? Int } == [1, 2, 3])
        let listed = try #require(decoded[1]["result"] as? [String: Any])
        #expect((listed["tools"] as? [[String: Any]])?.count == 8)
        let preview = try #require(decoded[2]["result"] as? [String: Any])
        let content = try #require(preview["content"] as? [[String: Any]])
        #expect(content.contains { $0["type"] as? String == "image" && $0["mimeType"] as? String == "image/png" })
    }
}
