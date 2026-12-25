// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Custom Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The floating Menu panel surface for the app's custom picker content: the speaker picker, the
// tag picker, the template icon grid and any choice list whose body is not rows alone. It uses
// the same borderless panel window, anchors and close triggers as the Menu panel host. A menu that
// has to stay inside its page, over a note or a widget, uses the page panel at the end.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. SURFACE
/// The Menu panel's drawn surface around arbitrary content: raised fill, twelve point corner,
/// Slate edge, the top highlight and the one floating shadow.
struct TranscriberFloatingPanelSurface<Content: View>: View {
    var width: CGFloat? = nil
    @ViewBuilder let content: () -> Content
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a panel of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        content()
            .frame(width: width.map { m.rem($0) })
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: m.cornerPanel))
            .overlay {
                RoundedRectangle(cornerRadius: m.cornerPanel)
                    .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(TranscriberTheme.textPrimary.opacity(TranscriberListMetrics.topHighlightOpacity))
                    .frame(height: 1)
                    .padding(.top, m.hairline)
                    .padding(.horizontal, m.spacing12)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: m.cornerPanel))
            .transcriberElevation(.overlay)
    }
}

// MARK: - 3. HOST
@MainActor
final class TranscriberCustomPanelHost {
    static let shared = TranscriberCustomPanelHost()
    /// The least height a panel is placed with, in unzoomed points.
    static let minimumHeight: CGFloat = 80
    private(set) var window: TranscriberMenuPanelWindow?
    private var hostingView: NSView?
    private var parentWindow: NSWindow?
    private var parentWasKey = false
    private var observers: [NSObjectProtocol] = []
    private var keyMonitor: Any?
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var scrollMonitor: Any?
    private var onDismiss: (() -> Void)?
    /// Where the open panel stands and what it hangs from, so a new height keeps the edge there.
    private var placement: (frame: TranscriberMenuPanelFrame, anchor: TranscriberMenuPanelAnchor,
                            visibleFrame: CGRect, factor: CGFloat)?
    private var isClosing = false

    var isOpen: Bool { window != nil }

    /// Shows `content` on the Menu panel surface in `width` points below or above `anchor`, such as
    /// a button or one cell of a table. The content reads its room from
    /// `transcriberActionPanelRoom`, and the window follows its height. A panel of a floating
    /// surface passes `staysActualSize`.
    func present<Content: View>(width: CGFloat, anchor: TranscriberMenuPanelAnchor, parent: NSWindow?,
                                staysActualSize: Bool = false,
                                onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> Content) {
        close(notify: false)
        self.onDismiss = onDismiss
        self.parentWindow = parent
        self.parentWasKey = parent?.isKeyWindow ?? false
        let metrics: TranscriberMetrics = staysActualSize ? .fixed : .live
        let visible = TranscriberMenuPanelLayout.visibleFrame(
            for: anchor,
            screens: NSScreen.screens.map { ($0.frame, $0.visibleFrame) },
            parentVisibleFrame: parent?.screen?.visibleFrame
        )
        let windowBounds = staysActualSize ? nil : TranscriberMenuPanelLayout.windowBounds(
            for: anchor, visibleFrame: visible, parentFrame: parent?.frame, zoom: metrics.factor)
        let room = TranscriberMenuPanelLayout.roomCap(for: anchor, visibleFrame: visible, parentFrame: parent?.frame,
                                                    windowBounds: windowBounds, zoom: metrics.factor)
        let panelWindow = TranscriberMenuPanelWindow()
        let margin = TranscriberElevation.windowMargin(metrics)
        let root = TranscriberFloatingPanelSurface(width: width) { content() }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { [weak self, weak panelWindow] height in
                guard let self, let panelWindow else { return }
                // The height arrives while the panel lays out, and a window may not change there.
                Task { @MainActor in
                    guard self.window === panelWindow else { return }
                    self.fit(height: height)
                }
            }
            .padding(margin)
            // The panel holds the top of its window until the window has taken a new height.
            .frame(maxHeight: .infinity, alignment: .top)
            .environment(\.transcriberZoomExempt, staysActualSize)
            .environment(\.transcriberActionPanelRoom, room)
        let hosting = NSHostingView(rootView: root)
        hosting.layoutSubtreeIfNeeded()
        let fitted = hosting.fittingSize
        let height = max((fitted.height.isFinite && fitted.height > 0 ? fitted.height : 0) - 2 * margin, metrics.rem(Self.minimumHeight))
        // Content that reads its room stays inside the window. A picker of a fixed height that the
        // window cannot hold beside its trigger crosses the edge instead of covering the trigger.
        var bounds = visible
        if case .list = anchor, let windowBounds,
           metrics.rem(TranscriberMenuPanelLayout.room(for: anchor, visibleFrame: windowBounds, parentFrame: nil,
                                                       zoom: metrics.factor)) >= height {
            bounds = windowBounds
        }
        let frame = TranscriberMenuPanelLayout.place(anchor: anchor, panelSize: CGSize(width: metrics.rem(width), height: height),
                                                visibleFrame: bounds, zoom: metrics.factor)
        placement = (frame, anchor, bounds, metrics.factor)
        let windowFrame = frame.windowFrame(shadowMargin: margin)
        panelWindow.setFrame(windowFrame, display: false)
        hosting.frame = NSRect(origin: .zero, size: windowFrame.size)
        hosting.autoresizingMask = [.width, .height]
        panelWindow.contentView = hosting
        self.window = panelWindow
        self.hostingView = hosting
        if let parent { parent.addChildWindow(panelWindow, ordered: .above) }
        if ProcessInfo.processInfo.environment["TRANSCRIBER_SCREENSHOT_RENDER"] != "1" {
            panelWindow.makeKeyAndOrderFront(nil)
        }
        installMonitors(for: panelWindow, parent: parent, anchor: anchor)
    }

