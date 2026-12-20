// ───────────────────────────────────────────────────────────────
// MODULE: Design Token Export Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import MuesliNativeApp

/// Swift stays the source of the tokens. The design system publishes a copy in the W3C design
/// tokens format, laid out as Figma variable collections, so a designer can import it and the HTML
/// catalogue can read it. The copy is built here from the theme the app resolves and compared byte
/// for byte with the committed file, so a theme change and its token change land in one commit.
@MainActor
@Suite("Design token export", .serialized)
struct DesignTokenExportTests {
    /// The regenerate command a failing comparison prints.
    static let regenerate = "MUESLI_WRITE_TOKENS=1 swift test --package-path app/muesli-native --filter DesignTokenExportTests"

    // MARK: - Ordered JSON

    /// A JSON value that keeps its keys in the order they were written, so the file reads in the
    /// theme's own order and the comparison is byte for byte.
    indirect enum Node: Equatable {
        case object([(String, Node)])
        case string(String)
        case number(Double)
        case array([Node])

        static func == (lhs: Node, rhs: Node) -> Bool { lhs.json() == rhs.json() }

        func json(indent: Int = 0) -> String {
            let pad = String(repeating: "  ", count: indent)
            switch self {
            case .string(let text): return Self.quoted(text)
            case .number(let value): return Self.format(value)
            case .array(let items): return "[" + items.map { $0.json() }.joined(separator: ", ") + "]"
            case .object(let pairs):
                guard !pairs.isEmpty else { return "{}" }
                let inner = String(repeating: "  ", count: indent + 1)
                let body = pairs.map { "\(inner)\(Self.quoted($0.0)): \($0.1.json(indent: indent + 1))" }
                return "{\n" + body.joined(separator: ",\n") + "\n\(pad)}"
            }
        }

        /// Four decimals at most and no trailing zeros, so a value never reads 0.18999999.
        static func format(_ value: Double) -> String {
            if value == value.rounded() { return String(Int(value)) }
            var text = String(format: "%.4f", value)
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
            return text
        }

        static func quoted(_ text: String) -> String {
            var out = "\""
            for scalar in text.unicodeScalars {
                switch scalar {
                case "\"": out += "\\\""
                case "\\": out += "\\\\"
                case "\n": out += "\\n"
                default: out.unicodeScalars.append(scalar)
                }
            }
            return out + "\""
        }
    }

    // MARK: - What the theme exports

    /// The primitive tier, by its Swift name without the `Hex` suffix.
    static let primitives: [(name: String, hex: Int)] = [
        ("warmVoid", MuesliPalette.warmVoidHex), ("warmInk", MuesliPalette.warmInkHex),
        ("warmObsidian", MuesliPalette.warmObsidianHex), ("warmHover", MuesliPalette.warmHoverHex),
        ("warmGraphite", MuesliPalette.warmGraphiteHex), ("warmSelected", MuesliPalette.warmSelectedHex),
        ("warmListHairline", MuesliPalette.warmListHairlineHex), ("slate", MuesliPalette.slateHex),
        ("iron", MuesliPalette.ironHex), ("ash", MuesliPalette.ashHex), ("smoke", MuesliPalette.smokeHex),
        ("liftedSmoke", MuesliPalette.liftedSmokeHex), ("white", MuesliPalette.whiteHex),
        ("textSecondary", MuesliPalette.textSecondaryHex), ("mist", MuesliPalette.mistHex),
        ("joinSecondary", MuesliPalette.joinSecondaryHex), ("coral", MuesliPalette.coralHex),
        ("amber", MuesliPalette.amberHex), ("successGreen", MuesliPalette.successGreenHex),
        ("infoBlue", MuesliPalette.infoBlueHex), ("progressBlue", MuesliPalette.progressBlueHex),
        ("claudeBrand", MuesliPalette.claudeBrandHex), ("feedbackBackdrop", MuesliPalette.feedbackBackdropHex),
        ("feedbackClickBlue", MuesliPalette.feedbackClickBlueHex), ("feedbackInkRed", MuesliPalette.feedbackInkRedHex),
        ("voidBlack", MuesliPalette.voidBlackHex),
    ]

