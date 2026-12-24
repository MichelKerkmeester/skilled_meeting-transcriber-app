// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Theme
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Theme.swift lines 4-243
import AppKit
import CoreText
import SwiftUI

/// The three theme tiers: Veil's fixed designed set, the minimal starting points and the
/// user's own copies and imports. Also ports the theme style shape and the built-in presets
/// from `Sources/Veil/Theme.swift` lines 290-724 onto this app's colour role map.
public enum ThemeTier: String, Codable, CaseIterable, Sendable {
    case designed, minimal, custom

    var label: String {
        switch self {
        case .designed: return "Designed"
        case .minimal: return "Minimal"
        case .custom: return "Mine"
        }
    }
}

enum ButtonShape: String, Codable, CaseIterable, Sendable {
    case pill, rounded, square
}

/// How the secondary overlay buttons are drawn.
enum SecondaryLook: String, Codable, CaseIterable, Sendable {
    case soft, outline, ghost
}

/// How the overlay's pop-up surfaces are drawn: an opaque plate or frosted glass.
enum MenuSurface: String, Codable, CaseIterable, Sendable {
    case solid, glass
}

/// An optional panel behind the meeting text.
enum CardLook: String, Codable, CaseIterable, Sendable {
    case none, glass, solid
}

enum AnimatedKind: String, Codable, CaseIterable, Sendable {
    case aurora, starfield, scanlines, rain, synthwave, fog
    case liquid, silk, nebula, ink
    case custom
}

/// How the meeting overlay is composed. The artwork for each layout lands with the overlay
/// artwork port, while the theme record keeps the layout choice intact.
enum ThemeLayout: String, Codable, CaseIterable, Sendable {
    case classic
    case shell
    case editorial
    case horizon
    case sky
    case breath
    case mission
    case nowPlaying
    case poster
    case invitation
    case observatory
    case scroll
    case grid

    var label: String {
        switch self {
        case .classic: return "Classic"
        case .shell: return "Terminal session"
        case .editorial: return "Editorial page"
        case .horizon: return "Neon horizon"
        case .sky: return "Open sky"
        case .breath: return "Breath"
        case .mission: return "Mission control"
        case .nowPlaying: return "Now playing"
        case .poster: return "Poster"
        case .invitation: return "Invitation"
        case .observatory: return "Observatory"
        case .scroll: return "Scroll"
        case .grid: return "Grid (free-form)"
        }
    }
}

/// How the overlay's content arrives.
enum EntranceStyle: String, Codable, CaseIterable, Sendable {
    case rise, bloom, drift, drop, typewriter
}

enum FontChoice: String, Codable, CaseIterable, Sendable {
    case standard, rounded, serif, mono
    case instrument, fraunces, grotesk, jetbrains, terminal, outfit
    case pingfang, hiragino, mincho

    /// The system design, or the closest one for a bundled face.
    var design: Font.Design {
        switch self {
        case .standard, .grotesk, .outfit, .pingfang, .hiragino: return .default
        case .rounded: return .rounded
        case .serif, .instrument, .fraunces, .mincho: return .serif
        case .mono, .jetbrains, .terminal: return .monospaced
        }
    }

    /// The bundled font family name, or the system family for the CJK choices, or nil for a
    /// system design.
    var face: String? {
        switch self {
        case .standard, .rounded, .serif, .mono: return nil
        case .instrument: return "Instrument Serif"
        case .fraunces: return "Fraunces"
        case .grotesk: return "Space Grotesk"
        case .jetbrains: return "JetBrains Mono"
        case .terminal: return "VT323"
        case .outfit: return "Outfit"
        case .pingfang: return "PingFang SC"
        case .hiragino: return "Hiragino Sans"
        case .mincho: return "Hiragino Mincho ProN"
        }
    }

    var isBundled: Bool {
        guard let face else { return false }
        return ThemeFonts.bundledFamilies.contains(face)
    }

    var label: String {
        switch self {
        case .standard: return "System"
        case .rounded: return "System Rounded"
        case .serif: return "System Serif"
        case .mono: return "System Mono"
        case .instrument: return "Instrument Serif"
        case .fraunces: return "Fraunces"
        case .grotesk: return "Space Grotesk"
        case .jetbrains: return "JetBrains Mono"
        case .terminal: return "VT323 (terminal)"
        case .outfit: return "Outfit"
        case .pingfang: return "PingFang (Chinese)"
        case .hiragino: return "Hiragino Sans (Japanese)"
        case .mincho: return "Hiragino Mincho (Japanese serif)"
        }
    }
}

