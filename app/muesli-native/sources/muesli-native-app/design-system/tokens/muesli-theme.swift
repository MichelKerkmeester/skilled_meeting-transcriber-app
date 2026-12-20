// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Theme
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
import SwiftUI
import MuesliCore
import Observation

/// The size scale of one surface. `live` follows the main window zoom; `fixed` is the unzoomed
/// scale for the menu bar, notch, floating indicators and exported images.
struct MuesliMetrics: Equatable {
    let factor: CGFloat

    static let fixed = MuesliMetrics(factor: 1)
    static var live: MuesliMetrics { MuesliMetrics(factor: MuesliTheme.zoom.factor) }

    /// Scales a length. Not for hairlines (0.5 and 1 point), opacities, durations, counts,
    /// weights or any other number that is not a length.
    func rem(_ points: CGFloat) -> CGFloat { points * factor }
    func rem(_ size: CGSize) -> CGSize { CGSize(width: rem(size.width), height: rem(size.height)) }

    // Typography
    func font(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        MuesliTheme.unscaledFont(size: size * factor, weight: weight, design: design)
    }
    // Inter on the Raycast scale: headings whisper at 500 and let size do the work, labels sit
    // at 13 to 14, long-form text at 16, and nothing is heavier than 600.
    func title1() -> Font { font(size: 24, weight: .medium) }
    func title2() -> Font { font(size: 20, weight: .medium) }
    func title2Semibold() -> Font { font(size: 20, weight: .semibold) }
    func title3() -> Font { font(size: 18, weight: .medium) }
    func headline() -> Font { font(size: 14, weight: .semibold) }
    func reading() -> Font { font(size: 16) }
    func body() -> Font { font(size: 14) }
    func bodyMedium() -> Font { font(size: 14, weight: .medium) }
    func callout() -> Font { font(size: 13) }
    func calloutMedium() -> Font { font(size: 13, weight: .medium) }
    func calloutSemibold() -> Font { font(size: 13, weight: .semibold) }
    func caption() -> Font { font(size: 12) }
    func captionMedium() -> Font { font(size: 12, weight: .medium) }
    func captionSemibold() -> Font { font(size: 12, weight: .semibold) }
    func sectionHeading() -> Font { font(size: 11, weight: .semibold) }
    func metadata() -> Font { font(size: 11, weight: .medium) }
    /// Monospaced metadata for a badge that reads a short identifier as a token.
    func metadataMonospaced() -> Font { font(size: 11, weight: .medium, design: .monospaced) }
    /// A pane header's title: 15 point semibold at actual size, above its subtitle.
    func paneTitle() -> Font { font(size: 15, weight: .semibold) }
    /// Inline code in a rendered answer: 14 point monospaced, so a command or identifier reads
    /// apart from the reading text and follows the zoom with it.
    func inlineCode() -> Font { font(size: 14, design: .monospaced) }

    /// System text styles. At actual size this returns the very style value the call site used,
    /// so a `.caption` stays a `.caption`. Other sizes use the style's own AppKit font, resized.
    func textStyle(_ style: Font.TextStyle) -> Font {
        guard factor != 1 else { return Self.styleFont(style) }
        let base = NSFont.preferredFont(forTextStyle: style.appKitStyle)
        return Font(base.withSize(base.pointSize * factor) as CTFont)
    }

    /// Native controls cannot scale continuously, so they step through the control sizes.
    func controlSize(_ base: ControlSize) -> ControlSize {
        guard factor != 1 else { return base }
        let ladder: [ControlSize] = [.mini, .small, .regular, .large, .extraLarge]
        let shift = factor >= 1.75 ? 2 : factor >= 1.25 ? 1 : factor <= 0.75 ? -1 : 0
        let index = ladder.firstIndex(of: base) ?? 2
        return ladder[min(max(index + shift, 0), ladder.count - 1)]
    }

