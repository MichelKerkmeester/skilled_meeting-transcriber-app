// ───────────────────────────────────────────────────────────────
// MODULE: Responsive Sidebar Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Responsive sidebar")
struct ResponsiveSidebarTests {
    @Test("the compact breakpoint compares in unzoomed points at two zoom factors")
    func breakpointComparesUnzoomedPoints() {
        #expect(DashboardWindowLayout.sidebarOverlayBreakpoint == 760)
        #expect(DashboardWindowLayout.collapsedSidebarWidth == 68)
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 759, factor: 1))
        #expect(!DashboardWindowLayout.usesCompactSidebar(width: 760, factor: 1))
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 600, factor: 1))
        #expect(!DashboardWindowLayout.usesCompactSidebar(width: 860, factor: 1))
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 1519, factor: 2))
        #expect(!DashboardWindowLayout.usesCompactSidebar(width: 1520, factor: 2))
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 1225, factor: 2))
        #expect(!DashboardWindowLayout.usesCompactSidebar(width: 2000, factor: 2))
        // One unzoomed width at 200 percent is the same rule as double that width at 100 percent.
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 600 * 2, factor: 2)
            == DashboardWindowLayout.usesCompactSidebar(width: 600, factor: 1))
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 860 * 2, factor: 2)
            == DashboardWindowLayout.usesCompactSidebar(width: 860, factor: 1))
    }

    @Test("the model follows the window width across the breakpoint")
    func modelFollowsWindowWidth() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(width: 860, factor: 1)
        #expect(presentation.mode == .regular)
        #expect(presentation.style == .inline)
        presentation.update(width: 759, factor: 1)
        #expect(presentation.mode == .compact)
        #expect(presentation.style == .rail)
        presentation.update(width: 1520, factor: 2)
        #expect(presentation.mode == .regular)
        #expect(presentation.style == .inline)
    }

    @Test("the compact sidebar starts as the rail whatever the wide choice is")
    func compactStartsWithRail() {
        let expanded = DashboardSidebarPresentation()
        expanded.update(isCompact: true)
        #expect(expanded.mode == .compact)
        #expect(expanded.style == .rail)
        #expect(expanded.overlayState == .closed)
        #expect(expanded.isCollapsed)
        #expect(!expanded.isOverlayOpen)
        #expect(!expanded.isWideCollapsed)

        let collapsed = DashboardSidebarPresentation()
        collapsed.toggle()
        #expect(collapsed.isWideCollapsed)
        #expect(collapsed.style == .rail)
        collapsed.update(isCompact: true)
        #expect(collapsed.mode == .compact)
        #expect(collapsed.style == .rail)
        #expect(collapsed.isCollapsed)
        #expect(!collapsed.isOverlayOpen)
        #expect(collapsed.isWideCollapsed)
    }

    @Test("opening the overlay shows the full sidebar above the detail")
    func overlayOpens() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        presentation.openOverlay()
        #expect(presentation.isOverlayOpen)
        #expect(presentation.overlayState == .open)
        #expect(presentation.style == .overlay)
        #expect(!presentation.isCollapsed)

        // The rail button runs the same toggle as the wide toggle and opens the overlay here.
        let toggled = DashboardSidebarPresentation()
        toggled.update(isCompact: true)
        toggled.toggle()
        #expect(toggled.isOverlayOpen)
        #expect(toggled.style == .overlay)
        #expect(!toggled.isWideCollapsed)
    }

    @Test("opening the overlay is ignored in regular mode")
    func overlayNeedsCompactMode() {
        let presentation = DashboardSidebarPresentation()
        presentation.openOverlay()
        #expect(!presentation.isOverlayOpen)
        #expect(presentation.style == .inline)
        presentation.toggle()
        #expect(presentation.isWideCollapsed)
        #expect(presentation.style == .rail)
        #expect(!presentation.isOverlayOpen)
    }

    @Test("an outside interaction closes the overlay")
    func outsideInteractionClosesOverlay() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        presentation.openOverlay()
        presentation.outsideInteraction()
        #expect(!presentation.isOverlayOpen)
        #expect(presentation.style == .rail)
        #expect(!presentation.isWideCollapsed)
    }

    @Test("the collapse button closes the overlay")
    func collapseButtonClosesOverlay() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        presentation.toggle()
        #expect(presentation.isOverlayOpen)
        presentation.toggle()
        #expect(!presentation.isOverlayOpen)
        #expect(presentation.style == .rail)
        #expect(!presentation.isWideCollapsed)
    }

    @Test("Escape closes the overlay")
    func escapeClosesOverlay() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        presentation.openOverlay()
        presentation.escapePressed()
        #expect(!presentation.isOverlayOpen)
        #expect(presentation.style == .rail)
        #expect(!presentation.isWideCollapsed)
    }

    @Test("choosing a destination closes the overlay")
    func destinationChoiceClosesOverlay() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        presentation.openOverlay()
        presentation.destinationChosen()
        #expect(!presentation.isOverlayOpen)
        #expect(presentation.style == .rail)
        #expect(!presentation.isWideCollapsed)
    }

    @Test("the window growing past the breakpoint closes the overlay")
    func leavingCompactClosesOverlay() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        presentation.openOverlay()
        presentation.update(isCompact: false)
        #expect(!presentation.isOverlayOpen)
        #expect(presentation.mode == .regular)
        #expect(presentation.style == .inline)
        #expect(!presentation.isWideCollapsed)
    }

    @Test("the wide collapse choice survives a compact round trip")
    func wideModeMemoryAcrossCompactRoundTrip() {
        let collapsed = DashboardSidebarPresentation()
        collapsed.toggle()
        #expect(collapsed.isWideCollapsed)
        collapsed.update(isCompact: true)
        collapsed.openOverlay()
        #expect(collapsed.style == .overlay)
        #expect(collapsed.isWideCollapsed)
        collapsed.outsideInteraction()
        #expect(collapsed.isWideCollapsed)
        collapsed.update(isCompact: false)
        #expect(collapsed.style == .rail)
        #expect(collapsed.isWideCollapsed)
        #expect(!collapsed.isOverlayOpen)

        let expanded = DashboardSidebarPresentation()
        expanded.update(isCompact: true)
        expanded.openOverlay()
        expanded.destinationChosen()
        expanded.update(isCompact: false)
        #expect(expanded.style == .inline)
        #expect(!expanded.isWideCollapsed)
        #expect(!expanded.isOverlayOpen)
    }

    @Test("opening the overlay never changes the remembered wide choice")
    func overlayNeverChangesWideChoice() {
        let collapsed = DashboardSidebarPresentation()
        collapsed.toggle()
        collapsed.update(isCompact: true)
        collapsed.openOverlay()
        #expect(collapsed.isWideCollapsed)
        collapsed.toggle()
        #expect(!collapsed.isOverlayOpen)
        #expect(collapsed.isWideCollapsed)
        collapsed.toggle()
        collapsed.escapePressed()
        #expect(collapsed.isWideCollapsed)
    }

    @Test("the detail width stays the same while the compact overlay is open")
    func detailWidthUnchangedWhileOverlayOpen() {
        let closed = DashboardWindowLayout.detailWidth(windowWidth: 600, style: .rail, hairline: 1, factor: 1)
        let open = DashboardWindowLayout.detailWidth(windowWidth: 600, style: .overlay, hairline: 1, factor: 1)
        #expect(closed == open)
        #expect(closed == 531)
        #expect(DashboardWindowLayout.detailWidth(windowWidth: 760, style: .inline, hairline: 1, factor: 1) == 563)
        #expect(DashboardWindowLayout.inlineWidth(for: .inline, factor: 1) == 196)
        #expect(DashboardWindowLayout.inlineWidth(for: .rail, factor: 1) == 68)
        #expect(DashboardWindowLayout.inlineWidth(for: .overlay, factor: 1) == 68)
        let zoomedClosed = DashboardWindowLayout.detailWidth(windowWidth: 1200, style: .rail, hairline: 1, factor: 2)
        let zoomedOpen = DashboardWindowLayout.detailWidth(windowWidth: 1200, style: .overlay, hairline: 1, factor: 2)
        #expect(zoomedClosed == zoomedOpen)
        #expect(zoomedClosed == CGFloat(1063))
    }
}