    /// Every color role a screen reads, in the theme's order. Each one is resolved the way the
    /// app draws it, so a derived role such as `accentText` exports the value on screen.
    static var colorRoles: [(name: String, color: Color)] {
        [
            ("backgroundDeep", MuesliTheme.backgroundDeep), ("backgroundBase", MuesliTheme.backgroundBase),
            ("backgroundRaised", MuesliTheme.backgroundRaised), ("backgroundHover", MuesliTheme.backgroundHover),
            ("surfacePrimary", MuesliTheme.surfacePrimary), ("surfaceSelected", MuesliTheme.surfaceSelected),
            ("surfaceBorder", MuesliTheme.surfaceBorder), ("borderStrong", MuesliTheme.borderStrong),
            ("listHairline", MuesliTheme.listHairline), ("listBorder", MuesliTheme.listBorder),
            ("listIron", MuesliTheme.listIron), ("listAsh", MuesliTheme.listAsh),
            ("textPrimary", MuesliTheme.textPrimary), ("textSecondary", MuesliTheme.textSecondary),
            ("textTertiary", MuesliTheme.textTertiary), ("textPlaceholder", MuesliTheme.textPlaceholder),
            ("defaultAccent", MuesliTheme.defaultAccent), ("accent", MuesliTheme.accent),
            ("toggleAccent", MuesliTheme.toggleAccent), ("onAccent", MuesliTheme.onAccent),
            ("accentText", MuesliTheme.accentText), ("accentStateShade", MuesliTheme.accentStateShade),
            ("accentSubtle", MuesliTheme.accentSubtle), ("searchHighlight", MuesliTheme.searchHighlight),
            ("chatScrim", MuesliTheme.chatScrim),
            ("chartGrid", MuesliTheme.chartGrid), ("chartAxisLabel", MuesliTheme.chartAxisLabel),
            ("chartCrosshair", MuesliTheme.chartCrosshair), ("chartSeries", MuesliTheme.chartSeries),
            ("chartSequential1", MuesliTheme.chartSequential1), ("chartSequential2", MuesliTheme.chartSequential2),
            ("chartSequential3", MuesliTheme.chartSequential3), ("chartSequential4", MuesliTheme.chartSequential4),
            ("chartSequential5", MuesliTheme.chartSequential5),
            ("recording", MuesliTheme.recording), ("transcribing", MuesliTheme.transcribing),
            ("success", MuesliTheme.success), ("info", MuesliTheme.info),
            ("claudeBrand", MuesliTheme.claudeBrand),
            ("storageDatabase", MuesliTheme.storageDatabase), ("storageWaveformCache", MuesliTheme.storageWaveformCache),
            ("storageOther", MuesliTheme.storageOther), ("suggestionProgress", MuesliTheme.suggestionProgress),
            ("recordingFill", MuesliTheme.recordingFill), ("onRecordingFill", MuesliTheme.onRecordingFill),
            ("onSuccess", MuesliTheme.onSuccess), ("joinAction", MuesliTheme.joinAction),
            ("joinActionSecondary", MuesliTheme.joinActionSecondary), ("onJoinAction", MuesliTheme.onJoinAction),
            ("destructiveText", MuesliTheme.destructiveText), ("successText", MuesliTheme.successText),
            ("warningText", MuesliTheme.warningText), ("warningBorder", MuesliTheme.warningBorder),
            ("shadow", MuesliTheme.shadow),
        ]
    }