    /// A glyph for the label of a menu that AppKit draws (`.menuStyle(.borderlessButton)`).
    /// AppKit ignores a SwiftUI font on that image and draws it at its control's system font
    /// size, which stops growing at the regular control size. The name is translated on read to
    /// its Phosphor glyph as a template image at the menu's scaled size. A name with no
    /// Phosphor counterpart keeps the system symbol and the old scaling rule. The menu button
    /// tints a system symbol but draws any other image with its own ink, and it ignores a SwiftUI
    /// foreground style on the label, so a template glyph came out black and all but vanished on
    /// the dark surfaces. The glyph is inked here instead. `ink` is the colour role of the label
    /// it sits in, secondary text by default, so a glyph on an accent fill can take `onAccent`
    /// and a glyph beside accent text can match it.
    func menuLabelSymbol(_ name: String, ink: Color = MuesliTheme.textSecondary) -> Image {
        if let glyph = menuLabelGlyph(name, ink: ink) {
            return Image(nsImage: glyph)
        }
        guard factor != 1,
              let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil),
              let sized = symbol.withSymbolConfiguration(
                  NSImage.SymbolConfiguration(pointSize: NSFont.systemFontSize * factor, weight: .regular))
        else { return Image(systemName: name) }
        return Image(nsImage: sized)
    }

    /// The inked Phosphor image behind `menuLabelSymbol`, or nil for a name with no Phosphor
    /// counterpart.
    func menuLabelGlyph(_ name: String, ink: Color = MuesliTheme.textSecondary) -> NSImage? {
        guard let glyph = MuesliGlyphImage.image(forSFSymbol: name, size: glyphSmall) else { return nil }
        return MuesliGlyphImage.inked(glyph, NSColor(ink))
    }

    // Layout
    var pageTop: CGFloat { rem(8) }
    var pageInset: CGFloat { rem(32) }
    var readingWidth: CGFloat { rem(720) }
    /// The widest an editing column grows beside a list, so a long field line stays readable
    /// on a wide window while the page itself sits against the sidebar.
    var editorColumnMaxWidth: CGFloat { rem(760) }
    var pageMaxWidth: CGFloat { rem(960) }
    var pageWideMaxWidth: CGFloat { rem(1240) }
    /// The onboarding setup surface lengths beyond the shared spacing, radius and glyph scales.
    var setupContentWidth: CGFloat { rem(604) }
    var setupContentTopPadding: CGFloat { rem(40) }
    var setupCardVerticalPadding: CGFloat { rem(14) }
    var setupCheckboxSize: CGFloat { rem(15) }
    var setupCheckboxCheckSize: CGFloat { rem(13) }
    var setupCheckboxCorner: CGFloat { rem(5) }
    var setupRadioSize: CGFloat { rem(14) }
    var setupRadioDotSize: CGFloat { rem(8) }
    var setupDownloadGlyphSize: CGFloat { rem(18) }
    var setupLiveDotSize: CGFloat { rem(7) }
    var setupChipRowGap: CGFloat { rem(10) }
    var setupWaveformHeight: CGFloat { rem(64) }
    var setupWaveformBarWidth: CGFloat { rem(3) }
    var setupWaveformPitch: CGFloat { rem(5) }
    var setupWaveformCorner: CGFloat { rem(1.5) }
    var setupWaveformMinHeight: CGFloat { rem(3) }
    /// Off-scale steps the shared components draw: the 3, 5, 9, 10 and 14 point insets and gaps
    /// of key caps, notices, list rows and the action panel.
    var spacing2: CGFloat { rem(2) }
    var spacing3: CGFloat { rem(3) }
    var spacing4: CGFloat { rem(4) }
    var spacing5: CGFloat { rem(5) }
    var spacing6: CGFloat { rem(6) }
    var spacing8: CGFloat { rem(8) }
    var spacing9: CGFloat { rem(9) }
    var spacing10: CGFloat { rem(10) }
    var spacing12: CGFloat { rem(12) }
    var spacing14: CGFloat { rem(14) }
    var spacing16: CGFloat { rem(16) }
    var spacing20: CGFloat { rem(20) }
    var spacing24: CGFloat { rem(24) }
    var spacing32: CGFloat { rem(32) }
    /// The smaller and mid-step corners of the shared components: the mixed mark dash, the
    /// inline key cap and row swatch, the list row focus ring and selection plate, and the
    /// floating action panel.
    var cornerMicro: CGFloat { rem(1) }
    var cornerTiny: CGFloat { rem(4) }
    var cornerSmall: CGFloat { rem(6) }
    var cornerSelection: CGFloat { rem(7) }
    var cornerMedium: CGFloat { rem(8) }
    var cornerPanel: CGFloat { rem(12) }
    var cornerLarge: CGFloat { rem(16) }
    var cornerXL: CGFloat { rem(20) }

    // Control and glyph lengths, so a field, a switch, a pane header and an icon square name
    // their height and size instead of repeating the number.
    var controlHeight: CGFloat { rem(28) }
    var compactControlHeight: CGFloat { rem(22) }
    /// A one point rule. Hairlines stay one point at every zoom.
    var hairline: CGFloat { 1 }
    /// The shared keyboard focus ring: a two point `accentText` stroke outside a two point
    /// gap, so the ring clears pale primary fills and selected plates on every surface.
    var focusRingWidth: CGFloat { rem(2) }
    var focusRingGap: CGFloat { rem(2) }
    /// Phosphor glyph frames are 1.2 times the SF point size they replace, so these four
    /// roles carry the optical size directly: 14 for menus and rows, 16 for the sidebar and
    /// fields, 20 for headers and sheet titles and 32 for empty states.
    var glyphSmall: CGFloat { rem(14) }
    var glyphMedium: CGFloat { rem(16) }
    var glyphLarge: CGFloat { rem(20) }
    var glyphDisplay: CGFloat { rem(32) }
    /// Phosphor stroke weights: Bold for line glyphs, Fill for state glyphs and Regular for
    /// display sizes of 24 points and up.
    var glyphWeightLine: AIIconWeight { .bold }
    var glyphWeightState: AIIconWeight { .fill }
    var glyphWeightDisplay: AIIconWeight { .regular }
    /// Markdown answer rhythm. A parent heading takes more room than a child so the outline
    /// reads before the type shrinks, block spacing sits between blocks and blankHeight is the
    /// empty line a loose list item keeps.
    var markdownBlockSpacing: CGFloat { rem(6) }
    var markdownBlankHeight: CGFloat { rem(4) }
    var markdownHeadingTop1: CGFloat { rem(16) }
    var markdownHeadingTop2: CGFloat { rem(14) }
    var markdownHeadingTop3: CGFloat { rem(12) }
    var markdownHeadingTop4: CGFloat { rem(10) }
    var markdownHeadingTop5: CGFloat { rem(8) }
    var markdownHeadingTop6: CGFloat { rem(6) }
    /// The space above a Markdown heading of `level`, clamped to levels one through six.
    func markdownHeadingTop(level: Int) -> CGFloat {
        switch min(max(level, 1), 6) {
        case 1: return markdownHeadingTop1
        case 2: return markdownHeadingTop2
        case 3: return markdownHeadingTop3
        case 4: return markdownHeadingTop4
        case 5: return markdownHeadingTop5
        default: return markdownHeadingTop6
        }
    }

    private static func styleFont(_ style: Font.TextStyle) -> Font {
        switch style {
        case .largeTitle: return .largeTitle
        case .title: return .title
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption
        case .caption2: return .caption2
        default: return .body
        }
    }
}

