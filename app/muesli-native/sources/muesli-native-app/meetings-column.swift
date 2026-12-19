// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Column
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The narrow list of meetings beside an open meeting page: the Meetings list's own search bar,
// one-line rows and day groups, the open meeting selected, keys to step to the meeting
// before or after it and to fold the column away, and a trailing edge the mouse drags to resize it.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import MuesliCore

// MARK: - 2. LOGIC
enum MeetingsColumnLogic {
    /// The column is a Raycast side list: wide enough for a title of about 20 characters, a status
    /// dot and a time; the full title is in each row's tooltip. This is its width until the mouse
    /// drags its edge, and the width a double-click on the edge goes back to.
    static let width: CGFloat = 260
    /// The narrowest a drag makes the column: a short title, a dot and a time still fit.
    static let minimumWidth: CGFloat = 200
    /// The widest a drag makes the column, so it stays a side list beside the document.
    static let maximumWidth: CGFloat = 440
    /// Below this page width, in unzoomed points, the column steps aside so the document keeps
    /// a readable measure; it comes back when the window grows.
    static let minimumPageWidth: CGFloat = 900
    /// The room the document keeps beside a widened column: what it has at the narrowest page
    /// that shows the column at its default width.
    static var minimumDocumentWidth: CGFloat { minimumPageWidth - width }
    /// The stored choice to fold the column away, kept between launches.
    static let hiddenKey = "meetings_column_hidden"
    /// The dragged width, in unzoomed points, kept between launches; 0 means the default width.
    static let widthKey = "meetings_column_width"
    /// The grab area of the resize edge, centered on its hairline.
    static let handleHitWidth: CGFloat = 8
    /// How far one step of VoiceOver's adjust action moves the edge.
    static let accessibilityStep: CGFloat = 20
    /// The glyph of the column's own hide and show buttons, apart from the sidebar's toggle.
    static let toggleSymbol = "rectangle.leadinghalf.inset.filled"

    static let previousShortcut = MuesliShortcut(key: .upArrow, [.command, .option])
    static let nextShortcut = MuesliShortcut(key: .downArrow, [.command, .option])
    static let toggleShortcut = MuesliShortcut("l", [.command, .option])
    static let searchShortcut = MuesliShortcut("f", [.command, .option])

    /// Every key the column answers. None may belong to a menu item or to the meeting page.
    static let shortcuts: [MuesliShortcut] = [previousShortcut, nextShortcut, toggleShortcut, searchShortcut]

    /// Escape in the column's search: a query is cleared first, and an empty field hands the
    /// keyboard back to the page.
    enum EscapeStep: Equatable { case clearQuery, leaveField }

    static func escapeStep(query: String) -> EscapeStep {
        query.isEmpty ? .leaveField : .clearQuery
    }

    /// Whether the page is wide enough to hold the column beside a readable document.
    static func fits(width: CGFloat) -> Bool {
        width >= rem(minimumPageWidth)
    }

    /// The column belongs to a meeting opened from the Meetings list. A meeting opened from a chat
    /// citation keeps its way back to the chat, which a step through the column would drop.
    static func shows(width: CGFloat, hidden: Bool, allowed: Bool = true) -> Bool {
        allowed && !hidden && fits(width: width)
    }

    /// The stored choice after the toggle key, or nil when the page is too narrow to show the
    /// column, so a press there never hides it unseen for the next wide window.
    static func toggled(hidden: Bool, width: CGFloat) -> Bool? {
        fits(width: width) ? !hidden : nil
    }

    /// The small show button at the start of the meeting header: only for a column hidden by
    /// choice in a page wide enough to bring it back.
    static func showsRevealButton(width: CGFloat, hidden: Bool, allowed: Bool) -> Bool {
        allowed && hidden && fits(width: width)
    }

    /// Where Option-Command-F puts the keyboard: the column's search when the page can hold the
    /// column, else the app's search, which finds meetings too, so the key never does nothing.
    enum SearchTarget: Equatable { case column, appSearch }

    static func searchTarget(width: CGFloat) -> SearchTarget {
        fits(width: width) ? .column : .appSearch
    }

    /// The Command-K row of that key, named for where it goes.
    static func searchTitle(width: CGFloat) -> String {
        searchTarget(width: width) == .column ? "Search meetings list" : "Search meetings"
    }

    static func toggleTitle(hidden: Bool) -> String {
        hidden ? "Show meetings list" : "Hide meetings list"
    }

