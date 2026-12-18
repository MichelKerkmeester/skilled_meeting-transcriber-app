// ───────────────────────────────────────────────────────────────
// MODULE: Phosphor Icon Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
import AIElementsSwift
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Phosphor icon system")
struct PhosphorIconTests {
    static var appURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static func descriptor(_ symbol: String) -> MuesliGlyphDescriptor? {
        MuesliGlyphTranslation.descriptor(for: symbol)
    }

    @Test("Glyph tokens carry the four Phosphor frame sizes and weights")
    func glyphTokens() {
        let fixed = MuesliMetrics.fixed
        #expect(fixed.glyphSmall == 14)
        #expect(fixed.glyphMedium == 16)
        #expect(fixed.glyphLarge == 20)
        #expect(fixed.glyphDisplay == 32)
        #expect(fixed.glyphWeightLine == .bold)
        #expect(fixed.glyphWeightState == .fill)
        #expect(fixed.glyphWeightDisplay == .regular)
        #expect(MuesliGlyphWeight.line.iconWeight == .bold)
        #expect(MuesliGlyphWeight.state.iconWeight == .fill)
        #expect(MuesliGlyphWeight.display.iconWeight == .regular)
        #expect(MuesliGlyphWeight.allCases.map(\.rawValue) == ["line", "state", "display"])
        #expect(MuesliIconBadge.allCases.contains(.none))
        #expect(MuesliIconBadge.plus.iconBadge == .plus)
        #expect(MuesliIconBadge.none.iconBadge == nil)
    }

    @Test("The translation table holds one entry for every changeable SF symbol")
    func translationTableCoversMapping() throws {
        #expect(MuesliGlyphTranslation.table.count == 255)
        for (symbol, glyph) in MuesliGlyphTranslation.table {
            #expect(!symbol.isEmpty)
            #expect(AIIconName.allCases.contains(glyph.name), "\(symbol) has no AIIconName")
            #expect([.line, .state, .display].contains(glyph.weight))
        }
        // System-owned names stay on the system symbol.
        #expect(Self.descriptor("apple.logo") == nil)
        #expect(Self.descriptor("not.a.real.symbol") == nil)
    }

    @Test("The weak matches compose the nearest glyph with a meaning-keeping badge")
    func weakMatchesComposeBadges() {
        let badged = MuesliGlyphTranslation.table.filter { $0.value.badge != nil }
        #expect(badged.count == 17)
        #expect(Self.descriptor("clock.badge.questionmark") == MuesliGlyphDescriptor(name: .clock, weight: .line, badge: .questionMark))
        #expect(Self.descriptor("doc.badge.gearshape") == MuesliGlyphDescriptor(name: .fileText, weight: .line, badge: .gear))
        #expect(Self.descriptor("folder.badge.gearshape") == MuesliGlyphDescriptor(name: .folderSimple, weight: .line, badge: .gear))
        #expect(Self.descriptor("exclamationmark.bubble") == MuesliGlyphDescriptor(name: .chatCircleDots, weight: .line, badge: .warning))
        #expect(Self.descriptor("exclamationmark.bubble.fill") == MuesliGlyphDescriptor(name: .chatCircleDots, weight: .state, badge: .warning))
        #expect(Self.descriptor("exclamationmark.lock") == MuesliGlyphDescriptor(name: .lockKey, weight: .line, badge: .warning))
        #expect(Self.descriptor("iphone.and.arrow.forward") == MuesliGlyphDescriptor(name: .deviceMobile, weight: .line, badge: .arrowRight))
        #expect(Self.descriptor("mic.badge.plus") == MuesliGlyphDescriptor(name: .microphone, weight: .line, badge: .plus))
        #expect(Self.descriptor("person.2.wave.2") == MuesliGlyphDescriptor(name: .usersThree, weight: .line, badge: .waveform))
        #expect(Self.descriptor("questionmark.bubble") == MuesliGlyphDescriptor(name: .question, weight: .line, badge: .chat))
        #expect(Self.descriptor("rectangle.dashed.badge.record") == MuesliGlyphDescriptor(name: .selectionBackground, weight: .line, badge: .record))
        #expect(Self.descriptor("text.badge.checkmark") == MuesliGlyphDescriptor(name: .listChecks, weight: .line, badge: .check))
        #expect(Self.descriptor("text.badge.plus") == MuesliGlyphDescriptor(name: .textAlignLeft, weight: .line, badge: .plus))
        #expect(Self.descriptor("text.viewfinder") == MuesliGlyphDescriptor(name: .scan, weight: .line, badge: .text))
        #expect(Self.descriptor("waveform.badge.exclamationmark") == MuesliGlyphDescriptor(name: .waveform, weight: .line, badge: .warning))
        #expect(Self.descriptor("waveform.badge.magnifyingglass") == MuesliGlyphDescriptor(name: .waveform, weight: .line, badge: .magnifyingGlass))
        #expect(Self.descriptor("waveform.badge.microphone") == MuesliGlyphDescriptor(name: .waveform, weight: .line, badge: .microphone))
    }

