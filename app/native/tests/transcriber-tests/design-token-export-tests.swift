// ───────────────────────────────────────────────────────────────
// MODULE: Design Token Export Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import HeadlessPresentationTestSupport
import SwiftUI
import Testing
@testable import TranscriberApp

/// Swift stays the source of the tokens. The design system publishes a copy in the W3C design
/// tokens format, laid out as Figma variable collections, so a designer can import it and the HTML
/// catalogue can read it. The copy is built here from the theme the app resolves and compared byte
/// for byte with the committed file, so a theme change and its token change land in one commit.
@MainActor
@Suite("Design token export", .serialized)
struct DesignTokenExportTests {
    /// The regenerate command a failing comparison prints.
    static let regenerate = "TRANSCRIBER_WRITE_TOKENS=1 swift test --package-path app/native --filter DesignTokenExportTests"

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
        ("warmVoid", TranscriberPalette.warmVoidHex), ("warmInk", TranscriberPalette.warmInkHex),
        ("warmObsidian", TranscriberPalette.warmObsidianHex), ("warmHover", TranscriberPalette.warmHoverHex),
        ("warmGraphite", TranscriberPalette.warmGraphiteHex), ("warmSelected", TranscriberPalette.warmSelectedHex),
        ("warmListHairline", TranscriberPalette.warmListHairlineHex), ("slate", TranscriberPalette.slateHex),
        ("iron", TranscriberPalette.ironHex), ("ash", TranscriberPalette.ashHex), ("smoke", TranscriberPalette.smokeHex),
        ("liftedSmoke", TranscriberPalette.liftedSmokeHex), ("white", TranscriberPalette.whiteHex),
        ("textSecondary", TranscriberPalette.textSecondaryHex), ("mist", TranscriberPalette.mistHex),
        ("joinSecondary", TranscriberPalette.joinSecondaryHex), ("coral", TranscriberPalette.coralHex),
        ("amber", TranscriberPalette.amberHex), ("successGreen", TranscriberPalette.successGreenHex),
        ("infoBlue", TranscriberPalette.infoBlueHex), ("progressBlue", TranscriberPalette.progressBlueHex),
        ("claudeBrand", TranscriberPalette.claudeBrandHex),
        ("voidBlack", TranscriberPalette.voidBlackHex),
        ("deepTeal", TranscriberPalette.deepTealHex), ("midTeal", TranscriberPalette.midTealHex),
        ("meadow", TranscriberPalette.meadowHex), ("teal", TranscriberPalette.tealHex),
        ("lime", TranscriberPalette.limeHex), ("violet", TranscriberPalette.violetHex),
        ("rose", TranscriberPalette.roseHex),
    ]

    /// Every color role a screen reads, in the theme's order. Each one is resolved the way the
    /// app draws it, so a derived role such as `accentText` exports the value on screen.
    static var colorRoles: [(name: String, color: Color)] {
        [
            ("backgroundDeep", TranscriberTheme.backgroundDeep), ("backgroundBase", TranscriberTheme.backgroundBase),
            ("backgroundRaised", TranscriberTheme.backgroundRaised), ("backgroundHover", TranscriberTheme.backgroundHover),
            ("surfacePrimary", TranscriberTheme.surfacePrimary), ("surfaceSelected", TranscriberTheme.surfaceSelected),
            ("surfaceBorder", TranscriberTheme.surfaceBorder), ("borderStrong", TranscriberTheme.borderStrong),
            ("listHairline", TranscriberTheme.listHairline), ("listBorder", TranscriberTheme.listBorder),
            ("listIron", TranscriberTheme.listIron), ("listAsh", TranscriberTheme.listAsh),
            ("textPrimary", TranscriberTheme.textPrimary), ("textSecondary", TranscriberTheme.textSecondary),
            ("textTertiary", TranscriberTheme.textTertiary), ("textPlaceholder", TranscriberTheme.textPlaceholder),
            ("textReading", TranscriberTheme.textReading), ("textRow", TranscriberTheme.textRow),
            ("textSelection", TranscriberTheme.textSelection),
            ("defaultAccent", TranscriberTheme.defaultAccent), ("accent", TranscriberTheme.accent),
            ("toggleAccent", TranscriberTheme.toggleAccent), ("onAccent", TranscriberTheme.onAccent),
            ("accentText", TranscriberTheme.accentText), ("accentStateShade", TranscriberTheme.accentStateShade),
            ("accentSubtle", TranscriberTheme.accentSubtle), ("searchHighlight", TranscriberTheme.searchHighlight),
            ("chatScrim", TranscriberTheme.chatScrim), ("scrim", TranscriberTheme.scrim),
            ("topHighlight", TranscriberTheme.topHighlight),
            ("chartGrid", TranscriberTheme.chartGrid), ("chartAxisLabel", TranscriberTheme.chartAxisLabel),
            ("chartCrosshair", TranscriberTheme.chartCrosshair), ("chartSeries", TranscriberTheme.chartSeries),
            ("chartTrack", TranscriberTheme.chartTrack),
            ("chartSequential1", TranscriberTheme.chartSequential1), ("chartSequential2", TranscriberTheme.chartSequential2),
            ("chartSequential3", TranscriberTheme.chartSequential3), ("chartSequential4", TranscriberTheme.chartSequential4),
            ("chartSequential5", TranscriberTheme.chartSequential5),
            ("chartCategory1", TranscriberTheme.chartCategory1), ("chartCategory2", TranscriberTheme.chartCategory2),
            ("chartCategory3", TranscriberTheme.chartCategory3), ("chartCategory4", TranscriberTheme.chartCategory4),
            ("chartCategory5", TranscriberTheme.chartCategory5), ("chartCategory6", TranscriberTheme.chartCategory6),
            ("chartCategory7", TranscriberTheme.chartCategory7),
            ("chartCategoryRest", TranscriberTheme.chartCategoryRest),
            ("recording", TranscriberTheme.recording), ("transcribing", TranscriberTheme.transcribing),
            ("success", TranscriberTheme.success), ("info", TranscriberTheme.info),
            ("claudeBrand", TranscriberTheme.claudeBrand),
            ("storageDatabase", TranscriberTheme.storageDatabase), ("storageWaveformCache", TranscriberTheme.storageWaveformCache),
            ("storageOther", TranscriberTheme.storageOther), ("suggestionProgress", TranscriberTheme.suggestionProgress),
            ("recordingFill", TranscriberTheme.recordingFill), ("onRecordingFill", TranscriberTheme.onRecordingFill),
            ("onSuccess", TranscriberTheme.onSuccess), ("joinAction", TranscriberTheme.joinAction),
            ("joinActionSecondary", TranscriberTheme.joinActionSecondary), ("onJoinAction", TranscriberTheme.onJoinAction),
            ("destructiveText", TranscriberTheme.destructiveText), ("successText", TranscriberTheme.successText),
            ("warningText", TranscriberTheme.warningText), ("warningBorder", TranscriberTheme.warningBorder),
            ("shadow", TranscriberTheme.shadow), ("hardwareBlack", TranscriberTheme.hardwareBlack),
        ]
    }

    /// The opacity roles, so a tint in Figma carries the strength the app draws.
    static let opacities: [(name: String, value: Double)] = [
        ("surfaceBorderAlpha", Double(TranscriberTheme.surfaceBorderAlpha)),
        ("borderStrongAlpha", Double(TranscriberTheme.borderStrongAlpha)),
        ("accentTintRest", TranscriberTheme.accentTintRest), ("accentTintHover", TranscriberTheme.accentTintHover),
        ("accentTintPressed", TranscriberTheme.accentTintPressed), ("accentShadeHover", TranscriberTheme.accentShadeHover),
        ("accentShadePressed", TranscriberTheme.accentShadePressed),
        ("stateOverlayHover", TranscriberTheme.stateOverlayHover),
        ("stateOverlayPressed", TranscriberTheme.stateOverlayPressed),
        ("disabledGraphic", TranscriberTheme.disabledGraphic),
        ("searchHighlightOpacity", TranscriberTheme.searchHighlightOpacity),
        ("chatScrimOpacity", TranscriberTheme.chatScrimOpacity),
        ("scrimOpacity", TranscriberTheme.scrimOpacity), ("topHighlightOpacity", TranscriberTheme.topHighlightOpacity),
        ("floatingPausedMarkAlpha", TranscriberTheme.floatingPausedMarkAlpha),
        ("floatingPillStrokeAlpha", TranscriberTheme.floatingPillStrokeAlpha),
        ("floatingBarFillAlpha", TranscriberTheme.floatingBarFillAlpha),
        ("statusFill", TranscriberTheme.statusFill), ("statusBorder", TranscriberTheme.statusBorder),
        ("warningTintRest", TranscriberTheme.warningTintRest),
        ("destructiveTintRest", TranscriberTheme.destructiveTintRest), ("destructiveTintHover", TranscriberTheme.destructiveTintHover),
        ("destructiveTintPressed", TranscriberTheme.destructiveTintPressed),
        ("opacityFaint", TranscriberTheme.opacityFaint), ("opacitySubtle", TranscriberTheme.opacitySubtle),
        ("opacityLight", TranscriberTheme.opacityLight), ("opacityMedium", TranscriberTheme.opacityMedium),
        ("opacityStrong", TranscriberTheme.opacityStrong), ("opacityHeavy", TranscriberTheme.opacityHeavy),
    ]

    /// Lengths at actual size. Figma has no zoom, so the export is the 100 percent scale.
    static var lengths: [(group: String, name: String, value: CGFloat)] {
        let m = TranscriberMetrics.fixed
        let theme: [(group: String, name: String, value: CGFloat)] = [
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
            ("size", "largeControlHeight", m.largeControlHeight),
            ("size", "hairline", m.hairline), ("size", "focusRingWidth", m.focusRingWidth),
            ("size", "focusRingGap", m.focusRingGap), ("size", "glyphMicro", m.glyphMicro),
            ("size", "glyphSmall", m.glyphSmall),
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
            ("chat", "chatSidebarWidth", TranscriberChatLayout.sidebarWidth),
            ("chat", "chatConversationMinimumWidth", TranscriberChatLayout.conversationMinimumWidth),
            ("chat", "chatInspectorWidth", TranscriberChatLayout.inspectorWidth),
            ("chat", "chatDockMinimumWidth", TranscriberChatLayout.dockMinimumWidth),
            ("chat", "chatHistorySearchHeight", TranscriberChatLayout.historySearchHeight),
            ("chat", "chatHistoryFooterHeight", TranscriberChatLayout.historyFooterHeight),
            ("chat", "chatComposerMinimumHeight", TranscriberChatLayout.composerMinimumHeight),
            ("chat", "chatHeaderHeight", TranscriberChatLayout.headerHeight),
            ("markdown", "markdownBlockSpacing", m.markdownBlockSpacing),
            ("markdown", "markdownBlankHeight", m.markdownBlankHeight),
            ("markdown", "markdownHeadingTop1", m.markdownHeadingTop1),
            ("markdown", "markdownHeadingTop2", m.markdownHeadingTop2),
            ("markdown", "markdownHeadingTop3", m.markdownHeadingTop3),
            ("markdown", "markdownHeadingTop4", m.markdownHeadingTop4),
            ("markdown", "markdownHeadingTop5", m.markdownHeadingTop5),
            ("markdown", "markdownHeadingTop6", m.markdownHeadingTop6),
        ]
        let rows: [(group: String, name: String, value: CGFloat)] = TranscriberRowHeight.allCases.map {
            (group: "ladder", name: "rowHeight\(named($0))", value: $0.height)
        }
        let faces: [(group: String, name: String, value: CGFloat)] = TranscriberAvatarSize.allCases.map {
            (group: "ladder", name: "avatar\(named($0))", value: $0.side)
        }
        return theme + rows + faces
    }

    /// The chart motion and chart geometry roles, exported as one Motion collection so a designer
    /// can read the exact values the charts animate and draw with.
    static var motion: [(name: String, value: Double)] {
        [
            ("reveal", TranscriberChartMotion.reveal),
            ("barStaggerWindow", TranscriberChartMotion.barStaggerWindow),
            ("heatmapSweep", TranscriberChartMotion.heatmapSweep),
            ("cellSettle", TranscriberChartMotion.cellSettle),
            ("sparklineDraw", TranscriberChartMotion.sparklineDraw),
            ("pieTick", TranscriberChartMotion.pieTick),
            ("morph", TranscriberChartMotion.morph),
            ("tooltipFadeOutDelay", TranscriberChartMotion.tooltipFadeOutDelay),
            ("tooltipFadeIn", TranscriberChartMotion.tooltipFadeIn),
            ("tooltipFadeOut", TranscriberChartMotion.tooltipFadeOut),
            ("reducedMotionFade", TranscriberChartMotion.reducedMotionFade),
            ("shimmerSweep", TranscriberChartMotion.shimmerSweep),
            ("curveX1", TranscriberChartMotion.curveX1),
            ("curveY1", TranscriberChartMotion.curveY1),
            ("curveX2", TranscriberChartMotion.curveX2),
            ("curveY2", TranscriberChartMotion.curveY2),
            ("crosshairStiffness", TranscriberChartMotion.crosshairStiffness),
            ("crosshairDamping", TranscriberChartMotion.crosshairDamping),
            ("tooltipStiffness", TranscriberChartMotion.tooltipStiffness),
            ("tooltipDamping", TranscriberChartMotion.tooltipDamping),
            ("chartPlotMargin", Double(TranscriberChartMetrics.plotMargin)),
            ("chartPreferredAspect", TranscriberChartMetrics.preferredAspect),
            ("chartGridDashOn", Double(TranscriberChartMetrics.gridDashOn)),
            ("chartGridDashOff", Double(TranscriberChartMetrics.gridDashOff)),
            ("chartGridRowCount", Double(TranscriberChartMetrics.gridRowCount)),
            ("chartBarCornerRadius", Double(TranscriberChartMetrics.barCornerRadius)),
            ("chartBarSlotInset", TranscriberChartMetrics.barSlotInset),
            ("chartZeroBarHeight", Double(TranscriberChartMetrics.zeroBarHeight)),
            ("chartDimmedOpacity", TranscriberChartMetrics.dimmedOpacity),
            ("chartPlotHeight", Double(TranscriberChartMetrics.plotHeight)),
            ("chartPlotHeightNarrow", Double(TranscriberChartMetrics.plotHeightNarrow)),
            ("chartPlotLeadingMargin", Double(TranscriberChartMetrics.plotLeadingMargin)),
            ("chartPlotTrailingMargin", Double(TranscriberChartMetrics.plotTrailingMargin)),
            ("chartPlotTopMargin", Double(TranscriberChartMetrics.plotTopMargin)),
            ("chartAxisLabelGap", Double(TranscriberChartMetrics.axisLabelGap)),
            ("chartAxisLabelSize", Double(TranscriberChartMetrics.axisLabelSize)),
            ("chartCardHeight", Double(TranscriberChartMetrics.chartCardHeight)),
            ("chartCardHeightNarrow", Double(TranscriberChartMetrics.chartCardHeightNarrow)),
            ("chartCardPadding", Double(TranscriberChartMetrics.chartCardPadding)),
            ("chartTooltipCornerRadius", Double(TranscriberChartMetrics.tooltipCornerRadius)),
            ("chartCellHeight", Double(TranscriberChartMetrics.cellHeight)),
            ("chartCellHeightNarrow", Double(TranscriberChartMetrics.cellHeightNarrow)),
            ("chartCellGap", Double(TranscriberChartMetrics.cellGap)),
            ("chartCellCornerRadius", Double(TranscriberChartMetrics.cellCornerRadius)),
            ("chartHeatmapWidth", Double(TranscriberChartMetrics.heatmapWidth)),
            ("chartHeatmapWidthNarrow", Double(TranscriberChartMetrics.heatmapWidthNarrow)),
            ("chartHeatmapCardWidth", Double(TranscriberChartMetrics.heatmapCardWidth)),
            ("chartHeatmapCardHeight", Double(TranscriberChartMetrics.heatmapCardHeight)),
            ("chartHeatmapCardHeightNarrow", Double(TranscriberChartMetrics.heatmapCardHeightNarrow)),
            ("chartLegendSwatchSize", Double(TranscriberChartMetrics.legendSwatchSize)),
            ("chartLegendSwatchRadius", Double(TranscriberChartMetrics.legendSwatchRadius)),
            ("chartLegendGap", Double(TranscriberChartMetrics.legendGap)),
            ("chartBarGradientFloor", TranscriberChartMetrics.barGradientFloor),
            ("chartSparklineWidth", Double(TranscriberChartMetrics.sparklineWidth)),
            ("chartSparklineWidthNarrow", Double(TranscriberChartMetrics.sparklineWidthNarrow)),
            ("chartSparklineHeight", Double(TranscriberChartMetrics.sparklineHeight)),
            ("chartSparklineLineWidth", Double(TranscriberChartMetrics.sparklineLineWidth)),
            ("chartSparklineFillOpacity", TranscriberChartMetrics.sparklineFillOpacity),
            ("chartSparklineFloor", TranscriberChartMetrics.sparklineFloor),
            ("chartSparklineDotSize", Double(TranscriberChartMetrics.sparklineDotSize)),
            ("chartDonutSize", Double(TranscriberChartMetrics.donutSize)),
            ("chartDonutSizeNarrow", Double(TranscriberChartMetrics.donutSizeNarrow)),
            ("chartDonutThickness", Double(TranscriberChartMetrics.donutThickness)),
            ("chartDonutSliceGap", TranscriberChartMetrics.donutSliceGap),
            ("chartDonutHoverGrowth", Double(TranscriberChartMetrics.donutHoverGrowth)),
            ("chartLegendDotSize", Double(TranscriberChartMetrics.legendDotSize)),
            ("chartBadgeSize", Double(TranscriberChartMetrics.badgeSize)),
            ("chartBadgeSizeLarge", Double(TranscriberChartMetrics.badgeSizeLarge)),
            ("chartBadgeRingWidth", Double(TranscriberChartMetrics.badgeRingWidth)),
            ("chartAchievementCardWidth", Double(TranscriberChartMetrics.achievementCardWidth)),
            ("chartAchievementTileMinWidth", Double(TranscriberChartMetrics.achievementTileMinWidth)),
            ("chartTierPipSize", Double(TranscriberChartMetrics.tierPipSize)),
        ]
    }

    /// The fluid page lengths: the two limits and the share of the container width.
    static var fluid: [(name: String, value: Double)] {
        let roles: [(String, TranscriberFluidLength)] = [
            ("pageGutter", .pageGutter), ("cardGap", .cardGap), ("columnGap", .columnGap),
            ("sideColumn", .sideColumn), ("sidePanel", .sidePanel),
        ]
        return roles.flatMap { role, length -> [(name: String, value: Double)] in
            [(name: "\(role)Minimum", value: Double(length.minimum)),
             (name: "\(role)Share", value: Double(length.share)),
             (name: "\(role)Maximum", value: Double(length.maximum))]
        }
    }

    /// A case name with its first letter raised, to follow the group word of a token name.
    private static func named(_ value: Any) -> String {
        let name = String(describing: value)
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    /// The motion of the app's chrome, in seconds, and the scale of a pressed control.
    static let chromeMotion: [(name: String, value: Double)] = [
        ("feedbackDuration", TranscriberMotion.feedbackDuration),
        ("navigationDuration", TranscriberMotion.navigationDuration),
        ("revealDuration", TranscriberMotion.revealDuration),
        ("pressInDuration", TranscriberMotion.pressInDuration),
        ("pressReleaseDuration", TranscriberMotion.pressReleaseDuration),
        ("pressedScale", Double(TranscriberMotion.pressedScale)),
    ]

    /// The black shadow of each elevation: its opacity, radius and downward offset.
    static let elevations: [(name: String, level: TranscriberElevation)] = [
        ("drag", .drag), ("floating", .floating), ("overlay", .overlay), ("spotlight", .spotlight),
    ]

    /// The page grid in plain points.
    static let grid: [(name: String, value: Double)] = [
        ("barHeight", Double(TranscriberPageGrid.barHeight)),
        ("barTitleInset", Double(TranscriberPageGrid.barTitleInset)),
        ("pathRowHeight", Double(TranscriberPageGrid.pathRowHeight)),
        ("actionsRowHeight", Double(TranscriberPageGrid.actionsRowHeight)),
        ("searchRowHeight", Double(TranscriberPageGrid.searchRowHeight)),
        ("gutter", Double(TranscriberPageGrid.gutter)),
        ("listPlateInset", Double(TranscriberPageGrid.listPlateInset)),
        ("listTextInset", Double(TranscriberPageGrid.listTextInset)),
        ("sideListInset", Double(TranscriberPageGrid.sideListInset)),
        ("contentTop", Double(TranscriberPageGrid.contentTop)),
        ("cardGap", Double(TranscriberPageGrid.cardGap)),
        ("readingColumn", Double(TranscriberPageGrid.readingColumn)),
        ("readingText", Double(TranscriberPageGrid.readingText)),
        ("formColumn", Double(TranscriberPageGrid.formColumn)),
        ("wideColumn", Double(TranscriberPageGrid.wideColumn)),
        ("mainListMinimum", Double(TranscriberPageGrid.mainListMinimum)),
        ("previewCompact", Double(TranscriberPageGrid.previewCompact)),
        ("preview", Double(TranscriberPageGrid.preview)),
        ("previewMaximum", Double(TranscriberPageGrid.previewMaximum)),
        ("previewGrowthStart", Double(TranscriberPageGrid.previewGrowthStart)),
        ("previewGrowth", Double(TranscriberPageGrid.previewGrowth)),
        ("narrowBreakpoint", Double(TranscriberPageGrid.narrowBreakpoint)),
        ("twoColumnBreakpoint", Double(TranscriberPageGrid.twoColumnBreakpoint)),
    ]

    /// The exported key of a chart metric role: its Swift name with the `chart` prefix.
    static func metricExportName(_ name: String) -> String {
        name.hasPrefix("chart") ? name : "chart" + name.prefix(1).uppercased() + String(name.dropFirst())
    }

    /// Motion tokens for the ported overlay artwork, in seconds or unitless. Every static let in
    /// the theme's motion and artwork section must appear in one of these three lists.
    static let motionTokens: [(name: String, value: Double)] = [
        ("popIn", TranscriberTheme.MotionTokens.popIn),
        ("popScale", TranscriberTheme.MotionTokens.popScale),
        ("riseDuration", TranscriberTheme.MotionTokens.riseDuration), ("bloomDuration", TranscriberTheme.MotionTokens.bloomDuration),
        ("driftDuration", TranscriberTheme.MotionTokens.driftDuration), ("dropDuration", TranscriberTheme.MotionTokens.dropDuration),
        ("typewriterDuration", TranscriberTheme.MotionTokens.typewriterDuration), ("entranceDelay", TranscriberTheme.MotionTokens.entranceDelay),
        ("driftDelay", TranscriberTheme.MotionTokens.driftDelay), ("riseBounce", TranscriberTheme.MotionTokens.riseBounce),
        ("bloomBounce", TranscriberTheme.MotionTokens.bloomBounce), ("dropBounce", TranscriberTheme.MotionTokens.dropBounce),
        ("urgencyWindow", TranscriberTheme.MotionTokens.urgencyWindow), ("goMoment", TranscriberTheme.MotionTokens.goMoment),
        ("urgencySweep", TranscriberTheme.MotionTokens.urgencySweep), ("settleAfterStart", TranscriberTheme.MotionTokens.settleAfterStart),
    ]

    /// The easing curves, as cubic bezier control points.
    static let easingTokens: [(name: String, curve: [Double])] = [
        ("standard", curveValues(TranscriberTheme.EasingTokens.standard)),
        ("soft", curveValues(TranscriberTheme.EasingTokens.soft)),
        ("linear", curveValues(TranscriberTheme.EasingTokens.linear)),
    ]

    /// Glow, glass and shader quality tokens for the ported overlay artwork.
    static let artworkTokens: [(name: String, value: Double)] = [
        ("glassTintOpacity", TranscriberTheme.ArtworkTokens.glassTintOpacity),
        ("glassFillOpacity", TranscriberTheme.ArtworkTokens.glassFillOpacity),
        ("glassBorderOpacity", TranscriberTheme.ArtworkTokens.glassBorderOpacity),
        ("desktopDimFloor", TranscriberTheme.ArtworkTokens.desktopDimFloor),
        ("desktopDimReducedTransparency", TranscriberTheme.ArtworkTokens.desktopDimReducedTransparency),
        ("glowRestOpacity", TranscriberTheme.ArtworkTokens.glowRestOpacity),
        ("glowBoost", TranscriberTheme.ArtworkTokens.glowBoost),
        ("glowRadius", Double(TranscriberTheme.ArtworkTokens.glowRadius)),
        ("glowRadiusGrowth", TranscriberTheme.ArtworkTokens.glowRadiusGrowth),
        ("sunGlowRadius", Double(TranscriberTheme.ArtworkTokens.sunGlowRadius)),
        ("sunGlowBuildUpGrowth", Double(TranscriberTheme.ArtworkTokens.sunGlowBuildUpGrowth)),
        ("sunGlowFlareGrowth", Double(TranscriberTheme.ArtworkTokens.sunGlowFlareGrowth)),
        ("gridGlowRadius", Double(TranscriberTheme.ArtworkTokens.gridGlowRadius)),
        ("shaderScaleFloor", TranscriberTheme.ArtworkTokens.shaderScaleFloor),
        ("shaderScaleStandard", TranscriberTheme.ArtworkTokens.shaderScaleStandard),
        ("shaderScaleFull", TranscriberTheme.ArtworkTokens.shaderScaleFull),
        ("shaderSlowFrameMs", TranscriberTheme.ArtworkTokens.shaderSlowFrameMs),
        ("shaderCheapFrameMs", TranscriberTheme.ArtworkTokens.shaderCheapFrameMs),
    ]

    private static func curveValues(_ curve: TranscriberTheme.EasingTokens.Curve) -> [Double] {
        [curve.x1, curve.y1, curve.x2, curve.y2]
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
        for group in ["spacing", "radius", "size", "layout", "setup", "chat", "markdown", "ladder"] {
            let items = lengths.filter { $0.group == group }
                .map { ($0.name, Node.object([("$type", .string("number")), ("$value", .number(Double($0.value)))])) }
            lengthGroups.append((group, .object(items)))
        }

        func numbers(_ items: [(name: String, value: Double)]) -> Node {
            .object(items.map { ($0.name, .object([("$type", .string("number")), ("$value", .number($0.value))])) })
        }
        let elevationGroup: [(String, Node)] = elevations.map { item in
            (item.name, numbers([("opacity", item.level.opacity), ("radius", Double(item.level.radius)),
                                 ("y", Double(item.level.y))]))
        }

        let motionGroup: [(String, Node)] = motionTokens.map {
            ($0.name, Node.object([("$type", .string("number")), ("$value", .number($0.value))]))
        }
        let easingGroup: [(String, Node)] = easingTokens.map {
            ($0.name, Node.object([
                ("$type", .string("cubicBezier")),
                ("$value", .array($0.curve.map { .number($0) })),
            ]))
        }
        let artworkGroup: [(String, Node)] = artworkTokens.map {
            ($0.name, Node.object([("$type", .string("number")), ("$value", .number($0.value))]))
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
        let chartMotionTokens: [(String, Node)] = motion.map { item in
            (item.name, .object([("$type", .string("number")), ("$value", .number(item.value))]))
        }

        return .object([
            ("$description", .string("Exported from app/native/sources/native-app/design-system/tokens by DesignTokenExportTests. Do not edit by hand: change the Swift theme and run the regenerate command the test prints.")),
            ("Primitives", .object([("color", .object(primitiveTokens))])),
            ("Roles", .object([("color", .object(roleTokens)), ("opacity", .object(opacityTokens))])),
            ("Metrics", .object(lengthGroups + [
                ("fluid", numbers(fluid)),
                ("grid", numbers(grid)),
                ("elevation", .object(elevationGroup)),
                ("motion", .object(motionGroup)),
                ("easing", .object(easingGroup)),
                ("artwork", .object(artworkGroup)),
                ("type", .object(typeTokens)),
            ])),
            ("Motion", .object([("chrome", numbers(chromeMotion)), ("chart", .object(chartMotionTokens))])),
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
        appURL.appendingPathComponent("native/sources/native-app/design-system/tokens/theme.swift")
    }
    static var paletteURL: URL {
        appURL.appendingPathComponent("native/sources/native-app/design-system/tokens/palette.swift")
    }

    // MARK: - Tests

    @Test("the committed tokens file equals the export of the Swift theme")
    func committedFileMatchesTheme() throws {
        let theme = try String(contentsOf: Self.themeURL, encoding: .utf8)
        let expected = try Self.document(themeSource: theme).json() + "\n"
        if ProcessInfo.processInfo.environment["TRANSCRIBER_WRITE_TOKENS"] == "1" {
            try FileManager.default.createDirectory(at: Self.tokensURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try expected.write(to: Self.tokensURL, atomically: true, encoding: .utf8)
        }
        let committed = (try? String(contentsOf: Self.tokensURL, encoding: .utf8)) ?? ""
        if committed != expected {
            let scratch = TranscriberTestHostKeptFolder().appendingPathComponent("transcriber-tokens.expected.json")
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
            #expect(primitiveNames.contains(name), "TranscriberPalette.\(name)Hex is not in the export")
        }
        #expect(Self.primitives.count == TranscriberPalette.allHexes.count)

        let roleNames = Set(Self.colorRoles.map(\.name))
        for name in Self.declaredNames(#"^\s*static (?:let|var) (\w+)(?:: Color| *= *Color[.(])"#, in: theme)
        where Self.skippedColors[name] == nil {
            #expect(roleNames.contains(name), "TranscriberTheme.\(name) is a color role missing from the export")
        }

        let opacityNames = Set(Self.opacities.map(\.name))
        for name in Self.declaredNames(#"^\s*static let (\w+): (?:Double|CGFloat) = "#, in: theme) {
            #expect(opacityNames.contains(name), "TranscriberTheme.\(name) is an opacity missing from the export")
        }

        let lengthNames = Set(Self.lengths.map(\.name))
        for name in Self.declaredNames(#"^\s*var (\w+): CGFloat \{"#, in: theme) {
            #expect(lengthNames.contains(name), "TranscriberMetrics.\(name) is a length missing from the export")
        }

        let motionNames = Set(Self.motion.map(\.name))
        let motionBody = try #require(Self.enumBody(named: "TranscriberChartMotion", in: theme), "TranscriberChartMotion is missing from the theme")
        for name in Self.declaredNames(#"^\s*static let (\w+)"#, in: motionBody) {
            #expect(motionNames.contains(name), "TranscriberChartMotion.\(name) is a motion role missing from the export")
        }
        let metricsBody = try #require(Self.enumBody(named: "TranscriberChartMetrics", in: theme), "TranscriberChartMetrics is missing from the theme")
        for name in Self.declaredNames(#"^\s*static (?:let|var) (\w+)"#, in: metricsBody) {
            let exported = Self.metricExportName(name)
            #expect(motionNames.contains(exported), "TranscriberChartMetrics.\(name) is a chart metric missing from the export as \(exported)")
        }

        let styles = Self.textStyles(in: theme)
        let fontFunctions = Self.declaredNames(#"^\s*func (\w+)\(\) -> Font \{ font\("#, in: theme)
        #expect(styles.count == fontFunctions.count && !styles.isEmpty,
                "the type scale reader found \(styles.map(\.name)), the theme declares \(fontFunctions)")
        #expect(styles.first(where: { $0.name == "inlineCode" })?.design == "monospaced",
                "inline code exports its monospaced design beside its size and weight")
    }

    @Test("every motion, easing and artwork token in the theme is exported")
    func everyMotionAndArtworkTokenIsExported() throws {
        let theme = try String(contentsOf: Self.themeURL, encoding: .utf8)
        let marker = "// MARK: - 9. MOTION AND ARTWORK"
        let range = try #require(theme.range(of: marker), "the motion and artwork section is missing from the theme")
        let tail = String(theme[range.lowerBound...])
        let declared = Self.declaredNames(#"^\s*static let (\w+)(?:: TimeInterval)? = "#, in: tail)
        let exported = Set(Self.motionTokens.map(\.name) + Self.easingTokens.map(\.name) + Self.artworkTokens.map(\.name))
        for name in declared {
            #expect(exported.contains(name), "TranscriberTheme.\(name) is a motion or artwork token missing from the export")
        }
        #expect(declared.count == exported.count,
                "the section declares \(declared.count) tokens, the export lists \(exported.count)")
    }

    @Test("every chrome duration, elevation and grid line is exported")
    func everyFoundationTokenIsExported() throws {
        let folder = Self.themeURL.deletingLastPathComponent()
        let motion = try String(contentsOf: folder.appendingPathComponent("motion.swift"), encoding: .utf8)
        let durations = Self.declaredNames(#"^\s*static let (\w+): (?:TimeInterval|CGFloat) = "#, in: motion)
        #expect(!durations.isEmpty && Set(durations) == Set(Self.chromeMotion.map(\.name)))
        let grid = try String(contentsOf: folder.appendingPathComponent("page-grid.swift"), encoding: .utf8)
        let lines = Self.declaredNames(#"^\s*static let (\w+): CGFloat = "#, in: grid)
        #expect(!lines.isEmpty && lines == Self.grid.map(\.name))
        #expect(Self.elevations.map(\.level) == TranscriberElevation.allCases)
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