    /// The opacity roles, so a tint in Figma carries the strength the app draws.
    static let opacities: [(name: String, value: Double)] = [
        ("surfaceBorderAlpha", Double(MuesliTheme.surfaceBorderAlpha)),
        ("borderStrongAlpha", Double(MuesliTheme.borderStrongAlpha)),
        ("accentTintRest", MuesliTheme.accentTintRest), ("accentTintHover", MuesliTheme.accentTintHover),
        ("accentTintPressed", MuesliTheme.accentTintPressed), ("accentShadeHover", MuesliTheme.accentShadeHover),
        ("accentShadePressed", MuesliTheme.accentShadePressed),
        ("stateOverlayHover", MuesliTheme.stateOverlayHover),
        ("stateOverlayPressed", MuesliTheme.stateOverlayPressed),
        ("searchHighlightOpacity", MuesliTheme.searchHighlightOpacity),
        ("chatScrimOpacity", MuesliTheme.chatScrimOpacity),
        ("warningTintRest", MuesliTheme.warningTintRest),
        ("destructiveTintRest", MuesliTheme.destructiveTintRest), ("destructiveTintHover", MuesliTheme.destructiveTintHover),
        ("destructiveTintPressed", MuesliTheme.destructiveTintPressed),
        ("opacityFaint", MuesliTheme.opacityFaint), ("opacitySubtle", MuesliTheme.opacitySubtle),
        ("opacityLight", MuesliTheme.opacityLight), ("opacityMedium", MuesliTheme.opacityMedium),
        ("opacityStrong", MuesliTheme.opacityStrong), ("opacityHeavy", MuesliTheme.opacityHeavy),
    ]

    /// Lengths at actual size. Figma has no zoom, so the export is the 100 percent scale.
    static var lengths: [(group: String, name: String, value: CGFloat)] {
        let m = MuesliMetrics.fixed
        return [
            ("spacing", "spacing2", m.spacing2), ("spacing", "spacing3", m.spacing3),
            ("spacing", "spacing4", m.spacing4), ("spacing", "spacing5", m.spacing5),
            ("spacing", "spacing6", m.spacing6),
            ("spacing", "spacing8", m.spacing8), ("spacing", "spacing9", m.spacing9),
            ("spacing", "spacing10", m.spacing10), ("spacing", "spacing12", m.spacing12),
            ("spacing", "spacing14", m.spacing14),
            ("spacing", "spacing16", m.spacing16), ("spacing", "spacing20", m.spacing20),
            ("spacing", "spacing24", m.spacing24), ("spacing", "spacing32", m.spacing32),
            ("radius", "cornerMicro", m.cornerMicro), ("radius", "cornerTiny", m.cornerTiny),
            ("radius", "cornerSmall", m.cornerSmall),
            ("radius", "cornerSelection", m.cornerSelection),
            ("radius", "cornerMedium", m.cornerMedium), ("radius", "cornerPanel", m.cornerPanel),
            ("radius", "cornerLarge", m.cornerLarge), ("radius", "cornerXL", m.cornerXL),
            ("size", "controlHeight", m.controlHeight), ("size", "compactControlHeight", m.compactControlHeight),
            ("size", "hairline", m.hairline), ("size", "focusRingWidth", m.focusRingWidth),
            ("size", "focusRingGap", m.focusRingGap), ("size", "glyphSmall", m.glyphSmall),
            ("size", "glyphMedium", m.glyphMedium), ("size", "glyphLarge", m.glyphLarge),
            ("size", "glyphDisplay", m.glyphDisplay),
            ("layout", "pageTop", m.pageTop), ("layout", "pageInset", m.pageInset),
            ("layout", "readingWidth", m.readingWidth), ("layout", "editorColumnMaxWidth", m.editorColumnMaxWidth),
            ("layout", "pageMaxWidth", m.pageMaxWidth), ("layout", "pageWideMaxWidth", m.pageWideMaxWidth),
            ("setup", "setupContentWidth", m.setupContentWidth),
            ("setup", "setupContentTopPadding", m.setupContentTopPadding),
            ("setup", "setupCardVerticalPadding", m.setupCardVerticalPadding),
            ("setup", "setupCheckboxSize", m.setupCheckboxSize),
            ("setup", "setupCheckboxCheckSize", m.setupCheckboxCheckSize),
            ("setup", "setupCheckboxCorner", m.setupCheckboxCorner),
            ("setup", "setupRadioSize", m.setupRadioSize),
            ("setup", "setupRadioDotSize", m.setupRadioDotSize),
            ("setup", "setupDownloadGlyphSize", m.setupDownloadGlyphSize),
            ("setup", "setupLiveDotSize", m.setupLiveDotSize),
            ("setup", "setupChipRowGap", m.setupChipRowGap),
            ("setup", "setupWaveformHeight", m.setupWaveformHeight),
            ("setup", "setupWaveformBarWidth", m.setupWaveformBarWidth),
            ("setup", "setupWaveformPitch", m.setupWaveformPitch),
            ("setup", "setupWaveformCorner", m.setupWaveformCorner),
            ("setup", "setupWaveformMinHeight", m.setupWaveformMinHeight),
            ("chat", "chatSidebarWidth", MuesliChatLayout.sidebarWidth),
            ("chat", "chatConversationMinimumWidth", MuesliChatLayout.conversationMinimumWidth),
            ("chat", "chatInspectorWidth", MuesliChatLayout.inspectorWidth),
            ("chat", "chatDockMinimumWidth", MuesliChatLayout.dockMinimumWidth),
            ("chat", "chatHistorySearchHeight", MuesliChatLayout.historySearchHeight),
            ("chat", "chatHistoryFooterHeight", MuesliChatLayout.historyFooterHeight),
            ("chat", "chatComposerMinimumHeight", MuesliChatLayout.composerMinimumHeight),
            ("chat", "chatHeaderHeight", MuesliChatLayout.headerHeight),
            ("markdown", "markdownBlockSpacing", m.markdownBlockSpacing),
            ("markdown", "markdownBlankHeight", m.markdownBlankHeight),
            ("markdown", "markdownHeadingTop1", m.markdownHeadingTop1),
            ("markdown", "markdownHeadingTop2", m.markdownHeadingTop2),
            ("markdown", "markdownHeadingTop3", m.markdownHeadingTop3),
            ("markdown", "markdownHeadingTop4", m.markdownHeadingTop4),
            ("markdown", "markdownHeadingTop5", m.markdownHeadingTop5),
            ("markdown", "markdownHeadingTop6", m.markdownHeadingTop6),
        ]
    }

