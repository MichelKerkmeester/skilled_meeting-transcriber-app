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
    /// A tab that holds something for the current search draws in the primary ink, as the open
    /// tab does, but takes no plate.
    var isHit = false

    func ink(isSelected: Bool) -> Color {
        if isSelected || isHit { return TranscriberTheme.textPrimary }
        return isDimmed ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary
    }
}

// MARK: - 2. METRICS AND KEYS
enum TranscriberToolbarTabsMetrics {
    /// The tab's square-ish hit area: wide enough for "Experimental" in the 11 point label.
    static let tabMinWidth: CGFloat = 68
    static let tabHeight: CGFloat = 46
    static let iconSize: CGFloat = 15
    static let labelSize: CGFloat = 11
    /// At least six points between two tab names, so neighbouring labels never read as one word.
    static let tabSpacing: CGFloat = 6
    /// The label's own room inside a tab that shares the row's width, in unzoomed points.
    static let distributedLabelPadding: CGFloat = 4
    static let iconLabelSpacing: CGFloat = 3
    /// The glyph's row is a little taller than the glyph, so a badge pinned to its corner never
    /// crowds the label under it.
    static let iconRowExtra: CGFloat = 3
    static let dotSize: CGFloat = 6
    /// The dot sits just off the glyph's top corner.
    static let dotOffset = CGSize(width: 4, height: -1)
    /// The count capsule: the metadata size floor, round for one digit. It starts just inside the
    /// glyph's corner and grows away from it, so more digits never cover the glyph.
    static let countTextSize: CGFloat = 11
    static let countHeight: CGFloat = 15
    static let countPadding: CGFloat = 4
    /// How far the capsule's leading edge reaches back over the glyph's frame.
    static let countOverlap: CGFloat = 2
    static let countRise: CGFloat = -5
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

/// The pure rules of a toolbar tab list beyond its keys, kept apart so focus placement is
/// testable without a window.
enum TranscriberToolbarTabsLogic {
    /// The one tab that draws the ring. A focused tab button takes it. The row reports focus for
    /// its buttons too, so the selected tab takes the ring only when no button holds focus itself.
    static func showsFocus<ID: Hashable>(_ tab: ID, focusedTab: ID?, rowFocused: Bool, selection: ID) -> Bool {
        guard let focusedTab else { return rowFocused && tab == selection }
        return tab == focusedTab
    }

    /// How many tabs of one width stand whole in a place, at least one.
    static func wholeTabs(place: CGFloat, widest: CGFloat, spacing: CGFloat) -> Int {
        guard widest > 0 else { return 1 }
        // The margin keeps a place that holds its tabs exactly from losing one to rounding.
        return max(1, Int((place + spacing) / (widest + spacing) + 0.001))
    }

    /// The width every tab takes in a row too wide for its place, so that a whole number of tabs
    /// fills the place and no name is cut at an edge. Nil while the row fits, or before it is
    /// measured. All lengths are in drawn points.
    static func wholeTabWidth(place: CGFloat, natural: [CGFloat], spacing: CGFloat) -> CGFloat? {
        guard place > 0, let widest = natural.max() else { return nil }
        let needed = natural.reduce(0, +) + spacing * CGFloat(natural.count - 1)
        guard needed > place else { return nil }
        let shown = wholeTabs(place: place, widest: widest, spacing: spacing)
        return max(widest, (place - spacing * CGFloat(shown - 1)) / CGFloat(shown))
    }

    /// The width of each tab when every name takes its own room and the free room is shared evenly,
    /// so the words stand the same distance apart. Nil when even the names alone do not fit.
    static func ownWidths(place: CGFloat, labels: [CGFloat], spacing: CGFloat) -> [CGFloat]? {
        guard place > 0, !labels.isEmpty else { return nil }
        let free = place - labels.reduce(0, +) - spacing * CGFloat(labels.count - 1)
        guard free >= 0 else { return nil }
        // Rounded down, so the row never runs a fraction past its place and starts to scroll.
        let share = (free / CGFloat(labels.count)).rounded(.down)
        return labels.map { $0 + share }
    }

    /// How a shared row stands once tabs of one width no longer all fit.
    enum Crowded: Equatable {
        /// Every name whole in the place, each tab as wide as its own name asks.
        case ownWidths([CGFloat])
        /// Too narrow for every name: tabs of one width, a whole number of them in view.
        case wholeTabs(CGFloat)
    }

    /// Nil while tabs of at least `minimum` fit, or before the place is measured. `labels` are the
    /// names with their own padding, and all lengths are in drawn points.
    static func crowdedForm(place: CGFloat, labels: [CGFloat], minimum: CGFloat, spacing: CGFloat) -> Crowded? {
        guard let whole = wholeTabWidth(place: place, natural: labels.map { max($0, minimum) },
                                        spacing: spacing) else { return nil }
        guard let own = ownWidths(place: place, labels: labels, spacing: spacing) else { return .wholeTabs(whole) }
        return .ownWidths(own)
    }

