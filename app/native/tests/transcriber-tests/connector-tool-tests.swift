// ───────────────────────────────────────────────────────────────
// MODULE: Connector Tool Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberCLI
@testable import TranscriberApp

private final class SpySyncTransport: ThemeSyncTransport {
    var calls = 0

    func push() throws {
        calls += 1
    }
}

/// The theme tools: Veil's schema shape, create, update, built-in copy, apply, delete, refusals,
/// sample-data-only previews, the source guard and the sync-off no-network test.
@MainActor
@Suite("Connector tools", .serialized)
struct ConnectorToolTests {
    private struct Scratch {
        let defaults: UserDefaults
        let suite: String
        let store: ConnectorThemeStore
        let tools: ConnectorTools
    }

    private func scratch(transport: (any ThemeSyncTransport)? = nil) throws -> Scratch {
        let suite = "connector-tool-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let store = ConnectorThemeStore(defaults: defaults, syncTransport: transport)
        return Scratch(defaults: defaults, suite: suite, store: store, tools: ConnectorTools(store: store))
    }

    private func clean(_ scratch: Scratch) {
        scratch.defaults.removePersistentDomain(forName: scratch.suite)
    }

    private func text(_ result: [String: Any]) -> String {
        let content = result["content"] as? [[String: Any]]
        return content?.first { $0["type"] as? String == "text" }?["text"] as? String ?? ""
    }

    private func isError(_ result: [String: Any]) -> Bool {
        result["isError"] as? Bool == true
    }

