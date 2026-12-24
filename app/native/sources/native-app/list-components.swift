// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber List Components
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list pieces of the Raycast layout, built once for every list screen: the
// shortcut model and its key cap, the one-line row, the action bar and the action panel.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. SHORTCUT
/// One keyboard shortcut as a list shows it and matches it. A character key is stored
/// lowercased, as AppKit reports it with the modifiers stripped.
struct TranscriberShortcut: Hashable, Sendable {
    enum Key: Hashable, Sendable {
        case character(String)
        case returnKey, escape, delete, upArrow, downArrow, leftArrow, rightArrow
        case f10, menuKey
        case tab, home, end, pageUp, pageDown
    }

    struct Modifiers: OptionSet, Hashable, Sendable {
        let rawValue: Int
        static let command = Modifiers(rawValue: 1 << 0)
        static let shift = Modifiers(rawValue: 1 << 1)
        static let option = Modifiers(rawValue: 1 << 2)
        static let control = Modifiers(rawValue: 1 << 3)
    }

    let key: Key
    let modifiers: Modifiers

    init(_ character: String, _ modifiers: Modifiers = []) {
        self.key = .character(character.lowercased())
        self.modifiers = modifiers
    }

    init(key: Key, _ modifiers: Modifiers = []) {
        self.key = key
        self.modifiers = modifiers
    }

    static let returnKey = TranscriberShortcut(key: .returnKey)
    static let escape = TranscriberShortcut(key: .escape)
    static let upArrow = TranscriberShortcut(key: .upArrow)
    static let downArrow = TranscriberShortcut(key: .downArrow)
    static let leftArrow = TranscriberShortcut(key: .leftArrow)
    static let rightArrow = TranscriberShortcut(key: .rightArrow)

    /// The glyphs a key cap row draws, modifiers first in the macOS order.
    var glyphs: [String] {
        var glyphs: [String] = []
        if modifiers.contains(.control) { glyphs.append("⌃") }
        if modifiers.contains(.option) { glyphs.append("⌥") }
        if modifiers.contains(.shift) { glyphs.append("⇧") }
        if modifiers.contains(.command) { glyphs.append("⌘") }
        switch key {
        // A bare space has no glyph of its own, so its cap names it, as the macOS menus do.
        case .character(let character): glyphs.append(character == " " ? "Space" : character.uppercased())
        case .returnKey: glyphs.append("↵")
        case .escape: glyphs.append("esc")
        case .delete: glyphs.append("⌫")
        case .upArrow: glyphs.append("↑")
        case .downArrow: glyphs.append("↓")
        case .leftArrow: glyphs.append("←")
        case .rightArrow: glyphs.append("→")
        case .f10: glyphs.append("F10")
        case .menuKey: glyphs.append("Menu")
        case .tab: glyphs.append("⇥")
        case .home: glyphs.append("↖")
        case .end: glyphs.append("↘")
        case .pageUp: glyphs.append("⇞")
        case .pageDown: glyphs.append("⇟")
        }
        return glyphs
    }

    var label: String { glyphs.joined() }

    /// Whether the menu bar already answers this shortcut. A list never takes a key a menu item
    /// owns, so the menu keeps working the same on every screen.
    func isOwned(by menu: NSMenu?) -> Bool {
        let character: String
        switch key {
        case .character(let value): character = value
        // AppKit spells a Return key equivalent as a carriage return.
        case .returnKey: character = "\r"
        default: return false
        }
        guard let menu else { return false }
        for item in menu.items {
            if let submenu = item.submenu, isOwned(by: submenu) { return true }
            let equivalent = item.keyEquivalent
            guard !equivalent.isEmpty else { continue }
            var itemModifiers = Self.modifiers(from: item.keyEquivalentModifierMask)
            // AppKit reads an uppercase key equivalent as one that needs Shift.
            if equivalent != equivalent.lowercased() { itemModifiers.insert(.shift) }
            if equivalent.lowercased() == character && itemModifiers == modifiers { return true }
        }
        return false
    }