    @Test("State symbols keep Fill and line symbols keep Bold")
    func weightsFollowTheSymbolMeaning() {
        #expect(Self.descriptor("play.fill") == MuesliGlyphDescriptor(name: .play, weight: .state))
        #expect(Self.descriptor("pause.fill") == MuesliGlyphDescriptor(name: .pause, weight: .state))
        #expect(Self.descriptor("stop.fill") == MuesliGlyphDescriptor(name: .stop, weight: .state))
        #expect(Self.descriptor("checkmark.circle.fill") == MuesliGlyphDescriptor(name: .checkCircle, weight: .state))
        #expect(Self.descriptor("folder.fill") == MuesliGlyphDescriptor(name: .folderSimple, weight: .state))
        #expect(Self.descriptor("play") == nil)
        #expect(Self.descriptor("checkmark") == MuesliGlyphDescriptor(name: .check, weight: .line))
        #expect(Self.descriptor("folder") == MuesliGlyphDescriptor(name: .folderSimple, weight: .line))
        #expect(Self.descriptor("square.and.pencil") == MuesliGlyphDescriptor(name: .notePencil, weight: .line))
        #expect(Self.descriptor("sparkles") == MuesliGlyphDescriptor(name: .sparkle, weight: .line))
        #expect(Self.descriptor("trash") == MuesliGlyphDescriptor(name: .trash, weight: .line))
        #expect(Self.descriptor("person.2") == MuesliGlyphDescriptor(name: .users, weight: .line))
        #expect(Self.descriptor("person.2.fill") == MuesliGlyphDescriptor(name: .users, weight: .state))
        #expect(Self.descriptor("mic") == MuesliGlyphDescriptor(name: .microphone, weight: .line))
        #expect(Self.descriptor("record.circle") == MuesliGlyphDescriptor(name: .record, weight: .line))
    }

    @Test("Every menu bar choice translates to an 18 point template image")
    func menuBarChoicesTranslate() {
        let choices = ["mic.fill", "waveform", "bubble.left.fill", "text.bubble", "pencil.line", "brain.head.profile",
                       "sparkles", "headphones", "person.wave.2", "character.bubble", "doc.text"]
        for choice in choices {
            #expect(Self.descriptor(choice) != nil, "\(choice)")
            let image = MuesliGlyphImage.image(forSFSymbol: choice, size: 18)
            #expect(image != nil, "\(choice)")
            #expect(image?.isTemplate == true, "\(choice)")
            #expect(image?.size == NSSize(width: 18, height: 18), "\(choice)")
        }
        #expect(MuesliGlyphImage.image(forSFSymbol: "not.a.real.symbol", size: 18) == nil)
        // The custom marks stay custom, and the logo choice keeps its own renderer.
        #expect(MuesliGlyphTranslation.descriptor(for: "muesli") == nil)
        let glyph = MuesliGlyphImage.image(.check, weight: .state, size: 16)
        #expect(glyph.isTemplate)
        #expect(glyph.size == NSSize(width: 16, height: 16))
    }

    @Test("Every generated Phosphor name resolves and matches the pinned manifest")
    func everyPhosphorNameResolves() throws {
        let root = Self.appURL
        let manifestURL = root.appendingPathComponent("ai-elements-swift/upstream/phosphor/manifest.json")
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
        #expect(AIIconName.allCases.count == 200)
        let cases = Set(AIIconName.allCases.map(\.rawValue))
        for path in bold {
            let file = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
            let stem = file.hasSuffix("-bold") ? String(file.dropLast(5)) : file
            let camel = stem.split(separator: "-").enumerated().map { index, part in
                index == 0 ? String(part) : part.prefix(1).uppercased() + part.dropFirst()
            }.joined()
            #expect(cases.contains(camel), "\(stem) has no AIIconName case")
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
                #expect(AIIconName(rawValue: camel(phosphor)) != nil, "\(phosphor) does not resolve")
            }
            if source == "lucide-aiicon" {
                #expect(AIIconName(rawValue: camel(phosphor)) != nil, "\(phosphor) does not resolve")
            }
        }
    }
}
