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
    /// True in a narrow toolbar where the short word no longer fits: the chip shows one sort glyph
    /// and drops the direction arrow and the chevron, while VoiceOver reads the full name and the
    /// tooltip keeps the sort sentence.
    var compact = false
    /// The Menu panel's form, for a table whose choices read as a list.
    var variant: TranscriberMenuPanelVariant? = nil
    /// The words VoiceOver reads in place of the composed announcement.
    var spoken: String? = nil
    /// The tooltip in place of the composed one.
    var tooltip: String? = nil
    @Environment(\.transcriberLooksEnabled) private var isEnabled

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
            title: spoken ?? Self.announcement(title: title, ascending: ascending),
            sections: sections,
            keepsSectionTitles: true,
            width: width,
            help: tooltip ?? Self.help(title: title, ascending: ascending),
            variant: variant,
            label: { label }
        )
    }

    private var ink: Color { isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary }

    /// The short words of the boards, "Last meeting ↓", "Name ↑" and "Added ↓". When the word
    /// cannot fit, one sort glyph stands alone and the menu and tooltip still name the sort.
    private var label: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if compact {
                TranscriberIcon(.arrowsDownUp, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(ink)
                    .help(tooltip ?? Self.help(title: title, ascending: ascending))
                    .accessibilityHidden(true)
            } else {
                HStack(spacing: TranscriberTheme.spacing4) {
                    Text(title)
                        .font(TranscriberTheme.captionMedium())
                        .lineLimit(1)
                    TranscriberIcon(ascending ? .arrowUp : .arrowDown, size: TranscriberTheme.glyphSmall)
                        .accessibilityHidden(true)
                }
                .foregroundStyle(ink)
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, TranscriberSortChipMetrics.labelHorizontalInset)
        // A chip in a header or a search row stands at the regular control height.
        .frame(minHeight: rem(TranscriberControlSize.regular.height))
        .transcriberTriggerChrome(.chip)
        .fixedSize()
    }
}

// MARK: - TRANSCRIBER SORT CHIP METRICS
/// Local inset for the sort chip label. The theme applies the window zoom when it reads a
/// length.
private enum TranscriberSortChipMetrics {
    static var labelHorizontalInset: CGFloat { TranscriberTheme.spacing10 }
}
