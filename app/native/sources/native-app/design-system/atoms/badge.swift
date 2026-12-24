// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Badge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. TRANSCRIBER BADGE

/// The hue a badge carries: the shared status tones, so a badge and a notice about one state match.
typealias TranscriberBadgeTone = TranscriberStatusTone

/// The one small badge look: metadata text on a tint of its own hue, in a 6 point rounded tag. Use it
/// for a status, a source or a tag, so every badge in the app shares one size, one shape and one
/// fill rule. Text stays at the metadata size so a badge never competes with the content beside it.
struct TranscriberBadge: View {
    private static let dotSide: CGFloat = 6

    let text: String
    var tone: TranscriberBadgeTone = .neutral
    /// Fixed pitch for a short identifier that is read as a token, such as a device name.
    var monospaced = false
    /// A leading glyph, for a badge whose source is read at a glance rather than word by word.
    var symbol: String? = nil
    /// A leading status dot for a badge that reports a live state. The label still says the state
    /// in words, so a reader never has to tell the hues apart.
    var dot: Color? = nil
    /// Whether the badge draws its tinted pill behind the label. A badge that sits inline beside
    /// another label can leave the pill off while keeping the same text slot.
    var drawsFill = true
    /// Fixed tabular digits for a status badge that reports a count or a percentage.
    var tabularDigits = false
    /// A minimum pill height that the fill covers, for a fixed-column status badge. Nil keeps the
    /// compact badge padding.
    var minimumHeight: CGFloat? = nil
    /// The ink of a neutral badge. A list row's tags take the secondary ink, as Raycast's do.
    var neutralInk: Color = TranscriberTheme.textPrimary
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size on a floating surface and in its menus, the window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        HStack(spacing: dot == nil ? m.spacing3 : m.spacing4) {
            if let dot {
                Circle()
                    .fill(dot)
                    .frame(width: m.rem(Self.dotSide), height: m.rem(Self.dotSide))
                    .accessibilityHidden(true)
            }
            if let symbol {
                TranscriberStoredIcon(symbol: symbol, size: m.glyphSmall)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(monospaced ? m.metadataMonospaced() : m.metadata())
                .modifier(TranscriberBadgeDigits(tabular: tabularDigits))
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, m.spacing6)
        .padding(.vertical, minimumHeight == nil ? m.spacing2 : 0)
        .frame(minHeight: minimumHeight.map { m.rem($0) })
        .background(drawsFill ? tone.fill : Color.clear, in: RoundedRectangle(cornerRadius: m.cornerSmall))
        // A status badge keeps its whole label so a row never collapses it to an ellipsis. A
        // neutral tag or folder chip can truncate until the column runs out, so the row's title
        // and faces hold their room first.
        .fixedSize(horizontal: tone != .neutral, vertical: tone == .neutral)
        .layoutPriority(tone == .neutral ? 0 : 1)
    }

    /// A neutral badge alone lets its place choose the ink.
    private var ink: Color { tone == .neutral ? neutralInk : tone.ink }
}


/// Tabular digits only for the status badges that need them, so the other badges keep their
/// default digit spacing.
private struct TranscriberBadgeDigits: ViewModifier {
    let tabular: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if tabular {
            content.monospacedDigit()
        } else {
            content
        }
    }
}