@Suite("Overlay dismiss layer")
struct OverlayDismissLayerTests {
    @Test("the protected frame counts its edge as inside and anything beyond as outside")
    func protectedFrameGeometry() {
        let panel = CGRect(x: 0, y: 0, width: 196, height: 760)
        #expect(!MuesliOverlayDismissGeometry.isOutside(point: CGPoint(x: 0, y: 0), protectedFrame: panel))
        #expect(!MuesliOverlayDismissGeometry.isOutside(point: CGPoint(x: 195.5, y: 500), protectedFrame: panel))
        #expect(MuesliOverlayDismissGeometry.isOutside(point: CGPoint(x: 196, y: 500), protectedFrame: panel))
        #expect(MuesliOverlayDismissGeometry.isOutside(point: CGPoint(x: 600, y: 759), protectedFrame: panel))
        #expect(MuesliOverlayDismissGeometry.isOutside(point: CGPoint(x: 300, y: -1), protectedFrame: panel))
        #expect(MuesliOverlayDismissGeometry.isOutside(point: CGPoint(x: 300, y: 760), protectedFrame: panel))
    }

    @Test("a composition or an edit inside the overlay takes Escape before the overlay")
    func textInputTakesEscapeFirst() {
        let panel = CGRect(x: 0, y: 0, width: 196, height: 760)
        #expect(MuesliOverlayDismissGeometry.textInputTakesEscape(isComposing: true, editorCenter: nil, protectedFrame: panel))
        #expect(MuesliOverlayDismissGeometry.textInputTakesEscape(
            isComposing: false, editorCenter: CGPoint(x: 90, y: 200), protectedFrame: panel))
        #expect(!MuesliOverlayDismissGeometry.textInputTakesEscape(
            isComposing: false, editorCenter: CGPoint(x: 400, y: 40), protectedFrame: panel))
        #expect(!MuesliOverlayDismissGeometry.textInputTakesEscape(isComposing: false, editorCenter: nil, protectedFrame: panel))
    }

    @Test("the dismiss layer offers an outside click and Escape triggers")
    func dismissTriggers() {
        #expect(Set(MuesliOverlayDismissTrigger.allCases) == [.outsideClick, .escape])
        #expect(MuesliOverlayDismissTrigger.outsideClick.rawValue == "outsideClick")
        #expect(MuesliOverlayDismissTrigger.escape.rawValue == "escape")
    }
}

