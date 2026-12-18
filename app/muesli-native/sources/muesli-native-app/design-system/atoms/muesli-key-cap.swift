// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Key Cap
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. KEY CAP
/// The Raycast key cap: one cap per shortcut, its glyphs set together ("⌘⇧M"), a Graphite fill,
/// a hairline edge, a 4 point radius and the inset top highlight the secondary buttons carry.
struct MuesliKeyCap: View {
    let glyph: String

    var body: some View {
        Text(glyph)
            .font(MuesliTheme.font(size: 11, weight: .medium))
            .foregroundStyle(MuesliTheme.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, rem(5))
            .frame(minWidth: rem(18), minHeight: rem(17))
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: rem(4))
                        .fill(Color.white.opacity(MuesliControlDepth.highlightOpacity(.edge, increasedContrast: false)))
                    RoundedRectangle(cornerRadius: rem(4))
                        .fill(MuesliTheme.surfacePrimary)
                        .padding(.top, MuesliControlDepth.lipHeight)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: rem(4))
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

