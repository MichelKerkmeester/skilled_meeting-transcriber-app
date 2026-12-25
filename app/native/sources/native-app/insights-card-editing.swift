// ───────────────────────────────────────────────────────────────
// MODULE: Insights Card Editing
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

// MARK: - 1. CARD MENU ACTIONS
/// The Cards menu and the Actions panel share these rows. A card without figures stays visible in
/// the list, because its mark and its subtitle explain why the page does not draw it in this period.
enum InsightsCardEditing {
    static func itemID(_ card: InsightsCard) -> String {
        "insights-card-\(card.rawValue)"
    }

    static func menuSections(layout: InsightsCardLayout, available: Set<InsightsCard>,
                             canUndo: Bool, canRedo: Bool,
                             toggle: @escaping (InsightsCard) -> Void,
                             undo: @escaping () -> Void, redo: @escaping () -> Void,
                             reset: @escaping () -> Void) -> [TranscriberActionSection] {
        let cards = InsightsCard.allCases.map { card in
            TranscriberAction(
                id: "insights-card-toggle-\(card.rawValue)",
                title: card.title,
                symbol: card.actionSymbol,
                subtitle: available.contains(card) ? nil : "No figures in this period",
                mark: layout.hidden.contains(card) ? .off : .on
            ) {
                toggle(card)
            }
        }
        let history = [
            TranscriberAction(id: "insights-layout-undo", title: "Undo", symbol: "arrow.uturn.backward",
                              shortcut: TranscriberActionBarHistory.undoShortcut, isEnabled: canUndo,
                              shortcutIsMenuOwned: true, perform: undo),
            TranscriberAction(id: "insights-layout-redo", title: "Redo", symbol: "arrow.uturn.forward",
                              shortcut: TranscriberActionBarHistory.redoShortcut, isEnabled: canRedo,
                              shortcutIsMenuOwned: true, perform: redo),
        ]
        return [
            TranscriberActionSection(id: "insights-cards", title: "Cards", actions: cards,
                                     kind: .checkbox, staysOpen: true),
            TranscriberActionSection(id: "insights-history", title: "History", actions: history),
            TranscriberActionSection(id: "insights-reset", actions: [
                TranscriberAction(id: "insights-layout-reset", title: "Reset layout",
                                  symbol: "arrow.counterclockwise", isEnabled: !layout.isStandard, perform: reset),
            ]),
        ]
    }

    static func cardSections(layout: InsightsCardLayout, card: InsightsCard,
                             move: @escaping (InsightsCard, Int) -> Void,
                             hide: @escaping (InsightsCard) -> Void) -> [TranscriberActionSection] {
        let visible = layout.shown
        let index = visible.firstIndex(of: card)
        return [
            TranscriberActionSection(id: "insights-card-order", title: card.title, actions: [
                TranscriberAction(id: "insights-move-earlier", title: "Move earlier", symbol: "arrow.up",
                                  isEnabled: index.map { $0 > 0 } ?? false) {
                    move(card, -1)
                },
                TranscriberAction(id: "insights-move-later", title: "Move later", symbol: "arrow.down",
                                  isEnabled: index.map { $0 + 1 < visible.count } ?? false) {
                    move(card, 1)
                },
            ]),
            TranscriberActionSection(id: "insights-card-visibility", actions: [
                TranscriberAction(id: "insights-hide-card", title: "Hide", symbol: "eye.slash") {
                    hide(card)
                },
            ]),
        ]
    }
}

// MARK: - 2. DRAG STATE
enum InsightsCardDragSource: Equatable, Sendable {
    case grip
    case heading
}

/// The insertion a drag offers. Horizontal rows take a vertical mark, and stacked rows take a
/// horizontal one. The target joins the card inputs when it changes, while the offset stays outside.
struct InsightsDropTarget: Equatable {
    let card: InsightsCard
    let after: Bool
    let horizontal: Bool
}