enum WeightChoice: String, Codable, CaseIterable, Sendable {
    case thin, light, regular, medium, semibold, bold, heavy, black

    var weight: Font.Weight {
        switch self {
        case .thin: return .thin
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        case .heavy: return .heavy
        case Self.black: return Font.Weight.black
        }
    }
}

enum BackgroundKind: String, Codable, CaseIterable, Sendable {
    case blur, solid, gradient, image
}

/// Registers the bundled display faces a ported theme uses for this process. Each face sits
/// beside its OFL text in the app's fonts resource folder.
enum ThemeFonts {
    static let bundledFamilies = [
        "Fraunces", "Instrument Serif", "JetBrains Mono", "Outfit", "Space Grotesk", "VT323",
    ]

    private static let registration: Void = {
        let urls = Bundle.module.urls(forResourcesWithExtension: "ttf", subdirectory: "fonts") ?? []
        guard !urls.isEmpty else { return }
        _ = CTFontManagerRegisterFontURLs(urls as CFArray, .process, true, nil)
    }()

    static func registerIfNeeded() {
        _ = registration
    }
}

// MARK: - COLOUR VALUES

/// A parsed sRGB colour from a theme value or a design role. Chrome never reads a theme RGB.
/// Only the role resolver, overlay artwork and the thumbnail preview do.
struct ThemeRGB: Equatable, Hashable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Parses `#rrggbb` or `rrggbb`. Nil for anything else.
    init?(hex: String?) {
        guard var text = hex?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255.0,
            green: Double((value >> 8) & 0xFF) / 255.0,
            blue: Double(value & 0xFF) / 255.0
        )
    }

    init(hexInt: Int) {
        self.init(
            red: Double((hexInt >> 16) & 0xFF) / 255.0,
            green: Double((hexInt >> 8) & 0xFF) / 255.0,
            blue: Double(hexInt & 0xFF) / 255.0
        )
    }

    var hexInt: Int {
        (Int((red * 255).rounded()) << 16) | (Int((green * 255).rounded()) << 8) | Int((blue * 255).rounded())
    }

    var hexString: String {
        String(format: "#%02X%02X%02X", Int((red * 255).rounded()), Int((green * 255).rounded()), Int((blue * 255).rounded()))
    }

    /// The sRGB luminance Veil uses to tell a light theme from a dark one.
    var luminance: Double {
        0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }

    func color(opacity: Double) -> Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: min(max(opacity, 0), 1))
    }
}

/// The colour roles a theme carries. Chrome resolves every one through the design system
/// role map documented in `design-system/styles/mapping.md`, so a theme can restyle overlay
/// artwork without dragging a theme colour into chrome.
enum OverlayThemeColourRole: String, CaseIterable, Sendable {
    case background, backgroundSecondary, tint, text, accent, accentText, card
}

/// Chrome's colour resolution: always design-system role values, whatever theme is selected.
struct OverlayThemeChrome: Equatable, Sendable {
    /// The design-system role each theme colour role maps to for chrome.
    static let designRoleNames: [OverlayThemeColourRole: String] = [
        .background: "backgroundBase",
        .backgroundSecondary: "backgroundRaised",
        .tint: "backgroundHover",
        .text: "textPrimary",
        .accent: "defaultAccent",
        .accentText: "onAccent",
        .card: "surfacePrimary",
    ]

    private let values: [OverlayThemeColourRole: ThemeRGB]

    private init(values: [OverlayThemeColourRole: ThemeRGB]) {
        self.values = values
    }

    static let designSystem = OverlayThemeChrome(values: [
        .background: ThemeRGB(hexInt: TranscriberTheme.backgroundBaseHex),
        .backgroundSecondary: ThemeRGB(hexInt: TranscriberTheme.backgroundRaisedHex),
        .tint: ThemeRGB(hexInt: TranscriberTheme.backgroundHoverHex),
        .text: ThemeRGB(hexInt: TranscriberTheme.textPrimaryHex),
        .accent: ThemeRGB(hexInt: TranscriberTheme.defaultAccentHex),
        .accentText: ThemeRGB(hexInt: TranscriberTheme.onAccentHex),
        .card: ThemeRGB(hexInt: TranscriberTheme.surfacePrimaryHex),
    ])

