// ───────────────────────────────────────────────────────────────
// MODULE: Animated Backgrounds
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/AnimatedBackgrounds.swift lines 4-574
import AppKit
import SwiftUI

/// The quality tiers of the overlay artwork. A theme draws its full look at the top tier, a
/// cheaper resolution on slower Macs and one still frame when the machine cannot hold the frame
/// budget. The tier read by the overlay is stored in UserDefaults.
enum OverlayArtworkQuality: String, CaseIterable, Hashable, Sendable {
    case full, reduced, still = "static"

    static let defaultsKey = "overlayArtworkQuality"

    var label: String {
        switch self {
        case .full: return "Full"
        case .reduced: return "Reduced"
        case .still: return "Static"
        }
    }

    static func resolved(defaults: UserDefaults = .standard) -> OverlayArtworkQuality {
        guard let raw = defaults.string(forKey: defaultsKey), let value = Self(rawValue: raw) else {
            return .full
        }
        return value
    }

    static func store(_ quality: OverlayArtworkQuality, defaults: UserDefaults = .standard) {
        defaults.set(quality.rawValue, forKey: defaultsKey)
    }

    /// The highest render scale this tier allows, as a fraction of the screen's Retina pixels.
    var shaderScaleCeiling: CGFloat {
        let tokens = TranscriberTheme.ArtworkTokens.self
        switch self {
        case .full: return CGFloat(tokens.shaderScaleFull)
        case .reduced: return CGFloat(tokens.shaderScaleFloor)
        case .still: return 0
        }
    }

    /// Picks a tier from a measured GPU frame time in milliseconds.
    static func tier(forFrameTimeMilliseconds milliseconds: Double) -> OverlayArtworkQuality {
        let tokens = TranscriberTheme.ArtworkTokens.self
        if milliseconds > tokens.shaderSlowFrameMs * 2 { return .still }
        if milliseconds > tokens.shaderSlowFrameMs { return .reduced }
        return .full
    }
}

/// The artwork palette. Overlay artwork reads the theme's own colours while the theme's
/// `artworkUsesThemeColours` flag is on, and the design-system roles when it is off. Chrome never
/// uses this type.
struct OverlayArtworkPalette {
    private let artwork: OverlayThemeArtwork

    init(theme: OverlayTheme) {
        artwork = theme.artwork
    }

    func color(for role: OverlayThemeColourRole) -> Color {
        artwork.color(for: role)
    }

    var background: Color { color(for: .background) }
    var backgroundSecondary: Color { color(for: .backgroundSecondary) }
    var accent: Color { color(for: .accent) }
    var accentText: Color { color(for: .accentText) }
    var text: Color { color(for: .text) }
    var card: Color { color(for: .card) }
    var ink: Color { ThemeRGB(hexInt: TranscriberTheme.backgroundDeepHex).color }
}

/// The colours a Canvas effect paints with, from the theme's artwork palette. The default is the
/// design-system dark palette so a theme with theme colours switched off looks calm and readable.
struct OverlayEffectColors {
    let accentRGB: ThemeRGB
    let textRGB: ThemeRGB
    let backgroundRGB: ThemeRGB
    let backgroundSecondaryRGB: ThemeRGB

    init(theme: OverlayTheme) {
        let artwork = theme.artwork
        accentRGB = artwork.rgb(for: .accent)
        textRGB = artwork.rgb(for: .text)
        backgroundRGB = artwork.rgb(for: .background)
        backgroundSecondaryRGB = artwork.rgb(for: .backgroundSecondary)
    }

    init() {
        self.init(theme: OverlayThemeCatalog.named(OverlayThemeCatalog.defaultThemeID))
    }

    var accent: Color { accentRGB.color }
    var text: Color { textRGB.color }
    var background: Color { backgroundRGB.color }
    var backgroundSecondary: Color { backgroundSecondaryRGB.color }
    var ink: Color { ThemeRGB(hexInt: TranscriberTheme.backgroundDeepHex).color }
    var white: Color { ThemeRGB(red: 1, green: 1, blue: 1).color }

