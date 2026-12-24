// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Underline Tabs
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The tabs keyboard, written once as pure rules so a test reaches it without a window: Left and
/// Right move and open the previous or next tab and wrap at the ends, as React Aria's tabs do,
/// and Home and End jump to the first and last tab.
enum TranscriberUnderlineTabsLogic {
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

    /// The tab a key opens, or nil when the key is not a tab key.
    static func target<Option: Hashable>(_ key: Key, from selection: Option, in options: [Option]) -> Option? {
        guard !options.isEmpty else { return nil }
        let index = options.firstIndex(of: selection) ?? 0
        return options[moved(from: index, count: options.count, key: key)]
    }

    /// The one tab that draws the ring. A focused tab button takes it. The row reports focus for
    /// its buttons too, so the selected tab takes the ring only when no button holds focus itself.
    static func showsFocus<Option: Hashable>(_ tab: Option, focusedTab: Option?, rowFocused: Bool, selection: Option) -> Bool {
        guard let focusedTab else { return rowFocused && tab == selection }
        return tab == focusedTab
    }
}

/// Where the scrolling tab strip shows a fade, settled point 21's 24 point form, and how far in
/// from each edge its tabs stand.
enum TranscriberTabStripLogic {
    /// The fade width in unzoomed points, applied through `rem` once.
    static let fadeLength: CGFloat = 24

    /// The room a caret takes at an edge, its glyph and a gap, already scaled by the zoom.
    static var caretRoom: CGFloat { TranscriberTheme.glyphSmall + TranscriberTheme.spacing8 }

    /// The inset at each edge of a strip in a place this wide: the caret's room once the row is
    /// wider than the place, none while it fits. Both edges take it, so the gaps stay equal and a
    /// caret never comes or goes under the tabs while they scroll.
    static func edgeInset(rowWidth: CGFloat, place: CGFloat) -> CGFloat {
        place > 0 && rowWidth > place + 0.5 ? caretRoom : 0
    }

    /// What is left of a place between the two carets, the width whole tabs have to fill.
    static func restingPlace(_ place: CGFloat) -> CGFloat {
        max(place - 2 * caretRoom, 0)
    }

    /// Whether the row is wider than what shows of it. A caret says that more follows, so a row
    /// that fits draws none, whatever offset it reports while it settles. The place counts too,
    /// since the viewport can still read the width it had between two insets.
    static func rowScrolls(rowWidth: CGFloat, viewportWidth: CGFloat, place: CGFloat) -> Bool {
        viewportWidth > 0 && rowWidth > viewportWidth + 0.5 && edgeInset(rowWidth: rowWidth, place: place) > 0
    }

    static func showsLeading(contentMinX: CGFloat) -> Bool {
        contentMinX < -0.5
    }

    static func showsTrailing(contentMaxX: CGFloat, viewportWidth: CGFloat) -> Bool {
        viewportWidth > 0 && contentMaxX > viewportWidth + 0.5
    }
}

/// The named space of the scrolling strip, in which the row reads where it stands in the viewport.
private enum TranscriberTabStripSpace {
    static let name = "transcriber.tabStrip"
}

/// The fade over an edge of the tab strip where more tabs follow. A caret at the outer edge says so
/// too, since a strip that rests on whole tabs can leave only empty padding under the fade.
private struct TranscriberTabStripFade: View {
    let isLeading: Bool

