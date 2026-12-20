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
    /// The fixed trailing date column of a search result row, so dates line up across rows.
    static let trailingDateWidth: CGFloat = 31
    /// A stacked two-line row title, such as the speaker picker's person name.
    static let stackedTitleSize: CGFloat = 14
    /// The white of the inset top highlight on a selected row and on the action panel.
    static let topHighlightOpacity: Double = 0.07
    /// The action panel's own numbers, shared by the panel and the anchored menu placement so
    /// the measured panel and its placement cannot drift apart.
    static let actionPanelWidth: CGFloat = 330
    static let actionPanelSearchHeight: CGFloat = 34
    /// The back row of a panel child page, matching its 28 point minimum height.
    static let actionPanelBackRowHeight: CGFloat = 28
    /// The shortest a bounded command list may become while its filter and footer stay visible.
    static let minimumActionPanelListHeight: CGFloat = 96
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
    /// The taller setup row used by the onboarding permission and quick-reference cards.
    static let setupRowHeight: CGFloat = 64
    /// The setup row carrying an inline control, such as the onboarding meeting start choice.
    static let setupControlRowHeight: CGFloat = 68
    static let setupHorizontalPadding: CGFloat = 16
    static let setupSpacing: CGFloat = 12
    static let setupTextSpacing: CGFloat = 2
    static let setupTitleSize: CGFloat = 13
    static let setupSubtitleSize: CGFloat = 12
    static let setupAccessorySpacing: CGFloat = 8
    static let setupStatusSpacing: CGFloat = 4
    static let setupStatusGlyphSize: CGFloat = 15
    static let setupStatusSize: CGFloat = 12
    static let setupActionHeight: CGFloat = 28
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
    /// A metadata value in a fixed right-aligned trailing column, such as a result's date.
    case column(String)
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
    /// A trailing status label with an optional state glyph, such as a granted permission.
    case status(String, symbol: String?, tone: MuesliBadgeTone)
    /// A trailing inline action button, such as a permission request.
    case action(String)
    /// A quiet text hint before a shortcut cap, such as Hold.
    case hint(String)
    /// A compact chip key cap such as a chosen dictation shortcut.
    case keyCap(String)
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
    enum Layout: Equatable {
        case list, setup
    }

    let icon: MuesliListIcon?
    let title: String
    var subtitle: String? = nil
    /// Draws the subtitle on its own line under the title, for a list whose rows carry
    /// secondary metadata such as a template's default status or layout kind.
    var subtitleBelowTitle = false
    /// Draws the subtitle on a second line under the title, for a 44 point row with a meeting cue.
    var stacksSubtitle = false
    /// Optional third line for a search result excerpt, hidden when nil.
    var excerpt: String? = nil
    /// A secondary line under the title, for a title-first meeting row: the folder and match count.
    var subtitleLine: String? = nil
    /// Words of a search to highlight on the secondary line.
    var subtitleLineHighlights: [String] = []
    /// A secondary meta line under the title, as chat history rows show the message count and time.
    var metaLine: String? = nil
    /// Words of a search to highlight on the meta line.
    var metaLineHighlights: [String] = []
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
    /// The row's height in unzoomed points when a surface needs a taller row than the list default.
    var rowHeight: CGFloat? = nil
    /// The title weight. Rows keep the shared medium default unless a surface such as the chat
    /// history asks for the stronger semibold title.
    var titleWeight: Font.Weight = .medium
    let isSelected: Bool
    var accessibilityHint: String = "Open"
    /// A static row shows its content without click, double-tap, hover or button actions, for a
    /// display-only list such as the review sheet's eligible recordings.
    var isInteractive = true
    var layout: Layout = .list
    /// A custom trailing view for the setup layout, such as a hint beside a shortcut cap.
    var trailing: AnyView? = nil
    /// Runs when the row's trailing action accessory is pressed.
    var onAccessoryAction: (() -> Void)? = nil
    let onSelect: () -> Void
    let onActivate: () -> Void
    @State private var isHovering = false
    @Environment(\.muesliForcedInteractionState) private var forced

    private var showsSelected: Bool { isSelected || forced == .selected }
    private var showsHovering: Bool { isHovering || forced == .hover || forced == .pressed }

    @ViewBuilder
    var body: some View {
        if layout == .setup {
            setupRow
        } else {
            listRow
        }
    }

    private var listRow: some View {
        interactiveRow
            .opacity(forced == .disabled ? 0.45 : 1)
            .overlay {
                if forced == .focused {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerSelection)
                        .strokeBorder(MuesliTheme.accentText, lineWidth: rem(2))
                        .allowsHitTesting(false)
                }
            }
            .accessibilityElement(children: avatars == nil ? .combine : .contain)
    }

    @ViewBuilder
    private var interactiveRow: some View {
        if isInteractive {
            rowContent
                .contentShape(Rectangle())
                .onTapGesture(count: 2, perform: onActivate)
                .simultaneousGesture(TapGesture().onEnded { onSelect() })
                .onHover { isHovering = $0 }
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction(.default, onActivate)
                .accessibilityHint(accessibilityHint)
        } else {
            rowContent
        }
    }

    private var rowContent: some View {
        HStack(spacing: MuesliTheme.spacing10) {
            if let leadingText {
                Text(leadingText)
                    .font(MuesliTheme.caption())
                    .monospacedDigit()
                    .foregroundStyle(MuesliTheme.listAsh)
                    .lineLimit(1)
                    .frame(width: rem(MuesliListMetrics.leadingTextWidth), alignment: .leading)
            }
            if let icon {
                iconView(icon)
            }
            if let metaLine, !metaLine.isEmpty {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                    titleText(String(title))
                        .font(MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: titleWeight))
                        .foregroundStyle(titleInk)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    metaText(metaLine)
                        .font(MuesliTheme.metadata())
                        .foregroundStyle(MuesliTheme.listAsh)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            } else if let subtitleLine {
                // The title claims its width first in the title-first form, so the faces collapse
                // and the secondary accessories give way before the title truncates.
                stackedTitle(String(title), subtitle: subtitleLine)
                    .layoutPriority(2)
            } else if (subtitleBelowTitle || stacksSubtitle), let subtitle, !subtitle.isEmpty {
                VStack(alignment: .leading, spacing: stacksSubtitle ? MuesliTheme.spacing2 : 0) {
                    let size = stacksSubtitle
                        ? MuesliListMetrics.stackedTitleSize
                        : (titleColumnWidth == nil ? MuesliListMetrics.titleSize : MuesliListMetrics.titleColumnSize)
                    titleText(String(title), size: size)
                        .font(MuesliTheme.font(size: size, weight: titleWeight))
                        .foregroundStyle(titleInk)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(width: titleColumnWidth, alignment: .leading)
                    subtitleText(subtitle, font: MuesliTheme.metadata())
                        .font(MuesliTheme.metadata())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .layoutPriority(stacksSubtitle ? 2 : 0)
            } else {
                titleText(String(title), size: titleColumnWidth == nil ? MuesliListMetrics.titleSize : MuesliListMetrics.titleColumnSize)
                    .font(MuesliTheme.font(size: titleColumnWidth == nil ? MuesliListMetrics.titleSize : MuesliListMetrics.titleColumnSize,
                                          weight: titleWeight))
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
            HStack(spacing: MuesliTheme.spacing8) {
                ForEach(accessories.filter { !$0.isMeter && (avatars == nil || !$0.isClockOrDuration) }, id: \.self) { accessory in
                    accessoryView(accessory)
                }
                avatars
                ForEach(Array((avatars == nil ? [] : accessories.filter { !$0.isMeter && $0.isClockOrDuration }).enumerated()), id: \.offset) { _, accessory in
                    accessoryView(accessory)
                }
            }
            // The single-line row keeps its accessories at their full width. The title-first
            // row leaves the trailing stack flexible so the avatar stack can collapse to its
            // count and the remaining accessories can yield to the higher-priority title.
            .fixedSize(horizontal: subtitleLine == nil, vertical: false)
            .layoutPriority(1)
        }
        .padding(.horizontal, MuesliTheme.spacing10)
        .padding(.vertical, metaLine == nil ? 0 : MuesliTheme.spacing4)
        .frame(maxWidth: .infinity,
               minHeight: rem(rowHeight ?? ((avatars == nil && subtitleLine == nil) ? MuesliListMetrics.rowHeight : MuesliListMetrics.avatarRowHeight)),
               alignment: .leading)
        .background(MuesliSelectionPlate(isSelected: showsSelected, isHovering: showsHovering, radius: rem(7)))
    }

    private var setupContainsAction: Bool {
        if trailing != nil { return true }
        return accessories.contains {
            if case .action = $0 { return true }
            return false
        }
    }

    @ViewBuilder
    private var setupRow: some View {
        if setupContainsAction {
            setupContent.accessibilityElement(children: .contain)
        } else {
            setupContent.accessibilityElement(children: .combine)
        }
    }

    private var setupContent: some View {
        HStack(alignment: .center, spacing: rem(MuesliListMetrics.setupSpacing)) {
            if let icon {
                setupIconView(icon)
            }
            VStack(alignment: .leading, spacing: rem(MuesliListMetrics.setupTextSpacing)) {
                Text(title)
                    .font(MuesliTheme.calloutSemibold())
                    .foregroundStyle(titleInk)
                    .lineLimit(1)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(MuesliTheme.font(size: MuesliListMetrics.setupSubtitleSize))
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: rem(MuesliListMetrics.setupAccessorySpacing))
            if let trailing {
                trailing
            } else {
                HStack(spacing: rem(MuesliListMetrics.setupAccessorySpacing)) {
                    ForEach(accessories, id: \.self) { accessory in
                        setupAccessoryView(accessory)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, rem(MuesliListMetrics.setupHorizontalPadding))
        .frame(maxWidth: .infinity, minHeight: rem(MuesliListMetrics.setupRowHeight), alignment: .leading)
    }

    @ViewBuilder
    private func setupIconView(_ icon: MuesliListIcon) -> some View {
        switch icon {
        case .symbol(let name):
            MuesliStoredIcon(symbol: name, size: MuesliTheme.glyphLarge)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: MuesliTheme.glyphLarge, height: MuesliTheme.glyphLarge)
                .accessibilityHidden(true)
        case .avatar(let name):
            MuesliAvatar(name: name)
        case .swatch:
            RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                .fill(MuesliTheme.listIron)
                .frame(width: MuesliTheme.glyphLarge, height: MuesliTheme.glyphLarge)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func setupAccessoryView(_ accessory: MuesliListAccessory) -> some View {
        switch accessory {
        case .status(let text, let symbol, let tone):
            setupStatusAccessory(text, symbol: symbol, tone: tone)
        case .action(let title):
            setupActionAccessory(title)
        case .hint(let text):
            setupHintAccessory(text)
        case .keyCap(let text):
            MuesliKeyCap(glyph: text, style: .chip)
        case .shortcut(let shortcut):
            MuesliShortcutHint(shortcut: shortcut, style: .chip, spaced: true)
        default:
            accessoryView(accessory)
        }
    }

    @ViewBuilder
    private func setupStatusAccessory(_ text: String, symbol: String?, tone: MuesliBadgeTone) -> some View {
        HStack(spacing: rem(MuesliListMetrics.setupStatusSpacing)) {
            if let symbol {
                MuesliStoredIcon(symbol: symbol, size: rem(MuesliListMetrics.setupStatusGlyphSize))
                    .foregroundStyle(Self.setupStatusColor(tone))
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(MuesliTheme.font(size: MuesliListMetrics.setupStatusSize,
                                      weight: tone == .success ? .semibold : .medium))
                .foregroundStyle(tone == .success ? MuesliTheme.successText : Self.setupStatusColor(tone))
                .lineLimit(1)
        }
    }

    private func setupActionAccessory(_ title: String) -> some View {
        Button {
            onAccessoryAction?()
        } label: {
            Text(title)
                .font(MuesliTheme.captionSemibold())
                .padding(.horizontal, MuesliTheme.spacing12)
                .frame(height: rem(MuesliListMetrics.setupActionHeight))
        }
        .buttonStyle(.muesli(.secondary))
        .fixedSize()
    }

    private func setupHintAccessory(_ text: String) -> some View {
        Text(text)
            .font(MuesliTheme.font(size: MuesliListMetrics.setupStatusSize, weight: .medium))
            .foregroundStyle(MuesliTheme.textSecondary)
            .lineLimit(1)
    }

    private static func setupStatusColor(_ tone: MuesliBadgeTone) -> Color {
        switch tone {
        case .success: return MuesliTheme.successText
        case .warning: return MuesliTheme.warningText
        case .destructive: return MuesliTheme.destructiveText
        case .accent: return MuesliTheme.accentText
        case .neutral: return MuesliTheme.listAsh
        }
    }

    private func titleText(_ title: String, size: CGFloat = MuesliListMetrics.titleSize) -> Text {
        guard !titleHighlights.isEmpty else { return Text(title) }
        return Text(MuesliSearchHighlightLogic.attributed(
            title, terms: titleHighlights,
            font: MuesliTheme.font(size: size, weight: titleWeight)))
    }

    private func metaText(_ metaLine: String) -> Text {
        guard !metaLineHighlights.isEmpty else { return Text(metaLine) }
        return Text(MuesliSearchHighlightLogic.attributed(metaLine, terms: metaLineHighlights, font: MuesliTheme.metadata()))
    }

    /// The title-first stacked cell: the title keeps the whole first line and the secondary line
    /// carries the folder and the match count, so a long title never shrinks for metadata.
    private func stackedTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titleText(title)
                .font(MuesliTheme.font(size: MuesliListMetrics.titleSize, weight: titleWeight))
                .foregroundStyle(titleInk)
                .lineLimit(1)
                .truncationMode(.tail)
            stackedSubtitleText(subtitle)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }

    private func stackedSubtitleText(_ subtitle: String) -> Text {
        guard !subtitleLineHighlights.isEmpty else { return Text(subtitle) }
        return Text(MuesliSearchHighlightLogic.attributed(subtitle, terms: subtitleLineHighlights, font: MuesliTheme.metadata()))
    }

    private func subtitleText(_ subtitle: String, font: Font = MuesliTheme.callout()) -> Text {
        guard !subtitleHighlights.isEmpty else { return Text(subtitle) }
        return Text(MuesliSearchHighlightLogic.attributed(subtitle, terms: subtitleHighlights, font: font))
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
            RoundedRectangle(cornerRadius: MuesliTheme.cornerTiny)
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
        case .column(let text):
            Text(text)
                .font(MuesliTheme.metadata())
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.listAsh)
                .lineLimit(1)
                .frame(width: rem(MuesliListMetrics.trailingDateWidth), alignment: .trailing)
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
        case .status(let text, let symbol, let tone):
            setupStatusAccessory(text, symbol: symbol, tone: tone)
        case .action(let title):
            setupActionAccessory(title)
        case .hint(let text):
            setupHintAccessory(text)
        case .keyCap(let text):
            MuesliKeyCap(glyph: text, style: .chip)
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