    /// Four curtains around the accent's hue, matching the designed themes' Aurora palette.
    var auroraColors: [Color] {
        [0, 0.27, 0.14, 0.43].map { accentRGB.hueShifted($0, saturation: 0.8, brightness: 0.92).color }
    }

    /// Warm, cool and pink lights from the accent.
    var bokehColors: [Color] {
        [0, 0.52, -0.12].map { accentRGB.hueShifted($0, saturation: 0.65, brightness: 1).color }
    }

    var star: Color {
        let whiteRGB = ThemeRGB(red: 1, green: 1, blue: 1)
        return accentRGB.mixed(with: whiteRGB, amount: 0.25).color
    }

    var mist: Color {
        textRGB.luminance > 0.6 ? textRGB.color : white
    }
}

/// What a Canvas effect needs besides time: the build-up, seconds since the start and colours.
struct OverlayEffectFrame {
    var buildUp: Double = 0
    var since: TimeInterval? = nil
    var colors = OverlayEffectColors()
    /// A flash at the start: rises in an eighth of a second and fades over about two.
    var flare: Double {
        since.map { $0 < 2.5 ? exp(-1.6 * $0) * min(1, $0 * 8) : 0 } ?? 0
    }
}

/// Deterministic pseudo-random number in 0..<1, so stars and drops stay put between frames.
private func overlayRandom(_ index: Int, _ salt: Int) -> Double {
    let x = sin(Double(index) * 12.9898 + Double(salt) * 78.233) * 43758.5453
    return x - floor(x)
}

private extension ThemeRGB {
    func hueShifted(_ by: Double, saturation: Double, brightness: Double) -> ThemeRGB {
        let maxValue = max(red, green, blue)
        let minValue = min(red, green, blue)
        let delta = maxValue - minValue
        var hue: Double = 0
        if delta > 0 {
            if maxValue == red {
                hue = (green - blue) / delta
                if hue < 0 { hue += 6 }
            } else if maxValue == green {
                hue = (blue - red) / delta + 2
            } else {
                hue = (red - green) / delta + 4
            }
            hue /= 6
        }
        let shifted = (hue + by).truncatingRemainder(dividingBy: 1)
        return ThemeRGB(hue: shifted < 0 ? shifted + 1 : shifted, saturation: saturation, brightness: brightness)
    }

    init(hue: Double, saturation: Double, brightness: Double) {
        let h = (hue.truncatingRemainder(dividingBy: 1) + 1).truncatingRemainder(dividingBy: 1) * 6
        let sector = Int(floor(h))
        let fraction = h - Double(sector)
        let p = brightness * (1 - saturation)
        let q = brightness * (1 - saturation * fraction)
        let t = brightness * (1 - saturation * (1 - fraction))
        switch sector % 6 {
        case 0: self.init(red: brightness, green: t, blue: p)
        case 1: self.init(red: q, green: brightness, blue: p)
        case 2: self.init(red: p, green: brightness, blue: t)
        case 3: self.init(red: p, green: q, blue: brightness)
        case 4: self.init(red: t, green: p, blue: brightness)
        default: self.init(red: brightness, green: p, blue: q)
        }
    }

    func mixed(with other: ThemeRGB, amount: Double) -> ThemeRGB {
        let k = min(max(amount, 0), 1)
        return ThemeRGB(
            red: red + (other.red - red) * k,
            green: green + (other.green - green) * k,
            blue: blue + (other.blue - blue) * k
        )
    }
}

/// One of the Canvas animated backgrounds. It animates while `animate` is true and the artwork
/// is live, and draws a fixed frame for renders, previews and the static quality tier.
struct OverlayAnimatedLayer: View {
    let kind: AnimatedKind
    let colors: OverlayEffectColors
    var animate: Bool = true
    var urgency: OverlayUrgency? = nil
    var now: Date? = nil

