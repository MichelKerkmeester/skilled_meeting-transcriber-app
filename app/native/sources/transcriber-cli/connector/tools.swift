// ───────────────────────────────────────────────────────────────
// MODULE: Connector Tools
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/VeilConnector.swift lines 106-224
import Foundation
import TranscriberApp

/// The theme tools of the local connector on Veil's theme tool shape. They list, read, create,
/// update, apply, delete and preview themes, and nothing else: no calendar, meeting, scene
/// or asset tool exists here.
@MainActor
struct ConnectorTools {
    let store: ConnectorThemeStore

    init(store: ConnectorThemeStore) {
        self.store = store
    }

    // MARK: - Definitions

    private static func schema(_ properties: [String: Any], required: [String] = []) -> [String: Any] {
        ["type": "object", "properties": properties, "required": required]
    }

    private static var idProperty: [String: Any] {
        ["type": "string", "description": "Theme id, from list_themes."]
    }

    private static var styleProperty: [String: Any] {
        [
            "type": "object",
            "additionalProperties": true,
            "description": "Theme settings to set (any subset). See get_theme_format for every field and allowed value.",
        ]
    }

    static var toolDefinitions: [[String: Any]] {
        [
            [
                "name": "get_theme_format",
                "description": "Every theme setting: what it does, its type, and allowed values or ranges. Read this before making themes.",
                "inputSchema": schema([:]),
                "annotations": ["readOnlyHint": true],
            ],
            [
                "name": "list_themes",
                "description": "All themes (designed, minimal, and the user's own 'mine'), which one is in use, and the theme library sync state. Local only: no calendars and no rules.",
                "inputSchema": schema([:]),
                "annotations": ["readOnlyHint": true],
            ],
            [
                "name": "get_theme",
                "description": "One theme's full settings, to start a new theme from it or to see what to change.",
                "inputSchema": schema(["id": idProperty], required: ["id"]),
                "annotations": ["readOnlyHint": true],
            ],
            [
                "name": "create_theme",
                "description": "Make a new theme in the user's 'mine' list. Starts from based_on (or defaults), then applies style. Returns the id, anything that was adjusted, and a sample-data preview image.",
                "inputSchema": schema([
                    "name": ["type": "string", "description": "Short theme name, e.g. 'Foggy Harbour'."],
                    "based_on": ["type": "string", "description": "Optional id of a theme to start from."],
                    "style": styleProperty,
                    "apply": ["type": "boolean", "description": "Also make it the theme in use."],
                ], required: ["name"]),
            ],
            [
                "name": "update_theme",
                "description": "Change one of the user's own themes ('mine' tier). Only the given settings change. On a built-in theme it makes an editable copy and changes that (the reply's 'copied' names it). Returns a sample-data preview image.",
                "inputSchema": schema([
                    "id": idProperty,
                    "name": ["type": "string", "description": "Optional new name."],
                    "style": styleProperty,
                ], required: ["id"]),
            ],
            [
                "name": "apply_theme",
                "description": "Use a theme for every meeting (scope 'default'). Only the default scope is supported: calendar and time-of-day rules are not part of this local connector, which has no calendar access.",
                "inputSchema": schema([
                    "theme_id": ["type": "string"],
                    "scope": [
                        "type": "string",
                        "enum": ["default"],
                        "description": "Only 'default' is supported.",
                    ],
                ], required: ["theme_id"]),
            ],
            [
                "name": "delete_theme",
                "description": "Delete one of the user's own themes ('mine' tier).",
                "inputSchema": schema(["id": idProperty], required: ["id"]),
                "annotations": ["destructiveHint": true],
            ],
            [
                "name": "preview_theme",
                "description": "A picture of the meeting overlay in this theme, drawn from invented sample data only. No calendar or meeting data is read.",
                "inputSchema": schema(["id": idProperty], required: ["id"]),
                "annotations": ["readOnlyHint": true],
            ],
        ]
    }

    // MARK: - Dispatch