    func rgb(for role: OverlayThemeColourRole) -> ThemeRGB {
        values[role] ?? ThemeRGB(red: 0, green: 0, blue: 0)
    }

    func color(for role: OverlayThemeColourRole) -> Color {
        rgb(for: role).color
    }
}

/// The artwork colour resolution: the theme's own palette while the theme's artwork flag is
/// on, and the design-system roles when it is off. Only overlay artwork and its thumbnails
/// read this.
struct OverlayThemeArtwork: Equatable, Sendable {
    let style: ThemeStyle
    let usesThemeColours: Bool
    let chrome: OverlayThemeChrome

    func rgb(for role: OverlayThemeColourRole) -> ThemeRGB {
        guard usesThemeColours else { return chrome.rgb(for: role) }
        let fallback = OverlayThemeChrome.designSystem.rgb(for: role)
        switch role {
        case .background: return ThemeRGB(hex: style.color1) ?? fallback
        case .backgroundSecondary: return ThemeRGB(hex: style.color2) ?? fallback
        case .tint: return ThemeRGB(hex: style.tint) ?? fallback
        case .text: return ThemeRGB(hex: style.text) ?? fallback
        case .accent: return ThemeRGB(hex: style.accent) ?? fallback
        case .accentText: return ThemeRGB(hex: style.accentText) ?? fallback
        case .card: return ThemeRGB(hex: style.cardColor) ?? fallback
        }
    }

    func color(for role: OverlayThemeColourRole) -> Color {
        switch role {
        case .tint: return rgb(for: role).color(opacity: style.tintAmount)
        case .card: return rgb(for: role).color(opacity: style.cardOpacity)
        default: return rgb(for: role).color
        }
    }
}

/// Per-theme flags. Chrome always follows the design tokens and cannot be switched off by a
/// theme, while overlay artwork may use the theme's own colours when its flag is on.
struct OverlayThemeFlags: Equatable, Sendable {
    let chromeOnDesignTokens: Bool
    let artworkUsesThemeColours: Bool

    init(artworkUsesThemeColours: Bool = true) {
        self.chromeOnDesignTokens = true
        self.artworkUsesThemeColours = artworkUsesThemeColours
    }
}

// MARK: - STYLE

/// Everything a theme carries, stored as JSON and shared as a `.veiltheme` file. Colours are
/// `#rrggbb` strings resolved through `OverlayThemeChrome` for chrome and `OverlayThemeArtwork`
/// for overlay artwork. Fields for effects owned by later port phases are absent here and
/// ignored tolerantly when a Veil theme file carries them.
public struct ThemeStyle: Codable, Equatable, Sendable {
    public init() {}

    var background = BackgroundKind.blur
    var color1 = "#101216"
    var color2 = "#2A1E4A"
    var angle: Double = 180
    var dim: Double = 0.55
    var tint = "#4A6CFF"
    var tintAmount: Double = 0
    var vignette: Double = 0
    var grain = false
    var effect = "none"
    var drift = false
    var parallax = true
    var cursorLight = true
    var bundledImage: String? = nil

    var text = "#FFFFFF"
    var font = FontChoice.standard
    var countdownFont = FontChoice.rounded
    var weight = WeightChoice.bold
    var titleSize: Double = 60
    var uppercase = false
    var tracking: Double = 0
    var leading = false
    var cursor = false

    var accent = "#FFFFFF"
    var accentText = "#000000"
    var shape = ButtonShape.pill
    var secondary = SecondaryLook.soft
    var buttonSize: Double = 1
    var glow: Double = 0
    var countdownAccent = false

    var card = CardLook.none
    var cardColor = "#000000"
    var cardOpacity: Double = 0.35
    var cardRadius: Double = 28
    var hints = true
    var reactive = true
    var crt = false
    var entrance = EntranceStyle.rise
    var layout: ThemeLayout? = nil
    var menus: MenuSurface? = nil
    /// The theme's chime name played when the sound choice is the theme's own sound.
    var sound: String? = nil

    /// A light theme is a light ground with dark text. The app is dark only, so the codec
    /// refuses one and the library never stores one.
    public var isLight: Bool {
        let value = ThemeRGB(hex: text) ?? ThemeRGB(hex: "#FFFFFF") ?? ThemeRGB(red: 1, green: 1, blue: 1)
        return value.luminance < 0.5
    }

