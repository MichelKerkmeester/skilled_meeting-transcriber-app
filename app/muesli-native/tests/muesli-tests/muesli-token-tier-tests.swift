// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Token Tier Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import MuesliNativeApp

/// The primitive tier holds the raw values and the semantic tier names what each one means.
/// These checks prove a semantic role reads a palette primitive instead of carrying a number of
/// its own, so a future role cannot reintroduce a raw value outside `MuesliPalette`.
@MainActor
@Suite("MuesliTokenTiers", .serialized)
struct MuesliTokenTierTests {
    /// Every semantic hex alias with the primitive it must read.
    private static let hexRoles: [(role: String, hex: Int, primitive: Int)] = [
        ("backgroundDeepHex", MuesliTheme.backgroundDeepHex, MuesliPalette.warmVoidHex),
        ("backgroundBaseHex", MuesliTheme.backgroundBaseHex, MuesliPalette.warmInkHex),
        ("backgroundRaisedHex", MuesliTheme.backgroundRaisedHex, MuesliPalette.warmObsidianHex),
        ("backgroundHoverHex", MuesliTheme.backgroundHoverHex, MuesliPalette.warmHoverHex),
        ("surfacePrimaryHex", MuesliTheme.surfacePrimaryHex, MuesliPalette.warmGraphiteHex),
        ("surfaceSelectedHex", MuesliTheme.surfaceSelectedHex, MuesliPalette.warmSelectedHex),
        ("listHairlineHex", MuesliTheme.listHairlineHex, MuesliPalette.warmListHairlineHex),
        ("listBorderHex", MuesliTheme.listBorderHex, MuesliPalette.slateHex),
        ("listIronHex", MuesliTheme.listIronHex, MuesliPalette.ironHex),
        ("listAshHex", MuesliTheme.listAshHex, MuesliPalette.ashHex),
        ("textPrimaryHex", MuesliTheme.textPrimaryHex, MuesliPalette.whiteHex),
        ("textSecondaryHex", MuesliTheme.textSecondaryHex, MuesliPalette.textSecondaryHex),
        ("textTertiaryHex", MuesliTheme.textTertiaryHex, MuesliPalette.liftedSmokeHex),
        ("defaultAccentHex", MuesliTheme.defaultAccentHex, MuesliPalette.mistHex),
        ("onAccentHex", MuesliTheme.onAccentHex, MuesliPalette.ironHex),
        ("toggleAccentHex", MuesliTheme.toggleAccentHex, MuesliPalette.successGreenHex),
        ("joinActionHex", MuesliTheme.joinActionHex, MuesliPalette.mistHex),
        ("joinActionSecondaryHex", MuesliTheme.joinActionSecondaryHex, MuesliPalette.joinSecondaryHex),
        ("recordingHex", MuesliTheme.recordingHex, MuesliPalette.coralHex),
        ("recordingFillHex", MuesliTheme.recordingFillHex, MuesliPalette.coralHex),
        ("successHex", MuesliTheme.successHex, MuesliPalette.successGreenHex),
        ("successTextHex", MuesliTheme.successTextHex, MuesliPalette.successGreenHex),
        ("infoHex", MuesliTheme.infoHex, MuesliPalette.infoBlueHex),
        ("warningTextHex", MuesliTheme.warningTextHex, MuesliPalette.amberHex),
        ("destructiveTextHex", MuesliTheme.destructiveTextHex, MuesliPalette.coralHex),
        ("darkInkHex", MuesliTheme.darkInkHex, MuesliPalette.voidBlackHex),
    ]

