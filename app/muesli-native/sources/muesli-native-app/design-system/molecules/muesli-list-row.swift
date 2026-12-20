// ───────────────────────────────────────────────────────────────
// MODULE: Muesli List Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. LIST ROW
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
    /// A row carrying an avatar stack grows to leave room for the faces and their hover ring.
    static let avatarRowHeight: CGFloat = 44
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
    /// A meter accessory's track and fill, and the trailing columns beside it.
    static var meterHeight: CGFloat { rem(6) }
    static var meterRadius: CGFloat { rem(4) }
    static var meterMinWidth: CGFloat { rem(40) }
    static var statWidth: CGFloat { rem(32) }
    static var percentWidth: CGFloat { rem(44) }
    static var statSize: CGFloat { rem(13) }
    static var percentSize: CGFloat { rem(12) }
    static var titleColumnSize: CGFloat { rem(13) }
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
    /// A flexible meter track and fill between the title and the trailing columns, as a ranking
    /// breakdown row draws its share. The label names the fraction to VoiceOver.
    case meter(Double, label: String)
    /// A trailing count column in the primary ink and tabular figures.
    case stat(String)
    /// A trailing percentage column in the secondary ink and tabular figures.
    case percent(String)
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
    /// Optional third line for a search result excerpt, hidden when nil.
    var excerpt: String? = nil
    /// A fixed title column width, as a ranking breakdown row aligns its names above the meters.
    var titleColumnWidth: CGFloat? = nil
    /// Words of a search to highlight in the title, so a reader sees why a row came back.
    var titleHighlights: [String] = []
    /// Words of a search to highlight in the subtitle, so a reader sees why a row came back.
    var subtitleHighlights: [String] = []
    /// Words of a search to highlight in the excerpt line.
    var excerptHighlights: [String] = []
    /// A gray accessory before the icon in tabular figures, such as the time of an activity feed row.
    var leadingText: String? = nil
    var accessories: [MuesliListAccessory] = []
    /// The trailing avatar slot, type-erased so the row stays a molecule and never names the
    /// browser's person views.
    var avatars: AnyView? = nil
    /// The title ink. A row inside a detail pane takes the pane's softer text, as Raycast draws it.
    var titleInk: Color = MuesliTheme.textPrimary
    let isSelected: Bool
    var accessibilityHint: String = "Open"
    let onSelect: () -> Void
    let onActivate: () -> Void
    @State private var isHovering = false
    @Environment(\.muesliForcedInteractionState) private var forced

    private var showsSelected: Bool { isSelected || forced == .selected }
    private var showsHovering: Bool { isHovering || forced == .hover || forced == .pressed }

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
            titleText(String(title))
                .font(MuesliTheme.font(size: titleColumnWidth == nil ? MuesliListMetrics.titleSize : MuesliListMetrics.titleColumnSize,
                                      weight: .medium))
                .foregroundStyle(titleInk)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: titleColumnWidth, alignment: .leading)
            if let subtitle, !subtitle.isEmpty {
                subtitleText(subtitle)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            if let excerpt, !excerpt.isEmpty {
                excerptText(excerpt)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            if let meter = accessories.first(where: \.isMeter) {
                accessoryView(meter)
            } else {
                Spacer(minLength: rem(8))
            }
            HStack(spacing: rem(8)) {
                ForEach(accessories.filter { !$0.isMeter && (avatars == nil || !$0.isClockOrDuration) }, id: \.self) { accessory in
                    accessoryView(accessory)
                }
                avatars
                ForEach(Array((avatars == nil ? [] : accessories.filter { !$0.isMeter && $0.isClockOrDuration }).enumerated()), id: \.offset) { _, accessory in
                    accessoryView(accessory)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
        }
        .padding(.horizontal, rem(10))
        .frame(maxWidth: .infinity, minHeight: rem(avatars == nil ? MuesliListMetrics.rowHeight : MuesliListMetrics.avatarRowHeight), alignment: .leading)
        .background(MuesliSelectionPlate(isSelected: showsSelected, isHovering: showsHovering, radius: rem(7)))
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onActivate)
        .simultaneousGesture(TapGesture().onEnded { onSelect() })
        .onHover { isHovering = $0 }
        .opacity(forced == .disabled ? 0.45 : 1)
        .overlay {
            if forced == .focused {
                RoundedRectangle(cornerRadius: rem(7))
                    .strokeBorder(MuesliTheme.accentText, lineWidth: rem(2))
                    .allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: avatars == nil ? .combine : .contain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onActivate)
        .accessibilityHint(accessibilityHint)
    }

    private func titleText(_ title: String) -> Text {
        guard !titleHighlights.isEmpty else { return Text(title) }
        return Text(MuesliSearchHighlightLogic.attributed(
            title, terms: titleHighlights,
            font: MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: .medium)))
    }

    private func subtitleText(_ subtitle: String) -> Text {
        guard !subtitleHighlights.isEmpty else { return Text(subtitle) }
        return Text(MuesliSearchHighlightLogic.attributed(subtitle, terms: subtitleHighlights, font: MuesliTheme.callout()))
    }

    private func excerptText(_ excerpt: String) -> Text {
        guard !excerptHighlights.isEmpty else { return Text(excerpt) }
        return Text(MuesliSearchHighlightLogic.attributed(excerpt, terms: excerptHighlights, font: MuesliTheme.caption()))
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
            MuesliAvatar(name: name)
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
        case .meter(let fraction, let label):
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: MuesliListMetrics.meterRadius)
                        .fill(MuesliTheme.listBorder)
                    RoundedRectangle(cornerRadius: MuesliListMetrics.meterRadius)
                        .fill(MuesliTheme.textSecondary)
                        .frame(width: max(0, geometry.size.width * min(1, max(0, fraction))))
                }
            }
            .frame(minWidth: MuesliListMetrics.meterMinWidth, maxWidth: .infinity, minHeight: MuesliListMetrics.meterHeight, maxHeight: MuesliListMetrics.meterHeight)
            .accessibilityLabel(label)
        case .stat(let text):
            Text(text)
                .font(MuesliTheme.font(size: MuesliListMetrics.statSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
                .frame(width: MuesliListMetrics.statWidth, alignment: .trailing)
        case .percent(let text):
            Text(text)
                .font(MuesliTheme.font(size: MuesliListMetrics.percentSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .frame(width: MuesliListMetrics.percentWidth, alignment: .trailing)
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
}

private extension MuesliListAccessory {
    var isClockOrDuration: Bool {
        if case .text = self { return true }
        return false
    }

    var isMeter: Bool {
        if case .meter = self { return true }
        return false
    }
}
