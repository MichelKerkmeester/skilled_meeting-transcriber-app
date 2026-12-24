// ───────────────────────────────────────────────────────────────
// MODULE: Recording Indicator Style Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import HeadlessPresentationTestSupport
import Testing
import SwiftUI
import AppKit
import Vision
import TranscriberCore
@testable import TranscriberApp

@Suite("Recording indicator style settings")
struct RecordingIndicatorStyleTests {
    @MainActor
    @Test("Compact computer-use expansion renders bounded responses", arguments: [0, 3])
    func compactToolResponses(count: Int) throws {
        let results = ["Opened app", "Read page text", "Inspect page elements — needs approval"]
            .prefix(count).compactMap { NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Full tool response", compactSummary: $0, status: "executed")) }
        let geometry = NotchIndicatorGeometry(cutout: CGRect(x: 200, y: 900, width: 180, height: 32), wingWidth: 110)
        let frame = geometry.instructionFrame(in: CGRect(x: 0, y: 0, width: 1200, height: 900), resultCount: count)
        let hosting = NSHostingView(rootView: NotchLiveInstructionView(
            instruction: "Can you open Twitter on Google Chrome?", status: "Working…",
            appName: "Instruction", appIcon: nil, accent: .blue, toolResults: results,
            onCollapse: {}, onCancel: {}).frame(width: frame.width, height: frame.height))
        let window = NSWindow(contentRect: CGRect(x: -10000, y: -10000, width: frame.width, height: frame.height),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hosting
        defer { window.close() }
        hosting.layoutSubtreeIfNeeded()
        // A 3x bitmap keeps the small Inter glyphs above the OCR confusion threshold.
        let scale: CGFloat = 3
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int((frame.width * scale).rounded(.up)),
            pixelsHigh: Int((frame.height * scale).rounded(.up)),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = NSSize(width: frame.width, height: frame.height)
        hosting.cacheDisplay(in: hosting.bounds, to: bitmap)
        #expect(bitmap.pixelsHigh >= Int(frame.height))
        // Read the rendered pixels so blank or clipped instruction/response/control text fails.
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        let cgImage = try #require(bitmap.cgImage)
        try VNImageRequestHandler(cgImage: cgImage).perform([request])
        let recognized = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        let question = "Can you open Twitter on Google Chrome?"
        // Each phrase carries the confusions this face can make, so a row still matches its own words.
        let expected = [(question, 2), ("Cancel", 0)] + results.map { ($0.message, 1) }
        let recognizedText = recognized.joined(separator: " ")
            .lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
        // ceiling: Vision reads y as v, g as a and Latin a as Cyrillic а (U+0430) on this small Inter face. The question phrase carries at most two confusions and a result row one. Revisit above render scale 3x or on a face change.
        func containsBounded(_ haystack: String, _ needle: String, allowance: Int = 0) -> Bool {
            let hay = Array(haystack)
            let target = Array(needle)
            guard !target.isEmpty, target.count <= hay.count else { return false }
            for start in 0...(hay.count - target.count) {
                var confusions = 0
                var matched = true
                for offset in 0..<target.count where hay[start + offset] != target[offset] {
                    let pair = String([target[offset], hay[start + offset]])
                    if pair == "yv" || pair == "ga" || pair == "a\u{430}" {
                        confusions += 1
                    } else {
                        matched = false
                        break
                    }
                }
                if matched && confusions <= allowance { return true }
            }
            return false
        }
        for (text, allowance) in expected {
            let needle = text.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
            #expect(containsBounded(recognizedText, needle, allowance: allowance),
                    "Missing or clipped content: \(text); rendered: \(recognized)")
        }
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: TranscriberTestHostKeptFolder().appendingPathComponent("transcriber-compact-tool-responses-\(count).png"))
    }

