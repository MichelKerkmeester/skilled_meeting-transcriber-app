// ───────────────────────────────────────────────────────────────
// MODULE: Widget Editor
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/HomeWidgetEditor.swift lines 15-371
import AppKit
import Combine
import Foundation
import SwiftUI

// The editor session and state ports Veil's HomeWidgetEditor lines 15-371. The gallery,
// inspector and board views are built fresh on this app's design system tokens and shared
// components rather than copying Veil's theme-styled chrome.

// MARK: - 1. EDIT STATE

/// What the board needs while widgets are being edited: each screen's widgets, the identity of
/// each widget for stable redraws, the board style and the page each board was laid out on.
@MainActor
final class WidgetEditState: ObservableObject {
    @Published var boards: [WidgetScreen: [WidgetSpot]]?
    @Published var ids: [WidgetScreen: [Int]]?
    @Published var style: WidgetStyle?
    @Published var pages: [WidgetScreen: CGSize] = [:]

    func end() {
        ids = nil
        style = nil
        boards = nil
        pages = [:]
    }
}

// MARK: - 2. EDIT SESSION

/// One round of editing the operator's widgets. Changes show at once and persist through
/// `save()`, and the look is kept separate from any theme so switching themes keeps the widgets.
@MainActor
final class WidgetEditSession: ObservableObject {
    let store: MyWidgets
    let shared: WidgetEditState

    @Published private(set) var boards: [WidgetScreen: [WidgetSpot]] {
        didSet { shared.boards = boards }
    }
    @Published private(set) var allIDs: [WidgetScreen: [Int]] {
        didSet { shared.ids = allIDs }
    }
    @Published private(set) var mine: WidgetStyle? {
        didSet { shared.style = mine }
    }
    private(set) var pages: [WidgetScreen: CGSize] {
        didSet { shared.pages = pages }
    }
    @Published var screen: WidgetScreen {
        didSet {
            guard screen != oldValue else { return }
            selected = nil
            coalescing = nil
        }
    }
    @Published var selected: Int?
    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false

    private struct Step {
        var boards: [WidgetScreen: [WidgetSpot]]
        var ids: [WidgetScreen: [Int]]
        var mine: WidgetStyle?
        var screen: WidgetScreen
    }

    private var history: [Step] = []
    private var future: [Step] = []
    private var coalescing: String?
    private var dirty = false
    private var nextID = 10_000
    /// What this session last read or wrote. Anything else in the store came from another place.
    private var known: MyWidgets.Stored
    private var fitted: CGSize?
    private var follows: AnyCancellable?

    init(store: MyWidgets, shared: WidgetEditState? = nil, screen: WidgetScreen = .widgets) {
        let shared = shared ?? WidgetEditState()
        self.store = store
        self.shared = shared
        self.screen = screen
        known = store.stored
        let initialBoards = Dictionary(uniqueKeysWithValues: WidgetScreen.allCases.map { ($0, store.widgets($0)) })
        self.boards = initialBoards
        self.pages = Dictionary(uniqueKeysWithValues: WidgetScreen.allCases.compactMap { item in
            store.stored.page(item).map { (item, $0) }
        })
        self.allIDs = initialBoards.mapValues { Array($0.indices) }
        self.mine = store.style
        shared.style = store.style
        shared.ids = allIDs
        shared.boards = boards
        shared.pages = pages
        follows = store.$stored.dropFirst().sink { [weak self] stored in self?.follow(stored) }
    }

    /// Takes over boards that changed outside this session, such as after starting over. Its own
    /// steps back no longer fit them.
    private func follow(_ stored: MyWidgets.Stored) {
        guard stored != known else { return }
        known = stored
        history = []
        future = []
        coalescing = nil
        dirty = false
        selected = nil
        canUndo = false
        canRedo = false
        let next = Dictionary(uniqueKeysWithValues: WidgetScreen.allCases.map { ($0, stored.widgets($0)) })
        allIDs = next.mapValues { Array($0.indices) }
        boards = next
        pages = Dictionary(uniqueKeysWithValues: WidgetScreen.allCases.compactMap { item in stored.page(item).map { (item, $0) } })
        mine = stored.style
        if let fitted { fit(to: fitted) }
    }

    // MARK: Reads

    var widgets: [WidgetSpot] { boards[screen] ?? [] }
    var ids: [Int] { allIDs[screen] ?? [] }
    var style: WidgetStyle { mine ?? WidgetStyle() }
    /// A page holds one widget a tile, so a full page has no tile left to offer.
    var isFull: Bool {
        let page = pages[screen] ?? WidgetEditorModel.defaultPage
        return (boards[screen]?.filter { !Self.hidden($0, on: screen) }.count ?? 0) >= Self.slots(on: screen, in: page).count
    }
    var note: String? { isFull ? "That is the most widgets a page can have." : nil }
    var selectedSpot: WidgetSpot? {
        guard let selected, let widgets = boards[screen], widgets.indices.contains(selected) else { return nil }
        return widgets[selected]
    }
    func page(for screen: WidgetScreen) -> CGSize? { pages[screen] }

    /// Up next already shows the time and the day's meetings in the middle, so the plain clock
    /// and today's list are not shown around it.
    nonisolated static func hiddenOnHome(_ widget: WidgetSpot) -> Bool {
        (widget.kind == .clock && widget.look == "clock") || (widget.kind == .calendar && widget.look == "list")
    }

    nonisolated static func hidden(_ widget: WidgetSpot, on screen: WidgetScreen) -> Bool {
        screen == .home && hiddenOnHome(widget)
    }

    nonisolated static func homeStyles(_ kind: WidgetSpot.Kind) -> [String] {
        WidgetOptions.styles(for: kind).filter { look in
            !((kind == .clock && look == "clock") || (kind == .calendar && look == "list"))
        }
    }

    nonisolated static func styles(_ kind: WidgetSpot.Kind, on screen: WidgetScreen) -> [String] {
        screen == .home ? homeStyles(kind) : WidgetOptions.styles(for: kind)
    }

    nonisolated static func starter(_ kind: WidgetSpot.Kind, on screen: WidgetScreen) -> WidgetSpot {
        let all = WidgetOptions.styles(for: kind)
        let here = styles(kind, on: screen)
        return WidgetSpot(kind: kind, look: here.first == all.first ? nil : here.first)
    }

    /// Puts every board on `page`, the one being edited on: a layout from another window size is
    /// adapted to the current one. This is not a change and is not saved on its own.
    func fit(to page: CGSize) {
        fitted = page
        guard page.width > 0, page.height > 0, WidgetScreen.allCases.contains(where: { pages[$0] != page }) else { return }
        let from = pages
        func moved(_ boards: [WidgetScreen: [WidgetSpot]]) -> [WidgetScreen: [WidgetSpot]] {
            Dictionary(uniqueKeysWithValues: boards.map { ($0.key, WidgetSpot.adapted($0.value, from: from[$0.key], to: page)) })
        }
        boards = moved(boards)
        history = history.map { var step = $0; step.boards = moved(step.boards); return step }
        future = future.map { var step = $0; step.boards = moved(step.boards); return step }
        pages = Dictionary(uniqueKeysWithValues: WidgetScreen.allCases.map { ($0, page) })
    }

    // MARK: Changes

    func change(coalescing key: String? = nil, _ edit: (inout [WidgetSpot]) -> Void) {
        var next = boards[screen] ?? []
        edit(&next)
        apply(widgets: next, ids: ids, mine: mine, coalescing: key)
    }

    private func apply(widgets next: [WidgetSpot], ids nextIDs: [Int], mine nextMine: WidgetStyle?, coalescing key: String?) {
        let before = boards[screen] ?? []
        guard next != before || nextIDs != ids || nextMine != mine else { return }
        if key == nil || key != coalescing {
            history.append(snapshot())
            if history.count > 60 { history.removeFirst() }
        }
        future.removeAll()
        coalescing = key
        allIDs[screen] = nextIDs
        boards[screen] = next
        if nextMine != mine { mine = nextMine }
        canUndo = !history.isEmpty
        canRedo = false
        dirty = true
        if let selected, !next.indices.contains(selected) { self.selected = nil }
    }

    private func snapshot() -> Step { Step(boards: boards, ids: allIDs, mine: mine, screen: screen) }

    func endCoalescing() { coalescing = nil }

    func undo() {
        var source = history
        var target = future
        step(from: &source, to: &target)
        history = source
        future = target
        canUndo = !history.isEmpty
        canRedo = !future.isEmpty
    }

    func redo() {
        var source = future
        var target = history
        step(from: &source, to: &target)
        future = source
        history = target
        canUndo = !history.isEmpty
        canRedo = !future.isEmpty
    }

    private func step(from source: inout [Step], to target: inout [Step]) {
        guard let last = source.popLast() else { return }
        target.append(snapshot())
        coalescing = nil
        allIDs = last.ids
        boards = last.boards
        self.screen = last.screen
        if last.mine != mine { mine = last.mine }
        if let selected, !(boards[screen] ?? []).indices.contains(selected) { self.selected = nil }
        dirty = true
    }

    func remove(_ index: Int) {
        guard let widgets = boards[screen], widgets.indices.contains(index) else { return }
        var next = widgets
        var nextIDs = ids
        next.remove(at: index)
        if nextIDs.indices.contains(index) { nextIDs.remove(at: index) }
        selected = nil
        apply(widgets: next, ids: nextIDs, mine: mine, coalescing: nil)
    }

    /// The size of one cell of the six by six grid on `page`.
    static func cell(in page: CGSize) -> CGSize {
        let count = CGFloat(WidgetEditorMetrics.guideColumns)
        return CGSize(width: page.width / count, height: page.height / count)
    }

    /// The nine two by two tiles of a board, in reading order. Up next keeps its middle column for
    /// the agenda, so it has six.
    static func slots(on screen: WidgetScreen, in page: CGSize) -> [CGRect] {
        let size = CGSize(width: page.width / 3, height: page.height / 3)
        return (0..<9).filter { screen == .widgets || $0 % 3 != 1 }.map { slot in
            CGRect(x: CGFloat(slot % 3) * size.width, y: CGFloat(slot / 3) * size.height, width: size.width, height: size.height)
                .insetBy(dx: WidgetSpot.gutter / 2, dy: WidgetSpot.gutter / 2)
        }
    }

    /// A widget's size in whole or part cells of the grid.
    static func cells(_ spot: WidgetSpot, in page: CGSize) -> (width: Double, height: Double) {
        let cell = cell(in: page)
        let size = WidgetView.estimate(spot)
        return ((size.width + WidgetSpot.gutter) / cell.width, (size.height + WidgetSpot.gutter) / cell.height)
    }

    /// `spot` made wider or taller by whole cells, inside what its kind lays out in.
    static func resized(_ spot: WidgetSpot, widthSteps: Int, heightSteps: Int, in page: CGSize) -> WidgetSpot {
        let cell = cell(in: page)
        let limits = WidgetSpot.sizeLimits(spot.kind, spot.look)
        func length(_ now: Double, _ steps: Int, _ cell: Double, _ low: Double, _ high: Double) -> Double {
            guard steps != 0 else { return now }
            let current = (now + WidgetSpot.gutter) / cell
            // Off-grid sizes from older boards land on the next line in the asked direction.
            let from = steps > 0 ? (current + 0.01).rounded(.down) : (current - 0.01).rounded(.up)
            let fewest = max(1, ((low + WidgetSpot.gutter) / cell).rounded(.up))
            let most = max(fewest, min(Double(WidgetEditorMetrics.guideColumns), ((high + WidgetSpot.gutter) / cell).rounded(.down)))
            return min(most, max(fewest, from + Double(steps))) * cell - WidgetSpot.gutter
        }
        let size = WidgetView.estimate(spot)
        var next = spot
        next.w = length(size.width * spot.size, widthSteps, cell.width, limits.min.width, limits.max.width)
        next.h = length(size.height * spot.size, heightSteps, cell.height, limits.min.height, limits.max.height)
        next.size = 1
        next.clampBox()
        return next
    }

    /// `spot` at the two by two tile every new widget starts with.
    static func standardSize(_ spot: WidgetSpot, in page: CGSize) -> WidgetSpot {
        var next = spot
        next.w = page.width / 3 - WidgetSpot.gutter
        next.h = page.height / 3 - WidgetSpot.gutter
        next.clampBox()
        return next
    }

    /// `spot` with its text set another way and its box left where it is, since the stored
    /// position is the edge the text is set from.
    static func aligned(_ spot: WidgetSpot, _ align: String, in page: CGSize) -> WidgetSpot {
        guard page.width > 0 else { return spot }
        let box = box(spot, natural: WidgetView.estimate(spot), in: page)
        var next = spot
        next.align = align
        next.x = (align == "trailing" ? box.maxX : align == "center" ? box.midX : box.minX) / page.width
        return next
    }

