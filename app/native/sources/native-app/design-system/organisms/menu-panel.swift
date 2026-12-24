// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Menu Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The Menu panel v2: one behaviour model, one placement rule, one accessibility tree and one
// floating host for every list, pop-up, pull-down, context menu and status panel in the app.
// MARK: - 1. IMPORTS
import AppKit
import Observation
import SwiftUI

// MARK: - 2. REQUEST AND VARIANT
/// The four shapes of Menu panel. Command-K stays in its window; the other three are hosted by
/// the floating panel so a menu can cross a window edge as a native one does.
enum TranscriberMenuPanelVariant: String, CaseIterable, Sendable {
    case commandK
    case context
    case list
    case listWithField

    /// The variant a pull-down trigger opens: List with a field when the trigger carries a
    /// placeholder, footer or tip, and the plain List variant otherwise.
    static func resolved(placeholder: String, footer: String?, notice: Bool) -> TranscriberMenuPanelVariant {
        (placeholder != "Search actions…" || footer != nil || notice) ? .listWithField : .list
    }

    var hasFilterField: Bool { self != .list }
    var width: CGFloat {
        switch self {
        case .commandK, .context: return TranscriberListMetrics.actionPanelWidth
        case .list: return TranscriberListMetrics.menuListMaxWidth
        case .listWithField: return TranscriberListMetrics.menuListWithFieldWidth
        }
    }
}

/// One request to show a Menu panel: its sections, the variant, the initial row and the copy.
struct TranscriberMenuPanelRequest: Identifiable {
    let id = UUID()
    var title: String
    var sections: [TranscriberActionSection]
    var variant: TranscriberMenuPanelVariant
    /// The row highlighted on open, such as the chosen row of a pop-up button.
    var selectedID: String? = nil
    var placeholder: String = "Search actions…"
    var footer: String? = nil
    /// A fixed width in unzoomed points. A list fits its content when nil.
    var width: CGFloat? = nil
    /// The trigger's width in unzoomed points, which a list is never narrower than.
    var triggerWidth: CGFloat = 0
    var queryLabel: String = "Search for actions"
    /// What the empty list says, naming what was searched, such as "No matching skills".
    var emptyMessage: String = TranscriberActionPanelEmpty.defaultMessage
    var notice: TranscriberActionPanelNotice? = nil
    /// A fixed footer of clickable actions, such as the skills menu's Manage control.
    var footerActions: AnyView? = nil
    /// Whether the first section header is drawn. A pull-down keeps every header; a context
    /// panel names the item with its first header and drops the later ones.
    var keepsSectionTitles: Bool = true
    var header: AnyView? = nil
    /// True for a menu that opens from a floating surface, such as a call notice. It keeps the size
    /// of 100 percent like the surface it hangs from, whatever the zoom of the window.
    var staysActualSize = false
    var onClose: (() -> Void)? = nil

    /// The scale the panel is drawn, measured and placed at.
    @MainActor var metrics: TranscriberMetrics { staysActualSize ? .fixed : .live }
}

/// Where a hosted panel attaches.
enum TranscriberMenuPanelAnchor: Equatable {
    /// A pull-down: below the trigger, left edges aligned, flipping above when there is no room.
    /// `alignsTrailing` lines up the right edges instead, for a trigger at the end of its row.
    case list(trigger: CGRect, alignsTrailing: Bool = false)
    /// A pop-up: the chosen row sits over the trigger and its title lines up with the trigger's.
    case popUp(trigger: CGRect, chosenRowOffsetFromTop: CGFloat, titleInset: CGFloat)
    /// A context menu: top-left corner at the pointer, in screen coordinates.
    case pointer(CGPoint)
    /// The status panel: top edge 4 points under the menu bar, left aligned with the button.
    case statusButton(button: CGRect)
}

extension TranscriberElevation {
    /// The clear rim a window keeps around a panel that floats at the overlay step. It is as far as
    /// the shadow reaches, blur and drop together, so the shadow fades out inside the window instead
    /// of ending on its edge. Every host of a floating panel reads it, and one that opens from a
    /// floating surface passes `.fixed`, as its shadow does.
    static func windowMargin(_ metrics: TranscriberMetrics) -> CGFloat {
        metrics.rem(overlay.radius + overlay.y)
    }
}

/// Where a panel landed, and whether it flipped to stay inside the visible frame.
struct TranscriberMenuPanelFrame: Equatable {
    let origin: CGPoint
    let size: CGSize
    let flippedAbove: Bool
    let flippedLeft: Bool

    /// The window around the panel, with the clear rim its shadow needs.
    func windowFrame(shadowMargin: CGFloat) -> CGRect {
        CGRect(origin: origin, size: size).insetBy(dx: -shadowMargin, dy: -shadowMargin)
    }
}

// MARK: - 3. PLACEMENT
/// The numbers a Menu panel places by: the list widths, the gap to a trigger and the screen
/// margin, shared by every trigger and the floating host.
enum TranscriberMenuPanelLayout {
    static let gap: CGFloat = 4
    static let margin: CGFloat = 8
    static let statusGap: CGFloat = 4
    static let listMinWidth: CGFloat = 220
    static let listMaxWidth: CGFloat = 330
    static let listWithFieldWidth: CGFloat = 260
    /// The most a panel grows to for a long name. A description wraps at 330, a name is one line.
    static let listNameMaxWidth: CGFloat = TranscriberListMetrics.describedPanelWidth

    /// These sections and every page under them, whose rows the panel shows at the same width.
    static func withPages(_ sections: [TranscriberActionSection]) -> [TranscriberActionSection] {
        sections + TranscriberActionPanelLogic.flattened(sections).flatMap { action in
            withPages(action.detail?.sections ?? []) + withPages(action.children ?? [])
        }
    }

    /// The fitted width of a list: content estimate clamped to 220 and 330, never narrower than
    /// its trigger, or the caller's fixed width when it gives one. Only a long name takes it past
    /// 330, up to 440.
    static func listWidth(sections: [TranscriberActionSection], width: CGFloat?, triggerWidth: CGFloat) -> CGFloat {
        if let width, width > 0 { return width }
        let showsMark = TranscriberActionPanelLogic.showsMarkColumn(sections)
        var widest: CGFloat = 0
        var widestName: CGFloat = 0
        for action in TranscriberActionPanelLogic.flattened(sections) {
            let title = CGFloat(action.title.count) * 7.2
            let value = CGFloat(action.valueText?.count ?? 0) * 6.6
            let trailing: CGFloat
            if action.children != nil || action.detail != nil {
                trailing = 22
            } else if action.shortcut != nil {
                trailing = 38
            } else {
                trailing = 0
            }
            let icon: CGFloat = action.symbol.isEmpty ? 0 : 15 + 10
            let edges = 10 + 10 + (showsMark ? 20 : 0) + icon + 12
            // A described row draws its value on the title line, behind a spacer and an accessory slot.
            let gap: CGFloat = action.subtitle == nil ? 10 : 38
            let detail = CGFloat(action.subtitle?.count ?? 0) * 6.2
            let name = edges + title + (value > 0 ? value + gap : 0) + trailing
            widestName = max(widestName, name)
            widest = max(widest, name, edges + detail)
        }
        for section in sections {
            if let title = section.title, !title.isEmpty {
                widest = max(widest, CGFloat(title.count) * 6.4 + 26)
            }
        }
        let floor = max(listMinWidth, min(triggerWidth, listMaxWidth))
        return max(min(max(widest, floor), listMaxWidth), min(widestName, listNameMaxWidth))
    }

    /// The estimated height of a panel before it is measured, so the first placement is right.
    static func estimatedHeight(sections: [TranscriberActionSection], variant: TranscriberMenuPanelVariant,
                                pageTitle: String? = nil, hasNotice: Bool = false,
                                roomCap: CGFloat? = nil) -> CGFloat {
        let actions = TranscriberActionPanelLogic.flattened(sections)
        let cap = TranscriberActionPanelLogic.listHeight(
            maximumHeight: nil, roomCap: roomCap, showsFilterField: variant.hasFilterField,
            hasBackRow: pageTitle != nil, hasPreview: actions.contains { $0.preview != nil }, footerReserved: 0,
            noticeReserved: hasNotice ? TranscriberListMetrics.actionPanelNoticeHeight : 0)
        let scroll = TranscriberActionPanelLogic.estimatedListHeight(of: sections, cap: cap)
        let field = variant.hasFilterField ? TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline : 0
        let back = pageTitle == nil ? 0 : TranscriberListMetrics.menuBackRowHeight
        let extra = (hasNotice ? TranscriberListMetrics.actionPanelNoticeHeight : 0)
            + (actions.contains { $0.preview != nil } ? TranscriberListMetrics.actionPanelPreviewHeight : 0)
        return field + back + scroll + extra
    }

    /// The room a panel leaves to the edge, in unzoomed points. A menu at the pointer is a context
    /// menu and keeps the wider room of one.
    private static func edge(for anchor: TranscriberMenuPanelAnchor) -> CGFloat {
        if case .pointer = anchor { return TranscriberContextMenuLayout.margin }
        return margin
    }