private extension Font.TextStyle {
    var appKitStyle: NSFont.TextStyle {
        switch self {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }
}

/// A named type role in both faces the app draws: the SwiftUI font for chrome and text, and the
/// AppKit face for a native field editing inside that chrome. One role keeps resting and editing
/// text the same point size at every zoom.
struct MuesliTextFont: Equatable {
    let size: CGFloat
    var weight: Font.Weight = .regular
    var design: Font.Design = .default

    static let body = MuesliTextFont(size: 14)
    static let callout = MuesliTextFont(size: 13)

    var font: Font {
        MuesliTheme.metrics.font(size: size, weight: weight, design: design)
    }

    func nativeFont(scale: CGFloat) -> NSFont {
        MuesliTheme.nativeFont(size: size, weight: weight, design: design, scale: scale)
    }
}

/// Scales a point literal by the main window zoom. Not for hairlines (0.5 and 1 point),
/// opacities, durations, counts, weights or any other number that is not a length. Never wrap a
/// theme token or a `MuesliTheme.font(size:)` size: those already scale.
func rem(_ points: CGFloat) -> CGFloat { points * MuesliTheme.zoom.factor }

private struct MuesliZoomExemptKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True under the notch, floating panels and other surfaces that stay at actual size. Types
    /// shared with zoomed pages read it and use `MuesliMetrics.fixed` instead of the live scale.
    var muesliZoomExempt: Bool {
        get { self[MuesliZoomExemptKey.self] }
        set { self[MuesliZoomExemptKey.self] = newValue }
    }
}

enum MuesliTheme {
    /// The one appearance muesli draws in. Windows, panels and the app take it, so native
    /// controls and AppKit chrome match the theme's dark values.
    static let appKitAppearanceName: NSAppearance.Name = .darkAqua
    /// Observable like the accent: a zoom change re-runs only the bodies that read a size, and
    /// keeps view identity, focus, drafts, sheets and scroll offsets.
    static let zoom = MuesliZoom()
    static var metrics: MuesliMetrics { .live }
    /// The unzoomed scale, for surfaces that must stay at actual size.
    static let fixed = MuesliMetrics.fixed
    // MARK: - 1. COLORS — BACKGROUNDS (LAYERED)

    // Raycast's ladder, tinted warm: the surfaces keep Raycast's steps but sit on a warm
    // off-black instead of its near-black blue, because the deeper void read as too dark. The
    // sidebar sits on the page step, not the deep one, because on the deepest step the warmth
    // fell below what the eye can see and the column read as the old cold black. The
    // ladder is recorded in the Muesli extension of design-system/styles/raycast/DESIGN.md.
    // Change a value there and here together; `MuesliModeStyleTests` reads the role map in
    // design-system/styles/mapping.md and fails when the two differ.
    /// The window behind the columns, and the recessed wells set into a page.
    static let backgroundDeepHex = MuesliPalette.warmVoidHex
    static let backgroundDeep = Color(hex: backgroundDeepHex)

    /// AppKit counterpart of `backgroundDeep`, for window chrome that cannot use SwiftUI colors.
    static let backgroundDeepNSColor = NSColor.muesliHex(backgroundDeepHex)
    /// The page, and the sidebar column beside it behind the list hairline.
    static let backgroundBaseHex = MuesliPalette.warmInkHex
    static let backgroundBase = Color(hex: backgroundBaseHex)
    /// Raised surfaces: the action bar, panels, floating cards and the composer's input well. The
    /// floating composer's body and sheets paint the page step; popovers keep the system popover
    /// material.
    static let backgroundRaisedHex = MuesliPalette.warmObsidianHex
    static let backgroundRaised = Color(hex: backgroundRaisedHex)
    static var pageHeadingTextNSColor: NSColor { NSColor.muesliHex(textPrimaryHex) }
    static var pageBodyTextNSColor: NSColor { NSColor.muesliHex(textSecondaryHex) }
    static var pageTokenBackgroundNSColor: NSColor { NSColor.muesliHex(surfacePrimaryHex) }
    /// AppKit counterpart of `backgroundRaised`, for windows and panels drawn without SwiftUI.
    static let backgroundRaisedNSColor = NSColor.muesliHex(backgroundRaisedHex)
    static let backgroundHoverHex = MuesliPalette.warmHoverHex
    static let backgroundHover = Color(hex: backgroundHoverHex)

    // MARK: - 2. SURFACES (INTERACTIVE ELEMENTS)

    /// The chip, badge and secondary button fill.
    static let surfacePrimaryHex = MuesliPalette.warmGraphiteHex
    static let surfacePrimary = Color(hex: surfacePrimaryHex)
    static let surfaceSelectedHex = MuesliPalette.warmSelectedHex
    static let surfaceSelected = Color(hex: surfaceSelectedHex)
    /// Raycast's hairline border, white at this alpha: over the page it gives a warm 3D3B39 gray.
    static let surfaceBorderAlpha: CGFloat = 0.19
    static let surfaceBorder = Color.white.opacity(surfaceBorderAlpha)
    /// The edge of a field or checkbox, which must read at 3:1 on page and card surfaces. `surfaceBorder` is for dividers and cards.
    static let borderStrongAlpha: CGFloat = 0.36
    static let borderStrong = Color.white.opacity(borderStrongAlpha)
    /// Raycast's list hairline, one step above the chip fill: the rule under a search bar,
    /// between columns and above the action bar of a keyboard list screen.
    static let listHairlineHex = MuesliPalette.warmListHairlineHex
    static let listHairline = Color(hex: listHairlineHex)
    /// Raycast's Slate: the edge of a key cap, a tag chip, a scope chip and a list card.
    static let listBorderHex = MuesliPalette.slateHex
    static let listBorder = Color(hex: listBorderHex)
    /// Raycast's Iron: the fill of a person's initials and of a meeting's icon square in a list.
    static let listIronHex = MuesliPalette.ironHex
    static let listIron = Color(hex: listIronHex)
    /// Raycast's Ash for labels in a detail pane and a keyboard list's chrome: row times,
    /// durations, app names and section headers. It is lighter than the tertiary text, so it
    /// keeps 4.5:1 on a selected row too.
    static let listAshHex = MuesliPalette.ashHex
    static let listAsh = Color(hex: listAshHex)

