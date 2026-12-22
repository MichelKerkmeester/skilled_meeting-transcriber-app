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

    init(glyph: String, name: String? = nil, width: CGFloat? = nil, style: Style = .inline, isPressed: Bool = false,
         size: Size = .inline) {
        self.glyph = glyph
        self.name = name
        self.width = width
        self.style = style
        self.isPressed = isPressed
        self.size = size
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
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
            .padding(.horizontal, TranscriberTheme.spacing10)
            .frame(minHeight: rem(28))
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .fill(TranscriberTheme.surfacePrimary)
                        .padding(.top, TranscriberTheme.spacing2)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
            }
            .fixedSize()
    }

    private var inlineBody: some View {
        Text(glyph)
            .font(TranscriberTheme.metadata())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, TranscriberTheme.spacing5)
            .frame(minWidth: rem(18), minHeight: rem(17))
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny)
                        .fill(TranscriberTheme.textPrimary.opacity(TranscriberControlDepth.highlightOpacity(.edge, increasedContrast: false)))
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny)
                        .fill(TranscriberTheme.surfacePrimary)
                        .padding(.top, TranscriberControlDepth.lipHeight)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny)
                    .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
            }
            .fixedSize()
    }

    private var chipBody: some View {
        Text(glyph)
            .font(TranscriberTheme.font(size: Metrics.chipSize))
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, rem(Metrics.chipHorizontalPadding))
            .padding(.vertical, rem(Metrics.chipVerticalPadding))
            .frame(minHeight: rem(Metrics.chipMinHeight))
            .background(
                TranscriberTheme.surfacePrimary,
                in: RoundedRectangle(cornerRadius: rem(Metrics.chipCornerRadius))
            )
            .overlay {
                RoundedRectangle(cornerRadius: rem(Metrics.chipCornerRadius))
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
            }
            .fixedSize()
    }

    private var previewBody: some View {
        let capWidth = rem(width ?? Metrics.previewDefaultWidth)
        let ink = isPressed ? TranscriberTheme.onAccent : TranscriberTheme.textSecondary
        return ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: rem(Metrics.previewCornerRadius))
                .fill(isPressed ? TranscriberTheme.listAsh : TranscriberTheme.listBorder)
                .frame(width: capWidth, height: rem(Metrics.previewHeight))
                .offset(y: rem(Metrics.previewLipHeight))
            VStack(alignment: .trailing, spacing: 0) {
                if !glyph.isEmpty {
                    Text(glyph)
                        .font(TranscriberTheme.font(size: Metrics.previewGlyphSize, weight: .medium))
                        .foregroundStyle(ink)
                        .frame(height: rem(Metrics.previewGlyphLineHeight))
                }
                if let name, !name.isEmpty {
                    Text(name)
                        .font(TranscriberTheme.font(size: Metrics.previewNameSize, weight: .medium))
                        .foregroundStyle(ink)
                        .frame(height: rem(Metrics.previewNameLineHeight))
                }
            }
            .padding(.top, rem(Metrics.previewTopPadding))
            .padding(.horizontal, rem(Metrics.previewHorizontalPadding))
            .frame(width: capWidth, height: rem(Metrics.previewHeight), alignment: .topTrailing)
            .background(
                isPressed ? TranscriberTheme.accent : TranscriberTheme.surfacePrimary,
                in: RoundedRectangle(cornerRadius: rem(Metrics.previewCornerRadius))
            )
            .overlay {
                RoundedRectangle(cornerRadius: rem(Metrics.previewCornerRadius))
                    .strokeBorder(isPressed ? TranscriberTheme.accent : TranscriberTheme.surfaceBorder,
                                  lineWidth: TranscriberTheme.hairline)
            }
        }
        .frame(width: capWidth, height: rem(Metrics.previewHeight), alignment: .top)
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
