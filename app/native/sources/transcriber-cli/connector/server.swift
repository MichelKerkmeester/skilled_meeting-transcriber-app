// ───────────────────────────────────────────────────────────────
// MODULE: Connector Server
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/VeilConnector.swift lines 5-102
import ArgumentParser
import Foundation

/// The local MCP connector for themes: JSON-RPC over stdin and stdout, one message per line.
/// Only JSON-RPC goes to stdout. It is local only and themes only, reads no calendar or meeting
/// data and makes no network call.
@MainActor
struct ConnectorServer {
    static let protocolVersions = ["2025-11-25", "2025-06-18", "2025-03-26", "2024-11-05"]
    static let fallbackProtocolVersion = "2025-06-18"

    static let instructions = """
    Skilled Transcriber's local connector makes and changes meeting overlay themes.
    How to work well:
    - Call get_theme_format first to learn every setting and its allowed values.
    - Start from the closest existing theme (list_themes, then create_theme with based_on) and change what is needed.
    - Built-in themes never change. Editing one with update_theme makes a copy in the user's own 'mine' list and changes that. The reply names the copy's id. Only the user's own themes can be deleted.
    - Look at the sample-data preview image returned after a change. Keep the title readable against the background, make Join stand out and keep the look coherent.
    - This connector is local only and themes only. It reads no calendar, meeting or contact data and makes no network call. The theme library sync flag stays off by default.
    """

    let store: ConnectorThemeStore
    let tools: ConnectorTools

    init(store: ConnectorThemeStore = ConnectorThemeStore()) {
        self.store = store
        self.tools = ConnectorTools(store: store)
    }

    /// One line in, the reply line out, or nil for a notification or a blank line. A malformed
    /// line answers with the JSON-RPC parse error and keeps the stream open.
    func handle(line: String) -> String? {
        guard !line.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        guard let data = line.data(using: .utf8),
              let message = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return Self.encode(["jsonrpc": "2.0", "id": NSNull(), "error": ["code": -32700, "message": "Parse error"]])
        }
        guard let reply = handle(message) else { return nil }
        return Self.encode(reply)
    }

    /// One JSON-RPC message in, an optional reply out. Notifications get no reply.
    func handle(_ message: [String: Any]) -> [String: Any]? {
        let method = message["method"] as? String ?? ""
        guard let id = message["id"] else { return nil }
        let params = message["params"] as? [String: Any] ?? [:]
        func ok(_ result: [String: Any]) -> [String: Any] {
            ["jsonrpc": "2.0", "id": id, "result": result]
        }
        switch method {
        case "initialize":
            let asked = params["protocolVersion"] as? String ?? ""
            return ok([
                "protocolVersion": Self.protocolVersions.contains(asked) ? asked : Self.fallbackProtocolVersion,
                "capabilities": ["tools": ["listChanged": false]],
                "serverInfo": ["name": "skilled-transcriber", "title": "Skilled Transcriber", "version": "1.0"],
                "instructions": Self.instructions,
            ])
        case "ping":
            return ok([:])
        case "tools/list":
            return ok(["tools": ConnectorTools.toolDefinitions])
        case "tools/call":
            let name = params["name"] as? String ?? ""
            let arguments = params["arguments"] as? [String: Any] ?? [:]
            return ok(tools.call(name, arguments))
        default:
            return ["jsonrpc": "2.0", "id": id, "error": ["code": -32601, "message": "Method not found: \(method)"]]
        }
    }

    /// Serves every line from a reader until it returns nil and writes each reply line.
    func run(nextLine: () -> String?, write: (String) -> Void) {
        while let line = nextLine() {
            if let reply = handle(line: line) {
                write(reply)
            }
        }
    }

    /// The stdio loop the command runs: one reply line per request on stdout.
    func run() {
        run(
            nextLine: { readLine(strippingNewline: true) },
            write: { reply in
                FileHandle.standardOutput.write(Data((reply + "\n").utf8))
            }
        )
    }

    static func encode(_ object: [String: Any]) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.withoutEscapingSlashes]) else {
            return nil
        }
        return String(decoding: data, as: UTF8.self)
    }
}

// MARK: - Command

/// `transcriber-cli connector`: runs the local MCP connector for themes over stdio.
struct ConnectorCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "connector",
        abstract: "Run the local MCP connector for themes over stdio. JSON-RPC only on stdout, local only, themes only, no network access."
    )

    @Option(name: .long, help: "UserDefaults suite holding the theme library. Defaults to the Skilled Transcriber app domain.")
    var defaultsSuite: String?

    static let specEntries: [CommandSpecPayload.SpecCommand] = [
        .init(
            name: "connector",
            usage: "transcriber-cli connector [--defaults-suite <suite>]",
            summary: "Run the local MCP connector for themes over stdio. JSON-RPC only on stdout; local only, themes only, no calendar, meeting or network access.",
            examples: ["transcriber-cli connector"]
        ),
    ]

    func run() async throws {
        let suite = defaultsSuite ?? ConnectorThemeStore.appDefaultsSuite
        let defaults = UserDefaults(suiteName: suite) ?? ConnectorThemeStore.sharedDefaults()
        await MainActor.run {
            ConnectorServer(store: ConnectorThemeStore(defaults: defaults)).run()
        }
    }
}