    // MARK: - 3. TEXT HIERARCHY

    // Opaque inks, so a text step reads the same on every surface it sits on. Each step keeps
    // 4.5:1 on all six surfaces, and each step reads at least 1.6 times its neighbour, so
    // primary, secondary and tertiary stay apart.
    static let textPrimaryHex = MuesliPalette.whiteHex
    static let textPrimary = Color(hex: textPrimaryHex)
    static let textSecondaryHex = MuesliPalette.textSecondaryHex
    static let textSecondary = Color(hex: textSecondaryHex)
    static let textTertiaryHex = MuesliPalette.liftedSmokeHex
    static let textTertiary = Color(hex: textTertiaryHex)
    /// The prompt inside an empty field. It is the tertiary step, so an empty field reads clearly
    /// dimmer than a typed value, and it keeps 4.5:1 on the field fill because a placeholder is
    /// often the only label a field shows. It adds no fourth text gray.
    static var textPlaceholder: Color { textTertiary }

    // MARK: - 4. ACCENT

    /// Raycast's Mist, its one filled action color. muesli has no chromatic accent: primary
    /// actions, selection, links, focus and sort controls are all drawn from this neutral.
    static let defaultAccentHex = MuesliPalette.mistHex
    static var defaultAccent: Color { Color(hex: defaultAccentHex) }
    /// Raycast's Iron, the label on a Mist fill.
    static let onAccentHex = MuesliPalette.ironHex
    /// Success Green, the track of a switch that is on: an enabled setting reads as a state, the
    /// way a switch does in Raycast and macOS, and the system's white knob stays on top of it.
    static let toggleAccentHex = successHex
    /// The accent roles, derived once, so rendering never parses hex or computes contrast.
    static let accentPalette = MuesliAccentPalette(fill: defaultAccentHex)

    /// Fills for primary actions and selection.
    static var accent: Color { accentPalette.fill }
    /// The track of a switch that is on. Only `MuesliSwitchStyle` draws it.
    static let toggleAccent = Color(hex: toggleAccentHex)
    /// Text and glyphs drawn on an `accent` fill: Iron, or white when white contrasts more.
    static var onAccent: Color { accentPalette.onFill }
    /// Link, sort and selected-item text and meaningful icons on neutral surfaces and on accent
    /// tints up to `accentTintPressed`, lightened only as far as needed for 6:1. Never a fill.
    static var accentText: Color { accentPalette.text }
    /// Hover/pressed overlay for `accent` fills; it moves the fill away from `onAccent`.
    static var accentStateShade: Color { accentPalette.stateShade }
    static var accentSubtle: Color { accent.opacity(accentTintRest) }
    /// Tinted control fills (accent at these opacities); `accentText` stays legible on each.
    static let accentTintRest: Double = 0.15
    static let accentTintHover: Double = 0.21
    static let accentTintPressed: Double = 0.27
    /// `accentStateShade` opacities for hovered/focused and pressed accent fills.
    static let accentShadeHover: Double = 0.08
    static let accentShadePressed: Double = 0.16
    /// Shared neutral hover and pressed feedback steps for button fills, so every kind moves
    /// by the same two amounts.
    static let stateOverlayHover: Double = 0.06
    static let stateOverlayPressed: Double = 0.11
    /// The tint behind a search match in a result's text: Mist at the hover tint, so a match
    /// still stands out on a selected row's `surfaceSelected` plate, where a gray step would
    /// vanish. The match itself is drawn in `textPrimary` at medium weight by
    /// `MuesliSearchHighlight`, the one search highlight treatment of the app.
    static let searchHighlightOpacity = accentTintHover
    static var searchHighlight: Color { accent.opacity(searchHighlightOpacity) }
    /// The light wash behind an overlaid chat inspector. It dims the reading area just enough to
    /// give the panel a clear edge without hiding the conversation it sits over.
    static let chatScrimOpacity: Double = 0.28
    static var chatScrim: Color { backgroundDeep.opacity(chatScrimOpacity) }

    // MARK: - 5. SEMANTIC

    // Color marks meaning only: live and recording state, status, destructive actions and a few
    // category tags. Plain controls never carry a hue; a switch that is on takes the success
    // green, because on is a state. The values are Raycast's coral and its
    // supporting washes, plus the Muesli extension amber, all recorded in
    // design-system/styles/raycast/DESIGN.md and design-system/styles/mapping.md.

    /// Raycast's Coral Pulse: recording and live dots, waveforms and badges.
    static let recordingHex = MuesliPalette.coralHex
    static let recording        = Color(hex: recordingHex)
    /// Muesli extension amber: transcribing and processing.
    static let transcribing     = Color(hex: MuesliPalette.amberHex)
    /// Raycast's Success Green: a finished, connected or installed state, and a switch that is on.
    static let successHex = MuesliPalette.successGreenHex
    static let success          = Color(hex: successHex)
    /// Raycast's Info Blue: on-screen agent activity, the computer-use cursor and status.
    static let infoHex = MuesliPalette.infoBlueHex
    static let info             = Color(hex: infoHex)
    /// The Claude brand coral of the Claude Code sign-in mark.
    static let claudeBrandHex = MuesliPalette.claudeBrandHex
    static let claudeBrand = Color(hex: claudeBrandHex)