    /// The first tab in view when `shown` tabs fit: the open one stands as near the middle as the
    /// ends of the row allow, so the fade at an edge lies over a neighbour.
    static func firstShown(selected: Int, shown: Int, count: Int) -> Int {
        min(max(selected - shown / 2, 0), max(count - shown, 0))
    }
}

// MARK: - 3. TAB LIST
/// The tab list of a window toolbar. Selection is automatic: a click, or an arrow key while the
/// list holds the keyboard focus, opens the tab at once, since every tab's content applies at once.
struct TranscriberToolbarTabs<ID: Hashable>: View {
    let tabs: [TranscriberToolbarTab<ID>]
    @Binding var selection: ID
    let accessibilityLabel: String
    var distributesWidth = false
    var showsSelection = true
    /// Lets a row that is wider than its place scroll and keep the open tab in sight.
    var scrolls = false
    @FocusState private var isRowFocused: Bool
    @FocusState private var focusedTab: ID?
    @State private var placeWidth: CGFloat = 0
    @State private var labelWidths: [ID: CGFloat] = [:]

    /// The form of a shared row that equal tabs no longer fit, nil while they do.
    private var crowded: TranscriberToolbarTabsLogic.Crowded? {
        guard scrolls, distributesWidth else { return nil }
        let labels = tabs.compactMap { labelWidths[$0.id] }
        guard labels.count == tabs.count else { return nil }
        let minimum = rem(TranscriberToolbarTabsMetrics.tabMinWidth)
        let spacing = rem(TranscriberToolbarTabsMetrics.tabSpacing)
        let form = TranscriberToolbarTabsLogic.crowdedForm(place: placeWidth, labels: labels,
                                                           minimum: minimum, spacing: spacing)
        // Only a row of whole tabs scrolls, and it has to fill what the carets leave.
        guard case .wholeTabs? = form else { return form }
        return TranscriberToolbarTabsLogic.wholeTabWidth(
            place: TranscriberTabStripLogic.restingPlace(placeWidth),
            natural: labels.map { max($0, minimum) }, spacing: spacing
        ).map(TranscriberToolbarTabsLogic.Crowded.wholeTabs)
    }

    /// The one width of every tab while a shared row scrolls, nil while every name fits.
    private var wholeWidth: CGFloat? {
        guard case .wholeTabs(let width)? = crowded else { return nil }
        return width
    }

    /// Each tab's own width while the names fit only that way, nil otherwise.
    private var ownWidths: [CGFloat]? {
        guard case .ownWidths(let widths)? = crowded else { return nil }
        return widths
    }

    private var leadingTab: ID? {
        guard let wholeWidth, !tabs.isEmpty else { return nil }
        let shown = TranscriberToolbarTabsLogic.wholeTabs(
            place: TranscriberTabStripLogic.restingPlace(placeWidth), widest: wholeWidth, spacing: rem(TranscriberToolbarTabsMetrics.tabSpacing))
        let selected = tabs.firstIndex { $0.id == selection } ?? 0
        return tabs[TranscriberToolbarTabsLogic.firstShown(selected: selected, shown: shown, count: tabs.count)].id
    }

    var body: some View {
        Group {
            if scrolls {
                TranscriberTabScroller(selection: selection,
                                       sharedMinimum: distributesWidth && crowded == nil
                                           ? rem(Self.leastWidth(tabs: tabs.count)) : nil,
                                       leadingTab: leadingTab,
                                       tabsFillRestingPlace: true) { row }
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { placeWidth = $0 }
                    .background { if distributesWidth { widthProbe } }
            } else {
                row
            }
        }
        .focusable()
        .focused($isRowFocused)
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) { move(.previous) }
        .onKeyPress(.rightArrow) { move(.next) }
        .onKeyPress(.home) { move(.first) }
        .onKeyPress(.end) { move(.last) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    /// The narrowest row of equal tabs, in unzoomed points. A narrower place gives each tab the
    /// width its own name asks, and scrolls the row once even that does not fit.
    static func leastWidth(tabs count: Int) -> CGFloat {
        CGFloat(count) * TranscriberToolbarTabsMetrics.tabMinWidth
            + CGFloat(max(count - 1, 0)) * TranscriberToolbarTabsMetrics.tabSpacing
    }

    private var row: some View {
        let own = ownWidths
        return HStack(spacing: rem(TranscriberToolbarTabsMetrics.tabSpacing)) {
            ForEach(Array(tabs.enumerated()), id: \.element.id) { index, tab in
                TranscriberToolbarTabButton(tab: tab, isSelected: showsSelection && tab.id == selection,
                                       showsFocus: TranscriberToolbarTabsLogic.showsFocus(
                                           tab.id, focusedTab: focusedTab, rowFocused: isRowFocused, selection: selection),
                                       position: TranscriberToolbarTabsKeys.position(of: index, count: tabs.count),
                                       distributesWidth: distributesWidth,
                                       holdsMinimumWidth: own == nil) {
                    open(tab.id)
                }
                .frame(width: own?[index] ?? wholeWidth)
                .transcriberTabButtonFocus($focusedTab, equals: tab.id)
                .id(tab.id)
            }
        }
    }

    /// The width each name asks for with its own padding, measured out of sight.
    private var widthProbe: some View {
        HStack(spacing: 0) {
            ForEach(tabs) { tab in
                Text(tab.title)
                    .font(TranscriberTheme.font(size: TranscriberToolbarTabsMetrics.labelSize, weight: .medium))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, rem(TranscriberToolbarTabsMetrics.distributedLabelPadding))
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { labelWidths[tab.id] = $0 }
            }
        }
        .fixedSize()
        .hidden()
        .accessibilityHidden(true)
    }