    /// Gives the window the height its content draws, as a search in it shortens the list.
    private func fit(height: CGFloat) {
        guard let window, let placement, height > 0,
              abs(placement.frame.size.height - height) > 0.5 else { return }
        let frame = TranscriberMenuPanelLayout.resized(placement.frame, to: height, anchor: placement.anchor,
                                                       visibleFrame: placement.visibleFrame, zoom: placement.factor)
        self.placement?.frame = frame
        let margin = TranscriberElevation.windowMargin(TranscriberMetrics(factor: placement.factor))
        window.setFrame(frame.windowFrame(shadowMargin: margin), display: true)
    }

    /// Calls `onScroll` when a clip view of `window` that holds `anchor` moves its content, which
    /// leaves a panel hanging where its trigger was. A new size alone is layout and not a scroll,
    /// so a page that settles under a panel that just opened keeps it. The caller removes the
    /// observers.
    static func observeScrolls(holding anchor: TranscriberMenuPanelAnchor, in window: NSWindow,
                               onScroll: @escaping @MainActor () -> Void) -> [NSObjectProtocol] {
        let point: CGPoint
        switch anchor {
        case .list(let trigger, _), .popUp(let trigger, _, _): point = CGPoint(x: trigger.midX, y: trigger.midY)
        case .pointer(let pointer): point = pointer
        case .statusButton(let button): point = CGPoint(x: button.midX, y: button.midY)
        }
        var views = window.contentView.map { [$0] } ?? []
        var observers: [NSObjectProtocol] = []
        while let view = views.popLast() {
            guard !view.isHidden else { continue }
            views.append(contentsOf: view.subviews)
            guard let clip = view as? NSClipView,
                  window.convertToScreen(clip.convert(clip.bounds, to: nil)).contains(point) else { continue }
            let origin = clip.bounds.origin
            clip.postsBoundsChangedNotifications = true
            observers.append(NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: clip, queue: .main
            ) { [weak clip] _ in
                MainActor.assumeIsolated {
                    guard let moved = clip?.bounds.origin,
                          abs(moved.x - origin.x) > 0.5 || abs(moved.y - origin.y) > 0.5 else { return }
                    onScroll()
                }
            })
        }
        return observers
    }

    private func installMonitors(for panelWindow: NSWindow, parent: NSWindow?, anchor: TranscriberMenuPanelAnchor) {
        let host = self
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
            MainActor.assumeIsolated {
                if event.window !== panelWindow { host.close(notify: true) }
            }
            return event
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
            Task { @MainActor in host.close(notify: true) }
        }
        // A wheel over a page too short to scroll moves no clip view, and still asks for the page.
        // The panel's own list scrolls in the panel's window. Fingers that only rest on a trackpad
        // send an event without a distance.
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            MainActor.assumeIsolated {
                if event.window !== panelWindow, event.scrollingDeltaX != 0 || event.scrollingDeltaY != 0 {
                    host.close(notify: true)
                }
            }
            return event
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated {
                guard event.window === panelWindow else { return event }
                if event.keyCode == 53, !TranscriberSearchFieldLogic.isComposing(in: panelWindow) {
                    host.close(notify: true)
                    return nil
                }
                return event
            }
        }
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.willSleepNotification,
                     NSApplication.didChangeScreenParametersNotification, NSApplication.didHideNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                Task { @MainActor in host.close(notify: true) }
            })
        }
        if let parent {
            observers += Self.observeScrolls(holding: anchor, in: parent) {
                // The clip view moves while the page lays out, and closing changes the page.
                Task { @MainActor in
                    guard host.window === panelWindow else { return }
                    host.close(notify: true)
                }
            }
            for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification, NSWindow.willBeginSheetNotification] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: parent, queue: .main) { _ in
                    Task { @MainActor in host.close(notify: true) }
                })
            }
        }
        observers.append(NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification,
                                                                object: panelWindow, queue: .main) { [weak host] _ in
            Task { @MainActor in
                guard let host, host.window === panelWindow, panelWindow.isVisible else { return }
                host.close(notify: true)
            }
        })
    }

    func close(notify: Bool) {
        guard let panelWindow = window, !isClosing else { return }
        isClosing = true
        defer { isClosing = false }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let scrollMonitor { NSEvent.removeMonitor(scrollMonitor) }
        keyMonitor = nil
        localMonitor = nil
        globalMonitor = nil
        scrollMonitor = nil
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        if let parent = parentWindow, panelWindow.parent != nil {
            parent.removeChildWindow(panelWindow)
        }
        panelWindow.orderOut(nil)
        panelWindow.contentView = nil
        let restoreParent = parentWindow
        let shouldRestore = parentWasKey && restoreParent?.isVisible == true && !(restoreParent?.isKeyWindow ?? true)
        window = nil
        placement = nil
        hostingView = nil
        parentWindow = nil
        parentWasKey = false
        let callback = notify ? onDismiss : nil
        onDismiss = nil
        if shouldRestore { restoreParent?.makeKey() }
        callback?()
    }
}