    /// The height a hosted panel may take in unzoomed points: the room between its anchor and
    /// the edge of the window that opened it, on screen. A panel at the pointer or over its
    /// trigger slides along the edge, so it has the window's whole height.
    static func room(for anchor: TranscriberMenuPanelAnchor, visibleFrame: CGRect, parentFrame: CGRect?,
                     zoom: CGFloat = 1) -> CGFloat {
        let scale = max(zoom, 0.01)
        var bounds = visibleFrame
        if let parentFrame, parentFrame.intersects(visibleFrame) { bounds = parentFrame.intersection(visibleFrame) }
        let height: CGFloat
        switch anchor {
        case .list(let trigger, _):
            height = max(trigger.minY - bounds.minY, bounds.maxY - trigger.maxY) - (gap + margin) * scale
        case .popUp, .pointer:
            height = bounds.height - 2 * edge(for: anchor) * scale
        case .statusButton(let button):
            height = button.minY - bounds.minY - (statusGap + margin) * scale
        }
        return max(height, 0) / scale
    }

    /// The part of the screen's visible frame a menu keeps inside: its window, where the window
    /// has room for a list worth reading. Nil for a smaller one, such as a floating card, whose
    /// menu takes the screen as a native one does.
    static func windowBounds(for anchor: TranscriberMenuPanelAnchor, visibleFrame: CGRect, parentFrame: CGRect?,
                             zoom: CGFloat = 1) -> CGRect? {
        guard let parentFrame, parentFrame.intersects(visibleFrame) else { return nil }
        let bounds = parentFrame.intersection(visibleFrame)
        let inside = room(for: anchor, visibleFrame: bounds, parentFrame: nil, zoom: zoom)
        return inside >= TranscriberPagePanelLayout.usefulHeight ? bounds : nil
    }

    /// The room the list of a hosted panel is cut to, in unzoomed points. A panel that leaves its
    /// window keeps the shared list height, so it passes nil unless even the screen is short of it.
    static func roomCap(for anchor: TranscriberMenuPanelAnchor, visibleFrame: CGRect, parentFrame: CGRect?,
                        windowBounds: CGRect?, zoom: CGFloat = 1) -> CGFloat? {
        if let windowBounds {
            return room(for: anchor, visibleFrame: visibleFrame, parentFrame: windowBounds, zoom: zoom)
        }
        let screen = room(for: anchor, visibleFrame: visibleFrame, parentFrame: nil, zoom: zoom)
        let tallestShared = TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline
            + TranscriberListMetrics.actionPanelBackRowHeight + TranscriberListMetrics.actionPanelScrollCap
        return parentFrame != nil && screen >= tallestShared ? nil : screen
    }

    /// The rectangle an anchor attaches to in screen coordinates, used to choose its screen.
    static func anchorRect(_ anchor: TranscriberMenuPanelAnchor) -> CGRect {
        switch anchor {
        case .list(let trigger, _), .popUp(let trigger, _, _): return trigger
        case .pointer(let point): return CGRect(origin: point, size: .zero)
        case .statusButton(let button): return button
        }
    }

    /// The visible frame of the screen holding the anchor: the screen whose frame holds the
    /// anchor's center, else one intersecting it, else the parent window's screen, else the
    /// main screen. Screens arrive as pairs so a test pins a multi-display layout without
    /// owning real displays.
    static func visibleFrame(
        for anchor: TranscriberMenuPanelAnchor,
        screens: [(frame: CGRect, visibleFrame: CGRect)],
        parentVisibleFrame: CGRect?
    ) -> CGRect {
        let rect = anchorRect(anchor)
        let probe = CGPoint(x: rect.midX, y: rect.midY)
        let match = screens.first { $0.frame.contains(probe) }
            ?? screens.first { $0.frame.intersects(rect) }
        return match?.visibleFrame ?? parentVisibleFrame
            ?? screens.first?.visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
    }

    /// Places a panel of `panelSize` against its anchor inside `visibleFrame`, which is the screen's
    /// visible frame or the part of it a menu keeps to. A list goes below its trigger if it fits,
    /// else above if it fits there, else on the side with more room. The gap, margin and pop-up
    /// row offsets are unzoomed points, scaled by `zoom` so the rows line up with the trigger at
    /// every zoom step.
    static func place(anchor: TranscriberMenuPanelAnchor, panelSize: CGSize, visibleFrame: CGRect,
                      zoom: CGFloat = 1) -> TranscriberMenuPanelFrame {
        let scale = max(zoom, 0.01)
        let gap = Self.gap * scale
        let margin = edge(for: anchor) * scale
        let statusGap = Self.statusGap * scale
        let width = panelSize.width
        let height = panelSize.height
        let minX = visibleFrame.minX + margin
        let maxX = max(minX, visibleFrame.maxX - margin - width)
        let minY = visibleFrame.minY + margin
        let maxY = max(minY, visibleFrame.maxY - margin - height)
        var origin = CGPoint.zero
        var flippedAbove = false
        var flippedLeft = false
        switch anchor {
        case .list(let trigger, let alignsTrailing):
            let above = trigger.maxY + gap
            let roomBelow = trigger.minY - gap - minY
            let roomAbove = visibleFrame.maxY - margin - above
            if height <= roomBelow || (height > roomAbove && roomBelow >= roomAbove) {
                origin.y = trigger.minY - gap - height
            } else {
                origin.y = above
                flippedAbove = true
            }
            origin.y = min(max(origin.y, minY), maxY)
            origin.x = alignsTrailing ? trigger.maxX - width : trigger.minX
            if origin.x > maxX { origin.x = maxX; flippedLeft = true }
            if origin.x < minX { origin.x = minX }
        case .popUp(let trigger, let offset, let titleInset):
            let scaledOffset = offset * scale
            let scaledTitleInset = titleInset * scale
            origin.y = trigger.midY + scaledOffset - height
            if origin.y < minY { origin.y = minY; flippedAbove = true }
            origin.y = min(origin.y, maxY)
            // The trigger title opens 10 points inside the trigger. Shifting the panel so the
            // row title lands on the same x lines the two titles up.
            origin.x = trigger.minX + popUpTriggerTitleInset * scale - scaledTitleInset
            if origin.x < minX { origin.x = minX; flippedLeft = true }
            if origin.x > maxX { origin.x = maxX; flippedLeft = true }
        case .pointer(let point):
            origin.x = point.x
            origin.y = point.y - height
            if origin.x > maxX { origin.x = maxX; flippedLeft = true }
            if origin.x < minX { origin.x = minX }
            if origin.y < minY { origin.y = minY; flippedAbove = true }
            origin.y = min(origin.y, maxY)
        case .statusButton(let button):
            let top = button.minY - statusGap
            origin.y = top - height
            if origin.y < minY { origin.y = minY; flippedAbove = true }
            origin.y = min(origin.y, maxY)
            origin.x = button.minX - TranscriberListMetrics.actionPanelPadding * scale
            if origin.x > maxX { origin.x = maxX; flippedLeft = true }
            if origin.x < minX { origin.x = minX }
        }
        return TranscriberMenuPanelFrame(origin: origin, size: panelSize, flippedAbove: flippedAbove, flippedLeft: flippedLeft)
    }

    /// The same panel at another height, after a filter, a page or new rows changed its list. The
    /// edge at the trigger stays where it is, so a panel above its trigger shrinks from the top.
    /// One that would leave the screen moves along the edge.
    static func resized(_ frame: TranscriberMenuPanelFrame, to height: CGFloat, anchor: TranscriberMenuPanelAnchor,
                        visibleFrame: CGRect, zoom: CGFloat = 1) -> TranscriberMenuPanelFrame {
        let margin = edge(for: anchor) * max(zoom, 0.01)
        var hangsAbove = false
        if case .list = anchor { hangsAbove = frame.flippedAbove }
        let minY = visibleFrame.minY + margin
        let maxY = max(minY, visibleFrame.maxY - margin - height)
        let wanted = hangsAbove ? frame.origin.y : frame.origin.y + frame.size.height - height
        return TranscriberMenuPanelFrame(origin: CGPoint(x: frame.origin.x, y: min(max(wanted, minY), maxY)),
                                         size: CGSize(width: frame.size.width, height: height),
                                         flippedAbove: frame.flippedAbove, flippedLeft: frame.flippedLeft)
    }

    /// Where the chosen row of a pop-up shows once its list scrolled to it, from the top of the
    /// panel. A row that ends above the fold keeps its place. The list centers any other one, so
    /// the panel still opens with that row over its trigger.
    static func shownRowOffset(_ offset: CGFloat, sections: [TranscriberActionSection], cap: CGFloat) -> CGFloat {
        let edges = TranscriberActionPanelLogic.rowEdges(of: sections)
        let fit = TranscriberActionPanelLogic.listFit(edges: edges, cap: cap)
        guard fit.continues, let last = edges.last, let bottom = edges.first(where: { $0 >= offset }),
              bottom > fit.rowsHeight else { return offset }
        // At the end of the list the rows also take the More below line's place.
        let end = max(last + TranscriberListMetrics.actionPanelPadding - TranscriberActionPanelLogic.viewportHeight(fit, showsListEnd: true), 0)
        return offset - min(max(offset - fit.rowsHeight / 2, 0), end)
    }

    /// The trigger's title inset, which a pop-up panel's row title lines up with.
    static let popUpTriggerTitleInset: CGFloat = 10

    /// The offset from the top of a panel to the middle of the chosen row, for a pop-up whose
    /// chosen row sits over the trigger.
    static func chosenRowOffsetFromTop(rowIndex: Int, showsMarkColumn: Bool, hasField: Bool = false,
                                      hasHeader: Bool = false, extraHeight: CGFloat = 0) -> CGFloat {
        let field = hasField ? TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline : 0
        let header = hasHeader ? TranscriberContextMenuLayout.headerHeight : 0
        let top = field + TranscriberListMetrics.actionPanelPadding + header + extraHeight
        return top + CGFloat(max(rowIndex, 0)) * TranscriberListMetrics.actionPanelRowHeight
            + TranscriberListMetrics.actionPanelRowHeight / 2
    }