    /// The storage usage bar's three gray category tags: the database, the waveform cache and
    /// everything else, drawn in Raycast's Mist, Ash and Smoke so the bar stays mostly gray.
    static let storageDatabaseHex = MuesliPalette.mistHex
    static let storageDatabase = Color(hex: storageDatabaseHex)
    static let storageWaveformCacheHex = MuesliPalette.ashHex
    static let storageWaveformCache = Color(hex: storageWaveformCacheHex)
    static let storageOtherHex = MuesliPalette.smokeHex
    static let storageOther = Color(hex: storageOtherHex)
    /// The dictionary suggestion card's countdown bar, the one progress fill outside the status palette.
    static let suggestionProgressHex = MuesliPalette.progressBlueHex
    static let suggestionProgress = Color(hex: suggestionProgressHex)

    static let darkInkHex = MuesliPalette.voidBlackHex
    static let recordingFillHex = MuesliPalette.coralHex
    /// Labelled stop/record buttons: coral, the one live color, with dark ink so the label reads.
    static let recordingFill = Color(hex: recordingFillHex)
    static let onRecordingFill = Color(hex: darkInkHex)
    /// Text and glyphs drawn on a `success` fill. Never substitute `onAccent`.
    static let onSuccess = Color(hex: darkInkHex)
    /// Join-call split buttons (dashboard and notification). Neutral like every primary action:
    /// a Mist face and a slightly deeper menu segment, both with Iron labels.
    static let joinActionHex = MuesliPalette.mistHex
    static let joinActionSecondaryHex = MuesliPalette.joinSecondaryHex
    static let joinAction = Color(hex: joinActionHex)
    static let joinActionSecondary = Color(hex: joinActionSecondaryHex)
    static let onJoinAction = Color(hex: onAccentHex)
    static let destructiveTextHex = MuesliPalette.coralHex
    /// Destructive labels, trash glyphs and error text on neutral surfaces and red tints.
    static let destructiveText = Color(hex: destructiveTextHex)
    static let successTextHex = successHex
    /// Success status labels, legible on cards and success tints.
    static let successText = Color(hex: successTextHex)
    static let warningTextHex = MuesliPalette.amberHex
    static let warningText = Color(hex: warningTextHex)
    /// The warning notice surface and edge: amber at a readable tint over the page, with a
    /// border that names the refusal without relying on the hue alone.
    static let warningTintRest: Double = 0.12
    static var warningBorder: Color { warningText.opacity(opacityMedium) }

    // MARK: - 5b. CHART ROLES

    /// The chart roles every chart reads. They stay neutral, drawn from the app palette only,
    /// so a chart belongs to the same Dark appearance as the rest of the window.
    static let chartGrid = Color(hex: MuesliPalette.warmListHairlineHex)
    static let chartAxisLabel = Color(hex: MuesliPalette.ashHex)
    static let chartCrosshair = Color(hex: MuesliPalette.textSecondaryHex)
    static let chartSeries = Color(hex: MuesliPalette.mistHex)
    /// The five-step sequential scale, low to high: graphite through slate, iron and ash to mist.
    static let chartSequential1 = Color(hex: MuesliPalette.warmGraphiteHex)
    static let chartSequential2 = Color(hex: MuesliPalette.slateHex)
    static let chartSequential3 = Color(hex: MuesliPalette.ironHex)
    static let chartSequential4 = Color(hex: MuesliPalette.ashHex)
    static let chartSequential5 = Color(hex: MuesliPalette.mistHex)

    /// Red-tint opacities for destructive control rest, hover and pressed states.
    static let destructiveTintRest: Double = 0.10
    static let destructiveTintHover: Double = 0.13
    static let destructiveTintPressed: Double = 0.16

    /// Opaque surfaces that carry accent text, for contrast derivation and tests.
    static func textSurfaceHexes() -> [Int] {
        [backgroundDeepHex, backgroundBaseHex, backgroundRaisedHex, backgroundHoverHex, surfacePrimaryHex, surfaceSelectedHex]
    }

    /// Surfaces under accent or red tints: deep, base and raised.
    static func tintBaseHexes() -> [Int] {
        Array(textSurfaceHexes().prefix(3))
    }

    // MARK: - 6. TYPOGRAPHY: INTER, AS THE RAYCAST STYLE REFERENCE SETS IT

    /// Text only, scaled by the main window zoom. SF Symbols retain system fonts; code retains
    /// its monospaced design.
    static func font(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        metrics.font(size: size, weight: weight, design: design)
    }

    /// The only place that builds a theme font. `size` is already final: never pass a size here
    /// that should follow the zoom.
    static func unscaledFont(size: CGFloat, weight: Font.Weight, design: Font.Design) -> Font {
        if design == .monospaced { return .system(size: size, weight: weight, design: .monospaced) }
        // The AppKit face carries the tabular figures, so SwiftUI and AppKit text match.
        return Font(AppFonts.font(size: size, weight: nsWeight(weight)) as CTFont)
    }