    /// The chart motion and chart geometry roles, exported as one Motion collection so a designer
    /// can read the exact values the charts animate and draw with.
    static var motion: [(name: String, value: Double)] {
        [
            ("reveal", MuesliChartMotion.reveal),
            ("barStaggerWindow", MuesliChartMotion.barStaggerWindow),
            ("heatmapSweep", MuesliChartMotion.heatmapSweep),
            ("cellSettle", MuesliChartMotion.cellSettle),
            ("sparklineDraw", MuesliChartMotion.sparklineDraw),
            ("pieTick", MuesliChartMotion.pieTick),
            ("morph", MuesliChartMotion.morph),
            ("tooltipFadeOutDelay", MuesliChartMotion.tooltipFadeOutDelay),
            ("tooltipFadeIn", MuesliChartMotion.tooltipFadeIn),
            ("tooltipFadeOut", MuesliChartMotion.tooltipFadeOut),
            ("reducedMotionFade", MuesliChartMotion.reducedMotionFade),
            ("shimmerSweep", MuesliChartMotion.shimmerSweep),
            ("curveX1", MuesliChartMotion.curveX1),
            ("curveY1", MuesliChartMotion.curveY1),
            ("curveX2", MuesliChartMotion.curveX2),
            ("curveY2", MuesliChartMotion.curveY2),
            ("crosshairStiffness", MuesliChartMotion.crosshairStiffness),
            ("crosshairDamping", MuesliChartMotion.crosshairDamping),
            ("tooltipStiffness", MuesliChartMotion.tooltipStiffness),
            ("tooltipDamping", MuesliChartMotion.tooltipDamping),
            ("chartPlotMargin", Double(MuesliChartMetrics.plotMargin)),
            ("chartPreferredAspect", MuesliChartMetrics.preferredAspect),
            ("chartGridDashOn", Double(MuesliChartMetrics.gridDashOn)),
            ("chartGridDashOff", Double(MuesliChartMetrics.gridDashOff)),
            ("chartGridRowCount", Double(MuesliChartMetrics.gridRowCount)),
            ("chartBarCornerRadius", Double(MuesliChartMetrics.barCornerRadius)),
            ("chartBarSlotInset", MuesliChartMetrics.barSlotInset),
            ("chartZeroBarHeight", Double(MuesliChartMetrics.zeroBarHeight)),
            ("chartDimmedOpacity", MuesliChartMetrics.dimmedOpacity),
            ("chartPlotHeight", Double(MuesliChartMetrics.plotHeight)),
            ("chartPlotHeightNarrow", Double(MuesliChartMetrics.plotHeightNarrow)),
            ("chartPlotLeadingMargin", Double(MuesliChartMetrics.plotLeadingMargin)),
            ("chartPlotTrailingMargin", Double(MuesliChartMetrics.plotTrailingMargin)),
            ("chartPlotTopMargin", Double(MuesliChartMetrics.plotTopMargin)),
            ("chartAxisLabelGap", Double(MuesliChartMetrics.axisLabelGap)),
            ("chartAxisLabelSize", Double(MuesliChartMetrics.axisLabelSize)),
            ("chartCardHeight", Double(MuesliChartMetrics.chartCardHeight)),
            ("chartCardHeightNarrow", Double(MuesliChartMetrics.chartCardHeightNarrow)),
            ("chartCardPadding", Double(MuesliChartMetrics.chartCardPadding)),
            ("chartTooltipCornerRadius", Double(MuesliChartMetrics.tooltipCornerRadius)),
            ("chartCellHeight", Double(MuesliChartMetrics.cellHeight)),
            ("chartCellHeightNarrow", Double(MuesliChartMetrics.cellHeightNarrow)),
            ("chartCellGap", Double(MuesliChartMetrics.cellGap)),
            ("chartCellCornerRadius", Double(MuesliChartMetrics.cellCornerRadius)),
            ("chartHeatmapWidth", Double(MuesliChartMetrics.heatmapWidth)),
            ("chartHeatmapWidthNarrow", Double(MuesliChartMetrics.heatmapWidthNarrow)),
            ("chartHeatmapCardWidth", Double(MuesliChartMetrics.heatmapCardWidth)),
            ("chartHeatmapCardHeight", Double(MuesliChartMetrics.heatmapCardHeight)),
            ("chartHeatmapCardHeightNarrow", Double(MuesliChartMetrics.heatmapCardHeightNarrow)),
            ("chartLegendSwatchSize", Double(MuesliChartMetrics.legendSwatchSize)),
            ("chartLegendSwatchRadius", Double(MuesliChartMetrics.legendSwatchRadius)),
            ("chartLegendGap", Double(MuesliChartMetrics.legendGap)),
        ]
    }