/// A fixed drag for a reference picture. It carries no preference and writes nothing.
struct InsightsDragRestingState: Equatable {
    let card: InsightsCard
    let offset: CGSize
    var target: InsightsDropTarget? = nil
}

/// How far the held card stands from its place. Only the card's offset reads it, so a pointer step
/// describes neither the page nor a card again.
@MainActor
final class InsightsDragMotion: ObservableObject {
    @Published fileprivate(set) var offset: CGSize = .zero
}

@MainActor
final class InsightsDragSession: ObservableObject {
    @Published private(set) var activeCard: InsightsCard?
    fileprivate(set) var cursorSource: InsightsCardDragSource?
    let motion = InsightsDragMotion()
    private(set) var offset: CGSize {
        get { motion.offset }
        set { if newValue != motion.offset { motion.offset = newValue } }
    }
    @Published private(set) var dropTarget: InsightsDropTarget?

    private var frames: [InsightsCard: CGRect] = [:]
    private var pointerOrigin: CGPoint?
    private var layoutFrame: CGRect?
    private var lastTranslation: CGSize = .zero
    private var commit: ((InsightsCard, InsightsCard, Bool) -> Bool)?
    private var end: ((Bool) -> Void)?

    init(resting: InsightsDragRestingState? = nil) {
        activeCard = resting?.card
        cursorSource = resting == nil ? nil : .grip
        offset = resting?.offset ?? .zero
        dropTarget = resting?.target
    }

    var isActive: Bool { activeCard != nil }

    func updateFrame(_ card: InsightsCard, _ frame: CGRect) {
        frames[card] = frame
        guard activeCard == card, pointerOrigin != nil else { return }
        layoutFrame = frame
        updateOffset()
    }

    func begin(card: InsightsCard, commit: @escaping (InsightsCard, InsightsCard, Bool) -> Bool,
               end: @escaping (Bool) -> Void) {
        guard let frame = frames[card] else { return }
        activeCard = card
        pointerOrigin = CGPoint(x: frame.midX, y: frame.midY)
        layoutFrame = frame
        lastTranslation = .zero
        offset = .zero
        dropTarget = nil
        self.commit = commit
        self.end = end
    }

    func update(card: InsightsCard, translation: CGSize) {
        guard activeCard == card, let origin = pointerOrigin, let current = layoutFrame else { return }
        lastTranslation = translation
        let desired = CGPoint(x: origin.x + translation.width, y: origin.y + translation.height)
        offset = CGSize(width: desired.x - current.midX, height: desired.y - current.midY)
        guard let candidate = target(at: desired, dragging: card, current: current) else { return }
        let next = InsightsDropTarget(card: candidate.card, after: candidate.after, horizontal: candidate.horizontal)
        if next != dropTarget, commit?(card, candidate.card, candidate.after) == true {
            // The dragged card takes the target's former frame when the other cards close the gap.
            layoutFrame = candidate.frame
            frames[card] = candidate.frame
            updateOffset()
        }
        if next != dropTarget { dropTarget = next }
    }

    func finish(keep: Bool) {
        guard activeCard != nil else { return }
        end?(keep)
        cursorSource = nil
        activeCard = nil
        offset = .zero
        dropTarget = nil
        pointerOrigin = nil
        layoutFrame = nil
        lastTranslation = .zero
        commit = nil
        end = nil
    }

    private func updateOffset() {
        guard let origin = pointerOrigin, let current = layoutFrame else { return }
        let desired = CGPoint(x: origin.x + lastTranslation.width, y: origin.y + lastTranslation.height)
        offset = CGSize(width: desired.x - current.midX, height: desired.y - current.midY)
    }