    /// `spot` with its top left corner on `corner`, a point of the page.
    static func moved(_ spot: WidgetSpot, to corner: CGPoint, in page: CGSize) -> WidgetSpot {
        guard page.width > 0, page.height > 0 else { return spot }
        var next = spot
        next.align = "leading"
        next.x = corner.x / page.width
        next.y = corner.y / page.height
        return aligned(next, spot.align, in: page)
    }

    /// Adds a widget in the first free tile of the screen, or in the tile that was asked for.
    /// False when the page has no room for it.
    @discardableResult
    func add(_ kind: WidgetSpot.Kind, slot: Int? = nil) -> Bool {
        guard !isFull else { return false }
        let page = pages[screen] ?? WidgetEditorModel.defaultPage
        let taken = (boards[screen] ?? []).filter { !Self.hidden($0, on: screen) }
        let occupied = taken.map { WidgetBoardLayout.box($0, in: page) } + [Self.avoid(on: screen, in: page)]
        var widget = Self.starter(kind, on: screen).onGrid()
        widget.card = .solid
        widget = Self.standardSize(widget, in: page)
        let slots = Self.slots(on: screen, in: page)
        let candidates = slot.map { slots.indices.contains($0) ? [slots[$0]] : [] } ?? slots
        let free = candidates.first { tile in
            let box = CGRect(origin: tile.origin, size: WidgetView.estimate(widget))
            return CGRect(origin: .zero, size: page).contains(box) && !occupied.contains { $0.intersects(box) }
        }
        if let free {
            widget = Self.moved(widget, to: free.origin, in: page)
        } else {
            let box = WidgetBoardLayout.box(widget, in: page)
            guard let nearest = WidgetBoardLayout.nearestFree(box, in: page, taken: occupied) else { return false }
            widget = Self.moved(widget, to: nearest.origin, in: page)
        }
        var next = boards[screen] ?? []
        next.append(widget)
        var nextIDs = ids
        nextIDs.append(nextID)
        nextID += 1
        selected = next.count - 1
        apply(widgets: next, ids: nextIDs, mine: mine, coalescing: nil)
        return true
    }

    /// Changes one widget through a closure and records one undo step.
    func update(_ index: Int, coalescing key: String? = nil, _ edit: (inout WidgetSpot) -> Void) {
        guard var widgets = boards[screen], widgets.indices.contains(index) else { return }
        edit(&widgets[index])
        widgets[index] = widgets[index].sanitised()
        apply(widgets: widgets, ids: ids, mine: mine, coalescing: key)
    }

    func place(_ index: Int, x: Double, y: Double, align: String? = nil) {
        update(index) { spot in
            spot.x = x
            spot.y = y
            if let align { spot.align = align }
        }
    }

    func resize(_ index: Int, widthSteps: Int = 0, heightSteps: Int = 0) {
        let page = pages[screen] ?? WidgetEditorModel.defaultPage
        update(index) { $0 = Self.resized($0, widthSteps: widthSteps, heightSteps: heightSteps, in: page) }
    }

    func resetSize(_ index: Int) {
        let page = pages[screen] ?? WidgetEditorModel.defaultPage
        update(index) { $0 = Self.standardSize($0, in: page) }
    }

    func setStyle(_ style: WidgetStyle?) {
        apply(widgets: boards[screen] ?? [], ids: ids, mine: style, coalescing: "style")
    }

    func setCardStyle(_ card: WidgetSpot.Card) {
        var style = mine ?? WidgetStyle()
        style.card = card
        setStyle(style)
    }

    /// Saves the boards, look and pages to the store when anything changed.
    func save() {
        // Boards that could not be read stay as they are, whatever was tried here.
        guard dirty, !store.isUnreadable else { return }
        dirty = false
        var stored = MyWidgets.Stored()
        stored.style = mine
        let before = store.stored
        for screen in WidgetScreen.allCases {
            let widgets = boards[screen] ?? []
            let page = pages[screen]
            let saved = before.widgets(screen)
            let savedPage = before.page(screen)
            let keep = !saved.isEmpty && (page.map { WidgetSpot.adapted(saved, from: savedPage, to: $0) } ?? saved) == widgets
            let (board, pageToSave) = keep ? (saved, savedPage) : (widgets, page)
            guard !board.isEmpty else { continue }
            stored.boards[screen.rawValue] = board
            if let pageToSave {
                stored.pages = (stored.pages ?? [:]).merging([screen.rawValue: pageToSave]) { _, new in new }
            }
        }
        known = stored
        store.save(stored)
    }

    // MARK: Geometry

    /// What widgets on `screen` keep clear of: the clock and agenda area on Up next; nothing on
    /// the Widgets board.
    static func avoid(on screen: WidgetScreen, in page: CGSize) -> CGRect {
        guard screen == .home else { return .null }
        let column = page.width / 3
        return CGRect(x: column, y: 0, width: column, height: page.height)
    }

    /// Where a widget sits on a page, at its natural size before its own scale.
    static func box(_ spot: WidgetSpot, natural: CGSize, in page: CGSize) -> CGRect {
        let width = natural.width * spot.size
        let height = natural.height * spot.size
        let x = spot.x * page.width
        let left = spot.align == "trailing" ? x - width : spot.align == "center" ? x - width / 2 : x
        return CGRect(x: left, y: spot.y * page.height, width: width, height: height)
    }

    /// The spot for a widget whose box is `box`: kept on the page, held by the edge or middle of
    /// the third it is in, and snapped to the grid.
    static func spot(_ base: WidgetSpot, box: CGRect, in page: CGSize) -> WidgetSpot {
        guard page.width > 0, page.height > 0 else { return base }
        let origin = WidgetSpot.gridOrigin(page)
        let step = WidgetSpot.step
        let half = WidgetSpot.gutter / 2
        func onPage(_ edge: Double, _ length: Double, _ start: Double, _ extent: Double) -> Double {
            var value = WidgetSpot.snapEdge(edge, origin: start)
            while value + length > extent - start - half + 0.5, value - step >= start + half - 0.5 { value -= step }
            while value < start + half - 0.5 { value += step }
            return value
        }
        let left = onPage(box.minX, box.width, origin.x, page.width)
        let top = onPage(box.minY, box.height, origin.y, page.height)
        var spot = base
        let middle = (left + box.width / 2) / page.width
        spot.align = middle < 0.36 ? "leading" : middle > 0.64 ? "trailing" : "center"
        let x = spot.align == "leading" ? left : spot.align == "trailing" ? left + box.width : left + box.width / 2
        spot.x = x / page.width
        spot.y = top / page.height
        return spot
    }
}

// MARK: - 3. BOARD LAYOUT

/// Places a board's widgets on one page. A widget that would sit on the clock and agenda area
/// of Up next, on a widget placed before it, or off the page goes to the nearest free grid
/// spot; with no room anywhere it stays where it was.
@MainActor
enum WidgetBoardLayout {
    static func arrange(_ spots: [WidgetSpot], in size: CGSize, avoid: CGRect) -> [WidgetSpot] {
        guard size.width > 0, size.height > 0 else { return spots }
        let reserved = keepClear(avoid, in: size)
        var taken: [CGRect] = reserved.isNull ? [] : [reserved]
        let page = CGRect(origin: .zero, size: size).insetBy(dx: -0.5, dy: -0.5)
        return spots.map { spot in
            var placed = spot
            var bounds = box(placed, in: size)
            if !page.contains(bounds) || taken.contains(where: { $0.intersects(bounds.insetBy(dx: 1, dy: 1)) }),
               let free = nearestFree(bounds, in: size, taken: taken) {
                placed = WidgetEditSession.spot(placed, box: free, in: size)
                bounds = box(placed, in: size)
            }
            taken.append(bounds)
            return placed
        }
    }

    static func nearestFree(_ bounds: CGRect, in size: CGSize, taken: [CGRect]) -> CGRect? {
        let origin = WidgetSpot.gridOrigin(size)
        let step = WidgetSpot.step
        let half = WidgetSpot.gutter / 2
        var best: CGRect?
        var bestDistance = Double.infinity
        var left = origin.x + half
        while left + bounds.width <= size.width - origin.x - half + 0.5 {
            var top = origin.y + half
            while top + bounds.height <= size.height - origin.y - half + 0.5 {
                let candidate = CGRect(x: left, y: top, width: bounds.width, height: bounds.height)
                let distance = (left - bounds.minX) * (left - bounds.minX) + (top - bounds.minY) * (top - bounds.minY)
                if distance < bestDistance, !taken.contains(where: { $0.intersects(candidate.insetBy(dx: 1, dy: 1)) }) {
                    best = candidate
                    bestDistance = distance
                }
                top += step
            }
            left += step
        }
        return best
    }

    static func box(_ spot: WidgetSpot, in size: CGSize) -> CGRect {
        let estimate = WidgetView.estimate(spot)
        let width = estimate.width * spot.size
        let height = estimate.height * spot.size
        let x = spot.x * size.width
        let left = spot.align == "trailing" ? x - width : spot.align == "center" ? x - width / 2 : x
        return CGRect(x: left, y: spot.y * size.height, width: width, height: height)
    }

    static func keepClear(_ avoid: CGRect, in size: CGSize) -> CGRect {
        guard !avoid.isNull else { return .null }
        return avoid
    }
}

// MARK: - 4. BOARD VIEW

/// What the editor lets a person do on a board. A preview passes none, so it draws widgets only.
struct WidgetBoardEditing {
    /// The widget being moved, named on the free tiles as "Place clock here".
    var movingLabel: String? = nil
    /// The kinds a free tile offers, in the shared action panel.
    var addSections: (_ slot: Int) -> [TranscriberActionSection] = { _ in [] }
    var onPlace: (_ slot: Int) -> Void = { _ in }
    var onSelect: (_ index: Int) -> Void = { _ in }
    /// A finished drag in whole cells across and down.
    var onDrop: (_ index: Int, _ columns: Int, _ rows: Int) -> Void = { _, _, _ in }
}

/// One screen's widgets drawn at the page's size, adapted from the page the board was laid out
/// on. Each tile takes its share of the view and draws its contents at the app's own type sizes,
/// so a board reads the same in Settings as in a full preview.
@MainActor
struct WidgetBoardView: View {
    let spots: [WidgetSpot]
    /// Stable per-widget ids from the edit session, so removing one keeps the views after it.
    var ids: [Int]? = nil
    var fromPage: CGSize? = nil
    /// The page the board lays out on before its boxes are fitted to the view. The editor passes a
    /// fixed page so every window size shows the same arrangement.
    var pageSize: CGSize? = nil
    var screen: WidgetScreen = .widgets
    @ObservedObject var data: WidgetData
    @ObservedObject var reminders: WidgetRemindersSource
    @ObservedObject var stats: WidgetSystemStats
    var style: WidgetStyle = WidgetStyle()
    var live: Bool = true
    var now: Date = Date()
    /// Puts every tile on the shared clock its kind needs, so a tile that shows no seconds does not
    /// redraw when a neighbour's second passes. Off, every tile draws `now`, as the editor does.
    var runsTileClocks = false
    var selected: Int? = nil
    /// The widget the keyboard is on while the board has the focus.
    var visited: Int? = nil
    var calendarAllowed = true
    var onReviewCalendar: (() -> Void)? = nil
    /// The way from a tile to its settings on the page. The editor is that place and passes none.
    var onEdit: (() -> Void)? = nil
    var editing: WidgetBoardEditing? = nil
    /// Draws today's agenda in the middle of Up next. The editor keeps that room as a placeholder.
    var showsAgenda = false
    /// Display-only reflow for a well too narrow for the page: the tiles in reading order,
    /// `columns` on a line, each at its column's width and its kind's height, so no tile shrinks
    /// below what its contents design for. No position drawn here is ever written back to the
    /// stored layout.
    var reflowColumns: Int? = nil
    var initialHover: Int?
    @State private var hovered: Int?
    @State private var hoveredSlot: Int?
    @GestureState private var dragging: (index: Int, delta: CGSize)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    struct Entry: Identifiable {
        let id: Int
        let index: Int
        let spot: WidgetSpot
    }

    /// The visible widgets paired with their stable ids and original positions.
    static func shownEntries(spots: [WidgetSpot], ids: [Int]?, screen: WidgetScreen) -> [Entry] {
        spots.indices.compactMap { index in
            let spot = spots[index]
            guard !WidgetEditSession.hidden(spot, on: screen) else { return nil }
            let id = ids.flatMap { $0.indices.contains(index) ? $0[index] : nil } ?? index
            return Entry(id: id, index: index, spot: spot)
        }
    }