    /// The widest the column may be in a page `pageWidth` unzoomed points wide, never below the
    /// narrowest a drag allows.
    static func maximumWidth(pageWidth: CGFloat) -> CGFloat {
        max(minimumWidth, min(maximumWidth, pageWidth - minimumDocumentWidth))
    }

    /// A width held to whole points between the narrowest and the widest the page allows.
    static func clampedWidth(_ width: CGFloat, pageWidth: CGFloat = .infinity) -> CGFloat {
        guard width.isFinite else { return clampedWidth(self.width, pageWidth: pageWidth) }
        return min(max(width.rounded(), minimumWidth), maximumWidth(pageWidth: pageWidth))
    }

    /// The width the column draws at from its stored value: 0, a negative or a value that is not
    /// a number draws the default; any other value is held to the page's limits.
    static func width(stored: Double, pageWidth: CGFloat = .infinity) -> CGFloat {
        guard stored.isFinite, stored > 0 else { return clampedWidth(width, pageWidth: pageWidth) }
        return clampedWidth(CGFloat(stored), pageWidth: pageWidth)
    }

    /// The width while the edge is dragged `translation` unzoomed points from where it started.
    static func dragged(from start: CGFloat, by translation: CGFloat, pageWidth: CGFloat) -> CGFloat {
        clampedWidth(start + translation, pageWidth: pageWidth)
    }

    /// The width the column draws at: the live width while a drag runs, else the stored one. A
    /// drag that ends, is cancelled or loses its edge leaves no live width behind, so the stored
    /// width always comes back.
    static func drawnWidth(live: CGFloat?, stored: Double, pageWidth: CGFloat = .infinity) -> CGFloat {
        live ?? width(stored: stored, pageWidth: pageWidth)
    }

    /// The value to store for a width: the default stores as 0, so dragging back to it or a
    /// double-click forgets the choice.
    static func storedValue(for width: CGFloat) -> Double {
        let clamped = clampedWidth(width)
        return clamped == self.width ? 0 : Double(clamped)
    }

    /// The meeting one step before or after the open one in the column's order, or nil at
    /// either end; a meeting the order does not hold steps to its first row.
    static func neighbour(of current: Int64, in order: [Int64], step: Int) -> Int64? {
        guard let index = order.firstIndex(of: current) else { return order.first }
        let next = index + step
        return order.indices.contains(next) ? order[next] : nil
    }

    /// A column row keeps its status as a small mark before its start time, so a live or working
    /// title keeps its room in 260 points. The chip, folder, device and length stay with the wide list.
    /// Recording and Failed share the coral of the color ledger, so a failed meeting draws an open
    /// ring where a live one draws a filled dot.
    static func accessories(for meeting: MeetingRecord, locale: Locale = .current,
                            timeZone: TimeZone = .current) -> [MuesliListAccessory] {
        let all = MeetingsListLogic.accessories(for: meeting, folderName: nil, locale: locale, timeZone: timeZone)
        let dots: [MuesliListAccessory] = all.compactMap {
            guard case .tag(let label, let tone) = $0, tone != .accent else { return nil }
            return meeting.status == .failed ? .ring(tone, label: label) : .dot(tone, label: label)
        }
        let time = all.first { if case .text = $0 { return true }; return false }
        return dots + (time.map { [$0] } ?? [])
    }

    /// The column's day groups, in the Meetings list's own filter and sort, kept to the titles
    /// that match the column's search.
    static func groups(_ meetings: [MeetingRecord], filter: MeetingBrowserFilter, sort: MeetingBrowserSort,
                       query: String, now: Date, calendar: Calendar = .current) -> [MeetingDayGroup] {
        let shown = MeetingBrowserLogic.presentation(from: meetings, filter: filter, sort: sort,
                                                     titleQuery: query, now: now, calendar: calendar).meetings
        return MeetingBrowserLogic.dayGroups(shown, now: now, calendar: calendar)
    }

    /// The order the step keys walk, which is the order the column draws.
    static func order(_ groups: [MeetingDayGroup]) -> [Int64] {
        groups.flatMap { $0.meetings.map(\.id) }
    }
}