    private func target(at center: CGPoint, dragging card: InsightsCard,
                        current: CGRect) -> (card: InsightsCard, frame: CGRect, after: Bool, horizontal: Bool)? {
        let candidates = frames.filter { $0.key != card && $0.value.contains(center) }
        guard let match = candidates.min(by: { first, second in
            let firstDistance = hypot(first.value.midX - center.x, first.value.midY - center.y)
            let secondDistance = hypot(second.value.midX - center.x, second.value.midY - center.y)
            return firstDistance < secondDistance
        }) else { return nil }
        let frame = match.value
        let horizontal = abs(frame.midY - current.midY) < min(frame.height, current.height) / 2
        let after = horizontal ? center.x >= frame.midX : center.y >= frame.midY
        return (match.key, frame, after, horizontal)
    }
}

// MARK: - 3. EDITING METRICS
enum InsightsCardEditingMetrics {
    static var controlHeight: CGFloat { TranscriberTheme.controlHeight }
    static var gripWidth: CGFloat { rem(NotesEditorMetrics.handleGripWidth) }
    static var controlsGap: CGFloat { TranscriberTheme.spacing4 }
    static var dropMarkerHeight: CGFloat { rem(3) }
    static var dropMarkerReach: CGFloat { TranscriberTheme.spacing2 }
    static var dragMinimumDistance: CGFloat { rem(2) }
}

/// Hides what a card control draws while the control itself stays whole. SwiftUI takes a button of
/// no opacity away from the keyboard and from VoiceOver, and the grip is where both reach the card.
/// A nearly clear button stays with them too, but every card's controls are then drawn for nobody,
/// and the streak squares of a fresh page took seconds longer to reach their size.
struct InsightsCardControlStyle: ButtonStyle {
    let base: TranscriberButtonStyle
    let isVisible: Bool

    func makeBody(configuration: Configuration) -> some View {
        base.makeBody(configuration: configuration)
            .opacity(isVisible ? 1 : 0)
    }
}

// MARK: - 4. CARD FLOW LAYOUT
/// Places every card as a direct child of one layout, so a reorder moves its identity rather than
/// rebuilding it inside a new row. The packing rule is the same pure rule the layout tests read.
struct InsightsCardFlowLayout: Layout {
    let cards: [InsightsCard]
    let narrow: Bool
    let gap: CGFloat

    struct Cache {
        var rows: [[Int]]
    }

    func makeCache(subviews: Subviews) -> Cache {
        let positions = Dictionary(uniqueKeysWithValues: cards.enumerated().map { ($0.element, $0.offset) })
        let rows = InsightsCardLayout.packing(cards, narrow: narrow).map { row in
            row.map { positions[$0]! }
        }
        return Cache(rows: rows)
    }

    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = makeCache(subviews: subviews)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let ideal = cache.rows.map { row in
            row.reduce(0) { $0 + subviews[$1].sizeThatFits(.unspecified).width }
                + gap * CGFloat(max(0, row.count - 1))
        }.max() ?? 0
        let width = max(0, proposal.width?.isFinite == true ? proposal.width! : ideal)
        let height = cache.rows.enumerated().reduce(0) { total, entry in
            total + rowHeight(row: entry.element, width: width, subviews: subviews)
                + (entry.offset + 1 < cache.rows.count ? gap : 0)
        }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        var y = bounds.minY
        for row in cache.rows {
            let widths = rowWidths(row: row, width: bounds.width, subviews: subviews)
            let height = rowHeight(row: row, width: bounds.width, subviews: subviews)
            var x = bounds.minX
            for column in row.indices {
                let index = row[column]
                subviews[index].place(at: CGPoint(x: x, y: y), anchor: .topLeading,
                                      proposal: ProposedViewSize(width: widths[column], height: height))
                x += widths[column] + gap
            }
            y += height + gap
        }
    }

    private func rowWidths(row: [Int], width: CGFloat, subviews: Subviews) -> [CGFloat] {
        let available = max(0, width - gap * CGFloat(max(0, row.count - 1)))
        if row.count == 1 { return [max(0, width)] }
        // The streak grid keeps its own width beside Daily activity, on either side of it.
        if Set(row.map { cards[$0] }) == [.dailyActivity, .streak] {
            let streakFirst = cards[row[0]] == .streak
            let ideal = subviews[row[streakFirst ? 0 : 1]].sizeThatFits(.unspecified).width
            let streak = min(max(0, ideal), available)
            return streakFirst ? [streak, available - streak] : [available - streak, streak]
        }
        let width = available / 2
        return [width, width]
    }

    private func rowHeight(row: [Int], width: CGFloat, subviews: Subviews) -> CGFloat {
        let widths = rowWidths(row: row, width: width, subviews: subviews)
        return row.indices.map { column in
            subviews[row[column]].sizeThatFits(ProposedViewSize(width: widths[column], height: nil)).height
        }.max() ?? 0
    }
}