    /// The AppKit face matching a theme font's SwiftUI face, so a native field inside shared
    /// chrome rests and edits at one point size.
    static func nativeFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default,
                           scale: CGFloat = MuesliTheme.zoom.factor) -> NSFont {
        let pointSize = size * scale
        if design == .monospaced {
            return .monospacedSystemFont(ofSize: pointSize, weight: nsWeight(weight))
        }
        return AppFonts.font(size: pointSize, weight: nsWeight(weight))
    }

    /// A system text style that follows the zoom. Keep chained modifiers such as `.weight`.
    static func textStyle(_ style: Font.TextStyle) -> Font { metrics.textStyle(style) }
    /// A native control size that steps with the zoom.
    static func controlSize(_ base: ControlSize) -> ControlSize { metrics.controlSize(base) }
    /// An SF Symbol for an AppKit-drawn menu label that follows the zoom.
    static func menuLabelSymbol(_ name: String, ink: Color = MuesliTheme.textSecondary) -> Image {
        metrics.menuLabelSymbol(name, ink: ink)
    }

    static func font(_ style: Font.TextStyle) -> Font {
        switch style {
        case .largeTitle: return font(size: 32, weight: .semibold)
        case .title: return title1()
        case .title2: return title2()
        case .title3: return title3()
        case .headline: return headline()
        case .subheadline, .callout: return callout()
        case .footnote, .caption: return caption()
        case .caption2: return metadata()
        default: return body()
        }
    }

    private static func nsWeight(_ weight: Font.Weight) -> NSFont.Weight {
        switch weight {
        case .ultraLight: return .ultraLight
        case .thin: return .thin
        case .light: return .light
        case .medium: return .medium
        // Raycast never sets text heavier than 600, so a bold request draws semibold.
        case .semibold, .bold, .heavy, .black: return .semibold
        default: return .regular
        }
    }

    // Type, spacing and corner tokens are computed so they follow the observable zoom; the
    // sizes themselves live once, in `MuesliMetrics`.
    static func title1() -> Font { metrics.title1() }
    static func title2() -> Font { metrics.title2() }
    static func title2Semibold() -> Font { metrics.title2Semibold() }
    static func title3() -> Font { metrics.title3() }
    static func headline() -> Font { metrics.headline() }
    /// Comfortable long-form text, separate from compact control labels.
    static func reading() -> Font { metrics.reading() }
    static var readingWidth: CGFloat { metrics.readingWidth }
    static var editorColumnMaxWidth: CGFloat { metrics.editorColumnMaxWidth }
    static var pageMaxWidth: CGFloat { metrics.pageMaxWidth }
    static var pageWideMaxWidth: CGFloat { metrics.pageWideMaxWidth }
    static var pageInset: CGFloat { metrics.pageInset }
    static var setupContentWidth: CGFloat { metrics.setupContentWidth }
    static var setupContentTopPadding: CGFloat { metrics.setupContentTopPadding }
    static var setupCardVerticalPadding: CGFloat { metrics.setupCardVerticalPadding }
    static var setupCheckboxSize: CGFloat { metrics.setupCheckboxSize }
    static var setupCheckboxCheckSize: CGFloat { metrics.setupCheckboxCheckSize }
    static var setupCheckboxCorner: CGFloat { metrics.setupCheckboxCorner }
    static var setupRadioSize: CGFloat { metrics.setupRadioSize }
    static var setupRadioDotSize: CGFloat { metrics.setupRadioDotSize }
    static var setupDownloadGlyphSize: CGFloat { metrics.setupDownloadGlyphSize }
    static var setupLiveDotSize: CGFloat { metrics.setupLiveDotSize }
    static var setupChipRowGap: CGFloat { metrics.setupChipRowGap }
    static var setupWaveformHeight: CGFloat { metrics.setupWaveformHeight }
    static var setupWaveformBarWidth: CGFloat { metrics.setupWaveformBarWidth }
    static var setupWaveformPitch: CGFloat { metrics.setupWaveformPitch }
    static var setupWaveformCorner: CGFloat { metrics.setupWaveformCorner }
    static var setupWaveformMinHeight: CGFloat { metrics.setupWaveformMinHeight }

    static func body() -> Font { metrics.body() }
    static func bodyMedium() -> Font { metrics.bodyMedium() }
    static func callout() -> Font { metrics.callout() }
    static func calloutMedium() -> Font { metrics.calloutMedium() }
    static func calloutSemibold() -> Font { metrics.calloutSemibold() }
    static func caption() -> Font { metrics.caption() }
    static func captionMedium() -> Font { metrics.captionMedium() }
    static func captionSemibold() -> Font { metrics.captionSemibold() }
    /// Settings and Models group headings, above their cards.
    static func sectionHeading() -> Font { metrics.sectionHeading() }
    /// Badges, keyboard hints and secondary metadata. Not for instructions, warnings or errors.
    static func metadata() -> Font { metrics.metadata() }
    /// Monospaced metadata for a badge that reads a short identifier as a token.
    static func metadataMonospaced() -> Font { metrics.metadataMonospaced() }
    /// A pane header's title, above its subtitle.
    static func paneTitle() -> Font { metrics.paneTitle() }
    /// Inline code in a rendered answer: the system monospaced face at 14 points, so code stays
    /// distinct from the reading text and follows the zoom with it.
    static func inlineCode() -> Font { metrics.inlineCode() }

    /// The height of a field, a regular control and the hit target a dense row keeps.
    static var controlHeight: CGFloat { metrics.controlHeight }
    /// The height of a compact control, such as the statline switch.
    static var compactControlHeight: CGFloat { metrics.compactControlHeight }
    /// A one point rule. Hairlines do not follow the zoom.
    static var hairline: CGFloat { metrics.hairline }
    /// The shared focus ring width and gap: a two point `accentText` stroke outside a two
    /// point gap on every focusable control and selected plate.
    static var focusRingWidth: CGFloat { metrics.focusRingWidth }
    static var focusRingGap: CGFloat { metrics.focusRingGap }
    /// Phosphor glyph sizes and weights.
    static var glyphSmall: CGFloat { metrics.glyphSmall }
    static var glyphMedium: CGFloat { metrics.glyphMedium }
    static var glyphLarge: CGFloat { metrics.glyphLarge }
    static var glyphDisplay: CGFloat { metrics.glyphDisplay }
    static var glyphWeightLine: AIIconWeight { metrics.glyphWeightLine }
    static var glyphWeightState: AIIconWeight { metrics.glyphWeightState }
    static var glyphWeightDisplay: AIIconWeight { metrics.glyphWeightDisplay }

    // MARK: - 7. SPACING (4PT GRID)

    /// Top padding for page content and for the sidebar header, so a page's heading lines up
    /// with the app name in the sidebar.
    static var pageTop: CGFloat { metrics.pageTop }

    static var spacing2: CGFloat { metrics.spacing2 }
    static var spacing3: CGFloat { metrics.spacing3 }
    static var spacing4: CGFloat { metrics.spacing4 }
    static var spacing5: CGFloat { metrics.spacing5 }
    static var spacing6: CGFloat { metrics.spacing6 }
    static var spacing8: CGFloat { metrics.spacing8 }
    static var spacing9: CGFloat { metrics.spacing9 }
    static var spacing10: CGFloat { metrics.spacing10 }
    static var spacing12: CGFloat { metrics.spacing12 }
    static var spacing14: CGFloat { metrics.spacing14 }
    static var spacing16: CGFloat { metrics.spacing16 }
    static var spacing20: CGFloat { metrics.spacing20 }
    static var spacing24: CGFloat { metrics.spacing24 }
    static var spacing32: CGFloat { metrics.spacing32 }

    /// One set of opacities for fills, strokes and dimmed content, so two tints that mean the
    /// same thing carry the same strength. The accent tints keep their own roles above.
    static let opacityFaint: Double = 0.05
    static let opacitySubtle: Double = 0.10
    static let opacityLight: Double = 0.20
    static let opacityMedium: Double = 0.40
    static let opacityStrong: Double = 0.60
    static let opacityHeavy: Double = 0.80

    // MARK: - 8. CORNER RADII

    static var cornerMicro: CGFloat { metrics.cornerMicro }
    static var cornerTiny: CGFloat { metrics.cornerTiny }
    static var cornerSmall: CGFloat { metrics.cornerSmall }
    static var cornerSelection: CGFloat { metrics.cornerSelection }
    static var cornerMedium: CGFloat { metrics.cornerMedium }
    static var cornerPanel: CGFloat { metrics.cornerPanel }
    static var cornerLarge: CGFloat { metrics.cornerLarge }
    static var cornerXL: CGFloat { metrics.cornerXL }
}

