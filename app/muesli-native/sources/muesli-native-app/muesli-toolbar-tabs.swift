// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Toolbar Tabs
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
// The tab list a window toolbar draws, as Raycast's settings window does: an icon over a short
// label per tab, the open tab on the selected fill. The anatomy follows Untitled UI's Tabs in its
// "button-gray" type (a list of tabs, each an icon, a label and an optional badge, with the
// hover and the selected fill the same quiet gray), and the keys follow React Aria's Tabs: the
// arrows move and open the next tab, Home and End jump to the ends. Every length is a theme
// token or a `rem` step, so the bar follows the zoom of the window it sits in.
import SwiftUI

// MARK: - 1. TAB ITEM
/// One tab of the list: what it reads, its glyph and an optional badge. A count badge is the
/// number of search hits a tab holds; a dot marks something waiting on the tab, such as an update.
struct MuesliToolbarTab<ID: Hashable>: Identifiable {
    enum Badge: Equatable {
        case count(Int)
        case dot(accessibilityLabel: String)
    }

    let id: ID
    let title: String
    let symbol: String
    var badge: Badge? = nil
    /// A tab that holds nothing for the current search draws in the tertiary ink, but stays
    /// selectable, so the reader can still open it.
    var isDimmed = false
}

// MARK: - 2. METRICS AND KEYS
enum MuesliToolbarTabsMetrics {
    /// The tab's square-ish hit area: wide enough for "Experimental" in the 11 point label.
    static let tabMinWidth: CGFloat = 68
    static let tabHeight: CGFloat = 46
    static let iconSize: CGFloat = 15
    static let labelSize: CGFloat = 11
    static let tabSpacing: CGFloat = 2
    static let iconLabelSpacing: CGFloat = 3
    /// The glyph's row is a little taller than the glyph, so a badge pinned to its corner never
    /// crowds the label under it.
    static let iconRowExtra: CGFloat = 3
    static let dotSize: CGFloat = 6
    /// The dot sits just off the glyph's top corner.
    static let dotOffset = CGSize(width: 4, height: -1)
    /// The count capsule: the metadata size floor, round for one digit, past the glyph's corner so
    /// the number never sits on the glyph.
    static let countTextSize: CGFloat = 11
    static let countHeight: CGFloat = 15
    static let countPadding: CGFloat = 4
    static let countOffset = CGSize(width: 13, height: -5)
    static let focusRingWidth: CGFloat = 2
}

/// Where a key moves the selection in a tab list. Plain values, so a test reaches the keys
/// without a window. The list wraps at its ends, as React Aria's tabs do.
enum MuesliToolbarTabsKeys {
    enum Key: Equatable { case previous, next, first, last }

    static func moved(from index: Int, count: Int, key: Key) -> Int {
        guard count > 0 else { return 0 }
        let current = min(max(index, 0), count - 1)
        switch key {
        case .previous: return (current - 1 + count) % count
        case .next: return (current + 1) % count
        case .first: return 0
        case .last: return count - 1
        }
    }

    /// The tab a key press opens, or nil when the key is not a tab key.
    static func target<ID: Hashable>(_ key: Key, from selection: ID, in ids: [ID]) -> ID? {
        guard !ids.isEmpty else { return nil }
        let index = ids.firstIndex(of: selection) ?? 0
        return ids[moved(from: index, count: ids.count, key: key)]
    }

    /// What VoiceOver reads after a tab's name: its place in the list.
    static func position(of index: Int, count: Int) -> String {
        "Tab \(index + 1) of \(count)"
    }
}

// MARK: - 3. TAB LIST
/// The tab list of a window toolbar. Selection is automatic: a click, or an arrow key while the
/// list holds the keyboard focus, opens the tab at once, since every tab's content applies at once.
struct MuesliToolbarTabs<ID: Hashable>: View {
    let tabs: [MuesliToolbarTab<ID>]
    @Binding var selection: ID
    let accessibilityLabel: String
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: rem(MuesliToolbarTabsMetrics.tabSpacing)) {
            ForEach(Array(tabs.enumerated()), id: \.element.id) { index, tab in
                MuesliToolbarTabButton(tab: tab, isSelected: tab.id == selection,
                                       showsFocus: isFocused && tab.id == selection,
                                       position: MuesliToolbarTabsKeys.position(of: index, count: tabs.count)) {
                    selection = tab.id
                }
            }
        }
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) { move(.previous) }
        .onKeyPress(.rightArrow) { move(.next) }
        .onKeyPress(.home) { move(.first) }
        .onKeyPress(.end) { move(.last) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func move(_ key: MuesliToolbarTabsKeys.Key) -> KeyPress.Result {
        guard let target = MuesliToolbarTabsKeys.target(key, from: selection, in: tabs.map(\.id)) else { return .ignored }
        selection = target
        return .handled
    }
}