    func theme(id: String, name: String, tier: ThemeTier = .minimal) -> OverlayTheme {
        let json = (try? Self.keyEncoder.encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? ""
        return OverlayTheme(id: id, name: name, tier: tier, style: self, styleKey: id + json)
    }

    private static let keyEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return encoder
    }()

    struct Preset: Equatable, Sendable {
        let id: String
        let name: String
        let style: ThemeStyle
    }

    private static func make(_ edit: (inout ThemeStyle) -> Void) -> ThemeStyle {
        var style = ThemeStyle()
        edit(&style)
        return style
    }

    /// The designed themes kept on this dark-only port. Paper and Ink Wash are light themes
    /// and stay out per the operator's dark-only decision.
    static let designedPresets: [Preset] = [
        Preset(id: "aurora", name: "Aurora", style: make {
            $0.background = .solid; $0.color1 = "#050812"; $0.dim = 0; $0.effect = "aurora"
            $0.accent = "#73FFC7"; $0.font = .rounded; $0.glow = 1
            $0.entrance = .bloom
            $0.sound = "Bells"
            $0.layout = .sky; $0.titleSize = 96
        }),
        Preset(id: "synthwave", name: "Synthwave", style: make {
            $0.background = .solid; $0.color1 = "#0D031F"; $0.dim = 0; $0.effect = "synthwave"
            $0.accent = "#FF38AD"; $0.accentText = "#FFFFFF"
            $0.countdownFont = .mono; $0.weight = .heavy; $0.secondary = .outline; $0.glow = 1
            $0.entrance = .drop
            $0.font = .grotesk
            $0.sound = "Neon arp"
            $0.crt = true
            $0.layout = .horizon; $0.titleSize = 92
        }),
        Preset(id: "terminal", name: "Terminal", style: make {
            $0.background = .solid; $0.color1 = "#030A05"; $0.dim = 0; $0.effect = "scanlines"
            $0.accent = "#4DFF73"; $0.text = "#4DFF73"
            $0.font = .terminal; $0.countdownFont = .terminal; $0.weight = .regular; $0.titleSize = 76
            $0.shape = .square; $0.secondary = .outline; $0.glow = 1; $0.cursor = true
            $0.entrance = .typewriter
            $0.sound = "Terminal"
            $0.crt = true
            $0.layout = .shell; $0.titleSize = 72
        }),
        Preset(id: "zen", name: "Zen", style: make {
            $0.background = .image; $0.bundledImage = "zen"; $0.drift = true; $0.dim = 0.12; $0.effect = "fog"
            $0.accent = "#EDE6D6"; $0.accentText = "#26262B"
            $0.font = .fraunces; $0.countdownFont = .serif; $0.weight = .regular
            $0.entrance = .drift
            $0.sound = "Singing bowl"
            $0.layout = .breath; $0.titleSize = 48; $0.secondary = .ghost
        }),
        Preset(id: "space", name: "Deep Space", style: make {
            $0.background = .image; $0.bundledImage = "space"; $0.drift = true; $0.dim = 0.2; $0.effect = "starfield"
            $0.accent = "#B8C2FF"; $0.weight = .light; $0.glow = 1
            $0.entrance = .drift
            $0.sound = "Beacon"
            $0.layout = .mission; $0.titleSize = 64; $0.countdownFont = .jetbrains
        }),
        Preset(id: "lofi", name: "Lo-fi Rain", style: make {
            $0.background = .image; $0.bundledImage = "lofi"; $0.drift = false; $0.parallax = false
            $0.dim = 0.08; $0.effect = "none"
            $0.accent = "#FFB86B"; $0.font = .rounded
            $0.sound = "Rhodes"
            $0.layout = .nowPlaying; $0.titleSize = 44
        }),
        Preset(id: "molten", name: "Molten", style: make {
            $0.background = .solid; $0.color1 = "#14081F"; $0.color2 = "#4A1C7A"; $0.dim = 0; $0.effect = "liquid"
            $0.accent = "#FF7AB6"; $0.accentText = "#1A0716"; $0.font = .outfit; $0.glow = 0.6
            $0.entrance = .bloom
            $0.sound = "Marimba"
            $0.layout = .poster; $0.titleSize = 108
        }),
        Preset(id: "silk", name: "Silk", style: make {
            $0.background = .solid; $0.color1 = "#070B18"; $0.color2 = "#1F2D55"; $0.dim = 0; $0.effect = "silk"
            $0.accent = "#EAD9B5"; $0.accentText = "#141824"; $0.font = .instrument; $0.countdownFont = .serif
            $0.weight = .regular; $0.secondary = .ghost; $0.entrance = .drift; $0.titleSize = 64
            $0.sound = "Harp"
            $0.layout = .invitation
        }),
        Preset(id: "nebula", name: "Nebula", style: make {
            $0.background = .solid; $0.color1 = "#03030A"; $0.color2 = "#3B1A70"; $0.dim = 0; $0.effect = "nebula"
            $0.accent = "#9FB4FF"; $0.weight = .light; $0.uppercase = true; $0.tracking = 6; $0.titleSize = 52
            $0.glow = 1; $0.secondary = .outline; $0.entrance = .bloom
            $0.font = .grotesk
            $0.sound = "Shimmer"
            $0.layout = .observatory
        }),
        Preset(id: "dashboard", name: "Dashboard", style: make {
            $0.background = .gradient; $0.color1 = "#0A1020"; $0.color2 = "#1A2C52"; $0.angle = 160; $0.dim = 0
            $0.vignette = 0.35; $0.accent = "#7CC4FF"; $0.accentText = "#06101F"
            $0.font = .grotesk; $0.countdownFont = .jetbrains; $0.weight = .bold; $0.titleSize = 76
            $0.shape = .rounded; $0.secondary = .outline; $0.glow = 0.3; $0.countdownAccent = true
            $0.entrance = .rise
            $0.sound = "Marimba"
            $0.layout = .grid
        }),
    ]

