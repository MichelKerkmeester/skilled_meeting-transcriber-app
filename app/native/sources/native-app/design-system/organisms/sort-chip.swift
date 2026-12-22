// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Sort Chip
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The toolbar sort chip: the current sort key and its direction beside the view switch, opening
// the Menu panel anchored under itself through the shared presenter. It names the active key as
// Finder's View Options and a Notion sort do, so the sort reads without opening anything.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. SORT CHIP
struct TranscriberSortChip: View {
    /// The registry id the anchored Menu panel opens by. Unique in the window.
    let itemID: String
    /// The current key's name, such as "Last meeting".
    let title: String
    /// Which direction the key is sorted in: up for ascending, down for descending.
    let ascending: Bool
    /// The Menu panel's sections: the sortable keys and the two directions.
    let sections: [TranscriberActionSection]
    /// The anchored panel's width in unzoomed points.
    var width: CGFloat? = 280
    /// True in a narrow toolbar: the chip keeps its icon, direction arrow and chevron and drops
    /// the key words, while VoiceOver still reads the full name.
    var compact = false

    /// The direction word shared by the spoken name and the tooltip.
    static func orderWord(_ ascending: Bool) -> String {
        ascending ? "ascending" : "descending"
    }

    /// What VoiceOver reads for the chip, field and order together so a compact chip that drops
    /// the key words still says which sort is active and which direction it runs.
    static func announcement(title: String, ascending: Bool) -> String {
        "Sort: \(title), \(orderWord(ascending))"
    }

    /// The "Sort by" tooltip, composed from the same field and order parts as the spoken name.
    static func help(title: String, ascending: Bool) -> String {
        "Sort by \(title.lowercased()), \(orderWord(ascending))"
    }

    var body: some View {
        TranscriberMenuTrigger(
            itemID: itemID,
            title: Self.announcement(title: title, ascending: ascending),
            sections: sections,
            keepsSectionTitles: true,
            width: width,
            help: Self.help(title: title, ascending: ascending),
            label: { label }
        )
    }

    private var label: some View {
        HStack(spacing: TranscriberSortChipMetrics.labelSpacing) {
            TranscriberIcon(.arrowsDownUp, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            if !compact {
                Text(title)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
            }
            TranscriberIcon((ascending) ? .arrowUp : .arrowDown, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
            TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, TranscriberSortChipMetrics.labelHorizontalInset)
        .frame(height: rem(24))
        .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .fixedSize()
    }
}

// MARK: - TRANSCRIBER SORT CHIP METRICS
/// Local spacing and inset for the sort chip label. The theme applies the window zoom when it
/// reads a length.
private enum TranscriberSortChipMetrics {
    static var labelSpacing: CGFloat { rem(5) }
    static var labelHorizontalInset: CGFloat { rem(10) }
}