    /// The widget an arrow key reaches from `index`: the closest one on that side, where a step
    /// sideways off the line counts double so the arrows keep to a row or a column. Nil at the edge.
    static func neighbour(of index: Int, columns: Int, rows: Int, spots: [WidgetSpot], screen: WidgetScreen, page: CGSize) -> Int? {
        guard spots.indices.contains(index) else { return nil }
        func centre(_ spot: WidgetSpot) -> CGPoint {
            let box = WidgetBoardLayout.box(spot, in: page)
            return CGPoint(x: box.midX, y: box.midY)
        }
        let from = centre(spots[index])
        return shownEntries(spots: spots, ids: nil, screen: screen).compactMap { entry -> (index: Int, distance: CGFloat)? in
            guard entry.index != index else { return nil }
            let to = centre(entry.spot)
            let along = (to.x - from.x) * CGFloat(columns) + (to.y - from.y) * CGFloat(rows)
            let aside = abs((to.x - from.x) * CGFloat(rows)) + abs((to.y - from.y) * CGFloat(columns))
            return along > 1 ? (entry.index, along + aside * 2) : nil
        }
        .min { $0.distance < $1.distance }?.index
    }

    /// The widget the keyboard starts on: the top left one.
    static func firstEntry(spots: [WidgetSpot], screen: WidgetScreen, page: CGSize) -> Int? {
        readingOrder(shownEntries(spots: spots, ids: nil, screen: screen), page: page).first?.index
    }

    /// The widgets line by line from the top left.
    static func readingOrder(_ entries: [Entry], page: CGSize) -> [Entry] {
        entries.sorted { a, b in
            let one = WidgetBoardLayout.box(a.spot, in: page), two = WidgetBoardLayout.box(b.spot, in: page)
            // Whole points, so every pair is ordered by the same measure.
            return one.minY.rounded() != two.minY.rounded() ? one.minY.rounded() < two.minY.rounded() : one.minX < two.minX
        }
    }

    /// The positions of `boxes` from the top left to the bottom right.
    static func lineOrder(_ boxes: [CGRect]) -> [Int] {
        boxes.indices.sorted { a, b in
            let one = boxes[a], two = boxes[b]
            return one.minY.rounded() != two.minY.rounded() ? one.minY.rounded() < two.minY.rounded() : one.minX < two.minX
        }
    }

    /// How a drag reads in whole cells of the grid.
    private static func cells(_ delta: CGSize, in size: CGSize) -> (columns: Int, rows: Int) {
        let cell = WidgetEditSession.cell(in: size)
        guard cell.width > 0, cell.height > 0 else { return (0, 0) }
        return (Int((delta.width / cell.width).rounded()), Int((delta.height / cell.height).rounded()))
    }

    var body: some View {
        GeometryReader { geometry in
            let available = geometry.size
            let page = pageSize ?? available
            let adapted = WidgetSpot.adapted(spots, from: fromPage, to: page)
            let shown = Self.shownEntries(spots: adapted, ids: ids, screen: screen)
            if let columns = reflowColumns {
                reflowed(available: available, page: page, shown: shown, columns: max(1, columns))
            } else {
                fittedBoard(available: available, page: page, shown: shown)
            }
        }
    }

    /// The board as the page lays it out, fitted to the view.
    private func fittedBoard(available: CGSize, page: CGSize, shown: [Entry]) -> some View {
        let fit = CGSize(width: page.width > 0 ? available.width / page.width : 1,
                         height: page.height > 0 ? available.height / page.height : 1)
        let reserved = WidgetEditSession.avoid(on: screen, in: page)
        let arranged = WidgetBoardLayout.arrange(shown.map(\.spot), in: page, avoid: reserved)
        let boxes = arranged.map { WidgetBoardLayout.box($0, in: page) }
        return ZStack(alignment: .topLeading) {
                if editing != nil, editing?.movingLabel != nil || dragging != nil {
                    WidgetGuides()
                        .padding(-WidgetEditorMetrics.wellInset)
                        .frame(width: available.width, height: available.height)
                }
                if !reserved.isNull {
                    let gap = WidgetSpot.gutter / 2
                    Group {
                        if showsAgenda {
                            place(WidgetAgendaCard(data: data, now: now, live: live, calendarAllowed: calendarAllowed,
                                                   onReviewCalendar: onReviewCalendar),
                                  in: reserved.insetBy(dx: gap, dy: gap), fit: fit)
                        } else {
                            place(WidgetAgendaReserve(data: data, now: now, calendarAllowed: calendarAllowed),
                                  in: reserved.insetBy(dx: gap, dy: gap), fit: fit)
                        }
                    }
                }
                if let editing {
                    let slots = WidgetEditSession.slots(on: screen, in: page)
                    let free = slots.indices.filter { slot in !boxes.contains { $0.intersects(slots[slot]) } }
                    ForEach(free, id: \.self) { slot in
                        place(freeTile(slot, isTarget: slot == (hoveredSlot ?? free.last), editing), in: slots[slot], fit: fit)
                    }
                }
                if let dragging, let position = shown.firstIndex(where: { $0.index == dragging.index }) {
                    let moved = Self.cells(dragging.delta, in: available)
                    let cell = WidgetEditSession.cell(in: page)
                    place(WidgetDashedTile(active: true) { EmptyView() },
                          in: boxes[position].offsetBy(dx: CGFloat(moved.columns) * cell.width, dy: CGFloat(moved.rows) * cell.height),
                          fit: fit)
                }
                // Line by line, so Tab and VoiceOver go through the tiles as the eye does.
                ForEach(Self.lineOrder(boxes).map { (position: $0, entry: shown[$0]) }, id: \.entry.id) { item in
                    tile(item.entry, spot: arranged[item.position], box: boxes[item.position], fit: fit, available: available)
                }
        }
        .frame(width: available.width, height: available.height, alignment: .topLeading)
    }

    /// The board reflowed in reading order for a well too narrow for the page. Each tile takes its
    /// column's width and its kind's height, so its contents draw at their own size instead of
    /// shrinking with the page, and the agenda reserve of Up next stands first at full width.
    /// Display only: no position drawn here is written back to the stored layout.
    private func reflowed(available: CGSize, page: CGSize, shown: [Entry], columns: Int) -> some View {
        let gap = WidgetEditorMetrics.tileGap
        let ordered = Self.readingOrder(shown, page: page)
        let fit = CGSize(width: 1, height: 1)
        // `fitted` outsets a box by half the grid gutter and takes the tile gap back off, so a
        // frame goes in inset by half their difference to come out at its own size and place.
        let boxInset = (CGFloat(WidgetSpot.gutter) - gap) / 2
        func box(_ frame: CGRect) -> CGRect { frame.insetBy(dx: boxInset, dy: boxInset) }
        var boxes: [CGRect] = []
        var y = gap / 2
        var agendaBox: CGRect?
        if !WidgetEditSession.avoid(on: screen, in: page).isNull {
            let frame = CGRect(x: gap / 2, y: y, width: max(0, available.width - gap),
                               height: WidgetsPageMetrics.tileMinHeight)
            agendaBox = box(frame)
            y += frame.height + gap
        }
        // A widget being moved has no free tile to go to here: the places drawn are not the board's.
        let free = editing == nil ? [] : Self.reflowSlots(shown: shown, screen: screen, page: page, columns: columns)
        var index = 0
        while index < ordered.count + free.count {
            let row = index..<min(ordered.count + free.count, index + columns)
            let height = row.filter { $0 < ordered.count }.map { WidgetsPage.tileHeight(ordered[$0].spot) }.max()
                ?? WidgetsPageMetrics.tileMinHeight
            for (offset, _) in row.enumerated() {
                let column = Self.reflowColumn(offset, of: columns, in: available.width)
                boxes.append(box(CGRect(x: column.x, y: y, width: column.width, height: height)))
            }
            y += height + gap
            index += columns
        }
        return ZStack(alignment: .topLeading) {
            if let agendaBox {
                place(WidgetAgendaReserve(data: data, now: now, calendarAllowed: calendarAllowed),
                      in: agendaBox, fit: fit)
            }
            // Reading order, so Tab and VoiceOver go through the tiles as the eye does.
            ForEach(Array(ordered.enumerated()), id: \.element.id) { position, entry in
                tile(entry, spot: entry.spot, box: boxes[position], fit: fit, available: available)
            }
            if let editing, editing.movingLabel == nil {
                ForEach(Array(free.enumerated()), id: \.element) { position, slot in
                    place(freeTile(slot, isTarget: false, editing), in: boxes[ordered.count + position], fit: fit)
                }
            }
        }
        .frame(width: available.width, height: available.height, alignment: .topLeading)
    }

    /// Where one column of a reflowed board stands across a board of the given width: a tile gap
    /// between two columns and half a gap at each edge, as the agenda reserve above them has.
    static func reflowColumn(_ column: Int, of columns: Int, in width: CGFloat) -> (x: CGFloat, width: CGFloat) {
        let gap = WidgetEditorMetrics.tileGap
        let each = max(0, (width - gap * CGFloat(columns)) / CGFloat(columns))
        return (gap / 2 + CGFloat(column) * (each + gap), each)
    }

    /// The free tiles a reflowed board offers: what closes its last line and one whole line more, as
    /// far as the page has free places.
    static func reflowSlots(shown: [Entry], screen: WidgetScreen, page: CGSize, columns: Int) -> [Int] {
        let reserved = WidgetEditSession.avoid(on: screen, in: page)
        let boxes = WidgetBoardLayout.arrange(shown.map(\.spot), in: page, avoid: reserved)
            .map { WidgetBoardLayout.box($0, in: page) }
        let slots = WidgetEditSession.slots(on: screen, in: page)
        let free = slots.indices.filter { slot in !boxes.contains { $0.intersects(slots[slot]) } }
        let line = max(1, columns)
        return Array(free.prefix((line - shown.count % line) % line + line))
    }

    /// A box of the page at its share of the view, with the same gap between tiles at any size.
    static func fitted(_ box: CGRect, _ fit: CGSize) -> CGRect {
        let cell = box.insetBy(dx: -WidgetSpot.gutter / 2, dy: -WidgetSpot.gutter / 2)
        let gap = WidgetEditorMetrics.tileGap / 2
        return CGRect(x: cell.minX * fit.width + gap, y: cell.minY * fit.height + gap,
                      width: max(0, cell.width * fit.width - gap * 2), height: max(0, cell.height * fit.height - gap * 2))
    }

    private func place<Content: View>(_ content: Content, in box: CGRect, fit: CGSize) -> some View {
        let frame = Self.fitted(box, fit)
        return content
            .frame(width: frame.width, height: frame.height)
            .offset(x: frame.minX, y: frame.minY)
    }