@Suite("Sidebar toggle shortcut")
struct SidebarToggleShortcutTests {
    @Test("one Control-Command-S constant feeds the menu key, the tooltips and the panel row")
    func shortcutConstant() {
        let shortcut = DashboardSidebarCommand.shortcut
        #expect(shortcut == MuesliShortcut("s", [.control, .command]))
        #expect(shortcut.label == "⌃⌘S")
        #expect(DashboardSidebarCommand.menuKeyEquivalent == "s")
        #expect(DashboardSidebarCommand.menuModifierMask == [.control, .command])
        #expect(DashboardSidebarCommand.menuTitle(isShown: true) == "Hide Sidebar")
        #expect(DashboardSidebarCommand.menuTitle(isShown: false) == "Show Sidebar")
        #expect(DashboardSidebarCommand.helpText(isShown: true) == "Hide sidebar ⌃⌘S")
        #expect(DashboardSidebarCommand.helpText(isShown: false) == "Show sidebar ⌃⌘S")
        #expect(SidebarToggleButton(isCollapsed: false) {}.helpText == "Hide sidebar ⌃⌘S")
        #expect(SidebarToggleButton(isCollapsed: true) {}.helpText == "Show sidebar ⌃⌘S")
    }

    @Test("the View menu owns Control-Command-S once, through the sidebar item")
    @MainActor func viewMenuOwnsTheShortcut() {
        let menu = AppDelegate().standardMenus().mainMenu
        let viewMenu = menu.item(withTitle: "View")?.submenu
        let item = viewMenu?.items.first { $0.action == #selector(AppDelegate.toggleDashboardSidebar(_:)) }
        #expect(item?.title == "Hide Sidebar")
        #expect(item?.keyEquivalent == "s")
        #expect(item?.keyEquivalentModifierMask == [.control, .command])
        #expect(DashboardSidebarCommand.shortcut.isOwned(by: menu))
        #expect(ShortcutsTableLogic.menuItem(owning: DashboardSidebarCommand.shortcut, in: menu) === item)
    }

    @Test("the Shortcuts table names the sidebar row the same whichever title the menu last showed")
    @MainActor func shortcutsTableRowIsStable() throws {
        let menu = AppDelegate().standardMenus().mainMenu
        let item = try #require(ShortcutsTableLogic.menuItem(owning: DashboardSidebarCommand.shortcut, in: menu))
        func sidebarRow() -> ShortcutsTableEntry? {
            ShortcutsTableLogic.menuEntries(menu).first { $0.binding == .fixed(DashboardSidebarCommand.shortcut) }
        }
        let shownRow = try #require(sidebarRow())
        #expect(shownRow.title == "Show or hide sidebar")
        item.title = DashboardSidebarCommand.menuTitle(isShown: false)
        let hiddenRow = try #require(sidebarRow())
        #expect(hiddenRow.title == shownRow.title)
        #expect(hiddenRow.id == shownRow.id)

        var config = AppConfig()
        config.enableFeedbackCapture = true
        config.feedbackCaptureHotkey = .combination(modifiers: [.control, .command], keyCode: 1)
        #expect(ShortcutConflictLogic.note(for: .feedbackCapture, config: config, menu: menu)
                == "Conflicts with Show or hide sidebar in the menu")
    }

