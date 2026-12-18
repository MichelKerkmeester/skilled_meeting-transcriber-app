// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Path Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
// A foot path bar, as Finder draws one under a window: the parts of a path from the root down,
// a chevron between them, and a trailing accessory such as a count or a size slider. A part
// that stands for a level opens the shared Menu panel anchored under itself with the places at
// that level, never a native menu. The parts follow React Aria's Breadcrumbs (a list of
// Breadcrumb items, the last one current) and Untitled UI's breadcrumbs (icon, text, chevron
// divider), translated into theme roles and rem steps.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. ITEM
/// One part of the path: its title and glyph, whether it is the current place, and whether it
/// opens a menu of the places at its level.
struct MuesliPathBarItem: Identifiable, Equatable {
    let id: String
    let title: String
    let symbol: String
    var isCurrent = false
    var hasMenu = false
    /// The tooltip of a part that opens a menu, such as "Clients, opens the folders at this level".
    var help: String? = nil
}

// MARK: - 3. PARTS
/// The label of one part: glyph and title, with a hover plate and, on a part that opens a menu,
/// a chevron while the pointer is over it, so the bar reads as Finder's.
struct MuesliPathBarLink: View {
    let item: MuesliPathBarItem
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: rem(5)) {
            Image(systemName: item.symbol)
                .font(.system(size: rem(11), weight: .medium))
                .foregroundStyle(item.isCurrent ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
                .accessibilityHidden(true)
            Text(item.title)
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(item.isCurrent ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
            if item.hasMenu, isHovered {
                Image(systemName: "chevron.down")
                    .font(.system(size: rem(8), weight: .semibold))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, rem(5))
        .frame(height: rem(20))
        .background {
            if isHovered && item.hasMenu {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall).fill(MuesliTheme.surfaceSelected)
            }
        }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }
}

/// The chevron between two parts. VoiceOver skips it: the list order already says the path.
struct MuesliPathBarSeparator: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: rem(8), weight: .semibold))
            .foregroundStyle(MuesliTheme.textTertiary)
            .padding(.horizontal, rem(1))
            .accessibilityHidden(true)
    }
}

// MARK: - 4. PATH BAR
/// The Root: the parts in order with a separator between each pair, then the trailing
/// accessory at the right. The owner passes the menu of each part that has one.
struct MuesliPathBar<Trailing: View>: View {
    let items: [MuesliPathBarItem]
    let menuSections: (MuesliPathBarItem) -> [MuesliActionSection]
    /// The anchored Menu panel's width in unzoomed points.
    var menuWidth: CGFloat = 280
    /// Starts each menu part's registry id, so two path bars in one window never share one.
    var menuIDPrefix = "path-bar"
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: rem(3)) {
            ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                if pair.offset > 0 { MuesliPathBarSeparator() }
                part(pair.element)
                    .layoutPriority(pair.element.isCurrent ? 1 : 0)
            }
            Spacer(minLength: rem(8))
            trailing()
        }
        .padding(.horizontal, rem(12))
        .frame(height: rem(26))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MuesliTheme.backgroundBase)
        .overlay(alignment: .top) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Path")
    }

    @ViewBuilder
    private func part(_ item: MuesliPathBarItem) -> some View {
        if item.hasMenu {
            MuesliMenuTrigger(
                itemID: "\(menuIDPrefix)-\(item.id)",
                title: item.title,
                sections: menuSections(item),
                keepsSectionTitles: true,
                width: menuWidth,
                help: item.help,
                label: { MuesliPathBarLink(item: item) }
            )
            .accessibilityValue(item.isCurrent ? "Current" : "")
        } else {
            MuesliPathBarLink(item: item)
                .accessibilityElement(children: .combine)
                .accessibilityValue(item.isCurrent ? "Current" : "")
        }
    }
}