    private func tile(_ entry: Entry, spot: WidgetSpot, box: CGRect, fit: CGSize, available: CGSize) -> some View {
        let isSelected = selected == entry.index
        let isVisited = visited == entry.index && !isSelected
        let isPointed = editing != nil && (hovered ?? initialHover) == entry.index
        let translation = dragging.flatMap { $0.index == entry.index ? $0.delta : nil } ?? .zero
        let lifted = dragging?.index == entry.index
        let frame = Self.fitted(box, fit)
        return WidgetPageClockView(cadence: spot.pageClockCadence, fixedNow: runsTileClocks ? nil : now) { date in
            WidgetView(
                spot: spot,
                data: data,
                reminders: reminders,
                stats: stats,
                style: style.merged(spot.style),
                live: live,
                now: date,
                box: frame.size,
                highlighted: isSelected
            )
        }
        .environment(\.widgetTile, WidgetTileContext(calendarAllowed: calendarAllowed, onReviewCalendar: onReviewCalendar,
                                                     onEdit: editing == nil ? onEdit : nil,
                                                     showsGrip: isSelected || isPointed, isEditing: editing != nil))
        .overlay {
            if isSelected || isVisited {
                // The selected widget has a solid ring and the grip. The keyboard only passes by, so
                // its ring is dashed and carries nothing else.
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge + WidgetMetrics.ringGap)
                    .strokeBorder(TranscriberTheme.accentText,
                                  style: StrokeStyle(lineWidth: WidgetMetrics.selectionRing,
                                                     dash: isSelected ? [] : WidgetMetrics.keyboardDash))
                    .padding(-WidgetMetrics.ringGap)
                    .allowsHitTesting(false)
            }
        }
        // The tile's own ground takes the click that its controls give up while it is edited.
        .background { if editing != nil { Color.clear.contentShape(Rectangle()) } }
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { hovered = entry.index } else if hovered == entry.index { hovered = nil }
        }
        // On the page a tile is at work, so its controls get every click.
        .gesture(TapGesture().onEnded { editing?.onSelect(entry.index) }, including: editing == nil ? .subviews : .all)
        .simultaneousGesture(DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .updating($dragging) { value, state, _ in
                if editing != nil { state = (entry.index, value.translation) }
            }
            .onEnded { value in
                let moved = Self.cells(value.translation, in: available)
                editing?.onDrop(entry.index, moved.columns, moved.rows)
            }, including: editing == nil ? .subviews : .all)
        .transcriberElevation(lifted ? .drag : nil)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityActions {
            if let editing { Button("Select") { editing.onSelect(entry.index) } }
        }
        .offset(x: frame.minX + translation.width, y: frame.minY + translation.height)
        .animation(reduceMotion || lifted ? nil : .spring(duration: TranscriberTheme.MotionTokens.popIn), value: box)
        .zIndex(lifted ? 2 : isSelected || isVisited ? 1 : 0)
    }

    /// A free tile adds a widget, and while one is being moved it takes that widget instead. The
    /// tile under the pointer, or the last free one, is drawn as the target.
    @ViewBuilder private func freeTile(_ slot: Int, isTarget: Bool, _ editing: WidgetBoardEditing) -> some View {
        Group {
            if let label = editing.movingLabel {
                Button { editing.onPlace(slot) } label: {
                    WidgetDashedTile(active: isTarget) {
                        if isTarget {
                            WidgetTileHint(symbol: .caretDown, text: "Place \(label) here", stacked: true)
                        } else {
                            WidgetTileHint(symbol: .plus, text: "Add widget")
                        }
                    }
                }
                .buttonStyle(.transcriber(.quiet, shape: .rounded(), bordered: false, compresses: false))
                .accessibilityLabel("Place \(label) here")
            } else {
                WidgetDashedTile(active: hoveredSlot == slot) { WidgetTileHint(symbol: .plus, text: "Add widget") }
                    .contentShape(Rectangle())
                    .transcriberMenuButton(itemID: "widget-slot-\(slot)", title: "Add a widget",
                                           sections: editing.addSections(slot), help: "Add a widget here")
            }
        }
        .onHover { inside in
            if inside { hoveredSlot = slot } else if hoveredSlot == slot { hoveredSlot = nil }
        }
    }
}

/// The dashed outline of a tile that holds no widget: free, a target or kept for the agenda.
struct WidgetDashedTile<Content: View>: View {
    var active = false
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge)
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(shape.fill(TranscriberTheme.surfaceSelected.opacity(active ? TranscriberTheme.opacityMedium : 0)))
            .overlay {
                shape.strokeBorder(active ? TranscriberTheme.textPrimary : TranscriberTheme.borderStrong,
                                   style: StrokeStyle(lineWidth: TranscriberTheme.hairline, dash: WidgetEditorMetrics.dash))
            }
    }
}

/// The words in a dashed tile. A tile too narrow for them keeps the glyph alone.
struct WidgetTileHint: View {
    let symbol: TranscriberPhosphorName
    let text: String
    var stacked = false

