// ───────────────────────────────────────────────────────────────
// MODULE: Muesli List Components
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list pieces of the Raycast layout, built once for every list screen: the
// shortcut model and its key cap, the one-line row, the bottom action bar and the action panel.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. SHORTCUT
/// One keyboard shortcut as a list shows it and matches it. A character key is stored
/// lowercased, as AppKit reports it with the modifiers stripped.
struct MuesliShortcut: Hashable, Sendable {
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

    static let returnKey = MuesliShortcut(key: .returnKey)
    static let escape = MuesliShortcut(key: .escape)
    static let upArrow = MuesliShortcut(key: .upArrow)
    static let downArrow = MuesliShortcut(key: .downArrow)
    static let leftArrow = MuesliShortcut(key: .leftArrow)
    static let rightArrow = MuesliShortcut(key: .rightArrow)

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

// MARK: - 3. KEY CAP
/// The Raycast key cap: one cap per shortcut, its glyphs set together ("⌘⇧M"), a Graphite fill,
/// a hairline edge, a 4 point radius and the inset top highlight the secondary buttons carry.
struct MuesliKeyCap: View {
    let glyph: String

    var body: some View {
        Text(glyph)
            .font(MuesliTheme.font(size: 11, weight: .medium))
            .foregroundStyle(MuesliTheme.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, rem(5))
            .frame(minWidth: rem(18), minHeight: rem(17))
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: rem(4))
                        .fill(Color.white.opacity(MuesliControlDepth.highlightOpacity(.edge, increasedContrast: false)))
                    RoundedRectangle(cornerRadius: rem(4))
                        .fill(MuesliTheme.surfacePrimary)
                        .padding(.top, MuesliControlDepth.lipHeight)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: rem(4))
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
            }
            .fixedSize()
    }
}

/// One key cap for one shortcut, read to VoiceOver as the shortcut's text.
struct MuesliShortcutHint: View {
    let shortcut: MuesliShortcut

    var body: some View {
        MuesliKeyCap(glyph: shortcut.label)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(shortcut.label)
    }
}

// MARK: - 4. LIST ROW
/// The numbers of a Raycast list: one 36 point line per item, a 13 point title and a 56 point
/// time column.
enum MuesliListMetrics {
    static let rowHeight: CGFloat = 36
    static let titleSize: CGFloat = 13
    static let leadingTextWidth: CGFloat = 56
    /// The white of the inset top highlight on a selected row and on the action panel.
    static let topHighlightOpacity: Double = 0.07
    /// The action panel's own numbers, shared by the panel and the anchored menu placement so
    /// the measured panel and its placement cannot drift apart.
    static let actionPanelWidth: CGFloat = 330
    static let actionPanelSearchHeight: CGFloat = 34
    /// The key line under a panel's list, the height of a compact control.
    static let actionPanelFooterHeight: CGFloat = 26
    /// The wider panel of a picker whose rows carry badges, such as the chat's model picker.
    static let pickerPanelWidth: CGFloat = 420
    static let actionPanelHairline: CGFloat = 1
    static let actionPanelScrollCap: CGFloat = 340
    static let actionPanelRowHeight: CGFloat = 32
    static let actionPanelPadding: CGFloat = 6
    static var actionPanelMaxHeight: CGFloat {
        actionPanelSearchHeight + actionPanelHairline + actionPanelScrollCap
    }
    /// A row with a description line under its title, as a skill or a template lists.
    static let actionPanelTwoLineRowHeight: CGFloat = 46
    /// The panel of a list whose rows carry a description line, such as Chat's skills menu.
    static let describedPanelWidth: CGFloat = 440
    /// The notice part above the list before it is measured: a two-line callout and its margins.
    static let actionPanelNoticeHeight: CGFloat = 76
    /// The preview part under the list before it is measured: two lines of text and padding.
    static let actionPanelPreviewHeight: CGFloat = 58
    /// The drag handle's slot in a reorderable row, wide enough to grab with the pointer.
    static let reorderHandleWidth: CGFloat = 20
}

enum MuesliListIcon: Hashable {
    case symbol(String)
    case avatar(String)
    /// A plain 15 point Iron square with a 4 point radius, for an item the row names by its title.
    case swatch
}

enum MuesliListAccessory: Hashable {
    case tag(String, MuesliBadgeTone)
    case folder(String)
    case text(String)
    /// A small gray symbol, read to VoiceOver by its label.
    case symbol(String, label: String)
    case shortcut(MuesliShortcut)
    /// A 6 point status dot where a chip has no room, read to VoiceOver by its label.
    case dot(MuesliBadgeTone, label: String)
    /// A 7 point open ring in the same hue, for a status that ended, so it never reads as a live dot.
    case ring(MuesliBadgeTone, label: String)
}

/// The selected plate of a keyboard list: the selected surface gray with a one point white line
/// along its top inside edge, so a selected row is lighter than its neighbours and keeps a
/// key-cap edge without outshining the text on it.
struct MuesliSelectionPlate: View {
    let isSelected: Bool
    var isHovering = false
    var radius: CGFloat = MuesliTheme.cornerMedium

    var body: some View {
        ZStack {
            if isSelected {
                RoundedRectangle(cornerRadius: radius)
                    .fill(MuesliTheme.surfaceSelected)
                    .muesliTopHighlight(radius: radius)
            } else if isHovering {
                RoundedRectangle(cornerRadius: radius)
                    .fill(MuesliTheme.backgroundHover)
            }
        }
        .allowsHitTesting(false)
    }
}

/// One line per item: a 16 point icon, the title, an optional subtitle and the accessories on
/// the right. A click selects, a double click or return runs the primary action.
struct MuesliListRow: View {
    let icon: MuesliListIcon?
    let title: String
    var subtitle: String? = nil
    /// Words of a search to tint in the subtitle, so a reader sees why a row came back.
    var subtitleHighlights: [String] = []
    /// A gray accessory before the icon in tabular figures, such as the time of an activity feed row.
    var leadingText: String? = nil
    var accessories: [MuesliListAccessory] = []
    var avatars: MuesliAvatarStack? = nil
    /// The title ink. A row inside a detail pane takes the pane's softer text, as Raycast draws it.
    var titleInk: Color = MuesliTheme.textPrimary
    let isSelected: Bool
    var accessibilityHint: String = "Open"
    let onSelect: () -> Void
    let onActivate: () -> Void
    @State private var isHovering = false

