// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Sort Chip
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The toolbar sort chip: the current sort key and its direction beside the view switch, opening
// the Menu panel anchored under itself through the shared presenter. It names the active key as
// Finder's View Options and a Notion sort do, so the sort reads without opening anything.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. SORT CHIP
struct MuesliSortChip: View {
    /// The registry id the anchored Menu panel opens by. Unique in the window.
    let itemID: String
    /// The current key's name, such as "Last meeting".
    let title: String
    /// Which direction the key is sorted in: up for ascending, down for descending.
    let ascending: Bool
    /// The Menu panel's sections: the sortable keys and the two directions.
    let sections: [MuesliActionSection]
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
        MuesliMenuTrigger(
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
        HStack(spacing: rem(5)) {
            MuesliIcon(.arrowsDownUp, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityHidden(true)
            if !compact {
                Text(title)
                    .font(MuesliTheme.font(size: 12, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
            }
            MuesliIcon((ascending) ? .arrowUp : .arrowDown, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
            MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, rem(10))
        .frame(height: rem(24))
        .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .fixedSize()
    }
}
