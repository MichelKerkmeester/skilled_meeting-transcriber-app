// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Key Cap
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. KEY CAP
/// The Raycast key cap: one cap per shortcut, its glyphs set together ("⌘⇧M"), a Graphite fill,
/// a hairline edge, a 4 point radius and the inset top highlight the secondary buttons carry.
/// The prompt size is the taller raised cap a hold-and-speak instruction sets around a binding
/// such as "⌥ Right Option": the same Graphite fill with a two point lip and a 6 point radius.
struct MuesliKeyCap: View {
    enum Size: Equatable {
        case inline
        case prompt
    }

    let glyph: String
    var size: Size = .inline

    private var radius: CGFloat {
        size == .prompt ? MuesliTheme.cornerSmall : rem(4)
    }
    private var horizontalPadding: CGFloat {
        size == .prompt ? rem(10) : rem(5)
    }
    private var minimumWidth: CGFloat? {
        size == .prompt ? nil : rem(18)
    }
    private var minimumHeight: CGFloat {
        size == .prompt ? rem(28) : rem(17)
    }
    private var lipHeight: CGFloat {
        size == .prompt ? rem(2) : MuesliControlDepth.lipHeight
    }
    private var highlightOpacity: Double {
        size == .prompt ? 0 : MuesliControlDepth.highlightOpacity(.edge, increasedContrast: false)
    }
    private var capFont: Font {
        size == .prompt ? MuesliTheme.callout() : MuesliTheme.metadata()
    }
    private var capInk: Color {
        size == .prompt ? MuesliTheme.textSecondary : MuesliTheme.textPrimary
    }

    var body: some View {
        Text(glyph)
            .font(capFont)
            .foregroundStyle(capInk)
            .lineLimit(1)
            .padding(.horizontal, horizontalPadding)
            .frame(minWidth: minimumWidth, minHeight: minimumHeight)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: radius)
                        .fill(Color.white.opacity(highlightOpacity))
                    RoundedRectangle(cornerRadius: radius)
                        .fill(MuesliTheme.surfacePrimary)
                        .padding(.top, lipHeight)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
            }
            .fixedSize()
    }
}

/// One key cap for one shortcut, read to VoiceOver as the shortcut's text.
struct MuesliShortcutHint: View {
    let shortcut: MuesliShortcut

    var body: some View {
        MuesliKeyCap(glyph: shortcut.label)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(shortcut.label)
    }
}
