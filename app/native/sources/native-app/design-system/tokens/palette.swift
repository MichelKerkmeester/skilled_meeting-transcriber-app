// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Palette
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

/// The primitive tier: raw values only, with no meaning attached. The semantic tier in
/// `TranscriberTheme` names what each one is for, and a screen reads those roles, never this enum.
/// One primitive can serve more than one role where the design uses one ink for two meanings,
/// so a value lives here once instead of a role name beside a repeated number.
enum TranscriberPalette {
    // The warm surface ladder: Raycast's steps, tinted warm.
    /// The window behind the columns, and the recessed wells set into a page.
    static let warmVoidHex = 0x0B0908
    /// The page, and the sidebar column beside it behind the list hairline.
    static let warmInkHex = 0x0F0D0B
    /// Raised surfaces: the action bar, panels, floating cards and input wells.
    static let warmObsidianHex = 0x181513
    /// A hovered row.
    static let warmHoverHex = 0x1C1916
    /// The chip, badge and secondary button fill.
    static let warmGraphiteHex = 0x201C19
    /// The selected row's plate.
    static let warmSelectedHex = 0x26221F
    /// The rule under a search bar, between columns and above a list's action bar.
    static let warmListHairlineHex = 0x24201E

    // Raycast's neutral grays.
    /// Slate: a disabled control edge and non-control tracks. An enabled edge takes surfaceBorder, a field or check box borderStrong.
    static let slateHex = 0x2F3031
    /// Iron: initials, a meeting's icon square and the label on a Mist fill.
    static let ironHex = 0x454647
    /// Ash: detail-pane labels and a compact switch's off knob.
    static let ashHex = 0x9C9C9D
    /// Smoke: the storage usage bar's other-data category tag, kept at Raycast's value.
    static let smokeHex = 0x6A6B6C
    /// Smoke lifted to the lowest gray that keeps 4.5:1 on every surface.
    static let liftedSmokeHex = 0x8C8D8D
    /// Pure White: the primary text step.
    static let whiteHex = 0xFFFFFF
    /// The secondary text step, above the lifted Smoke.
    static let textSecondaryHex = 0xB4B4B5
    /// Mist: a neutral action fill, link, focus and accent text.
    static let mistHex = 0xE6E6E6
    /// The darker half of the join call's split button.
    static let joinSecondaryHex = 0xCDCDCE

    // The rationed hues. Each one marks a meaning and never a plain control.
    /// Coral Pulse: live state, recording and destructive marks.
    static let coralHex = 0xFF6363
    /// The Transcriber extension amber: transcribing, processing and warnings.
    static let amberHex = 0xFFC531
    /// Success Green: done, connected, installed and a switch that is on.
    static let successGreenHex = 0x59D499
    /// Info Blue: agent activity on screen and an available update.
    static let infoBlueHex = 0x56C2FF
    /// The dictionary suggestion card's countdown blue, kept at its original sRGB value.
    static let progressBlueHex = 0x3D8FFF
    /// The Claude brand coral of the Claude Code sign-in mark.
    static let claudeBrandHex = 0xD97757
    /// Dark ink on a coral or green fill, and the camera housing black the notch surfaces continue.
    static let voidBlackHex = 0x000000

    // The chart hues. They widen the data palette so neighbouring series, slices and heat
    // steps stay distinct, and they appear inside charts and achievement badges only.
    /// Deep Teal: the quiet first step of the chart heat ramp.
    static let deepTealHex = 0x1E5A55
    /// Mid Teal: the middle step of the chart heat ramp.
    static let midTealHex = 0x268A80
    /// Meadow: the busy step of the chart heat ramp, under its Lime peak.
    static let meadowHex = 0x4CB987
    /// Teal: the sixth categorical series.
    static let tealHex = 0x34B7A7
    /// Lime: the peak step of the chart heat ramp.
    static let limeHex = 0xC1E45A
    /// Violet: the fifth categorical series.
    static let violetHex = 0xA48BFF
    /// Rose: the seventh categorical series, apart from the first six hues.
    static let roseHex = 0xFF79C6

    /// Every primitive value, so the semantic tier and its tests can prove a role resolved to
    /// one of these rather than to a number of its own.
    static let allHexes = [
        warmVoidHex, warmInkHex, warmObsidianHex, warmHoverHex, warmGraphiteHex,
        warmSelectedHex, warmListHairlineHex, slateHex, ironHex, ashHex, smokeHex,
        liftedSmokeHex, whiteHex, textSecondaryHex, mistHex, joinSecondaryHex,
        coralHex, amberHex, successGreenHex, infoBlueHex, progressBlueHex,
        claudeBrandHex, voidBlackHex, deepTealHex, midTealHex, meadowHex, tealHex, limeHex, violetHex,
        roseHex,
    ]
}

// MARK: - COLOR HELPERS

extension Color {
    init(hex: Int) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}

extension NSColor {
    /// A fixed color for AppKit surfaces that share the semantic roles.
    static func transcriberHex(_ hex: Int) -> NSColor {
        NSColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}

extension CGColor {
    /// A generic-RGB CoreGraphics color for exported pixel-space annotations whose values need
    /// the same color space the annotation drawing uses.
    static func transcriberGenericHex(_ hex: Int, alpha: CGFloat = 1) -> CGColor {
        CGColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}
