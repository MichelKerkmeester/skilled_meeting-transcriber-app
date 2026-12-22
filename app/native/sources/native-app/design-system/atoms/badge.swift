// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Badge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. TRANSCRIBER BADGE

/// The hue a badge carries. A status badge takes the hue of the state it reports; a badge that
/// only names something takes `neutral`, because a hue there would read as a state.
enum TranscriberBadgeTone {
    case accent, success, warning, destructive, neutral
}

/// The one small badge look: metadata text on a tint of its own hue, in a 6 point rounded tag. Use it
/// for a status, a source or a tag, so every badge in the app shares one size, one shape and one
/// fill rule. Text stays at the metadata size so a badge never competes with the content beside it.
struct TranscriberBadge: View {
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

    var body: some View {
        HStack(spacing: dot == nil ? rem(3) : rem(4)) {
            if let dot {
                Circle()
                    .fill(dot)
                    .frame(width: rem(6), height: rem(6))
                    .accessibilityHidden(true)
            }
            if let symbol {
                TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphSmall)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(monospaced ? TranscriberTheme.metadataMonospaced() : TranscriberTheme.metadata())
                .modifier(TranscriberBadgeDigits(tabular: tabularDigits))
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .foregroundStyle(toneColor)
        .padding(.horizontal, TranscriberTheme.spacing6)
        .padding(.vertical, minimumHeight == nil ? rem(2) : 0)
        .frame(minHeight: minimumHeight.map { rem($0) })
        .background(drawsFill ? toneFill : Color.clear, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        // A badge keeps its natural width until its column runs out, then truncates its text
        // rather than spilling past the column.
        .fixedSize(horizontal: false, vertical: true)
        .layoutPriority(1)
    }

    /// Text roles rather than raw hues, so the label keeps its contrast on the tint.
    private var toneColor: Color {
        switch tone {
        case .accent: return TranscriberTheme.accentText
        case .success: return TranscriberTheme.successText
        case .warning: return TranscriberTheme.warningText
        case .destructive: return TranscriberTheme.destructiveText
        case .neutral: return neutralInk
        }
    }

    /// One tint strength for every hue, so two badges side by side weigh the same.
    private var toneFill: Color {
        switch tone {
        case .accent: return TranscriberTheme.accent.opacity(0.12)
        case .success: return TranscriberTheme.success.opacity(0.12)
        case .warning: return TranscriberTheme.transcribing.opacity(0.12)
        case .destructive: return TranscriberTheme.recording.opacity(0.12)
        case .neutral: return TranscriberTheme.surfacePrimary
        }
    }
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