    /// The exported key of a chart metric role: its Swift name with the `chart` prefix.
    static func metricExportName(_ name: String) -> String {
        name.hasPrefix("chart") ? name : "chart" + name.prefix(1).uppercased() + String(name.dropFirst())
    }

    /// Colors that resolve through the app but stay outside the export, with the reason.
    static let skippedColors: [String: String] = [:]

    // MARK: - Source reading

    /// One text style of the type scale, read from the theme source because a `Font` does not
    /// give its size back.
    struct TextStyle: Equatable {
        let name: String
        let size: Int
        let weight: Int
        let design: String

        init(name: String, size: Int, weight: Int, design: String = "default") {
            self.name = name
            self.size = size
            self.weight = weight
            self.design = design
        }
    }

    static func textStyles(in themeSource: String) -> [TextStyle] {
        let pattern = #"func (\w+)\(\) -> Font \{ font\(size: (\d+)(?:, weight: \.(\w+))?(?:, design: \.(\w+))?\) \}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(themeSource.startIndex..., in: themeSource)
        return regex.matches(in: themeSource, range: range).compactMap { match in
            func group(_ i: Int) -> String? {
                guard let r = Range(match.range(at: i), in: themeSource) else { return nil }
                return String(themeSource[r])
            }
            guard let name = group(1), let size = group(2).flatMap(Int.init) else { return nil }
            return TextStyle(name: name, size: size, weight: weightValue(group(3) ?? "regular"),
                             design: group(4) ?? "default")
        }
    }