    var body: some View {
        LinearGradient(colors: [TranscriberTheme.backgroundBase,
                                TranscriberTheme.backgroundBase.opacity(0)],
                       startPoint: isLeading ? .leading : .trailing,
                       endPoint: isLeading ? .trailing : .leading)
            .frame(width: rem(TranscriberTabStripLogic.fadeLength))
            // An overlay, so the caret takes no layout width.
            .overlay(alignment: isLeading ? .leading : .trailing) {
                TranscriberIcon(isLeading ? .caretLeft : .caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A row of tabs that scrolls sideways when it is wider than its place, and keeps the open tab in
/// sight: when the row appears, when another tab opens, and when the window or the zoom changes.
/// A row of equal tabs rests with whole tabs at both edges.
/// The scroller snaps to whole tabs, clips the cut edge and fades twenty-four points where more
/// tabs follow, so a scrolled-off tab leaves no sharp fragment. The carets stand in an inset at
/// each edge, outside the scrolling place, so no tab rests under one. The tabs inside carry their
/// value as `id`.
struct TranscriberTabScroller<ID: Hashable, Row: View>: View {
    let selection: ID
    /// The least width of the row in points when its tabs share the whole place. Nil keeps the
    /// tabs at their own width.
    var sharedMinimum: CGFloat? = nil
    /// The tab to stand at the leading edge, for a row whose tabs fill the place a whole number at
    /// a time. Nil centres the open tab.
    var leadingTab: ID? = nil
    /// A caller that names a `leadingTab` sizes its tabs itself. It sets this once those widths
    /// fill `TranscriberTabStripLogic.restingPlace`, since an inset they do not allow for would
    /// cut the tab at the far edge, which can be the open one.
    var tabsFillRestingPlace = false
    @ViewBuilder let row: () -> Row
    @State private var stripFrame: CGRect = .zero
    @State private var viewportWidth: CGFloat = 0
    @State private var placeWidth: CGFloat = 0

    private var edgeInset: CGFloat {
        guard leadingTab == nil || tabsFillRestingPlace else { return 0 }
        return TranscriberTabStripLogic.edgeInset(rowWidth: stripFrame.width, place: placeWidth)
    }

    /// The width of a row that shares its place: the place itself, or the least width once the
    /// place is narrower, which is what makes the row scroll.
    static func rowWidth(place: CGFloat, minimum: CGFloat) -> CGFloat {
        max(place, minimum)
    }

    private var rowScrolls: Bool {
        TranscriberTabStripLogic.rowScrolls(rowWidth: stripFrame.width, viewportWidth: viewportWidth, place: placeWidth)
    }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                scrollingRow
            }
            .coordinateSpace(name: TranscriberTabStripSpace.name)
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .clipped()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                viewportWidth = width
                settle(reader)
            }
            .padding(.horizontal, edgeInset)
            .overlay(alignment: .leading) {
                if rowScrolls, TranscriberTabStripLogic.showsLeading(contentMinX: stripFrame.minX) {
                    TranscriberTabStripFade(isLeading: true)
                }
            }
            .overlay(alignment: .trailing) {
                if rowScrolls, TranscriberTabStripLogic.showsTrailing(contentMaxX: stripFrame.maxX, viewportWidth: viewportWidth) {
                    TranscriberTabStripFade(isLeading: false)
                }
            }
            .onChange(of: selection, initial: true) { _, _ in
                settle(reader)
            }
            .onChange(of: leadingTab) { _, _ in
                settle(reader)
            }
            .onChange(of: TranscriberTheme.zoom.factor) { _, _ in
                settle(reader)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { placeWidth = $0 }
        }
    }

    private func settle(_ reader: ScrollViewProxy) {
        if let leadingTab {
            reader.scrollTo(leadingTab, anchor: .leading)
        } else {
            reader.scrollTo(selection, anchor: .center)
        }
    }

    /// The row at its shared width when it distributes, marked as the snap targets of the strip.
    @ViewBuilder
    private var scrollingRow: some View {
        if let sharedMinimum {
            measured(row()
                .scrollTargetLayout()
                .containerRelativeFrame(.horizontal) { place, _ in
                    Self.rowWidth(place: place, minimum: sharedMinimum)
                })
        } else {
            measured(row().scrollTargetLayout())
        }
    }

    /// Reports the row's frame, which the fades are read from. A geometry preference sent out of
    /// the scroll view does not arrive here, which left both edges without a fade.
    private func measured(_ content: some View) -> some View {
        content.onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named(TranscriberTabStripSpace.name))
        } action: { frame in
            stripFrame = frame
        }
    }
}

