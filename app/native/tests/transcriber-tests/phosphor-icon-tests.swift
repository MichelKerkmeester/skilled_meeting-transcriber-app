// ───────────────────────────────────────────────────────────────
// MODULE: Phosphor Icon Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

@Suite("Phosphor icon system")
struct PhosphorIconTests {
    static var appURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static func descriptor(_ symbol: String) -> TranscriberGlyphDescriptor? {
        TranscriberGlyphTranslation.descriptor(for: symbol)
    }

    @Test("Glyph tokens carry the four Phosphor frame sizes and weights")
    func glyphTokens() {
        let fixed = TranscriberMetrics.fixed
        #expect(fixed.glyphSmall == 14)
        #expect(fixed.glyphMedium == 16)
        #expect(fixed.glyphLarge == 20)
        #expect(fixed.glyphDisplay == 32)
        #expect(fixed.glyphWeightLine == .bold)
        #expect(fixed.glyphWeightState == .fill)
        #expect(fixed.glyphWeightDisplay == .regular)
        #expect(TranscriberGlyphWeight.line.iconWeight == .bold)
        #expect(TranscriberGlyphWeight.state.iconWeight == .fill)
        #expect(TranscriberGlyphWeight.display.iconWeight == .regular)
        #expect(TranscriberGlyphWeight.allCases.map(\.rawValue) == ["line", "state", "display"])
        #expect(TranscriberIconBadge.allCases.contains(.none))
        #expect(TranscriberIconBadge.plus.iconBadge == .plus)
        #expect(TranscriberIconBadge.none.iconBadge == nil)
    }

    @Test("The translation table holds one entry for every changeable SF symbol")
    func translationTableCoversMapping() throws {
        #expect(TranscriberGlyphTranslation.table.count == 255)
        for (symbol, glyph) in TranscriberGlyphTranslation.table {
            #expect(!symbol.isEmpty)
            #expect(TranscriberPhosphorName.allCases.contains(glyph.name), "\(symbol) has no TranscriberPhosphorName")
            #expect([.line, .state, .display].contains(glyph.weight))
        }
        // System-owned names stay on the system symbol.
        #expect(Self.descriptor("apple.logo") == nil)
        #expect(Self.descriptor("not.a.real.symbol") == nil)
    }

    @Test("The weak matches compose the nearest glyph with a meaning-keeping badge")
    func weakMatchesComposeBadges() {
        let badged = TranscriberGlyphTranslation.table.filter { $0.value.badge != nil }
        #expect(badged.count == 16)
        #expect(Self.descriptor("clock.badge.questionmark") == TranscriberGlyphDescriptor(name: .clock, weight: .line, badge: .questionMark))
        #expect(Self.descriptor("doc.badge.gearshape") == TranscriberGlyphDescriptor(name: .fileText, weight: .line, badge: .gear))
        #expect(Self.descriptor("folder.badge.gearshape") == TranscriberGlyphDescriptor(name: .folderSimple, weight: .line, badge: .gear))
        #expect(Self.descriptor("exclamationmark.bubble") == TranscriberGlyphDescriptor(name: .chatCircleDots, weight: .line, badge: .warning))
        #expect(Self.descriptor("exclamationmark.bubble.fill") == TranscriberGlyphDescriptor(name: .chatCircleDots, weight: .state, badge: .warning))
        #expect(Self.descriptor("exclamationmark.lock") == TranscriberGlyphDescriptor(name: .lockKey, weight: .line, badge: .warning))
        #expect(Self.descriptor("iphone.and.arrow.forward") == TranscriberGlyphDescriptor(name: .deviceMobile, weight: .line, badge: .arrowRight))
        #expect(Self.descriptor("mic.badge.plus") == TranscriberGlyphDescriptor(name: .microphone, weight: .line, badge: .plus))
        #expect(Self.descriptor("questionmark.bubble") == TranscriberGlyphDescriptor(name: .question, weight: .line, badge: .chat))
        #expect(Self.descriptor("rectangle.dashed.badge.record") == TranscriberGlyphDescriptor(name: .selectionBackground, weight: .line, badge: .record))
        #expect(Self.descriptor("text.badge.checkmark") == TranscriberGlyphDescriptor(name: .listChecks, weight: .line, badge: .check))
        #expect(Self.descriptor("text.badge.plus") == TranscriberGlyphDescriptor(name: .textAlignLeft, weight: .line, badge: .plus))
        #expect(Self.descriptor("text.viewfinder") == TranscriberGlyphDescriptor(name: .scan, weight: .line, badge: .text))
        #expect(Self.descriptor("waveform.badge.exclamationmark") == TranscriberGlyphDescriptor(name: .waveform, weight: .line, badge: .warning))
        #expect(Self.descriptor("waveform.badge.magnifyingglass") == TranscriberGlyphDescriptor(name: .waveform, weight: .line, badge: .magnifyingGlass))
        #expect(Self.descriptor("waveform.badge.microphone") == TranscriberGlyphDescriptor(name: .waveform, weight: .line, badge: .microphone))
    }

