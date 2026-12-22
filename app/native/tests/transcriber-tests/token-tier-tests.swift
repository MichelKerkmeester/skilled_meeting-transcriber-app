// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Token Tier Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// The primitive tier holds the raw values and the semantic tier names what each one means.
/// These checks prove a semantic role reads a palette primitive instead of carrying a number of
/// its own, so a future role cannot reintroduce a raw value outside `TranscriberPalette`.
@MainActor
@Suite("TranscriberTokenTiers", .serialized)
struct TranscriberTokenTierTests {
    /// Every semantic hex alias with the primitive it must read.
    private static let hexRoles: [(role: String, hex: Int, primitive: Int)] = [
        ("backgroundDeepHex", TranscriberTheme.backgroundDeepHex, TranscriberPalette.warmVoidHex),
        ("backgroundBaseHex", TranscriberTheme.backgroundBaseHex, TranscriberPalette.warmInkHex),
        ("backgroundRaisedHex", TranscriberTheme.backgroundRaisedHex, TranscriberPalette.warmObsidianHex),
        ("backgroundHoverHex", TranscriberTheme.backgroundHoverHex, TranscriberPalette.warmHoverHex),
        ("surfacePrimaryHex", TranscriberTheme.surfacePrimaryHex, TranscriberPalette.warmGraphiteHex),
        ("surfaceSelectedHex", TranscriberTheme.surfaceSelectedHex, TranscriberPalette.warmSelectedHex),
        ("listHairlineHex", TranscriberTheme.listHairlineHex, TranscriberPalette.warmListHairlineHex),
        ("listBorderHex", TranscriberTheme.listBorderHex, TranscriberPalette.slateHex),
        ("listIronHex", TranscriberTheme.listIronHex, TranscriberPalette.ironHex),
        ("listAshHex", TranscriberTheme.listAshHex, TranscriberPalette.ashHex),
        ("textPrimaryHex", TranscriberTheme.textPrimaryHex, TranscriberPalette.whiteHex),
        ("textSecondaryHex", TranscriberTheme.textSecondaryHex, TranscriberPalette.textSecondaryHex),
        ("textTertiaryHex", TranscriberTheme.textTertiaryHex, TranscriberPalette.liftedSmokeHex),
        ("defaultAccentHex", TranscriberTheme.defaultAccentHex, TranscriberPalette.mistHex),
        ("onAccentHex", TranscriberTheme.onAccentHex, TranscriberPalette.ironHex),
        ("toggleAccentHex", TranscriberTheme.toggleAccentHex, TranscriberPalette.successGreenHex),
        ("joinActionHex", TranscriberTheme.joinActionHex, TranscriberPalette.mistHex),
        ("joinActionSecondaryHex", TranscriberTheme.joinActionSecondaryHex, TranscriberPalette.joinSecondaryHex),
        ("recordingHex", TranscriberTheme.recordingHex, TranscriberPalette.coralHex),
        ("recordingFillHex", TranscriberTheme.recordingFillHex, TranscriberPalette.coralHex),
        ("successHex", TranscriberTheme.successHex, TranscriberPalette.successGreenHex),
        ("successTextHex", TranscriberTheme.successTextHex, TranscriberPalette.successGreenHex),
        ("infoHex", TranscriberTheme.infoHex, TranscriberPalette.infoBlueHex),
        ("warningTextHex", TranscriberTheme.warningTextHex, TranscriberPalette.amberHex),
        ("destructiveTextHex", TranscriberTheme.destructiveTextHex, TranscriberPalette.coralHex),
        ("darkInkHex", TranscriberTheme.darkInkHex, TranscriberPalette.voidBlackHex),
    ]

