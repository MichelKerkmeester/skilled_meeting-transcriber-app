// ───────────────────────────────────────────────────────────────
// MODULE: Dashboard Sidebar Presentation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
import Foundation
import Observation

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

    /// Updates the mode from the window width. Entering compact starts as the rail and leaving
    /// compact closes the overlay and restores the remembered regular choice.
    func update(isCompact: Bool) {
        let next: DashboardSidebarMode = isCompact ? .compact : .regular
        guard next != mode else { return }
        mode = next
        isOverlayOpen = false
    }

    /// Updates the mode from the window content width with the same unzoomed points rule as the
    /// layout breakpoint.
    func update(width: CGFloat, factor: CGFloat = MuesliTheme.zoom.factor) {
        update(isCompact: DashboardWindowLayout.usesCompactSidebar(width: width, factor: factor))
    }

    /// The sidebar's toggle action. In regular mode it flips the remembered collapse choice. In
    /// compact mode it opens the overlay from the rail or closes it from the overlay.
    func toggle() {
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
        guard mode == .compact else { return }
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