// MARK: - 4. PAGE PANEL PLACEMENT
/// Where a menu that is drawn inside its page stands: under what opened it, or over it when only
/// there it fits whole. One that the page holds but neither side does moves along the edge of the
/// page until whole, beside its trigger where the page is wide enough and over it if it must. Only
/// a menu taller than the page scrolls, on the larger side, and along the edge of a page too low
/// for either. A menu that has to leave its trigger in sight and fits neither beside it nor whole
/// under or over it scrolls on the larger side too.
enum TranscriberPagePanelLayout {
    enum Side: Equatable { case below, above, alongEdge }

    /// A side and the most height the panel takes there, in unzoomed points.
    struct Fit: Equatable {
        let side: Side
        let maximumHeight: CGFloat
    }

    static let gap: CGFloat = 4
    /// The room every menu keeps to the edge of its page.
    static let margin: CGFloat = 12
    /// Both sides lower than this show too few rows beside a field, so the menu takes the height
    /// of the page instead and covers its row.
    static let usefulHeight: CGFloat = 180
    /// A field over the longest list a menu grows to.
    static let tallest = TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline
        + TranscriberListMetrics.actionPanelRoomCap

    /// How much of the top of a page's surface lies under the page bar, which draws over it, in
    /// drawn points. `surfaceMinY` is where the surface starts in its window.
    static func topReserve(surfaceMinY: CGFloat, factor: CGFloat) -> CGFloat {
        max(0, TranscriberPageGrid.barHeight * factor - surfaceMinY)
    }