    @Test("State symbols keep Fill and line symbols keep Bold")
    func weightsFollowTheSymbolMeaning() {
        #expect(Self.descriptor("play.fill") == TranscriberGlyphDescriptor(name: .play, weight: .state))
        #expect(Self.descriptor("pause.fill") == TranscriberGlyphDescriptor(name: .pause, weight: .state))
        #expect(Self.descriptor("stop.fill") == TranscriberGlyphDescriptor(name: .stop, weight: .state))
        #expect(Self.descriptor("checkmark.circle.fill") == TranscriberGlyphDescriptor(name: .checkCircle, weight: .state))
        #expect(Self.descriptor("folder.fill") == TranscriberGlyphDescriptor(name: .folderSimple, weight: .state))
        #expect(Self.descriptor("play") == nil)
        #expect(Self.descriptor("checkmark") == TranscriberGlyphDescriptor(name: .check, weight: .line))
        #expect(Self.descriptor("folder") == TranscriberGlyphDescriptor(name: .folderSimple, weight: .line))
        #expect(Self.descriptor("square.and.pencil") == TranscriberGlyphDescriptor(name: .notePencil, weight: .line))
        #expect(Self.descriptor("sparkles") == TranscriberGlyphDescriptor(name: .sparkle, weight: .line))
        #expect(Self.descriptor("trash") == TranscriberGlyphDescriptor(name: .trash, weight: .line))
        #expect(Self.descriptor("person.2") == TranscriberGlyphDescriptor(name: .users, weight: .line))
        #expect(Self.descriptor("person.2.fill") == TranscriberGlyphDescriptor(name: .users, weight: .state))
        // The Live meeting sign is one drawing at every size: three heads under a badge blurred
        // into a blob at 14 points, and it has to stand apart from the two heads of In person.
        #expect(Self.descriptor("person.2.wave.2") == TranscriberGlyphDescriptor(name: .userSound, weight: .line))
        #expect(Self.descriptor("mic") == TranscriberGlyphDescriptor(name: .microphone, weight: .line))
        #expect(Self.descriptor("record.circle") == TranscriberGlyphDescriptor(name: .record, weight: .line))
    }

    @Test("Every menu bar choice translates to an 18 point template image")
    func menuBarChoicesTranslate() {
        let choices = ["mic.fill", "waveform", "bubble.left.fill", "text.bubble", "pencil.line", "brain.head.profile",
                       "sparkles", "headphones", "person.wave.2", "character.bubble", "doc.text"]
        for choice in choices {
            #expect(Self.descriptor(choice) != nil, "\(choice)")
            let image = TranscriberGlyphImage.image(forSFSymbol: choice, size: 18)
            #expect(image != nil, "\(choice)")
            #expect(image?.isTemplate == true, "\(choice)")
            #expect(image?.size == NSSize(width: 18, height: 18), "\(choice)")
        }
        #expect(TranscriberGlyphImage.image(forSFSymbol: "not.a.real.symbol", size: 18) == nil)
        // The custom marks stay custom, and the logo choice keeps its own renderer.
        #expect(TranscriberGlyphTranslation.descriptor(for: "transcriber") == nil)
        let glyph = TranscriberGlyphImage.image(.check, weight: .state, size: 16)
        #expect(glyph.isTemplate)
        #expect(glyph.size == NSSize(width: 16, height: 16))
    }