// MARK: - 3. VIEW
struct MeetingsColumn: View {
    let groups: [MeetingDayGroup]
    let currentID: Int64
    let placeholder: String
    @Binding var query: String
    var queryFocused: FocusState<Bool>.Binding
    /// The width in unzoomed points, as dragged or the default.
    var width: CGFloat = MeetingsColumnLogic.width
    let onOpen: (Int64) -> Void
    var onHide: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            // The shared search bar, so the column's search reads like every other list's.
            MuesliSearchBar(placeholder, text: $query, isFocused: queryFocused,
                            accessibilityLabel: placeholder,
                            accessibilityIdentifier: "meetings.column.search") {
                if let onHide {
                    Button(action: onHide) {
                        MuesliStoredIcon(symbol: MeetingsColumnLogic.toggleSymbol, size: MuesliTheme.glyphSmall)
                            .frame(width: rem(24), height: rem(24))
                    }
                    .buttonStyle(.muesli(.quiet))
                    .help("Hide the meetings list (\(MeetingsColumnLogic.toggleShortcut.label))")
                    .accessibilityLabel("Hide the meetings list")
                }
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if groups.isEmpty {
                            Text("No matching meetings")
                                .font(MuesliTheme.callout())
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .padding(MeetingsColumnMetrics.emptyStateInset)
                        }
                        ForEach(groups) { group in
                            MuesliListSectionHeader(title: group.header)
                            ForEach(group.meetings) { meeting in
                                MuesliListRow(
                                    icon: MeetingsListLogic.icon(for: meeting),
                                    title: meeting.title,
                                    accessories: MeetingsColumnLogic.accessories(for: meeting),
                                    isSelected: meeting.id == currentID,
                                    accessibilityHint: "Open meeting",
                                    onSelect: { if meeting.id != currentID { onOpen(meeting.id) } },
                                    onActivate: { onOpen(meeting.id) }
                                )
                                .help(meeting.title)
                                .id(meeting.id)
                            }
                        }
                    }
                    .padding(.horizontal, MuesliTheme.spacing6)
                    .padding(.top, MuesliTheme.spacing4)
                    .padding(.bottom, MuesliTheme.spacing12)
                }
                .onAppear { proxy.scrollTo(currentID, anchor: .center) }
                .onChange(of: currentID) { _, id in proxy.scrollTo(id, anchor: .center) }
            }
        }
        .frame(width: rem(width))
        .frame(maxHeight: .infinity)
        .background(MuesliTheme.backgroundBase)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Meetings")
    }
}

// MARK: - 4. RESIZE HANDLE
/// One drag of the resize edge: the column's width when it started and how far the pointer has
/// moved since, in zoomed points as the gesture reports them.
struct MeetingsColumnDrag: Equatable {
    let start: CGFloat
    var translation: CGFloat

    /// The width this drag shows, in unzoomed points.
    func width(pageWidth: CGFloat, zoom: CGFloat) -> CGFloat {
        MeetingsColumnLogic.dragged(from: start, by: translation / zoom, pageWidth: pageWidth)
    }
}

/// Whether the edge has pushed the resize cursor onto the cursor stack, so a drag that ends, is
/// cancelled or loses its view pops it exactly once and never twice.
struct MeetingsColumnCursorHold: Equatable {
    enum Change: Equatable { case push, pop, none }

    private(set) var isPushed = false

    /// What the cursor stack needs while a drag runs or after it stops.
    mutating func update(isDragging: Bool) -> Change {
        guard isDragging != isPushed else { return .none }
        isPushed = isDragging
        return isDragging ? .push : .pop
    }

    /// What the cursor stack needs when the edge leaves the window.
    mutating func release() -> Change {
        update(isDragging: false)
    }
}

/// The column's trailing hairline, which the mouse drags to resize the column. The grab area is
/// a few points wide around the line; an AppKit view under it owns the resize cursor, because the
/// notes' text view beside it sets its I-beam on every mouse move. The line brightens while the
/// pointer is over it or a drag runs. A double-click puts the default width back.
struct MeetingsColumnResizeHandle: View {
    /// The column's width now, in unzoomed points.
    let width: CGFloat
    /// The page's width in unzoomed points, which bounds the widest column.
    let pageWidth: CGFloat
    /// The width while a drag runs, and nil once it ends, is cancelled or the edge goes away.
    let onResize: (CGFloat?) -> Void
    /// The width a drag or an adjust step ends on, to store.
    let onCommit: (CGFloat) -> Void
    let onReset: () -> Void
    /// The running drag. A gesture state, so SwiftUI clears it when the drag ends or is cancelled.
    @GestureState private var drag: MeetingsColumnDrag?
    @State private var isHovering = false

    private var isActive: Bool { isHovering || drag != nil }