    var body: some View {
        HStack(spacing: rem(10)) {
            if let leadingText {
                Text(leadingText)
                    .font(MuesliTheme.font(size: 12))
                    .monospacedDigit()
                    .foregroundStyle(MuesliTheme.listAsh)
                    .lineLimit(1)
                    .frame(width: rem(MuesliListMetrics.leadingTextWidth), alignment: .leading)
            }
            if let icon {
                iconView(icon)
            }
            Text(title)
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: .medium))
                .foregroundStyle(titleInk)
                .lineLimit(1)
                .truncationMode(.tail)
            if let subtitle, !subtitle.isEmpty {
                subtitleText(subtitle)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: rem(8))
            HStack(spacing: rem(8)) {
                ForEach(accessories.filter { avatars == nil || !$0.isClockOrDuration }, id: \.self) { accessory in
                    accessoryView(accessory)
                }
                avatars
                ForEach(Array((avatars == nil ? [] : accessories.filter(\.isClockOrDuration)).enumerated()), id: \.offset) { _, accessory in
                    accessoryView(accessory)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
        }
        .padding(.horizontal, rem(10))
        .frame(maxWidth: .infinity, minHeight: rem(avatars == nil ? MuesliListMetrics.rowHeight : MuesliBrowserMetrics.meeting), alignment: .leading)
        .background(MuesliSelectionPlate(isSelected: isSelected, isHovering: isHovering, radius: rem(7)))
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onActivate)
        .simultaneousGesture(TapGesture().onEnded { onSelect() })
        .onHover { isHovering = $0 }
        .accessibilityElement(children: avatars == nil ? .combine : .contain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onActivate)
        .accessibilityHint(accessibilityHint)
    }

    private func subtitleText(_ subtitle: String) -> Text {
        guard !subtitleHighlights.isEmpty else { return Text(subtitle) }
        return Text(SearchExcerptHighlight.attributed(subtitle, terms: subtitleHighlights))
    }

    @ViewBuilder
    private func iconView(_ icon: MuesliListIcon) -> some View {
        switch icon {
        case .symbol(let name):
            MuesliStoredIcon(symbol: name, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(15), height: rem(15))
                .accessibilityHidden(true)
        case .avatar(let name):
            MuesliListAvatar(name: name)
        case .swatch:
            RoundedRectangle(cornerRadius: rem(4))
                .fill(MuesliTheme.listIron)
                .frame(width: rem(15), height: rem(15))
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func accessoryView(_ accessory: MuesliListAccessory) -> some View {
        switch accessory {
        case .tag(let text, let tone):
            MuesliBadge(text: text, tone: tone, neutralInk: MuesliTheme.textSecondary)
        case .folder(let name):
            MuesliBadge(text: name, tone: .neutral, neutralInk: MuesliTheme.textSecondary)
                .accessibilityLabel("Folder \(name)")
        case .text(let text):
            Text(text)
                .font(MuesliTheme.metadata())
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.listAsh)
                .lineLimit(1)
        case .symbol(let name, let label):
            MuesliStoredIcon(symbol: name, size: MuesliTheme.glyphSmall, label: label)
                .foregroundStyle(MuesliTheme.listAsh)
                .help(label)
        case .shortcut(let shortcut):
            MuesliShortcutHint(shortcut: shortcut)
        case .dot(let tone, let label):
            Circle()
                .fill(Self.dotColor(tone))
                .frame(width: rem(6), height: rem(6))
                .help(label)
                .accessibilityLabel(label)
        case .ring(let tone, let label):
            Circle()
                .strokeBorder(Self.dotColor(tone), lineWidth: rem(1.5))
                .frame(width: rem(7), height: rem(7))
                .help(label)
                .accessibilityLabel(label)
        }
    }

    /// Coral for live, amber for working, green for done, as the color ledger assigns them.
    static func dotColor(_ tone: MuesliBadgeTone) -> Color {
        switch tone {
        case .destructive: return MuesliTheme.recording
        case .warning: return MuesliTheme.warningText
        case .success: return MuesliTheme.successText
        case .accent, .neutral: return MuesliTheme.listAsh
        }
    }

    static func initials(_ name: String) -> String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }
}

/// A person's initials in an Iron circle: 22 points with 9 point type in a row, larger in a
/// detail header.
struct MuesliListAvatar: View {
    let name: String
    var size: CGFloat = 22
    var fontSize: CGFloat = 9

    var body: some View {
        Text(MuesliListRow.initials(name))
            .font(MuesliTheme.font(size: fontSize))
            .foregroundStyle(MuesliTheme.textPrimary)
            .frame(width: rem(size), height: rem(size))
            .background(MuesliTheme.listIron, in: Circle())
            .accessibilityHidden(true)
    }
}

/// A small gray section header, as Raycast lists draw them. A list that counts its sections
/// passes `count`, drawn after the title in the same gray; a list whose sections fold passes
/// `isCollapsed` and `onToggle`, and the header becomes the disclosure button. A long title
/// keeps one line and gives up its middle, so a nested path still ends on its leaf folder, and
/// the full title shows on hover.
struct MuesliListSectionHeader: View {
    /// The space above a section heading's label. A pane beside a list reads it to start on
    /// the same line as the list's first heading.
    static var topInset: CGFloat { rem(10) }

    let title: String
    var count: Int? = nil
    /// What VoiceOver reads for the count, such as "3 meetings"; the bare number otherwise.
    var countLabel: String? = nil
    var isCollapsed: Bool? = nil
    var onToggle: (() -> Void)? = nil