    var body: some View {
        ZStack {
            switch kind {
            case .scanlines:
                Canvas { context, size in Self.scanGlow(&context, size, colors: colors) }
                moving { context, size, time, frame in
                    Self.scanBand(&context, size, time, colors: colors)
                }
                Canvas { context, size in Self.scanLines(&context, size, colors: colors) }
            case .synthwave:
                moving { context, size, time, frame in
                    Self.synthwave(&context, size, time, buildUp: frame.buildUp, since: frame.since, colors: frame.colors)
                }
                Canvas { context, size in Self.synthGround(&context, size, colors: colors) }
                moving { context, size, time, frame in
                    Self.synthFront(&context, size, time, buildUp: frame.buildUp, since: frame.since, colors: frame.colors)
                }
            default:
                moving { context, size, time, frame in
                    switch kind {
                    case .aurora: Self.aurora(&context, size, time, frame)
                    case .starfield: Self.stars(&context, size, time, frame)
                    case .rain:
                        Self.bokeh(&context, size, time, frame)
                        Self.rain(&context, size, time, frame)
                    case .fog: Self.fog(&context, size, time, frame)
                    case .scanlines, .synthwave, .liquid, .silk, .nebula, .ink, .custom: break
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    /// A layer redrawn every display frame while live, or once at a fixed moment for a still.
    @ViewBuilder
    private func moving(_ draw: @escaping (inout GraphicsContext, CGSize, Double, OverlayEffectFrame) -> Void) -> some View {
        if let fixed = fixedMoment {
            Canvas { context, size in
                var frame = OverlayEffectFrame(colors: colors)
                frame.buildUp = urgency?.level(at: fixed) ?? 0
                frame.since = urgency?.sinceStart(fixed)
                let time = fixed.timeIntervalSinceReferenceDate + (urgency?.extraTime(at: fixed) ?? 0)
                draw(&context, size, time, frame)
            }
        } else if !animate {
            Canvas { context, size in
                var frame = OverlayEffectFrame(colors: colors)
                frame.buildUp = 0
                draw(&context, size, 40, frame)
            }
        } else {
            TimelineView(.animation) { timeline in
                let current = timeline.date
                let time = current.timeIntervalSinceReferenceDate + (urgency?.extraTime(at: current) ?? 0)
                let frame = OverlayEffectFrame(
                    buildUp: urgency?.level(at: current) ?? 0,
                    since: urgency?.sinceStart(current),
                    colors: colors
                )
                Canvas { context, size in draw(&context, size, time, frame) }
            }
        }
    }

    private var fixedMoment: Date? {
        if let now { return now }
        return nil
    }

    /// Drifting curtains of light. They sink and brighten as the start nears and blaze up when it
    /// starts.
    private static func aurora(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, _ frame: OverlayEffectFrame) {
        let curves = frame.colors.auroraColors
        let radius = max(size.width, size.height) * 0.5
        let bright = 1 + 0.6 * frame.buildUp + 1.2 * frame.flare
        context.blendMode = .plusLighter
        for (index, color) in curves.enumerated() {
            let speed = 0.05 + 0.03 * Double(index)
            let phase = Double(index) * 1.7
            let center = CGPoint(
                x: size.width * (0.5 + 0.38 * sin(time * speed + phase)),
                y: size.height * (0.42 - 0.14 * frame.buildUp + 0.3 * cos(time * speed * 1.3 + phase))
            )
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .radialGradient(
                Gradient(colors: [color.opacity(min(1, 0.42 * bright)), color.opacity(0)]),
                center: center,
                startRadius: 0,
                endRadius: radius
            ))
        }
    }

    /// Twinkling stars. Near the start they stretch into warp lines from the middle, then burst.
    private static func stars(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, _ frame: OverlayEffectFrame) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let warp = frame.buildUp * frame.buildUp * 0.06 + frame.flare * 0.5
        let tint = frame.colors.star
        var streaks = Path()
        var buckets = [Path](repeating: Path(), count: 5)
        for index in 0..<260 {
            let x = overlayRandom(index, 1) * size.width
            let y = overlayRandom(index, 2) * size.height
            let side = 0.6 + overlayRandom(index, 3) * 1.8
            let twinkle = 0.25 + 0.75 * (0.5 + 0.5 * sin(time * (0.6 + overlayRandom(index, 4) * 2.2) + overlayRandom(index, 5) * 6.28))
            if warp > 0.004 {
                let dx = x - center.x
                let dy = y - center.y
                streaks.move(to: CGPoint(x: x, y: y))
                streaks.addLine(to: CGPoint(x: x + dx * warp, y: y + dy * warp))
            }
            let bucket = min(4, Int((twinkle - 0.25) / 0.75 * 5))
            buckets[bucket].addEllipse(in: CGRect(x: x, y: y, width: side, height: side))
        }
        for (index, path) in buckets.enumerated() {
            context.fill(path, with: .color(tint.opacity(0.25 + 0.75 * (Double(index) + 0.5) / 5)))
        }
        if warp > 0.004 {
            context.stroke(streaks, with: .color(tint.opacity(min(0.7, 0.25 + warp * 2))), lineWidth: 1.1)
        }
    }

    /// Soft glow in the middle.
    private static func scanGlow(_ context: inout GraphicsContext, _ size: CGSize, colors: OverlayEffectColors) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
            Gradient(colors: [colors.accent.opacity(0.25), .clear]),
            center: center,
            startRadius: 0,
            endRadius: max(size.width, size.height) * 0.6
        ))
    }

