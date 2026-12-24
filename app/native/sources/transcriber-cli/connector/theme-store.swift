// ───────────────────────────────────────────────────────────────
// MODULE: Connector Theme Store
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/VeilConnector.swift lines 228-465
import Foundation
import TranscriberApp
import TranscriberCore

/// A refusal a theme tool reports to the caller with a plain reason.
struct ConnectorToolError: Error, Equatable, Sendable {
    let message: String

    init(_ message: String) {
        self.message = message
    }
}

/// A seam for an optional theme library sync. The local connector ships no transport, so a
/// default store has no path to a network call and the stored flag stays off.
protocol ThemeSyncTransport {
    func push() throws
}

/// The optional cloud theme library sync gate. The stored flag defaults off. Turning it on with
/// no transport reports the not-configured state instead of contacting any service, following the
/// off-by-default shape of the Veil cloud library in Sources/Veil/CloudLibrary.swift lines 5-18.
struct ThemeLibrarySync {
    static let enabledKey = "connectorThemeLibrarySync"

    enum State: String, Equatable, Sendable {
        case off
        case notConfigured
        case synced
    }

    let defaults: UserDefaults
    var transport: (any ThemeSyncTransport)?

    var isEnabled: Bool {
        defaults.bool(forKey: Self.enabledKey)
    }

    var state: State {
        isEnabled ? .notConfigured : .off
    }

    /// Runs one sync step only when the stored flag is on and a transport exists. With the flag
    /// off, the default, no transport is touched and no network call is made.
    func syncIfEnabled() -> State {
        guard isEnabled else { return .off }
        guard let transport else { return .notConfigured }
        do {
            try transport.push()
            return .synced
        } catch {
            return .notConfigured
        }
    }
}

/// The theme tools' read and write side, wired to the overlay theme engine from the app target.
/// It reads and writes the app's own theme library and selection key, so the connector changes
/// the themes the Appearance page lists. It reads no meeting, calendar or contact data.
struct ConnectorThemeStore {
    /// A test host or a loose build gets a suite of its own, so it never reads the person's themes.
    static let appDefaultsSuite = TranscriberPaths.isPackagedProcess ? "com.skilled.transcriber" : "transcriber-unpackaged"
    let defaults: UserDefaults
    let sync: ThemeLibrarySync

    init(
        defaults: UserDefaults = ConnectorThemeStore.sharedDefaults(),
        syncTransport: (any ThemeSyncTransport)? = nil
    ) {
        self.defaults = defaults
        self.sync = ThemeLibrarySync(defaults: defaults, transport: syncTransport)
    }

    /// The running app writes its preferences in its bundle domain, so the command line tool
    /// reads that suite to reach the same theme library. A missing suite falls back to standard.
    static func sharedDefaults() -> UserDefaults {
        UserDefaults(suiteName: appDefaultsSuite) ?? .standard
    }

    // MARK: - Reads

    func allThemes() -> [OverlayTheme] {
        OverlayThemeCatalog.all(defaults: defaults)
    }

    func existingTheme(_ id: String) throws -> OverlayTheme {
        guard let theme = allThemes().first(where: { $0.id == id }) else {
            throw ConnectorToolError("No theme with id \(id). Use list_themes to see them.")
        }
        return theme
    }

    func listThemes() -> [String: Any] {
        let current = OverlayThemeCatalog.selectedID(defaults: defaults)
        let themes: [[String: Any]] = allThemes().map { theme in
            let effect = Self.dict(theme.style)["effect"] as? String ?? "none"
            return [
                "id": theme.id,
                "name": theme.name,
                "tier": Self.tierName(theme.tier),
                "effect": effect,
                "in_use": theme.id == current,
            ]
        }
        return [
            "in_use": current,
            "in_use_means": "The default meeting theme in the Appearance page. apply_theme with no scope changes it.",
            "themes": themes,
            "sync": sync.syncIfEnabled().rawValue,
        ]
    }

    func themeInfo(_ id: String) throws -> [String: Any] {
        let theme = try existingTheme(id)
        return [
            "id": theme.id,
            "name": theme.name,
            "tier": Self.tierName(theme.tier),
            "style": Self.dict(theme.style),
        ]
    }

    // MARK: - Writes

    func create(
        name: String,
        basedOn: String?,
        style input: [String: Any],
        apply: Bool
    ) throws -> (payload: [String: Any], theme: OverlayTheme) {
        var base = ThemeStyle()
        if let from = basedOn {
            guard let source = allThemes().first(where: { $0.id == from }) else {
                throw ConnectorToolError("No theme with id \(from).")
            }
            base = source.style
        }
        let (style, notes) = try Self.merge(input, onto: base)
        try Self.refuseLight(style)
        guard let id = OverlayThemeLibrary.add(name: String(name.prefix(40)), style: style, defaults: defaults) else {
            throw ConnectorToolError("The theme could not be added.")
        }
        if apply {
            _ = OverlayThemeCatalog.setSelected(id, defaults: defaults)
        }
        _ = sync.syncIfEnabled()
        let theme = OverlayThemeCatalog.named(id, defaults: defaults)
        let payload: [String: Any] = [
            "id": id,
            "name": theme.name,
            "applied": apply,
            "notes": notes,
        ]
        return (payload, theme)
    }