    /// The anchor as far as the page shows it, in drawn points. A row scrolled past an edge of the
    /// page, or under its bar, would otherwise hang its menu outside it. `topReserve` is the part
    /// of the surface, from the top, that something else covers.
    static func kept(anchor: CGRect, surface: CGSize, factor: CGFloat, topReserve: CGFloat = 0) -> CGRect {
        let inset = (margin - gap) * max(factor, 0.01)
        let ceiling = max(topReserve, 0)
        let low = max(surface.height - inset, ceiling + inset)
        let top = min(max(anchor.minY, ceiling), low)
        let bottom = max(min(anchor.maxY, surface.height), min(ceiling + inset, surface.height))
        return CGRect(x: anchor.minX, y: top, width: anchor.width, height: max(bottom - top, 0))
    }

    /// The side for a menu that wants `wantedHeight` unzoomed points. `anchor`, `surface` and
    /// `topReserve` are drawn points of the page. A menu that has to leave its trigger in sight
    /// passes its width as `clearingWidth`, in unzoomed points: where the page has no room for it
    /// beside the trigger, along the edge it would cover what opened it, such as the line someone
    /// types in.
    static func fit(anchor: CGRect, surface: CGSize, wantedHeight: CGFloat, factor: CGFloat,
                    topReserve: CGFloat = 0, clearingWidth: CGFloat? = nil) -> Fit {
        let scale = max(factor, 0.01)
        let page = surface.height / scale
        let reserved = max(topReserve, 0) / scale
        let shown = kept(anchor: anchor, surface: surface, factor: scale, topReserve: topReserve)
        let below = page - margin - gap - shown.maxY / scale
        let above = shown.minY / scale - gap - margin - reserved
        func fit(_ side: Side, _ height: CGFloat) -> Fit {
            Fit(side: side, maximumHeight: min(max(height, 0), tallest))
        }
        if wantedHeight <= below { return fit(.below, below) }
        if wantedHeight <= above { return fit(.above, above) }
        let whole = page - 2 * margin - reserved
        let wouldCover = clearingWidth.map {
            sideLeading(anchor: anchor, width: $0, surface: surface, factor: scale) == nil
        } ?? false
        if wantedHeight <= whole, !wouldCover { return fit(.alongEdge, whole) }
        if max(below, above) >= usefulHeight { return below >= above ? fit(.below, below) : fit(.above, above) }
        return fit(.alongEdge, whole)
    }

    /// The left edge of a panel `width` unzoomed points wide, in drawn points: on the left edge of
    /// the anchor, or its right edge on that of the anchor, and always inside the page.
    static func leading(anchor: CGRect, width: CGFloat, surface: CGSize, factor: CGFloat,
                        alignsTrailing: Bool = false) -> CGFloat {
        let wanted = alignsTrailing ? anchor.maxX - width * factor : anchor.minX
        let edge = margin * factor
        return min(max(wanted, edge), max(edge, surface.width - edge - width * factor))
    }

    /// The left edge of a panel along the edge of the page, which covers the height of its trigger:
    /// right of the anchor, else left of it, so what opened the panel stays in sight. Where the page
    /// holds neither, the panel stands as `leading` puts it. `anchor` and `surface` are drawn points
    /// and `width` is unzoomed.
    static func besideLeading(anchor: CGRect, width: CGFloat, surface: CGSize, factor: CGFloat,
                              alignsTrailing: Bool = false) -> CGFloat {
        sideLeading(anchor: anchor, width: width, surface: surface, factor: factor)
            ?? leading(anchor: anchor, width: width, surface: surface, factor: factor, alignsTrailing: alignsTrailing)
    }

    /// The left edge of a panel right of the anchor, else left of it, in drawn points. Nil where
    /// the page holds it on neither side.
    private static func sideLeading(anchor: CGRect, width: CGFloat, surface: CGSize, factor: CGFloat) -> CGFloat? {
        let after = anchor.maxX + gap * factor
        if after + width * factor <= surface.width - margin * factor { return after }
        let before = anchor.minX - (gap + width) * factor
        return before >= margin * factor ? before : nil
    }

    /// The width a panel that asks for `wanted` unzoomed points draws at: never more than the page
    /// less its margin on both sides.
    static func drawnWidth(_ wanted: CGFloat, surface: CGSize, factor: CGFloat) -> CGFloat {
        min(wanted, max(surface.width / max(factor, 0.01) - 2 * margin, 0))
    }
}

