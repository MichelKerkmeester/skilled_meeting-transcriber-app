// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Action Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
import SwiftUI

// MARK: - 0. ACTION BAR PLACEMENT
/// Where a list-style bar sits on its surface. A page carries it as its first header row, so the
/// selected item's actions read before the content. A floating panel, a document page and a
/// history column keep it as their foot.
enum MuesliActionBarPlacement: Equatable {
    /// The page's first row on the page surface. It draws no rule of its own, so it joins the
    /// page header beneath it as one header block instead of a second stacked bar.
    case header
    /// The page's only header row, on a page with no header of its own, so it closes the block
    /// with its own rule along the bottom edge.
    case headerWithRule
    /// The raised foot of a panel or document, with its rule along the top edge.
    case footer

    /// The edge that carries the bar's hairline, or nil when the next header row supplies it.
    var ruleEdge: VerticalEdge? {
        switch self {
        case .header: return nil
        case .headerWithRule: return .bottom
        case .footer: return .top
        }
    }

    var isHeader: Bool { self != .footer }

    /// The fill: the page surface for a header, so it never reads as separate chrome, and the
    /// raised surface for a foot.
    var fill: Color { isHeader ? MuesliTheme.backgroundBase : MuesliTheme.backgroundRaised }
}

// MARK: - 1. ACTION BAR
/// The header row of a list screen: a count, a title or a toast on the left, as Raycast draws
/// it; on the right an optional second action, the selected item's primary action with its
/// return key, Ask and Actions. `title` names the screen to VoiceOver; `detail`, when given, is
/// the visible label in its place, such as "9 meetings". The label uses the secondary heading
/// role so it never outgrows the page's own header at any zoom.
struct MuesliActionBar: View {
    enum Style: Equatable {
        case list, setup
    }

    enum SetupMetrics {
        static let barHeight: CGFloat = 71
        static let horizontalPadding: CGFloat = 32
        static let spacing: CGFloat = 12
        static let quietSpacing: CGFloat = 8
        static let controlHeight: CGFloat = 32
        static let buttonTextSize: CGFloat = 13
        static let quietTextSize: CGFloat = 13
        static let backArrowSize: CGFloat = 15
        static let forwardArrowSize: CGFloat = 16
        static let arrowSpacing: CGFloat = 8
    }

    let title: String
    var detail: String? = nil
    /// An optional leading glyph beside the detail line, such as a lock before a privacy note.
    var detailSymbol: AIIconName? = nil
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
    /// A local saved status after the title, such as "Saved on this Mac" with its check glyph.
    var savedStatus: String? = nil
    /// False while the saved status still says saving, so the check glyph follows the readback.
    var savedStatusShowsCheck = true
    /// The ink of the standing key hint, primary when the hint is the footer's main copying action.
    var hintInk: Color = MuesliTheme.textTertiary
    var primaryLabel: String? = nil
    var onPrimary: () -> Void = {}
    /// The key cap beside the primary action: Return for editing lists, Command-S in Preview.
    var primaryShortcut: MuesliShortcut = .returnKey
    /// Draws an Escape cancel hint beside the primary action, as an editing bar does.
    var primaryEscapeHint = false
    /// Lets the secondary action give way first when the bar runs out of room, before the
    /// primary action, Ask or Actions do.
    var dropsSecondaryWhenTight = false
    var onAsk: (() -> Void)? = nil
    var onActions: () -> Void = {}
    /// A panel of its own names Escape last, "Close esc", as Raycast's window does.
    var onClose: (() -> Void)? = nil
    /// The word before the Escape key cap, "Close" unless a screen names it otherwise.
    var closeLabel = "Close"
    /// The key cap beside Actions. A screen that is capturing keys passes nil, since pressing
    /// the named key would be captured instead of opening the panel.
    var actionsShortcut: MuesliShortcut? = MuesliShortcut("k", .command)
    var style: Style = .list
    /// A page header by default. Panels, document pages and history columns pass `.footer`.
    var placement: MuesliActionBarPlacement = .header
    var setupLeadingLabel: String? = nil
    var setupLeadingShowsArrow = true
    var setupLeadingEnabled = true
    var onSetupLeading: () -> Void = {}
    var setupQuietLabel: String? = nil
    var setupQuietEnabled = true
    var onSetupQuiet: () -> Void = {}
    var setupPrimaryLabel: String? = nil
    var setupPrimaryShowsArrow = true
    var setupPrimaryEnabled = true
    var onSetupPrimary: () -> Void = {}

    static let height: CGFloat = 38

    /// The row already offers playback and Actions includes Ask, so these shortcuts can give
    /// way before the bar forces the last table column offscreen.
    var allowsCompactActions = false
    /// The bar height in unzoomed points. The chat history footer keeps its compact 36 point bar.
    var barHeight: CGFloat = MuesliActionBar.height

    @ViewBuilder
    var body: some View {
        if style == .setup {
            setupBar
        } else if allowsCompactActions || dropsSecondaryWhenTight {
            ViewThatFits(in: .horizontal) {
                bar(compact: false)
                bar(compact: true)
            }
        } else {
            bar(compact: false)
        }
    }