    /// The distance from a pop-up panel's left edge to its row title: panel padding, row
    /// padding, the optional mark column and gap, and the icon slot and gap when rows draw one.
    static func popUpTitleOffset(showsMarkColumn: Bool, showsIcons: Bool = true) -> CGFloat {
        6 + 10 + (showsMarkColumn ? 20 : 0) + (showsIcons ? 15 + 10 : 0)
    }

    /// Whether a panel's rows draw the icon slot. A row with no symbol leaves it out.
    static func showsIcons(_ sections: [TranscriberActionSection]) -> Bool {
        TranscriberActionPanelLogic.flattened(sections).contains { !$0.symbol.isEmpty }
    }
}

extension TranscriberListMetrics {
    /// The list variants' widths and the back row height.
    static let menuListMinWidth: CGFloat = TranscriberMenuPanelLayout.listMinWidth
    static let menuListMaxWidth: CGFloat = TranscriberMenuPanelLayout.listMaxWidth
    static let menuListWithFieldWidth: CGFloat = TranscriberMenuPanelLayout.listWithFieldWidth
    static let menuBackRowHeight: CGFloat = 28
}

// MARK: - 4. KEYBOARD
/// What a key press means to an open Menu panel.
enum TranscriberMenuPanelKey: Equatable {
    case moveUp, moveDown, first, last, pageUp, pageDown
    case activate, openPage, back
    case keyEquivalent(TranscriberShortcut)
    case typeCharacter(String)
    case ignored
}

/// The full keyboard table of the Menu panel: wrap at both ends, Option arrows, Home, End,
/// Page Up and Page Down, Return, Enter, Space, Right and Left for pages, Escape and Command-.,
/// Tab ignored, a row's shown key equivalent, and type-to-select on a list without a field.
enum TranscriberMenuPanelKeyboard {
    static func interpret(shortcut: TranscriberShortcut, variant: TranscriberMenuPanelVariant,
                          fieldFocused: Bool, queryIsEmpty: Bool) -> TranscriberMenuPanelKey? {
        if shortcut.key == .tab { return .ignored }
        let plainModifiers = shortcut.modifiers.isEmpty
        if shortcut.key == .upArrow {
            if shortcut.modifiers == [.option] { return .first }
            if plainModifiers { return .moveUp }
            return nil
        }
        if shortcut.key == .downArrow {
            if shortcut.modifiers == [.option] { return .last }
            if plainModifiers { return .moveDown }
            return nil
        }
        if shortcut.key == .home, plainModifiers { return .first }
        if shortcut.key == .end, plainModifiers { return .last }
        if shortcut.key == .pageUp, plainModifiers { return .pageUp }
        if shortcut.key == .pageDown, plainModifiers { return .pageDown }
        if shortcut.key == .escape, plainModifiers { return .back }
        if shortcut.key == .character("."), shortcut.modifiers == [.command] { return .back }
        if shortcut.key == .returnKey, plainModifiers { return .activate }
        if shortcut.key == .character(" "), plainModifiers {
            return fieldFocused ? nil : .activate
        }
        if shortcut.key == .rightArrow, plainModifiers {
            return (!variant.hasFilterField || !fieldFocused || queryIsEmpty) ? .openPage : nil
        }
        // The key a row shows, such as Delete, runs that row until a field edits text with it.
        if shortcut.key == .delete, plainModifiers {
            return fieldFocused ? nil : .keyEquivalent(shortcut)
        }
        if shortcut.key == .leftArrow, plainModifiers {
            return (!variant.hasFilterField || !fieldFocused || queryIsEmpty) ? .back : nil
        }
        if shortcut.modifiers.intersection([.command, .control, .option]).isEmpty,
           case .character(let character) = shortcut.key, character.count == 1,
           character != " ", character != "." {
            return fieldFocused ? nil : .typeCharacter(character)
        }
        if !shortcut.modifiers.isEmpty {
            return .keyEquivalent(shortcut)
        }
        return nil
    }
}

// MARK: - 5. ACCESSIBILITY
/// The menu roles SwiftUI cannot express, built as a plain tree so a test can walk it and the
/// AppKit host can mirror it into NSAccessibilityElement children.
enum TranscriberMenuAccessibilityBuilder {
    struct Node: Equatable {
        /// "menu", "menuItem" or "staticText".
        let role: String
        let label: String
        let isEnabled: Bool
        /// "✓" when on, "–" when mixed, nil otherwise.
        let markChar: String?
        let hasSubmenu: Bool
        let shortcut: String?
        let children: [Node]
    }

    static func markChar(_ mark: TranscriberActionMark) -> String? {
        switch mark {
        case .on: return "✓"
        case .mixed: return "–"
        case .off, .none: return nil
        }
    }

    static func rows(_ sections: [TranscriberActionSection]) -> [Node] {
        var nodes: [Node] = []
        for section in sections {
            if let title = section.title, !title.isEmpty {
                nodes.append(Node(role: "staticText", label: title, isEnabled: true, markChar: nil,
                                  hasSubmenu: false, shortcut: nil, children: []))
            }
            for action in section.actions {
                let submenu = pageRows(for: action)
                nodes.append(Node(role: "menuItem", label: action.title, isEnabled: action.isEnabled,
                                  markChar: markChar(TranscriberActionPanelLogic.mark(of: action)),
                                  hasSubmenu: !submenu.isEmpty, shortcut: action.shortcut?.label,
                                  children: submenu))
            }
        }
        return nodes
    }

    /// The page rows under a row with children, as one submenu node so VoiceOver says "submenu".
    static func pageRows(for action: TranscriberAction) -> [Node] {
        if let detail = action.detail {
            return [Node(role: "menu", label: detail.title, isEnabled: true, markChar: nil,
                         hasSubmenu: false, shortcut: nil, children: rows(detail.sections))]
        }
        if let children = action.children {
            let pageTitle = action.title.replacingOccurrences(of: "…", with: "")
            return [Node(role: "menu", label: pageTitle, isEnabled: true, markChar: nil,
                         hasSubmenu: false, shortcut: nil, children: rows(children))]
        }
        return []
    }

    static func tree(title: String, sections: [TranscriberActionSection], pageTitle: String? = nil,
                     parentTitle: String? = nil) -> Node {
        var nodes: [Node] = []
        if let pageTitle {
            nodes.append(Node(role: "menuItem", label: "Back to \(parentTitle ?? pageTitle)", isEnabled: true,
                              markChar: nil, hasSubmenu: false, shortcut: nil, children: []))
        }
        nodes.append(contentsOf: rows(sections))
        return Node(role: "menu", label: pageTitle ?? title, isEnabled: true, markChar: nil,
                    hasSubmenu: false, shortcut: nil, children: nodes)
    }
}

/// One focusable menu item of the accessibility tree. Press runs the app's own row handler.
final class TranscriberAccessibilityMenuItem: NSAccessibilityElement {
    var onPress: (() -> Void)?
    /// The AXMenuItemMarkChar and AXMenuItemCmdChar values. The current SDK no longer exposes
    /// their setters, so the menu publishes the mark as its value and keeps these for VoiceOver
    /// bridges that read them.
    private(set) var menuItemMarkChar: String?
    private(set) var menuItemCmdChar: String?
    private var rowChildren: [NSAccessibilityElement] = []
    private var rowEnabled = true

    override func accessibilityPerformPress() -> Bool {
        onPress?()
        return onPress != nil
    }

    override func accessibilityChildren() -> [Any]? {
        rowChildren.isEmpty ? nil : rowChildren
    }

    override func isAccessibilityEnabled() -> Bool {
        rowEnabled
    }

    func configure(node: TranscriberMenuAccessibilityBuilder.Node, parent: AnyObject?) {
        setAccessibilityRole(node.role == "staticText" ? .staticText : .menuItem)
        setAccessibilityLabel(node.label)
        rowEnabled = node.isEnabled
        setAccessibilityEnabled(node.isEnabled)
        menuItemMarkChar = node.markChar
        menuItemCmdChar = node.shortcut
        if let mark = node.markChar { setAccessibilityValue(mark) }
        if let shortcut = node.shortcut { setAccessibilityHelp(shortcut) }
        setAccessibilityParent(parent)
        rowChildren = node.children.map { child in
            let element = TranscriberAccessibilityMenuItem()
            element.configure(node: child, parent: self)
            return element
        }
    }
}

/// The AppKit accessibility layer over the hosted Menu panel: a real menu role, one menu item
/// per row with its mark character, a submenu for a row with a page, and static section headers.
final class TranscriberMenuPanelAccessibilityView: NSView {
    private var elements: [NSAccessibilityElement] = []
    private var menuTitle = "Actions"

    func apply(title: String, sections: [TranscriberActionSection], pageTitle: String? = nil,
               parentTitle: String? = nil, onRun: @escaping (TranscriberAction) -> Void,
               onBack: @escaping () -> Void) {
        let tree = TranscriberMenuAccessibilityBuilder.tree(title: title, sections: sections,
                                                       pageTitle: pageTitle, parentTitle: parentTitle)
        menuTitle = tree.label
        var actionIterator = TranscriberActionPanelLogic.flattened(sections).makeIterator()
        elements = tree.children.map { node in
            let element = TranscriberAccessibilityMenuItem()
            element.configure(node: node, parent: self)
            if node.label.hasPrefix("Back to ") {
                element.onPress = onBack
            } else if node.role == "menuItem", let action = actionForLabel(node.label, from: &actionIterator) {
                element.onPress = { onRun(action) }
            }
            return element
        }
    }