    var body: some View {
        let layout = stacked ? AnyLayout(VStackLayout(spacing: TranscriberTheme.spacing8))
            : AnyLayout(HStackLayout(spacing: TranscriberTheme.spacing8))
        ViewThatFits(in: .horizontal) {
            layout {
                glyph
                Text(text).font(TranscriberTheme.caption()).lineLimit(1).fixedSize()
            }
            glyph
        }
        .foregroundStyle(TranscriberTheme.textSecondary)
        .padding(.horizontal, TranscriberTheme.spacing8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    private var glyph: some View {
        TranscriberIcon(symbol, size: TranscriberTheme.glyphSmall)
    }
}

/// The middle of the Up next screen, kept for the agenda, drawn as the next meeting it will show.
private struct WidgetAgendaReserve: View {
    @ObservedObject var data: WidgetData
    let now: Date
    let calendarAllowed: Bool

    var body: some View {
        let meeting = calendarAllowed ? data.nextUp(after: now) : nil
        WidgetDashedTile {
            VStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.videoCamera, size: TranscriberTheme.glyphLarge)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                Text(meeting?.title ?? "Up next agenda")
                    .font(TranscriberTheme.title3())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                if let meeting {
                    Text(WidgetDateFormatting.range(meeting.start, meeting.end))
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                Text("Reserved for your agenda")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            .multilineTextAlignment(.center)
            .padding(TranscriberTheme.spacing12)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 5. GALLERY

/// Sizes of the editor's own chrome: the board well, the side panel and its rows.
enum WidgetEditorMetrics {
    static var panelWidth: CGFloat { rem(292) }
    /// Below this the panel moves under the board instead of beside it: the panel, the gap and a well
    /// whose three tiles are 168 points wide.
    static var sideBySideWidth: CGFloat { rem(860) }
    /// The gap between two tiles as drawn. The well adds half of it, so the edge gap matches.
    static var tileGap: CGFloat { TranscriberTheme.spacing12 }
    static var wellInset: CGFloat { tileGap / 2 }
    /// Height for width of the board beside the panel and above it.
    static let sideAspect: CGFloat = 0.875
    static let stackedAspect: CGFloat = 0.6
    static var sideHeight: CGFloat { rem(620) }
    static var guideSpacing: CGFloat { rem(12) }
    static var panelInset: CGFloat { TranscriberTheme.spacing16 }
    static var rowIconTile: CGFloat { rem(32) }
    static var rowHeight: CGFloat { rem(52) }
    static var buttonHeight: CGFloat { rem(28) }
    /// What an empty board takes, so the gallery that fills it stays near.
    static var emptyHeight: CGFloat { rem(160) }
    /// The caption column of the inspector.
    static var captionWidth: CGFloat { rem(76) }
    /// What a caption beside its switch takes: the four looks of the clock, and any other row.
    /// Segments never shrink, so a narrower column would push its neighbour aside.
    static var looksRowWidth: CGFloat { rem(296) }
    static var optionRowWidth: CGFloat { rem(240) }
    /// The four looks alone. A column under this cannot stand beside another.
    static var looksWidth: CGFloat { rem(212) }
    /// The width and the height stepper on one line.
    static var steppersWidth: CGFloat { rem(288) }
    static var stepperButton: CGFloat { rem(28) }
    static var stepperValue: CGFloat { rem(24) }
    static var guideDot: CGFloat { rem(1.5) }
    static var guideColumns: Int { 6 }
    static var dash: [CGFloat] { [rem(4), rem(4)] }
}

/// How the compact inspector stands in the room it has. One answer holds for all its rows.
struct WidgetInspectorForm: Equatable {
    /// The choices stand over the size and the buttons instead of beside them.
    let isOneColumn: Bool
    let captionsAbove: Bool
    let steppersShareLine: Bool
    /// Four looks are too many for a narrow column, so Display takes a row over both columns.
    let displayStandsAlone: Bool

    /// `column` is one of two equal columns, and `looks` how many looks the widget offers.
    init(column: CGFloat, looks: Int) {
        isOneColumn = column < WidgetEditorMetrics.looksWidth
        let room = isOneColumn ? column * 2 + TranscriberTheme.spacing16 : column
        captionsAbove = room < (looks > 3 ? WidgetEditorMetrics.looksRowWidth : WidgetEditorMetrics.optionRowWidth)
        steppersShareLine = room >= WidgetEditorMetrics.steppersWidth
        displayStandsAlone = !isOneColumn && looks > 3 && column < WidgetEditorMetrics.optionRowWidth
    }
}

/// The gallery of widget kinds, one row each, in the side panel beside the board.
@MainActor
struct WidgetGalleryView: View {
    let screen: WidgetScreen
    let isFull: Bool
    let calendarAllowed: Bool
    let onReviewCalendar: (() -> Void)?
    var initialHover: WidgetSpot.Kind? = nil
    let onAdd: (WidgetSpot.Kind) -> Void
    @State private var hovered: WidgetSpot.Kind?

    private func needsCalendar(_ kind: WidgetSpot.Kind) -> Bool {
        !calendarAllowed && (kind == .calendar || kind == .upNext)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Add a widget")
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: TranscriberTheme.spacing8)
                Text("\(WidgetSpot.Kind.gallery.count) types")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            .padding(.bottom, TranscriberTheme.spacing8)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: WidgetEditorMetrics.panelWidth - WidgetEditorMetrics.panelInset * 2),
                                         spacing: TranscriberTheme.spacing24)], spacing: TranscriberTheme.spacing4) {
                ForEach(WidgetSpot.Kind.gallery, id: \.self) { kind in
                    row(kind)
                }
            }
            if isFull {
                Text("That is the most widgets a page can have.")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .padding(.top, TranscriberTheme.spacing4)
            }
        }
    }

    /// The whole row is one button: it adds its widget, or opens the calendar review it waits for.
    private func row(_ kind: WidgetSpot.Kind) -> some View {
        let review = needsCalendar(kind) ? onReviewCalendar : nil
        let pointed = (hovered ?? initialHover) == kind
        let dimmed = isFull && review == nil
        return Button {
            if let review { review() } else { onAdd(kind) }
        } label: {
            HStack(spacing: TranscriberTheme.spacing12) {
                TranscriberStoredIcon(symbol: kind.symbol, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(pointed && !dimmed ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    .frame(width: WidgetEditorMetrics.rowIconTile, height: WidgetEditorMetrics.rowIconTile)
                    .background(TranscriberTheme.surfaceSelected, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                if review != nil {
                    // The words of the tiles' button for the same step. The description takes the
                    // room the spacer would take, so its lines stand with the other rows.
                    WidgetGalleryText(kind: kind, blocked: needsCalendar(kind), dimmed: dimmed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Review access")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.accentText)
                        .fixedSize()
                } else {
                    WidgetGalleryText(kind: kind, blocked: needsCalendar(kind), dimmed: dimmed)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(pointed && !dimmed ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(maxWidth: .infinity, minHeight: WidgetEditorMetrics.rowHeight)
            .background(pointed && !dimmed ? TranscriberTheme.surfaceSelected : Color.clear,
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, size: .regular, shape: .rounded(TranscriberTheme.cornerMedium), bordered: false, compresses: false, disabledPlate: false))
        .disabled(dimmed)
        .onHover { inside in
            if inside { hovered = kind } else if hovered == kind { hovered = nil }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(review == nil ? "Add \(kind.label) widget" : "Review calendar access for \(kind.label)")
        .accessibilityAction { if let review { review() } else if !dimmed { onAdd(kind) } }
        .padding(.horizontal, -TranscriberTheme.spacing8)
    }
}

/// The name and the short description of one widget kind in the gallery. The description wraps to
/// as many lines as it needs, so it reads in full in the narrow side panel and at every zoom.
struct WidgetGalleryText: View {
    let kind: WidgetSpot.Kind
    var blocked = false
    /// A row of a full page, which cannot be added now.
    var dimmed = false

    static func summary(_ kind: WidgetSpot.Kind) -> String {
        switch kind {
        case .clock: return "Time, date or world clocks"
        case .calendar: return "Today's meetings"
        case .upNext: return "Meeting countdown"
        case .reminders: return "Your tasks"
        case .systemStats: return "Battery, CPU and memory"
        case .dictation: return "Recent dictations"
        case .weather: return "Your city's weather"
        case .music: return "Playback controls"
        case .bluetooth: return "Paired devices and output"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(kind.label)
                .font(TranscriberTheme.calloutMedium())
                .foregroundStyle(dimmed ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary)
                .lineLimit(1)
            Text(blocked ? "Calendar access is off" : Self.summary(kind))
                .font(TranscriberTheme.metadata())
                .foregroundStyle(dimmed ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 6. INSPECTOR

/// Text field in the shared field chrome, so the inspector edits stay native fields.
private struct WidgetField: View {
    let label: String
    @Binding var text: String
    var onSubmit: (() -> Void)? = nil
    @FocusState private var focused: Bool

    var body: some View {
        TextField("", text: $text)
            .textFieldStyle(.plain)
            .focused($focused)
            .transcriberField(label, value: text, isFocused: focused, accessibilityLabel: label)
            .font(TranscriberTheme.caption())
            .onSubmit { onSubmit?() }
    }
}

/// The inspector for the selected widget: look, per-kind options, card, alignment and resize.
@MainActor
private struct WidgetInspectorView: View {
    let spot: WidgetSpot
    let screen: WidgetScreen
    let city: Binding<String>
    let onLook: (String) -> Void
    let onLabel: (String) -> Void
    let onHours24: (Bool) -> Void
    let onZones: ([String]) -> Void
    let onTarget: (String?) -> Void
    let onMetric: (String, Bool) -> Void
    let onList: (String?) -> Void
    let lists: [String]
    let onCityCommit: () -> Void
    let weatherLookupAllowed: Bool
    let onWeatherConsent: (Bool) -> Void
    let onCard: (WidgetSpot.Card) -> Void
    let onAlign: (String) -> Void
    let onResize: (Int, Int) -> Void
    let onResetSize: () -> Void
    let onRemove: () -> Void
    var moving: Bool = false
    /// Two columns with the captions beside their controls, so the panel stays short under a
    /// stacked board.
    var compact = false
    /// Room for one of the two compact columns.
    var columnWidth: CGFloat = .infinity
    var onMove: () -> Void = {}
    var onClose: () -> Void = {}

    private var options: WidgetOptions { spot.options ?? WidgetOptions() }
    private var looks: [String] { WidgetEditSession.styles(spot.kind, on: screen) }

    var body: some View {
        if compact { compactBody } else { fullBody }
    }

    private var fullBody: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            HStack {
                heading
                Spacer(minLength: TranscriberTheme.spacing8)
                galleryButton(.quiet)
            }
            if looks.count > 1 { field("Display") { lookPicker(.compact) } }
            field("Card") { cardPicker }
            field("Text alignment") { alignPicker }
            kindOptions
            sizeRow
            moveButton(fills: true)
            status
            HStack {
                removeButton
                Spacer(minLength: TranscriberTheme.spacing8)
                doneButton
            }
        }
    }

    private var form: WidgetInspectorForm { WidgetInspectorForm(column: columnWidth, looks: looks.count) }

    private var compactBody: some View {
        let columns = form.isOneColumn
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: TranscriberTheme.spacing16))
        let steppers = form.steppersShareLine
            ? AnyLayout(HStackLayout(spacing: TranscriberTheme.spacing16))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing8))
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            heading
            if form.displayStandsAlone { field("Display") { lookPicker(.regular) } }
            columns {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    if looks.count > 1, !form.displayStandsAlone { row("Display") { lookPicker(.compact) } }
                    row("Card") { cardPicker }
                    row("Align") { alignPicker }
                    kindOptions
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    steppers { widthStepper; heightStepper }
                    HStack(spacing: TranscriberTheme.spacing8) { resetButton(.secondary); moveButton(fills: false) }
                    HStack(spacing: TranscriberTheme.spacing8) {
                        galleryButton(.secondary)
                        removeButton
                        Spacer(minLength: 0)
                        doneButton
                    }
                    status
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// The name the tile itself carries, so the board and its options name one widget once.
    private var heading: some View {
        Text(spot.tileName)
            .font(TranscriberTheme.headline())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    private func galleryButton(_ kind: TranscriberButtonStyle.Kind) -> some View {
        Button(action: onClose) { TranscriberButtonLabel("Gallery") }
            .buttonStyle(.transcriber(kind, size: .regular))
            .accessibilityLabel("Back to the gallery")
    }

    private func lookPicker(_ size: TranscriberSegmentedControl<String>.Size) -> some View {
        TranscriberSegmentedControl(
            options: looks,
            selection: Binding(get: { spot.look }, set: { onLook($0) }),
            accessibilityLabel: "Widget display",
            size: size,
            fillsWidth: true,
            title: { WidgetOptions.styleLabel($0) }
        )
    }

    /// Glass stays off reading surfaces, so the editor offers no card or a solid one and shows an
    /// older glass card as solid.
    private var cardPicker: some View {
        TranscriberSegmentedControl(
            options: [WidgetSpot.Card.none, .solid],
            selection: Binding(
                get: { spot.card == WidgetSpot.Card.none ? WidgetSpot.Card.none : .solid },
                set: { onCard($0) }
            ),
            accessibilityLabel: "Widget card",
            size: .compact,
            fillsWidth: true,
            title: { $0.label }
        )
    }

    private var alignPicker: some View {
        TranscriberSegmentedControl(
            options: ["leading", "center", "trailing"],
            selection: Binding(get: { spot.align }, set: { onAlign($0) }),
            accessibilityLabel: "Widget alignment",
            size: .compact,
            fillsWidth: true,
            title: { $0 == "leading" ? "Left" : $0 == "center" ? "Centre" : "Right" }
        )
    }

    private func moveButton(fills: Bool) -> some View {
        Button(action: onMove) {
            TranscriberButtonLabel(moving ? "Finish moving" : "Move widget")
                .frame(maxWidth: fills ? .infinity : nil)
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
    }

    private var status: some View {
        Text(moving ? "Arrows move · Return places · Esc cancels" : position)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var removeButton: some View {
        Button(action: onRemove) {
            TranscriberButtonLabel("Remove")
                .foregroundStyle(TranscriberTheme.destructiveText)
        }
        .buttonStyle(.transcriber(.quiet, size: .regular))
        .accessibilityLabel("Remove \(spot.tileName) widget")
    }

    private var doneButton: some View {
        Button(action: onClose) { TranscriberButtonLabel("Done") }
            .buttonStyle(.transcriber(.primary, size: .regular))
    }

    private func resetButton(_ kind: TranscriberButtonStyle.Kind) -> some View {
        Button(action: onResetSize) { TranscriberButtonLabel("Reset size") }
            .buttonStyle(.transcriber(kind, size: .regular))
            .disabled(!canResetSize)
    }

    /// Where the widget sits on the six by six grid and how many tiles it covers.
    private var position: String {
        let page = WidgetEditorModel.defaultPage
        let cell = WidgetEditSession.cell(in: page)
        let box = WidgetBoardLayout.box(spot, in: page)
        let last = WidgetEditorMetrics.guideColumns
        let column = min(last, max(1, Int(box.minX / cell.width) + 1))
        let row = min(last, max(1, Int(box.minY / cell.height) + 1))
        let size = WidgetEditSession.cells(spot, in: page)
        return "Column \(column), row \(row) · \(Self.tiles(size.width)) × \(Self.tiles(size.height)) tiles"
    }

    private static func tiles(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    /// False when the widget already has the two by two size every new widget starts with.
    private var canResetSize: Bool {
        let standard = WidgetEditSession.standardSize(spot, in: WidgetEditorModel.defaultPage)
        return WidgetView.estimate(standard) != WidgetView.estimate(spot)
    }

    @ViewBuilder private var kindOptions: some View {
        switch spot.kind {
        case .clock:
            if spot.look == "clock" || spot.look == "world" {
                if compact {
                    row("24-hour time") { hoursPicker }
                } else {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        Text("24-hour time")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .accessibilityHidden(true)
                        Spacer(minLength: 0)
                        hoursPicker
                    }
                }
            }
            if spot.look == "world" {
                row("Cities", alignment: .firstTextBaseline) {
                    WidgetZonesEditor(zones: options.zones ?? WidgetOptions.defaultZones, onChange: onZones)
                }
            }
        case .calendar:
            EmptyView()
        case .upNext:
            if spot.look == "countdown" {
                WidgetCountdownEditor(target: options.target.flatMap(WidgetOptions.date), captionAbove: captionAbove, onChange: onTarget)
                row("Label") {
                    WidgetField(label: "Countdown label", text: Binding(
                        get: { options.label ?? "" },
                        set: { onLabel($0) }
                    ))
                }
            }
        case .reminders:
            row("List") {
                WidgetMenuField(text: options.list ?? "All lists")
                    .transcriberMenuButton(itemID: "widget-reminders-list", title: "Reminders list",
                                           sections: WidgetReminderLists.sections(lists, selected: options.list, pick: onList),
                                           placeholder: "Search lists…", help: "Choose a reminders list")
                    .accessibilityLabel("Reminders list, \(options.list ?? "All lists")")
            }
        case .systemStats:
            row("Rows", alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    ForEach(WidgetOptions.allMetrics, id: \.self) { metric in
                        Toggle(WidgetOptions.metricLabel(metric), isOn: Binding(
                            get: { (options.metrics ?? ["battery"]).contains(metric) },
                            set: { onMetric(metric, $0) }
                        ))
                        .font(TranscriberTheme.caption())
                        .toggleStyle(.transcriberSwitch)
                    }
                }
            }
        case .dictation:
            EmptyView()
        case .weather:
            row("City") {
                WidgetField(label: "City for weather", text: city, onSubmit: onCityCommit)
            }
            row("Open-Meteo", alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    Toggle("Allow Open-Meteo lookup", isOn: Binding(
                        get: { weatherLookupAllowed },
                        set: { onWeatherConsent($0) }
                    ))
                    .font(TranscriberTheme.caption())
                    .toggleStyle(.transcriberSwitch)
                    Text("Sends the city you type to Open-Meteo (open-meteo.com) for the forecast. Off keeps the weather widget offline.")
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        case .music:
            row("Label") {
                WidgetField(label: "Music label", text: Binding(
                    get: { options.label ?? "" },
                    set: { onLabel($0) }
                ))
            }
        case .bluetooth:
            EmptyView()
        }
    }

    /// Until someone chooses, the clock follows the region, so the control shows that.
    private var hoursPicker: some View {
        TranscriberSegmentedControl(
            options: [false, true],
            selection: Binding(get: { options.hours24 ?? WidgetDateFormatting.regionUses24Hours }, set: { onHours24($0) }),
            accessibilityLabel: "24-hour time",
            size: .compact,
            title: { $0 ? "On" : "Off" }
        )
    }

    private var sizeRow: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack {
                Text("Size")
                    .font(TranscriberTheme.captionSemibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: TranscriberTheme.spacing8)
                resetButton(.quiet)
            }
            widthStepper
            heightStepper
        }
    }

    private var widthStepper: some View {
        stepper("Width", value: Self.tiles(WidgetEditSession.cells(spot, in: WidgetEditorModel.defaultPage).width)) { onResize($0, 0) }
    }

    private var heightStepper: some View {
        stepper("Height", value: Self.tiles(WidgetEditSession.cells(spot, in: WidgetEditorModel.defaultPage).height)) { onResize(0, $0) }
    }

    private func stepper(_ label: String, value: String, change: @escaping (Int) -> Void) -> some View {
        // On one shared line the label hugs its buttons, so the first stepper does not read as
        // the second one's. Stacked forms keep the spacer that sends the buttons to the edge.
        let sharesLine = compact && form.steppersShareLine
        return HStack(spacing: TranscriberTheme.spacing6) {
            Text(label)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
            if !sharesLine {
                Spacer(minLength: compact ? 0 : TranscriberTheme.spacing8)
            }
            stepButton("−", "Make \(label.lowercased()) smaller") { change(-1) }
            Text(value)
                .font(TranscriberTheme.captionMedium())
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textPrimary)
                .frame(minWidth: WidgetEditorMetrics.stepperValue)
                .accessibilityLabel("\(label) \(value) tiles")
            stepButton("+", "Make \(label.lowercased()) larger") { change(1) }
        }
        .fixedSize(horizontal: sharesLine, vertical: sharesLine)
    }

    private func stepButton(_ glyph: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(glyph)
                .font(TranscriberTheme.captionMedium())
                .frame(width: WidgetEditorMetrics.stepperButton, height: WidgetEditorMetrics.stepperButton)
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
        .accessibilityLabel(label)
    }

    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            Text(label)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
            content()
        }
    }

    /// Beside the board every caption stands above its control, as Display and Card do there.
    private var captionAbove: Bool { !compact || form.captionsAbove }

    /// A caption beside its control. The control names itself, so the caption is only for the eye.
    private func row<Content: View>(_ label: String, alignment: VerticalAlignment = .center,
                                    @ViewBuilder content: () -> Content) -> some View {
        WidgetCaptionRow(label: label, above: captionAbove, alignment: alignment, content: content)
    }
}

/// The choices of the reminders widget.
@MainActor
enum WidgetReminderLists {
    /// All lists first, then the lists there are, and a chosen one that is gone for now.
    static func sections(_ lists: [String], selected: String?, pick: @escaping (String?) -> Void) -> [TranscriberActionSection] {
        let names = lists + [selected].compactMap { $0 }.filter { !lists.contains($0) }
        var actions = [TranscriberAction(id: "widget-list-all", title: "All lists", symbol: "tray.full",
                                         mark: selected == nil ? .on : .off) { pick(nil) }]
        actions += names.map { name in
            TranscriberAction(id: "widget-list-\(name)", title: name, symbol: "checklist",
                              mark: selected == name ? .on : .off) { pick(name) }
        }
        return [TranscriberActionSection(id: "widget-lists", title: "Lists", actions: actions, kind: .radio)]
    }
}

/// A caption in one column beside its control, or above it where the column is narrow.
private struct WidgetCaptionRow<Content: View>: View {
    let label: String
    let above: Bool
    var alignment: VerticalAlignment = .center
    @ViewBuilder let content: Content

    var body: some View {
        if above {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                caption
                content
            }
        } else {
            HStack(alignment: alignment, spacing: TranscriberTheme.spacing8) {
                caption.frame(minWidth: WidgetEditorMetrics.captionWidth, alignment: .leading)
                content
                Spacer(minLength: 0)
            }
        }
    }

    private var caption: some View {
        Text(label)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .accessibilityHidden(true)
    }
}

/// The face of a menu in the inspector: what is chosen, and the caret of a field.
private struct WidgetMenuField: View {
    let text: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
        HStack(spacing: TranscriberTheme.spacing6) {
            Text(text)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: TranscriberTheme.spacing4)
            TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, TranscriberTheme.spacing10)
        .frame(maxWidth: .infinity, minHeight: WidgetEditorMetrics.buttonHeight)
        .background(TranscriberTheme.surfacePrimary, in: shape)
        .overlay(shape.strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline))
        .contentShape(Rectangle())
    }
}

/// What the countdown runs to: the next meeting, or a day and time chosen here.
private struct WidgetCountdownEditor: View {
    let target: Date?
    let captionAbove: Bool
    let onChange: (String?) -> Void

    var body: some View {
        WidgetCaptionRow(label: "Count to", above: captionAbove) {
            TranscriberSegmentedControl(
                options: [false, true],
                selection: Binding(get: { target != nil }, set: { onChange($0 ? WidgetOptions.target(target ?? Self.start()) : nil) }),
                accessibilityLabel: "Count down to",
                size: .compact,
                fillsWidth: true,
                title: { $0 ? "A date" : "Next meeting" }
            )
        }
        if let target {
            WidgetCaptionRow(label: "Date", above: captionAbove) {
                TranscriberDateField(
                    itemID: "widget-countdown-date", label: "Countdown date",
                    selection: Binding(get: { target }, set: {
                        onChange(WidgetOptions.target(CalendarTimeEntry.date(on: $0, keepingTimeOf: target)))
                    }),
                    fillsWidth: true,
                    display: .shortWeekday
                )
            }
            WidgetCaptionRow(label: "Time", above: captionAbove) {
                CalendarTimeField(label: "Countdown time",
                                  date: Binding(get: { target }, set: { onChange(WidgetOptions.target($0)) }),
                                  typed: .constant(nil))
            }
        }
    }

    /// Tomorrow at nine, a start that is always ahead.
    static func start(_ now: Date = Date(), calendar: Calendar = .current) -> Date {
        CalendarTimeEntry.date(calendar.date(byAdding: .day, value: 1, to: now) ?? now, at: (9, 0), calendar: calendar)
    }
}

/// The world clocks, one row a city, with Add city as a panel to search in.
struct WidgetZonesEditor: View {
    static let most = 4
    let zones: [String]
    let onChange: ([String]) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            ForEach(zones, id: \.self) { zone in
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text(WidgetClockView.city(zone))
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Button { onChange(zones.filter { $0 != zone }) } label: {
                        TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .frame(width: WidgetEditorMetrics.stepperButton, height: WidgetEditorMetrics.stepperButton)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.transcriberIcon(size: .compact, tone: .quiet))
                    // Without a city the tile would fall back to its first two.
                    .disabled(zones.count == 1)
                    .help("Remove")
                    .accessibilityLabel("Remove \(WidgetClockView.city(zone))")
                }
                .frame(minHeight: WidgetEditorMetrics.buttonHeight)
            }
            if zones.count < Self.most {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall).accessibilityHidden(true)
                    Text("Add city").font(TranscriberTheme.captionMedium())
                }
                .foregroundStyle(TranscriberTheme.textPrimary)
                .padding(.horizontal, TranscriberTheme.spacing10)
                .frame(height: WidgetEditorMetrics.buttonHeight)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline))
                .contentShape(Rectangle())
                .transcriberMenuButton(itemID: "widget-add-city", title: "Add city",
                                       sections: Self.sections(without: zones) { onChange(zones + [$0]) },
                                       placeholder: "Search cities…", queryLabel: "Search for a city",
                                       emptyMessage: "No city with that name", help: "Add a city")
                .fixedSize()
            }
        }
    }

    /// Every city macOS knows, by name, with its part of the world as the second word to search.
    static func sections(without chosen: [String], pick: @escaping (String) -> Void) -> [TranscriberActionSection] {
        let cities = TimeZone.knownTimeZoneIdentifiers
            .filter { $0.contains("/") && !chosen.contains($0) }
            .map { (id: $0, title: title($0)) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        return [TranscriberActionSection(id: "widget-cities", actions: cities.map { city in
            TranscriberAction(id: "widget-city-\(city.id)", title: city.title, symbol: "globe") { pick(city.id) }
        })]
    }

    static func title(_ identifier: String) -> String {
        let region = identifier.split(separator: "/").first.map { $0.replacingOccurrences(of: "_", with: " ") } ?? ""
        return "\(WidgetClockView.city(identifier)), \(region)"
    }
}