    @MainActor
    @Test("Live instruction panel renders long text and review controls", arguments: [false, true])
    func liveInstructionPanel(review: Bool) throws {
        let renderer = ImageRenderer(content: NotchLiveInstructionView(
            instruction: String(repeating: "Make this paragraph more concise. ", count: 12),
            status: review ? "This action requires confirmation." : "Rewriting selection",
            appName: "TextEdit", appIcon: nil, accent: .blue, requiresReview: review,
            onCollapse: {}, onCancel: {}).frame(width: 440, height: review ? 180 : 115))
        renderer.scale = 2
        let image = try #require(renderer.nsImage)
        let tiff = try #require(image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: tiff))
        #expect(bitmap.pixelsWide == 880)
        #expect(bitmap.pixelsHigh == (review ? 360 : 230))
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: TranscriberTestHostKeptFolder().appendingPathComponent("transcriber-live-instruction-\(review).png"))
    }

    @Test("Indicator palette draws live activity in coral")
    func palette() {
        let color = RecordingIndicatorPalette.accent.usingColorSpace(.sRGB)!
        #expect(abs(color.redComponent - 1) < 0.001)
        #expect(abs(color.greenComponent - 99.0 / 255) < 0.001)
        #expect(abs(color.blueComponent - 99.0 / 255) < 0.001)
        #expect(RecordingIndicatorPalette.accentHex == TranscriberTheme.recordingHex)
    }

    @MainActor
    @Test("Expanded instruction previews render in both modes", arguments: ["Quill", "Computer use"])
    func expandedPreview(mode: String) throws {
        let renderer = ImageRenderer(content: NotchInstructionPreview(accent: .purple, mode: mode, phase: "Needs approval")
            .environment(\.colorScheme, .dark))
        renderer.scale = 2
        let image = try #require(renderer.nsImage)
        let tiff = try #require(image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: tiff))
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: TranscriberTestHostKeptFolder().appendingPathComponent("transcriber-expanded-\(mode).png"))
        #expect(bitmap.pixelsWide == 1400)
    }

    @MainActor
    @Test("Style tiles render at Retina resolution with the Skilled Transcriber mark")
    func renderTiles() throws {
        let content = RecordingIndicatorStylePicker(selection: .classic, onSelect: { _ in })
            .padding(20)
            .frame(width: 900)
            .background(Color(white: 0.09))
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        let image = try #require(renderer.nsImage)
        #expect(image.size.width == 900)
        let tiff = try #require(image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: tiff))
        #expect(bitmap.pixelsWide == 1800)
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: TranscriberTestHostKeptFolder().appendingPathComponent("transcriber-indicator-settings-preview.png"))
    }

    @Test("Legacy style and position combinations preserve their selection")
    func legacyMapping() {
        var config = AppConfig()
        #expect(config.recordingIndicatorStyle == .classic)
        config.indicatorHoverStyle = .shortcutPill
        #expect(config.recordingIndicatorStyle == .minimal)
        config.indicatorAnchor = .notch
        #expect(config.recordingIndicatorStyle == .notch)
    }

    @Test("Switching through Notch preserves position and idle preferences across reload")
    func roundTrip() throws {
        var config = AppConfig()
        config.indicatorAnchor = .bottomLeading
        config.showFloatingIndicator = false
        config.showHotkeyOnFloatingIndicator = false
        config.selectRecordingIndicatorStyle(.notch)
        config.selectRecordingIndicatorStyle(.notch)
        var decoded = try JSONDecoder().decode(AppConfig.self, from: JSONEncoder().encode(config))
        decoded.selectRecordingIndicatorStyle(.minimal)
        #expect(decoded.indicatorAnchor == .bottomLeading)
        #expect(decoded.indicatorHoverStyle == .shortcutPill)
        #expect(!decoded.showFloatingIndicator)
        #expect(!decoded.showHotkeyOnFloatingIndicator)
    }

    @Test("Legacy notch without a saved position returns to top center")
    func legacyNotch() {
        var config = AppConfig()
        config.indicatorAnchor = .notch
        config.selectRecordingIndicatorStyle(.classic)
        #expect(config.indicatorAnchor == .topCenter)
        #expect(config.recordingIndicatorStyle == .classic)
    }
}