    private func move(_ key: TranscriberToolbarTabsKeys.Key) -> KeyPress.Result {
        // An arrow leaves from the tab the reader sees ringed, which need not be the open one.
        guard let target = TranscriberToolbarTabsKeys.target(key, from: focusedTab ?? selection, in: tabs.map(\.id)) else { return .ignored }
        open(target)
        return .handled
    }

    /// Opens a tab and, while a tab button holds focus, moves that focus along with it.
    private func open(_ tab: ID) {
        selection = tab
        if focusedTab != nil { focusedTab = tab }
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
    var distributesWidth = false
    /// Off where the row gives each tab its own width, which may be under the least width.
    var holdsMinimumWidth = true
    let action: () -> Void
    @State private var isHovering = false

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
            .foregroundStyle(tab.ink(isSelected: isSelected))
            .padding(.horizontal, distributesWidth
                     ? rem(TranscriberToolbarTabsMetrics.distributedLabelPadding)
                     : TranscriberTheme.spacing8)
            .frame(minWidth: holdsMinimumWidth ? rem(TranscriberToolbarTabsMetrics.tabMinWidth) : nil,
                   maxWidth: distributesWidth ? .infinity : nil, minHeight: rem(TranscriberToolbarTabsMetrics.tabHeight))
            .background {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .fill(isSelected ? TranscriberTheme.surfaceSelected : (isHovering ? TranscriberTheme.backgroundHover : .clear))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(TranscriberToolbarTabButtonStyle(showsFocus: showsFocus))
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
            // Pinned by its leading edge to a thin strip at the glyph's corner: pinned by its trailing
            // edge, a second digit would grow back over the glyph.
            Color.clear
                .frame(width: rem(TranscriberToolbarTabsMetrics.countOverlap), height: 0)
                .overlay(alignment: .topLeading) { countCapsule(hits) }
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

    /// The chip fill alone nearly matches the toolbar and the selected fill, so the capsule takes an
    /// edge to read as a badge on both.
    private func countCapsule(_ hits: Int) -> some View {
        Text("\(hits)")
            .font(TranscriberTheme.font(size: TranscriberToolbarTabsMetrics.countTextSize, weight: .semibold))
            .foregroundStyle(TranscriberTheme.textPrimary)
            .monospacedDigit()
            .padding(.horizontal, rem(TranscriberToolbarTabsMetrics.countPadding))
            .frame(minWidth: rem(TranscriberToolbarTabsMetrics.countHeight),
                   minHeight: rem(TranscriberToolbarTabsMetrics.countHeight))
            .background(TranscriberTheme.surfacePrimary, in: Capsule())
            .overlay { Capsule().strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline) }
            .fixedSize()
            .offset(y: rem(TranscriberToolbarTabsMetrics.countRise))
    }
}

/// A toolbar tab with the app's 2 point accent ring when keyboard navigation reaches the tab
/// itself or the open tab while the tab row holds focus.
struct TranscriberToolbarTabButtonStyle: ButtonStyle {
    let showsFocus: Bool

    func makeBody(configuration: Configuration) -> some View {
        TranscriberToolbarTabChrome(configuration: configuration, showsFocus: showsFocus)
    }
}

private struct TranscriberToolbarTabChrome: View {
    let configuration: ButtonStyleConfiguration
    let showsFocus: Bool

    var body: some View {
        configuration.label
            .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium),
                                  isFocused: showsFocus, placement: .inside)
    }
}