extension MuesliMetrics {
    /// Weight variants of the type scale roles for headings, controls and compact metadata.
    func title3Semibold() -> Font { font(size: 18, weight: .semibold) }
    func metadataRegular() -> Font { font(size: 11, weight: .regular) }
}

extension MuesliTheme {
    /// Full-strength black for shadow and scrim fills, drawn with the opacity roles.
    static let shadow = Color(hex: darkInkHex)

    /// The system label ink for AppKit text views, kept dynamic so text follows the appearance
    /// the view is drawn in.
    static var systemLabelNSColor: NSColor { .labelColor }
    /// The system secondary label ink for AppKit text views, kept dynamic like the label.
    static var secondaryLabelNSColor: NSColor { .secondaryLabelColor }
    /// The system placeholder ink for AppKit text views, kept dynamic like the label.
    static var placeholderTextNSColor: NSColor { .placeholderTextColor }

    /// An AppKit color built from a theme hex constant, for layer and label chrome that cannot
    /// read the SwiftUI role directly.
    static func nsHex(_ hex: Int) -> NSColor { NSColor.muesliHex(hex) }

    /// AppKit's generic gray white for layer borders, tints and text that were drawn with
    /// `NSColor.white`, so the color space and rendered bytes stay exact.
    static var appKitWhite: NSColor { .white }
    /// AppKit's generic gray black for layer fills, strokes and text that were drawn with
    /// `NSColor.black`, so the color space and rendered bytes stay exact.
    static var appKitBlack: NSColor { .black }

    /// The dictionary suggestion countdown bar in the original AppKit RGB floats, so its
    /// rendered blue keeps the exact value the countdown state drew.
    static var suggestionProgressBar: NSColor {
        NSColor(red: 0.24, green: 0.56, blue: 1.0, alpha: 1.0)
    }

    /// The feedback export backdrop, a device-space dark that keeps the exported pixel bytes.
    static let feedbackCaptureBackdrop = NSColor.muesliHex(MuesliPalette.feedbackBackdropHex).cgColor
    /// The red ink of feedback export strokes and pins.
    static let feedbackCaptureInk = NSColor.muesliHex(MuesliPalette.feedbackInkRedHex).cgColor
    /// The click marker outline, stroke and dot in the generic RGB space the annotation drawing
    /// uses, so the exported bytes stay exact.
    static let feedbackCaptureClickOutline = CGColor.muesliGenericHex(MuesliPalette.whiteHex, alpha: 0.9)
    static let feedbackCaptureClickStroke = CGColor.muesliGenericHex(MuesliPalette.feedbackClickBlueHex, alpha: 0.75)
    static let feedbackCaptureClickFill = CGColor.muesliGenericHex(MuesliPalette.feedbackClickBlueHex, alpha: 0.8)

    /// The system symbol font for a glyph whose size the caller has already scaled, so SF
    /// Symbols keep the system face without the zoom applying a second time.
    static func symbolFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    /// A calendar's stored hex color, parsed into the same sRGB channels as the palette; a
    /// malformed value draws black so a missing calendar color never reads as an accent.
    static func calendarColor(hexString: String) -> Color {
        var h = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        h = h.hasPrefix("#") ? String(h.dropFirst()) : h
        guard h.count == 6, let value = UInt64(h, radix: 16) else { return .black }
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    static func title3Semibold() -> Font { metrics.title3Semibold() }
    static func metadataRegular() -> Font { metrics.metadataRegular() }
}

// MARK: - 9. CHART MOTION
/// The chart motion roles ported from the bklit reference. Every chart reads these values instead
/// of numeric literals, and each role has a Reduce Motion branch that snaps or skips the motion.
enum MuesliChartMotion {
    // Durations in seconds.
    static let reveal: TimeInterval = 1.1
    static let barStaggerWindow: TimeInterval = 1.2
    static let heatmapSweep: TimeInterval = 1.1
    static let cellSettle: TimeInterval = 0.45
    static let sparklineDraw: TimeInterval = 0.9
    static let pieTick: TimeInterval = 1.4
    static let morph: TimeInterval = 0.5
    static let tooltipFadeOutDelay: TimeInterval = 0.12
    static let tooltipFadeIn: TimeInterval = 0.16
    static let tooltipFadeOut: TimeInterval = 0.12
    static let reducedMotionFade: TimeInterval = 0.12
    static let shimmerSweep: TimeInterval = 1.4