    /// The AppKit flags of these modifiers, for a menu item that owns the shortcut. The inverse
    /// of `modifiers(from:)`.
    var eventModifierFlags: NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers.contains(.command) { flags.insert(.command) }
        if modifiers.contains(.shift) { flags.insert(.shift) }
        if modifiers.contains(.option) { flags.insert(.option) }
        if modifiers.contains(.control) { flags.insert(.control) }
        return flags
    }

    static func modifiers(from flags: NSEvent.ModifierFlags) -> Modifiers {
        var modifiers: Modifiers = []
        if flags.contains(.command) { modifiers.insert(.command) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.control) { modifiers.insert(.control) }
        return modifiers
    }

    /// Reads a key press. Arrows carry the function and numeric pad flags, which are not
    /// modifiers a person holds, so only the four held modifiers count.
    init?(keyCode: UInt16, characters: String?, flags: NSEvent.ModifierFlags) {
        let modifiers = Self.modifiers(from: flags)
        switch keyCode {
        case 36, 76: self.init(key: .returnKey, modifiers)
        case 53: self.init(key: .escape, modifiers)
        case 51: self.init(key: .delete, modifiers)
        case 126: self.init(key: .upArrow, modifiers)
        case 125: self.init(key: .downArrow, modifiers)
        case 123: self.init(key: .leftArrow, modifiers)
        case 124: self.init(key: .rightArrow, modifiers)
        case 109: self.init(key: .f10, modifiers)
        case 110: self.init(key: .menuKey, modifiers)
        case 48: self.init(key: .tab, modifiers)
        case 115: self.init(key: .home, modifiers)
        case 119: self.init(key: .end, modifiers)
        case 116: self.init(key: .pageUp, modifiers)
        case 121: self.init(key: .pageDown, modifiers)
        default:
            guard let characters, let first = characters.first else { return nil }
            self.init(String(first), modifiers)
        }
    }
}

// MARK: - 4b. LIST SEARCH BAR
extension View {
    /// The top of a list screen: one 48 point line with the search field and its accessories, and
    /// a Graphite hairline under it. In the dashboard the line asks to sit at the window's top
    /// edge, under the see-through titlebar, and its empty parts move the window; a sheet passes
    /// false for both.
    func transcriberListSearchBar(dragsWindow: Bool = true) -> some View {
        self
            .padding(.horizontal, TranscriberTheme.spacing16)
            .frame(height: rem(TranscriberListComponentsMetrics.searchBarHeight))
            .frame(maxWidth: .infinity)
            .transcriberWindowDragArea(dragsWindow)
            .overlay(alignment: .bottom) {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1).allowsHitTesting(false)
            }
            .dashboardReachesTopEdge(dragsWindow)
    }

    /// Lets a press on the empty parts of this view move the window, as a titlebar does, and a
    /// double click act as the titlebar's does. The controls on top keep their own clicks.
    @ViewBuilder
    func transcriberWindowDragArea(_ isEnabled: Bool = true) -> some View {
        if isEnabled {
            background(WindowDragStrip().accessibilityHidden(true))
        } else {
            self
        }
    }

    /// Raycast's inset top highlight: a one point line of white at 7 percent along the top inside
    /// edge of a rounded surface, clipped to its corners.
    func transcriberTopHighlight(radius: CGFloat) -> some View {
        overlay(alignment: .top) {
            Rectangle()
                .fill(TranscriberTheme.textPrimary.opacity(TranscriberListMetrics.topHighlightOpacity))
                .frame(height: 1)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }

}

