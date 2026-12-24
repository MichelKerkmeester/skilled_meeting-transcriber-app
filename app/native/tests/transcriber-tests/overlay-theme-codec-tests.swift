// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Theme Codec Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// The `.veiltheme` codec round-trips every built-in theme through a file and a link, refuses
/// bad input with a plain reason, cleans hostile values and keeps the user's library local.
@Suite("Overlay theme codec")
struct OverlayThemeCodecTests {
    private func failure(_ data: Data) -> ThemeSharing.Failure? {
        do {
            _ = try ThemeSharing.read(data)
            return nil
        } catch let failure as ThemeSharing.Failure {
            return failure
        } catch {
            return nil
        }
    }

    private func failure(_ url: URL) -> ThemeSharing.Failure? {
        do {
            _ = try ThemeSharing.read(link: url)
            return nil
        } catch let failure as ThemeSharing.Failure {
            return failure
        } catch {
            return nil
        }
    }

    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "overlay-theme-codec-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    @Test("every built-in theme round-trips through a veiltheme file and a veil link")
    func builtInThemesRoundTrip() throws {
        #expect(!OverlayThemeCatalog.builtIn.isEmpty)
        for theme in OverlayThemeCatalog.builtIn {
            let data = try #require(ThemeSharing.fileData(name: theme.name, style: theme.style), "missing file data")
            let back = try ThemeSharing.read(data)
            #expect(back.name == theme.name, "\(theme.id) file name")
            #expect(back.style == theme.style, "\(theme.id) file style")

            let url = try #require(ThemeSharing.link(name: theme.name, style: theme.style), "missing theme link")
            #expect(url.scheme == "veil")
            #expect(url.host == "theme")
            let fromLink = try ThemeSharing.read(link: url)
            #expect(fromLink.name == theme.name, "\(theme.id) link name")
            #expect(fromLink.style == theme.style, "\(theme.id) link style")
        }
    }