    /// The minimal starting themes kept on this dark-only port. Daylight is a light theme and
    /// the picture theme waits for overlay artwork, so both stay out.
    static let presets: [Preset] = [
        Preset(id: "midnight", name: "Midnight", style: ThemeStyle()),
        Preset(id: "ink", name: "Ink", style: make {
            $0.background = .solid
            $0.color1 = "#0D0E11"
            $0.dim = 0
            $0.text = "#F2F2F2"
            $0.accent = "#7C8CFF"
            $0.accentText = "#FFFFFF"
            $0.countdownFont = .mono
            $0.weight = .medium
            $0.shape = .rounded
            $0.secondary = .outline
        }),
        Preset(id: "dusk", name: "Dusk", style: make {
            $0.background = .gradient
            $0.color1 = "#3A1F5C"
            $0.color2 = "#0C1030"
            $0.dim = 0
            $0.accent = "#FFB36B"
            $0.accentText = "#1A1020"
            $0.font = .rounded
            $0.glow = 0.5
        }),
    ]

    /// Decodes a style from loose JSON: missing fields take defaults, then every value is
    /// checked and clamped, so a hand-edited or hostile file cannot produce a broken theme.
    public static func lenient(_ json: [String: Any]) -> ThemeStyle? {
        var json = json
        func dropUnrecognized(_ key: String, valid: (String) -> Bool) {
            guard let raw = json[key] else { return }
            if raw is NSNull || !valid(raw as? String ?? "") {
                json[key] = nil
            }
        }
        dropUnrecognized("background") { BackgroundKind(rawValue: $0) != nil }
        dropUnrecognized("font") { FontChoice(rawValue: $0) != nil }
        dropUnrecognized("countdownFont") { FontChoice(rawValue: $0) != nil }
        dropUnrecognized("weight") { WeightChoice(rawValue: $0) != nil }
        dropUnrecognized("shape") { ButtonShape(rawValue: $0) != nil }
        dropUnrecognized("secondary") { SecondaryLook(rawValue: $0) != nil }
        dropUnrecognized("card") { CardLook(rawValue: $0) != nil }
        dropUnrecognized("entrance") { EntranceStyle(rawValue: $0) != nil }
        dropUnrecognized("layout") { ThemeLayout(rawValue: $0) != nil }
        dropUnrecognized("menus") { MenuSurface(rawValue: $0) != nil }
        guard let base = try? JSONSerialization.jsonObject(with: JSONEncoder().encode(ThemeStyle())) as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: base.merging(json) { _, new in new }),
              let style = try? JSONDecoder().decode(ThemeStyle.self, from: data)
        else { return nil }
        return style.sanitised()
    }

    public func sanitised() -> ThemeStyle {
        var style = self
        let defaults = ThemeStyle()
        func clamp(_ value: Double, _ range: ClosedRange<Double>) -> Double {
            value.isFinite ? min(max(value, range.lowerBound), range.upperBound) : range.lowerBound
        }
        func hex(_ value: String, _ fallback: String) -> String {
            ThemeRGB(hex: value) != nil ? value : fallback
        }
        style.angle = clamp(style.angle, 0...360)
        style.dim = clamp(style.dim, 0...0.9)
        style.tintAmount = clamp(style.tintAmount, 0...0.8)
        style.vignette = clamp(style.vignette, 0...1)
        style.titleSize = clamp(style.titleSize, 36...110)
        style.tracking = clamp(style.tracking, -3...12)
        style.buttonSize = clamp(style.buttonSize, 0.6...1.4)
        style.glow = clamp(style.glow, 0...1)
        style.cardOpacity = clamp(style.cardOpacity, 0...1)
        style.cardRadius = clamp(style.cardRadius, 0...60)
        style.color1 = hex(style.color1, defaults.color1)
        style.color2 = hex(style.color2, defaults.color2)
        style.tint = hex(style.tint, defaults.tint)
        style.text = hex(style.text, defaults.text)
        style.accent = hex(style.accent, defaults.accent)
        style.accentText = hex(style.accentText, defaults.accentText)
        style.cardColor = hex(style.cardColor, defaults.cardColor)
        if style.effect != "none" && AnimatedKind(rawValue: style.effect) == nil {
            style.effect = "none"
        }
        if let image = style.bundledImage, !["zen", "space", "lofi"].contains(image) {
            style.bundledImage = nil
        }
        if let sound = style.sound, !OverlaySounds.isKnown(sound) {
            style.sound = nil
        }
        return style
    }
}

