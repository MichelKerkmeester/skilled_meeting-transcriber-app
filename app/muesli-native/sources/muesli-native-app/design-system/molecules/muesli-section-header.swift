// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Section Header
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A small gray section header, as Raycast lists draw them. A list that counts its sections
/// passes `count`, drawn after the title in the same gray; a list whose sections fold passes
/// `isCollapsed` and `onToggle`, and the header becomes the disclosure button. A long title
/// keeps one line and gives up its middle, so a nested path still ends on its leaf folder, and
/// the full title shows on hover.
struct MuesliListSectionHeader: View {
    /// The space above a section heading's label. A pane beside a list reads it to start on
    /// the same line as the list's first heading.
    static var topInset: CGFloat { rem(10) }

    let title: String
    var count: Int? = nil
    /// What VoiceOver reads for the count, such as "3 meetings"; the bare number otherwise.
    var countLabel: String? = nil
    var isCollapsed: Bool? = nil
    var onToggle: (() -> Void)? = nil

    var body: some View {
        if let isCollapsed, let onToggle {
            Button(action: onToggle) {
                content(chevron: isCollapsed ? "chevron.right" : "chevron.down")
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityTitle)
            .accessibilityValue(isCollapsed ? "Collapsed" : "Expanded")
            .accessibilityHint(isCollapsed ? "Shows the section" : "Hides the section")
            .accessibilityAddTraits(.isHeader)
        } else {
            content(chevron: nil)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityTitle)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var accessibilityTitle: String {
        guard let count else { return title }
        return "\(title), \(countLabel ?? "\(count)")"
    }

    private func content(chevron: String?) -> some View {
        HStack(spacing: MuesliTheme.spacing6) {
            if let chevron {
                MuesliStoredIcon(symbol: chevron, size: MuesliTheme.glyphSmall)
                    .frame(width: rem(8))
            }
            Text(title)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(title)
            if let count {
                Text("\(count)")
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .font(MuesliTheme.metadata())
        .foregroundStyle(MuesliTheme.listAsh)
        .padding(.leading, MuesliTheme.spacing10)
        .padding(.trailing, MuesliTheme.spacing10)
        .padding(.top, Self.topInset)
        .padding(.bottom, MuesliTheme.spacing3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
