// ───────────────────────────────────────────────────────────────
// MODULE: Responsive Sidebar Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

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

    @Test("only an overlay closed without a choice gives the keyboard back to the toggle")
    func focusReturnsUnlessADestinationWasChosen() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        for close in [presentation.closeOverlay, presentation.escapePressed, presentation.outsideInteraction, presentation.toggle] {
            presentation.openOverlay()
            close()
            #expect(!presentation.isOverlayOpen)
            #expect(presentation.returnsFocusToToggle)
        }
        #expect(presentation.takesFocusReturn())
        #expect(!presentation.takesFocusReturn())
        presentation.openOverlay()
        #expect(!presentation.takesFocusReturn())
        presentation.destinationChosen()
        #expect(!presentation.takesFocusReturn())
        // A window that widens or hides the sidebar has no rail to give the keyboard to.
        presentation.openOverlay()
        presentation.update(isCompact: false)
        presentation.update(isCompact: true)
        #expect(!presentation.takesFocusReturn())
        presentation.openOverlay()
        presentation.update(isHidden: true)
        presentation.update(isHidden: false)
        #expect(!presentation.takesFocusReturn())
    }

    @Test("an open overlay takes the page out of reach of the keyboard and gives it back on close")
    @MainActor
    func overlayContainsTheKeyboard() async throws {
        @MainActor final class Log {
            var railReturns = 0
            var overlayRow = false, pageEnabled = true, pageLooksEnabled = true, pageSuspended = false, railEnabled = true
        }
        struct Column: View {
            let log: Log
            let style: DashboardSidebarPresentationStyle
            let toggle: FocusState<DashboardSidebarFocus?>.Binding
            @Environment(\.isEnabled) private var isEnabled
            @FocusState private var row: Bool
            var body: some View {
                VStack {
                    Text("Toggle").focusable(interactions: .edit)
                        .focused(toggle, equals: style == .overlay ? .overlayToggle : .railToggle)
                    Text("Row").focusable(interactions: .edit).focused($row)
                }
                .onAppear { if style == .overlay { row = true } }
                // A focus that is there at the first draw is no change, so the probes read the first value too.
                .onChange(of: row, initial: true) { _, focused in if style == .overlay { log.overlayRow = focused } }
                .onChange(of: toggle.wrappedValue, initial: true) { _, focus in if style == .rail, focus == .railToggle { log.railReturns += 1 } }
                .onChange(of: isEnabled, initial: true) { _, enabled in if style != .overlay { log.railEnabled = enabled } }
            }
        }
        struct Page: View {
            let log: Log
            @Environment(\.isEnabled) private var isEnabled
            @Environment(\.transcriberLooksEnabled) private var looksEnabled
            @Environment(\.transcriberKeyMonitorsSuspended) private var suspended
            @State private var text = ""
            var body: some View {
                TextField("Search", text: $text)
                    .onChange(of: isEnabled) { _, enabled in log.pageEnabled = enabled }
                    .onChange(of: looksEnabled) { _, looksEnabled in log.pageLooksEnabled = looksEnabled }
                    .onChange(of: suspended) { _, suspended in log.pageSuspended = suspended }
            }
        }
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        let log = Log()
        let window = OffscreenFocusWindow(NSHostingView(rootView:
            // The stand-in toggle takes the keyboard without Keyboard navigation, which a button does not.
            DashboardContentLayout(presentation: presentation, usesCompactQuickNotes: false,
                                   toggleTakesKeyboard: true) { style, focus in
                Column(log: log, style: style, toggle: focus)
            } detail: {
                Page(log: log)
            }))
        defer { window.orderOut(nil) }
        // The responder is what receives the typing, so it is read rather than the page's own focus state.
        // A new window can pick its first focus itself, so the field takes it as a click would give it.
        var pageTypes: Bool { window.firstResponder is NSTextView }
        try await window.settle {
            if !pageTypes, let field = window.textField { window.makeFirstResponder(field) }
            return pageTypes
        }
        #expect(pageTypes, "first responder: \(String(describing: window.firstResponder))")

        presentation.openOverlay()
        try await window.settle { log.overlayRow && !pageTypes && !log.pageEnabled }
        #expect(log.overlayRow)
        #expect(!pageTypes)
        #expect(!log.pageEnabled && !log.railEnabled)
        #expect(log.pageSuspended)
        // The scrim dims the page. Its controls do not change their look under it.
        #expect(log.pageLooksEnabled)

        let returnsBefore = log.railReturns
        presentation.escapePressed()
        // With Keyboard navigation the toggle takes the keyboard. Without it no button can, so the
        // field goes on typing.
        let toggleTakesFocus = NSApplication.shared.isFullKeyboardAccessEnabled
        try await window.settle { (toggleTakesFocus ? log.railReturns > returnsBefore : pageTypes) && log.pageEnabled }
        #expect(toggleTakesFocus ? log.railReturns > returnsBefore : pageTypes)
        #expect(log.pageEnabled && log.railEnabled)
        #expect(!log.pageSuspended)

        log.overlayRow = false
        presentation.openOverlay()
        try await window.settle { log.overlayRow }
        #expect(log.overlayRow)
        let returnsBeforeChoice = log.railReturns
        presentation.destinationChosen()
        try await window.settle { log.pageEnabled }
        // A return to the toggle would come one turn after the close, so let several pass.
        var turns = 0
        try await window.settle { turns += 1; return turns > 20 }
        #expect(!presentation.isOverlayOpen && log.pageEnabled)
        #expect(log.railReturns == returnsBeforeChoice)
    }

    /// Fails when the text a page types in keeps the keyboard under the scrim, when it is lost after
    /// the close, or when the caret comes back at another place.
    @Test("the covered page's text gives up the keyboard and takes it back at the same place")
    @MainActor
    func coveredPageText() throws {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
        let notes = NSTextView(frame: NSRect(x: 0, y: 100, width: 400, height: 200))
        notes.string = "Budget and next steps"
        let search = NSTextField(string: "planning")
        search.frame = NSRect(x: 0, y: 0, width: 200, height: 24)
        content.addSubview(notes)
        content.addSubview(search)
        let window = OffscreenFocusWindow(content)
        defer { window.orderOut(nil) }
        let keyboard = CoveredPageKeyboard()
        keyboard.window = window

        try #require(window.makeFirstResponder(notes))
        notes.setSelectedRange(NSRange(location: 6, length: 3))
        keyboard.suspend()
        #expect(window.firstResponder !== notes)
        #expect(keyboard.holdsEditor)
        #expect(keyboard.resume())
        #expect(window.firstResponder === notes)
        #expect(notes.selectedRange() == NSRange(location: 6, length: 3))
        #expect(!keyboard.resume(), "one close gave the keyboard back twice")

        try #require(window.makeFirstResponder(search))
        (search.currentEditor() as? NSTextView)?.setSelectedRange(NSRange(location: 4, length: 0))
        keyboard.suspend()
        #expect(!(window.firstResponder is NSTextView))
        // A field on a disabled page cannot take it yet.
        search.isEnabled = false
        #expect(!keyboard.resume())
        search.isEnabled = true
        #expect(keyboard.resume())
        #expect((search.currentEditor() as? NSTextView)?.selectedRange() == NSRange(location: 4, length: 0))

        // A page that is gone gets nothing back.
        keyboard.suspend()
        search.removeFromSuperview()
        #expect(!keyboard.resume())
    }

    /// Fails when the hook runs after the change, when the page has already lost the keyboard, or
    /// when folds live in the column, which is drawn anew with each change of form.
    @Test("the model asks for the keyboard before it opens and keeps the folds through every form")
    func openingHookAndFolds() {
        let presentation = DashboardSidebarPresentation()
        presentation.foldedFolderIDs = [7]
        presentation.showsMeetingFolders = false
        var openAtHook: [Bool] = []
        presentation.overlayWillOpen = { openAtHook.append(presentation.isOverlayOpen) }
        presentation.openOverlay()
        #expect(openAtHook.isEmpty)
        presentation.update(isCompact: true)
        presentation.openOverlay()
        presentation.openOverlay()
        presentation.escapePressed()
        presentation.update(isCompact: false)
        #expect(openAtHook == [false])
        #expect(presentation.foldedFolderIDs == [7])
        #expect(!presentation.showsMeetingFolders)
    }

    @Test("closing the overlay leaves the text field of the page alone")
    @MainActor
    func overlayCloseLeavesTheTextFieldAlone() async throws {
        struct Page: View {
            @State private var text = "Weekly planning"
            var body: some View { TextField("Meeting Title", text: $text) }
        }
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        let window = OffscreenFocusWindow(NSHostingView(rootView:
            DashboardContentLayout(presentation: presentation, usesCompactQuickNotes: false) { style, focus in
                Button("Toggle") {}.focused(focus, equals: style == .overlay ? .overlayToggle : .railToggle)
            } detail: {
                Page()
            }))
        defer { window.orderOut(nil) }
        try await window.settle { window.textField != nil }
        // A new window can pick its first focus itself, so the keyboard starts nowhere.
        window.makeFirstResponder(nil)
        presentation.openOverlay()
        try await window.settle { window.textField?.isEnabled == false }
        presentation.escapePressed()
        try await window.settle { window.textField?.isEnabled == true }
        // The return to the toggle repeats for twenty turns, so let them all pass.
        var turns = 0
        try await window.settle { turns += 1; return turns > 60 }
        #expect((window.firstResponder as? NSTextView)?.isFieldEditor != true,
                "first responder: \(String(describing: window.firstResponder))")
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
        #expect(!TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 0, y: 0), protectedFrame: panel))
        #expect(!TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 195.5, y: 500), protectedFrame: panel))
        #expect(TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 196, y: 500), protectedFrame: panel))
        #expect(TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 600, y: 759), protectedFrame: panel))
        #expect(TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 300, y: -1), protectedFrame: panel))
        #expect(TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 300, y: 760), protectedFrame: panel))
    }

    @Test("a composition or an edit inside the overlay takes Escape before the overlay")
    func textInputTakesEscapeFirst() {
        let panel = CGRect(x: 0, y: 0, width: 196, height: 760)
        #expect(TranscriberOverlayDismissGeometry.textInputTakesEscape(isComposing: true, editorCenter: nil, protectedFrame: panel))
        #expect(TranscriberOverlayDismissGeometry.textInputTakesEscape(
            isComposing: false, editorCenter: CGPoint(x: 90, y: 200), protectedFrame: panel))
        #expect(!TranscriberOverlayDismissGeometry.textInputTakesEscape(
            isComposing: false, editorCenter: CGPoint(x: 400, y: 40), protectedFrame: panel))
        #expect(!TranscriberOverlayDismissGeometry.textInputTakesEscape(isComposing: false, editorCenter: nil, protectedFrame: panel))
    }

    @Test("the dismiss layer offers an outside click and Escape triggers")
    func dismissTriggers() {
        #expect(Set(TranscriberOverlayDismissTrigger.allCases) == [.outsideClick, .escape])
        #expect(TranscriberOverlayDismissTrigger.outsideClick.rawValue == "outsideClick")
        #expect(TranscriberOverlayDismissTrigger.escape.rawValue == "escape")
    }
}

