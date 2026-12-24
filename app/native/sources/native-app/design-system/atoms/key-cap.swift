// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Key Cap
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. KEY CAP
/// The Raycast key cap: one cap per shortcut, its glyphs set together ("⌘⇧M"), a Graphite fill,
/// a hairline edge, a 4 point radius and the inset top highlight the secondary buttons carry.
/// The preview style enlarges the cap for keyboard teaching and fills it while a key is held.
/// The prompt size is the taller raised cap a hold-and-speak instruction sets around a binding
/// such as "⌥ Right Option": the same Graphite fill with a two point lip and a 6 point radius.
struct TranscriberKeyCap: View {
    enum Style: Equatable {
        case inline, preview, chip
    }

    enum Size: Equatable {
        case inline, prompt
    }

    enum Metrics {
        /// The least box of an inline cap, so one glyph still reads as a key.
        static let inlineMinWidth: CGFloat = 18
        static let inlineMinHeight: CGFloat = 17
        static let chipSize: CGFloat = 12
        static let chipCornerRadius: CGFloat = 6
        static let chipVerticalPadding: CGFloat = 3
        static let chipHorizontalPadding: CGFloat = 6
        static let chipMinHeight: CGFloat = 24
        static let previewCornerRadius: CGFloat = 8
        static let previewHeight: CGFloat = 56
        static let previewLipHeight: CGFloat = 3
        static let previewGlyphSize: CGFloat = 18
        static let previewGlyphLineHeight: CGFloat = 24
        static let previewNameSize: CGFloat = 11
        static let previewNameLineHeight: CGFloat = 17
        static let previewTopPadding: CGFloat = 5
        static let previewHorizontalPadding: CGFloat = 8
        static let previewDefaultWidth: CGFloat = 76
    }