/// Tabs over a document, in Raycast's ghost link treatment: 14 point labels in Ash that turn
/// white under the pointer, the selected tab white with a 2 point Mist rule under it,
/// all over one list hairline. Each tab may carry its key cap, and its tooltip names the key too.
struct TranscriberUnderlineTabs<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let accessibilityLabel: String
    let title: (Option) -> String
    var shortcut: (Option) -> TranscriberShortcut? = { _ in nil }
    /// A narrow row leaves the key caps out. The tooltip still names each key.
    var showsKeyCaps = true
    /// Lets a row that is wider than its place scroll and keep the open tab in sight. Off where
    /// the caller asks the row for its own width.
    var scrolls = false
    /// Off where a block around the tabs draws the rule itself, across its whole width.
    var drawsRule = true
    @FocusState private var isRowFocused: Bool
    @FocusState private var focusedTab: Option?

    var body: some View {
        Group {
            if scrolls {
                TranscriberTabScroller(selection: selection) { tabs }
            } else {
                HStack(spacing: 0) {
                    tabs
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(minHeight: rem(TranscriberUnderlineTabMetrics.height), alignment: .bottom)
        // The rule stays across the whole place while the tabs scroll over it.
        .background(alignment: .bottom) {
            if drawsRule {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline).allowsHitTesting(false)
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

    private var tabs: some View {
        HStack(alignment: .bottom, spacing: rem(TranscriberUnderlineTabMetrics.spacing)) {
            ForEach(options, id: \.self) { option in
                TranscriberUnderlineTab(
                    name: title(option),
                    shortcut: shortcut(option),
                    showsKeyCap: showsKeyCaps,
                    isSelected: selection == option,
                    showsFocus: TranscriberUnderlineTabsLogic.showsFocus(
                        option, focusedTab: focusedTab, rowFocused: isRowFocused, selection: selection)
                ) {
                    open(option)
                }
                .transcriberTabButtonFocus($focusedTab, equals: option)
                .id(option)
            }
        }
        .frame(minHeight: rem(TranscriberUnderlineTabMetrics.height), alignment: .bottom)
    }

    private func move(_ key: TranscriberUnderlineTabsLogic.Key) -> KeyPress.Result {
        // An arrow leaves from the tab the reader sees ringed, which need not be the open one.
        guard let target = TranscriberUnderlineTabsLogic.target(key, from: focusedTab ?? selection, in: options) else { return .ignored }
        open(target)
        return .handled
    }

    /// Opens a tab and, while a tab button holds focus, moves that focus along with it.
    private func open(_ tab: Option) {
        selection = tab
        if focusedTab != nil { focusedTab = tab }
    }
}

/// The numbers of the tabs, kept apart so the tests read them.
enum TranscriberUnderlineTabMetrics {
    static let labelSize: CGFloat = 14
    static let height: CGFloat = 36
    static let underline: CGFloat = 2
    static let spacing: CGFloat = 20
}

struct TranscriberUnderlineTab: View {
    let name: String
    let shortcut: TranscriberShortcut?
    var showsKeyCap = true
    let isSelected: Bool
    let showsFocus: Bool
    let action: () -> Void
    @State private var isHovering = false
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    private var ink: Color {
        guard isEnabled else { return TranscriberTheme.textTertiary }
        return isSelected || isHovering ? TranscriberTheme.textPrimary : TranscriberTheme.listAsh
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Text(name)
                    .lineLimit(1)
                    .fixedSize()
                    // One weight in both states, so selecting a tab never shifts its neighbours.
                    .font(TranscriberTheme.font(size: TranscriberUnderlineTabMetrics.labelSize, weight: .medium))
                    .foregroundStyle(ink)
                if showsKeyCap, let shortcut {
                    TranscriberShortcutHint(shortcut: shortcut)
                        .opacity(isEnabled ? (isSelected ? 1 : 0.7) : TranscriberTheme.disabledGraphic)
                }
            }
            .padding(.bottom, TranscriberUnderlineTabViewMetrics.labelBottomInset)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(isSelected ? TranscriberTheme.accent : Color.clear)
                    .opacity(isEnabled ? 1 : TranscriberTheme.disabledGraphic)
                    .frame(height: rem(TranscriberUnderlineTabMetrics.underline))
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(TranscriberUnderlineTabButtonStyle(showsFocus: showsFocus))
        .onHover { isHovering = $0 }
        .help(shortcut.map { "\(name) (\($0.label))" } ?? name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - TABS WITH ACTIONS
/// Tabs with the actions of the open tab, as one block. The block takes one line, then one line
/// without the tab key caps, and only then the actions under the tabs. The rule always lies at the
/// foot of the tab line, on the same line as the underline of the open tab, so the two never part
/// and neither is drawn through the words of an action.
struct TranscriberUnderlineTabsBlock<Option: Hashable, Actions: View>: View {
    let options: [Option]
    @Binding var selection: Option
    let accessibilityLabel: String
    let title: (Option) -> String
    var shortcut: (Option) -> TranscriberShortcut? = { _ in nil }
    var isTabsDisabled = false
    /// The actions of the open tab. True asks for them from the leading edge, under the tabs.
    @ViewBuilder let actions: (_ isUnderTabs: Bool) -> Actions

    var body: some View {
        ViewThatFits(in: .horizontal) {
            oneLine(showsKeyCaps: true)
            oneLine(showsKeyCaps: false)
            twoLines
        }
    }

    private func oneLine(showsKeyCaps: Bool) -> some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            tabs(showsKeyCaps: showsKeyCaps)
            Spacer(minLength: TranscriberTheme.spacing8)
            actions(false)
        }
        .frame(height: rem(TranscriberUnderlineTabMetrics.height))
        .background(alignment: .bottom) { rule }
    }

    private var twoLines: some View {
        VStack(alignment: .leading, spacing: 0) {
            tabs(showsKeyCaps: false)
                .frame(height: rem(TranscriberUnderlineTabMetrics.height))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(alignment: .bottom) { rule }
            actions(true)
                .frame(minHeight: rem(TranscriberUnderlineTabMetrics.height))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Behind the tabs, so the underline of the open tab stays on top of it.
    private var rule: some View {
        Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
            .allowsHitTesting(false)
    }

    private func tabs(showsKeyCaps: Bool) -> some View {
        TranscriberUnderlineTabs(options: options, selection: $selection, accessibilityLabel: accessibilityLabel,
                                 title: title, shortcut: shortcut, showsKeyCaps: showsKeyCaps,
                                 drawsRule: false)
            .disabled(isTabsDisabled)
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
    }
}

// MARK: - TRANSCRIBER UNDERLINE TAB VIEW METRICS
/// Local inset under a tab label. The theme applies the window zoom when it reads a length.
private enum TranscriberUnderlineTabViewMetrics {
    static var labelBottomInset: CGFloat { TranscriberTheme.spacing9 }
}