// MARK: - 5. CARD EDITING ACTIONS
/// One card's actions, captured afresh when the layout describes the page again.
struct InsightsCardEditingActions {
    let move: (Int) -> Void
    let hide: () -> Void
    let sections: () -> [TranscriberActionSection]
    let dragChanged: (CGSize) -> Void
    let dragEnded: () -> Void
    var menuOpened: () -> Void = {}
    var menuClosed: () -> Void = {}
}

// MARK: - 6. EDITABLE CARD
/// Adds controls around the existing card content. Pointer hover and the drag offset live here,
/// outside `InsightsCardsInputs`, so moving the pointer does not describe the cards again.
struct InsightsEditableCard<Content: View>: View {
    let card: InsightsCard
    let inputs: InsightsCardsInputs
    let lone: Bool
    let restingHover: Bool
    let focusedCard: FocusState<InsightsCard?>.Binding
    let actions: InsightsCardEditingActions
    let dragSession: InsightsDragSession
    @ViewBuilder let content: () -> Content

    @State private var hovering = false
    @FocusState private var hideFocused: Bool

    private var focused: Bool { inputs.focusedCard == card }
    private var dragging: Bool { inputs.draggedCard == card }
    private var gripDragging: Bool { dragging && dragSession.cursorSource == .grip }
    private var headingDragging: Bool { dragging && dragSession.cursorSource == .heading }
    private var showsControls: Bool { hovering || restingHover || focused || hideFocused || dragging }
    private var fillsRow: Bool { card != .streak || inputs.narrow || lone }