    /// Pairs a tree row with its action in the flattened order the builder walked.
    private func actionForLabel(_ label: String, from iterator: inout IndexingIterator<[TranscriberAction]>) -> TranscriberAction? {
        while let next = iterator.next() {
            if next.title == label { return next }
        }
        return nil
    }

    override func isAccessibilityElement() -> Bool { true }

    override func accessibilityRole() -> NSAccessibility.Role? { .menu }

    override func accessibilityLabel() -> String? { menuTitle }

    override func accessibilityChildren() -> [Any]? { elements }
}

// MARK: - 6. MODEL
/// The live state of one hosted Menu panel: the page stack, filter, selection, the typed
/// prefix, and the checkbox marks a staying-open section flips in place.
@MainActor
@Observable
final class TranscriberMenuPanelModel {
    var request: TranscriberMenuPanelRequest
    var state = TranscriberActionPanelState()
    var typeToSelect = TranscriberTypeToSelect()
    var contextFieldRevealed = false
    /// The room the host found for this panel, in unzoomed points.
    var roomCap: CGFloat?
    var onLeaf: (TranscriberAction) -> Void = { _ in }
    var onClose: () -> Void = {}
    var onTreeChange: () -> Void = {}
    /// The drawn height of the panel in points, whenever a page, a filter or new rows change it.
    var onHeightChange: (CGFloat) -> Void = { _ in }

    /// The panel's width in unzoomed points. The window keeps the one it opens with, so it is wide
    /// enough for the names of every page and does not follow a later change of the rows.
    let panelWidth: CGFloat

    init(request: TranscriberMenuPanelRequest) {
        self.request = request
        panelWidth = Self.width(of: request)
    }

    var variant: TranscriberMenuPanelVariant { request.variant }

    var showsField: Bool {
        // A page that needs no filter shows the field only while something is typed in it.
        if let page = state.pages.last, !page.filtersPage, state.query.isEmpty { return false }
        switch request.variant {
        case .list: return false
        case .listWithField, .commandK: return true
        case .context:
            return contextFieldRevealed || !state.query.isEmpty || currentSections.contains(where: \.isSearchable)
        }
    }

    private static func width(of request: TranscriberMenuPanelRequest) -> CGFloat {
        if let width = request.width { return width }
        if request.variant == .listWithField { return TranscriberMenuPanelLayout.listWithFieldWidth }
        let list = TranscriberMenuPanelLayout.listWidth(sections: TranscriberMenuPanelLayout.withPages(request.sections),
                                                        width: nil, triggerWidth: request.triggerWidth)
        return request.variant == .list ? list : max(list, TranscriberListMetrics.actionPanelWidth)
    }

    var pageTitle: String? { state.pageTitle }

    var rootTitle: String {
        if !request.keepsSectionTitles, let first = request.sections.first, let title = first.title, !title.isEmpty {
            return title
        }
        return request.title
    }

    var currentSections: [TranscriberActionSection] {
        state.currentSections(root: request.sections)
    }

    var visibleSections: [TranscriberActionSection] {
        TranscriberActionPanelLogic.filtered(currentSections, query: state.query)
    }

    var selectedID: String? {
        let sections = visibleSections
        if let selection = state.selection,
           TranscriberActionPanelLogic.flattened(sections).contains(where: { $0.id == selection && $0.isEnabled }) {
            return selection
        }
        return TranscriberActionPanelLogic.startID(in: sections, isPage: !state.pages.isEmpty, query: state.query)
    }

    func open() {
        state.open()
        state.selection = request.selectedID ?? TranscriberActionPanelLogic.startID(in: request.sections, query: "")
        onTreeChange()
    }

    func setQuery(_ query: String) {
        guard state.query != query else { return }
        state.query = query
        state.selection = nil
        onTreeChange()
    }

    func hover(_ id: String) {
        let sections = visibleSections
        guard TranscriberActionPanelLogic.flattened(sections).contains(where: { $0.id == id && $0.isEnabled }) else { return }
        state.selection = id
    }

    func move(by offset: Int) {
        state.move(by: offset, root: request.sections)
    }

    func run(_ action: TranscriberAction) {
        guard action.isEnabled else { return }
        let section = visibleSections.first { section in section.actions.contains { $0.id == action.id } }
        if action.children != nil {
            _ = state.run(action)
            onTreeChange()
            return
        }
        // A row of a staying-open section runs and leaves the menu up: a check box flips first,
        // and a plain row, such as a voice sample, only runs.
        if let section, section.staysOpen {
            if section.kind == .checkbox { toggleMark(action.id) }
            action.perform()
            onTreeChange()
            return
        }
        onLeaf(action)
    }

    /// Flips one checkbox row in place, for a section that stays open while filters are toggled.
    func toggleMark(_ id: String) {
        for sectionIndex in request.sections.indices {
            if let rowIndex = request.sections[sectionIndex].actions.firstIndex(where: { $0.id == id }) {
                let current = TranscriberActionPanelLogic.mark(of: request.sections[sectionIndex].actions[rowIndex])
                request.sections[sectionIndex].actions[rowIndex].mark = current == .on ? .off : .on
                request.sections[sectionIndex].actions[rowIndex].isChosen = false
            }
        }
    }

    func back() {
        guard !state.pages.isEmpty else {
            closePanel()
            return
        }
        state.back()
        onTreeChange()
    }

    func closePanel() {
        onClose()
    }

    /// Runs one interpreted key. Answers whether the panel used the key.
    @discardableResult
    func handle(_ key: TranscriberMenuPanelKey) -> Bool {
        switch key {
        case .moveUp:
            move(by: -1)
            return true
        case .moveDown:
            move(by: 1)
            return true
        case .first:
            state.moveToFirst(root: request.sections)
            return true
        case .last:
            state.moveToLast(root: request.sections)
            return true
        case .pageUp:
            state.movePage(by: -1, root: request.sections)
            return true
        case .pageDown:
            state.movePage(by: 1, root: request.sections)
            return true
        case .activate:
            guard let selected = selectedID,
                  let action = TranscriberActionPanelLogic.flattened(visibleSections).first(where: { $0.id == selected }) else { return true }
            run(action)
            return true
        case .openPage:
            guard let selected = selectedID,
                  let action = TranscriberActionPanelLogic.flattened(visibleSections).first(where: { $0.id == selected }),
                  action.isEnabled else { return true }
            if let detail = action.detail {
                state.openPage(title: detail.title, sections: detail.sections)
            } else if let children = action.children {
                state.openPage(title: action.title.replacingOccurrences(of: "…", with: ""), sections: children,
                               filtersPage: action.filtersPage)
            }
            onTreeChange()
            return true
        case .back:
            back()
            return true
        case .keyEquivalent(let shortcut):
            if shortcut == MeetingsBottomEdge.actionsShortcut {
                closePanel()
                return true
            }
            // Command-Return runs the highlighted row's secondary command, such as making a
            // model the default, and closes the panel the same way a leaf choice does.
            if shortcut == TranscriberShortcut(key: .returnKey, [.command]),
               let selected = selectedID,
               let action = TranscriberActionPanelLogic.flattened(visibleSections).first(where: { $0.id == selected }),
               action.isEnabled, let alternate = action.alternate {
                closePanel()
                alternate.perform()
                return true
            }
            if let action = TranscriberActionPanelLogic.action(for: shortcut, in: currentSections) {
                run(action)
                return true
            }
            return false
        case .typeCharacter(let character):
            if request.variant != .list, !showsField {
                if state.pages.isEmpty { contextFieldRevealed = true }
                setQuery(character)
                return true
            }
            guard !showsField else { return false }
            let prefix = typeToSelect.typed(character, at: ProcessInfo.processInfo.systemUptime)
            if let match = TranscriberActionPanelLogic.typeSelectMatch(prefix: prefix, in: visibleSections, from: selectedID) {
                state.selection = match
            }
            return true
        case .ignored:
            return true
        }
    }

    /// Replaces the root sections while the panel stays open, as a live status panel does when
    /// the recording state changes.
    func replaceRootSections(_ sections: [TranscriberActionSection]) {
        request.sections = sections
        onTreeChange()
    }

    /// Replaces the page on top, or the root when no page is open.
    func replaceCurrentSections(_ sections: [TranscriberActionSection]) {
        if state.pages.isEmpty {
            request.sections = sections
        } else {
            state.pages[state.pages.count - 1].sections = sections
            state.query = ""
            state.selection = nil
        }
        onTreeChange()
    }

    /// Shows a page by title: replaces the page when it is already on top, opens it otherwise.
    func showPage(title: String, sections: [TranscriberActionSection]) {
        if state.pages.isEmpty {
            request.sections = sections
        } else if state.pageTitle == title {
            state.pages[state.pages.count - 1].sections = sections
        } else {
            state.openPage(title: title, sections: sections)
        }
        onTreeChange()
    }

    /// The accessibility tree of the current page, with the title of the page above it.
    func accessibilityTree() -> TranscriberMenuAccessibilityBuilder.Node {
        let parent = state.pages.dropLast().last?.title ?? request.title
        return TranscriberMenuAccessibilityBuilder.tree(title: rootTitle, sections: visibleSections,
                                                    pageTitle: state.pageTitle, parentTitle: parent)
    }
}

// MARK: - 7. FLOATING WINDOW
/// The one borderless, non-activating panel every hosted Menu panel draws in. It takes the
/// keyboard without activating the app and sits above ordinary windows at the pop-up menu level.
final class TranscriberMenuPanelWindow: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 10, height: 10),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .popUpMenu
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    }
}

