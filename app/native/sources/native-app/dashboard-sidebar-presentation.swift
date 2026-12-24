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
/// The sidebar toggles the layout can focus: the rail's when the compact overlay closes, and the
/// overlay's own when it opens on a page without a row.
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
    /// True when the overlay last closed without a choice in it, so the keyboard goes back to the
    /// toggle. A chosen destination takes the reader to its page instead.
    private(set) var returnsFocusToToggle = false
    /// Counts the openings. An overlay reopened while it still slides out would otherwise keep the
    /// leaving view, which never appears again and so never takes the keyboard.
    private(set) var overlayOpenings = 0
    /// Folders the person folded in the sidebar's tree, and whether the tree itself is open. They
    /// live here because the column is drawn anew each time the window changes its form.
    var foldedFolderIDs: Set<Int64> = []
    var showsMeetingFolders = true
    /// Runs right before the overlay opens, while the page still holds the keyboard.
    @ObservationIgnored var overlayWillOpen: () -> Void = {}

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
        returnsFocusToToggle = false
    }

    /// Records whether the layout hides the whole sidebar. Hiding it closes the overlay, so an
    /// overlay can never be open behind a layout that does not draw it.
    func update(isHidden: Bool) {
        guard isHidden != isHiddenByLayout else { return }
        isHiddenByLayout = isHidden
        if isHidden {
            isOverlayOpen = false
            returnsFocusToToggle = false
        }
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
        if !isOverlayOpen { overlayWillOpen() }
        isOverlayOpen = true
        overlayOpenings += 1
        returnsFocusToToggle = true
    }

    /// Whether the rail that just appeared takes the keyboard, which it does once for a close.
    func takesFocusReturn() -> Bool {
        guard returnsFocusToToggle, style == .rail else { return false }
        returnsFocusToToggle = false
        return true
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
        returnsFocusToToggle = false
        isOverlayOpen = false
    }
}

// MARK: - 4. COVERED PAGE KEYBOARD
/// Takes the keyboard from the text a page is typing in when the overlay covers it, and gives it
/// back afterwards. Disabling the page is not enough on its own: a text field loses its place, and
/// a native text view goes on typing under the scrim.
@MainActor
final class CoveredPageKeyboard {
    weak var window: NSWindow?
    private weak var editor: NSView?
    private var selection = NSRange(location: 0, length: 0)

    var holdsEditor: Bool { editor != nil }

    func suspend() {
        editor = nil
        guard let window, let text = window.firstResponder as? NSTextView else { return }
        // A text field types through an editor the whole window shares, so the field is what returns.
        editor = text.isFieldEditor ? text.delegate as? NSView : text
        selection = text.selectedRange()
        window.makeFirstResponder(nil)
    }

    /// False while the text cannot take the keyboard yet, or when its page is gone.
    func resume() -> Bool {
        guard let window, let editor, editor.window === window, !editor.isHiddenOrHasHiddenAncestor,
              editor.acceptsFirstResponder, window.makeFirstResponder(editor) else { return false }
        self.editor = nil
        let text = editor as? NSTextView ?? (editor as? NSTextField)?.currentEditor() as? NSTextView
        if let text, NSMaxRange(selection) <= (text.string as NSString).length { text.setSelectedRange(selection) }
        return true
    }
}

/// Tells the covered page's keyboard which window it belongs to.
struct CoveredPageWindowReader: NSViewRepresentable {
    let keyboard: CoveredPageKeyboard

    final class Reader: NSView {
        var keyboard: CoveredPageKeyboard?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            keyboard?.window = window
        }
    }

    func makeNSView(context: Context) -> Reader {
        let view = Reader()
        view.keyboard = keyboard
        return view
    }

    func updateNSView(_ view: Reader, context: Context) {
        view.keyboard = keyboard
        if let window = view.window { keyboard.window = window }
    }
}

// MARK: - 5. TOGGLE COMMAND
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