    var body: some View {
        if let isCollapsed, let onToggle {
            Button(action: onToggle) {
                content(chevron: isCollapsed ? "chevron.right" : "chevron.down")
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityTitle)
            .accessibilityValue(isCollapsed ? "Collapsed" : "Expanded")
            .accessibilityHint(isCollapsed ? "Shows the section" : "Hides the section")
            .accessibilityAddTraits(.isHeader)
        } else {
            content(chevron: nil)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityTitle)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var accessibilityTitle: String {
        guard let count else { return title }
        return "\(title), \(countLabel ?? "\(count)")"
    }

    private func content(chevron: String?) -> some View {
        HStack(spacing: rem(6)) {
            if let chevron {
                MuesliStoredIcon(symbol: chevron, size: MuesliTheme.glyphSmall)
                    .frame(width: rem(8))
            }
            Text(title)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(title)
            if let count {
                Text("\(count)")
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .font(MuesliTheme.metadata())
        .foregroundStyle(MuesliTheme.listAsh)
        .padding(.leading, rem(10))
        .padding(.trailing, rem(10))
        .padding(.top, Self.topInset)
        .padding(.bottom, rem(3))
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - 4b. SEARCH BAR
/// The label of a scope menu in a search bar: Raycast's dropdown accessory, "All meetings ▾".
struct MuesliScopeChipLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(MuesliTheme.font(size: 12))
            .foregroundStyle(MuesliTheme.textSecondary)
            .lineLimit(1)
    }
}

extension View {
    /// The top of a list screen: one 48 point line with the search field and its accessories, and
    /// a Graphite hairline under it. In the dashboard the line asks to sit at the window's top
    /// edge, under the see-through titlebar, and its empty parts move the window; a sheet passes
    /// false for both.
    func muesliListSearchBar(dragsWindow: Bool = true) -> some View {
        self
            .padding(.horizontal, rem(16))
            .frame(height: rem(48))
            .frame(maxWidth: .infinity)
            .muesliWindowDragArea(dragsWindow)
            .overlay(alignment: .bottom) {
                Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
            }
            .dashboardReachesTopEdge(dragsWindow)
    }

    /// Lets a press on the empty parts of this view move the window, as a titlebar does, and a
    /// double click act as the titlebar's does. The controls on top keep their own clicks.
    @ViewBuilder
    func muesliWindowDragArea(_ isEnabled: Bool = true) -> some View {
        if isEnabled {
            background(WindowDragStrip().accessibilityHidden(true))
        } else {
            self
        }
    }

    /// Raycast's inset top highlight: a one point line of white at 7 percent along the top inside
    /// edge of a rounded surface, clipped to its corners.
    func muesliTopHighlight(radius: CGFloat) -> some View {
        overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(MuesliListMetrics.topHighlightOpacity))
                .frame(height: 1)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }

    /// A pull-down trigger drawn as the small scope chip on the right of a search bar: a raised
    /// fill, a Slate edge, a 6 point radius and a small down chevron.
    func muesliScopeChip() -> some View {
        self
            .fixedSize()
            .padding(.leading, rem(8))
            .padding(.trailing, rem(20))
            .frame(minHeight: rem(22))
            .overlay(alignment: .trailing) {
                MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .padding(.trailing, rem(8))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: rem(6)))
            .overlay {
                RoundedRectangle(cornerRadius: rem(6))
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }

    /// The scope chip around a plain label, as a `MuesliPanelButton` draws it. A borderless
    /// Menu insets its label by three points on each side, so a plain label takes the same
    /// inset and both kinds of chip keep one size and one gap before the chevron.
    func muesliPanelChip() -> some View {
        padding(.horizontal, rem(3)).muesliScopeChip()
    }
}

// MARK: - 5. ACTION BAR
/// The bottom edge of a list screen: a count or a toast on the left, as Raycast draws it; on the
/// right an optional second action, the selected item's primary action with its return key,
/// Ask and Actions. `title` names the screen to VoiceOver; `detail`, when given, is the visible
/// label in its place, such as "9 meetings".
struct MuesliActionBar: View {
    let title: String
    var detail: String? = nil
    var toast: String? = nil
    var toastActionLabel: String? = nil
    var onToastAction: () -> Void = {}
    /// A standing invitation with its own buttons, shown in place of the label while no toast shows.
    var notice: AnyView? = nil
    /// A standing key hint the screen offers before its item actions, such as a label and its key.
    var hintLabel: String? = nil
    var hintShortcut: MuesliShortcut? = nil
    var onHint: () -> Void = {}
    var secondaryLabel: String? = nil
    var secondaryShortcut: MuesliShortcut? = nil
    var onSecondary: () -> Void = {}
    var primaryLabel: String? = nil
    var onPrimary: () -> Void = {}
    var onAsk: (() -> Void)? = nil
    var onActions: () -> Void
    /// A panel of its own names Escape last, "Close esc", as Raycast's window does.
    var onClose: (() -> Void)? = nil
    /// The word before the Escape key cap, "Close" unless a screen names it otherwise.
    var closeLabel = "Close"
    /// The key cap beside Actions. A screen that is capturing keys passes nil, since pressing
    /// the named key would be captured instead of opening the panel.
    var actionsShortcut: MuesliShortcut? = MuesliShortcut("k", .command)

    static let height: CGFloat = 38

    /// The row already offers playback and Actions includes Ask, so these shortcuts can give
    /// way before the bar forces the last table column offscreen.
    var allowsCompactActions = false

    var body: some View {
        if allowsCompactActions {
            ViewThatFits(in: .horizontal) {
                bar(compact: false)
                bar(compact: true)
            }
        } else {
            bar(compact: false)
        }
    }

    private func bar(compact: Bool) -> some View {
        HStack(spacing: rem(10)) {
            if toast == nil, let notice {
                notice
                    .layoutPriority(-1)
            } else if let toast {
                HStack(spacing: rem(8)) {
                    Text(toast)
                        .font(MuesliTheme.font(size: 12))
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .accessibilityAddTraits(.updatesFrequently)
                    if let toastActionLabel {
                        MuesliTextButton(toastActionLabel, font: MuesliTheme.captionMedium(), color: MuesliTheme.accentText, action: onToastAction)
                    }
                }
            } else {
                Text(detail ?? title)
                    .font(MuesliTheme.font(size: 12, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityLabel(detail.map { "\(title), \($0)" } ?? title)
            }
            Spacer(minLength: rem(8))
            if !compact, let hintLabel, let hintShortcut {
                barButton(hintLabel, shortcut: hintShortcut, ink: MuesliTheme.textTertiary, action: onHint)
                barDivider
            }
            if let secondaryLabel, let secondaryShortcut {
                barButton(secondaryLabel, shortcut: secondaryShortcut, ink: MuesliTheme.textTertiary, action: onSecondary)
                barDivider
            }
            if let primaryLabel {
                barButton(primaryLabel, shortcut: .returnKey, ink: MuesliTheme.textPrimary, action: onPrimary)
                barDivider
            }
            if !compact, let onAsk {
                barButton("Ask", shortcut: MuesliShortcut("j", .command), ink: MuesliTheme.textTertiary, action: onAsk)
                barDivider
            }
            barButton("Actions", shortcut: actionsShortcut, ink: MuesliTheme.textTertiary, action: onActions)
            if let onClose {
                barDivider
                barButton(closeLabel, shortcut: .escape, ink: MuesliTheme.textTertiary, action: onClose)
            }
        }
        .padding(.leading, rem(12))
        .padding(.trailing, rem(6))
        .frame(height: rem(Self.height))
        .frame(maxWidth: .infinity)
        .background(MuesliTheme.backgroundRaised)
        .overlay(alignment: .top) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var barDivider: some View {
        Rectangle()
            .fill(MuesliTheme.listBorder)
            .frame(width: 1, height: rem(16))
            .accessibilityHidden(true)
    }

    private func barButton(_ label: String, shortcut: MuesliShortcut?, ink: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: rem(6)) {
                Text(label)
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                if let shortcut {
                    MuesliShortcutHint(shortcut: shortcut)
                }
            }
            .padding(.horizontal, rem(4))
            .frame(minHeight: rem(28))
            .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .fixedSize()
        .accessibilityLabel(shortcut.map { "\(label), \($0.label)" } ?? label)
    }
}

// MARK: - 6. ACTIONS
/// The state mark a Menu panel row draws in its mark column, in front of the icon slot.
enum MuesliActionMark: String, Equatable, Hashable, Sendable {
    case none, on, off, mixed

    var isMarked: Bool { self == .on || self == .mixed }
}

/// What choosing a row in a section does. A plain section runs its rows. A radio section keeps
/// one row on. A checkbox section toggles each row independently and may stay open while a set
/// of filters is flipped in a run.
enum MuesliActionGroupKind: String, CaseIterable, Equatable, Hashable, Sendable {
    case plain, radio, checkbox
}

/// One command of a list item or screen, as the action panel lists it.
struct MuesliAction: Identifiable {
    enum Role { case normal, destructive }

    let id: String
    let title: String
    /// The row's icon. Empty leaves the icon slot out, for a list of plain values.
    var symbol: String
    var shortcut: MuesliShortcut? = nil
    var role: Role = .normal
    var isEnabled = true
    /// Drawn but never matched by the panel: a menu item runs the same command with this key.
    var shortcutIsMenuOwned = false
    /// A second page the action opens instead of running, such as the folder list of a move.
    var children: [MuesliActionSection]? = nil
    /// Whether this row is the current pick of a single-choice group, such as View or Sort
    /// order. VoiceOver hears it as the row's value; the checkmark symbol is only the picture.
    var isChosen = false
    /// Neutral tags after the title that say what the row's item can do, such as a model's
    /// capabilities. Each carries a glyph, so none rests on colour.
    var badges: [MuesliActionBadge] = []
    /// Aliases are searchable without crowding the visible title.
    var searchTerms = ""
    /// A second command the highlighted row runs on Command-Return, such as making a model the
    /// default instead of choosing it once.
    var alternate: MuesliActionAlternate? = nil
    /// A page the Right arrow opens for this row without running it, such as a model's
    /// settings. Left or Escape comes back.
    var detail: MuesliActionDetail? = nil
    /// The row's accessibility identifier, for a command that UI automation finds by name.
    var identifier: String? = nil
    /// One line under the title that says what the row does. The filter matches it too.
    var subtitle: String? = nil
    /// What the highlighted row will read and insert, shown in the panel's preview part.
    var preview: String? = nil
    /// Listed only while the filter has text, such as a skill the person hid from the menu,
    /// so a search still finds it.
    var isSearchOnly = false
    /// The row's mark in the panel's mark column. A plain check box or radio pick is `.on`,
    /// a partly on set is `.mixed`, and an unchecked box is `.off`.
    var mark: MuesliActionMark = .none
    /// The current value shown on the right of a row that opens a choice page, before its chevron.
    var valueText: String? = nil
    var perform: () -> Void = {}
}

/// One neutral tag on an action row.
struct MuesliActionBadge: Equatable, Hashable {
    let text: String
    var symbol: String? = nil
}

/// The Command-Return command of an action row.
struct MuesliActionAlternate {
    let title: String
    let perform: () -> Void
}

/// The Right-arrow page of an action row.
struct MuesliActionDetail {
    let title: String
    let sections: [MuesliActionSection]
}

/// A short dismissible note above a panel's list that explains what the list holds, shown until
/// the person closes it, as a first-run tip does.
struct MuesliActionPanelNotice {
    let title: String
    let message: String
    let onDismiss: () -> Void
}

extension View {
    /// Names the current pick of a single-choice menu or panel row to VoiceOver. A row that is
    /// not chosen keeps no value at all, rather than an empty one.
    @ViewBuilder
    func muesliChosenValue(_ isChosen: Bool) -> some View {
        if isChosen {
            accessibilityValue(Text("Current"))
        } else {
            self
        }
    }
}

struct MuesliActionSection: Identifiable {
    let id: String
    var title: String? = nil
    var actions: [MuesliAction]
    /// A quieter word after the group title that says what the group is, such as "Built in".
    var note: String? = nil
    /// How choosing a row in this section behaves, as radio or checkbox group.
    var kind: MuesliActionGroupKind = .plain
    /// Whether a checkbox section stays open while the person flips several of its rows.
    var staysOpen: Bool = false
}

enum MuesliActionPanelLogic {
    /// The sections whose actions match every word of the query, in their own order. An empty
    /// query keeps everything; a section left with no match is dropped.
    /// A row matches on its title and its description line, so a search can find a row by
    /// what it does. A search-only row is left out of an empty query.
    static func filtered(_ sections: [MuesliActionSection], query: String) -> [MuesliActionSection] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else {
            return sections.compactMap { section in
                guard section.actions.contains(where: \.isSearchOnly) else { return section }
                let listed = section.actions.filter { !$0.isSearchOnly }
                guard !listed.isEmpty else { return nil }
                return MuesliActionSection(id: section.id, title: section.title, actions: listed, note: section.note,
                                           kind: section.kind, staysOpen: section.staysOpen)
            }
        }
        return sections.compactMap { section in
            let matching = section.actions.filter { action in
                let text = [action.title, action.subtitle ?? "", action.searchTerms].joined(separator: " ")
                return words.allSatisfy { text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            }
            guard !matching.isEmpty else { return nil }
            return MuesliActionSection(id: section.id, title: section.title, actions: matching, note: section.note,
                                       kind: section.kind, staysOpen: section.staysOpen)
        }
    }

    static func flattened(_ sections: [MuesliActionSection]) -> [MuesliAction] {
        sections.flatMap(\.actions)
    }

    /// The enabled action that answers a shortcut. A shortcut a menu item owns is left to the menu.
    static func action(for shortcut: MuesliShortcut, in sections: [MuesliActionSection]) -> MuesliAction? {
        flattened(sections).first { $0.shortcut == shortcut && $0.isEnabled && !$0.shortcutIsMenuOwned }
    }

    /// The first action that can run, which the panel selects when it opens or its filter changes.
    static func firstEnabledID(in sections: [MuesliActionSection]) -> String? {
        flattened(sections).first(where: \.isEnabled)?.id
    }

    /// The effective mark of a row: the explicit mark, or a chosen flag on panels written
    /// before the mark column existed.
    static func mark(of action: MuesliAction) -> MuesliActionMark {
        action.mark == .none && action.isChosen ? .on : action.mark
    }

    /// Whether a panel draws its mark column: as soon as one row in it can carry a mark.
    static func showsMarkColumn(_ sections: [MuesliActionSection]) -> Bool {
        flattened(sections).contains { mark(of: $0) != .none }
    }

    /// The next enabled action up or down from the current one, staying put at either end.
    static func moved(_ current: String?, in sections: [MuesliActionSection], by offset: Int) -> String? {
        let enabled = flattened(sections).filter(\.isEnabled).map(\.id)
        return MuesliListSelection.moved(current, in: enabled, by: offset)
    }

    /// The next enabled action up or down, wrapping at both ends as a native menu does.
    static func movedWrapping(_ current: String?, in sections: [MuesliActionSection], by offset: Int) -> String? {
        let enabled = flattened(sections).filter(\.isEnabled).map(\.id)
        guard !enabled.isEmpty else { return nil }
        guard let current, let index = enabled.firstIndex(of: current) else {
            return offset >= 0 ? enabled.first : enabled.last
        }
        let count = enabled.count
        return enabled[((index + offset) % count + count) % count]
    }

    /// The last enabled action, which End and Option-Down jump to.
    static func lastEnabledID(in sections: [MuesliActionSection]) -> String? {
        flattened(sections).last(where: \.isEnabled)?.id
    }

    /// The action a visible page of rows away, clamped to the ends. A page is the rows that fit
    /// in the panel's scroll cap at the row height.
    static func pageMoved(_ current: String?, in sections: [MuesliActionSection], by pages: Int,
                          pageRows: Int = Int(MuesliListMetrics.actionPanelScrollCap / MuesliListMetrics.actionPanelRowHeight)) -> String? {
        let enabled = flattened(sections).filter(\.isEnabled).map(\.id)
        guard !enabled.isEmpty else { return nil }
        let step = max(pageRows, 1) * pages
        guard let current, let index = enabled.firstIndex(of: current) else {
            return step >= 0 ? enabled.first : enabled.last
        }
        return enabled[min(max(index + step, 0), enabled.count - 1)]
    }

    /// The first enabled row whose title starts with the typed prefix, case and diacritic
    /// insensitive, searching from the current row and wrapping. Matching uses the visible
    /// title only, so type-to-select stays predictable.
    static func typeSelectMatch(prefix: String, in sections: [MuesliActionSection], from current: String?) -> String? {
        let enabled = flattened(sections).filter(\.isEnabled)
        guard !prefix.isEmpty, !enabled.isEmpty else { return nil }
        let needle = prefix.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let start = current.flatMap { id in enabled.firstIndex(where: { $0.id == id }) } ?? 0
        for offset in 0..<enabled.count {
            let row = enabled[(start + offset) % enabled.count]
            let title = row.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            if title.hasPrefix(needle) { return row.id }
        }
        return nil
    }
}

/// Type-to-select for a menu list without a field: characters within one second of each other
/// build a prefix, and a longer pause starts a new one.
struct MuesliTypeToSelect: Equatable {
    static let window: TimeInterval = 1.0
    private(set) var prefix = ""
    private(set) var lastTime: TimeInterval?

    mutating func typed(_ characters: String, at time: TimeInterval) -> String {
        if let lastTime, time - lastTime > Self.window { prefix = "" }
        prefix += characters
        lastTime = time
        return prefix
    }

    mutating func reset() {
        prefix = ""
        lastTime = nil
    }
}

/// The open state of one screen's action panel: the page stack of second-level choices, the
/// filter text and the keyboard selection. Each screen keeps one and hands it its root actions.
struct MuesliActionPanelState {
    struct Page {
        let title: String
        var sections: [MuesliActionSection]
        var parentSelection: String? = nil
    }

    var isOpen = false
    var query = ""
    var selection: String?
    var pages: [Page] = []

    var pageTitle: String? { pages.last?.title }

    mutating func open() {
        pages = []
        query = ""
        selection = nil
        isOpen = true
    }

    mutating func close() {
        isOpen = false
        pages = []
        query = ""
        selection = nil
    }

    func currentSections(root: [MuesliActionSection]) -> [MuesliActionSection] {
        pages.last?.sections ?? root
    }

    func visibleSections(root: [MuesliActionSection]) -> [MuesliActionSection] {
        MuesliActionPanelLogic.filtered(currentSections(root: root), query: query)
    }

    /// The highlighted action: the stored one while it is shown and enabled, else the first that can run.
    func selectedID(root: [MuesliActionSection]) -> String? {
        let sections = visibleSections(root: root)
        if let selection, MuesliActionPanelLogic.flattened(sections).contains(where: { $0.id == selection && $0.isEnabled }) {
            return selection
        }
        return MuesliActionPanelLogic.firstEnabledID(in: sections)
    }

    mutating func move(by offset: Int, root: [MuesliActionSection]) {
        selection = MuesliActionPanelLogic.movedWrapping(selectedID(root: root), in: visibleSections(root: root), by: offset)
    }

    mutating func moveToFirst(root: [MuesliActionSection]) {
        selection = MuesliActionPanelLogic.firstEnabledID(in: visibleSections(root: root))
    }

    mutating func moveToLast(root: [MuesliActionSection]) {
        selection = MuesliActionPanelLogic.lastEnabledID(in: visibleSections(root: root))
    }

    mutating func movePage(by pages: Int, root: [MuesliActionSection]) {
        selection = MuesliActionPanelLogic.pageMoved(selectedID(root: root), in: visibleSections(root: root), by: pages)
    }

    /// Chooses a row inside its section. A row that opens a page keeps the panel open, a
    /// checkbox row in a staying-open section flips and keeps the panel open, and any other
    /// leaf row closes the panel and comes back for the screen to perform.
    mutating func choose(_ action: MuesliAction, in section: MuesliActionSection?) -> MuesliAction? {
        guard action.isEnabled else { return nil }
        if action.children != nil { return run(action) }
        if let section, section.kind == .checkbox, section.staysOpen {
            action.perform()
            return nil
        }
        return run(action)
    }

    /// Runs an action from the panel. One with choices opens them as a page and keeps the panel
    /// open; any other closes the panel and comes back for the screen to perform.
    mutating func run(_ action: MuesliAction) -> MuesliAction? {
        guard action.isEnabled else { return nil }
        if let children = action.children {
            pages.append(Page(title: action.title.replacingOccurrences(of: "…", with: ""), sections: children))
            query = ""
            selection = nil
            isOpen = true
            return nil
        }
        close()
        return action
    }

    /// Opens a page without running anything, as the Right arrow does for a row's detail.
    mutating func openPage(title: String, sections: [MuesliActionSection]) {
        pages.append(Page(title: title, sections: sections, parentSelection: selection))
        query = ""
        selection = nil
        isOpen = true
    }

    /// Escape: a page steps back to the one before it; the first page closes the panel.
    mutating func back() {
        if pages.isEmpty {
            close()
        } else {
            selection = pages.removeLast().parentSelection
            query = ""
        }
    }
}

// MARK: - 7. ACTION PANEL
/// The list of every action for the selected item: sections, icons and shortcuts, filtered by
/// typing in its own field. The owner routes the arrow keys, return and escape to it.
struct MuesliActionPanel: View {
    var pageTitle: String? = nil
    let sections: [MuesliActionSection]
    let selectedID: String?
    @Binding var query: String
    /// The field's prompt on the first page, such as "Search models…".
    var placeholder: String = "Search actions…"
    /// One line under the list that names the panel's keys, as a command menu's footer does.
    var footer: String? = nil
    /// The panel's width in unzoomed points.
    var width: CGFloat = MuesliListMetrics.actionPanelWidth
    /// A first-run tip above the list.
    var notice: MuesliActionPanelNotice? = nil
    var header: AnyView? = nil
    /// The field's VoiceOver name, such as "Search skills".
    var queryLabel: String = "Search for actions"
    /// What the empty list says, naming what was searched, such as "No matching skills".
    var emptyMessage: String = MuesliActionPanelEmpty.defaultMessage
    /// False for the List variant, which has no filter field, and for a context panel before
    /// the first typed character reveals it.
    var showsFilterField: Bool = true
    /// Where the back row goes when a page is open.
    var onBack: (() -> Void)? = nil
    /// Drawn by the floating host, which supplies the AppKit menu roles itself.
    var drawsSurface: Bool = true
    /// Called when the pointer enters a row, so the pointer and the keyboard share one highlight.
    var onHover: ((String) -> Void)? = nil
    let onRun: (MuesliAction) -> Void
    @FocusState private var queryFocused: Bool
    @State private var noticeDismissed = false

    /// The highlighted row's preview, shown while any listed row carries one.
    private var preview: (title: String, text: String)? {
        let rows = MuesliActionPanelLogic.flattened(sections)
        guard rows.contains(where: { $0.preview != nil }),
              let selected = rows.first(where: { $0.id == selectedID }), let text = selected.preview else { return nil }
        return (selected.title, text)
    }

    // Reserve the footer inside the same height the anchored presenter uses for placement.
    private var listHeight: CGFloat {
        let reserved = footer == nil ? 0 : MuesliListMetrics.actionPanelFooterHeight + MuesliListMetrics.actionPanelHairline
        return rem(MuesliListMetrics.actionPanelScrollCap - reserved)
    }

    private func keyHint(_ footer: String) -> String {
        if sections.isEmpty { return "Clear the search to see all choices" }
        if pageTitle != nil { return query.isEmpty ? "← Back   ↵ Choose" : "↵ Choose" }
        guard !query.isEmpty else { return footer }
        let selected = MuesliActionPanelLogic.flattened(sections).first { $0.id == selectedID }
        return selected?.alternate.map { "↵ Choose   ⌘↵ " + $0.title } ?? "↵ Choose"
    }

    private var showsMarkColumn: Bool {
        MuesliActionPanelLogic.showsMarkColumn(sections)
    }

    var body: some View {
        VStack(spacing: 0) {
            if let pageTitle {
                MuesliActionPanelBackRow(title: pageTitle) { onBack?() }
            }
            if showsFilterField {
                TextField("", text: $query)
                    .textFieldStyle(.plain)
                    .focused($queryFocused)
                    .muesliField(pageTitle.map { "\($0)…" } ?? placeholder, value: query,
                                 isFocused: queryFocused, font: MuesliTheme.font(size: 13),
                                 accessibilityLabel: pageTitle ?? queryLabel, chrome: .bare)
                    .padding(.horizontal, rem(10))
                    .frame(height: rem(MuesliListMetrics.actionPanelSearchHeight))
                    .accessibilityIdentifier("actionPanel.query")
                Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliListMetrics.actionPanelHairline)
            }
            if pageTitle == nil { header }
            if let notice, !noticeDismissed, pageTitle == nil {
                MuesliActionPanelNoticeView(notice: notice) {
                    noticeDismissed = true
                    notice.onDismiss()
                }
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if sections.isEmpty {
                            MuesliActionPanelEmpty(message: emptyMessage)
                        }
                        ForEach(Array(sections.enumerated()), id: \.element.id) { index, section in
                            if index > 0 {
                                Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliListMetrics.actionPanelHairline)
                                    .padding(.vertical, rem(4))
                                    .accessibilityHidden(true)
                            }
                            if let title = section.title, !title.isEmpty {
                                MuesliActionSectionHeader(title: title, note: section.note)
                            }
                            ForEach(section.actions) { action in
                                MuesliActionRow(action: action, isSelected: action.id == selectedID,
                                                showsMarkColumn: showsMarkColumn,
                                                onHover: onHover.map { hover in { hover(action.id) } }) { onRun(action) }
                                    .id(action.id)
                            }
                        }
                    }
                    .padding(rem(MuesliListMetrics.actionPanelPadding))
                }
                .frame(maxHeight: listHeight)
                .fixedSize(horizontal: false, vertical: true)
                .onChange(of: selectedID) { _, id in
                    guard let id else { return }
                    proxy.scrollTo(id)
                }
            }
            if let preview {
                MuesliActionPanelPreview(title: preview.title, text: preview.text)
            }
            if let footer {
                Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliListMetrics.actionPanelHairline)
                Text(keyHint(footer))
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.horizontal, rem(10))
                    .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.actionPanelFooterHeight), alignment: .leading)
            }
        }
        .frame(width: rem(width))
        .background(drawsSurface ? AnyShapeStyle(MuesliTheme.backgroundRaised) : AnyShapeStyle(Color.clear),
                    in: RoundedRectangle(cornerRadius: rem(12)))
        .overlay {
            if drawsSurface {
                RoundedRectangle(cornerRadius: rem(12))
                    .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .top) {
            if drawsSurface {
                // The inset highlight runs just inside the Slate edge, as on the mockup's panel.
                Rectangle()
                    .fill(Color.white.opacity(MuesliListMetrics.topHighlightOpacity))
                    .frame(height: 1)
                    .padding(.top, 1)
                    .padding(.horizontal, rem(12))
                    .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: rem(12)))
        .shadow(color: drawsSurface ? .black.opacity(0.8) : .clear, radius: rem(25), y: rem(18))
        .onAppear { queryFocused = showsFilterField }
        .onChange(of: showsFilterField) { _, show in
            if show { queryFocused = true }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(pageTitle.map { "Back to \($0)" } ?? "Actions")
    }
}