// MARK: - 8. HOST
/// The one floating host: presents a request in a TranscriberMenuPanelWindow, routes its keys,
/// watches the close triggers and returns focus to the trigger when it closes.
@MainActor
final class TranscriberMenuPanelHost {
    static let shared = TranscriberMenuPanelHost()

    private(set) var window: TranscriberMenuPanelWindow?
    private var model: TranscriberMenuPanelModel?
    private var hostingView: NSHostingView<TranscriberMenuPanelHostedView>?
    private var accessibilityView: TranscriberMenuPanelAccessibilityView?
    private var parentWindow: NSWindow?
    private var parentWasKey = false
    private var closeCallback: (() -> Void)?
    /// Where the open panel stands and what it hangs from, so a new height keeps the edge there.
    private var placement: (frame: TranscriberMenuPanelFrame, anchor: TranscriberMenuPanelAnchor, visibleFrame: CGRect)?
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var keyMonitor: Any?
    private var observers: [NSObjectProtocol] = []
    private var isClosing = false

    var isOpen: Bool { window != nil }
    var currentRequestID: UUID? { model?.request.id }

    /// Runs the open panel's row with this id as a click would. False when no such row shows.
    func run(actionID: String) -> Bool {
        guard let model, let action = TranscriberActionPanelLogic.flattened(model.visibleSections)
            .first(where: { $0.id == actionID }) else { return false }
        model.run(action)
        return true
    }

    /// Shows a panel for `request` anchored at `anchor` in screen coordinates. Opens in a child
    /// window of `parent` when given.
    func present(_ request: TranscriberMenuPanelRequest, anchor: TranscriberMenuPanelAnchor, parent: NSWindow? = nil) {
        close(notify: true)
        let model = TranscriberMenuPanelModel(request: request)
        let host = self
        model.onLeaf = { action in
            host.close(notify: true)
            action.perform()
        }
        model.onClose = {
            host.close(notify: true)
        }
        model.onTreeChange = {
            host.refreshAccessibility()
        }
        model.onHeightChange = { [weak model] height in
            guard let model else { return }
            // The height arrives while the panel lays out, and a window may not change there.
            Task { @MainActor in
                guard host.model === model else { return }
                host.fit(height: height)
            }
        }
        model.open()
        let metrics = request.metrics
        let visible = TranscriberMenuPanelLayout.visibleFrame(
            for: anchor,
            screens: NSScreen.screens.map { ($0.frame, $0.visibleFrame) },
            parentVisibleFrame: parent?.screen?.visibleFrame
        )
        // A menu of a floating surface hangs off a card too small to hold it, so it keeps to the screen.
        let windowBounds = request.staysActualSize ? nil : TranscriberMenuPanelLayout.windowBounds(
            for: anchor, visibleFrame: visible, parentFrame: parent?.frame, zoom: metrics.factor)
        let roomCap = TranscriberMenuPanelLayout.roomCap(for: anchor, visibleFrame: visible, parentFrame: parent?.frame,
                                                       windowBounds: windowBounds, zoom: metrics.factor)
        model.roomCap = roomCap
        var target = anchor
        if case .popUp(let trigger, let offset, let titleInset) = anchor {
            let cap = TranscriberActionPanelLogic.listHeight(maximumHeight: nil, roomCap: roomCap, showsFilterField: false,
                                                             hasBackRow: false, hasPreview: false, footerReserved: 0)
            let shown = TranscriberMenuPanelLayout.shownRowOffset(offset, sections: model.visibleSections, cap: cap)
            target = .popUp(trigger: trigger, chosenRowOffsetFromTop: shown, titleInset: titleInset)
        }
        self.model = model
        self.parentWindow = parent
        self.parentWasKey = parent?.isKeyWindow ?? false
        self.closeCallback = request.onClose

        let width = metrics.rem(model.panelWidth)
        let root = TranscriberMenuPanelHostedView(model: model)
        let hosting = NSHostingView(rootView: root)
        hosting.layoutSubtreeIfNeeded()
        let fitted = hosting.fittingSize
        let margin = TranscriberElevation.windowMargin(metrics)
        let estimated = metrics.rem(TranscriberMenuPanelLayout.estimatedHeight(
            sections: model.visibleSections, variant: request.variant,
            pageTitle: model.pageTitle, hasNotice: request.notice != nil, roomCap: roomCap))
        let panelHeight = max((fitted.height.isFinite && fitted.height > 0 ? fitted.height : 0) - 2 * margin, estimated)
        let panelSize = CGSize(width: width, height: panelHeight)
        // A pull-down stays inside its window. A pop-up and a context menu may cross its edge, as
        // native ones do.
        var bounds = visible
        if case .list = target, let windowBounds { bounds = windowBounds }
        let frame = TranscriberMenuPanelLayout.place(anchor: target, panelSize: panelSize,
                                                visibleFrame: bounds, zoom: metrics.factor)
        placement = (frame, target, bounds)

        let panelWindow = TranscriberMenuPanelWindow()
        let windowFrame = frame.windowFrame(shadowMargin: margin)
        panelWindow.setFrame(windowFrame, display: false)
        let accessibility = TranscriberMenuPanelAccessibilityView(frame: NSRect(origin: .zero, size: windowFrame.size))
        accessibility.autoresizingMask = [.width, .height]
        if request.variant == .context {
            accessibility.setAccessibilityIdentifier("transcriber.itemContextMenu.panel")
        }
        hosting.frame = NSRect(origin: .zero, size: windowFrame.size)
        hosting.autoresizingMask = [.width, .height]
        hosting.setAccessibilityHidden(true)
        accessibility.addSubview(hosting)
        panelWindow.contentView = accessibility
        self.window = panelWindow
        self.hostingView = hosting
        self.accessibilityView = accessibility
        refreshAccessibility()
        if let parent { parent.addChildWindow(panelWindow, ordered: .above) }
        if ProcessInfo.processInfo.environment["TRANSCRIBER_SCREENSHOT_RENDER"] != "1" {
            panelWindow.makeKeyAndOrderFront(nil)
        }
        if let accessibilityView {
            NSAccessibility.post(element: accessibilityView, notification: NSAccessibility.Notification(rawValue: "AXMenuOpened"))
        }
        NotificationCenter.default.post(name: .transcriberMenuPanelDidOpen, object: panelWindow)
        installMonitors(for: panelWindow, parent: parent)
    }

    func refreshAccessibility() {
        guard let model, let accessibilityView else { return }
        let tree = model.accessibilityTree()
        accessibilityView.apply(title: tree.label, sections: model.visibleSections, pageTitle: model.pageTitle,
                                parentTitle: model.rootTitle,
                                onRun: { action in model.run(action) },
                                onBack: { [weak model] in model?.back() })
    }

    private func installMonitors(for panelWindow: NSWindow, parent: NSWindow?) {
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
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated {
                guard event.window === panelWindow else { return event }
                return host.handleKey(event, in: panelWindow) ? nil : event
            }
        }
        var names: [Notification.Name] = [NSWorkspace.activeSpaceDidChangeNotification,
                                          NSWorkspace.willSleepNotification,
                                          NSApplication.didChangeScreenParametersNotification,
                                          NSApplication.didHideNotification]
        for name in names {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                Task { @MainActor in host.close(notify: true) }
            })
        }
        if let parent {
            for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification, NSWindow.willBeginSheetNotification] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: parent, queue: .main) { _ in
                    Task { @MainActor in host.close(notify: true) }
                })
            }
        }
        names.removeAll()
        observers.append(NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification,
                                                                object: panelWindow, queue: .main) { [weak host] _ in
            Task { @MainActor in
                guard let host, host.window === panelWindow else { return }
                // Losing key before the window ever became key is the open itself; only a real
                // resign after it was key closes the panel.
                if panelWindow.isVisible { host.close(notify: true) }
            }
        })
    }

    /// Replaces the open panel's root sections, keeping its page and selection when possible.
    func replaceRootSections(_ sections: [TranscriberActionSection]) {
        guard let model else { return }
        model.replaceRootSections(sections)
        resize()
    }

    /// Replaces the open panel's current page sections.
    func replaceCurrentSections(_ sections: [TranscriberActionSection]) {
        guard let model else { return }
        model.replaceCurrentSections(sections)
        resize()
    }

    /// Shows a page in the open panel, replacing it when it is already on top.
    func showPage(title: String, sections: [TranscriberActionSection]) {
        guard let model else { return }
        model.showPage(title: title, sections: sections)
        resize()
    }

    /// The title of the page the open panel shows, or nil on its root page.
    var currentPageTitle: String? { model?.pageTitle }

    private func resize() {
        guard let hostingView, let model else { return }
        hostingView.layoutSubtreeIfNeeded()
        let fitted = hostingView.fittingSize
        guard fitted.height.isFinite, fitted.height > 0 else { return }
        fit(height: fitted.height - 2 * TranscriberElevation.windowMargin(model.request.metrics))
    }

    /// Gives the window the height its panel draws, so a longer page is never cut and a shorter
    /// one leaves no empty glass that swallows a click.
    private func fit(height: CGFloat) {
        guard let window, let model, let placement, height > 0,
              abs(placement.frame.size.height - height) > 0.5 else { return }
        let frame = TranscriberMenuPanelLayout.resized(placement.frame, to: height, anchor: placement.anchor,
                                                       visibleFrame: placement.visibleFrame,
                                                       zoom: model.request.metrics.factor)
        self.placement?.frame = frame
        let margin = TranscriberElevation.windowMargin(model.request.metrics)
        window.setFrame(frame.windowFrame(shadowMargin: margin), display: true)
    }

    /// Routes one key press in the panel window. Tab is swallowed so focus never leaves.
    private func handleKey(_ event: NSEvent, in panelWindow: NSWindow) -> Bool {
        guard let model else { return false }
        guard let shortcut = TranscriberShortcut(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers,
                                            flags: event.modifierFlags) else { return false }
        // Words an input method still composes keep their keys, and a held Delete never runs a row.
        if TranscriberSearchFieldLogic.isComposing(in: panelWindow) { return false }
        if shortcut.key == .delete, event.isARepeat { return false }
        let focused = (panelWindow.firstResponder as? NSTextView)?.isFieldEditor == true
        guard let key = TranscriberMenuPanelKeyboard.interpret(shortcut: shortcut, variant: model.variant,
                                                          fieldFocused: focused, queryIsEmpty: model.state.query.isEmpty) else {
            return false
        }
        return model.handle(key)
    }

    /// Closes the panel. `notify` runs the request's close callback once.
    func close(notify: Bool) {
        guard let panelWindow = window, !isClosing else { return }
        isClosing = true
        defer { isClosing = false }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        keyMonitor = nil
        localMonitor = nil
        globalMonitor = nil
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        if let accessibilityView {
            NSAccessibility.post(element: accessibilityView, notification: NSAccessibility.Notification(rawValue: "AXMenuClosed"))
        }
        let callback = notify ? closeCallback : nil
        if let parent = parentWindow, panelWindow.parent != nil {
            parent.removeChildWindow(panelWindow)
        }
        panelWindow.orderOut(nil)
        panelWindow.contentView = nil
        NotificationCenter.default.post(name: .transcriberMenuPanelDidClose, object: panelWindow)
        let restoreParent = parentWindow
        let shouldRestore = parentWasKey && restoreParent?.isVisible == true && !(restoreParent?.isKeyWindow ?? true)
        window = nil
        placement = nil
        model = nil
        hostingView = nil
        accessibilityView = nil
        parentWindow = nil
        parentWasKey = false
        closeCallback = nil
        if shouldRestore { restoreParent?.makeKey() }
        callback?()
    }
}

