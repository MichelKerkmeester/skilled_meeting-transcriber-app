// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Neutral Accent Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

// The accent picker once saved one of six preset hexes, or the legacy adaptive value, under
// one key. Each fixture is written the way an installed build from that era left it behind.
private let savedAccentHexes = ["2563eb", "ef4444", "f59e0b", "10b981", "8b5cf6", "ec4899", "1e1e2e"]

private func accentConfigFixture(_ hex: String) -> String {
    """
    {
      "recording_color_hex": "\(hex)",
      "user_name": "Ada Lovelace",
      "sound_enabled": false
    }
    """
}

// Neither setting says anything about color, and both differ from their defaults, so the
// values prove an old file keeps everything the person actually chose.
private let preservedUserName = "Ada Lovelace"
private let preservedSoundEnabled = false

// A build without the picker must never write the key again: a future build would read it
// back as an accent the person can no longer see or change.
private let removedAccentKey = "recording_color_hex"

@MainActor
@Suite("TranscriberNeutralAccent", .serialized)
struct TranscriberNeutralAccentTests {

    @Test("a config that names an accent preset loads and writes back without the accent key",
          arguments: savedAccentHexes)
    func savedPresetLoadsAndWritesBackWithoutAccentKey(_ hex: String) throws {
        let config = try JSONDecoder().decode(AppConfig.self, from: Data(accentConfigFixture(hex).utf8))
        #expect(config.userName == preservedUserName)
        #expect(config.soundEnabled == preservedSoundEnabled)
        let written = try jsonObject(config)
        #expect(written[removedAccentKey] == nil, "\(hex) is still written back")
    }