/// The top row of a page inside the Menu panel: a back chevron and the page title.
struct MuesliActionPanelBackRow: View {
    let title: String
    let onBack: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: onBack) {
            HStack(spacing: rem(6)) {
                MuesliIcon(.caretLeft, size: rem(10))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, rem(10))
            .frame(maxWidth: .infinity, minHeight: rem(28), alignment: .leading)
            .background(isHovering ? MuesliTheme.backgroundHover : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityLabel("Back to \(title)")
    }
}

// MARK: - 7a. MENU PANEL PARTS
/// One row of the Menu panel: the mark column, the icon slot, the title with its badges, an
/// optional description line under it, the current value and the trailing key, return key or
/// chevron. Lists that show Menu panel rows outside the panel, such as the chat's "/"
/// suggestions, draw this same row.
struct MuesliActionRow: View {
    let action: MuesliAction
    let isSelected: Bool
    var showsMarkColumn: Bool = false
    var onHover: (() -> Void)? = nil
    let onRun: () -> Void

    private var effectiveMark: MuesliActionMark {
        MuesliActionPanelLogic.mark(of: action)
    }

    var body: some View {
        let ink: Color = !action.isEnabled
            ? MuesliTheme.textTertiary
            : (action.role == .destructive ? MuesliTheme.destructiveText : MuesliTheme.textPrimary)
        let iconInk: Color = !action.isEnabled
            ? MuesliTheme.textTertiary
            : (action.role == .destructive ? MuesliTheme.destructiveText : MuesliTheme.textSecondary)
        return Button(action: onRun) {
            HStack(alignment: action.subtitle == nil ? .center : .top, spacing: rem(10)) {
                if showsMarkColumn {
                    markView
                        .frame(width: rem(14))
                        .padding(.trailing, -rem(4))
                        .padding(.top, action.subtitle == nil ? 0 : rem(6))
                }
                // The mark column carries the choice, so a chosen row keeps its own icon.
                if !action.symbol.isEmpty {
                    MuesliStoredIcon(symbol: action.symbol, size: MuesliTheme.glyphSmall)
                        .foregroundStyle(iconInk)
                        .frame(width: rem(15))
                        .padding(.top, action.subtitle == nil ? 0 : rem(2))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: rem(2)) {
                    HStack(spacing: rem(10)) {
                        Text(action.title)
                            .font(MuesliTheme.font(size: 13, weight: .medium))
                            .foregroundStyle(ink)
                            .lineLimit(1)
                            .layoutPriority(2)
                        ForEach(action.badges, id: \.self) { badge in
                            MuesliBadge(text: badge.text, tone: .neutral, symbol: badge.symbol, neutralInk: MuesliTheme.textSecondary)
                                .fixedSize()
                        }
                        if action.subtitle != nil {
                            Spacer(minLength: rem(8))
                            valueLabel
                            accessory
                        }
                    }
                    if let subtitle = action.subtitle {
                        Text(subtitle)
                            .font(MuesliTheme.font(size: 12))
                            .foregroundStyle(MuesliTheme.textTertiary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }
                if action.subtitle == nil {
                    Spacer(minLength: rem(8))
                    valueLabel
                    accessory
                }
            }
            .padding(.horizontal, rem(10))
            .padding(.vertical, action.subtitle == nil ? 0 : rem(6))
            .frame(maxWidth: .infinity,
                   minHeight: rem(action.subtitle == nil ? MuesliListMetrics.actionPanelRowHeight : MuesliListMetrics.actionPanelTwoLineRowHeight),
                   alignment: .leading)
            .background(MuesliSelectionPlate(isSelected: isSelected, radius: rem(7)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!action.isEnabled)
        .onHover { hovering in
            if hovering { onHover?() }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .muesliChosenValue(effectiveMark == .on)
        .accessibilityHint(action.badges.map(\.text).joined(separator: ", "))
        .chatAccessibilityIdentifier(action.identifier)
    }

    /// The trailing key, return key or chevron. A described row keeps it on the title line, so
    /// the description keeps the row's full width and moving the highlight never cuts it shorter.
    @ViewBuilder
    private var accessory: some View {
        // Return runs the highlighted row, so it shows the return key, as Raycast does.
        if isSelected {
            MuesliShortcutHint(shortcut: .returnKey)
        } else if let shortcut = action.shortcut {
            MuesliShortcutHint(shortcut: shortcut)
        } else if action.children != nil || action.detail != nil {
            MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
        }
    }

    /// The row's current value, such as the chosen model, quieter than the title.
    @ViewBuilder
    private var valueLabel: some View {
        if let valueText = action.valueText, !valueText.isEmpty {
            Text(valueText)
                .font(MuesliTheme.font(size: 13))
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
                .truncationMode(.tail)
                .layoutPriority(0)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var markView: some View {
        switch effectiveMark {
        case .on:
            MuesliIcon(.check, size: rem(10))
                .foregroundStyle(MuesliTheme.accentText)
                .accessibilityHidden(true)
        case .mixed:
            RoundedRectangle(cornerRadius: rem(1))
                .fill(MuesliTheme.accentText)
                .frame(width: rem(8), height: rem(2))
                .accessibilityHidden(true)
        case .off, .none:
            Color.clear
                .frame(width: rem(10), height: rem(10))
                .accessibilityHidden(true)
        }
    }
}

/// The empty part: one line in place of the rows when nothing matches the filter. Every list
/// that draws Menu panel rows uses it, so an empty search reads the same in each.
struct MuesliActionPanelEmpty: View {
    static let defaultMessage = "No matching actions"
    var message: String = defaultMessage

    var body: some View {
        Text(message)
            .font(MuesliTheme.callout())
            .foregroundStyle(MuesliTheme.textTertiary)
            .padding(rem(10))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("actionPanel.empty")
    }
}

/// A Menu panel group title, with an optional quieter note after it that says what the group is.
struct MuesliActionSectionHeader: View {
    let title: String
    var note: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: rem(8)) {
            // A title with a note reads one step brighter so the two words stay apart. A plain
            // title keeps the Menu panel's quiet header ink.
            Text(title)
                .font(MuesliTheme.metadata())
                .foregroundStyle(note == nil ? MuesliTheme.textTertiary : MuesliTheme.textSecondary)
            if let note {
                Text(note)
                    .font(MuesliTheme.font(size: 11))
                    .foregroundStyle(MuesliTheme.textTertiary)
            }
        }
        .lineLimit(1)
        .truncationMode(.tail)
        .padding(.horizontal, rem(10))
        .padding(.top, rem(6))
        .padding(.bottom, rem(3))
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The notice part: a quiet callout above the list with a close button. The filter keeps focus,
/// so the close button is a pointer and VoiceOver control only.
struct MuesliActionPanelNoticeView: View {
    let notice: MuesliActionPanelNotice
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: rem(10)) {
            (Text(notice.title).foregroundStyle(MuesliTheme.textPrimary).fontWeight(.semibold)
                + Text(" " + notice.message).foregroundStyle(MuesliTheme.textSecondary))
                .font(MuesliTheme.font(size: 12))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onDismiss) {
                MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .frame(width: rem(18), height: rem(18))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Dismiss tip")
            .accessibilityLabel("Dismiss tip")
        }
        .padding(rem(10))
        .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .padding(.horizontal, rem(MuesliListMetrics.actionPanelPadding + 2))
        .padding(.top, rem(MuesliListMetrics.actionPanelPadding + 2))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("actionPanel.notice")
    }
}

/// The preview part under the list: what the highlighted row reads and what it inserts, so the
/// list rows stay one line of description each.
struct MuesliActionPanelPreview: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliListMetrics.actionPanelHairline)
            Text(text)
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, rem(14))
                .padding(.vertical, rem(10))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MuesliTheme.backgroundHover)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Preview, " + title + ". " + text)
        .accessibilityIdentifier("actionPanel.preview")
    }
}