// MARK: - 7b. REORDERABLE ROW
/// One row of a list the person orders and switches on or off, such as the Manage skills
/// sheet: a drag handle, a native checkbox, the title, the selection plate and a drop line. The
/// surface owns the order, the drag source and the drop targets, so this part only draws the
/// row's states. Every drag needs a keyboard and VoiceOver twin on the surface, such as
/// Option-Command with an arrow and Move up and Move down actions.
struct TranscriberReorderableRow: View {
    let title: String
    let isSelected: Bool
    /// True while a dragged row would land in front of this one.
    let isDropTarget: Bool
    @Binding var isChecked: Bool
    /// What VoiceOver names the checkbox, such as "Show Daily recap in the menu".
    let checkLabel: String
    /// The handle's tooltip, which names the keyboard twin of the drag.
    var handleHelp: String? = nil
    /// Words of the manager's search to mark in the title with the shared highlight.
    var highlightTerms: [String] = []
    /// Puts the check box at the end of the row, under a caption that stands there.
    var checkboxTrails = false
    @State private var hovering = false

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberIcon(.list, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(TranscriberListMetrics.reorderHandleWidth), height: rem(TranscriberListMetrics.actionPanelRowHeight))
                .contentShape(Rectangle())
                .help(handleHelp ?? "")
                .accessibilityHidden(true)
            if !checkboxTrails {
                labelledCheckbox
            }
            highlightedTitle()
                .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                // An unchecked row steps back one ink, so the box is never the only cue.
                .foregroundStyle(isChecked ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.leading, TranscriberListComponentsMetrics.rowTitleLeadingInset)
            Spacer(minLength: 0)
            if checkboxTrails {
                labelledCheckbox
            }
        }
        // A trailing box stands centred under its caption.
        .padding(.trailing, checkboxTrails ? TranscriberTheme.spacing20 : TranscriberTheme.spacing8)
        .frame(maxWidth: .infinity, minHeight: rem(TranscriberListMetrics.actionPanelRowHeight), alignment: .leading)
        // The list stands in a sheet, so its hover is the one of a raised surface.
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: hovering,
                                         radius: TranscriberTheme.cornerMedium, onRaisedSurface: true))
        .overlay(alignment: .top) {
            if isDropTarget { TranscriberDropLine() }
        }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }

    /// The square check box every list draws, at every zoom.
    private var labelledCheckbox: some View {
        Toggle(checkLabel, isOn: $isChecked)
            .toggleStyle(ZoomedCheckboxStyle())
            .labelsHidden()
            .accessibilityLabel(checkLabel)
    }

    private func highlightedTitle() -> Text {
        guard !highlightTerms.isEmpty else { return Text(title) }
        return Text(TranscriberSearchHighlightLogic.attributed(
            title, terms: highlightTerms, font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize)))
    }
}

// MARK: - WINDOW DRAG STRIP
/// An AppKit strip that moves its window from a press, for the parts of the dashboard that sit
/// under the see-through titlebar. `performDrag` works on every supported macOS, so the strip
/// does not wait for SwiftUI's window drag gesture. A double click does what the person chose
/// for a titlebar double click in System Settings.
struct WindowDragStrip: NSViewRepresentable {
    func makeNSView(context: Context) -> StripView { StripView() }
    func updateNSView(_ nsView: StripView, context: Context) {}

    final class StripView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }

        override func mouseDown(with event: NSEvent) {
            guard let window else { return }
            if event.clickCount == 2 {
                switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
                case "Minimize": window.performMiniaturize(nil)
                case "None": break
                default: window.performZoom(nil)
                }
                return
            }
            window.performDrag(with: event)
        }
    }
}

// MARK: - TRANSCRIBER LIST COMPONENTS METRICS
/// Local lengths of the list screen's search line and reorderable rows.
private enum TranscriberListComponentsMetrics {
    /// The search line at the top of a list screen. It is a bar that reaches under the titlebar,
    /// not a row of the list, so it stands off the row heights.
    static let searchBarHeight: CGFloat = 48
    static var rowTitleLeadingInset: CGFloat { rem(2) }
}