    func call(_ name: String, _ arguments: [String: Any]) -> [String: Any] {
        do {
            switch name {
            case "get_theme_format":
                return Self.text(Self.themeFormat())
            case "list_themes":
                return Self.text(ConnectorThemeStore.json(store.listThemes()))
            case "get_theme":
                let id = try Self.requiredString(arguments, "id")
                return Self.text(ConnectorThemeStore.json(try store.themeInfo(id)))
            case "create_theme":
                return try create(arguments)
            case "update_theme":
                return try update(arguments)
            case "apply_theme":
                let id = try Self.requiredString(arguments, "theme_id")
                let scope = try Self.optionalString(arguments, "scope") ?? "default"
                return Self.text(try store.apply(themeID: id, scope: scope))
            case "delete_theme":
                let id = try Self.requiredString(arguments, "id")
                return Self.text(try store.delete(id: id))
            case "preview_theme":
                let id = try Self.requiredString(arguments, "id")
                let theme = try store.existingTheme(id)
                return Self.withPreview("Preview of \(theme.name) with the sample meeting \"\(OverlayThemePreview.sampleTitle)\". Drawn from invented sample data only. No calendar or meeting data is read.", theme)
            default:
                throw ConnectorToolError("Unknown tool \(name).")
            }
        } catch {
            let message = (error as? ConnectorToolError)?.message ?? error.localizedDescription
            return ["content": [["type": "text", "text": message]], "isError": true]
        }
    }

    private func create(_ arguments: [String: Any]) throws -> [String: Any] {
        let name = try Self.requiredString(arguments, "name")
        let basedOn = try Self.optionalString(arguments, "based_on")
        let style = try Self.styleArgument(arguments)
        let apply = arguments["apply"] as? Bool ?? false
        let (payload, theme) = try store.create(name: name, basedOn: basedOn, style: style, apply: apply)
        return Self.withPreview(ConnectorThemeStore.json(payload), theme)
    }

    private func update(_ arguments: [String: Any]) throws -> [String: Any] {
        let id = try Self.requiredString(arguments, "id")
        let name = try Self.optionalString(arguments, "name")
        let style = try Self.styleArgument(arguments)
        let (payload, theme) = try store.update(id: id, name: name, style: style)
        return Self.withPreview(ConnectorThemeStore.json(payload), theme)
    }

    // MARK: - Helpers

    static func requiredString(_ arguments: [String: Any], _ key: String) throws -> String {
        guard let value = arguments[key] as? String, !value.isEmpty else {
            throw ConnectorToolError("'\(key)' is required.")
        }
        return value
    }

    static func optionalString(_ arguments: [String: Any], _ key: String) throws -> String? {
        guard let raw = arguments[key], !(raw is NSNull) else { return nil }
        guard let value = raw as? String else {
            throw ConnectorToolError("'\(key)' must be a string.")
        }
        return value
    }

    static func styleArgument(_ arguments: [String: Any]) throws -> [String: Any] {
        guard let raw = arguments["style"], !(raw is NSNull) else { return [:] }
        guard let style = raw as? [String: Any] else {
            throw ConnectorToolError("'style' must be an object. See get_theme_format.")
        }
        return style
    }

    static func text(_ message: String) -> [String: Any] {
        ["content": [["type": "text", "text": message]]]
    }

    static func withPreview(_ message: String, _ theme: OverlayTheme) -> [String: Any] {
        var content: [[String: Any]] = [["type": "text", "text": message]]
        if let png = OverlayThemePreview.png(for: theme) {
            content.append(["type": "image", "data": png.base64EncodedString(), "mimeType": "image/png"])
        }
        return ["content": content]
    }