    @Test("Every generated Phosphor name resolves and matches the pinned manifest")
    func everyPhosphorNameResolves() throws {
        let root = Self.appURL
        let manifestURL = root.appendingPathComponent("design-system/assets/icons/phosphor/manifest.json")
        let data = try Data(contentsOf: manifestURL)
        struct Manifest: Decodable {
            let package: String
            let version: String
            let license: String
            let files: [String: String]
        }
        let manifest = try JSONDecoder().decode(Manifest.self, from: data)
        #expect(manifest.package == "@phosphor-icons/core")
        #expect(manifest.version == "2.1.1")
        #expect(manifest.license == "MIT")
        let bold = manifest.files.keys.filter { $0.hasPrefix("bold/") }
        #expect(bold.count == 200)
        #expect(TranscriberPhosphorName.allCases.count == 200)
        let cases = Set(TranscriberPhosphorName.allCases.map(\.rawValue))
        for path in bold {
            let file = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
            let stem = file.hasSuffix("-bold") ? String(file.dropLast(5)) : file
            let camel = stem.split(separator: "-").enumerated().map { index, part in
                index == 0 ? String(part) : part.prefix(1).uppercased() + part.dropFirst()
            }.joined()
            #expect(cases.contains(camel), "\(stem) has no TranscriberPhosphorName case")
        }
    }

    @Test("Every phosphor name in the approved mapping resolves")
    func mappingRowsResolve() throws {
        let mapping = Self.appURL.deletingLastPathComponent()
            .appendingPathComponent("specs/system/010-app-fork-improvements/095-phosphor-icons/mapping.tsv")
        guard FileManager.default.fileExists(atPath: mapping.path) else { return }
        let text = try String(contentsOf: mapping, encoding: .utf8)
        let rows = text.split(separator: "\n").dropFirst().map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
        func camel(_ name: String) -> String {
            let parts = name.split(separator: "-")
            return String(parts[0]) + parts.dropFirst().map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
        }
        for row in rows where row.count >= 7 {
            let source = row[0], current = row[1], phosphor = row[3], changeable = row[5]
            if source == "sf-symbol", changeable != "no" {
                #expect(Self.descriptor(current) != nil, "SF symbol \(current) has no translation")
                #expect(TranscriberPhosphorName(rawValue: camel(phosphor)) != nil, "\(phosphor) does not resolve")
            }
            if source == "lucide-aiicon" {
                #expect(TranscriberPhosphorName(rawValue: camel(phosphor)) != nil, "\(phosphor) does not resolve")
            }
        }
    }