// MARK: - 7. EDITOR MODEL

/// Retains the store, session and data sources of the settings section across view updates.
@MainActor
final class WidgetEditorModel: ObservableObject {
    static let defaultPage = CGSize(width: 1440, height: 900)

    let store: MyWidgets
    let session: WidgetEditSession
    let data: WidgetData
    let reminders: WidgetRemindersSource
    let stats: WidgetSystemStats
    let now: Date?

    init(
        defaults: UserDefaults = .standard,
        data: WidgetData? = nil,
        reminders: WidgetRemindersSource? = nil,
        stats: WidgetSystemStats? = nil,
        now: Date? = nil,
        screen: WidgetScreen = .widgets
    ) {
        // The page and the editor share one store, so a change on either side shows on both.
        let store = defaults === UserDefaults.standard ? MyWidgets.shared : MyWidgets(defaults: defaults)
        let resolvedData = data ?? WidgetData.shared
        if data == nil {
            MusicControl.installWidgetHooks(on: resolvedData)
        }
        self.store = store
        self.session = WidgetEditSession(store: store, screen: screen)
        self.data = resolvedData
        self.reminders = reminders ?? WidgetRemindersSource.shared
        self.stats = stats ?? WidgetSystemStats.shared
        self.now = now
    }

    init(
        store: MyWidgets,
        data: WidgetData,
        reminders: WidgetRemindersSource? = nil,
        stats: WidgetSystemStats? = nil,
        now: Date? = nil
    ) {
        self.store = store
        self.session = WidgetEditSession(store: store)
        self.data = data
        self.reminders = reminders ?? WidgetRemindersSource.shared
        self.stats = stats ?? WidgetSystemStats.shared
        self.now = now
    }

    /// A fresh sample model for previews, renders and tests.
    static func sample(defaults: UserDefaults, now: Date = Date()) -> WidgetEditorModel {
        let data = WidgetData()
        data.useSamples(now: now)
        let reminders = WidgetRemindersSource(access: .allowed)
        reminders.items = WidgetRemindersSource.samples(now: now)
        return WidgetEditorModel(defaults: defaults, data: data, reminders: reminders, stats: WidgetSystemStats(), now: now)
    }
}

// MARK: - 8. EDITOR VIEW

/// The Widgets section of the Appearance pane: the screen picker, the board preview, the gallery
/// and the inspector for the selected widget.
@MainActor
struct WidgetEditorView: View {
    @ObservedObject var session: WidgetEditSession
    @ObservedObject private var store: MyWidgets
    @ObservedObject var data: WidgetData
    @ObservedObject var reminders: WidgetRemindersSource
    @ObservedObject var stats: WidgetSystemStats
    let events: [UnifiedCalendarEvent]
    var live: Bool
    var now: Date
    var calendarAllowed: Bool
    var onReviewCalendar: (() -> Void)?
    /// Opens with the selected widget already in Move, for the reference renders.
    var startsMoving = false
    var loading: Bool
    var initialHover: Int?
    /// Draws the keyboard on this widget, for the reference renders.
    var initialVisit: Int?
    /// Steps the selected widget on appear, for a reference render that opens on a refused move.
    /// The warning line is then the one the real flow builds from the tile's name.
    var initialRefusedStep: (columns: Int, rows: Int)?
    var revealInspector: () -> Void
    /// Shows the page the board stands on. Nil where there is no page to go to.
    var onOpenPage: ((WidgetScreen) -> Void)?
    @AppStorage(WidgetData.cityKey) private var city = ""
    @AppStorage(WidgetData.weatherConsentKey) private var weatherLookupAllowed = false
    @State private var width: CGFloat = 0
    @State private var moveOrigin: (x: Double, y: Double)?
    @State private var conflict: String?
    @State private var visited: Int?
    @FocusState private var boardFocused: Bool

    init(
        session: WidgetEditSession,
        data: WidgetData? = nil,
        reminders: WidgetRemindersSource? = nil,
        stats: WidgetSystemStats? = nil,
        events: [UnifiedCalendarEvent] = [],
        live: Bool? = nil,
        now: Date? = nil,
        calendarAllowed: Bool = true,
        onReviewCalendar: (() -> Void)? = nil,
        startsMoving: Bool = false,
        loading: Bool = false,
        initialHover: Int? = nil,
        initialConflict: String? = nil,
        initialVisit: Int? = nil,
        initialRefusedStep: (columns: Int, rows: Int)? = nil,
        revealInspector: @escaping () -> Void = {},
        onOpenPage: ((WidgetScreen) -> Void)? = nil
    ) {
        let resolvedData = data ?? WidgetData.shared
        _session = ObservedObject(wrappedValue: session)
        _store = ObservedObject(wrappedValue: session.store)
        _data = ObservedObject(wrappedValue: resolvedData)
        _reminders = ObservedObject(wrappedValue: reminders ?? WidgetRemindersSource.shared)
        _stats = ObservedObject(wrappedValue: stats ?? WidgetSystemStats.shared)
        self.events = events
        self.live = live ?? !resolvedData.usingSamples
        self.now = now ?? Date()
        self.calendarAllowed = calendarAllowed
        self.onReviewCalendar = onReviewCalendar
        self.startsMoving = startsMoving
        self.revealInspector = revealInspector
        self.onOpenPage = onOpenPage
        self.loading = loading
        self.initialHover = initialHover
        self.initialVisit = initialVisit
        self.initialRefusedStep = initialRefusedStep
        _conflict = State(initialValue: initialConflict)
    }

    private var moving: Bool { moveOrigin != nil }
    private var sideBySide: Bool { width >= WidgetEditorMetrics.sideBySideWidth }

    /// The tile columns the stacked well keeps at their design width, from its width in u: three
    /// above the page's tile breakpoint, two from the one-column breakpoint, one below. A well
    /// narrower than three columns reflows the board in reading order instead of shrinking every
    /// tile below its design box. Nil keeps the board as the page laid it out.
    private var reflowColumns: Int? {
        guard !sideBySide, width > 0 else { return nil }
        let well = max(0, width - WidgetEditorMetrics.wellInset * 2) / TranscriberTheme.zoom.factor
        guard well > 0, well <= TranscriberPageGrid.widgetTilesBreakpoint else { return nil }
        return well >= WidgetsPageMetrics.oneColumnBreakpoint ? 2 : 1
    }

    /// The board takes the width left beside or above the panel and a height that keeps its tiles
    /// readable there, sized from the measured width so a tall gallery never squeezes it.
    private var boardSize: CGSize {
        let beside = sideBySide
        let column = beside ? width - WidgetEditorMetrics.panelWidth - TranscriberTheme.spacing16 : width
        let inner = max(0, column - WidgetEditorMetrics.wellInset * 2)
        if beside { return CGSize(width: inner, height: min(WidgetEditorMetrics.sideHeight, inner * WidgetEditorMetrics.sideAspect)) }
        if let columns = reflowColumns {
            // The reflowed board takes the height its rows need, so no tile is squeezed to fit.
            return CGSize(width: inner, height: reflowHeight(columns: columns))
        }
        return CGSize(width: inner, height: inner * WidgetEditorMetrics.stackedAspect)
    }

    /// The height the reflowed board needs: its rows in reading order, each as high as the tallest
    /// tile in it, with the agenda reserve of Up next first.
    private func reflowHeight(columns: Int) -> CGFloat {
        let page = WidgetEditorModel.defaultPage
        let shown = WidgetBoardView.shownEntries(spots: session.widgets, ids: session.ids, screen: session.screen)
        let ordered = WidgetBoardView.readingOrder(shown, page: page)
        let gap = WidgetEditorMetrics.tileGap
        var height: CGFloat = 0
        if !WidgetEditSession.avoid(on: session.screen, in: page).isNull {
            height += WidgetsPageMetrics.tileMinHeight + gap
        }
        let free = WidgetBoardView.reflowSlots(shown: shown, screen: session.screen, page: page, columns: columns)
        height += Self.reflowRowHeights(tiles: ordered.map { WidgetsPage.tileHeight($0.spot) }, free: free.count, columns: columns)
            .reduce(0) { $0 + $1 + gap }
        return max(WidgetsPageMetrics.boardMinHeight, height)
    }

