// ───────────────────────────────────────────────────────────────
// MODULE: Dashboard Sidebar Presentation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Observation
import SwiftUI

// MARK: - 1. STYLE AND MODE
/// How the sidebar is drawn in the dashboard layout.
enum DashboardSidebarPresentationStyle: String, CaseIterable {
    case inline
    case rail
    case overlay
}

/// Whether the compact overlay is open or closed.
enum DashboardSidebarOverlayState: String, CaseIterable {
    case closed
    case open
}

/// Whether the window is wide enough for the inline sidebar or narrow enough for the compact one.
enum DashboardSidebarMode: Equatable {
    case regular
    case compact
}

// MARK: - 2. FOCUS TARGETS
/// The sidebar controls the layout can focus when the compact overlay opens and closes.
enum DashboardSidebarFocus: Hashable {
    case railToggle
    case overlayToggle
}

// MARK: - 3. PRESENTATION MODEL
/// One model for the responsive sidebar: the window mode, the remembered regular collapse choice
/// and the compact overlay open state. The sidebar and the layout read it and call its actions,
/// so neither holds a second copy of the state.
@Observable
final class DashboardSidebarPresentation {
    /// The window mode last reported by the layout. A window starts regular until its first
    /// layout reports the width.
    private(set) var mode: DashboardSidebarMode = .regular
    /// The user's own collapse choice in regular mode. Compact transitions never write it.
    private(set) var isWideCollapsed = false
    /// True while the compact overlay is open. Always false in regular mode.
    private(set) var isOverlayOpen = false
    /// True while the layout hides the whole sidebar, as compact quick notes does for an open
    /// meeting in a very narrow window. The toggle has nothing to show then, so it does nothing.
    private(set) var isHiddenByLayout = false

    /// How the layout draws the sidebar now.
    var style: DashboardSidebarPresentationStyle {
        switch mode {
        case .regular:
            return isWideCollapsed ? .rail : .inline
        case .compact:
            return isOverlayOpen ? .overlay : .rail
        }
    }

    var overlayState: DashboardSidebarOverlayState {
        isOverlayOpen ? .open : .closed
    }

    /// True while the sidebar is in its rail form. The regular collapsed column and the compact
    /// rail are both collapsed. The compact overlay is the expanded form.
    var isCollapsed: Bool { style == .rail }

    /// True while the full sidebar is on screen, inline or as the overlay. The shortcut's menu
    /// item, tooltip and panel row read Hide when this is true and Show when it is false.
    var isShown: Bool { !isHiddenByLayout && style != .rail }

    /// Whether the toggle can act now. A sidebar the layout hides cannot be shown or hidden.
    var canToggle: Bool { !isHiddenByLayout }

    /// Updates the mode from the window width. Entering compact starts as the rail and leaving
    /// compact closes the overlay and restores the remembered regular choice.
    func update(isCompact: Bool) {
        let next: DashboardSidebarMode = isCompact ? .compact : .regular
        guard next != mode else { return }
        mode = next
        isOverlayOpen = false
    }

    /// Records whether the layout hides the whole sidebar. Hiding it closes the overlay, so an
    /// overlay can never be open behind a layout that does not draw it.
    func update(isHidden: Bool) {
        guard isHidden != isHiddenByLayout else { return }
        isHiddenByLayout = isHidden
        if isHidden { isOverlayOpen = false }
    }

    /// Updates the mode from the window content width with the same unzoomed points rule as the
    /// layout breakpoint.
    func update(width: CGFloat, factor: CGFloat = TranscriberTheme.zoom.factor) {
        update(isCompact: DashboardWindowLayout.usesCompactSidebar(width: width, factor: factor))
    }

    /// The sidebar's toggle action. In regular mode it flips the remembered collapse choice. In
    /// compact mode it opens the overlay from the rail or closes it from the overlay.
    func toggle() {
        guard canToggle else { return }
        switch mode {
        case .regular:
            isWideCollapsed.toggle()
        case .compact:
            if isOverlayOpen {
                closeOverlay()
            } else {
                openOverlay()
            }
        }
    }

