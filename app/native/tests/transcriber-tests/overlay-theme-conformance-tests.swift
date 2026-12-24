// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Theme Conformance Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import CoreText
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// Conformance for the ported theme engine: every chrome colour resolves through the role map
/// in `design-system/styles/mapping.md`, theme colours stay inside overlay artwork behind the
/// per-theme flag, the Appearance page lists and applies themes, and every bundled font face
/// sits beside its OFL licence text.
@MainActor
@Suite("Overlay theme conformance")
struct OverlayThemeConformanceTests {
    private static var appURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static var mappingURL: URL {
        appURL.appendingPathComponent("design-system/styles/mapping.md")
    }

    private static var sourcesURL: URL {
        appURL.appendingPathComponent("native/sources/native-app")
    }

    private static var fontsURL: URL {
        sourcesURL.appendingPathComponent("resources/fonts")
    }

    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "overlay-theme-conformance-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    // MARK: - Mapping readers

    private static func tableRows(startMarker: String, endMarker: String, in text: String) -> [[String]]? {
        let lines = text.components(separatedBy: "\n")
        guard let start = lines.firstIndex(where: { $0.contains(startMarker) }),
              let end = lines.firstIndex(where: { $0.contains(endMarker) }),
              start < end else { return nil }
        var rows: [[String]] = []
        var headerSeen = false
        for line in lines[(start + 1)..<end] {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            let parts = trimmed.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            let cells: [String] = parts.dropFirst().dropLast().map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            if cells.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0 == "-" || $0 == ":" } }) { continue }
            if !headerSeen { headerSeen = true; continue }
            rows.append(cells)
        }
        return rows
    }

    private static func clean(_ cell: String) -> String {
        var value = cell.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("`") { value.removeFirst() }
        if value.hasSuffix("`") { value.removeLast() }
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static let transcriberHexes: [String: Int] = [
        "TranscriberTheme.backgroundBase": TranscriberTheme.backgroundBaseHex,
        "TranscriberTheme.backgroundRaised": TranscriberTheme.backgroundRaisedHex,
        "TranscriberTheme.backgroundHover": TranscriberTheme.backgroundHoverHex,
        "TranscriberTheme.textPrimary": TranscriberTheme.textPrimaryHex,
        "TranscriberTheme.defaultAccent": TranscriberTheme.defaultAccentHex,
        "TranscriberTheme.onAccent": TranscriberTheme.onAccentHex,
        "TranscriberTheme.surfacePrimary": TranscriberTheme.surfacePrimaryHex,
    ]

    // MARK: - Tests

    @Test("every theme colour role resolves through the mapping table and chrome stays on design roles")
    func chromeResolvesThroughRoleMap() throws {
        let mapping = try String(contentsOf: Self.mappingURL, encoding: .utf8)
        let rows = try #require(Self.tableRows(startMarker: "<!-- theme-roles:start -->",
                                               endMarker: "<!-- theme-roles:end -->", in: mapping))
        #expect(rows.count == OverlayThemeColourRole.allCases.count)
        #expect(Set(rows.map { Self.clean($0[0]) }) == Set(OverlayThemeColourRole.allCases.map(\.rawValue)))

        var expectedByRole: [OverlayThemeColourRole: ThemeRGB] = [:]
        for row in rows {
            let roleName = Self.clean(row[0])
            let chromeRole = Self.clean(row[1])
            let artworkRole = row[2]
            guard let role = OverlayThemeColourRole(rawValue: roleName) else {
                Issue.record("unknown theme colour role \(roleName)")
                continue
            }
            let roleSuffix = try #require(OverlayThemeChrome.designRoleNames[role])
            #expect(chromeRole == "TranscriberTheme.\(roleSuffix)")
            let hex = try #require(Self.transcriberHexes[chromeRole], "no TranscriberTheme value for \(chromeRole)")
            let expected = ThemeRGB(hexInt: hex)
            #expect(OverlayThemeChrome.designSystem.rgb(for: role) == expected)
            #expect(OverlayThemeChrome.designSystem.color(for: role) != Color.clear)
            #expect(!artworkRole.isEmpty)
            #expect(!chromeRole.lowercased().contains("theme "))
            expectedByRole[role] = expected
        }
        #expect(expectedByRole.count == OverlayThemeColourRole.allCases.count)

        let builtIns = OverlayThemeCatalog.builtIn
        #expect(!builtIns.isEmpty)
        for theme in builtIns + [ThemeStyle().theme(id: "sample", name: "Sample", tier: .custom)] {
            #expect(theme.flags.chromeOnDesignTokens)
            #expect(theme.chrome == OverlayThemeChrome.designSystem)
            for role in OverlayThemeColourRole.allCases {
                #expect(theme.chrome.rgb(for: role) == expectedByRole[role], "\(theme.id) \(role.rawValue)")
            }
            #expect(!theme.isLight, "\(theme.id) is a light theme")
            #expect(theme.style.isLight == false, "\(theme.id) style is light")
        }
    }

    @Test("overlay artwork uses theme colours only behind the per-theme flag")
    func artworkFollowsTheFlag() throws {
        let (defaults, suite) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let aurora = OverlayThemeCatalog.named("aurora", defaults: defaults)
        #expect(aurora.flags.chromeOnDesignTokens)
        #expect(aurora.flags.artworkUsesThemeColours)
        #expect(aurora.artwork.rgb(for: .accent) == ThemeRGB(hex: "#73FFC7"))
        #expect(aurora.artwork.rgb(for: .background) == ThemeRGB(hex: "#050812"))
        #expect(aurora.chrome.rgb(for: .accent) == ThemeRGB(hexInt: TranscriberTheme.defaultAccentHex))
        #expect(aurora.chrome.rgb(for: .background) == ThemeRGB(hexInt: TranscriberTheme.backgroundBaseHex))

        let noThemeColours = aurora.withFlags(OverlayThemeFlags(artworkUsesThemeColours: false))
        #expect(noThemeColours.flags.chromeOnDesignTokens)
        #expect(!noThemeColours.flags.artworkUsesThemeColours)
        for role in OverlayThemeColourRole.allCases {
            #expect(noThemeColours.artwork.rgb(for: role) == noThemeColours.chrome.rgb(for: role))
        }
        let defaultFlags = OverlayThemeFlags()
        #expect(defaultFlags.chromeOnDesignTokens)
        #expect(defaultFlags.artworkUsesThemeColours)
    }

    @Test("chrome views read no theme colour outside the artwork thumbnail")
    func chromeViewsStayedOnDesignTokens() throws {
        let appearance = try String(contentsOf: Self.sourcesURL.appendingPathComponent("appearance-view.swift"), encoding: .utf8)
        let thumbnailStart = try #require(appearance.range(of: "struct AppearanceThemeThumbnail"))
        let chromeBeforeThumbnail = String(appearance[..<thumbnailStart.lowerBound])
        for token in ["theme.style", "theme.artwork", "artwork.color", "OverlayThemeArtwork", "ThemeRGB"] {
            #expect(!chromeBeforeThumbnail.contains(token), "chrome references \(token)")
        }
        let thumbnail = String(appearance[thumbnailStart.lowerBound...])
        #expect(thumbnail.contains("theme.artwork"))
        #expect(thumbnail.contains("artwork.color(for:"))

        let settings = try String(contentsOf: Self.sourcesURL.appendingPathComponent("settings-view.swift"), encoding: .utf8)
        #expect(settings.contains("AppearanceThemesView()"))
        #expect(!settings.contains("theme.artwork"))
        #expect(!settings.contains("OverlayTheme"))
        #expect(!settings.contains("AppearanceThemeThumbnail"))
    }

    @Test("the Appearance page lists every built-in theme, applies one and renders")
    func appearancePageListsAndApplies() throws {
        let (defaults, suite) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let designed = AppearanceThemesActions.themes(for: .designed, defaults: defaults)
        let minimal = AppearanceThemesActions.themes(for: .minimal, defaults: defaults)
        #expect(designed.count == ThemeStyle.designedPresets.count)
        #expect(designed.map(\.id) == ThemeStyle.designedPresets.map(\.id))
        #expect(minimal.map(\.id) == ["midnight", "ink", "dusk"])
        #expect(designed.allSatisfy { $0.tier == .designed })
        #expect(minimal.allSatisfy { $0.tier == .minimal })
        #expect(AppearanceThemesActions.themes(for: .custom, defaults: defaults).isEmpty)
        #expect(Set((designed + minimal).map(\.id)).count == designed.count + minimal.count)

        #expect(AppearanceThemesActions.apply("aurora", defaults: defaults))
        #expect(OverlayThemeCatalog.selectedID(defaults: defaults) == "aurora")
        #expect(OverlayThemeCatalog.selectedTheme(defaults: defaults).name == "Aurora")
        #expect(!AppearanceThemesActions.apply("not-a-theme", defaults: defaults))
        #expect(OverlayThemeCatalog.selectedID(defaults: defaults) == "aurora")

        let page = AppearanceThemesView(defaults: defaults).frame(width: 780)
        let renderer = ImageRenderer(content: page)
        renderer.scale = 1
        #expect(renderer.cgImage != nil)

        for theme in OverlayThemeCatalog.builtIn {
            let thumbnail = AppearanceThemeThumbnail(theme: theme)
                .frame(width: 150, height: 84)
            let thumbnailRenderer = ImageRenderer(content: thumbnail)
            thumbnailRenderer.scale = 1
            #expect(thumbnailRenderer.cgImage != nil, "\(theme.id) thumbnail drew nothing")
            print("OVERLAY-THEME-RENDER \(theme.id) \(theme.name) \(theme.tier.rawValue)")
        }
    }

    @Test("every bundled font file sits beside its OFL text and every face resolves")
    func bundledFontsAndLicences() throws {
        let expectedLicence: [String: String] = [
            "Fraunces.ttf": "OFL-Fraunces.txt",
            "InstrumentSerif.ttf": "OFL-InstrumentSerif.txt",
            "JetBrainsMono.ttf": "OFL-JetBrainsMono.txt",
            "Outfit.ttf": "OFL-Outfit.txt",
            "SpaceGrotesk.ttf": "OFL-SpaceGrotesk.txt",
            "VT323.ttf": "OFL-VT323.txt",
        ]
        let files = try FileManager.default.contentsOfDirectory(atPath: Self.fontsURL.path)
        let fonts = files.filter { $0.hasSuffix(".ttf") }.sorted()
        #expect(fonts.count == 12)
        let licenceFiles = files.filter { $0.hasPrefix("OFL") && $0.hasSuffix(".txt") }.sorted()
        #expect(licenceFiles.count == 7)
        for font in fonts {
            let licence = font.hasPrefix("Inter-") ? "OFL.txt" : try #require(expectedLicence[font], "no licence mapping for \(font)")
            let path = Self.fontsURL.appendingPathComponent(licence)
            #expect(FileManager.default.fileExists(atPath: path.path), "\(font) has no licence text")
            let text = try String(contentsOf: path, encoding: .utf8)
            #expect(text.contains("SIL OPEN FONT LICENSE"), "\(licence) is not an OFL text")
            #expect(text.contains("Version 1.1"))
        }
        for licence in licenceFiles where licence != "OFL.txt" {
            let family = licence.replacingOccurrences(of: "OFL-", with: "").replacingOccurrences(of: ".txt", with: "")
            #expect(fonts.contains("\(family).ttf"), "\(licence) has no font beside it")
        }

        ThemeFonts.registerIfNeeded()
        #expect(ThemeFonts.bundledFamilies.count == 6)
        for family in ThemeFonts.bundledFamilies {
            let font = CTFontCreateWithName(family as CFString, 12, nil)
            let resolved = CTFontCopyFamilyName(font) as String
            #expect(resolved == family, "\(family) resolved to \(resolved)")
        }
        let bundledChoices = FontChoice.allCases.filter(\.isBundled)
        #expect(Set(bundledChoices.compactMap(\.face)) == Set(ThemeFonts.bundledFamilies))

        var usedFamilies = Set<String>()
        for theme in OverlayThemeCatalog.builtIn {
            for choice in [theme.style.font, theme.style.countdownFont] where choice.isBundled {
                if let face = choice.face { usedFamilies.insert(face) }
            }
        }
        #expect(usedFamilies == Set(ThemeFonts.bundledFamilies))
    }

    @Test("the theme model keeps the tiers, layouts and the dark-only default")
    func themeModelShape() throws {
        let (defaults, suite) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(ThemeTier.allCases == [.designed, .minimal, .custom])
        #expect(ThemeTier.allCases.map(\.label) == ["Designed", "Minimal", "Mine"])
        #expect(ThemeLayout.allCases.count == 13)
        #expect(ThemeLayout.allCases.allSatisfy { !$0.label.isEmpty })
        #expect(AnimatedKind.allCases.count == 11)
        #expect(FontChoice.allCases.count == 13)

        #expect(OverlayThemeCatalog.designed.count == 10)
        #expect(OverlayThemeCatalog.minimal.count == 3)
        let ids = OverlayThemeCatalog.builtIn.map(\.id)
        #expect(Set(ids).count == ids.count)
        for excluded in ["paper", "inkwash", "daylight"] {
            #expect(!ids.contains(excluded))
        }
        for theme in OverlayThemeCatalog.builtIn {
            #expect(!theme.styleKey.isEmpty)
            let rgb = try #require(ThemeRGB(hex: theme.style.text))
            #expect(rgb.luminance >= 0.5, "\(theme.id) has dark text on a light ground")
        }

        #expect(OverlayThemeCatalog.selectedID(defaults: defaults) == "midnight")
        let fallback = OverlayThemeCatalog.named("missing-theme", defaults: defaults)
        #expect(fallback.id == "midnight")
        #expect(fallback.tier == .minimal)
        #expect(!OverlayThemeCatalog.setSelected("missing-theme", defaults: defaults))
        #expect(OverlayThemeCatalog.setSelected("aurora", defaults: defaults))
        #expect(OverlayThemeCatalog.selectedTheme(defaults: defaults).id == "aurora")

        let lenient = try #require(ThemeStyle.lenient(["layout": "hologram", "leading": true, "accent": "#FF0000"]))
        #expect(lenient.layout == nil)
        #expect(lenient.leading)
        #expect(lenient.accent == "#FF0000")
        let old = try #require(ThemeStyle.lenient(["layout": "sky", "leading": true]))
        #expect(old.layout == .sky && old.leading)
        let unknownBackground = try #require(ThemeStyle.lenient(["background": "neon"]))
        #expect(unknownBackground == ThemeStyle().sanitised())

        let decoded = OverlayThemeLibrary.decode(Data(##"[{"id":"my-a","name":"One","style":{}},{"id":"my-b","name":"Light","style":{"text":"#1B1B1F"}},{"id":"my-c","name":"Unknown","style":{"background":"neon"}}]"##.utf8))
        #expect(decoded.map(\.id) == ["my-a", "my-c"])
        #expect(decoded.first?.style == ThemeStyle().sanitised())
        #expect(decoded.last?.style == ThemeStyle().sanitised())
    }
}