    private var setupBar: some View {
        HStack(spacing: rem(SetupMetrics.spacing)) {
            if let setupLeadingLabel {
                Button(action: onSetupLeading) {
                    HStack(spacing: rem(SetupMetrics.arrowSpacing)) {
                        if setupLeadingShowsArrow {
                            MuesliIcon(.arrowLeft, size: rem(SetupMetrics.backArrowSize))
                                .foregroundStyle(MuesliTheme.textSecondary)
                        }
                        Text(setupLeadingLabel)
                            .font(MuesliTheme.font(size: SetupMetrics.buttonTextSize, weight: .semibold))
                    }
                    .padding(.horizontal, MuesliTheme.spacing12)
                    .frame(height: rem(SetupMetrics.controlHeight))
                }
                .buttonStyle(.muesli(.secondary))
                .disabled(!setupLeadingEnabled)
            }
            Spacer(minLength: 0)
            if setupQuietLabel != nil || setupPrimaryLabel != nil {
                HStack(spacing: rem(SetupMetrics.quietSpacing)) {
                    if let setupQuietLabel {
                        Button(action: onSetupQuiet) {
                            Text(setupQuietLabel)
                                .font(MuesliTheme.font(size: SetupMetrics.quietTextSize, weight: .medium))
                                .foregroundStyle(MuesliTheme.textSecondary)
                                .frame(minHeight: rem(SetupMetrics.controlHeight))
                        }
                        .buttonStyle(.muesli(.quiet))
                        .disabled(!setupQuietEnabled)
                    }
                    if let setupPrimaryLabel {
                        Button(action: onSetupPrimary) {
                            HStack(spacing: rem(SetupMetrics.arrowSpacing)) {
                                Text(setupPrimaryLabel)
                                    .font(MuesliTheme.font(size: SetupMetrics.buttonTextSize, weight: .semibold))
                                if setupPrimaryShowsArrow {
                                    MuesliIcon(.arrowRight, size: rem(SetupMetrics.forwardArrowSize))
                                }
                            }
                            .padding(.horizontal, MuesliTheme.spacing12)
                            .frame(height: rem(SetupMetrics.controlHeight))
                        }
                        .buttonStyle(.muesli(.primary))
                        .disabled(!setupPrimaryEnabled)
                    }
                }
            }
        }
        .padding(.horizontal, rem(SetupMetrics.horizontalPadding))
        .frame(height: rem(SetupMetrics.barHeight))
        .frame(maxWidth: .infinity)
        .background(MuesliTheme.backgroundRaised)
        .overlay(alignment: .top) {
            Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliTheme.hairline).allowsHitTesting(false)
        }
    }

    private func bar(compact: Bool) -> some View {
        HStack(spacing: MuesliTheme.spacing10) {
            if toast == nil, let notice {
                notice
                    .layoutPriority(-1)
            } else if let toast {
                MuesliNotice(style: .info, presentation: .toast, message: toast,
                             actionTitle: toastActionLabel,
                             action: toastActionLabel == nil ? nil : onToastAction)
            } else {
                HStack(spacing: MuesliTheme.spacing6) {
                    if let detailSymbol {
                        MuesliIcon(detailSymbol, size: MuesliTheme.glyphSmall)
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .accessibilityHidden(true)
                    }
                    Text(detail ?? title)
                        .font(MuesliTheme.calloutSemibold())
                        .foregroundStyle(MuesliTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .accessibilityLabel(detail.map { "\(title), \($0)" } ?? title)
                    if let savedStatus {
                        HStack(spacing: rem(MuesliTheme.spacing4)) {
                            if savedStatusShowsCheck {
                                MuesliIcon(.check, size: rem(NotesEditorMetrics.savedStatusGlyphSize))
                                    .foregroundStyle(MuesliTheme.textTertiary)
                            }
                            Text(savedStatus)
                                .font(MuesliTheme.font(size: NotesEditorMetrics.savedStatusSize))
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .lineLimit(1)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(savedStatus)
                        .accessibilityIdentifier("action-bar-saved-status")
                    }
                }
            }
            Spacer(minLength: rem(8))
            if !compact, let hintLabel, let hintShortcut {
                barButton(hintLabel, shortcut: hintShortcut, ink: hintInk, action: onHint)
                barDivider
            }
            if !(compact && dropsSecondaryWhenTight), let secondaryLabel, let secondaryShortcut {
                barButton(secondaryLabel, shortcut: secondaryShortcut, ink: MuesliTheme.textTertiary, action: onSecondary)
                barDivider
            }
            if let primaryLabel {
                barButton(primaryLabel, shortcut: primaryShortcut, ink: MuesliTheme.textPrimary, action: onPrimary)
                if primaryEscapeHint {
                    MuesliShortcutHint(shortcut: .escape)
                        .padding(.trailing, MuesliTheme.spacing4)
                }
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
        .padding(.leading, MuesliTheme.spacing12)
        .padding(.trailing, MuesliTheme.spacing6)
        .frame(height: rem(barHeight))
        .frame(maxWidth: .infinity)
        .background(placement.fill)
        .overlay(alignment: placement.ruleEdge == .bottom ? .bottom : .top) {
            if placement.ruleEdge != nil {
                Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliTheme.hairline).allowsHitTesting(false)
            }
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
            HStack(spacing: MuesliTheme.spacing6) {
                Text(label)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(ink)
                    .lineLimit(1)
                if let shortcut {
                    MuesliShortcutHint(shortcut: shortcut)
                }
            }
            .padding(.horizontal, MuesliTheme.spacing4)
            .frame(minHeight: rem(28))
            .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .fixedSize()
        .accessibilityLabel(shortcut.map { "\(label), \($0.label)" } ?? label)
    }
}