    /// The semantic colors a screen reads, so each one has to resolve to a palette value.
    private static var colorRoles: [(role: String, color: Color)] {
        [
            ("backgroundDeep", MuesliTheme.backgroundDeep),
            ("backgroundBase", MuesliTheme.backgroundBase),
            ("backgroundRaised", MuesliTheme.backgroundRaised),
            ("backgroundHover", MuesliTheme.backgroundHover),
            ("surfacePrimary", MuesliTheme.surfacePrimary),
            ("surfaceSelected", MuesliTheme.surfaceSelected),
            ("surfaceBorder", MuesliTheme.surfaceBorder),
            ("borderStrong", MuesliTheme.borderStrong),
            ("listHairline", MuesliTheme.listHairline),
            ("listBorder", MuesliTheme.listBorder),
            ("listIron", MuesliTheme.listIron),
            ("listAsh", MuesliTheme.listAsh),
            ("textPrimary", MuesliTheme.textPrimary),
            ("textSecondary", MuesliTheme.textSecondary),
            ("textTertiary", MuesliTheme.textTertiary),
            ("textPlaceholder", MuesliTheme.textPlaceholder),
            ("accent", MuesliTheme.accent),
            ("accentText", MuesliTheme.accentText),
            ("accentSubtle", MuesliTheme.accentSubtle),
            ("onAccent", MuesliTheme.onAccent),
            ("toggleAccent", MuesliTheme.toggleAccent),
            ("searchHighlight", MuesliTheme.searchHighlight),
            ("chatScrim", MuesliTheme.chatScrim),
            ("chartGrid", MuesliTheme.chartGrid),
            ("chartAxisLabel", MuesliTheme.chartAxisLabel),
            ("chartCrosshair", MuesliTheme.chartCrosshair),
            ("chartSeries", MuesliTheme.chartSeries),
            ("chartSequential1", MuesliTheme.chartSequential1),
            ("chartSequential2", MuesliTheme.chartSequential2),
            ("chartSequential3", MuesliTheme.chartSequential3),
            ("chartSequential4", MuesliTheme.chartSequential4),
            ("chartSequential5", MuesliTheme.chartSequential5),
            ("warningBorder", MuesliTheme.warningBorder),
            ("joinAction", MuesliTheme.joinAction),
            ("joinActionSecondary", MuesliTheme.joinActionSecondary),
            ("recording", MuesliTheme.recording),
            ("recordingFill", MuesliTheme.recordingFill),
            ("onRecordingFill", MuesliTheme.onRecordingFill),
            ("transcribing", MuesliTheme.transcribing),
            ("success", MuesliTheme.success),
            ("onSuccess", MuesliTheme.onSuccess),
            ("info", MuesliTheme.info),
            ("destructiveText", MuesliTheme.destructiveText),
            ("successText", MuesliTheme.successText),
            ("warningText", MuesliTheme.warningText),
        ]
    }

    @Test("every semantic hex role names a palette primitive")
    func everyHexRoleNamesAPrimitive() {
        for role in Self.hexRoles {
            #expect(role.hex == role.primitive,
                    "\(role.role) is \(Self.hex(role.hex)), not the primitive \(Self.hex(role.primitive))")
            #expect(MuesliPalette.allHexes.contains(role.hex),
                    "\(role.role) is \(Self.hex(role.hex)), which no primitive names")
        }
    }

    @Test("every semantic color role resolves to a palette primitive")
    func everyColorRoleResolvesToAPrimitive() throws {
        let appearance = try #require(NSAppearance(named: .darkAqua))
        for role in Self.colorRoles {
            let rgb = Self.resolveRGB(role.color, in: appearance)
            #expect(MuesliPalette.allHexes.contains(rgb),
                    "\(role.role) resolves \(Self.hex(rgb)), which no primitive names")
        }
    }

    @Test("the new semantic roles name the sizes the audit found")
    func newRolesNameTheAuditSizes() {
        let fixed = MuesliMetrics.fixed
        #expect(fixed.controlHeight == 28)
        #expect(fixed.compactControlHeight == 22)
        #expect(fixed.hairline == 1)
        #expect(fixed.glyphSmall == 14)
        #expect(fixed.glyphMedium == 16)
        #expect(fixed.glyphLarge == 20)
        #expect(fixed.glyphDisplay == 32)
        #expect(MuesliTheme.fixed.controlHeight == 28)
        _ = MuesliTheme.paneTitle()
        #expect(Set(MuesliPalette.allHexes).count == MuesliPalette.allHexes.count,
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