    private func jsonText(_ result: [String: Any]) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: Data(text(result).utf8)) as? [String: Any])
    }

    private func imageData(_ result: [String: Any]) -> Data? {
        let content = result["content"] as? [[String: Any]]
        let image = content?.first { $0["type"] as? String == "image" }
        guard let base64 = image?["data"] as? String else { return nil }
        return Data(base64Encoded: base64)
    }

    private func themeIDs(_ scratch: Scratch) throws -> [String] {
        let listed = scratch.tools.call("list_themes", [:])
        #expect(!isError(listed))
        let payload = try jsonText(listed)
        let themes = try #require(payload["themes"] as? [[String: Any]])
        return themes.compactMap { $0["id"] as? String }
    }

    // MARK: - Create and get

    @Test("create makes a sanitised theme in mine with notes and a preview, and a bad argument is refused")
    func createSanitisesAndBadArgumentsAreRefused() throws {
        let scratch = try scratch()
        defer { clean(scratch) }
        let builtInCount = OverlayThemeCatalog.builtIn.count
        #expect(try themeIDs(scratch).count == builtInCount)
        #expect(Set(try themeIDs(scratch)) == Set(OverlayThemeCatalog.builtIn.map(\.id)))

        let created = scratch.tools.call("create_theme", [
            "name": "Harbour Fog",
            "based_on": "zen",
            "style": ["accent": "#9FC6D8", "titleSize": 999, "effect": "evil", "bogus": 1],
            "apply": false,
        ])
        #expect(!isError(created), "\(text(created))")
        let payload = try jsonText(created)
        let id = try #require(payload["id"] as? String)
        #expect(id.hasPrefix("my-"))
        #expect(payload["name"] as? String == "Harbour Fog")
        #expect(payload["applied"] as? Bool == false)
        let notes = try #require(payload["notes"] as? [String])
        #expect(notes.contains("Ignored unknown setting 'bogus'."))
        #expect(notes.contains { $0.contains("titleSize") && $0.contains("Adjusted") })
        #expect(notes.contains { $0.contains("effect") && $0.contains("Adjusted") })
        let png = try #require(imageData(created))
        #expect(Array(png.prefix(8)) == [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        let bitmap = try #require(NSBitmapImageRep(data: png))
        #expect(bitmap.pixelsWide == 640)
        #expect(bitmap.pixelsHigh == 400)

        let info = scratch.tools.call("get_theme", ["id": id])
        #expect(!isError(info))
        let infoPayload = try jsonText(info)
        #expect(infoPayload["id"] as? String == id)
        #expect(infoPayload["tier"] as? String == "mine")
        let style = try #require(infoPayload["style"] as? [String: Any])
        #expect(style["accent"] as? String == "#9FC6D8")
        #expect(style["titleSize"] as? Int == 110)
        #expect(style["effect"] as? String == "none")
        #expect(style["bundledImage"] as? String == "zen")

        let count = try themeIDs(scratch).count
        let badShape = scratch.tools.call("create_theme", ["name": "Bad", "style": ["shape": "triangle"]])
        #expect(isError(badShape))
        #expect(text(badShape).contains("shape"))
        #expect(try themeIDs(scratch).count == count)

        let missingName = scratch.tools.call("create_theme", [:])
        #expect(isError(missingName))
        #expect(text(missingName) == "'name' is required.")

        let badStyle = scratch.tools.call("create_theme", ["name": "x", "style": "oops"])
        #expect(isError(badStyle))
        #expect(text(badStyle).contains("'style' must be an object"))

        let missingBase = scratch.tools.call("create_theme", ["name": "x", "based_on": "nope"])
        #expect(isError(missingBase))
        #expect(text(missingBase).contains("No theme with id nope."))

        let light = scratch.tools.call("create_theme", ["name": "Daylight", "style": ["text": "#1C1C1E"]])
        #expect(isError(light))
        #expect(text(light).contains("dark only"))
        #expect(try themeIDs(scratch).count == count)

        let unknown = scratch.tools.call("get_theme", ["id": "ghost"])
        #expect(isError(unknown))
        #expect(text(unknown).contains("No theme with id ghost"))

        let unknownTool = scratch.tools.call("not_a_tool", [:])
        #expect(isError(unknownTool))
        #expect(text(unknownTool) == "Unknown tool not_a_tool.")
    }

    // MARK: - Update and copy

    @Test("update changes a custom theme, copies a built-in to mine and never leaves a stray copy on refusal")
    func updateCopiesBuiltInsAndRefusesCleanly() throws {
        let scratch = try scratch()
        defer { clean(scratch) }

        let created = scratch.tools.call("create_theme", ["name": "Custom One", "based_on": "ink", "style": ["glow": 0.4]])
        let id = try #require(try jsonText(created)["id"] as? String)
        let updated = scratch.tools.call("update_theme", ["id": id, "name": "Custom Two", "style": ["glow": 0.9, "titleSize": 42]])
        #expect(!isError(updated), "\(text(updated))")
        let updatedPayload = try jsonText(updated)
        #expect(updatedPayload["id"] as? String == id)
        #expect(updatedPayload["name"] as? String == "Custom Two")
        #expect(updatedPayload["copied"] == nil)
        let updatedStyle = try #require(try jsonText(scratch.tools.call("get_theme", ["id": id]))["style"] as? [String: Any])
        #expect(updatedStyle["glow"] as? Double == 0.9)
        #expect(updatedStyle["titleSize"] as? Int == 42)

        let beforeCopyCount = try themeIDs(scratch).count
        let copied = scratch.tools.call("update_theme", ["id": "aurora", "style": ["titleSize": 40]])
        #expect(!isError(copied), "\(text(copied))")
        let copiedPayload = try jsonText(copied)
        let copyID = try #require(copiedPayload["id"] as? String)
        #expect(copyID.hasPrefix("my-") && copyID != "aurora")
        #expect(copiedPayload["name"] as? String == "Aurora (mine)")
        let copiedNote = try #require(copiedPayload["copied"] as? String)
        #expect(copiedNote.contains("Aurora is built in"))
        #expect(copiedNote.contains(copyID))
        #expect(try themeIDs(scratch).count == beforeCopyCount + 1)
        let copyStyle = try #require(try jsonText(scratch.tools.call("get_theme", ["id": copyID]))["style"] as? [String: Any])
        #expect(copyStyle["titleSize"] as? Int == 40)
        let builtInStyle = try #require(try jsonText(scratch.tools.call("get_theme", ["id": "aurora"]))["style"] as? [String: Any])
        #expect(builtInStyle["titleSize"] as? Int == 96)

        let namedCopy = scratch.tools.call("update_theme", ["id": "terminal", "name": "Terminal Mine", "style": ["glow": 0.2]])
        let namedPayload = try jsonText(namedCopy)
        let namedID = try #require(namedPayload["id"] as? String)
        #expect(namedPayload["name"] as? String == "Terminal Mine")
        #expect(namedPayload["copied"] is String)

        let countBeforeRefusal = try themeIDs(scratch).count
        let badHex = scratch.tools.call("update_theme", ["id": "nebula", "style": ["shape": "triangle"]])
        #expect(isError(badHex))
        #expect(text(badHex).contains("shape"))
        #expect(try themeIDs(scratch).count == countBeforeRefusal)

        let lightCustom = scratch.tools.call("update_theme", ["id": id, "style": ["text": "#101010"]])
        #expect(isError(lightCustom))
        #expect(text(lightCustom).contains("dark only"))
        let unchanged = try #require(try jsonText(scratch.tools.call("get_theme", ["id": id]))["style"] as? [String: Any])
        #expect(unchanged["glow"] as? Double == 0.9)
        #expect(unchanged["text"] as? String == "#F2F2F2")

        let missingID = scratch.tools.call("update_theme", [:])
        #expect(isError(missingID))
        #expect(text(missingID) == "'id' is required.")
        #expect(copiedPayload["id"] as? String == copyID)
        #expect(namedID.hasPrefix("my-"))
    }

    // MARK: - Apply and delete

    @Test("apply selects the default theme only and delete removes only the user's own themes")
    func applyAndDeleteRules() throws {
        let scratch = try scratch()
        defer { clean(scratch) }

        let created = scratch.tools.call("create_theme", ["name": "Apply Me", "style": ["glow": 0.3]])
        let id = try #require(try jsonText(created)["id"] as? String)
        let applied = scratch.tools.call("apply_theme", ["theme_id": id])
        #expect(!isError(applied))
        #expect(text(applied) == "Now using Apply Me for meetings.")
        #expect(OverlayThemeCatalog.selectedID(defaults: scratch.defaults) == id)
        let listed = try jsonText(scratch.tools.call("list_themes", [:]))
        #expect(listed["in_use"] as? String == id)
        let themes = try #require(listed["themes"] as? [[String: Any]])
        #expect(themes.first { $0["id"] as? String == id }?["in_use"] as? Bool == true)

        for scope in ["calendar", "morning", "afternoon", "evening"] {
            let refused = scratch.tools.call("apply_theme", ["theme_id": id, "scope": scope])
            #expect(isError(refused))
            #expect(text(refused).contains("not supported"))
            #expect(text(refused).contains("no calendar access"))
        }
        #expect(OverlayThemeCatalog.selectedID(defaults: scratch.defaults) == id)

        let unknownApply = scratch.tools.call("apply_theme", ["theme_id": "nope"])
        #expect(isError(unknownApply))
        #expect(text(unknownApply).contains("No theme with id nope"))

        let badScopeType = scratch.tools.call("apply_theme", ["theme_id": id, "scope": 4])
        #expect(isError(badScopeType))
        #expect(text(badScopeType) == "'scope' must be a string.")

        let builtInDelete = scratch.tools.call("delete_theme", ["id": "aurora"])
        #expect(isError(builtInDelete))
        #expect(text(builtInDelete) == "Only the user's own themes can be deleted.")

        let deleted = scratch.tools.call("delete_theme", ["id": id])
        #expect(!isError(deleted))
        #expect(text(deleted) == "Deleted Apply Me.")
        #expect(OverlayThemeCatalog.selectedID(defaults: scratch.defaults) == "midnight")
        #expect(!(try themeIDs(scratch).contains(id)))
        #expect(try jsonText(scratch.tools.call("list_themes", [:]))["in_use"] as? String == "midnight")

        let appliedOnCreate = scratch.tools.call("create_theme", ["name": "Applied One", "apply": true])
        let appliedPayload = try jsonText(appliedOnCreate)
        let appliedID = try #require(appliedPayload["id"] as? String)
        #expect(appliedPayload["applied"] as? Bool == true)
        #expect(OverlayThemeCatalog.selectedID(defaults: scratch.defaults) == appliedID)

        let unknownDelete = scratch.tools.call("delete_theme", ["id": "ghost"])
        #expect(isError(unknownDelete))
        #expect(text(unknownDelete).contains("No theme with id ghost"))
    }

    // MARK: - Preview and guard

    @Test("previews render only invented sample data and repeat the same picture")
    func previewsUseSampleDataOnly() throws {
        let scratch = try scratch()
        defer { clean(scratch) }
        let beforeSelection = OverlayThemeCatalog.selectedID(defaults: scratch.defaults)

        let first = scratch.tools.call("preview_theme", ["id": "midnight"])
        #expect(!isError(first), "\(text(first))")
        let message = text(first)
        #expect(message.contains("Preview of Midnight"))
        #expect(message.contains("Sample meeting"))
        #expect(message.contains("invented sample data only"))
        #expect(message.contains("No calendar or meeting data is read"))
        let firstPNG = try #require(imageData(first))
        #expect(Array(firstPNG.prefix(8)) == [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        let firstBitmap = try #require(NSBitmapImageRep(data: firstPNG))
        #expect(firstBitmap.pixelsWide == 640)
        #expect(firstBitmap.pixelsHigh == 400)

        let second = scratch.tools.call("preview_theme", ["id": "midnight"])
        #expect(imageData(second) == firstPNG)
        #expect(OverlayThemeCatalog.selectedID(defaults: scratch.defaults) == beforeSelection)

        let unknown = scratch.tools.call("preview_theme", ["id": "ghost"])
        #expect(isError(unknown))
        #expect(text(unknown).contains("No theme with id ghost"))
    }

    @Test("the source guard finds no live calendar, meeting or network code in the connector")
    func sourceGuardProvesNoLiveDataOrNetwork() throws {
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let connectorFolder = repo.appendingPathComponent("sources/transcriber-cli/connector")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: connectorFolder.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        #expect(paths == ["server.swift", "theme-store.swift", "tools.swift"])
        var combined = ""
        for path in paths {
            combined += try String(contentsOf: connectorFolder.appendingPathComponent(path), encoding: .utf8)
        }
        let forbidden = [
            "CalendarMonitor", "CalendarClient", "CalendarDirectory", "EKEventStore", "EventKit",
            "GoogleCalendar", "MicrosoftCalendar", "UnifiedCalendarEvent", "MeetingNowLogic",
            "MeetingNowCandidate", "MeetingRecord", "DictationStore", "transcriber.db", "TRANSCRIBER_DB_PATH",
            "URLSession", "NWConnection", "CFNetwork", "NSURLConnection", "WKWebView", "URLDownload",
            "getveil.online", "api/library", "api/mcp", ".dataTask", "http://", "https://",
        ]
        for token in forbidden {
            #expect(!combined.contains(token), "connector source names \(token)")
        }

        let previewPath = repo.appendingPathComponent("sources/native-app/overlay-theme-preview.swift")
        let previewSource = try String(contentsOf: previewPath, encoding: .utf8)
        #expect(previewSource.contains("public static let sampleTitle = \"Sample meeting\""))
        #expect(previewSource.contains("public static let sampleAttendees = [\"Alex Reed\", \"Jordan Lee\", \"Casey Morgan\"]"))
        #expect(previewSource.contains("static let fixedNow = Date(timeIntervalSinceReferenceDate:"))
        for token in [
            "CalendarMonitor", "CalendarClient", "CalendarDirectory", "EKEventStore", "EventKit",
            "GoogleCalendar", "MicrosoftCalendar", "transcriber.db", "TRANSCRIBER_DB_PATH", "URLSession",
            "NWConnection", "getveil.online", "api/library", "api/mcp", "String(contentsOf",
        ] {
            #expect(!previewSource.contains(token), "preview source names \(token)")
        }
    }

    // MARK: - Sync and format

    @Test("theme library sync defaults off and every tool makes no network call")
    func syncDefaultsOffAndMakesNoNetworkCall() throws {
        let spy = SpySyncTransport()
        let scratch = try scratch(transport: spy)
        defer { clean(scratch) }

        #expect(!ThemeLibrarySync(defaults: scratch.defaults).isEnabled)
        #expect(ThemeLibrarySync(defaults: scratch.defaults).state == .off)
        #expect(!scratch.store.sync.isEnabled)
        #expect(scratch.store.sync.state == .off)
        #expect(try jsonText(scratch.tools.call("list_themes", [:]))["sync"] as? String == "off")

        _ = scratch.tools.call("get_theme_format", [:])
        _ = scratch.tools.call("list_themes", [:])
        _ = scratch.tools.call("get_theme", ["id": "midnight"])
        _ = scratch.tools.call("preview_theme", ["id": "midnight"])
        let created = scratch.tools.call("create_theme", ["name": "Sync Test", "style": ["glow": 0.2]])
        let id = try #require(try jsonText(created)["id"] as? String)
        _ = scratch.tools.call("update_theme", ["id": id, "style": ["glow": 0.5]])
        _ = scratch.tools.call("apply_theme", ["theme_id": id])
        _ = scratch.tools.call("delete_theme", ["id": id])
        #expect(spy.calls == 0)
        #expect(scratch.store.sync.syncIfEnabled() == .off)
        #expect(spy.calls == 0)

        scratch.defaults.set(true, forKey: ThemeLibrarySync.enabledKey)
        let enabled = ConnectorThemeStore(defaults: scratch.defaults)
        #expect(enabled.sync.isEnabled)
        #expect(enabled.sync.state == .notConfigured)
        #expect(enabled.sync.syncIfEnabled() == .notConfigured)
        #expect(try jsonText(ConnectorTools(store: enabled).call("list_themes", [:]))["sync"] as? String == "notConfigured")
        #expect(spy.calls == 0)
    }

    @Test("the format guide names every style setting and every allowed engine value")
    func themeFormatCoversStyleSettings() throws {
        let format = ConnectorTools.themeFormat()
        let styleJSON = try #require(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(ThemeStyle())) as? [String: Any]
        )
        for key in styleJSON.keys {
            #expect(format.range(of: "\\b\(NSRegularExpression.escapedPattern(for: key))\\b", options: .regularExpression) != nil, "format misses \(key)")
        }
        for value in BackgroundKind.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses background \(value)")
        }
        for value in AnimatedKind.allCases where value != .custom {
            #expect(format.contains(value.rawValue), "format misses effect \(value.rawValue)")
        }
        for value in FontChoice.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses font \(value)")
        }
        for value in WeightChoice.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses weight \(value)")
        }
        for value in ButtonShape.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses shape \(value)")
        }
        for value in SecondaryLook.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses secondary \(value)")
        }
        for value in MenuSurface.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses menus \(value)")
        }
        for value in CardLook.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses card \(value)")
        }
        for value in EntranceStyle.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses entrance \(value)")
        }
        for value in ThemeLayout.allCases.map(\.rawValue) {
            #expect(format.contains(value), "format misses layout \(value)")
        }
        for value in OverlaySounds.chimes + OverlaySounds.system {
            #expect(format.contains(value), "format misses sound \(value)")
        }
        for range in ["0-360", "0-0.9", "0-0.8", "0-1", "36-110", "-3 to 12", "0.6-1.4", "0-60"] {
            #expect(format.contains(range), "format misses range \(range)")
        }
    }
}