extension Notification.Name {
    /// Posted by the floating host when a hosted Menu panel opens or closes.
    static let transcriberMenuPanelDidOpen = Notification.Name("transcriberMenuPanelDidOpen")
    static let transcriberMenuPanelDidClose = Notification.Name("transcriberMenuPanelDidClose")
}

// MARK: - 9. HOSTED VIEW
/// The SwiftUI content inside the floating host: one TranscriberActionPanel with the panel's shadow
/// room, drawn surface and the model's visible page.
struct TranscriberMenuPanelHostedView: View {
    let model: TranscriberMenuPanelModel

    var body: some View {
        let margin = TranscriberElevation.windowMargin(model.request.metrics)
        let search = model.pageTitle == nil ? nil : model.currentSections.first?.pageSearch
        TranscriberActionPanel(
            pageTitle: model.pageTitle,
            sections: model.visibleSections,
            selectedID: model.selectedID,
            query: Binding(get: { model.state.query }, set: { model.setQuery($0) }),
            placeholder: model.request.placeholder,
            pagePlaceholder: search?.placeholder ?? "Search…",
            footer: model.request.footer,
            footerActions: model.request.footerActions,
            width: model.panelWidth,
            notice: model.request.notice,
            header: model.request.header,
            queryLabel: model.request.queryLabel,
            pageQueryLabel: search?.label,
            emptyMessage: search?.emptyMessage ?? model.request.emptyMessage,
            showsFilterField: model.showsField,
            onBack: { model.back() },
            drawsSurface: true,
            roomCap: model.roomCap,
            onHover: { model.hover($0) },
            onRun: { model.run($0) }
        )
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { model.onHeightChange($0) }
        .padding(margin)
        // The panel draws its width zoomed. An unzoomed frame centred it past its window's edge.
        .frame(width: model.request.metrics.rem(model.panelWidth) + 2 * margin,
               alignment: .topLeading)
        // The panel holds the top of its window until the window has taken a new height.
        .frame(maxHeight: .infinity, alignment: .top)
        .environment(\.transcriberZoomExempt, model.request.staysActualSize)
    }
}

// MARK: - 10. TRIGGERS
/// Reports a trigger's screen frame and window to the floating host at click time. The frame is
/// measured live from the anchor view when one is attached, so a scroll, zoom, window resize or
/// window move since the last layout pass never leaves a stale anchor behind.
@MainActor
final class TranscriberMenuAnchorModel {
    private var fallbackFrame: CGRect = .zero
    private(set) weak var window: NSWindow?
    private weak var anchorView: NSView?

    var screenFrame: CGRect {
        if let anchorView, let window = anchorView.window ?? window {
            let inWindow = anchorView.convert(anchorView.bounds, to: nil)
            return window.convertToScreen(inWindow)
        }
        return fallbackFrame
    }

    func attach(_ view: NSView) {
        anchorView = view
    }

    func update(frame: CGRect, window: NSWindow?) {
        fallbackFrame = frame
        self.window = window
    }
}

/// The live pull-down triggers of each window, by their stable item id, so a test or UI
/// script opens the same trigger a click does. Registration follows the anchor view's window
/// and tear-down, the way the secondary-click registry does.
@MainActor
final class TranscriberMenuTriggerRegistry {
    static let shared = TranscriberMenuTriggerRegistry()

    private struct Entry {
        let id: UUID
        var itemID: String
        let windowID: ObjectIdentifier
        var open: () -> Void
    }

    private var entries: [Entry] = []

    func register(id: UUID, itemID: String, window: NSWindow, open: @escaping () -> Void) {
        entries.removeAll { $0.id == id }
        entries.append(Entry(id: id, itemID: itemID, windowID: ObjectIdentifier(window), open: open))
    }

    func update(id: UUID, itemID: String, open: @escaping () -> Void) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[index].itemID = itemID
        entries[index].open = open
    }

    func unregister(id: UUID) {
        entries.removeAll { $0.id == id }
    }

    @discardableResult
    func open(matching matches: (String) -> Bool, in window: NSWindow?) -> Bool {
        guard let window else { return false }
        let key = ObjectIdentifier(window)
        guard let entry = entries.last(where: { $0.windowID == key && matches($0.itemID) }) else { return false }
        entry.open()
        return true
    }
}

extension View {
    /// Reports this view's whole frame to `model`, so a panel lines up with the trigger's edges
    /// and title. The reader must fill the trigger: a reader sized to zero sits at the trigger's
    /// centre and reports a point there, which opens lists from the middle of the trigger.
    func transcriberMenuAnchor(_ model: TranscriberMenuAnchorModel, itemID: String? = nil,
                          onOpen: (() -> Void)? = nil) -> some View {
        background(TranscriberMenuAnchorReader(model: model, triggerItemID: itemID, onOpen: onOpen)
            .accessibilityHidden(true))
    }
}

/// A background view that takes the trigger's size and keeps its anchor model in step with the
/// trigger's live screen frame, so a panel opens at the right place after scrolls, resizes and
/// window moves. It never takes a click. Triggers pass their item id and open action so the
/// trigger registry follows them.
struct TranscriberMenuAnchorReader: NSViewRepresentable {
    let model: TranscriberMenuAnchorModel
    var triggerItemID: String? = nil
    var onOpen: (() -> Void)? = nil

    func makeNSView(context: Context) -> AnchorView {
        let view = AnchorView()
        view.model = model
        view.triggerItemID = triggerItemID
        view.onOpen = onOpen
        model.attach(view)
        return view
    }

    func updateNSView(_ view: AnchorView, context: Context) {
        view.model = model
        view.triggerItemID = triggerItemID
        view.onOpen = onOpen
        model.attach(view)
        view.report()
    }

    static func dismantleNSView(_ view: AnchorView, coordinator: ()) {
        view.tearDown()
    }

    @MainActor
    final class AnchorView: NSView {
        var model: TranscriberMenuAnchorModel?
        var triggerItemID: String?
        var onOpen: (() -> Void)?
        private var registrationID: UUID?
        private var registeredWindowID: ObjectIdentifier?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            report()
        }

        override func layout() {
            super.layout()
            report()
        }

        func report() {
            guard let window, let model else {
                tearDown()
                return
            }
            let inWindow = convert(bounds, to: nil)
            model.update(frame: window.convertToScreen(inWindow), window: window)
            syncRegistration(in: window)
        }

        private func syncRegistration(in window: NSWindow) {
            guard let triggerItemID, let onOpen else {
                tearDown()
                return
            }
            let windowID = ObjectIdentifier(window)
            if let registrationID, registeredWindowID == windowID {
                TranscriberMenuTriggerRegistry.shared.update(id: registrationID, itemID: triggerItemID, open: onOpen)
            } else {
                tearDown()
                let id = UUID()
                registrationID = id
                registeredWindowID = windowID
                TranscriberMenuTriggerRegistry.shared.register(id: id, itemID: triggerItemID, window: window, open: onOpen)
            }
        }

        func tearDown() {
            if let registrationID {
                TranscriberMenuTriggerRegistry.shared.unregister(id: registrationID)
            }
            registrationID = nil
            registeredWindowID = nil
        }
    }
}