    /// Every theme setting the engine accepts, with its meaning and allowed values or range.
    static func themeFormat() -> String {
        let effects = ["none", "aurora", "starfield", "scanlines", "rain", "synthwave", "fog", "liquid", "silk", "nebula", "ink"]
        let sounds = [
            "Chime", "Bells", "Doorbell", "Marimba", "Harp", "Crystal", "Singing bowl", "Neon arp",
            "Terminal", "Shimmer", "Rhodes", "Page bell", "Arcade", "Beacon",
            "Glass", "Hero", "Submarine", "Ping", "Purr", "Funk", "Blow", "Pop", "Tink",
        ]
        return """
        Theme settings. Colours are "#RRGGBB". Numbers outside a range are clamped. Unknown settings are ignored with a note. A light theme is refused because Skilled Transcriber is dark only.

        BACKGROUND
        background: blur | solid | gradient | image
          blur = frosted blur of the desktop, solid = color1, gradient = color1 to color2, image = a bundled picture
        color1, color2: background colours, also the two colours shader effects paint with
        angle: 0-360, gradient direction in degrees (180 = top to bottom)
        dim: 0-0.9, darkens the background
        tint: colour washed over the background; tintAmount: 0-0.8
        vignette: 0-1, darker edges
        grain: true/false, paper texture
        crt: true/false, old-monitor scan lines over everything
        effect: \(effects.joined(separator: " | "))
          aurora = soft moving colour blobs; starfield = twinkling stars; scanlines = green CRT lines;
          rain = rain and bokeh; synthwave = retro sun and neon grid; fog = drifting fog;
          liquid = molten swirling colour; silk = flowing bands of light; nebula = gas clouds and stars; ink = ink blooming in water
        bundledImage: zen | space | lofi (with background = image): misty mountains, deep space, rainy city window
        drift: true/false, slow pan and zoom of the picture
        parallax: true/false, the picture and light shift a little with the pointer
        cursorLight: true/false, a soft accent-coloured light around the pointer

        TEXT
        text: title and text colour
        font, countdownFont: standard (System) | rounded (System Rounded) | serif (System Serif) | mono (System Mono) | instrument (Instrument Serif) | fraunces (Fraunces) | grotesk (Space Grotesk) | jetbrains (JetBrains Mono) | terminal (VT323) | outfit (Outfit) | pingfang (PingFang) | hiragino (Hiragino Sans) | mincho (Hiragino Mincho)
        weight: thin | light | regular | medium | semibold | bold | heavy | black
        titleSize: 36-110 (points on a 1440x900 screen)
        uppercase: true/false; tracking: -3 to 12 letter spacing; leading: true = left-aligned, false = centred
        cursor: true/false, blinking cursor after the title

        BUTTONS
        accent: Join button colour, also highlights; accentText: text on Join
        shape: pill | rounded | square; secondary: soft | outline | ghost (Snooze/Dismiss look)
        buttonSize: 0.6-1.4; glow: 0-1 glow around title, buttons and ring; countdownAccent: countdown in accent colour

        MENUS
        menus: solid | glass, how the menu surfaces are drawn

        CARD (panel behind the text)
        card: none | glass | solid; cardColor; cardOpacity: 0-1; cardRadius: 0-60

        LAYOUT
        layout: classic | shell | editorial | horizon | sky | breath | mission | nowPlaying | poster | invitation | observatory | scroll | grid
        classic is the centred stack. The others are the designed compositions: shell = Terminal, editorial = Paper, horizon = Synthwave, sky = Aurora, breath = Zen, mission = Deep Space, nowPlaying = Lo-fi Rain, poster = Molten, invitation = Silk, observatory = Nebula, scroll = Ink Wash, grid = free-form.

        MOTION AND SOUND
        entrance: rise | bloom | drift | drop | typewriter
        reactive: true/false, glow and motion build up in the last minute
        hints: true/false, keyboard hints under the buttons
        sound: \(sounds.joined(separator: " | "))

        Tips: keep strong contrast between text and the background. Shader effects look best with background = solid and two related colours in color1 and color2. Previews are drawn from invented sample data only. Built-in themes never change: update_theme copies one to 'mine' first. This connector is local and themes only: no calendar, meeting or network access, and theme library sync stays off by default.
        """
    }
}