    func update(
        id: String,
        name: String?,
        style input: [String: Any]
    ) throws -> (payload: [String: Any], theme: OverlayTheme) {
        let original = try existingTheme(id)
        let (style, notes) = try Self.merge(input, onto: original.style)
        try Self.refuseLight(style)
        let newName = name.map { String($0.prefix(40)) }
        let updatedID: String
        var copiedNote: String?
        if original.tier == .custom {
            updatedID = id
            OverlayThemeLibrary.update(id, style: style, name: newName, defaults: defaults)
        } else {
            let baseName = String("\(original.name) (mine)".prefix(40))
            guard let copyID = OverlayThemeLibrary.add(name: baseName, style: style, defaults: defaults) else {
                throw ConnectorToolError("The theme could not be copied.")
            }
            let copyName = OverlayThemeCatalog.named(copyID, defaults: defaults).name
            if let newName {
                OverlayThemeLibrary.update(copyID, name: newName, defaults: defaults)
            }
            updatedID = copyID
            copiedNote = "\(original.name) is built in, so I copied it to '\(copyID)' (\(copyName)) and changed the copy. Use id \(copyID) from now on."
        }
        _ = sync.syncIfEnabled()
        let updated = OverlayThemeCatalog.named(updatedID, defaults: defaults)
        var payload: [String: Any] = ["id": updatedID, "name": updated.name, "notes": notes]
        if let copiedNote {
            payload["copied"] = copiedNote
        }
        return (payload, updated)
    }

    func apply(themeID: String, scope: String) throws -> String {
        guard scope == "default" else {
            throw ConnectorToolError("Scope '\(scope)' is not supported. This connector is local and themes only, with no calendar access and no calendar or time-of-day rules.")
        }
        let theme = try existingTheme(themeID)
        guard OverlayThemeCatalog.setSelected(theme.id, defaults: defaults) else {
            throw ConnectorToolError("No theme with id \(themeID). Use list_themes to see them.")
        }
        _ = sync.syncIfEnabled()
        return "Now using \(theme.name) for meetings."
    }

    func delete(id: String) throws -> String {
        let theme = try existingTheme(id)
        guard theme.tier == .custom else {
            throw ConnectorToolError("Only the user's own themes can be deleted.")
        }
        let wasSelected = OverlayThemeCatalog.selectedID(defaults: defaults) == id
        OverlayThemeLibrary.delete(id, defaults: defaults)
        if wasSelected {
            _ = OverlayThemeCatalog.setSelected(OverlayThemeCatalog.defaultThemeID, defaults: defaults)
        }
        _ = sync.syncIfEnabled()
        return "Deleted \(theme.name)."
    }

    // MARK: - Style merging

    /// Merges loose settings onto a base style, then checks and clamps them. Reports what was
    /// ignored or adjusted, as Veil's connector does, and refuses unknown enum values by name.
    static func merge(_ input: [String: Any], onto base: ThemeStyle) throws -> (ThemeStyle, [String]) {
        var notes: [String] = []
        let baseDict = dict(base)
        var patch = input
        // Optional settings are left out of a style's JSON when unset, so they are allowed by name.
        let optional: Set<String> = ["bundledImage", "sound", "layout", "menus"]
        for key in patch.keys where baseDict[key] == nil && !optional.contains(key) {
            notes.append("Ignored unknown setting '\(key)'.")
            patch[key] = nil
        }
        let merged = baseDict.merging(patch) { _, new in new }
        let raw: ThemeStyle
        do {
            raw = try JSONDecoder().decode(ThemeStyle.self, from: JSONSerialization.data(withJSONObject: merged))
        } catch let error as DecodingError {
            let context: DecodingError.Context
            var path: [String]
            switch error {
            case .dataCorrupted(let details), .typeMismatch(_, let details), .valueNotFound(_, let details):
                context = details
                path = details.codingPath.map(\.stringValue)
            case .keyNotFound(let key, let details):
                context = details
                path = details.codingPath.map(\.stringValue)
                path.append(key.stringValue)
            @unknown default:
                throw ConnectorToolError("Bad theme settings: \(error.localizedDescription) See get_theme_format.")
            }
            throw ConnectorToolError("Bad value for '\(path.joined(separator: "."))': \(context.debugDescription) See get_theme_format.")
        } catch {
            throw ConnectorToolError("Bad theme settings: \(error.localizedDescription) See get_theme_format.")
        }
        let clean = raw.sanitised()
        let before = dict(raw)
        let after = dict(clean)
        for key in patch.keys.sorted() where !((before[key] as? NSObject)?.isEqual(after[key]) ?? (after[key] == nil)) {
            notes.append("Adjusted '\(key)' to \(after[key].map { "\($0)" } ?? "none") (out of range or not allowed).")
        }
        return (clean, notes)
    }

    static func refuseLight(_ style: ThemeStyle) throws {
        guard !style.isLight else {
            throw ConnectorToolError("Light themes are not supported. Skilled Transcriber is dark only.")
        }
    }

    // MARK: - Helpers

    static func tierName(_ tier: ThemeTier) -> String {
        switch tier {
        case .designed: return "designed"
        case .minimal: return "minimal"
        case .custom: return "mine"
        }
    }

    static func dict<T: Encodable>(_ value: T) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any]) ?? [:]
    }

    static func json(_ object: Any) -> String {
        guard let data = try? JSONSerialization.data(
            withJSONObject: object,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        ) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }
}
