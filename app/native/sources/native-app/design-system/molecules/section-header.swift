// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Section Header
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A section header in the quiet list form or the prominent form Models and Shortcuts use.
/// A list that counts its sections passes `count`. A list whose sections fold passes
/// `isCollapsed` and `onToggle`, and the header becomes the disclosure button. A long title
/// keeps one line and gives up its middle, so a nested path still ends on its leaf folder, and
/// the full title shows on hover. Every header keeps the chevron's slot, which hangs into the
/// leading margin, so the titles of plain and folding headers start on one line.
struct TranscriberListSectionHeader: View {
    enum Style: Equatable {
        case quiet, prominent
    }

    /// The space above a quiet section heading's label. A pane beside a list reads it to start
    /// on the same line as the list's first heading.
    static var topInset: CGFloat { TranscriberTheme.spacing10 }
    /// The prominent form gives the title more room above than below.
    static var prominentTopInset: CGFloat { TranscriberTheme.spacing16 }
    static var prominentBottomInset: CGFloat { TranscriberTheme.spacing8 }
    /// The slot of a folding heading's chevron, in unzoomed points.
    private static let chevronSlotWidth: CGFloat = 8

    let title: String
    var style: Style = .quiet
    /// The prominent form draws its hairline above every section but the first.
    var showsDivider: Bool = false
    var count: Int? = nil
    /// What VoiceOver reads for the count, such as "3 meetings"; the bare number otherwise.
    var countLabel: String? = nil
    var isCollapsed: Bool? = nil
    var onToggle: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if style == .prominent && showsDivider {
                Rectangle()
                    .fill(TranscriberTheme.listHairline)
                    .frame(height: TranscriberTheme.hairline)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var accessibilityTitle: String {
        guard let count else { return title }
        return "\(title), \(countLabel ?? "\(count)")"
    }

    private func content(chevron: String?) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if let chevron {
                TranscriberStoredIcon(symbol: chevron, size: TranscriberTheme.glyphSmall)
                    .frame(width: rem(Self.chevronSlotWidth))
            } else {
                Color.clear
                    .frame(width: rem(Self.chevronSlotWidth), height: 0)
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
        .font(style == .prominent ? TranscriberTheme.headline() : TranscriberTheme.metadata())
        .foregroundStyle(style == .prominent ? TranscriberTheme.textPrimary : TranscriberTheme.listAsh)
        // Less the slot and its gap, so the title itself stands `spacing10` in, on the text line
        // of the rows under it.
        .padding(.leading, TranscriberTheme.spacing10 - rem(Self.chevronSlotWidth) - TranscriberTheme.spacing6)
        .padding(.trailing, TranscriberTheme.spacing10)
        .padding(.top, style == .prominent ? Self.prominentTopInset : Self.topInset)
        .padding(.bottom, style == .prominent ? Self.prominentBottomInset : TranscriberTheme.spacing3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