// MARK: - 7b. REORDERABLE ROW
/// One row of a list the person orders and switches on or off, such as the Manage skills
/// sheet: a drag handle, a native checkbox, the title, the selection plate and a drop line. The
/// surface owns the order, the drag source and the drop targets, so this part only draws the
/// row's states. Every drag needs a keyboard and VoiceOver twin on the surface, such as
/// Option-Command with an arrow and Move up and Move down actions.
struct MuesliReorderableRow: View {
    let title: String
    let isSelected: Bool
    /// True while a dragged row would land in front of this one.
    let isDropTarget: Bool
    @Binding var isChecked: Bool
    /// What VoiceOver names the checkbox, such as "Show Daily recap in the menu".
    let checkLabel: String
    /// The handle's tooltip, which names the keyboard twin of the drag.
    var handleHelp: String? = nil
    @State private var hovering = false

    var body: some View {
        HStack(spacing: rem(6)) {
            MuesliIcon(.list, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(MuesliListMetrics.reorderHandleWidth), height: rem(MuesliListMetrics.actionPanelRowHeight))
                .contentShape(Rectangle())
                .help(handleHelp ?? "")
                .accessibilityHidden(true)
            Toggle(checkLabel, isOn: $isChecked)
                .toggleStyle(.checkbox)
                .labelsHidden()
                .accessibilityLabel(checkLabel)
            Text(title)
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize))
                // An unchecked row steps back one ink, so the box is never the only cue.
                .foregroundStyle(isChecked ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.leading, rem(2))
            Spacer(minLength: 0)
        }
        .padding(.trailing, rem(8))
        .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.actionPanelRowHeight), alignment: .leading)
        .background(MuesliSelectionPlate(isSelected: isSelected, isHovering: hovering, radius: rem(7)))
        .overlay(alignment: .top) {
            // The drop indicator: a line above the row the dragged one would land in front of.
            if isDropTarget {
                Rectangle().fill(MuesliTheme.accentText).frame(height: rem(2)).allowsHitTesting(false)
            }
        }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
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

private extension MuesliListAccessory {
    var isClockOrDuration: Bool {
        if case .text = self { return true }
        return false
    }
}
