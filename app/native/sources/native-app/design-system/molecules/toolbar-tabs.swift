// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Toolbar Tabs
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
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
struct TranscriberToolbarTab<ID: Hashable>: Identifiable {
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
enum TranscriberToolbarTabsMetrics {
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
enum TranscriberToolbarTabsKeys {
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
struct TranscriberToolbarTabs<ID: Hashable>: View {
    let tabs: [TranscriberToolbarTab<ID>]
    @Binding var selection: ID
    let accessibilityLabel: String
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: rem(TranscriberToolbarTabsMetrics.tabSpacing)) {
            ForEach(Array(tabs.enumerated()), id: \.element.id) { index, tab in
                TranscriberToolbarTabButton(tab: tab, isSelected: tab.id == selection,
                                       showsFocus: isFocused && tab.id == selection,
                                       position: TranscriberToolbarTabsKeys.position(of: index, count: tabs.count)) {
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

    private func move(_ key: TranscriberToolbarTabsKeys.Key) -> KeyPress.Result {
        guard let target = TranscriberToolbarTabsKeys.target(key, from: selection, in: tabs.map(\.id)) else { return .ignored }
        selection = target
        return .handled
    }
}

// MARK: - 4. TAB
/// One tab: the glyph over the label, on the selected fill when open and the hover fill under the
/// pointer, with a focus ring in the accent while the list holds the keyboard focus.
struct TranscriberToolbarTabButton<ID: Hashable>: View {
    let tab: TranscriberToolbarTab<ID>
    let isSelected: Bool
    let showsFocus: Bool
    let position: String
    let action: () -> Void
    @State private var isHovering = false

    private var ink: Color {
        if isSelected { return TranscriberTheme.textPrimary }
        return tab.isDimmed ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: rem(TranscriberToolbarTabsMetrics.iconLabelSpacing)) {
                TranscriberStoredIcon(symbol: tab.symbol, size: TranscriberTheme.glyphMedium)
                    .frame(height: rem(TranscriberToolbarTabsMetrics.iconSize + TranscriberToolbarTabsMetrics.iconRowExtra))
                    .overlay(alignment: .topTrailing) { badge }
                    .accessibilityHidden(true)
                Text(tab.title)
                    .font(TranscriberTheme.font(size: TranscriberToolbarTabsMetrics.labelSize, weight: .medium))
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundStyle(ink)
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(minWidth: rem(TranscriberToolbarTabsMetrics.tabMinWidth), minHeight: rem(TranscriberToolbarTabsMetrics.tabHeight))
            .background {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .fill(isSelected ? TranscriberTheme.surfaceSelected : (isHovering ? TranscriberTheme.backgroundHover : .clear))
            }
            .overlay {
                if showsFocus {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(TranscriberTheme.accent, lineWidth: TranscriberToolbarTabsMetrics.focusRingWidth)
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
                .font(TranscriberTheme.font(size: TranscriberToolbarTabsMetrics.countTextSize, weight: .semibold))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .monospacedDigit()
                .padding(.horizontal, rem(TranscriberToolbarTabsMetrics.countPadding))
                .frame(minWidth: rem(TranscriberToolbarTabsMetrics.countHeight),
                       minHeight: rem(TranscriberToolbarTabsMetrics.countHeight))
                .background(TranscriberTheme.surfacePrimary, in: Capsule())
                .overlay { Capsule().strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline) }
                .fixedSize()
                .offset(x: rem(TranscriberToolbarTabsMetrics.countOffset.width),
                        y: rem(TranscriberToolbarTabsMetrics.countOffset.height))
        case .dot:
            Circle()
                .fill(TranscriberTheme.accent)
                .frame(width: rem(TranscriberToolbarTabsMetrics.dotSize), height: rem(TranscriberToolbarTabsMetrics.dotSize))
                .offset(x: rem(TranscriberToolbarTabsMetrics.dotOffset.width),
                        y: rem(TranscriberToolbarTabsMetrics.dotOffset.height))
        case nil:
            EmptyView()
        }
    }
}
