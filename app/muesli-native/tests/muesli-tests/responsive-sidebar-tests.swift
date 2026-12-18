// ───────────────────────────────────────────────────────────────
// MODULE: Responsive Sidebar Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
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
        #expect(zoomedClosed == 1200 - 136 - 1)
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

    @Test("the dismiss layer offers an outside click and Escape triggers")
    func dismissTriggers() {
        #expect(Set(MuesliOverlayDismissTrigger.allCases) == [.outsideClick, .escape])
        #expect(MuesliOverlayDismissTrigger.outsideClick.rawValue == "outsideClick")
        #expect(MuesliOverlayDismissTrigger.escape.rawValue == "escape")
    }
}