    /// A bright band rolling down the screen, like an old CRT.
    private static func scanBand(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, colors: OverlayEffectColors) {
        let bandHeight = size.height * 0.18
        let y = (time * 90).truncatingRemainder(dividingBy: size.height + bandHeight) - bandHeight
        context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: bandHeight)), with: .linearGradient(
            Gradient(colors: [.clear, colors.accent.opacity(0.05), .clear]),
            startPoint: CGPoint(x: 0, y: y),
            endPoint: CGPoint(x: 0, y: y + bandHeight)
        ))
    }

    private static func scanLines(_ context: inout GraphicsContext, _ size: CGSize, colors: OverlayEffectColors) {
        var lines = Path()
        var lineY: CGFloat = 0
        while lineY < size.height {
            lines.addRect(CGRect(x: 0, y: lineY, width: size.width, height: 1))
            lineY += 3
        }
        context.fill(lines, with: .color(colors.ink.opacity(0.35)))
    }

    /// The sun, stars and sky above the horizon. `buildUp` raises the sun and `since` flares it.
    private static func synthwave(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double,
                                  buildUp: Double, since: TimeInterval?, colors: OverlayEffectColors) {
        let flare = since.map { $0 < 2.5 ? exp(-1.6 * $0) * min(1, $0 * 8) : 0 } ?? 0
        let width = size.width
        let height = size.height
        let horizon = height * 0.8
        context.fill(Path(CGRect(x: 0, y: 0, width: width, height: horizon)), with: .linearGradient(
            Gradient(colors: [colors.background, colors.backgroundSecondary, colors.accent]),
            startPoint: .zero,
            endPoint: CGPoint(x: 0, y: horizon)
        ))
        for index in 0..<120 {
            let x = overlayRandom(index, 11) * width
            let y = overlayRandom(index, 12) * horizon * 0.6
            let alpha = 0.2 + 0.6 * (0.5 + 0.5 * sin(time * (0.8 + overlayRandom(index, 13) * 2) + overlayRandom(index, 14) * 6.28))
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.6, height: 1.6)), with: .color(colors.white.opacity(alpha)))
        }
        let radius = min(width, height) * (0.3 + 0.005 * sin(time * 0.8))
        let sunCenter = CGPoint(x: width / 2, y: horizon - radius * (0.35 + 0.4 * buildUp))
        var sun = context
        sun.clip(to: Path(CGRect(x: 0, y: 0, width: width, height: horizon)))
        sun.addFilter(.shadow(color: colors.accent.opacity(0.9), radius: TranscriberTheme.ArtworkTokens.sunGlowRadius
            + TranscriberTheme.ArtworkTokens.sunGlowBuildUpGrowth * buildUp
            + TranscriberTheme.ArtworkTokens.sunGlowFlareGrowth * flare))
        var disc = Path(ellipseIn: CGRect(x: sunCenter.x - radius, y: sunCenter.y - radius, width: radius * 2, height: radius * 2))
        let gapScroll = (time * 6).truncatingRemainder(dividingBy: 22)
        var gaps = Path()
        var gapY = sunCenter.y - radius * 0.15 + gapScroll
        var step: CGFloat = 1
        while gapY < sunCenter.y + radius {
            gaps.addRect(CGRect(x: sunCenter.x - radius, y: gapY, width: radius * 2, height: 2 + step * 2.4))
            gapY += 22
            step += 1
        }
        disc = disc.subtracting(gaps)
        sun.fill(disc, with: .linearGradient(
            Gradient(colors: [colors.accent, colors.backgroundSecondary]),
            startPoint: CGPoint(x: 0, y: sunCenter.y - radius),
            endPoint: CGPoint(x: 0, y: sunCenter.y + radius)
        ))
        if flare > 0.01 {
            var burst = context
            burst.blendMode = .plusLighter
            burst.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
                Gradient(colors: [colors.accent.opacity(0.55 * flare), .clear]),
                center: sunCenter,
                startRadius: 0,
                endRadius: radius * (1.2 + 1.4 * flare)
            ))
        }
    }

    /// The ground and the grid lines running to the vanishing point.
    private static func synthGround(_ context: inout GraphicsContext, _ size: CGSize, colors: OverlayEffectColors) {
        let width = size.width
        let height = size.height
        let horizon = height * 0.8
        context.fill(Path(CGRect(x: 0, y: horizon, width: width, height: height - horizon)), with: .linearGradient(
            Gradient(colors: [colors.backgroundSecondary, colors.background]),
            startPoint: CGPoint(x: 0, y: horizon),
            endPoint: CGPoint(x: 0, y: height)
        ))
        var grid = Path()
        let vanish = CGPoint(x: width / 2, y: horizon)
        for index in -24...24 {
            grid.move(to: vanish)
            grid.addLine(to: CGPoint(x: width / 2 + CGFloat(index) * width / 10, y: height))
        }
        var lines = context
        lines.addFilter(.shadow(color: colors.accent, radius: TranscriberTheme.ArtworkTokens.gridGlowRadius))
        lines.stroke(grid, with: .color(colors.accent.opacity(0.75)), lineWidth: 1.5)
    }

    /// The grid lines rolling toward the viewer, the haze over the horizon and the darkening
    /// behind the text.
    private static func synthFront(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double,
                                   buildUp: Double, since: TimeInterval?, colors: OverlayEffectColors) {
        let flare = since.map { $0 < 2.5 ? exp(-1.6 * $0) * min(1, $0 * 8) : 0 } ?? 0
        let width = size.width
        let height = size.height
        let horizon = height * 0.8
        let phase = (time * 0.45).truncatingRemainder(dividingBy: 1)
        var crisp = Path()
        for index in 0..<16 {
            let z = (Double(index) + 1 - phase) / 16
            let y = horizon + (height - horizon) * pow(z, 2.6)
            context.fill(Path(CGRect(x: 0, y: y - 7, width: width, height: 14)), with: .linearGradient(
                Gradient(colors: [colors.accent.opacity(0), colors.accent.opacity(0.35), colors.accent.opacity(0)]),
                startPoint: CGPoint(x: 0, y: y - 7),
                endPoint: CGPoint(x: 0, y: y + 7)
            ))
            crisp.move(to: CGPoint(x: 0, y: y))
            crisp.addLine(to: CGPoint(x: width, y: y))
        }
        context.stroke(crisp, with: .color(colors.accent.opacity(0.75)), lineWidth: 1.5)
        context.fill(Path(CGRect(x: 0, y: horizon - 40, width: width, height: 80)), with: .linearGradient(
            Gradient(colors: [.clear, colors.accent.opacity(0.35 + 0.25 * buildUp + 0.4 * flare), .clear]),
            startPoint: CGPoint(x: 0, y: horizon - 40),
            endPoint: CGPoint(x: 0, y: horizon + 40)
        ))
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
            Gradient(colors: [colors.ink.opacity(0.45), .clear]),
            center: CGPoint(x: width / 2, y: height / 2),
            startRadius: 0,
            endRadius: max(width, height) * 0.45
        ))
    }

    /// Soft fog banks drifting sideways. They thin as the start nears and part to the sides when it
    /// starts.
    private static func fog(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, _ frame: OverlayEffectFrame) {
        let thin = 1 - 0.6 * frame.buildUp
        let part = frame.since.map { min($0, 5) / 5 } ?? 0
        for index in 0..<7 {
            let speed = 6 + overlayRandom(index, 21) * 10
            let bankWidth = size.width * (0.6 + overlayRandom(index, 22) * 0.6)
            let bankHeight = size.height * (0.12 + overlayRandom(index, 23) * 0.15)
            let span = size.width + bankWidth
            var x = (overlayRandom(index, 24) * span + time * speed).truncatingRemainder(dividingBy: span) - bankWidth
            let mid = x + bankWidth / 2 - size.width / 2
            x += (mid < 0 ? -1 : 1) * size.width * 0.5 * (1 - pow(1 - part, 3))
            let y = size.height * (0.3 + overlayRandom(index, 25) * 0.65) - bankHeight / 2
            var layer = context
            layer.translateBy(x: x + bankWidth / 2, y: y + bankHeight / 2)
            layer.scaleBy(x: 1, y: bankHeight / bankWidth)
            let radius = bankWidth / 2
            layer.fill(Path(ellipseIn: CGRect(x: -radius, y: -radius, width: bankWidth, height: bankWidth)), with: .radialGradient(
                Gradient(colors: [frame.colors.mist.opacity(0.12 * thin), frame.colors.mist.opacity(0)]),
                center: .zero,
                startRadius: 0,
                endRadius: radius
            ))
        }
    }

    /// Out-of-focus lights that slowly pulse and brighten when the meeting starts.
    private static func bokeh(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, _ frame: OverlayEffectFrame) {
        context.blendMode = .plusLighter
        let curves = frame.colors.bokehColors
        let lit: Double = frame.since.map { seconds in
            let on = min(1, seconds / 0.8)
            let flicker = seconds < 0.8 ? (sin(seconds * 60) > 0 ? 1.0 : 0.4) : 1
            return 1 + 1.3 * on * flicker
        } ?? 1 + 0.4 * frame.buildUp
        for index in 0..<26 {
            let radius = 18 + overlayRandom(index, 31) * 50
            let center = CGPoint(x: overlayRandom(index, 32) * size.width, y: size.height * (0.15 + overlayRandom(index, 33) * 0.7))
            let alpha = (0.04 + 0.08 * (0.5 + 0.5 * sin(time * (0.3 + overlayRandom(index, 34)) + overlayRandom(index, 35) * 6.28))) * lit
            let color = curves[index % curves.count]
            context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                         with: .radialGradient(Gradient(colors: [color.opacity(alpha), color.opacity(0)]),
                                               center: center, startRadius: 0, endRadius: radius))
        }
        context.blendMode = .normal
    }

    /// Rain that gets heavier as the start nears.
    private static func rain(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, _ frame: OverlayEffectFrame) {
        var path = Path()
        for index in 0..<(180 + Int(160 * frame.buildUp)) {
            let speed = 0.25 + overlayRandom(index, 1) * 0.35
            let length = 14 + overlayRandom(index, 2) * 26
            let x = overlayRandom(index, 3) * (size.width + 100) - 50
            let phase = (time * speed + overlayRandom(index, 4)).truncatingRemainder(dividingBy: 1)
            let y = phase * (size.height + 100) - 50
            path.move(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x - length * 0.12, y: y + length))
        }
        context.stroke(path, with: .color(frame.colors.white.opacity(0.16)), lineWidth: 1)
    }
}