    /// The labels VoiceOver can reach in a hosted view, walked through the accessibility tree.
    /// SwiftUI builds that tree after layout, so the walk lets the run loop settle first.
    @MainActor
    static func spokenLabels<Content: View>(_ view: Content) async -> [String] {
        _ = NSApplication.shared
        // SwiftUI builds its accessibility tree for a hosted view only while this is on.
        let attribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
        let previous = NSApp.accessibilityAttributeValue(attribute)
        NSApp.accessibilitySetValue(true, forAttribute: attribute)
        defer { NSApp.accessibilitySetValue(previous, forAttribute: attribute) }
        let host = NSHostingView(rootView: view.frame(width: 120, height: 40))
        // A window that is never ordered in still builds the accessibility tree, and is never
        // on screen.
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 120, height: 40), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        for _ in 0..<5 {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(25))
        }
        func walk(_ node: Any) -> [String] {
            guard let object = node as? NSObject else { return [] }
            func text(_ name: String) -> String? {
                let selector = NSSelectorFromString(name)
                guard object.responds(to: selector) else { return nil }
                return object.perform(selector)?.takeUnretainedValue() as? String
            }
            let spoken = [text("accessibilityLabel"), text("accessibilityValue")].compactMap { $0 }.filter { !$0.isEmpty }
            let selector = NSSelectorFromString("accessibilityChildren")
            let children = object.responds(to: selector)
                ? object.perform(selector)?.takeUnretainedValue() as? [Any] ?? []
                : []
            return spoken + children.flatMap(walk)
        }
        defer { window.contentView = nil; window.close() }
        return walk(host)
    }

    @Test("A glyph is hidden from VoiceOver unless it is given its own label")
    @MainActor
    func labelledGlyphsAreRead() async {
        // The walk itself must reach a plain text, or an empty result proves nothing.
        #expect(await Self.spokenLabels(Text("Control")).contains("Control"))
        #expect(await Self.spokenLabels(TranscriberIcon(.warning, label: "Capture refused")).contains("Capture refused"))
        #expect(await Self.spokenLabels(TranscriberStoredIcon(symbol: "link", label: "Has follow-up meetings"))
            .contains("Has follow-up meetings"))
        // An unlabelled glyph is silent, and so is the system-symbol fallback of a stored name
        // with no Phosphor counterpart, which would otherwise read its raw symbol name.
        #expect(await Self.spokenLabels(HStack { TranscriberStoredIcon(symbol: "apple.logo"); TranscriberIcon(.warning) }).isEmpty)
    }

    @Test("A menu label glyph is inked in the secondary text role, never left as black template ink")
    func menuLabelGlyphIsInked() throws {
        let template = TranscriberGlyphImage.image(.funnelSimple, size: 14)
        let inked = TranscriberGlyphImage.inked(template, NSColor.transcriberHex(TranscriberTheme.textSecondaryHex))
        #expect(!inked.isTemplate)
        #expect(inked.size == template.size)
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 28, pixelsHigh: 28, bitsPerSample: 8,
                                                   samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        inked.draw(in: NSRect(x: 0, y: 0, width: 28, height: 28))
        NSGraphicsContext.restoreGraphicsState()
        var brightest: CGFloat = 0
        for x in 0..<28 {
            for y in 0..<28 {
                guard let color = bitmap.colorAt(x: x, y: y), color.alphaComponent > 0.9 else { continue }
                brightest = max(brightest, color.redComponent)
            }
        }
        // 0xB4 is 0.71: the ink is the role's grey, not the template's black.
        #expect(abs(brightest - 0xB4 / 255.0) < 0.03)
    }

    @Test("A menu label glyph takes the ink of the label it sits in, so it reads on an accent fill")
    func menuLabelGlyphTakesItsLabelInk() throws {
        func inkOf(_ image: NSImage) throws -> (CGFloat, CGFloat, CGFloat) {
            let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 28, pixelsHigh: 28,
                                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                                       isPlanar: false, colorSpaceName: .deviceRGB,
                                                       bytesPerRow: 0, bitsPerPixel: 0))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
            image.draw(in: NSRect(x: 0, y: 0, width: 28, height: 28))
            NSGraphicsContext.restoreGraphicsState()
            for x in 0..<28 {
                for y in 0..<28 {
                    if let color = bitmap.colorAt(x: x, y: y), color.alphaComponent > 0.95 {
                        return (color.redComponent, color.greenComponent, color.blueComponent)
                    }
                }
            }
            Issue.record("the glyph drew no opaque pixel")
            return (0, 0, 0)
        }
        func expected(_ color: Color) throws -> (CGFloat, CGFloat, CGFloat) {
            let rgb = try #require(NSColor(color).usingColorSpace(.deviceRGB))
            return (rgb.redComponent, rgb.greenComponent, rgb.blueComponent)
        }
        let metrics = TranscriberMetrics.fixed
        for ink in [TranscriberTheme.onAccent, TranscriberTheme.accentText, TranscriberTheme.textTertiary] {
            let drawn = try inkOf(try #require(metrics.menuLabelGlyph("chevron.down", ink: ink)))
            let want = try expected(ink)
            #expect(abs(drawn.0 - want.0) < 0.03 && abs(drawn.1 - want.1) < 0.03 && abs(drawn.2 - want.2) < 0.03)
        }
        // With no role named, the glyph keeps the secondary text ink.
        let plain = try inkOf(try #require(metrics.menuLabelGlyph("chevron.down")))
        #expect(abs(plain.0 - 0xB4 / 255.0) < 0.03)
    }

    @Test("A described AppKit glyph is a copy, so the shared cached image never changes")
    func describedGlyphImageIsACopy() {
        let shared = TranscriberGlyphImage.image(.waveform, size: 18)
        let described = TranscriberGlyphImage.image(.waveform, size: 18, accessibilityDescription: "Skilled Transcriber")
        #expect(described !== shared)
        #expect(described.accessibilityDescription == "Skilled Transcriber")
        #expect(described.isTemplate)
        #expect(described.size == NSSize(width: 18, height: 18))
        #expect(TranscriberGlyphImage.image(.waveform, size: 18) === shared)
        #expect(shared.accessibilityDescription == nil)
        #expect(TranscriberGlyphImage.image(forSFSymbol: "waveform", size: 18, accessibilityDescription: "Mark")?
            .accessibilityDescription == "Mark")
    }
}