    static func weightValue(_ name: String) -> Int {
        switch name {
        case "ultraLight": return 200
        case "thin": return 100
        case "light": return 300
        case "medium": return 500
        // The theme draws bold and heavier as semibold, so the export says what is drawn.
        case "semibold", "bold", "heavy", "black": return 600
        default: return 400
        }
    }

    /// Names declared in a source by one pattern, so a new role without an export entry fails.
    static func declaredNames(_ pattern: String, in source: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else { return [] }
        let range = NSRange(source.startIndex..., in: source)
        return regex.matches(in: source, range: range).compactMap { match in
            Range(match.range(at: 1), in: source).map { String(source[$0]) }
        }
    }

    /// The body of one enum declaration, so its static roles can be checked without matching
    /// the theme's unrelated declarations.
    static func enumBody(named name: String, in source: String) -> String? {
        guard let start = source.range(of: "enum \(name) {") else { return nil }
        var depth = 1
        var index = start.upperBound
        while index < source.endIndex {
            let character = source[index]
            if character == "{" { depth += 1 }
            if character == "}" {
                depth -= 1
                if depth == 0 { return String(source[start.upperBound..<index]) }
            }
            index = source.index(after: index)
        }
        return nil
    }

    // MARK: - Building the document

    struct RGBA: Equatable {
        let rgb: Int
        let alpha: Double
    }

    static func resolve(_ color: Color, in appearance: NSAppearance) -> RGBA {
        var result = RGBA(rgb: 0, alpha: 0)
        appearance.performAsCurrentDrawingAppearance {
            guard let c = NSColor(color).usingColorSpace(.sRGB) else { return }
            func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
            result = RGBA(rgb: (channel(c.redComponent) << 16) | (channel(c.greenComponent) << 8) | channel(c.blueComponent),
                          alpha: (Double(c.alphaComponent) * 100).rounded() / 100)
        }
        return result
    }