/// The width of a pop-up button: the widest choice plus padding and the indicator, or the
/// caller's fixed width.
enum TranscriberMenuTriggerLayout {
    static let popUpHeight: CGFloat = 28
    static let popUpCorner: CGFloat = 7
    static let popUpTitlePadding: CGFloat = 10
    static let popUpIndicatorPadding: CGFloat = 8
    static let popUpIndicatorSize: CGFloat = 12

    static func popUpWidth(choices: [TranscriberAction], width: CGFloat?) -> CGFloat {
        if let width, width > 0 { return width }
        let widest = choices.map { CGFloat($0.title.count) * 7.2 }.max() ?? 0
        return max(80, widest + popUpTitlePadding + popUpIndicatorSize + popUpIndicatorPadding + 6)
    }

    /// A trigger's drawn width in unzoomed points, which its list is never narrower than.
    static func unzoomedWidth(of screenFrame: CGRect, zoom: CGFloat = TranscriberTheme.zoom.factor) -> CGFloat {
        guard screenFrame.width > 0 else { return 0 }
        return screenFrame.width / max(zoom, 0.01)
    }

    /// The narrowest a pop-up's list may be. The list shifts left so its row title lands on the
    /// trigger title, so it also grows by that shift, and its right edge reaches the trigger's
    /// right edge instead of leaving a sliver of the trigger beside it.
    static func popUpListFloor(triggerWidth: CGFloat, titleInset: CGFloat) -> CGFloat {
        triggerWidth + max(0, titleInset - TranscriberMenuPanelLayout.popUpTriggerTitleInset)
    }

    /// The frame width the closed pop-up takes. Without a fixed width it fills the width its
    /// row offers, as the native pop-up it replaces did, so every pop-up in a settings column
    /// shares the column's edge instead of hugging its own label.
    static func popUpFrameWidth(width: CGFloat?) -> CGFloat? {
        guard let width, width > 0 else { return nil }
        return width
    }

    /// The pop-up panel's anchor: the chosen row sits over the trigger and the row title lines
    /// up with the trigger title.
    static func popUpAnchor(trigger: CGRect, chosenRowIndex: Int?, sections: [TranscriberActionSection]) -> TranscriberMenuPanelAnchor {
        let showsMark = TranscriberActionPanelLogic.showsMarkColumn(sections)
        let offset = TranscriberMenuPanelLayout.chosenRowOffsetFromTop(rowIndex: max(chosenRowIndex ?? 0, 0),
                                                                 showsMarkColumn: showsMark)
        return .popUp(trigger: trigger, chosenRowOffsetFromTop: offset,
                      titleInset: TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: showsMark,
                                                                         showsIcons: TranscriberMenuPanelLayout.showsIcons(sections)))
    }
}

/// The pop-up button's row model: the same choices with a radio mark on the chosen index, and
/// selection reported by index, never by title.
enum TranscriberMenuTriggerLogic {
    static func popUpActions(choices: [TranscriberAction], selectedIndex: Int?,
                             onSelect: @escaping (Int) -> Void) -> [TranscriberAction] {
        // A symbol every choice shares says nothing about any one of them, so the list drops the
        // icon slot and reads as a plain list of values, as a native pop-up does.
        let sharesOneSymbol = choices.count > 1 && Set(choices.map(\.symbol)).count == 1
        return choices.enumerated().map { index, choice in
            var action = choice
            if sharesOneSymbol { action.symbol = "" }
            action.mark = index == selectedIndex ? .on : .off
            action.isChosen = false
            action.children = nil
            action.detail = nil
            action.perform = { onSelect(index) }
            return action
        }
    }

    /// What the closed pop-up draws: the chosen title, whether it can open, and whether the
    /// title dims. The title dims when the control is disabled by itself or by an ancestor, and
    /// when the chosen value is one that cannot be picked again, as a native pop-up draws it.
    struct ClosedState: Equatable {
        var title: String
        var isEnabled: Bool
        var dimsTitle: Bool
    }

    static func closedState(choices: [TranscriberAction], selectedIndex: Int?, isEnabled: Bool,
                            environmentEnabled: Bool = true) -> ClosedState {
        let enabled = isEnabled && environmentEnabled
        guard let selectedIndex, choices.indices.contains(selectedIndex) else {
            return ClosedState(title: "", isEnabled: enabled, dimsTitle: !enabled)
        }
        let chosen = choices[selectedIndex]
        return ClosedState(title: chosen.title, isEnabled: enabled, dimsTitle: !enabled || !chosen.isEnabled)
    }

    /// The edge of a closed pop-up. A form field wears the strong field edge only while it can be
    /// opened, so a locked field never reads as one that waits for a choice.
    static func popUpEdge(isFormField: Bool, looksEnabled: Bool) -> Color {
        isFormField && looksEnabled ? TranscriberTheme.borderStrong : TranscriberTheme.surfaceBorder
    }

    static func selectedID(choices: [TranscriberAction], selectedIndex: Int?) -> String? {
        guard let selectedIndex, choices.indices.contains(selectedIndex) else { return nil }
        return choices[selectedIndex].id
    }

    /// The pop-up's sections: one radio section, or two with a separator before `dividerBeforeIndex`
    /// such as All apps apart from the apps A to Z.
    static func popUpSections(id: String, choices: [TranscriberAction], selectedIndex: Int?,
                              dividerBeforeIndex: Int?, onSelect: @escaping (Int) -> Void) -> [TranscriberActionSection] {
        let actions = popUpActions(choices: choices, selectedIndex: selectedIndex, onSelect: onSelect)
        if let dividerBeforeIndex, dividerBeforeIndex > 0, dividerBeforeIndex < actions.count {
            return [
                TranscriberActionSection(id: id + ".choices.first", actions: Array(actions[..<dividerBeforeIndex]), kind: .radio),
                TranscriberActionSection(id: id + ".choices.rest", actions: Array(actions[dividerBeforeIndex...]), kind: .radio),
            ]
        }
        return [TranscriberActionSection(id: id + ".choices", actions: actions, kind: .radio)]
    }

    /// How much further down the chosen row sits because rows above it carry a description line.
    static func describedRowsHeight(choices: [TranscriberAction], upTo index: Int) -> CGFloat {
        let extra = TranscriberListMetrics.actionPanelTwoLineRowHeight - TranscriberListMetrics.actionPanelRowHeight
        return CGFloat(choices.prefix(max(index, 0)).filter { $0.subtitle != nil }.count) * extra
    }

    /// How much taller rows below a section separator sit than a plain row offset assumes.
    static func separatorHeight(forRowIndex index: Int, dividerBeforeIndex: Int?) -> CGFloat {
        guard let dividerBeforeIndex, index >= dividerBeforeIndex else { return 0 }
        return TranscriberListMetrics.actionPanelHairline + 2 * TranscriberContextMenuLayout.dividerPadding
    }
}

/// One open language menu: its whole rows, the focused row, the visible scroll window and
/// whether focus stays inside the panel until a choice or Escape.
struct TranscriberLanguageMenuState: Equatable {
    let items: [TranscriberLanguageMenuItem]
    let focusedIndex: Int
    let offset: Int
    let visibleRows: Int
    let showsScrollIndicator: Bool
    let trapsFocus: Bool

    var focusedID: String? {
        items.indices.contains(focusedIndex) ? items[focusedIndex].id : nil
    }

    var visibleItems: [TranscriberLanguageMenuItem] {
        Array(items.dropFirst(offset).prefix(visibleRows))
    }
}

struct TranscriberLanguageMenuItem: Equatable, Identifiable {
    let id: String
    let title: String
    let isChecked: Bool
}

enum TranscriberLanguageMenuLogic {
    static let visibleRows = 8

    /// The open state with focus on the checked value and the viewport scrolled so the checked
    /// row fits whole. A selection or Escape leaves the panel and the trap stays on while open.
    static func open(items: [TranscriberLanguageMenuItem], checkedID: String) -> TranscriberLanguageMenuState {
        let checkedIndex = items.firstIndex { $0.id == checkedID } ?? 0
        let maxOffset = max(items.count - visibleRows, 0)
        let offset = min(max(checkedIndex - visibleRows / 2, 0), maxOffset)
        return TranscriberLanguageMenuState(items: items, focusedIndex: checkedIndex, offset: offset,
                                       visibleRows: visibleRows, showsScrollIndicator: items.count > visibleRows,
                                       trapsFocus: true)
    }

    /// Moving focus within the panel keeps the focused row whole and never lets focus leave the
    /// panel at either scroll limit.
    static func moved(_ state: TranscriberLanguageMenuState, by delta: Int) -> TranscriberLanguageMenuState {
        guard !state.items.isEmpty else { return state }
        let nextIndex = min(max(state.focusedIndex + delta, 0), state.items.count - 1)
        var offset = state.offset
        let maxOffset = max(state.items.count - state.visibleRows, 0)
        if nextIndex < offset { offset = nextIndex }
        if nextIndex >= offset + state.visibleRows { offset = nextIndex - state.visibleRows + 1 }
        offset = min(max(offset, 0), maxOffset)
        return TranscriberLanguageMenuState(items: state.items, focusedIndex: nextIndex, offset: offset,
                                       visibleRows: state.visibleRows, showsScrollIndicator: state.showsScrollIndicator,
                                       trapsFocus: true)
    }
}

/// The closed pop-up button: shows the current value with the up-down indicator and opens the
/// List variant with the chosen row over the trigger. Its language contract opens an inline
/// panel on the checked row, fits whole rows, reports scrolling and traps focus until a choice
/// or Escape. It replaces every native pop-up button and every menu-style picker.
struct TranscriberPopUpButton: View {
    /// How the open list is presented. The floating List variant is the standard pop-up. The
    /// language contract keeps a long value menu in the page so the checked row opens whole.
    enum MenuContract: Equatable {
        case standard
        case language
    }