    var body: some View {
        content()
            .id(card)
            .frame(maxWidth: fillsRow ? .infinity : nil)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("\(card.title) card")
            .accessibilityIdentifier(InsightsCardEditing.itemID(card))
            .accessibilityHint("Drag the grip or heading, or use the arrow keys on the grip, to move this card.")
            .accessibilityAction(named: "Move earlier") { actions.move(-1) }
            .accessibilityAction(named: "Move later") { actions.move(1) }
            .accessibilityAction(named: "Hide") { actions.hide() }
            .transcriberItemContextMenu(
                itemID: InsightsCardEditing.itemID(card),
                title: card.title,
                sections: actions.sections(),
                cornerRadius: TranscriberTheme.cornerLarge,
                onSelect: {
                    focusedCard.wrappedValue = card
                    actions.menuOpened()
                },
                onClose: { actions.menuClosed() }
            )
            .transcriberFocusRing(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge),
                isFocused: focused,
                placement: .inside
            )
            .overlay(alignment: .topTrailing) { controls }
            .overlay(alignment: .topLeading) { headingDragRegion }
            .overlay(alignment: dropAlignment) { dropMark }
            // Outside the overlays, so the pointer on Hide or the grip still counts as on the card.
            .onHover { hovering = $0 }
            // One path for a resting and a held card: a second branch would give the held card a new
            // identity, and the drag would end with the view that carries it.
            .transcriberElevation(dragging ? .drag : nil)
            .modifier(InsightsDragOffset(isHeld: dragging, motion: dragSession.motion))
            // Outside the offset, so this reads the card's place in the page and never its own drag.
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                dragSession.updateFrame(card, frame)
            }
    }

    private func openMenu() {
        _ = TranscriberSecondaryClickRegistry.shared.trigger(itemID: InsightsCardEditing.itemID(card))
    }

    private func moveWithKeyboard(_ offset: Int) -> KeyPress.Result {
        guard focused else { return .ignored }
        actions.move(offset)
        return .handled
    }

    private var controls: some View {
        HStack(spacing: InsightsCardEditingMetrics.controlsGap) {
            Button(action: openMenu) {
                TranscriberGripDots()
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: InsightsCardEditingMetrics.gripWidth,
                           height: InsightsCardEditingMetrics.controlHeight)
                    .contentShape(Rectangle())
            }
            .buttonStyle(InsightsCardControlStyle(base: .transcriber(.quiet, compresses: false),
                                                  isVisible: showsControls))
            .insightsCardDrag(actions, dragSession: dragSession, source: .grip)
            .dragHandCursor(identifier: "insights-card-grip-\(card.rawValue)",
                            isDragging: gripDragging, isVisible: showsControls)
            .help("Drag \(card.title), or open card actions")
            .accessibilityLabel("Reorder \(card.title)")
            .accessibilityIdentifier("insights-card-grip-\(card.rawValue)")
            // The grip alone holds the card's keyboard place. A focusable card would take the keyboard
            // from the rows, charts and tiles inside it.
            .focusable()
            .focused(focusedCard, equals: card)
            .onKeyPress(.upArrow) { moveWithKeyboard(-1) }
            .onKeyPress(.leftArrow) { moveWithKeyboard(-1) }
            .onKeyPress(.downArrow) { moveWithKeyboard(1) }
            .onKeyPress(.rightArrow) { moveWithKeyboard(1) }
            .onKeyPress(keys: [.return, .space]) { _ in
                openMenu()
                return .handled
            }

            Button(action: actions.hide) {
                TranscriberButtonLabel("Hide", leading: .eyeSlash)
            }
            .buttonStyle(InsightsCardControlStyle(base: .transcriber(.secondary), isVisible: showsControls))
            .accessibilityLabel("Hide \(card.title)")
            .accessibilityIdentifier("insights-card-hide-\(card.rawValue)")
            .transcriberForcedFocus()
            .focused($hideFocused)
        }
        .padding(.trailing, InsightsPageMetrics.cardPadding)
        .offset(y: -InsightsCardEditingMetrics.controlHeight / 2)
        .allowsHitTesting(showsControls)
        .animation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: inputs.reduceMotion),
                   value: showsControls)
    }

    /// The heading itself keeps its own drawing and actions. This clear region adds only the drag
    /// gesture. Curiosities attaches the same gesture to its disclosure instead.
    @ViewBuilder
    private var headingDragRegion: some View {
        if card != .curiosities {
            Text(card.title)
                .font(TranscriberTheme.paneTitle())
                .padding(.leading, InsightsPageMetrics.cardPadding)
                .padding(.top, InsightsPageMetrics.cardPadding)
                .contentShape(Rectangle())
                .opacity(0)
                .insightsCardDrag(actions, dragSession: dragSession, source: .heading)
                .dragHandCursor(identifier: "insights-card-heading-\(card.rawValue)",
                                isDragging: headingDragging)
                .accessibilityHidden(true)
        }
    }

    private var dropAlignment: Alignment {
        guard let target = inputs.dropTarget, target.card == card else { return .center }
        if target.horizontal { return target.after ? .trailing : .leading }
        return target.after ? .bottom : .top
    }

    @ViewBuilder
    private var dropMark: some View {
        if let target = inputs.dropTarget, target.card == card, inputs.draggedCard != card {
            if target.horizontal {
                Capsule()
                    .fill(TranscriberTheme.accentText)
                    .frame(width: InsightsCardEditingMetrics.dropMarkerHeight)
                    .frame(maxHeight: .infinity)
                    .padding(.vertical, InsightsPageMetrics.cardPadding)
                    .offset(x: target.after ? InsightsCardEditingMetrics.dropMarkerReach
                            : -InsightsCardEditingMetrics.dropMarkerReach)
                    .allowsHitTesting(false)
            } else {
                Capsule()
                    .fill(TranscriberTheme.accentText)
                    .frame(height: InsightsCardEditingMetrics.dropMarkerHeight)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, InsightsPageMetrics.cardPadding)
                    .offset(y: target.after ? InsightsCardEditingMetrics.dropMarkerReach
                            : -InsightsCardEditingMetrics.dropMarkerReach)
                    .allowsHitTesting(false)
            }
        }
    }
}