    static func colorValue(_ rgb: Int, alpha: Double = 1) -> Node {
        let channels = [(rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF].map { Node.number(Double($0) / 255) }
        return .object([
            ("colorSpace", .string("srgb")),
            ("components", .array(channels)),
            ("alpha", .number(alpha)),
            ("hex", .string(String(format: "#%06X", rgb & 0xFFFFFF))),
        ])
    }

    static func document(themeSource: String) throws -> Node {
        let appearance = try #require(NSAppearance(named: .darkAqua))

        let primitiveTokens: [(String, Node)] = primitives.map { primitive in
            (primitive.name, .object([("$type", .string("color")), ("$value", colorValue(primitive.hex))]))
        }

        let roleTokens: [(String, Node)] = colorRoles.map { role in
            let resolved = resolve(role.color, in: appearance)
            if resolved.alpha == 1, let primitive = primitives.first(where: { $0.hex == resolved.rgb }) {
                return (role.name, .object([("$type", .string("color")),
                                            ("$value", .string("{Primitives.color.\(primitive.name)}"))]))
            }
            return (role.name, .object([("$type", .string("color")), ("$value", colorValue(resolved.rgb, alpha: resolved.alpha))]))
        }

        let opacityTokens: [(String, Node)] = opacities.map { ($0.name, .object([("$type", .string("number")), ("$value", .number($0.value))])) }

        var lengthGroups: [(String, Node)] = []
        for group in ["spacing", "radius", "size", "layout", "setup", "chat", "markdown"] {
            let items = lengths.filter { $0.group == group }
                .map { ($0.name, Node.object([("$type", .string("number")), ("$value", .number(Double($0.value)))])) }
            lengthGroups.append((group, .object(items)))
        }

        let styles = textStyles(in: themeSource)
        let typeTokens: [(String, Node)] = [("fontFamily", .object([("$type", .string("string")), ("$value", .string(AppFonts.family))]))]
            + styles.map { style in
                var fields: [(String, Node)] = [
                    ("fontSize", .object([("$type", .string("number")), ("$value", .number(Double(style.size)))])),
                    ("fontWeight", .object([("$type", .string("number")), ("$value", .number(Double(style.weight)))])),
                ]
                if style.design != "default" {
                    fields.append(("fontDesign", .object([("$type", .string("string")), ("$value", .string(style.design))])))
                }
                return (style.name, .object(fields))
            }
        let motionTokens: [(String, Node)] = motion.map { item in
            (item.name, .object([("$type", .string("number")), ("$value", .number(item.value))]))
        }

        return .object([
            ("$description", .string("Exported from app/muesli-native/sources/muesli-native-app/design-system/tokens by DesignTokenExportTests. Do not edit by hand: change the Swift theme and run the regenerate command the test prints.")),
            ("Primitives", .object([("color", .object(primitiveTokens))])),
            ("Roles", .object([("color", .object(roleTokens)), ("opacity", .object(opacityTokens))])),
            ("Metrics", .object(lengthGroups + [("type", .object(typeTokens))])),
            ("Motion", .object([("chart", .object(motionTokens))])),
        ])
    }

    // MARK: - Files

    /// This file sits four folders deep inside the app folder.
    static var appURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }
    static var tokensURL: URL { appURL.appendingPathComponent("design-system/tokens/tokens.json") }
    static var themeURL: URL {
        appURL.appendingPathComponent("muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift")
    }
    static var paletteURL: URL {
        appURL.appendingPathComponent("muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift")
    }

    // MARK: - Tests