/// Faint paper texture, drawn once per size.
struct OverlayGrainLayer: View {
    let colors: OverlayEffectColors

    var body: some View {
        Canvas { context, size in
            for index in 0..<2000 {
                let x = overlayRandom(index, 7) * size.width
                let y = overlayRandom(index, 8) * size.height
                let dark = overlayRandom(index, 9) > 0.5
                context.fill(Path(CGRect(x: x, y: y, width: 1.5, height: 1.5)),
                             with: .color(dark ? colors.ink.opacity(0.06) : colors.white.opacity(0.25)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Bundled background pictures looked up in the app resources. Picture themes fall back to the
/// theme palette while no picture is bundled.
enum OverlayBundledBackground {
    static func image(named name: String) -> NSImage? {
        for ext in ["png", "jpg", "jpeg"] {
            if let url = Bundle.module.url(forResource: name, withExtension: ext, subdirectory: "themes"),
               let image = NSImage(contentsOf: url) {
                return image
            }
        }
        return nil
    }
}

/// The desktop behind the veil, blurred by the window server until no text on it can be read.
private struct OverlayDesktopBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .fullScreenUI
        view.blendingMode = .behindWindow
        // The veil takes the keyboard without making the app active, so the blur may not wait for that.
        view.state = .active
        view.appearance = NSAppearance(named: .darkAqua)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

/// The ground under a blur theme, including whether the desktop itself shows through.
enum OverlayDesktopGround: Equatable {
    case blurred(dim: Double)
    case seeThrough(dim: Double)
    case opaque
}

/// The full-window artwork layer behind the meeting card: the theme background, optional effect,
/// tint, grain, vignette and urgency glow. Reduce Motion and the static tier hold every layer
/// still, and a frozen moment produces the same pixels on every render.
struct OverlayBackgroundView: View {
    let theme: OverlayTheme
    var quality: OverlayArtworkQuality = .full
    var animate: Bool = true
    var urgency: OverlayUrgency? = nil
    var now: Date? = nil
    /// The live veil covers a desktop that a blur can show. A picture or a preview has none.
    var coversDesktop = false

    @Environment(\.meetingNowFrozenNow) private var environmentFrozenNow
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var frozenNow: Date? { now ?? environmentFrozenNow }

    /// macOS draws a blur view opaque under Reduce transparency, so that setting dims the sharp
    /// desktop with a plain layer instead. No desktop behind the view keeps the opaque ground.
    static func desktopGround(style: ThemeStyle, coversDesktop: Bool, reduceTransparency: Bool) -> OverlayDesktopGround {
        guard style.background == .blur, coversDesktop else { return .opaque }
        if reduceTransparency {
            return .seeThrough(dim: TranscriberTheme.ArtworkTokens.desktopDimReducedTransparency)
        }
        return .blurred(dim: min(1, max(style.dim, TranscriberTheme.ArtworkTokens.desktopDimFloor)))
    }
    private var moving: Bool {
        OverlayMotion.artworkAnimates(quality: quality, reduceMotion: systemReduceMotion, frozenNow: frozenNow, animate: animate)
    }
    private var palette: OverlayArtworkPalette { OverlayArtworkPalette(theme: theme) }
    private var colors: OverlayEffectColors { OverlayEffectColors(theme: theme) }

    var body: some View {
        ZStack {
            base
            effectLayer
            tintLayer
            if theme.style.grain, quality == .full {
                OverlayGrainLayer(colors: colors)
            }
            vignetteLayer
            if let urgency {
                OverlayUrgencyLayer(urgency: urgency, accent: palette.accent, quality: quality)
            }
        }
        .ignoresSafeArea()
        .clipped()
    }

    @ViewBuilder
    private var base: some View {
        let style = theme.style
        switch style.background {
        case .blur:
            switch Self.desktopGround(style: style, coversDesktop: coversDesktop,
                                      reduceTransparency: reduceTransparency) {
            case .blurred(let dim):
                OverlayDesktopBlur()
                Rectangle().fill(TranscriberTheme.backgroundDeep.opacity(dim))
            case .seeThrough(let dim):
                Rectangle().fill(TranscriberTheme.backgroundDeep.opacity(dim))
            case .opaque:
                Rectangle().fill(TranscriberTheme.backgroundDeep)
            }
        case .solid:
            palette.background
            if style.dim > 0 {
                Rectangle().fill(palette.ink.opacity(style.dim))
            }
        case .gradient:
            let radians = style.angle * .pi / 180
            let dx = sin(radians) / 2
            let dy = -cos(radians) / 2
            LinearGradient(
                colors: [palette.background, palette.backgroundSecondary],
                startPoint: UnitPoint(x: 0.5 - dx, y: 0.5 - dy),
                endPoint: UnitPoint(x: 0.5 + dx, y: 0.5 + dy)
            )
            if style.dim > 0 {
                Rectangle().fill(palette.ink.opacity(style.dim))
            }
        case .image:
            imageLayer(name: style.bundledImage, dim: style.dim)
        }
    }

    @ViewBuilder
    private func imageLayer(name: String?, dim: Double) -> some View {
        if let name, let image = OverlayBundledBackground.image(named: name) {
            GeometryReader { geometry in
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
            }
        } else {
            ZStack {
                palette.ink
                LinearGradient(colors: [palette.accent.opacity(0.35), palette.accent.opacity(0)], startPoint: .top, endPoint: .bottom)
            }
        }
        if dim > 0 {
            Rectangle().fill(palette.ink.opacity(dim))
        }
        RadialGradient(colors: [palette.ink.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: 900)
    }

    @ViewBuilder
    private var effectLayer: some View {
        let effect = theme.style.effect
        if effect != "none", let kind = AnimatedKind(rawValue: effect), kind != .custom {
            if let shader = OverlayShaderKind(kind) {
                OverlayShaderLayer(kind: shader, theme: theme, quality: quality, animate: moving,
                                   urgency: urgency, now: frozenNow)
            } else {
                OverlayAnimatedLayer(kind: kind, colors: colors, animate: moving, urgency: urgency, now: frozenNow)
            }
        }
    }

    @ViewBuilder
    private var tintLayer: some View {
        if theme.style.tintAmount > 0 {
            Rectangle().fill(palette.color(for: .tint))
        }
    }

    @ViewBuilder
    private var vignetteLayer: some View {
        if theme.style.vignette > 0 {
            RadialGradient(
                colors: [.clear, palette.ink.opacity(theme.style.vignette)],
                center: .center,
                startRadius: OverlayArtworkMetrics.vignetteStart,
                endRadius: OverlayArtworkMetrics.vignetteEnd
            )
        }
    }
}

/// Sizes of the artwork layers that are not theme tokens.
enum OverlayArtworkMetrics {
    static var vignetteStart: CGFloat { TranscriberTheme.fixed.rem(250) }
    static var vignetteEnd: CGFloat { TranscriberTheme.fixed.rem(1150) }
    static var sceneInset: CGFloat { TranscriberTheme.fixed.rem(48) }
    static var ringDiameter: CGFloat { TranscriberTheme.fixed.rem(220) }
    static var wideInset: CGFloat { TranscriberTheme.fixed.rem(72) }
    static var bottomClearance: CGFloat { TranscriberTheme.fixed.rem(72) }
    static var gridMargin: CGFloat { TranscriberTheme.fixed.rem(16) }
}