    let glyph: String
    var name: String? = nil
    /// The preview cap's width in unzoomed points, scaled with `rem()` alongside the height.
    var width: CGFloat? = nil
    var style: Style = .inline
    var size: Size = .inline
    var isPressed = false
    /// A preview cap that stands for the chosen key while no key is held: an accent edge, no fill.
    var isChosen = false
    @Environment(\.transcriberZoomExempt) private var exempt
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    /// Actual size on floating surfaces, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    init(glyph: String, name: String? = nil, width: CGFloat? = nil, style: Style = .inline, isPressed: Bool = false,
         size: Size = .inline, isChosen: Bool = false) {
        self.glyph = glyph
        self.name = name
        self.width = width
        self.style = style
        self.isPressed = isPressed
        self.size = size
        self.isChosen = isChosen
    }

    var body: some View {
        if size == .prompt {
            promptBody
        } else {
            switch style {
            case .inline:
                inlineBody
            case .preview:
                previewBody
            case .chip:
                chipBody
            }
        }
    }

    private var promptBody: some View {
        Text(glyph)
            .font(m.callout())
            .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
            .lineLimit(1)
            .padding(.horizontal, m.spacing10)
            .frame(minHeight: m.controlHeight)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: m.cornerSmall)
                        .fill(TranscriberTheme.surfacePrimary)
                        .padding(.top, m.spacing2)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: m.cornerSmall)
                    .strokeBorder(isEnabled ? TranscriberTheme.surfaceBorder : TranscriberTheme.listBorder, lineWidth: 1)
            }
            .fixedSize()
    }

    private var inlineBody: some View {
        Text(glyph)
            .font(m.metadata())
            .foregroundStyle(isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
            .lineLimit(1)
            .padding(.horizontal, m.spacing5)
            .frame(minWidth: m.rem(Metrics.inlineMinWidth), minHeight: m.rem(Metrics.inlineMinHeight))
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: m.cornerTiny)
                        .fill(TranscriberTheme.textPrimary.opacity(TranscriberControlDepth.highlightOpacity(.edge, increasedContrast: false)))
                    RoundedRectangle(cornerRadius: m.cornerTiny)
                        .fill(TranscriberTheme.surfacePrimary)
                        .padding(.top, TranscriberControlDepth.lipHeight)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: m.cornerTiny)
                    .strokeBorder(isEnabled ? TranscriberTheme.surfaceBorder : TranscriberTheme.listBorder, lineWidth: 1)
            }
            .fixedSize()
    }

    private var chipBody: some View {
        Text(glyph)
            .font(m.font(size: Metrics.chipSize))
            .foregroundStyle(isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
            .lineLimit(1)
            .padding(.horizontal, m.rem(Metrics.chipHorizontalPadding))
            .padding(.vertical, m.rem(Metrics.chipVerticalPadding))
            .frame(minHeight: m.rem(Metrics.chipMinHeight))
            .background(
                TranscriberTheme.surfacePrimary,
                in: RoundedRectangle(cornerRadius: m.rem(Metrics.chipCornerRadius))
            )
            .overlay {
                RoundedRectangle(cornerRadius: m.rem(Metrics.chipCornerRadius))
                    .strokeBorder(isEnabled ? TranscriberTheme.surfaceBorder : TranscriberTheme.listBorder,
                                  lineWidth: TranscriberTheme.hairline)
            }
            .fixedSize()
    }

    private var previewBody: some View {
        let capWidth = m.rem(width ?? Metrics.previewDefaultWidth)
        let ink = isPressed ? TranscriberTheme.onAccent : TranscriberTheme.textSecondary
        return ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: m.rem(Metrics.previewCornerRadius))
                .fill(isPressed ? TranscriberTheme.listAsh
                                : isEnabled ? TranscriberTheme.surfaceBorder : TranscriberTheme.listBorder)
                .frame(width: capWidth, height: m.rem(Metrics.previewHeight))
                .offset(y: m.rem(Metrics.previewLipHeight))
            VStack(alignment: .trailing, spacing: 0) {
                if !glyph.isEmpty {
                    Text(glyph)
                        .font(m.font(size: Metrics.previewGlyphSize, weight: .medium))
                        .foregroundStyle(ink)
                        .frame(height: m.rem(Metrics.previewGlyphLineHeight))
                }
                if let name, !name.isEmpty {
                    Text(name)
                        .font(m.font(size: Metrics.previewNameSize, weight: .medium))
                        .foregroundStyle(ink)
                        .frame(height: m.rem(Metrics.previewNameLineHeight))
                }
            }
            .padding(.top, m.rem(Metrics.previewTopPadding))
            .padding(.horizontal, m.rem(Metrics.previewHorizontalPadding))
            .frame(width: capWidth, height: m.rem(Metrics.previewHeight), alignment: .topTrailing)
            .background(
                isPressed ? TranscriberTheme.accent : TranscriberTheme.surfacePrimary,
                in: RoundedRectangle(cornerRadius: m.rem(Metrics.previewCornerRadius))
            )
            .overlay {
                RoundedRectangle(cornerRadius: m.rem(Metrics.previewCornerRadius))
                    .strokeBorder(isPressed || isChosen ? TranscriberTheme.accent
                                                        : isEnabled ? TranscriberTheme.surfaceBorder : TranscriberTheme.listBorder,
                                  lineWidth: isChosen ? 1 : TranscriberTheme.hairline)
            }
        }
        .frame(width: capWidth, height: m.rem(Metrics.previewHeight), alignment: .top)
        .fixedSize()
    }
}

/// One key cap for one shortcut, read to VoiceOver as the shortcut's text.
struct TranscriberShortcutHint: View {
    let shortcut: TranscriberShortcut
    var style: TranscriberKeyCap.Style = .inline
    var spaced = false

    var body: some View {
        TranscriberKeyCap(glyph: spaced ? shortcut.glyphs.joined(separator: " ") : shortcut.label, style: style)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spaced ? shortcut.glyphs.joined(separator: " ") : shortcut.label)
    }
}