@Suite("Sidebar toggle shortcut")
struct SidebarToggleShortcutTests {
    @Test("one Control-Command-S constant feeds the menu key, the tooltips and the panel row")
    func shortcutConstant() {
        let shortcut = DashboardSidebarCommand.shortcut
        #expect(shortcut == TranscriberShortcut("s", [.control, .command]))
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
        #expect(SidebarSection.of(.insights) == .capture)
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 740, factor: 2))
        #expect(SidebarRailLogic.scrollTarget(selected: .dictionary, in: []) == nil)
    }

    @Test("the pinned Settings row survives 1410 by 690 and 520 by 600 at 150 percent")
    func pinnedFooterSurvivesShortWindowsAt150() throws {
        TranscriberTheme.zoom.set(.percent150)
        defer {
            TranscriberTheme.zoom.set(.actualSize)
            UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
        }
        // rem(360) at 150 percent is 540 drawn points, inside both window heights, so the column
        // keeps the pinned footer form and Settings stays at its foot while the rows scroll.
        // The old 480 took 720 drawn points and pushed the row out of a 690 point window.
        #expect(rem(360) == 540)
        #expect(rem(360) <= 690 && rem(360) <= 600)
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/organisms/sidebar-view.swift"), encoding: .utf8)
        #expect(source.contains("private var pinnedFooterMinimumHeight: CGFloat { rem(360) }"))
    }
}