// MARK: - 4. TAB
/// One tab: the glyph over the label, on the selected fill when open and the hover fill under the
/// pointer, with a focus ring in the accent while the list holds the keyboard focus.
struct MuesliToolbarTabButton<ID: Hashable>: View {
    let tab: MuesliToolbarTab<ID>
    let isSelected: Bool
    let showsFocus: Bool
    let position: String
    let action: () -> Void
    @State private var isHovering = false

    private var ink: Color {
        if isSelected { return MuesliTheme.textPrimary }
        return tab.isDimmed ? MuesliTheme.textTertiary : MuesliTheme.textSecondary
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: rem(MuesliToolbarTabsMetrics.iconLabelSpacing)) {
                Image(systemName: tab.symbol)
                    .font(.system(size: rem(MuesliToolbarTabsMetrics.iconSize), weight: .medium))
                    .frame(height: rem(MuesliToolbarTabsMetrics.iconSize + MuesliToolbarTabsMetrics.iconRowExtra))
                    .overlay(alignment: .topTrailing) { badge }
                    .accessibilityHidden(true)
                Text(tab.title)
                    .font(MuesliTheme.font(size: MuesliToolbarTabsMetrics.labelSize, weight: .medium))
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundStyle(ink)
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(minWidth: rem(MuesliToolbarTabsMetrics.tabMinWidth), minHeight: rem(MuesliToolbarTabsMetrics.tabHeight))
            .background {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                    .fill(isSelected ? MuesliTheme.surfaceSelected : (isHovering ? MuesliTheme.backgroundHover : .clear))
            }
            .overlay {
                if showsFocus {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                        .strokeBorder(MuesliTheme.accent, lineWidth: MuesliToolbarTabsMetrics.focusRingWidth)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityLabel(tab.title)
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("toolbarTab.\(tab.title)")
    }

    private var accessibilityValue: String {
        switch tab.badge {
        case .count(let hits): return "\(position), \(hits) \(hits == 1 ? "match" : "matches")"
        case .dot(let label): return "\(position), \(label)"
        case nil: return position
        }
    }

    @ViewBuilder
    private var badge: some View {
        switch tab.badge {
        case .count(let hits):
            // The chip fill alone nearly matches the toolbar and the selected fill, so the capsule
            // takes the tag chip's slate edge to read as a badge on both.
            Text("\(hits)")
                .font(MuesliTheme.font(size: MuesliToolbarTabsMetrics.countTextSize, weight: .semibold))
                .foregroundStyle(MuesliTheme.textPrimary)
                .monospacedDigit()
                .padding(.horizontal, rem(MuesliToolbarTabsMetrics.countPadding))
                .frame(minWidth: rem(MuesliToolbarTabsMetrics.countHeight),
                       minHeight: rem(MuesliToolbarTabsMetrics.countHeight))
                .background(MuesliTheme.surfacePrimary, in: Capsule())
                .overlay { Capsule().strokeBorder(MuesliTheme.listBorder, lineWidth: MuesliTheme.hairline) }
                .fixedSize()
                .offset(x: rem(MuesliToolbarTabsMetrics.countOffset.width),
                        y: rem(MuesliToolbarTabsMetrics.countOffset.height))
        case .dot:
            Circle()
                .fill(MuesliTheme.accent)
                .frame(width: rem(MuesliToolbarTabsMetrics.dotSize), height: rem(MuesliToolbarTabsMetrics.dotSize))
                .offset(x: rem(MuesliToolbarTabsMetrics.dotOffset.width),
                        y: rem(MuesliToolbarTabsMetrics.dotOffset.height))
        case nil:
            EmptyView()
        }
    }
}