// MARK: - 5. PAGE PANEL
/// A menu or a small form over the page that opened it. Put it in an overlay that covers the whole
/// page, not the list inside it, and pass the frame of the row or chip in that overlay. It knows
/// the room, closes on a click outside, owns the keys of the window while it is open and gives the
/// caret back when it goes. A list of commands uses `TranscriberPageMenu`, which adds its keys.
struct TranscriberPagePanel<Panel: View>: View {
    let anchor: CGRect
    /// The width of the panel and the height it takes with every row, in unzoomed points. A page
    /// too narrow for the width holds the panel to less, which it reads from
    /// `transcriberPagePanelWidth`.
    let width: CGFloat
    let wantedHeight: CGFloat
    var alignsTrailing = false
    /// False for a panel without a field of its own.
    var hasField = true
    /// True for a list that someone filters by typing on in the text behind it.
    var keepsTextFocus = false
    var takesSideArrows = false
    var takesDelete = false
    /// True where what opened the panel has to stay in sight and is too wide to stand beside, such
    /// as a row of a note.
    var keepsTriggerClear = false
    let onKey: (TranscriberListCommand) -> Bool
    let onDismiss: () -> Void
    /// The panel, which gets the most height it may take in unzoomed points.
    @ViewBuilder let panel: (CGFloat) -> Panel
    @Environment(\.transcriberZoomExempt) private var exempt
    @State private var panelFrame: CGRect = .zero
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    /// The keys a text behind the panel gives up.
    private static var textKeys: Set<TranscriberShortcut> { [.upArrow, .downArrow, .returnKey, .escape] }

    var body: some View {
        GeometryReader { page in
            // A panel of a floating surface has no page bar over it.
            let reserve = exempt ? 0 : TranscriberPagePanelLayout.topReserve(surfaceMinY: page.frame(in: .global).minY,
                                                                            factor: m.factor)
            let drawn = TranscriberPagePanelLayout.drawnWidth(width, surface: page.size, factor: m.factor)
            let fit = TranscriberPagePanelLayout.fit(anchor: anchor, surface: page.size, wantedHeight: wantedHeight,
                                                     factor: m.factor, topReserve: reserve,
                                                     clearingWidth: keepsTriggerClear ? drawn : nil)
            let leading = fit.side == .alongEdge
                ? TranscriberPagePanelLayout.besideLeading(anchor: anchor, width: drawn, surface: page.size,
                                                           factor: m.factor, alignsTrailing: alignsTrailing)
                : TranscriberPagePanelLayout.leading(anchor: anchor, width: drawn, surface: page.size,
                                                     factor: m.factor, alignsTrailing: alignsTrailing)
            ZStack(alignment: .topLeading) {
                TranscriberOverlayDismissLayer(isActive: true, triggers: [.outsideClick],
                                               protectedFrame: { _ in panelFrame }, onDismiss: { _ in onDismiss() })
                    .accessibilityHidden(true)
                panel(fit.maximumHeight)
                    .environment(\.transcriberPagePanelWidth, drawn)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { panelFrame = $0 }
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { onDismiss() }
                    .padding(.leading, leading)
                    .padding(fit.side == .below ? .top : .bottom,
                             inset(fit.side, page: page.size, topReserve: reserve))
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: fit.side == .below ? .topLeading : .bottomLeading)
            }
            .coordinateSpace(name: Self.space)
        }
        .background(TranscriberOverlayFocusKeeper(releasesFocus: !hasField && !keepsTextFocus)
            .accessibilityHidden(true))
        .transcriberKeyMonitor(isActive: true, editorShortcuts: keepsTextFocus ? Self.textKeys : [.escape],
                               takesSideArrows: takesSideArrows, takesDelete: takesDelete,
                               ownsKeys: true) { command, _ in onKey(command) }
    }

    private static var space: String { "pagePanel" }

    /// The distance from the edge the panel is held at, so it grows and shrinks at its far end.
    private func inset(_ side: TranscriberPagePanelLayout.Side, page: CGSize, topReserve: CGFloat) -> CGFloat {
        let shown = TranscriberPagePanelLayout.kept(anchor: anchor, surface: page, factor: m.factor,
                                                    topReserve: topReserve)
        switch side {
        case .below: return shown.maxY + m.rem(TranscriberPagePanelLayout.gap)
        case .above: return page.height - shown.minY + m.rem(TranscriberPagePanelLayout.gap)
        case .alongEdge: return m.rem(TranscriberPagePanelLayout.margin)
        }
    }
}

