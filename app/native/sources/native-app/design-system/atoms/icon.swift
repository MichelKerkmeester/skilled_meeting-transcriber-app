// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Icon
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

/// The weight a glyph role draws with: Bold for the default line weight, Fill for an active or
/// selected state glyph and Regular for display sizes of 24 points and up.
enum TranscriberGlyphWeight: String, CaseIterable, Sendable {
    case line
    case state
    case display

    var iconWeight: TranscriberPhosphorWeight {
        switch self {
        case .line: return TranscriberTheme.glyphWeightLine
        case .state: return TranscriberTheme.glyphWeightState
        case .display: return TranscriberTheme.glyphWeightDisplay
        }
    }
}

/// The optional small glyph composed onto a primary glyph's lower trailing corner.
enum TranscriberIconBadge: String, CaseIterable, Sendable {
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

    var iconBadge: TranscriberPhosphorBadge? {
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

/// A Phosphor glyph at one of the five design system glyph sizes. Decorative by default; an
/// icon-only control carries its own accessibility label. A glyph that carries meaning on its
/// own, such as a warning beside a title or a status mark in a row, passes `label`, and VoiceOver
/// reads that label as an image. A trailing `.accessibilityLabel` cannot do this: the glyph is
/// already hidden, and a hidden element stays hidden whatever label it is given.
struct TranscriberIcon: View {
    let name: TranscriberPhosphorName
    var size: CGFloat
    var weight: TranscriberGlyphWeight
    var badge: TranscriberIconBadge
    var label: String?

    init(_ name: TranscriberPhosphorName, size: CGFloat = TranscriberTheme.glyphMedium, weight: TranscriberGlyphWeight = .line,
         badge: TranscriberIconBadge = .none, label: String? = nil) {
        self.name = name
        self.size = size
        self.weight = weight
        self.badge = badge
        self.label = label
    }

    var body: some View {
        TranscriberIconAccessibility(label: label) {
            TranscriberPhosphorIcon(name, size: size, weight: weight.iconWeight, badge: badge.iconBadge, isDecorative: label == nil)
        }
    }
}

/// Hides a glyph from VoiceOver, or, with a label, exposes it as one image element read by that
/// label, as Radix's Accessible Icon does.
private struct TranscriberIconAccessibility<Glyph: View>: View {
    let label: String?
    @ViewBuilder let glyph: () -> Glyph

    var body: some View {
        if let label {
            glyph()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label)
                .accessibilityAddTraits(.isImage)
        } else {
            glyph().accessibilityHidden(true)
        }
    }
}

/// A glyph named by an SF Symbol string from stored data, a template, a chat skill or one of the
/// shared symbol-string tables. The name is translated on read. A name with no Phosphor
/// counterpart falls back to the system symbol without rewriting the stored value.
struct TranscriberStoredIcon: View {
    /// A Phosphor frame is 1.2 times the SF point size it replaces, so the fallback symbol draws
    /// at the frame divided by this to keep the same optical size.
    static let sfOpticalScale: CGFloat = 1.2

    let symbol: String
    var size: CGFloat = TranscriberTheme.glyphMedium
    var weight: TranscriberGlyphWeight? = nil
    /// Set only when the glyph carries meaning on its own; see `TranscriberIcon.label`.
    var label: String? = nil

    var body: some View {
        // The fallback system symbol is hidden too, or VoiceOver would read its raw symbol name.
        TranscriberIconAccessibility(label: label) {
            if let glyph = TranscriberGlyphTranslation.descriptor(for: symbol) {
                TranscriberPhosphorIcon(glyph.name, size: size, weight: weight?.iconWeight ?? glyph.weight.iconWeight,
                       badge: glyph.badge?.iconBadge, isDecorative: label == nil)
            } else {
                Image(systemName: symbol)
                    .font(TranscriberTheme.symbolFont(size: size / Self.sfOpticalScale))
                    .frame(width: size, height: size)
            }
        }
    }
}

/// Template `NSImage` copies of Phosphor glyphs for AppKit-drawn surfaces. Literal call sites
/// pass an `TranscriberPhosphorName`, and stored SF names go through the same read-time translation as
/// `TranscriberStoredIcon`.
///
/// The images come from a shared cache, so a caller never changes one in place. A caller that
/// needs VoiceOver to name the image passes `accessibilityDescription` and gets its own copy,
/// and a caller that needs another size asks for that size.
enum TranscriberGlyphImage {
    static func image(_ name: TranscriberPhosphorName, weight: TranscriberGlyphWeight = .line, size: CGFloat = 16,
                      badge: TranscriberIconBadge = .none, accessibilityDescription: String? = nil) -> NSImage {
        described(TranscriberPhosphorImage.image(name, weight: weight.iconWeight, size: size, badge: badge.iconBadge),
                  accessibilityDescription)
    }

    static func image(forSFSymbol symbol: String, size: CGFloat = 16,
                      accessibilityDescription: String? = nil) -> NSImage? {
        guard let glyph = TranscriberGlyphTranslation.descriptor(for: symbol) else { return nil }
        return described(TranscriberPhosphorImage.image(glyph.name, weight: glyph.weight.iconWeight, size: size,
                                           badge: glyph.badge?.iconBadge), accessibilityDescription)
    }

    static func image(symbol: String, size: CGFloat = 16, accessibilityDescription: String? = nil) -> NSImage {
        image(forSFSymbol: symbol, size: size, accessibilityDescription: accessibilityDescription)
            ?? NSImage(systemSymbolName: symbol, accessibilityDescription: accessibilityDescription)
            ?? NSImage(size: NSSize(width: size, height: size))
    }

    /// A copy of a template glyph drawn in one fixed colour, for an AppKit control that draws an
    /// image with its own ink instead of tinting it, such as the label of a borderless menu
    /// button. The app's appearance is always dark, so a fixed theme colour is safe.
    static func inked(_ template: NSImage, _ color: NSColor) -> NSImage {
        let image = NSImage(size: template.size, flipped: false) { rect in
            template.draw(in: rect)
            color.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = template.accessibilityDescription
        return image
    }

    private static func described(_ shared: NSImage, _ description: String?) -> NSImage {
        guard let description, let copy = shared.copy() as? NSImage else { return shared }
        copy.accessibilityDescription = description
        return copy
    }
}