    /// The semantic colors a screen reads, so each one has to resolve to a palette value.
    private static var colorRoles: [(role: String, color: Color)] {
        [
            ("backgroundDeep", TranscriberTheme.backgroundDeep),
            ("backgroundBase", TranscriberTheme.backgroundBase),
            ("backgroundRaised", TranscriberTheme.backgroundRaised),
            ("backgroundHover", TranscriberTheme.backgroundHover),
            ("surfacePrimary", TranscriberTheme.surfacePrimary),
            ("surfaceSelected", TranscriberTheme.surfaceSelected),
            ("surfaceBorder", TranscriberTheme.surfaceBorder),
            ("borderStrong", TranscriberTheme.borderStrong),
            ("listHairline", TranscriberTheme.listHairline),
            ("listBorder", TranscriberTheme.listBorder),
            ("listIron", TranscriberTheme.listIron),
            ("listAsh", TranscriberTheme.listAsh),
            ("textPrimary", TranscriberTheme.textPrimary),
            ("textSecondary", TranscriberTheme.textSecondary),
            ("textTertiary", TranscriberTheme.textTertiary),
            ("textPlaceholder", TranscriberTheme.textPlaceholder),
            ("accent", TranscriberTheme.accent),
            ("accentText", TranscriberTheme.accentText),
            ("accentSubtle", TranscriberTheme.accentSubtle),
            ("onAccent", TranscriberTheme.onAccent),
            ("toggleAccent", TranscriberTheme.toggleAccent),
            ("searchHighlight", TranscriberTheme.searchHighlight),
            ("chatScrim", TranscriberTheme.chatScrim),
            ("chartGrid", TranscriberTheme.chartGrid),
            ("chartAxisLabel", TranscriberTheme.chartAxisLabel),
            ("chartCrosshair", TranscriberTheme.chartCrosshair),
            ("chartSeries", TranscriberTheme.chartSeries),
            ("chartSequential1", TranscriberTheme.chartSequential1),
            ("chartSequential2", TranscriberTheme.chartSequential2),
            ("chartSequential3", TranscriberTheme.chartSequential3),
            ("chartSequential4", TranscriberTheme.chartSequential4),
            ("chartSequential5", TranscriberTheme.chartSequential5),
            ("warningBorder", TranscriberTheme.warningBorder),
            ("joinAction", TranscriberTheme.joinAction),
            ("joinActionSecondary", TranscriberTheme.joinActionSecondary),
            ("recording", TranscriberTheme.recording),
            ("recordingFill", TranscriberTheme.recordingFill),
            ("onRecordingFill", TranscriberTheme.onRecordingFill),
            ("transcribing", TranscriberTheme.transcribing),
            ("success", TranscriberTheme.success),
            ("onSuccess", TranscriberTheme.onSuccess),
            ("info", TranscriberTheme.info),
            ("destructiveText", TranscriberTheme.destructiveText),
            ("successText", TranscriberTheme.successText),
            ("warningText", TranscriberTheme.warningText),
        ]
    }

    @Test("every semantic hex role names a palette primitive")
    func everyHexRoleNamesAPrimitive() {
        for role in Self.hexRoles {
            #expect(role.hex == role.primitive,
                    "\(role.role) is \(Self.hex(role.hex)), not the primitive \(Self.hex(role.primitive))")
            #expect(TranscriberPalette.allHexes.contains(role.hex),
                    "\(role.role) is \(Self.hex(role.hex)), which no primitive names")
        }
    }

    @Test("every semantic color role resolves to a palette primitive")
    func everyColorRoleResolvesToAPrimitive() throws {
        let appearance = try #require(NSAppearance(named: .darkAqua))
        for role in Self.colorRoles {
            let rgb = Self.resolveRGB(role.color, in: appearance)
            #expect(TranscriberPalette.allHexes.contains(rgb),
                    "\(role.role) resolves \(Self.hex(rgb)), which no primitive names")
        }
    }

    @Test("the new semantic roles name the sizes the audit found")
    func newRolesNameTheAuditSizes() {
        let fixed = TranscriberMetrics.fixed
        #expect(fixed.controlHeight == 28)
        #expect(fixed.compactControlHeight == 22)
        #expect(fixed.hairline == 1)
        #expect(fixed.glyphSmall == 14)
        #expect(fixed.glyphMedium == 16)
        #expect(fixed.glyphLarge == 20)
        #expect(fixed.glyphDisplay == 32)
        #expect(TranscriberTheme.fixed.controlHeight == 28)
        _ = TranscriberTheme.paneTitle()
        #expect(Set(TranscriberPalette.allHexes).count == TranscriberPalette.allHexes.count,
                "a primitive value is listed twice")
    }

    private static func resolveRGB(_ color: Color, in appearance: NSAppearance) -> Int {
        var rgb = 0
        appearance.performAsCurrentDrawingAppearance {
            guard let resolved = NSColor(color).usingColorSpace(.sRGB) else { return }
            func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
            rgb = (channel(resolved.redComponent) << 16)
                | (channel(resolved.greenComponent) << 8)
                | channel(resolved.blueComponent)
        }
        return rgb
    }

    private static func hex(_ rgb: Int) -> String {
        String(format: "#%06X", rgb & 0xFFFFFF)
    }
}
