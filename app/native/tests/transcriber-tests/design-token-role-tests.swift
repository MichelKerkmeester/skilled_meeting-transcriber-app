// ───────────────────────────────────────────────────────────────
// MODULE: Design Token Role Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// The Veil port maps onto the design system through `design-system/styles/mapping.md`. These
/// checks read the published Veil rows and the motion and artwork token table and resolve them
/// against the Swift theme, so a documented value that drifts, a token with no row, or a row
/// that names no shared token fails the gate.
@MainActor
@Suite("Design token roles", .serialized)
struct DesignTokenRoleTests {
    struct TokenRow: Equatable {
        let token: String
        let values: [Double]
        let role: String
    }

    // MARK: - Mapping readers

    /// Rows of a markdown table between two marker comments, skipping the header and its rule.
    /// A missing marker returns nil, and callers reject rows of unexpected width.
    static func tableRows(startMarker: String, endMarker: String, in text: String) -> [[String]]? {
        let lines = text.components(separatedBy: "\n")
        guard
            let start = lines.firstIndex(where: { $0.contains(startMarker) }),
            let end = lines.firstIndex(where: { $0.contains(endMarker) }),
            start < end
        else { return nil }

        var rows: [[String]] = []
        var headerSeen = false
        for line in lines[(start + 1)..<end] {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            let cells = tableCells(trimmed)
            if cells.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0 == "-" || $0 == ":" } }) { continue }
            if !headerSeen {
                headerSeen = true
                continue
            }
            rows.append(cells)
        }
        return rows
    }

    static func veilRows(in text: String) -> [[String]]? {
        guard let rows = tableRows(
            startMarker: "<!-- veil-map:start -->",
            endMarker: "<!-- veil-map:end -->",
            in: text
        ), rows.allSatisfy({ $0.count == 4 }) else { return nil }
        return rows
    }

    static func tokenRows(from text: String) -> [TokenRow]? {
        guard let rows = tableRows(
            startMarker: "<!-- veil-tokens:start -->",
            endMarker: "<!-- veil-tokens:end -->",
            in: text
        ), rows.allSatisfy({ $0.count == 3 }) else { return nil }
        var result: [TokenRow] = []
        for row in rows {
            let token = clean(row[0])
            let values = row[1]
                .replacingOccurrences(of: ",", with: " ")
                .split(whereSeparator: { $0 == " " || $0 == "\t" })
                .compactMap { Double($0) }
            guard token.hasPrefix("TranscriberTheme."), !values.isEmpty, !row[2].isEmpty else { return nil }
            result.append(TokenRow(token: token, values: values, role: row[2]))
        }
        return result
    }

    static func block(between startMarker: String, and endMarker: String, in text: String) -> String? {
        guard let start = text.range(of: startMarker), let end = text.range(of: endMarker), start.upperBound <= end.lowerBound else {
            return nil
        }
        return String(text[start.upperBound..<end.lowerBound])
    }

    // MARK: - Resolved Swift values

    /// Every motion, easing and artwork token with the value the theme resolves to.
    static var resolvedTokens: [String: [Double]] {
        let motion = TranscriberTheme.MotionTokens.self
        let easing = TranscriberTheme.EasingTokens.self
        let artwork = TranscriberTheme.ArtworkTokens.self
        return [
            "TranscriberTheme.MotionTokens.popIn": [motion.popIn],
            "TranscriberTheme.MotionTokens.popScale": [motion.popScale],
            "TranscriberTheme.MotionTokens.riseDuration": [motion.riseDuration],
            "TranscriberTheme.MotionTokens.bloomDuration": [motion.bloomDuration],
            "TranscriberTheme.MotionTokens.driftDuration": [motion.driftDuration],
            "TranscriberTheme.MotionTokens.dropDuration": [motion.dropDuration],
            "TranscriberTheme.MotionTokens.typewriterDuration": [motion.typewriterDuration],
            "TranscriberTheme.MotionTokens.entranceDelay": [motion.entranceDelay],
            "TranscriberTheme.MotionTokens.driftDelay": [motion.driftDelay],
            "TranscriberTheme.MotionTokens.riseBounce": [motion.riseBounce],
            "TranscriberTheme.MotionTokens.bloomBounce": [motion.bloomBounce],
            "TranscriberTheme.MotionTokens.dropBounce": [motion.dropBounce],
            "TranscriberTheme.MotionTokens.urgencyWindow": [motion.urgencyWindow],
            "TranscriberTheme.MotionTokens.goMoment": [motion.goMoment],
            "TranscriberTheme.MotionTokens.urgencySweep": [motion.urgencySweep],
            "TranscriberTheme.MotionTokens.settleAfterStart": [motion.settleAfterStart],
            "TranscriberTheme.EasingTokens.standard": curveValues(easing.standard),
            "TranscriberTheme.EasingTokens.soft": curveValues(easing.soft),
            "TranscriberTheme.EasingTokens.linear": curveValues(easing.linear),
            "TranscriberTheme.ArtworkTokens.glassTintOpacity": [artwork.glassTintOpacity],
            "TranscriberTheme.ArtworkTokens.glassFillOpacity": [artwork.glassFillOpacity],
            "TranscriberTheme.ArtworkTokens.glassBorderOpacity": [artwork.glassBorderOpacity],
            "TranscriberTheme.ArtworkTokens.desktopDimFloor": [artwork.desktopDimFloor],
            "TranscriberTheme.ArtworkTokens.desktopDimReducedTransparency": [artwork.desktopDimReducedTransparency],
            "TranscriberTheme.ArtworkTokens.glowRestOpacity": [artwork.glowRestOpacity],
            "TranscriberTheme.ArtworkTokens.glowBoost": [artwork.glowBoost],
            "TranscriberTheme.ArtworkTokens.glowRadius": [Double(artwork.glowRadius)],
            "TranscriberTheme.ArtworkTokens.glowRadiusGrowth": [artwork.glowRadiusGrowth],
            "TranscriberTheme.ArtworkTokens.sunGlowRadius": [Double(artwork.sunGlowRadius)],
            "TranscriberTheme.ArtworkTokens.sunGlowBuildUpGrowth": [Double(artwork.sunGlowBuildUpGrowth)],
            "TranscriberTheme.ArtworkTokens.sunGlowFlareGrowth": [Double(artwork.sunGlowFlareGrowth)],
            "TranscriberTheme.ArtworkTokens.gridGlowRadius": [Double(artwork.gridGlowRadius)],
            "TranscriberTheme.ArtworkTokens.shaderScaleFloor": [artwork.shaderScaleFloor],
            "TranscriberTheme.ArtworkTokens.shaderScaleStandard": [artwork.shaderScaleStandard],
            "TranscriberTheme.ArtworkTokens.shaderScaleFull": [artwork.shaderScaleFull],
            "TranscriberTheme.ArtworkTokens.shaderSlowFrameMs": [artwork.shaderSlowFrameMs],
            "TranscriberTheme.ArtworkTokens.shaderCheapFrameMs": [artwork.shaderCheapFrameMs],
        ]
    }

    // MARK: - Tests

    @Test("the Veil rows sit outside the colour role map and cover every mapped concept")
    func veilRowsCoverTheMapping() throws {
        let text = try Self.mappingText()
        let roleMap = try #require(Self.block(between: "<!-- role-map:start -->", and: "<!-- role-map:end -->", in: text))
        #expect(roleMap.contains("| backgroundDeep |"))
        #expect(!roleMap.contains("Veil") && !roleMap.contains("MotionTokens") && !roleMap.contains("ArtworkTokens"),
                "the Veil rows must stay outside the colour role map")

        let rows = try #require(Self.veilRows(in: text))
        #expect(rows.count == 13, "the Veil mapping carries \(rows.count) rows, expected 13")
        let concepts = [
            "Popup row height", "List inset", "Text opacities", "Popup radius", "Menu surface glass",
            "Fourteen overlay layouts", "Theme palettes", "Bundled display fonts", "VeilPicker",
            "Countdown ring", "Urgency glow", "Click ripples", "Menu bar icon",
        ]
        for concept in concepts {
            #expect(rows.contains { $0[0].contains(concept) }, "missing the Veil mapping row for \(concept)")
        }
        for row in rows {
            #expect(!row[1].isEmpty && row[1].contains("Veil/"), "\(row[0]) names no Veil source")
            let namesShared = row[2].contains("Transcriber") || row[2].contains("AppFonts")
                || row[2].contains("MeetingNowOverlayView") || row[2].contains("MenuBarIconRenderer")
            #expect(namesShared, "\(row[0]) names no shared token or component")
            #expect(!row[3].isEmpty, "\(row[0]) has no verdict")
        }
        for token in [
            "TranscriberTheme.MotionTokens.popIn", "TranscriberTheme.MotionTokens.popScale",
            "TranscriberTheme.EasingTokens.standard",
            "TranscriberTheme.ArtworkTokens.glassTintOpacity", "TranscriberTheme.ArtworkTokens.glowRestOpacity",
            "TranscriberTheme.ArtworkTokens.shaderScaleFloor",
        ] {
            #expect(text.contains(token), "mapping.md does not name \(token)")
        }
        #expect(Self.veilRows(in: "no markers") == nil)
    }

    @Test("every motion and artwork token in mapping.md resolves to its Swift value")
    func tokenTableResolvesToSwift() throws {
        let rows = try #require(Self.tokenRows(from: try Self.mappingText()))
        let resolved = Self.resolvedTokens
        #expect(Set(rows.map(\.token)) == Set(resolved.keys))
        for row in rows {
            let expected = try #require(resolved[row.token], "no Swift value for \(row.token)")
            #expect(row.values.count == expected.count, "\(row.token) documents \(row.values.count) values, Swift has \(expected.count)")
            for (documented, actual) in zip(row.values, expected) {
                #expect(abs(documented - actual) < 0.000001, "\(row.token) documents \(documented), Swift resolves \(actual)")
            }
        }
    }

    @Test("no motion or artwork token bypasses the mapping table")
    func everyDeclaredTokenHasARow() throws {
        let source = try String(contentsOf: Self.themeURL, encoding: .utf8)
        let marker = "// MARK: - 9. MOTION AND ARTWORK"
        let range = try #require(source.range(of: marker), "the motion and artwork section is missing from the theme")
        let tail = String(source[range.lowerBound...])
        let declared = Self.declaredNames(#"^\s*static let (\w+)(?:: TimeInterval)? = "#, in: tail)
        let mapped = Self.resolvedTokens.keys.compactMap { $0.split(separator: ".").last.map(String.init) }
        #expect(!declared.isEmpty)
        #expect(Set(declared) == Set(mapped), "declared \(declared.sorted()) against mapped \(mapped.sorted())")
    }

    @Test("the motion, glow and shader tokens keep their bounds and tier order")
    func tokenBoundsHold() {
        let motion = TranscriberTheme.MotionTokens.self
        let artwork = TranscriberTheme.ArtworkTokens.self
        for duration in [
            motion.popIn, motion.riseDuration, motion.bloomDuration,
            motion.driftDuration, motion.dropDuration, motion.typewriterDuration,
            motion.urgencyWindow, motion.goMoment, motion.urgencySweep, motion.settleAfterStart,
        ] {
            #expect(duration > 0, "a motion duration must be positive, got \(duration)")
        }
        #expect(motion.popScale > 0.9 && motion.popScale < 1)
        for bounce in [motion.riseBounce, motion.bloomBounce, motion.dropBounce] {
            #expect(bounce >= 0 && bounce <= 1, "spring bounce \(bounce) is outside 0...1")
        }
        #expect(artwork.shaderScaleFloor < artwork.shaderScaleStandard)
        #expect(artwork.shaderScaleStandard < artwork.shaderScaleFull)
        #expect(artwork.shaderScaleFloor >= 0.25 && artwork.shaderScaleFull <= 1)
        #expect(artwork.shaderCheapFrameMs > 0 && artwork.shaderCheapFrameMs < artwork.shaderSlowFrameMs)
        #expect(artwork.glassTintOpacity <= 1 && artwork.glassTintOpacity > artwork.glassFillOpacity)
        #expect(artwork.glassBorderOpacity > 0 && artwork.glassBorderOpacity <= 1)
        #expect(artwork.glowRestOpacity >= 0 && artwork.glowRestOpacity <= 1)
        #expect(artwork.glowBoost >= 0 && artwork.glowBoost <= 1)
        #expect(artwork.glowRadius > 0 && artwork.glowRadiusGrowth > 0)
        for curve in [TranscriberTheme.EasingTokens.standard, TranscriberTheme.EasingTokens.soft, TranscriberTheme.EasingTokens.linear] {
            for value in [curve.x1, curve.y1, curve.x2, curve.y2] {
                #expect(value >= 0 && value <= 1, "easing control point \(value) is outside 0...1")
            }
        }
    }

    @Test("Increase Contrast keeps the list hairline at the strength of the surface border")
    func listHairlineFollowsSurfaceBorder() {
        let setting = TranscriberTheme.contrast
        let before = setting.forced
        defer { setting.forced = before }

        setting.forced = false
        #expect(TranscriberTheme.listHairline == Color(hex: TranscriberTheme.listHairlineHex))
        setting.forced = true
        #expect(TranscriberTheme.listHairline == TranscriberTheme.surfaceBorder)
    }

    @Test("Reduce Motion removes every animation built from the motion tokens")
    func reduceMotionRemovesTokenAnimations() {
        for curve in [TranscriberTheme.EasingTokens.standard, TranscriberTheme.EasingTokens.soft, TranscriberTheme.EasingTokens.linear] {
            let animation = curve.animation(duration: TranscriberTheme.MotionTokens.popIn)
            #expect(TranscriberMotion.animation(animation, reduceMotion: true) == nil)
            #expect(TranscriberMotion.animation(animation, reduceMotion: false) != nil)
        }
        let springs = [
            Animation.spring(duration: TranscriberTheme.MotionTokens.riseDuration, bounce: TranscriberTheme.MotionTokens.riseBounce),
            Animation.spring(duration: TranscriberTheme.MotionTokens.bloomDuration, bounce: TranscriberTheme.MotionTokens.bloomBounce),
            Animation.spring(duration: TranscriberTheme.MotionTokens.dropDuration, bounce: TranscriberTheme.MotionTokens.dropBounce),
        ]
        for animation in springs {
            #expect(TranscriberMotion.animation(animation, reduceMotion: true) == nil)
            #expect(TranscriberMotion.animation(animation, reduceMotion: false) != nil)
        }
    }

    // MARK: - Helpers

    /// This file sits four folders deep inside the app folder, so four parents reach `app/`.
    private static var appURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static var mappingURL: URL { appURL.appendingPathComponent("design-system/styles/mapping.md") }
    private static var themeURL: URL {
        appURL.appendingPathComponent("native/sources/native-app/design-system/tokens/theme.swift")
    }

    private static func mappingText() throws -> String {
        try String(contentsOf: mappingURL, encoding: .utf8)
    }

    private static func curveValues(_ curve: TranscriberTheme.EasingTokens.Curve) -> [Double] {
        [curve.x1, curve.y1, curve.x2, curve.y2]
    }

    private static func tableCells(_ row: String) -> [String] {
        var cells = row.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        if cells.first?.isEmpty == true { cells.removeFirst() }
        if cells.last?.isEmpty == true { cells.removeLast() }
        return cells
    }

    private static func clean(_ cell: String) -> String {
        var value = cell.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("`") { value.removeFirst() }
        if value.hasSuffix("`") { value.removeLast() }
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func declaredNames(_ pattern: String, in source: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else { return [] }
        let range = NSRange(source.startIndex..., in: source)
        return regex.matches(in: source, range: range).compactMap { match in
            Range(match.range(at: 1), in: source).map { String(source[$0]) }
        }
    }
}