extension EnvironmentValues {
    /// The width the page panel around a view draws at, in unzoomed points.
    @Entry var transcriberPagePanelWidth: CGFloat = .infinity
}

/// Hands its content the width of the page panel around it.
private struct TranscriberPagePanelWidthReader<Content: View>: View {
    @Environment(\.transcriberPagePanelWidth) private var width
    @ViewBuilder let content: (CGFloat) -> Content

    var body: some View { content(width) }
}

// MARK: - 6. PAGE MENU
/// A list of commands over the page that opened it, with the whole keyboard of a menu: one row is
/// marked from the start, the arrows move the mark, Return runs it, typing filters, a shown key
/// runs its row, and Escape or a click outside closes.
struct TranscriberPageMenu: View {
    let anchor: CGRect
    let sections: [TranscriberActionSection]
    /// Open it with `open()`, which also clears the filter of the last time.
    @Binding var state: TranscriberActionPanelState
    var width: CGFloat = TranscriberListMetrics.actionPanelWidth
    var alignsTrailing = false
    var placeholder = "Search actions…"
    var queryLabel = "Search for actions"
    var emptyMessage = TranscriberActionPanelEmpty.defaultMessage
    var header: AnyView? = nil
    /// False for a short choice, such as three dates.
    var showsFilterField = true
    /// True where what opened the menu has to stay in sight, so the panel stands beside it or
    /// scrolls on the larger side instead of covering it.
    var keepsTriggerClear = false
    /// Runs a chosen row. Nil runs the action of the row itself.
    var onRun: ((TranscriberAction) -> Void)? = nil
    /// Called once when the menu closes, whatever closed it.
    var onClose: () -> Void = {}
    @State private var hasTyped = false

    var body: some View {
        if state.isOpen {
            TranscriberPagePanel(
                anchor: anchor, width: width, wantedHeight: wantedHeight, alignsTrailing: alignsTrailing,
                hasField: showsField,
                takesSideArrows: state.query.isEmpty, takesDelete: !hasTyped, keepsTriggerClear: keepsTriggerClear,
                onKey: { answer($0) }, onDismiss: { state.close() }
            ) { maximumHeight in
                TranscriberPagePanelWidthReader { pageWidth in
                    TranscriberActionPanel(
                        pageTitle: state.pageTitle, sections: state.visibleSections(root: sections),
                        selectedID: state.selectedID(root: sections), query: $state.query, placeholder: placeholder,
                        width: min(width, pageWidth), header: header, queryLabel: queryLabel, emptyMessage: emptyMessage,
                        showsFilterField: showsField, onBack: { state.back() }, maximumHeight: maximumHeight,
                        onHover: { state.selection = $0 }, listedSections: state.currentSections(root: sections),
                        onRun: { choose($0) })
                }
            }
            .onChange(of: state.query) { _, query in
                state.selection = nil
                if !query.isEmpty { hasTyped = true }
            }
            .onDisappear {
                hasTyped = false
                onClose()
            }
        }
    }

    private var showsField: Bool { showsFilterField && state.pages.last?.filtersPage != false }

    /// The first list decides the side, so a filter or a page never throws the menu to the other.
    private var wantedHeight: CGFloat {
        TranscriberMenuPanelLayout.estimatedHeight(sections: sections, variant: showsFilterField ? .listWithField : .list,
                                                   roomCap: TranscriberPagePanelLayout.tallest)
            + (header == nil ? 0 : TranscriberContextMenuLayout.headerHeight)
    }

    private func choose(_ action: TranscriberAction) {
        let section = state.visibleSections(root: sections).first { section in
            section.actions.contains { $0.id == action.id }
        }
        if let chosen = state.choose(action, in: section) { perform(chosen) }
    }

    private func answer(_ command: TranscriberListCommand) -> Bool {
        switch state.handle(command, root: sections) {
        case .ignored: return false
        case .used: return true
        case .run(let action): perform(action)
        case .alternate(let alternate): alternate.perform()
        }
        return true
    }

    private func perform(_ action: TranscriberAction) {
        if let onRun { onRun(action) } else { action.perform() }
    }
}