/// Moves the held card with the pointer.
private struct InsightsDragOffset: ViewModifier {
    let isHeld: Bool
    @ObservedObject var motion: InsightsDragMotion

    func body(content: Content) -> some View {
        content.offset(isHeld ? motion.offset : .zero)
    }
}

// MARK: - 7. DRAG GESTURE
extension View {
    /// A press still reaches the heading or grip button. Only a drag takes the gesture away from it.
    func insightsCardDrag(_ actions: InsightsCardEditingActions,
                          dragSession: InsightsDragSession? = nil,
                          source: InsightsCardDragSource = .heading) -> some View {
        highPriorityGesture(
            // The held card moves under the pointer, so its own coordinates would move along.
            DragGesture(minimumDistance: InsightsCardEditingMetrics.dragMinimumDistance, coordinateSpace: .global)
                .onChanged { value in
                    if let dragSession, dragSession.activeCard == nil {
                        dragSession.cursorSource = source
                    }
                    actions.dragChanged(value.translation)
                }
                .onEnded { _ in actions.dragEnded() }
        )
    }

    @ViewBuilder
    func insightsCardDrag(_ actions: InsightsCardEditingActions?) -> some View {
        if let actions {
            insightsCardDrag(actions, source: .heading)
        } else {
            self
        }
    }
}

// MARK: - 8. LAYOUT UNDO KEYS
/// Takes Command-Z only while the page itself holds the keyboard. Fields and an open panel receive
/// the event unchanged, and no other key is read.
struct InsightsLayoutUndoKeyMonitor: NSViewRepresentable {
    let isActive: Bool
    let canUndo: Bool
    let canRedo: Bool
    let undo: () -> Void
    let redo: () -> Void

    func makeNSView(context: Context) -> MonitorView {
        let view = MonitorView()
        view.configuration = (isActive, canUndo, canRedo, undo, redo)
        return view
    }

    func updateNSView(_ view: MonitorView, context: Context) {
        view.configuration = (isActive, canUndo, canRedo, undo, redo)
    }

    static func dismantleNSView(_ view: MonitorView, coordinator: ()) {
        view.removeMonitor()
    }

    @MainActor
    final class MonitorView: NSView {
        var configuration: (isActive: Bool, canUndo: Bool, canRedo: Bool,
                             undo: () -> Void, redo: () -> Void)?
        private var monitor: Any?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeMonitor()
            guard let window else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self, weak window] event in
                guard let self, let window else { return event }
                return MainActor.assumeIsolated { self.handle(event, in: window) }
            }
        }

        func removeMonitor() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        private func handle(_ event: NSEvent, in window: NSWindow) -> NSEvent? {
            guard let configuration, configuration.isActive, event.window === window,
                  let shortcut = TranscriberShortcut(keyCode: event.keyCode,
                                                     characters: event.charactersIgnoringModifiers,
                                                     flags: event.modifierFlags) else { return event }
            let isUndo = shortcut == TranscriberActionBarHistory.undoShortcut
            let isRedo = shortcut == TranscriberActionBarHistory.redoShortcut
            guard isUndo || isRedo else { return event }
            guard TranscriberKeyRouting.focus(of: window.firstResponder) == .none else { return event }
            if isUndo, configuration.canUndo {
                configuration.undo()
                return nil
            }
            if isRedo, configuration.canRedo {
                configuration.redo()
                return nil
            }
            return event
        }
    }
}