    /// The height of each reflowed line: its tallest tile, or the least tile height for a line of
    /// free tiles alone, which stands past the last widget.
    static func reflowRowHeights(tiles: [CGFloat], free: Int, columns: Int) -> [CGFloat] {
        stride(from: 0, to: tiles.count + free, by: max(1, columns)).map { start in
            tiles.dropFirst(start).prefix(max(1, columns)).max() ?? WidgetsPageMetrics.tileMinHeight
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            controls
            if store.isUnreadable {
                WidgetsUnreadableNotice(store: store)
            } else if sideBySide {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    HStack(alignment: .top, spacing: TranscriberTheme.spacing16) {
                        well
                        panel
                            .frame(width: WidgetEditorMetrics.panelWidth)
                    }
                    if !showsEmpty {
                        boardHint
                            .frame(width: boardSize.width + WidgetEditorMetrics.wellInset * 2, alignment: .leading)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                boardColumn
                panel.id("widget-inspector")
            }
            Text(Self.footnote(for: session.widgets))
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        // The board has a fixed width worked out from the measured one, so the measure is the
        // width offered here, never the width the board already took. A narrowed window then narrows it.
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .background {
            GeometryReader { geometry in
                Color.clear
                    .onAppear { width = geometry.size.width }
                    .onChange(of: geometry.size.width) { _, next in width = next }
            }
        }
        .onAppear {
            session.fit(to: WidgetEditorModel.defaultPage)
            syncEvents()
            if startsMoving, let spot = session.selectedSpot { moveOrigin = (spot.x, spot.y) }
            if conflict == nil, let initialRefusedStep, let index = session.selected, let spot = session.selectedSpot {
                placeTile(index, spot, initialRefusedStep.columns, initialRefusedStep.rows)
            }
        }
        .onChange(of: events) { _, _ in syncEvents() }
        .onChange(of: session.selected) { _, selection in
            endMove(keep: true)
            if let selection { visited = selection }
            if selection != nil && !sideBySide { revealInspector() }
        }
        .onChange(of: session.screen) { _, _ in
            settle()
            visited = nil
        }
        .onChange(of: boardFocused) { _, focused in if focused { startVisit() } }
    }

    /// The line under the board. Its second sentence names only a need that a widget on the board has.
    static func footnote(for widgets: [WidgetSpot]) -> String {
        let shown = "Shown on the Widgets page. Widgets stay on this Mac."
        if widgets.contains(where: { $0.kind == .weather }) {
            return shown + " Weather stays offline until you allow Open-Meteo to receive the city you type."
        }
        if widgets.contains(where: { $0.kind == .calendar || $0.kind == .upNext }) {
            return shown + " Calendar widgets need calendar access or a connected account."
        }
        return shown
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Text("Widgets")
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: TranscriberTheme.spacing8)
                control("Undo") { settle(); session.undo(); session.save() }
                    .disabled(!session.canUndo)
                if session.canRedo {
                    control("Redo") { settle(); session.redo(); session.save() }
                }
                if let onOpenPage {
                    control("Open \(session.screen.label)") {
                        settle()
                        onOpenPage(session.screen)
                    }
                }
            }
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberSegmentedControl(
                    options: WidgetScreen.allCases,
                    selection: Binding(get: { session.screen }, set: { session.screen = $0 }),
                    accessibilityLabel: "Widget screen",
                    size: .control(.regular),
                    title: { $0.label }
                )
                Spacer(minLength: TranscriberTheme.spacing8)
                Text("Saved on this Mac")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
    }

    private func control(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { TranscriberButtonLabel(title) }
            .buttonStyle(.transcriber(.secondary, size: .regular))
    }

    @ViewBuilder private var well: some View {
        if showsEmpty { emptyWell } else { board }
    }

    /// The line under the well. Beside the panel it stands under the whole row, so the well and
    /// the panel end together and the line takes only the well's width.
    private var boardHint: some View {
        Text(conflict ?? hint)
            .font(TranscriberTheme.caption())
            .foregroundStyle(conflict == nil ? TranscriberTheme.textSecondary : TranscriberTheme.warningText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var boardColumn: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            well
            if !showsEmpty { boardHint }
        }
        .frame(maxWidth: .infinity, maxHeight: sideBySide ? .infinity : nil, alignment: .topLeading)
    }

    /// Beside the panel the message stands in the middle of a well as high as the panel. Above the
    /// gallery it stays low, so the list that fills the board is in sight.
    @ViewBuilder private var emptyWell: some View {
        if sideBySide {
            let shape = RoundedRectangle(cornerRadius: wellRadius)
            emptyState
                .frame(maxWidth: .infinity, minHeight: boardSize.height + WidgetEditorMetrics.wellInset * 2, maxHeight: .infinity)
                .background(TranscriberTheme.backgroundDeep, in: shape)
                .overlay(shape.strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline))
        } else {
            emptyState
        }
    }

    /// During a move the status line of the inspector names the keys, so the well does not say
    /// them a second time in other words.
    private var hint: String {
        if !moving, boardFocused || initialVisit != nil { return "Arrow keys go from widget to widget. Return opens its options." }
        return "Drag to arrange, or select a widget and choose Move widget."
    }

    /// The Widgets board opens with one invitation. Up next always shows its agenda and tiles.
    private var showsEmpty: Bool { session.widgets.isEmpty && session.screen == .widgets && !loading }

    private var panel: some View {
        TranscriberCard(style: .raised, inset: WidgetEditorMetrics.panelInset) {
            panelContent
                .frame(maxWidth: .infinity, maxHeight: sideBySide ? .infinity : nil, alignment: .topLeading)
        }
    }

    private var panelContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let index = session.selected, let spot = session.selectedSpot {
                inspector(index: index, spot: spot)
            } else {
                WidgetGalleryView(
                    screen: session.screen,
                    isFull: session.isFull,
                    calendarAllowed: calendarAllowed,
                    onReviewCalendar: onReviewCalendar,
                    initialHover: initialHover.flatMap { session.widgets.indices.contains($0) ? session.widgets[$0].kind : nil }
                ) { kind in add(kind) }
            }
        }
    }

    private var board: some View {
        WidgetBoardView(
            spots: session.widgets,
            ids: session.ids,
            fromPage: session.page(for: session.screen),
            pageSize: WidgetEditorModel.defaultPage,
            screen: session.screen,
            data: data,
            reminders: reminders,
            stats: stats,
            style: session.style,
            live: live,
            now: now,
            selected: session.selected,
            visited: boardFocused && !moving ? visited : initialVisit,
            calendarAllowed: calendarAllowed,
            onReviewCalendar: onReviewCalendar,
            editing: editing,
            reflowColumns: reflowColumns,
            initialHover: initialHover
        )
        .allowsHitTesting(!loading)
        .frame(width: boardSize.width, height: boardSize.height)
        .padding(WidgetEditorMetrics.wellInset)
        .overlay {
            if loading || width == 0 { loadingTiles }
        }
        // Beside the panel the well takes the height a taller inspector gives the column, so both
        // end on one line. The tiles and their loading stand-ins stay at the top.
        .frame(minHeight: sideBySide ? boardSize.height + WidgetEditorMetrics.wellInset * 2 : nil,
               maxHeight: sideBySide ? .infinity : nil, alignment: .top)
        .background {
            RoundedRectangle(cornerRadius: wellRadius)
                .fill(TranscriberTheme.backgroundDeep)
        }
        .overlay {
            RoundedRectangle(cornerRadius: wellRadius)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: wellRadius))
        .background { moveKeys }
    }

    private var wellRadius: CGFloat { TranscriberTheme.cornerLarge + WidgetEditorMetrics.wellInset / 2 }

    private var editing: WidgetBoardEditing {
        WidgetBoardEditing(
            movingLabel: moving ? session.selectedSpot?.tileName.lowercased() : nil,
            addSections: addSections,
            onPlace: placeInSlot,
            onSelect: { index in
                settle()
                session.selected = index
            },
            onDrop: dropTile
        )
    }

    /// The kinds a free tile offers. A kind waiting for calendar access is reviewed from the
    /// gallery, so it is listed here without being offered.
    private func addSections(_ slot: Int) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "widget-kinds", actions: WidgetSpot.Kind.gallery.map { kind in
            TranscriberAction(id: "add-\(kind.rawValue)", title: kind.label, symbol: kind.symbol,
                              isEnabled: calendarAllowed || (kind != .calendar && kind != .upNext)) {
                add(kind, slot: slot)
            }
        })]
    }

    /// Adds a widget, or says why nothing appeared when larger widgets leave no room for one.
    private func add(_ kind: WidgetSpot.Kind, slot: Int? = nil) {
        leaveKeyboard()
        conflict = session.add(kind, slot: slot) ? nil
            : "There is no room for the \(kind.label.lowercased()) widget. Make a widget smaller or remove one."
        session.save()
    }

    /// A full board has no free tile, so its placeholders offer none either.
    private var loadingTiles: some View {
        WidgetLoadingGrid(showsAdd: !session.isFull)
            .padding(WidgetEditorMetrics.tileGap)
            .background(TranscriberTheme.backgroundDeep)
    }

    private func dropTile(_ index: Int, _ columns: Int, _ rows: Int) {
        guard session.widgets.indices.contains(index) else { return }
        leaveKeyboard()
        endMove(keep: true)
        session.selected = index
        placeTile(index, session.widgets[index], columns, rows)
        session.save()
    }

    /// Puts the moving widget in a free tile and ends the move. A widget larger than the tile may
    /// still not fit there, and then the reason shows and the move goes on.
    private func placeInSlot(_ slot: Int) {
        let page = WidgetEditorModel.defaultPage
        let slots = WidgetEditSession.slots(on: session.screen, in: page)
        guard let index = session.selected, let spot = session.selectedSpot, slots.indices.contains(slot) else { return }
        let next = WidgetEditSession.moved(spot, to: slots[slot].origin, in: page)
        conflict = refusal(next, at: index)
        guard conflict == nil else { return }
        session.place(index, x: next.x, y: next.y)
        leaveKeyboard()
        endMove(keep: true)
    }

    private var takesKeys: Bool { !loading && !showsEmpty && !session.widgets.isEmpty }

    /// Takes the board's keys from a layer behind it, so the focus it holds never reaches the
    /// buttons inside the widgets and lights their focus rings. Tab arrives here, the arrows go
    /// from widget to widget and Return opens the inspector. During a move they step the widget.
    private var moveKeys: some View {
        Color.clear
            .focusable(takesKeys)
            .focused($boardFocused)
            .focusEffectDisabled()
            .onKeyPress(.leftArrow) { step(-1, 0) }
            .onKeyPress(.rightArrow) { step(1, 0) }
            .onKeyPress(.upArrow) { step(0, -1) }
            .onKeyPress(.downArrow) { step(0, 1) }
            .onKeyPress(.return) { finishMove(keep: true) }
            .onKeyPress(.escape) { finishMove(keep: false) }
            .accessibilityHidden(true)
    }

    private var emptyState: some View {
        TranscriberEmptyState(symbol: "square.grid.2x2", title: "Add your first widget",
                              detail: "Choose a widget to place it on this screen.") {
            Button {
                add(.clock)
            } label: {
                TranscriberButtonLabel("Add clock")
            }
            .buttonStyle(.transcriber(.primary, size: .regular))
        }
        .frame(minHeight: WidgetEditorMetrics.emptyHeight)
    }

    // MARK: Move

    private func toggleMove(_ index: Int, _ spot: WidgetSpot) {
        if moving {
            leaveKeyboard()
            endMove(keep: true)
        } else {
            conflict = nil
            moveOrigin = (spot.x, spot.y)
            boardFocused = true
        }
    }

    /// A click took over, so the board gives up the keys a move had asked for and the ring that
    /// follows them goes too. Return and Escape keep both, since the person is still on the keyboard.
    private func leaveKeyboard() { boardFocused = false }

    /// A click in the inspector changed the widget. A move goes on taking the arrows meanwhile.
    private func inspectorTookOver() {
        conflict = nil
        if !moving { leaveKeyboard() }
    }

    private func finishMove(keep: Bool) -> KeyPress.Result {
        if moving {
            endMove(keep: keep)
            return .handled
        }
        guard keep, takesKeys, let visited, session.widgets.indices.contains(visited) else { return .ignored }
        conflict = nil
        session.selected = visited
        return .handled
    }

    private func startVisit() {
        if let selected = session.selected {
            visited = selected
        } else if visited.map({ session.widgets.indices.contains($0) }) != true {
            visited = WidgetBoardView.firstEntry(spots: session.widgets, screen: session.screen, page: WidgetEditorModel.defaultPage)
        }
    }

    /// Ends any move and drops the last warning, before something else happens on the board. A
    /// refused drag has no move to end, and its warning would otherwise outlive what it was about.
    private func settle() {
        leaveKeyboard()
        endMove(keep: true)
        conflict = nil
    }

    /// Ends a move: Return keeps the last legal spot, Escape puts the widget back where it began.
    private func endMove(keep: Bool) {
        guard let origin = moveOrigin else { return }
        if !keep, let index = session.selected {
            session.place(index, x: origin.x, y: origin.y)
        }
        moveOrigin = nil
        conflict = nil
        session.save()
    }

    /// Steps the selected widget one cell of the six by six grid. A step onto another widget is
    /// refused and explained, so the widget keeps its last legal position.
    private func step(_ columns: Int, _ rows: Int) -> KeyPress.Result {
        guard moving else {
            guard takesKeys else { return .ignored }
            guard let from = visited, session.widgets.indices.contains(from) else {
                visited = nil
                startVisit()
                return .handled
            }
            if let next = WidgetBoardView.neighbour(of: from, columns: columns, rows: rows, spots: session.widgets,
                                                                        screen: session.screen, page: WidgetEditorModel.defaultPage) {
                visited = next
            }
            return .handled
        }
        guard let index = session.selected, let spot = session.selectedSpot else { return .ignored }
        placeTile(index, spot, columns, rows)
        return .handled
    }

    private func placeTile(_ index: Int, _ spot: WidgetSpot, _ columns: Int, _ rows: Int) {
        let cell = 1 / Double(WidgetEditorMetrics.guideColumns)
        var next = spot
        next.x = min(1, max(0, spot.x + Double(columns) * cell))
        next.y = min(1, max(0, spot.y + Double(rows) * cell))
        guard next.x != spot.x || next.y != spot.y else { return }
        conflict = refusal(next, at: index)
        if conflict == nil { session.place(index, x: next.x, y: next.y) }
    }

    private func resize(_ index: Int, _ spot: WidgetSpot, _ widthSteps: Int, _ heightSteps: Int) {
        inspectorTookOver()
        let next = WidgetEditSession.resized(spot, widthSteps: widthSteps, heightSteps: heightSteps, in: WidgetEditorModel.defaultPage)
        conflict = refusal(next, at: index)
        guard conflict == nil else { return }
        session.resize(index, widthSteps: widthSteps, heightSteps: heightSteps)
        session.save()
    }

    /// Why a widget may not take a spot or a size, or nil when it may.
    private func refusal(_ next: WidgetSpot, at index: Int) -> String? {
        let page = WidgetEditorModel.defaultPage
        let bounds = WidgetBoardLayout.box(next, in: page)
        let name = next.tileName
        // Positions are stored as fractions, so a widget on the edge may round just past it.
        guard CGRect(origin: .zero, size: page).insetBy(dx: -0.5, dy: -0.5).contains(bounds) else {
            return "The board ends there. \(name) stays where it was."
        }
        if bounds.insetBy(dx: 1, dy: 1).intersects(WidgetEditSession.avoid(on: session.screen, in: page)) {
            return "The agenda uses columns 3 and 4. Move the \(name.lowercased()) to an open tile."
        }
        if let blocker = Self.collision(next, at: index, among: session.widgets, screen: session.screen) {
            return "That spot overlaps the \(blocker.tileName) widget. \(name) stays where it was."
        }
        return nil
    }

    /// The first shown widget whose box would overlap `spot` placed at `index`, on the editor page.
    static func collision(_ spot: WidgetSpot, at index: Int, among widgets: [WidgetSpot], screen: WidgetScreen) -> WidgetSpot? {
        let page = WidgetEditorModel.defaultPage
        let moved = WidgetEditSession.box(spot, natural: WidgetView.estimate(spot), in: page)
        return widgets.indices.first { other in
            guard other != index, !WidgetEditSession.hidden(widgets[other], on: screen) else { return false }
            let box = WidgetEditSession.box(widgets[other], natural: WidgetView.estimate(widgets[other]), in: page)
            return box.intersects(moved)
        }.map { widgets[$0] }
    }

    private func inspector(index: Int, spot: WidgetSpot) -> some View {
        WidgetInspectorView(
            spot: spot,
            screen: session.screen,
            city: $city,
            onLook: { look in editOptions(index) { $0.style = look } },
            onLabel: { label in editOptions(index) { $0.label = label.isEmpty ? nil : label } },
            onHours24: { flag in editOptions(index) { $0.hours24 = flag } },
            onZones: { zones in editOptions(index) { $0.zones = zones.isEmpty ? nil : zones } },
            onTarget: { target in editOptions(index) { $0.target = target } },
            onMetric: { metric, isOn in
                editOptions(index) { options in
                    var current = options.metrics ?? ["battery"]
                    if isOn {
                        if !current.contains(metric) { current.append(metric) }
                    } else {
                        current.removeAll { $0 == metric }
                    }
                    if current.isEmpty { current = ["battery"] }
                    options.metrics = WidgetOptions.allMetrics.filter { current.contains($0) }
                }
            },
            onList: { list in editOptions(index) { $0.list = list } },
            lists: reminders.lists,
            onCityCommit: { Task { await data.refreshWeather(force: true) } },
            weatherLookupAllowed: weatherLookupAllowed,
            onWeatherConsent: { allowed in
                weatherLookupAllowed = allowed
                if allowed {
                    Task { await data.refreshWeather(force: true) }
                } else {
                    data.weather = nil
                }
            },
            onCard: { card in inspectorTookOver(); session.update(index) { $0.card = card }; session.save() },
            onAlign: { align in
                inspectorTookOver()
                session.update(index) { $0 = WidgetEditSession.aligned($0, align, in: WidgetEditorModel.defaultPage) }
                session.save()
            },
            onResize: { widthSteps, heightSteps in resize(index, spot, widthSteps, heightSteps) },
            onResetSize: {
                inspectorTookOver()
                conflict = refusal(WidgetEditSession.standardSize(spot, in: WidgetEditorModel.defaultPage), at: index)
                guard conflict == nil else { return }
                session.resetSize(index)
                session.save()
            },
            onRemove: { settle(); visited = nil; session.remove(index); session.save() },
            moving: moving,
            compact: !sideBySide,
            columnWidth: (width - WidgetEditorMetrics.panelInset * 2 - TranscriberTheme.spacing16) / 2,
            onMove: { toggleMove(index, spot) },
            onClose: { settle(); session.selected = nil }
        )
        .onAppear { if live, spot.kind == .reminders { reminders.loadLists() } }
        .onChange(of: index) { _, _ in if live, session.selectedSpot?.kind == .reminders { reminders.loadLists() } }
    }

    private func editOptions(_ index: Int, _ change: (inout WidgetOptions) -> Void) {
        inspectorTookOver()
        session.update(index) { spot in
            var options = spot.options ?? WidgetOptions()
            change(&options)
            spot.options = options
        }
        session.save()
    }

    private func syncEvents() {
        guard !data.usingSamples else { return }
        data.attach(events, now: now)
    }
}