    var body: some View {
        Rectangle()
            .fill(isActive ? MuesliTheme.listIron : MuesliTheme.listHairline)
            .frame(width: 1)
            .overlay {
                Color.clear
                    .frame(width: rem(MeetingsColumnLogic.handleHitWidth))
                    .background(MeetingsColumnResizeCursorArea(isDragging: drag != nil))
                    .contentShape(Rectangle())
                    .onHover { isHovering = $0 }
                    .gesture(
                        DragGesture(minimumDistance: 1, coordinateSpace: .global)
                            .updating($drag) { value, drag, _ in
                                drag = MeetingsColumnDrag(start: drag?.start ?? width,
                                                          translation: value.translation.width)
                            }
                            .onEnded { value in
                                // The state may already be cleared here; the live width is then
                                // the width the drag last showed.
                                let ended = drag.map { MeetingsColumnDrag(start: $0.start, translation: value.translation.width) }
                                onCommit(ended?.width(pageWidth: pageWidth, zoom: MuesliTheme.zoom.factor) ?? width)
                            }
                    )
                    .simultaneousGesture(TapGesture(count: 2).onEnded { onReset() })
                    .help("Drag to resize the meetings list; double-click to reset")
            }
            // Covers the end of a drag and a cancelled one alike: both clear the gesture state.
            .onChange(of: drag) { _, drag in
                onResize(drag?.width(pageWidth: pageWidth, zoom: MuesliTheme.zoom.factor))
            }
            .onDisappear { onResize(nil) }
            .accessibilityElement()
            .accessibilityLabel("Meetings list width")
            .accessibilityValue("\(Int(width)) points")
            .accessibilityAdjustableAction { direction in
                let step = MeetingsColumnLogic.accessibilityStep
                switch direction {
                case .increment: onCommit(MeetingsColumnLogic.clampedWidth(width + step, pageWidth: pageWidth))
                case .decrement: onCommit(MeetingsColumnLogic.clampedWidth(width - step, pageWidth: pageWidth))
                @unknown default: break
                }
            }
    }
}

/// The AppKit view under the resize edge's grab area that owns its cursor. A cursor rect and a
/// tracking area show the resize cursor over the edge; clicks pass through to the SwiftUI drag.
private struct MeetingsColumnResizeCursorArea: NSViewRepresentable {
    let isDragging: Bool

    func makeNSView(context: Context) -> MeetingsColumnResizeCursorView {
        MeetingsColumnResizeCursorView()
    }

    func updateNSView(_ view: MeetingsColumnResizeCursorView, context: Context) {
        view.isDragging = isDragging
    }

    static func dismantleNSView(_ view: MeetingsColumnResizeCursorView, coordinator: ()) {
        view.releaseCursor()
    }
}

@MainActor
final class MeetingsColumnResizeCursorView: NSView {
    private static let cursor = NSCursor.resizeLeftRight
    private var hold = MeetingsColumnCursorHold()
    private var trackingArea: NSTrackingArea?
    private var isInside = false

    /// While a drag runs the cursor stays pushed, since the pointer can leave the grab area.
    var isDragging = false {
        didSet {
            guard isDragging != oldValue else { return }
            apply(hold.update(isDragging: isDragging))
            // The pop puts back whatever was below; a pointer still on the edge keeps the resize cursor.
            if !isDragging, isInside { claimCursor() }
        }
    }

    /// Clicks and drags belong to the SwiftUI gesture above this view.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: Self.cursor)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(rect: .zero,
                                  options: [.activeInKeyWindow, .inVisibleRect, .mouseEnteredAndExited,
                                            .mouseMoved, .cursorUpdate],
                                  owner: self, userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        isInside = true
        claimCursor()
    }

    override func mouseMoved(with event: NSEvent) {
        claimCursor()
    }

    override func cursorUpdate(with event: NSEvent) {
        claimCursor()
    }

    override func mouseExited(with event: NSEvent) {
        isInside = false
        if !isDragging { NSCursor.arrow.set() }
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil { releaseCursor() }
    }

    /// Pops a cursor a drag pushed, when the edge goes away mid-drag.
    func releaseCursor() {
        isInside = false
        apply(hold.release())
    }

    /// Sets the resize cursor now, and again once the current event is handled: the notes' text
    /// view under the grab area sets its I-beam from the same mouse move, and AppKit does not
    /// order the two, so the edge sets its cursor last.
    private func claimCursor() {
        Self.cursor.set()
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isInside || self.isDragging else { return }
            Self.cursor.set()
        }
    }

    private func apply(_ change: MeetingsColumnCursorHold.Change) {
        switch change {
        case .push: Self.cursor.push()
        case .pop: NSCursor.pop()
        case .none: break
        }
    }
}

// MARK: - MEETINGS COLUMN METRICS
/// Local inset for the meetings column's empty state. The theme applies the window zoom when it
/// reads a length.
private enum MeetingsColumnMetrics {
    static var emptyStateInset: CGFloat { rem(10) }
}
