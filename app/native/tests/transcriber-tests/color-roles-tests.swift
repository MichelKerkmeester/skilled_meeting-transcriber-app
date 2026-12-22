// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Color Roles Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

@MainActor
@Suite("TranscriberColorRoles", .serialized)
struct TranscriberColorRolesTests {
    private static let minimumText = 4.5

    @Test("accent foreground contrasts with the fill, including pressed shades and the badge")
    func onAccentContrast() {
        let values = TranscriberTheme.accentPalette.values
        #expect(TranscriberContrast.ratio(0xFFFFFF, TranscriberAccentPalette.badgeFillHex(values.fill)) >= Self.minimumText,
                "white label on the badge")
        #expect(TranscriberContrast.ratio(values.onFill, values.fill) >= Self.minimumText, "onAccent")
        for opacity in [TranscriberTheme.accentShadeHover, TranscriberTheme.accentShadePressed] {
            let shaded = TranscriberContrast.composite(values.stateShade, opacity: opacity, over: values.fill)
            #expect(TranscriberContrast.ratio(values.onFill, shaded) >= Self.minimumText, "onAccent on shade \(opacity)")
        }
    }

    @Test("accent text has strong contrast on neutral surfaces and accent tints")
    func accentTextContrast() {
        let values = TranscriberTheme.accentPalette.values
        for background in TranscriberAccentPalette.textBackgrounds(fill: values.fill) {
            #expect(TranscriberContrast.ratio(values.text, background) >= 6.0,
                    "accentText on \(String(format: "%06X", background))")
        }
    }

    @Test("the accent is Raycast's Mist with an Iron label")
    func accentIsMist() {
        let values = TranscriberTheme.accentPalette.values
        #expect(values.fill == TranscriberTheme.defaultAccentHex)
        #expect(values.fill == 0xE6E6E6)
        #expect(values.onFill == TranscriberTheme.onAccentHex)
    }

    @Test("theme roles resolve the palette")
    func themeResolvesPalette() throws {
        let appearance = try #require(NSAppearance(named: .darkAqua))
        let expected = TranscriberTheme.accentPalette.values
        #expect(Self.matches(Self.resolve(TranscriberTheme.accent, in: appearance), expected.fill), "fill")
        #expect(Self.matches(Self.resolve(TranscriberTheme.onAccent, in: appearance), expected.onFill), "onAccent")
        #expect(Self.matches(Self.resolve(TranscriberTheme.accentText, in: appearance), expected.text), "text")
        #expect(Self.matches(Self.resolve(TranscriberTheme.toggleAccent, in: appearance), TranscriberTheme.toggleAccentHex), "toggle")

        // A fixed color does not follow the system appearance, so every neutral and text
        // role reads its one hex value under the light system appearance too.
        let fixed: [(role: String, color: Color, hex: Int)] = [
            ("backgroundDeep", TranscriberTheme.backgroundDeep, TranscriberTheme.backgroundDeepHex),
            ("backgroundBase", TranscriberTheme.backgroundBase, TranscriberTheme.backgroundBaseHex),
            ("backgroundRaised", TranscriberTheme.backgroundRaised, TranscriberTheme.backgroundRaisedHex),
            ("backgroundHover", TranscriberTheme.backgroundHover, TranscriberTheme.backgroundHoverHex),
            ("surfacePrimary", TranscriberTheme.surfacePrimary, TranscriberTheme.surfacePrimaryHex),
            ("surfaceSelected", TranscriberTheme.surfaceSelected, TranscriberTheme.surfaceSelectedHex),
            ("textPrimary", TranscriberTheme.textPrimary, TranscriberTheme.textPrimaryHex),
            ("textSecondary", TranscriberTheme.textSecondary, TranscriberTheme.textSecondaryHex),
            ("textTertiary", TranscriberTheme.textTertiary, TranscriberTheme.textTertiaryHex),
        ]
        for name in [NSAppearance.Name.aqua, .darkAqua] {
            let fixedAppearance = try #require(NSAppearance(named: name))
            for role in fixed {
                #expect(Self.matches(Self.resolve(role.color, in: fixedAppearance), role.hex),
                        "\(role.role) does not read \(String(format: "%06X", role.hex)) in \(name.rawValue)")
            }
        }
    }

    @Test("semantic fills carry their own legible foregrounds")
    func semanticFills() {
        let pressed = TranscriberTheme.accentShadePressed
        let success = TranscriberTheme.successTextHex
        let onSuccess = TranscriberTheme.darkInkHex
        #expect(TranscriberContrast.ratio(onSuccess, success) >= Self.minimumText)
        #expect(TranscriberContrast.ratio(onSuccess, TranscriberContrast.composite(0xFFFFFF, opacity: pressed, over: success)) >= Self.minimumText)

        // Coral carries dark ink: white on it reads under 3:1.
        let recordingFill = TranscriberTheme.recordingFillHex
        #expect(TranscriberContrast.ratio(TranscriberTheme.darkInkHex, recordingFill) >= Self.minimumText)
        #expect(TranscriberContrast.ratio(TranscriberTheme.darkInkHex, TranscriberContrast.composite(0x000000, opacity: pressed, over: recordingFill)) >= Self.minimumText)

        for join in [TranscriberTheme.joinActionHex, TranscriberTheme.joinActionSecondaryHex] {
            #expect(TranscriberContrast.ratio(TranscriberTheme.onAccentHex, join) >= Self.minimumText)
        }
        // Notification "Start" button: its label is the accent's own foreground.
        let accent = TranscriberAccentPalette.values(fill: TranscriberTheme.defaultAccentHex)
        #expect(TranscriberContrast.ratio(accent.onFill, accent.fill) >= Self.minimumText)
    }

    @Test("status and destructive text stay legible on cards and their tints")
    func semanticText() {
        let surfaces = TranscriberTheme.textSurfaceHexes()
        let tintBases = TranscriberTheme.tintBaseHexes()
        let destructive = TranscriberTheme.destructiveTextHex
        let destructiveTints = [TranscriberTheme.destructiveTintRest, TranscriberTheme.destructiveTintHover, TranscriberTheme.destructiveTintPressed]
        let redTinted = tintBases.flatMap { base in destructiveTints.map { TranscriberContrast.composite(TranscriberTheme.recordingHex, opacity: $0, over: base) } }
        for background in surfaces + redTinted {
            #expect(TranscriberContrast.ratio(destructive, background) >= Self.minimumText)
        }

        let successText = TranscriberTheme.successTextHex
        let successTinted = tintBases.map { TranscriberContrast.composite(TranscriberTheme.successTextHex, opacity: 0.15, over: $0) }
        for background in surfaces + successTinted {
            #expect(TranscriberContrast.ratio(successText, background) >= Self.minimumText)
        }

        let warningText = TranscriberTheme.warningTextHex
        for background in surfaces {
            #expect(TranscriberContrast.ratio(warningText, background) >= Self.minimumText)
        }
    }

    @Test("a field's placeholder reads clearly dimmer than its value and still at 4.5:1")
    func fieldPlaceholderAndValue() throws {
        let appearance = try #require(NSAppearance(named: .darkAqua))
        // The field draws its own fill, and a field also sits straight on a page.
        let surfaces = [TranscriberTheme.backgroundRaisedHex, TranscriberTheme.backgroundBaseHex]
        let value = Self.resolveRGBA(TranscriberFieldStyle.valueColor, in: appearance)
        let placeholder = Self.resolveRGBA(TranscriberFieldStyle.placeholderColor, in: appearance)
        #expect(value != placeholder, "the placeholder is drawn in the value color, so an empty field reads as filled")
        for surface in surfaces {
            let valueInk = TranscriberContrast.composite(value.rgb, opacity: value.alpha, over: surface)
            let placeholderInk = TranscriberContrast.composite(placeholder.rgb, opacity: placeholder.alpha, over: surface)
            let valueRatio = TranscriberContrast.ratio(valueInk, surface)
            let placeholderRatio = TranscriberContrast.ratio(placeholderInk, surface)
            // A placeholder is often the only label a field shows, so it is text and needs 4.5:1.
            #expect(placeholderRatio >= Self.minimumText,
                    "placeholder \(placeholderRatio) on \(String(format: "%06X", surface))")
            // Clearly dimmer: the value reads at least twice the contrast of the placeholder.
            #expect(valueRatio >= 2 * placeholderRatio,
                    "value \(valueRatio) against placeholder \(placeholderRatio) on \(String(format: "%06X", surface))")
        }
    }

    @Test("a field edge marks the field at 3:1 on its own fill and on the page")
    func fieldEdge() throws {
        let appearance = try #require(NSAppearance(named: .darkAqua))
        let surfaces = [TranscriberTheme.backgroundRaisedHex, TranscriberTheme.backgroundBaseHex, TranscriberTheme.surfacePrimaryHex]
        let edge = Self.resolveRGBA(TranscriberTheme.borderStrong, in: appearance)
        for surface in surfaces {
            let ink = TranscriberContrast.composite(edge.rgb, opacity: edge.alpha, over: surface)
            #expect(TranscriberContrast.ratio(ink, surface) >= 3.0, "field edge on \(String(format: "%06X", surface))")
        }
    }

    @Test("control state gives disabled and pressed precedence over hover or focus")
    func controlStatePrecedence() {
        #expect(TranscriberControlState(isEnabled: false, isPressed: true, isHighlighted: true) == .disabled)
        #expect(TranscriberControlState(isEnabled: true, isPressed: true, isHighlighted: true) == .pressed)
        #expect(TranscriberControlState(isEnabled: true, isPressed: false, isHighlighted: true) == .highlighted)
        #expect(TranscriberControlState(isEnabled: true, isPressed: false, isHighlighted: false) == .rest)
    }

    @Test("Reduce Motion removes control animations")
    func reduceMotionAnimation() {
        #expect(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: true) == nil)
        #expect(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: false) != nil)
    }

    @Test("list chrome ink keeps 4.5:1 on the selected row plate and on the page and sidebar")
    func listAshContrast() {
        // The plate's one point highlight line holds no text, so the plate fill is what text sits on.
        for surface in [TranscriberTheme.surfaceSelectedHex, TranscriberTheme.backgroundBaseHex, TranscriberTheme.backgroundDeepHex] {
            #expect(TranscriberContrast.ratio(TranscriberTheme.listAshHex, surface) >= Self.minimumText,
                    "Ash on \(String(surface, radix: 16))")
            #expect(TranscriberContrast.ratio(TranscriberTheme.textSecondaryHex, surface) >= Self.minimumText)
        }
        // The Mist-tinted plate this replaces held the tertiary ink below 4.5:1.
        let oldPlate = TranscriberContrast.composite(TranscriberTheme.defaultAccentHex, opacity: TranscriberTheme.accentTintRest,
                                                over: TranscriberTheme.backgroundRaisedHex)
        #expect(TranscriberContrast.ratio(TranscriberTheme.textTertiaryHex, oldPlate) < Self.minimumText)
    }

    @Test("contrast calculation matches independent sRGB reference pairs")
    func referenceRatios() {
        #expect(abs(TranscriberContrast.ratio(0x000000, 0xFFFFFF) - 21) < 0.0001)
        #expect(abs(TranscriberContrast.ratio(0xFFFFFF, 0x2563EB) - 5.1686) < 0.0001)
        #expect(abs(TranscriberContrast.ratio(0xFFFFFF, 0x6BA3F7) - 2.5588) < 0.0001)
        #expect(abs(TranscriberContrast.ratio(0xFFFFFF, 0x34D399) - 1.9224) < 0.0001)
    }

    // MARK: - Helpers

    private static func resolve(_ color: Color, in appearance: NSAppearance) -> Int {
        var hex = 0
        appearance.performAsCurrentDrawingAppearance {
            guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return }
            func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
            hex = (channel(rgb.redComponent) << 16) | (channel(rgb.greenComponent) << 8) | channel(rgb.blueComponent)
        }
        return hex
    }

    /// The resolved color with its alpha kept, for roles that are an ink at an opacity.
    private static func resolveRGBA(_ color: Color, in appearance: NSAppearance) -> RGBA {
        var result = RGBA(rgb: 0, alpha: 0)
        appearance.performAsCurrentDrawingAppearance {
            guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return }
            func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
            result = RGBA(
                rgb: (channel(rgb.redComponent) << 16) | (channel(rgb.greenComponent) << 8) | channel(rgb.blueComponent),
                alpha: Double(rgb.alphaComponent)
            )
        }
        return result
    }

    private struct RGBA: Equatable {
        let rgb: Int
        let alpha: Double
    }

    /// Allows one 8-bit step of color-space rounding per channel.
    private static func matches(_ a: Int, _ b: Int) -> Bool {
        [16, 8, 0].allSatisfy { abs(((a >> $0) & 0xFF) - ((b >> $0) & 0xFF)) <= 1 }
    }
}
