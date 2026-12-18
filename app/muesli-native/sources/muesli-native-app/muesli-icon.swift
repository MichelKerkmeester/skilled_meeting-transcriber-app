// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Icon
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
import AIElementsSwift
import AppKit
import SwiftUI

/// The weight a glyph role draws with: Bold for the default line weight, Fill for an active or
/// selected state glyph and Regular for display sizes of 24 points and up.
enum MuesliGlyphWeight: String, CaseIterable, Sendable {
    case line
    case state
    case display

    var iconWeight: AIIconWeight {
        switch self {
        case .line: return MuesliTheme.glyphWeightLine
        case .state: return MuesliTheme.glyphWeightState
        case .display: return MuesliTheme.glyphWeightDisplay
        }
    }
}

/// The optional small glyph composed onto a primary glyph's lower trailing corner.
enum MuesliIconBadge: String, CaseIterable, Sendable {
    case none
    case plus
    case gear
    case warning
    case questionMark
    case arrowRight
    case microphone
    case magnifyingGlass
    case check
    case record
    case waveform
    case text
    case chat

    var iconBadge: AIIconBadge? {
        switch self {
        case .none: return nil
        case .plus: return .plus
        case .gear: return .gear
        case .warning: return .warning
        case .questionMark: return .questionMark
        case .arrowRight: return .arrowRight
        case .microphone: return .microphone
        case .magnifyingGlass: return .magnifyingGlass
        case .check: return .check
        case .record: return .record
        case .waveform: return .waveform
        case .text: return .text
        case .chat: return .chat
        }
    }
}

/// A Phosphor glyph at one of the four design system glyph sizes. Decorative by default; an
/// icon-only control carries its own accessibility label.
struct MuesliIcon: View {
    let name: AIIconName
    var size: CGFloat
    var weight: MuesliGlyphWeight
    var badge: MuesliIconBadge

    init(_ name: AIIconName, size: CGFloat = MuesliTheme.glyphMedium, weight: MuesliGlyphWeight = .line,
         badge: MuesliIconBadge = .none) {
        self.name = name
        self.size = size
        self.weight = weight
        self.badge = badge
    }

    var body: some View {
        AIIcon(name, size: size, weight: weight.iconWeight, badge: badge.iconBadge)
    }
}

/// A glyph named by an SF Symbol string from stored data, a template, a chat skill or one of the
/// shared symbol-string tables. The name is translated on read. A name with no Phosphor
/// counterpart falls back to the system symbol without rewriting the stored value.
struct MuesliStoredIcon: View {
    let symbol: String
    var size: CGFloat = MuesliTheme.glyphMedium
    var weight: MuesliGlyphWeight? = nil

    var body: some View {
        if let glyph = MuesliGlyphTranslation.descriptor(for: symbol) {
            AIIcon(glyph.name, size: size, weight: weight?.iconWeight ?? glyph.weight.iconWeight,
                   badge: glyph.badge?.iconBadge)
        } else {
            Image(systemName: symbol)
                .font(.system(size: size / 1.2))
                .frame(width: size, height: size)
        }
    }
}

/// Template `NSImage` copies of Phosphor glyphs for AppKit-drawn surfaces. Literal call sites
/// pass an `AIIconName`, and stored SF names go through the same read-time translation as
/// `MuesliStoredIcon`.
enum MuesliGlyphImage {
    static func image(_ name: AIIconName, weight: MuesliGlyphWeight = .line, size: CGFloat = 16,
                      badge: MuesliIconBadge = .none) -> NSImage {
        AIIconImage.image(name, weight: weight.iconWeight, size: size, badge: badge.iconBadge)
    }

    static func image(forSFSymbol symbol: String, size: CGFloat = 16) -> NSImage? {
        guard let glyph = MuesliGlyphTranslation.descriptor(for: symbol) else { return nil }
        return AIIconImage.image(glyph.name, weight: glyph.weight.iconWeight, size: size,
                                 badge: glyph.badge?.iconBadge)
    }

    static func image(symbol: String, size: CGFloat = 16) -> NSImage {
        image(forSFSymbol: symbol, size: size)
            ?? NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            ?? NSImage(size: NSSize(width: size, height: size))
    }
}