// MARK: - THEME

/// A theme ready to use: its tier, its style data and its per-theme flags. Chrome reads
/// `chrome`, which always resolves through the design-system role map, never the theme's own
/// colours. Overlay artwork reads `artwork` behind the theme's artwork flag.
public struct OverlayTheme: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let tier: ThemeTier
    public let style: ThemeStyle
    /// Changes whenever the look changes, so a thumbnail cache key follows the edits.
    let styleKey: String
    var flags: OverlayThemeFlags = OverlayThemeFlags()

    var isLight: Bool { style.isLight }

    /// The chrome palette. Every role is a design-system value, whatever the theme carries.
    var chrome: OverlayThemeChrome { .designSystem }

    /// The artwork palette. Only overlay artwork and its thumbnails read this.
    var artwork: OverlayThemeArtwork {
        OverlayThemeArtwork(style: style, usesThemeColours: flags.artworkUsesThemeColours, chrome: chrome)
    }

    var key: String { styleKey.isEmpty ? id : styleKey }

    /// The theme as a `.veiltheme` file.
    var exportData: Data? {
        ThemeSharing.fileData(name: name, style: style)
    }

    func withFlags(_ flags: OverlayThemeFlags) -> OverlayTheme {
        var theme = self
        theme.flags = flags
        return theme
    }

    /// The theme's font for overlay artwork text: its bundled face when it names one, else the
    /// system design. Chrome never calls this.
    func uiFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        if let face = style.font.face, style.font.isBundled {
            ThemeFonts.registerIfNeeded()
            return .custom(face, size: size).weight(weight)
        }
        return .system(size: size, weight: weight, design: style.font.design)
    }

    func countdownUIFont(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        if let face = style.countdownFont.face, style.countdownFont.isBundled {
            ThemeFonts.registerIfNeeded()
            return .custom(face, size: size).weight(weight)
        }
        return .system(size: size, weight: weight, design: style.countdownFont.design)
    }
}

// MARK: - CATALOG AND LIBRARY

public enum OverlayThemeCatalog {
    /// The UserDefaults key for the selected theme id.
    static let selectionKey = "overlayTheme"
    public static let defaultThemeID = "midnight"

    public static let designed: [OverlayTheme] = ThemeStyle.designedPresets.map {
        $0.style.theme(id: $0.id, name: $0.name, tier: .designed)
    }

    public static let minimal: [OverlayTheme] = ThemeStyle.presets.map {
        $0.style.theme(id: $0.id, name: $0.name, tier: .minimal)
    }

    public static var builtIn: [OverlayTheme] { minimal + designed }
    static var builtInIDs: Set<String> { Set(builtIn.map(\.id)) }

    static func customThemes(defaults: UserDefaults = .standard) -> [OverlayTheme] {
        OverlayThemeLibrary.load(defaults: defaults).map {
            $0.style.theme(id: $0.id, name: $0.name, tier: .custom)
        }
    }