    func openOverlay() {
        guard mode == .compact, canToggle else { return }
        isOverlayOpen = true
    }

    func closeOverlay() {
        isOverlayOpen = false
    }

    /// An interaction outside the overlay closes it. Regular mode and the remembered choice are
    /// untouched.
    func outsideInteraction() {
        guard mode == .compact else { return }
        isOverlayOpen = false
    }

    /// Escape closes the compact overlay.
    func escapePressed() {
        guard mode == .compact else { return }
        isOverlayOpen = false
    }

    /// Choosing a destination in the compact overlay closes it before the destination opens.
    func destinationChosen() {
        guard mode == .compact else { return }
        isOverlayOpen = false
    }
}

// MARK: - 4. TOGGLE COMMAND
/// The one sidebar toggle command. The View menu item, the toggle button tooltips and the
/// Command-K panel row all read their key and words from here, so the shortcut cannot drift
/// between the places that show it. Control-Command-S is the macOS key for showing and hiding
/// a sidebar.
enum DashboardSidebarCommand {
    static let shortcut = TranscriberShortcut("s", [.control, .command])
    static let panelActionID = "toggle-sidebar"
    static let panelSectionID = "sidebar"
    static let panelSymbol = "sidebar.left"

    /// The View menu item's key equivalent and modifier mask, read from the one shortcut.
    static var menuKeyEquivalent: String {
        guard case .character(let key) = shortcut.key else { return "" }
        return key
    }

    static var menuModifierMask: NSEvent.ModifierFlags { shortcut.eventModifierFlags }

    /// The View menu title, in macOS title case.
    static func menuTitle(isShown: Bool) -> String {
        isShown ? "Hide Sidebar" : "Show Sidebar"
    }

    /// The Shortcuts table row, which names the action in both states, as the table's other
    /// toggles do ("Play or pause recording").
    static let tableTitle = "Show or hide sidebar"

    /// The toggle button label and the panel row title, in the app's sentence case.
    static func title(isShown: Bool) -> String {
        isShown ? "Hide sidebar" : "Show sidebar"
    }

    /// The toggle button tooltip: the label followed by the key that does the same.
    static func helpText(isShown: Bool) -> String {
        "\(title(isShown: isShown)) \(shortcut.label)"
    }

    /// Toggles the sidebar with the theme motion. The regular column animates its width with
    /// the navigation curve. The compact overlay draws its own entry and exit, so it toggles
    /// without a second animation. Reduce Motion removes the column animation.
    static func perform(_ presentation: DashboardSidebarPresentation) {
        if presentation.mode == .regular {
            TranscriberMotion.perform { presentation.toggle() }
        } else {
            presentation.toggle()
        }
    }

    /// The Command-K panel row. The menu item owns the key, so the panel draws the key cap and
    /// leaves the key press to the menu. Nil when the sidebar cannot be toggled.
    static func panelAction(_ presentation: DashboardSidebarPresentation?) -> TranscriberAction? {
        guard let presentation, presentation.canToggle else { return nil }
        return TranscriberAction(
            id: panelActionID,
            title: title(isShown: presentation.isShown),
            symbol: panelSymbol,
            shortcut: shortcut,
            shortcutIsMenuOwned: true
        ) {
            perform(presentation)
        }
    }

    /// The untitled last section of a dashboard page's Command-K panel, holding the sidebar row.
    /// Empty when the sidebar cannot be toggled, so a page never shows a row that does nothing.
    static func panelSections(_ presentation: DashboardSidebarPresentation?) -> [TranscriberActionSection] {
        guard let action = panelAction(presentation) else { return [] }
        return [TranscriberActionSection(id: panelSectionID, actions: [action])]
    }
}