    @Test("an old config file with a preset loads through the config store and saves without it")
    func savedPresetFileLoadsThroughTheConfigStore() throws {
        let supportDirectory = try scratchDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        try Data(accentConfigFixture("ec4899").utf8).write(to: configStore.configPath())

        let loaded = configStore.load()
        #expect(loaded.userName == preservedUserName)
        #expect(loaded.soundEnabled == preservedSoundEnabled)
        #expect(configStore.save(loaded))
        let data = try Data(contentsOf: configStore.configPath())
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json[removedAccentKey] == nil, "the accent key survived a save")
    }

    @Test("no setting offers an accent color, and applying one changes nothing")
    func noAccentSetting() async throws {
        let supportDirectory = try scratchDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let (controller, configStore) = try makeController(supportDirectory: supportDirectory)

        #expect(!controller.settingsDefinitions().contains { $0.id == "accent_color" })
        for hex in savedAccentHexes {
            // The setting is gone, so this throws; either way nothing may write the key back.
            _ = try? await controller.applySetting("accent_color", value: hex)
            #expect(try jsonObject(controller.config)[removedAccentKey] == nil)
            #expect(try jsonObject(configStore.load())[removedAccentKey] == nil)
        }
    }

    @Test("the accent is Raycast's neutral Mist fill with an Iron label")
    func accentIsNeutral() {
        let values = TranscriberTheme.accentPalette.values
        #expect(values.fill == 0xE6E6E6)
        #expect(values.onFill == 0x454647)
        #expect(TranscriberContrast.ratio(values.onFill, values.fill) >= 4.5)
        for opacity in [TranscriberTheme.accentShadeHover, TranscriberTheme.accentShadePressed] {
            let shaded = TranscriberContrast.composite(values.stateShade, opacity: opacity, over: values.fill)
            #expect(TranscriberContrast.ratio(values.onFill, shaded) >= 4.5, "label on a shaded fill at \(opacity)")
        }
        // Selection, links, focus and filled buttons are all drawn from these, so each must be gray.
        for (role, hex) in [("fill", values.fill), ("text", values.text),
                            ("join", TranscriberTheme.joinActionHex), ("join menu", TranscriberTheme.joinActionSecondaryHex)] {
            #expect(Self.isAchromatic(hex), "\(role) \(String(format: "%06X", hex)) carries a hue")
        }
    }

    @Test("a switch that is on takes the success green, and off keeps its grays")
    func toggleAccentIsSuccessGreen() {
        #expect(TranscriberTheme.toggleAccentHex == TranscriberTheme.successHex)
        #expect(TranscriberSwitchStyle.trackOnHex == TranscriberTheme.successHex)
        #expect(TranscriberSwitchStyle.trackOffHex == TranscriberTheme.listBorderHex)
        #expect(TranscriberSwitchStyle.knobHex(isOn: true, size: .automatic) == 0xFFFFFF)
        #expect(TranscriberSwitchStyle.knobHex(isOn: false, size: .automatic) == 0xFFFFFF)
        #expect(TranscriberSwitchStyle.knobHex(isOn: true, size: .compact) == 0xFFFFFF)
        #expect(TranscriberSwitchStyle.knobHex(isOn: false, size: .compact) == 0x9C9C9D)
        for hex in [TranscriberSwitchStyle.trackOffHex, TranscriberSwitchStyle.compactKnobOffHex] {
            #expect(Self.isAchromatic(hex), "the off state \(String(format: "%06X", hex)) carries a hue")
        }
    }

    @Test("a switch that is on reads against every surface, the off track and its white knob")
    func toggleAccentReads() {
        let on = TranscriberTheme.toggleAccentHex
        for surface in TranscriberTheme.textSurfaceHexes() {
            #expect(TranscriberContrast.ratio(on, surface) >= 3, "switch on \(String(format: "%06X", surface))")
        }
        #expect(TranscriberContrast.ratio(on, TranscriberSwitchStyle.trackOffHex) >= 3, "on and off tracks read as one")
        // White on Success Green measures 1.86:1, close to the 2.0:1 of the system's own green
        // switch. The knob keeps a hairline of shade, and its side and the track hue carry the state.
        #expect(TranscriberContrast.ratio(TranscriberSwitchStyle.knobHex, on) >= 1.8, "the knob disappears into the track")
        for size in [TranscriberSwitchStyle.Size.automatic, .compact] {
            let knob = TranscriberSwitchStyle.knobHex(isOn: false, size: size)
            #expect(TranscriberContrast.ratio(knob, TranscriberSwitchStyle.trackOffHex) >= 3, "the off knob disappears into the off track")
        }
    }

    @Test("switch sizes follow the control size, and the form switch is Raycast's 30 by 18")
    func switchMetrics() {
        let mini = TranscriberSwitchStyle.metrics(size: .automatic, controlSize: .mini)
        #expect(mini.width == 30 && mini.height == 18)
        let small = TranscriberSwitchStyle.metrics(size: .automatic, controlSize: .small)
        let regular = TranscriberSwitchStyle.metrics(size: .automatic, controlSize: .regular)
        #expect(mini.width < small.width && small.width < regular.width)
        let compact = TranscriberSwitchStyle.metrics(size: .compact, controlSize: .regular)
        #expect(compact.width == 26 && compact.height == 15)
        for m in [mini, small, regular, compact] {
            #expect(m.knob < m.height && m.inset > 0, "the knob leaves no track around it")
        }
    }

    @Test("every switch in the app goes through the shared switch style")
    func everySwitchUsesSharedStyle() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        let files = try FileManager.default.subpathsOfDirectory(atPath: sources.path)
            .filter { $0.hasSuffix(".swift") && !$0.hasPrefix("design-system/") }
            .map { sources.appendingPathComponent($0) }
        #expect(!files.isEmpty)
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            for banned in [".toggleStyle(.switch)", "SwitchToggleStyle", "TranscriberTheme.toggleAccent"] {
                #expect(!text.contains(banned), "\(file.lastPathComponent) uses \(banned) instead of .transcriberSwitch")
            }
        }
    }

    // MARK: - Helpers

    private static func isAchromatic(_ hex: Int) -> Bool {
        let r = (hex >> 16) & 0xFF, g = (hex >> 8) & 0xFF, b = hex & 0xFF
        return max(r, g, b) - min(r, g, b) <= 2
    }

    private func scratchDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-neutral-accent-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Builds a controller against a scratch database, the same wiring the app uses.
    private func makeController(supportDirectory: URL) throws -> (TranscriberController, ConfigStore) {
        _ = NSApplication.shared
        let dictationStore = DictationStore(databaseURL: supportDirectory.appendingPathComponent("transcriber.db"))
        try dictationStore.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: supportDirectory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: dictationStore,
            configStore: configStore
        )
        return (controller, configStore)
    }

    private func jsonObject(_ config: AppConfig) throws -> [String: Any] {
        let data = try JSONEncoder().encode(config)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}