    public static func all(defaults: UserDefaults = .standard) -> [OverlayTheme] {
        minimal + designed + customThemes(defaults: defaults)
    }

    public static func named(_ id: String, defaults: UserDefaults = .standard) -> OverlayTheme {
        if id.hasPrefix("my-"), let mine = customThemes(defaults: defaults).first(where: { $0.id == id }) {
            return mine
        }
        if let theme = minimal.first(where: { $0.id == id }) { return theme }
        if let theme = designed.first(where: { $0.id == id }) { return theme }
        return minimal.first { $0.id == defaultThemeID } ?? builtIn[0]
    }

    public static func selectedID(defaults: UserDefaults = .standard) -> String {
        let stored = defaults.string(forKey: selectionKey) ?? defaultThemeID
        return all(defaults: defaults).contains { $0.id == stored } ? stored : defaultThemeID
    }

    @discardableResult
    public static func setSelected(_ id: String, defaults: UserDefaults = .standard) -> Bool {
        guard all(defaults: defaults).contains(where: { $0.id == id }) else { return false }
        defaults.set(id, forKey: selectionKey)
        return true
    }

    static func selectedTheme(defaults: UserDefaults = .standard) -> OverlayTheme {
        named(selectedID(defaults: defaults), defaults: defaults)
    }
}

/// One of the user's own themes, stored as one JSON array under `OverlayThemeLibrary.key`.
struct CustomOverlayTheme: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var style: ThemeStyle
    var updatedAt: Double? = nil
}

/// The user's own themes. Local only: no sync and no network call leaves this Mac.
public enum OverlayThemeLibrary {
    static let key = "overlayThemeLibrary"

    static var nowMs: Double { (Date().timeIntervalSince1970 * 1000).rounded() }

    static func load(defaults: UserDefaults = .standard) -> [CustomOverlayTheme] {
        decode(defaults.data(forKey: key) ?? Data())
    }

    static func decode(_ data: Data) -> [CustomOverlayTheme] {
        guard let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return [] }
        return list.compactMap { entry in
            guard let id = entry["id"] as? String, let name = entry["name"] as? String,
                  let styleJSON = entry["style"] as? [String: Any],
                  let style = ThemeStyle.lenient(styleJSON), !style.isLight
            else { return nil }
            return CustomOverlayTheme(id: id, name: name, style: style, updatedAt: entry["updatedAt"] as? Double)
        }
    }

    static func save(_ themes: [CustomOverlayTheme], defaults: UserDefaults = .standard) {
        defaults.set((try? JSONEncoder().encode(themes)) ?? Data(), forKey: key)
    }

    /// Adds a theme and returns its new id. A light style is refused with nil.
    @discardableResult
    public static func add(name: String, style: ThemeStyle, defaults: UserDefaults = .standard) -> String? {
        let clean = style.sanitised()
        guard !clean.isLight else { return nil }
        var all = load(defaults: defaults)
        let id = "my-" + UUID().uuidString.prefix(8).lowercased()
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        all.append(CustomOverlayTheme(
            id: id,
            name: uniqueName(trimmed.isEmpty ? "Imported theme" : trimmed, in: all),
            style: clean,
            updatedAt: nowMs
        ))
        save(all, defaults: defaults)
        return id
    }

    public static func update(_ id: String, style: ThemeStyle? = nil, name: String? = nil,
                              defaults: UserDefaults = .standard) {
        var all = load(defaults: defaults)
        guard let index = all.firstIndex(where: { $0.id == id }) else { return }
        if let style {
            let clean = style.sanitised()
            guard !clean.isLight else { return }
            all[index].style = clean
        }
        if let name, !name.trimmingCharacters(in: .whitespaces).isEmpty {
            all[index].name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        all[index].updatedAt = nowMs
        save(all, defaults: defaults)
    }

    public static func delete(_ id: String, defaults: UserDefaults = .standard) {
        save(load(defaults: defaults).filter { $0.id != id }, defaults: defaults)
    }

    /// "Dusk", "Dusk 2", "Dusk 3" and so on.
    static func uniqueName(_ base: String, in all: [CustomOverlayTheme]) -> String {
        let names = Set(all.map(\.name))
        guard names.contains(base) else { return base }
        var number = 2
        while names.contains("\(base) \(number)") { number += 1 }
        return "\(base) \(number)"
    }
}