    @Test("the shortcut toggles the wide sidebar between expanded and the rail")
    func toggleInRegularMode() {
        let presentation = DashboardSidebarPresentation()
        #expect(presentation.isShown)
        DashboardSidebarCommand.perform(presentation)
        #expect(presentation.style == .rail)
        #expect(presentation.isWideCollapsed)
        #expect(!presentation.isShown)
        DashboardSidebarCommand.perform(presentation)
        #expect(presentation.style == .inline)
        #expect(!presentation.isWideCollapsed)
    }

    @Test("the shortcut opens and closes the compact overlay and leaves the wide choice alone")
    func toggleInCompactMode() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        #expect(!presentation.isShown)
        DashboardSidebarCommand.perform(presentation)
        #expect(presentation.style == .overlay)
        #expect(presentation.isShown)
        DashboardSidebarCommand.perform(presentation)
        #expect(presentation.style == .rail)
        #expect(!presentation.isWideCollapsed)
    }

    @Test("a sidebar the layout hides cannot be toggled and closes its overlay")
    func hiddenSidebarIgnoresTheToggle() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        presentation.toggle()
        #expect(presentation.isOverlayOpen)
        presentation.update(isHidden: true)
        #expect(!presentation.isOverlayOpen)
        #expect(!presentation.canToggle)
        DashboardSidebarCommand.perform(presentation)
        presentation.openOverlay()
        #expect(!presentation.isOverlayOpen)
        #expect(DashboardSidebarCommand.panelAction(presentation) == nil)
        #expect(DashboardSidebarCommand.panelSections(presentation).isEmpty)
        presentation.update(isHidden: false)
        #expect(presentation.canToggle)
        #expect(presentation.style == .rail)
    }

    @Test("the panel row shows the key cap, leaves the key to the menu and toggles")
    func panelRow() throws {
        #expect(DashboardSidebarCommand.panelSections(nil).isEmpty)
        let presentation = DashboardSidebarPresentation()
        let action = try #require(DashboardSidebarCommand.panelAction(presentation))
        #expect(action.id == DashboardSidebarCommand.panelActionID)
        #expect(action.title == "Hide sidebar")
        #expect(action.shortcut == DashboardSidebarCommand.shortcut)
        #expect(action.shortcutIsMenuOwned)
        action.perform()
        #expect(presentation.isWideCollapsed)
        #expect(DashboardSidebarCommand.panelAction(presentation)?.title == "Show sidebar")
        let sections = DashboardSidebarCommand.panelSections(presentation)
        #expect(sections.map(\.id) == [DashboardSidebarCommand.panelSectionID])
        #expect(sections.first?.title == nil)
    }
}


extension ResponsiveSidebarTests {
    @Test("At 200 percent zoom the compact rail centers the full selected Dictionary target and pins Settings")
    func compactRailRevealsCompleteSelectedTargetAtZoom() {
        let order = SidebarOrder.displayOrder(from: "")
        #expect(order.contains(.dictionary))
        #expect(SidebarRailLogic.scrollTarget(selected: .dictionary, in: order) == .dictionary)
        #expect(SidebarRailLogic.scrollAnchor == .center)
        // Settings sits outside the scrolling order at the foot, so the rail keeps it pinned while the rows scroll.
        #expect(!order.contains(.settings))
        #expect(SidebarOrder.footer.last == .settings)
        #expect(SidebarSection.of(.dictionary) == .library)
        #expect(SidebarSection.of(.vidshots) == .capture)
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 740, factor: 2))
        #expect(SidebarRailLogic.scrollTarget(selected: .dictionary, in: []) == nil)
    }
}