    let itemID: String
    /// The VoiceOver name of the control, such as the setting row's label.
    var label: String? = nil
    /// Every row the list shows, including a disabled first row for a custom current value.
    let choices: [TranscriberAction]
    /// The index of the chosen row in `choices`, which the closed control shows.
    let selectedIndex: Int?
    /// What the closed control reads instead of the chosen row's title. Menu rows and VoiceOver keep the title.
    var closedTitle: String? = nil
    /// A fixed width in unzoomed points. Nil fits the widest choice.
    var width: CGFloat? = nil
    var isEnabled = true
    /// The index of the first row of a second section, so a separator sits after the neutral row.
    var dividerBeforeIndex: Int? = nil
    /// Whether the rows open in the floating Menu panel or in the shared language contract.
    var menuContract: MenuContract = .standard
    /// Opens the list under the control instead of over it, for one in a page header where the
    /// rows above the chosen one would cover the title and path.
    var opensBelow = false
    /// Wears the edge of a form field, for a pop-up in one column with fields.
    var isFormField = false
    let onSelect: (Int) -> Void
    @State private var anchorModel = TranscriberMenuAnchorModel()
    @State private var isOpen = false
    @State private var isHovering = false
    @State private var languageState: TranscriberLanguageMenuState?
    @FocusState private var isFocused: Bool
    @FocusState private var languagePanelFocused: Bool
    @State private var focusModality = TranscriberFocusModality.shared
    /// An ancestor's `.disabled` must dim the control too, not only block its clicks.
    @Environment(\.transcriberLooksEnabled) private var environmentEnabled
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.transcriberZoomExempt) private var exempt

    private var closed: TranscriberMenuTriggerLogic.ClosedState {
        TranscriberMenuTriggerLogic.closedState(choices: choices, selectedIndex: selectedIndex,
                                           isEnabled: isEnabled, environmentEnabled: environmentEnabled)
    }

    private var currentTitle: String { closed.title }

    private var showsKeyboardFocus: Bool {
        isFocused && focusModality.lastInput == .keyboard
    }

    var body: some View {
        let closed = self.closed
        let frameWidth = TranscriberMenuTriggerLayout.popUpFrameWidth(width: width)
        let looksEnabled = closed.isEnabled && forced != .disabled
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Button(action: open) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(closedTitle ?? closed.title)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(closed.dimsTitle || !looksEnabled ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .layoutPriority(1)
                    Spacer(minLength: 0)
                    TranscriberIcon(.caretUpDown, size: rem(TranscriberMenuTriggerLayout.popUpIndicatorSize))
                        .foregroundStyle(looksEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                        .accessibilityHidden(true)
                }
                .padding(.leading, rem(TranscriberMenuTriggerLayout.popUpTitlePadding))
                .padding(.trailing, rem(TranscriberMenuTriggerLayout.popUpIndicatorPadding))
                .frame(width: frameWidth.map { rem($0) }, alignment: .leading)
                .frame(maxWidth: frameWidth == nil ? .infinity : nil, alignment: .leading)
                .contentShape(Rectangle())
            }
            // The shared trigger style takes the control height and radius and draws the ring.
            .buttonStyle(TranscriberTriggerButtonStyle(isOpen: isOpen, isFocused: showsKeyboardFocus, isHovering: isHovering,
                                                  isEnabled: closed.isEnabled))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(isOpen && looksEnabled ? Color.clear
                                  : TranscriberMenuTriggerLogic.popUpEdge(isFormField: isFormField, looksEnabled: looksEnabled),
                                  lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .transcriberMenuAnchor(anchorModel, itemID: itemID, onOpen: open)
            .onHover { isHovering = $0 }
            .focused($isFocused)
            // Up and Down open the closed control, as on the native pop-up, and never change the
            // value while it is closed.
            .onKeyPress(keys: [.upArrow, .downArrow]) { _ in
                guard closed.isEnabled else { return .ignored }
                open()
                return .handled
            }
            .disabled(!isEnabled)
            .accessibilityLabel(label ?? currentTitle)
            .accessibilityValue(currentTitle)
            .accessibilityHint("Opens a menu")
            if menuContract == .language, isOpen, let languageState {
                languagePanel(languageState)
            }
        }
    }

    private func open() {
        guard closed.isEnabled else { return }
        if menuContract == .language {
            openLanguageMenu()
            return
        }
        let sections = TranscriberMenuTriggerLogic.popUpSections(id: itemID, choices: choices, selectedIndex: selectedIndex,
                                                            dividerBeforeIndex: dividerBeforeIndex, onSelect: onSelect)
        let selectedID = TranscriberMenuTriggerLogic.selectedID(choices: choices, selectedIndex: selectedIndex)
        let triggerFrame = anchorModel.screenFrame
        // The list fits its rows between the List minimum and maximum and is never narrower than
        // the trigger as drawn, which a filling pop-up only knows once it is laid out.
        let measured = TranscriberMenuTriggerLayout.unzoomedWidth(of: triggerFrame, zoom: (exempt ? TranscriberMetrics.fixed : .live).factor)
        let drawn = measured > 0 ? measured : TranscriberMenuTriggerLayout.popUpWidth(choices: choices, width: width)
        let titleInset = TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: true,
                                                                showsIcons: TranscriberMenuPanelLayout.showsIcons(sections))
        let triggerWidth = TranscriberMenuTriggerLayout.popUpListFloor(triggerWidth: drawn, titleInset: titleInset)
        let request = TranscriberMenuPanelRequest(
            title: label ?? currentTitle, sections: sections, variant: .list, selectedID: selectedID,
            triggerWidth: triggerWidth, keepsSectionTitles: true, staysActualSize: exempt,
            onClose: { isOpen = false }
        )
        let extra = TranscriberMenuTriggerLogic.separatorHeight(forRowIndex: selectedIndex ?? 0,
                                                           dividerBeforeIndex: dividerBeforeIndex)
            + TranscriberMenuTriggerLogic.describedRowsHeight(choices: choices, upTo: selectedIndex ?? 0)
        let offset = TranscriberMenuPanelLayout.chosenRowOffsetFromTop(rowIndex: max(selectedIndex ?? 0, 0),
                                                                 showsMarkColumn: true, extraHeight: extra)
        let anchor: TranscriberMenuPanelAnchor = opensBelow
            ? .list(trigger: triggerFrame)
            : .popUp(trigger: triggerFrame, chosenRowOffsetFromTop: offset, titleInset: titleInset)
        isOpen = true
        TranscriberMenuPanelHost.shared.present(request, anchor: anchor, parent: anchorModel.window)
    }

    private func openLanguageMenu() {
        let items = choices.enumerated().map { index, choice in
            TranscriberLanguageMenuItem(id: choice.id, title: choice.title, isChecked: index == selectedIndex)
        }
        let checkedID = selectedIndex.flatMap { choices.indices.contains($0) ? choices[$0].id : nil } ?? ""
        languageState = TranscriberLanguageMenuLogic.open(items: items, checkedID: checkedID)
        isOpen = true
    }

    @ViewBuilder
    private func languagePanel(_ state: TranscriberLanguageMenuState) -> some View {
        let actions = state.visibleItems.map { item in
            let choice = choices.first { $0.id == item.id }
            return TranscriberAction(id: item.id, title: item.title, symbol: "",
                                isEnabled: choice?.isEnabled ?? true,
                                mark: item.isChecked ? .on : .off) {
                chooseLanguage(item.id)
            }
        }
        let sections = [TranscriberActionSection(id: itemID + ".language", actions: actions, kind: .radio)]
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            TranscriberActionPanel(sections: sections, selectedID: state.focusedID, query: .constant(""),
                              width: TranscriberMenuPanelLayout.listMinWidth, showsFilterField: false,
                              onRun: { action in chooseLanguage(action.id) })
                .accessibilityIdentifier(itemID + ".panel")
            if state.showsScrollIndicator {
                HStack(spacing: TranscriberTheme.spacing4) {
                    TranscriberIcon(.caretUpDown, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .accessibilityHidden(true)
                    let first = state.offset + 1
                    let last = min(state.offset + state.visibleRows, state.items.count)
                    Text("Showing \(first) to \(last) of \(state.items.count)")
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
        }
        .focusable(state.trapsFocus)
        .focused($languagePanelFocused)
        .focusEffectDisabled()
        .onAppear { languagePanelFocused = true }
        .onKeyPress(keys: [.upArrow, .downArrow]) { press in
            let delta: Int = press.key == .upArrow ? -1 : 1
            if let current = languageState {
                languageState = TranscriberLanguageMenuLogic.moved(current, by: delta)
            }
            return .handled
        }
        .onKeyPress(keys: [.return]) { _ in
            if let focusedID = languageState?.focusedID { chooseLanguage(focusedID) }
            return .handled
        }
        .onKeyPress(keys: [.escape]) { _ in
            closeLanguageMenu()
            return .handled
        }
        .onKeyPress(keys: [.tab]) { _ in .handled }
    }

    private func chooseLanguage(_ id: String) {
        guard let index = choices.firstIndex(where: { $0.id == id }), choices[index].isEnabled else { return }
        closeLanguageMenu()
        onSelect(index)
    }

    private func closeLanguageMenu() {
        isOpen = false
        languageState = nil
        // Without Keyboard navigation a button takes no focus, and SwiftUI would select the first
        // text field of the page instead.
        isFocused = NSApp.isFullKeyboardAccessEnabled
    }
}