    @Test("bad files and links are refused with a reason")
    func badInputIsRefused() throws {
        let notJSON = Data("not json".utf8)
        #expect(failure(notJSON) == .unreadable)
        #expect(ThemeSharing.Failure.unreadable.errorDescription?.isEmpty == false)

        let newer = Data(#"{"format":2,"name":"x","style":{}}"#.utf8)
        #expect(failure(newer) == .newerVersion)
        #expect(ThemeSharing.Failure.newerVersion.errorDescription?.contains("newer") == true)

        let stringFormat = Data(#"{"format":"2","name":"x","style":{}}"#.utf8)
        #expect(failure(stringFormat) == .unreadable)

        let missingStyle = Data(#"{"format":1,"name":"x"}"#.utf8)
        #expect(failure(missingStyle) == .unreadable)

        let huge = Data(count: ThemeSharing.maxFileBytes + 1)
        #expect(failure(huge) == .tooBig)
        #expect(ThemeSharing.Failure.tooBig.errorDescription?.isEmpty == false)

        var light = ThemeStyle()
        light.text = "#1C1C1E"
        #expect(light.isLight)
        #expect(ThemeSharing.fileData(name: "Daylight", style: light) == nil)
        #expect(ThemeSharing.link(name: "Daylight", style: light) == nil)
        let lightFile = try JSONEncoder().encode(ThemeFile(name: "Daylight", style: light, image: nil))
        #expect(failure(lightFile) == .lightTheme)
        #expect(ThemeSharing.Failure.lightTheme.errorDescription?.contains("dark only") == true)

        #expect(failure(try #require(URL(string: "veil://theme?d=%%%")) ) == .unreadable)
        #expect(failure(try #require(URL(string: "https://example.com/theme?d=abc"))) == .unreadable)
        #expect(failure(try #require(URL(string: "veil://theme"))) == .unreadable)
        let longValue = String(repeating: "a", count: ThemeSharing.maxLinkBytes + 4)
        #expect(failure(try #require(URL(string: "veil://theme?d=\(longValue)"))) == .unreadable)
    }

    @Test("a hostile theme file is cleaned instead of trusted")
    func hostileValuesAreCleaned() throws {
        let hostile = #"{"name":"x","style":{"titleSize":9999,"dim":-4,"accent":"red","effect":"rm -rf","bundledImage":"../../etc","layout":"hologram","menus":"hologram","tracking":99,"buttonSize":9,"glow":7,"tintAmount":-2,"angle":720,"vignette":5,"cardOpacity":-1,"cardRadius":999}}"#
        let (name, style) = try ThemeSharing.read(Data(hostile.utf8))
        #expect(name == "x")
        #expect(style.titleSize == 110)
        #expect(style.dim == 0)
        #expect(style.accent == ThemeStyle().accent)
        #expect(style.effect == "none")
        #expect(style.bundledImage == nil)
        #expect(style.layout == nil)
        #expect(style.menus == nil)
        #expect(style.tracking == 12)
        #expect(style.buttonSize == 1.4)
        #expect(style.glow == 1)
        #expect(style.tintAmount == 0)
        #expect(style.angle == 360)
        #expect(style.vignette == 1)
        #expect(style.cardOpacity == 0)
        #expect(style.cardRadius == 60)
        #expect(!style.isLight)
    }

    @Test("unknown enum values fall back to defaults instead of failing the import")
    func unknownEnumValuesFallBack() throws {
        let unknown = #"{"name":"enum-fallback","style":{"background":"hologram","font":null,"countdownFont":"comic-sans","weight":"ultra","shape":"blob","secondary":"chrome","card":"frosted","entrance":"explode","layout":"hologram","menus":"hologram"}}"#
        let (name, style) = try ThemeSharing.read(Data(unknown.utf8))
        let defaults = ThemeStyle()
        #expect(name == "enum-fallback")
        #expect(style.background == defaults.background)
        #expect(style.font == defaults.font)
        #expect(style.countdownFont == defaults.countdownFont)
        #expect(style.weight == defaults.weight)
        #expect(style.shape == defaults.shape)
        #expect(style.secondary == defaults.secondary)
        #expect(style.card == defaults.card)
        #expect(style.entrance == defaults.entrance)
        #expect(style.layout == nil)
        #expect(style.menus == nil)
    }

    @Test("an oversized theme file is refused before it is read")
    func oversizedFileRefusedBeforeRead() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("theme-size-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("huge.veiltheme")
        try Data(repeating: 0x20, count: ThemeSharing.maxFileBytes + 1).write(to: url)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: url.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path) }
        let result = AppearanceThemesActions.importFile(at: url)
        guard case .failure(.tooBig) = result else {
            Issue.record("oversized file did not report tooBig")
            return
        }
    }

    @Test("each delete button names its theme for screen readers")
    func deleteButtonLabelsNameTheme() {
        #expect(AppearanceThemesActions.deleteButtonLabel(for: "Zephyr") == "Delete Zephyr")
        #expect(AppearanceThemesActions.deleteButtonLabel(for: "Aurora") != AppearanceThemesActions.deleteButtonLabel(for: "Zephyr"))
    }

    @Test("names truncate, missing names fall back and embedded pictures are tolerated")
    func namesAndImages() throws {
        let longName = String(repeating: "A", count: 80)
        let file = ThemeFile(format: 1, name: longName, style: ThemeStyle(), image: "not-a-picture")
        let data = try JSONEncoder().encode(file)
        let (name, style) = try ThemeSharing.read(data)
        #expect(name.count == 40)
        #expect(name == String(repeating: "A", count: 40))
        #expect(style == ThemeStyle().sanitised())

        let blankName = Data(#"{"format":1,"name":"   ","style":{}}"#.utf8)
        #expect(failure(blankName) == nil)
        #expect(try ThemeSharing.read(blankName).name == "Imported theme")

        let missingName = Data(#"{"style":{}}"#.utf8)
        #expect(try ThemeSharing.read(missingName).name == "Imported theme")
    }

    @Test("the user's theme library adds, renames, applies and deletes locally")
    func libraryLifecycle() throws {
        let (defaults, suite) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(OverlayThemeCatalog.customThemes(defaults: defaults).isEmpty)
        let style = ThemeStyle.designedPresets[0].style
        let first = try #require(OverlayThemeLibrary.add(name: "Test theme", style: style, defaults: defaults))
        #expect(first.hasPrefix("my-"))
        let added = OverlayThemeCatalog.named(first, defaults: defaults)
        #expect(added.tier == .custom)
        #expect(added.name == "Test theme")
        #expect(added.style == style.sanitised())

        let second = try #require(OverlayThemeLibrary.add(name: "Test theme", style: ThemeStyle(), defaults: defaults))
        #expect(OverlayThemeCatalog.named(second, defaults: defaults).name == "Test theme 2")

        #expect(AppearanceThemesActions.apply(first, defaults: defaults))
        #expect(OverlayThemeCatalog.selectedID(defaults: defaults) == first)
        #expect(OverlayThemeCatalog.selectedTheme(defaults: defaults).id == first)
        #expect(!AppearanceThemesActions.apply("missing-theme", defaults: defaults))
        #expect(OverlayThemeCatalog.selectedID(defaults: defaults) == first)

        OverlayThemeLibrary.update(first, style: nil, name: "Renamed", defaults: defaults)
        #expect(OverlayThemeCatalog.named(first, defaults: defaults).name == "Renamed")
        #expect(AppearanceThemesActions.themes(for: .custom, defaults: defaults).count == 2)

        OverlayThemeLibrary.delete(first, defaults: defaults)
        #expect(!OverlayThemeCatalog.customThemes(defaults: defaults).contains { $0.id == first })
        #expect(OverlayThemeCatalog.selectedID(defaults: defaults) == OverlayThemeCatalog.defaultThemeID)

        var light = ThemeStyle()
        light.text = "#1B1B1F"
        #expect(OverlayThemeLibrary.add(name: "Light", style: light, defaults: defaults) == nil)

        let data = try #require(ThemeSharing.fileData(name: "Zephyr", style: style))
        let result = AppearanceThemesActions.importTheme(data: data, defaults: defaults)
        switch result {
        case .success(let theme):
            #expect(theme.tier == .custom)
            #expect(theme.name == "Zephyr")
            #expect(OverlayThemeCatalog.selectedID(defaults: defaults) == theme.id)
            let exported = try #require(AppearanceThemesActions.exportTheme(theme))
            #expect(try ThemeSharing.read(exported).style == style.sanitised())
        case .failure(let failure):
            Issue.record("import failed: \(String(describing: failure))")
        }

        let bad = AppearanceThemesActions.importTheme(data: Data("nope".utf8), defaults: defaults)
        #expect(bad == .failure(.unreadable))
        let lightResult = AppearanceThemesActions.importTheme(data: try JSONEncoder().encode(ThemeFile(name: "Light", style: light, image: nil)),
                                                             defaults: defaults)
        #expect(lightResult == .failure(.lightTheme))
    }
}