    // The cubic-bezier(0.85, 0, 0.15, 1) curve.
    static let curveX1 = 0.85
    static let curveY1 = 0.0
    static let curveX2 = 0.15
    static let curveY2 = 1.0

    // Spring roles: the crosshair and dot spring at stiffness 300 and damping 30, the tooltip
    // follows with damping 20.
    static let crosshairStiffness = 300.0
    static let crosshairDamping = 30.0
    static let tooltipStiffness = 300.0
    static let tooltipDamping = 20.0

    /// The shared cubic-bezier curve used by the reveal, bar stagger, heatmap sweep, sparkline
    /// draw, morph and shimmer roles.
    static func curve(duration: TimeInterval) -> Animation {
        .timingCurve(curveX1, curveY1, curveX2, curveY2, duration: duration)
    }

    /// A reveal animates over 1100 ms, or snaps to its end state under Reduce Motion.
    static func revealAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : curve(duration: reveal)
    }

    /// Each bar grows for the reveal duration after its stagger delay, and the whole set ends at
    /// the stagger window. Reduce Motion snaps every bar.
    static func barDelay(index: Int, count: Int) -> TimeInterval {
        guard count > 1, index > 0 else { return 0 }
        let spread = max(0, barStaggerWindow - reveal)
        return (Double(min(index, count - 1)) / Double(count - 1)) * spread
    }

    static func barAnimation(index: Int, count: Int, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : curve(duration: reveal).delay(barDelay(index: index, count: count))
    }

    /// Heatmap columns sweep left to right over the sweep window, each cell fading in over the
    /// cell settle time. Reduce Motion fades cells at once.
    static func cellDelay(column: Int, columns: Int) -> TimeInterval {
        guard columns > 1, column > 0 else { return 0 }
        let spread = max(0, heatmapSweep - cellSettle)
        return (Double(min(column, columns - 1)) / Double(columns - 1)) * spread
    }

    static func cellAnimation(column: Int, columns: Int, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : curve(duration: cellSettle).delay(cellDelay(column: column, columns: columns))
    }

    /// A data or range change morphs values and the y domain over 500 ms without replaying the
    /// reveal. Reduce Motion snaps to the new values.
    static func morphAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : curve(duration: morph)
    }

    /// The crosshair and dot spring, skipped under Reduce Motion.
    static func crosshairAnimation(reduceMotion: Bool) -> Animation? {
        guard !reduceMotion else { return nil }
        return .interpolatingSpring(stiffness: crosshairStiffness, damping: crosshairDamping)
    }

    /// The tooltip panel follows the pointer and fades out after a 120 ms delay. Reduce Motion
    /// skips the spring and uses a short fade.
    static func tooltipAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? .easeOut(duration: reducedMotionFade) : .interpolatingSpring(stiffness: tooltipStiffness, damping: tooltipDamping)
    }

    /// The loading skeleton shimmer is a diagonal sweep. Reduce Motion holds it still.
    static func shimmerAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .linear(duration: shimmerSweep).repeatForever(autoreverses: false)
    }
}

// MARK: - 10. CHART COMPONENT METRICS
/// The chart geometry every chart component reads, in unzoomed points. One fixed set of
/// proportions keeps plots, cards and gaps aligned across every chart and window width.
enum MuesliChartMetrics {
    // The fixed plot and grid geometry.
    static var plotMargin: CGFloat { rem(40) }
    static let preferredAspect = 2.0
    static var gridDashOn: CGFloat { rem(4) }
    static var gridDashOff: CGFloat { rem(4) }
    static let gridRowCount = 5

    // Bars.
    static var barCornerRadius: CGFloat { rem(4) }
    static let barSlotInset = 0.16
    static var zeroBarHeight: CGFloat { rem(2) }
    static let dimmedOpacity = 0.3
    static var plotHeight: CGFloat { rem(156) }
    static var plotHeightNarrow: CGFloat { rem(132) }
    static var plotLeadingMargin: CGFloat { rem(36) }
    static var plotTrailingMargin: CGFloat { rem(12) }
    static var plotTopMargin: CGFloat { rem(24) }
    static var axisLabelGap: CGFloat { rem(10) }
    static var axisLabelSize: CGFloat { rem(11) }
    static var chartCardHeight: CGFloat { rem(316) }
    static var chartCardHeightNarrow: CGFloat { rem(284) }
    static var chartCardPadding: CGFloat { rem(20) }
    static var tooltipCornerRadius: CGFloat { rem(8) }

    // Heatmap calendar.
    static var cellHeight: CGFloat { rem(24) }
    static var cellHeightNarrow: CGFloat { rem(20) }
    static var cellGap: CGFloat { rem(4) }
    static var cellCornerRadius: CGFloat { rem(4) }
    static var heatmapWidth: CGFloat { rem(298) }
    static var heatmapWidthNarrow: CGFloat { rem(266) }
    static var heatmapCardWidth: CGFloat { rem(340) }
    static var heatmapCardHeight: CGFloat { rem(316) }
    static var heatmapCardHeightNarrow: CGFloat { rem(176) }
    static var legendSwatchSize: CGFloat { rem(12) }
    static var legendSwatchRadius: CGFloat { rem(3) }
    static var legendGap: CGFloat { rem(4) }
}