/// The dotted field shown across the well while a widget is being moved.
private struct WidgetGuides: View {
    var body: some View {
        Canvas { context, size in
            let dot = WidgetEditorMetrics.guideDot
            let columns = max(1, Int((size.width / WidgetEditorMetrics.guideSpacing).rounded()))
            let rows = max(1, Int((size.height / WidgetEditorMetrics.guideSpacing).rounded()))
            var dots = Path()
            for column in 0..<columns {
                for row in 0..<rows {
                    dots.addEllipse(in: CGRect(
                        x: size.width * (CGFloat(column) + 0.5) / CGFloat(columns) - dot / 2,
                        y: size.height * (CGFloat(row) + 0.5) / CGFloat(rows) - dot / 2,
                        width: dot, height: dot
                    ))
                }
            }
            context.fill(dots, with: .color(TranscriberTheme.borderStrong))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - 9. SETTINGS SECTION

/// The state of the widgets editor a fixture render pins on the real Appearance page: the inputs
/// the editor view already takes, the selected widget and the board screen, a frozen now in place
/// of the periodic clock, and sample data, reminders and stats in place of the live sources. Nil
/// leaves the live editor in charge, as the app runs; the app never sets it.
struct WidgetsEditorRenderState {
    var startsMoving = false
    var loading = false
    var initialHover: Int? = nil
    var initialConflict: String? = nil
    var initialVisit: Int? = nil
    var initialRefusedStep: (columns: Int, rows: Int)? = nil
    var selected: Int? = nil
    var screen: WidgetScreen? = nil
    var now: Date? = nil
    var usesSamples = false
    var calendarAllowed: Bool? = nil
}

private struct WidgetsEditorRenderStateKey: EnvironmentKey {
    static let defaultValue: WidgetsEditorRenderState? = nil
}

extension EnvironmentValues {
    /// The pinned state of the widgets editor for a fixture render. Nil leaves the live editor
    /// in charge, as the app runs; the app never sets it.
    var widgetsEditorRenderState: WidgetsEditorRenderState? {
        get { self[WidgetsEditorRenderStateKey.self] }
        set { self[WidgetsEditorRenderStateKey.self] = newValue }
    }
}

/// The Appearance pane's entry point for the widgets editor.
struct WidgetSettingsSection: View {
    let events: [UnifiedCalendarEvent]
    var defaults: UserDefaults = .standard
    var calendarAllowed: Bool = true
    var onReviewCalendar: (() -> Void)? = nil
    var screen: WidgetScreen = .widgets
    var revealInspector: () -> Void = {}
    var onOpenPage: ((WidgetScreen) -> Void)? = nil
    /// The state a fixture render pins; nil leaves the live editor in charge.
    var renderState: WidgetsEditorRenderState? = nil
    @StateObject private var model: WidgetEditorModel

    /// `screen` is the board the editor opens on.
    init(
        events: [UnifiedCalendarEvent],
        defaults: UserDefaults = .standard,
        calendarAllowed: Bool = true,
        onReviewCalendar: (() -> Void)? = nil,
        screen: WidgetScreen = .widgets,
        revealInspector: @escaping () -> Void = {},
        onOpenPage: ((WidgetScreen) -> Void)? = nil,
        renderState: WidgetsEditorRenderState? = nil
    ) {
        self.screen = screen
        self.revealInspector = revealInspector
        self.onOpenPage = onOpenPage
        self.events = events
        self.defaults = defaults
        self.calendarAllowed = calendarAllowed
        self.onReviewCalendar = onReviewCalendar
        self.renderState = renderState
        let model: WidgetEditorModel
        if let state = renderState, state.usesSamples {
            // Sample data, reminders and stats, so a render reads no live source. The board still
            // comes from the store the defaults name, which a render seeds before it draws.
            model = WidgetEditorModel.sample(defaults: defaults, now: state.now ?? Date())
        } else {
            model = WidgetEditorModel(defaults: defaults, screen: renderState?.screen ?? screen)
        }
        // The screen before the selection, which a screen change clears.
        if let renderScreen = renderState?.screen { model.session.screen = renderScreen }
        if let selected = renderState?.selected { model.session.selected = selected }
        _model = StateObject(wrappedValue: model)
    }

    var body: some View {
        Group {
            if let state = renderState, let frozen = state.now {
                editor(now: frozen, state: state)
            } else {
                TimelineView(.periodic(from: Date.now, by: 1)) { context in
                    editor(now: model.now ?? context.date, state: renderState)
                }
            }
        }
        .onChange(of: screen) { _, screen in model.session.screen = screen }
    }

    /// The editor with the render state's inputs applied. A frozen now stands in place of the
    /// periodic clock, so a picture draws the same moment however late the capture runs.
    private func editor(now: Date, state: WidgetsEditorRenderState?) -> some View {
        WidgetEditorView(
            session: model.session,
            data: model.data,
            reminders: model.reminders,
            stats: model.stats,
            events: events,
            now: model.now ?? now,
            calendarAllowed: state?.calendarAllowed ?? calendarAllowed,
            onReviewCalendar: onReviewCalendar,
            startsMoving: state?.startsMoving ?? false,
            loading: state?.loading ?? false,
            initialHover: state?.initialHover,
            initialConflict: state?.initialConflict,
            initialVisit: state?.initialVisit,
            initialRefusedStep: state?.initialRefusedStep,
            revealInspector: revealInspector,
            onOpenPage: onOpenPage
        )
    }
}