    @Test("the committed tokens file equals the export of the Swift theme")
    func committedFileMatchesTheme() throws {
        let theme = try String(contentsOf: Self.themeURL, encoding: .utf8)
        let expected = try Self.document(themeSource: theme).json() + "\n"
        if ProcessInfo.processInfo.environment["MUESLI_WRITE_TOKENS"] == "1" {
            try FileManager.default.createDirectory(at: Self.tokensURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try expected.write(to: Self.tokensURL, atomically: true, encoding: .utf8)
        }
        let committed = (try? String(contentsOf: Self.tokensURL, encoding: .utf8)) ?? ""
        if committed != expected {
            let scratch = FileManager.default.temporaryDirectory.appendingPathComponent("muesli-tokens.expected.json")
            try? expected.write(to: scratch, atomically: true, encoding: .utf8)
            Issue.record("""
            app/design-system/tokens/tokens.json differs from the Swift theme. Regenerate it with:
              \(Self.regenerate)
            or copy the expected file written to \(scratch.path).
            """)
        }
    }

    @Test("every palette primitive and theme role is exported")
    func everyTokenIsExported() throws {
        let theme = try String(contentsOf: Self.themeURL, encoding: .utf8)
        let palette = try String(contentsOf: Self.paletteURL, encoding: .utf8)

        let primitiveNames = Set(Self.primitives.map(\.name))
        for name in Self.declaredNames(#"^\s*static let (\w+)Hex = 0x"#, in: palette) {
            #expect(primitiveNames.contains(name), "MuesliPalette.\(name)Hex is not in the export")
        }
        #expect(Self.primitives.count == MuesliPalette.allHexes.count)

        let roleNames = Set(Self.colorRoles.map(\.name))
        for name in Self.declaredNames(#"^\s*static (?:let|var) (\w+)(?:: Color| *= *Color[.(])"#, in: theme)
        where Self.skippedColors[name] == nil {
            #expect(roleNames.contains(name), "MuesliTheme.\(name) is a color role missing from the export")
        }

        let opacityNames = Set(Self.opacities.map(\.name))
        for name in Self.declaredNames(#"^\s*static let (\w+): (?:Double|CGFloat) = "#, in: theme) {
            #expect(opacityNames.contains(name), "MuesliTheme.\(name) is an opacity missing from the export")
        }

        let lengthNames = Set(Self.lengths.map(\.name))
        for name in Self.declaredNames(#"^\s*var (\w+): CGFloat \{"#, in: theme) {
            #expect(lengthNames.contains(name), "MuesliMetrics.\(name) is a length missing from the export")
        }

        let motionNames = Set(Self.motion.map(\.name))
        let motionBody = try #require(Self.enumBody(named: "MuesliChartMotion", in: theme), "MuesliChartMotion is missing from the theme")
        for name in Self.declaredNames(#"^\s*static let (\w+)"#, in: motionBody) {
            #expect(motionNames.contains(name), "MuesliChartMotion.\(name) is a motion role missing from the export")
        }
        let metricsBody = try #require(Self.enumBody(named: "MuesliChartMetrics", in: theme), "MuesliChartMetrics is missing from the theme")
        for name in Self.declaredNames(#"^\s*static (?:let|var) (\w+)"#, in: metricsBody) {
            let exported = Self.metricExportName(name)
            #expect(motionNames.contains(exported), "MuesliChartMetrics.\(name) is a chart metric missing from the export as \(exported)")
        }

        let styles = Self.textStyles(in: theme)
        let fontFunctions = Self.declaredNames(#"^\s*func (\w+)\(\) -> Font \{ font\("#, in: theme)
        #expect(styles.count == fontFunctions.count && !styles.isEmpty,
                "the type scale reader found \(styles.map(\.name)), the theme declares \(fontFunctions)")
        #expect(styles.first(where: { $0.name == "inlineCode" })?.design == "monospaced",
                "inline code exports its monospaced design beside its size and weight")
    }

    @Test("roles alias their primitive and translucent roles keep their alpha")
    func rolesAliasPrimitives() throws {
        let doc = try Self.document(themeSource: try String(contentsOf: Self.themeURL, encoding: .utf8)).json()
        #expect(doc.contains(#""backgroundDeep": {\#n        "$type": "color",\#n        "$value": "{Primitives.color.warmVoid}""#))
        #expect(doc.contains(#""recordingFill": {\#n        "$type": "color",\#n        "$value": "{Primitives.color.coral}""#))
        #expect(doc.contains(#""alpha": 0.19"#), "surfaceBorder keeps its 0.19 alpha")
        #expect(doc.contains(#""alpha": 0.36"#), "borderStrong keeps its 0.36 alpha")
    }

    @Test("the writer and the readers handle their edge cases")
    func writerAndReaders() {
        #expect(Node.format(0.19) == "0.19")
        #expect(Node.format(28) == "28")
        #expect(Node.format(1.0 / 3.0) == "0.3333")
        #expect(Node.quoted("a\"b") == #""a\"b""#)
        #expect(Node.object([]).json() == "{}")
        #expect(Node.array([.number(0), .number(1)]).json() == "[0, 1]")
        let source = """
            func title1() -> Font { font(size: 24, weight: .medium) }
            func body() -> Font { font(size: 14) }
            func headline() -> Font { font(size: 14, weight: .bold) }
            func inlineCode() -> Font { font(size: 14, design: .monospaced) }
        """
        #expect(Self.textStyles(in: source) == [
            TextStyle(name: "title1", size: 24, weight: 500),
            TextStyle(name: "body", size: 14, weight: 400),
            TextStyle(name: "headline", size: 14, weight: 600),
            TextStyle(name: "inlineCode", size: 14, weight: 400, design: "monospaced"),
        ])
    }
}
