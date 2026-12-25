// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Action Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI

// MARK: - 0. ACTION BAR PLACEMENT
/// Where a list-style bar sits on its surface. A list page and a document page carry it as a header
/// row, so the actions read before the content. Only a floating panel and a history column keep it
/// as their foot.
enum TranscriberActionBarPlacement: Equatable {
    /// The page's first row on the page surface. It draws no rule of its own, so it joins the
    /// page header beneath it as one header block instead of a second stacked bar.
    case header
    /// The page's only header row, on a page with no header of its own, so it closes the block
    /// with its own rule along the bottom edge.
    case headerWithRule
    /// The raised foot of a floating panel or a history column, with its rule along the top edge.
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
    var fill: Color { isHeader ? TranscriberTheme.backgroundBase : TranscriberTheme.backgroundRaised }
}

// MARK: - 0b. EDIT SESSION
/// One open draft as the page header shows it: what it edits, whether it differs from the saved
/// copy, how many problems block Save and whether Save may run. A page hands one to its bar while
/// a draft is open, and the bar draws Cancel with Escape and Save with Command-S in place of the
/// item actions, so an edit on any page finishes in the same two buttons.
struct TranscriberEditSession: Equatable {
    enum Status: Equatable {
        /// Open and still equal to the saved copy, so Save stays disabled.
        case editing
        /// Differs from the saved copy.
        case unsaved
        /// Written and waiting for the local readback, so both buttons hold.
        case saving
    }

    /// The edited item and field after the page scope, such as "Otis Reed · Email". A page whose
    /// whole surface is the draft passes nil and only the status follows the scope.
    var context: String? = nil
    var status: Status
    var errorCount: Int = 0
    /// False while the draft fails a check other than a counted error, such as a blank name.
    var isValid = true
    /// False on a page that knows Cancel would undo and close nothing, so the button rests.
    var hasSomethingToCancel = true

    static let saveShortcut = TranscriberShortcut("s", .command)

    /// The status word after the scope. A clean draft with no context says nothing, since the
    /// open editor already shows it is being edited.
    var statusLabel: String? {
        switch status {
        case .editing: return context == nil ? nil : "Editing"
        case .unsaved: return "Unsaved"
        case .saving: return "Saving…"
        }
    }

    var errorLabel: String? {
        switch errorCount {
        case 0: return nil
        case 1: return "1 error"
        default: return "\(errorCount) errors"
        }
    }

    var canSave: Bool { status == .unsaved && errorCount == 0 && isValid }
    var canCancel: Bool { hasSomethingToCancel && status != .saving }

    /// Unsaved work carries an amber dot and amber word on every page. The word says it too, so
    /// the colour is never the only sign.
    var showsStatusDot: Bool { status == .unsaved }
    var statusInk: Color { status == .unsaved ? TranscriberTheme.warningText : TranscriberTheme.textTertiary }

    /// The session for a draft compared against its saved copy.
    static func draft(context: String? = nil, isDirty: Bool, isSaving: Bool = false,
                      errorCount: Int = 0, isValid: Bool = true,
                      hasSomethingToCancel: Bool = true) -> TranscriberEditSession {
        TranscriberEditSession(context: context,
                               status: isSaving ? .saving : (isDirty ? .unsaved : .editing),
                               errorCount: errorCount, isValid: isValid,
                               hasSomethingToCancel: hasSomethingToCancel)
    }
}

// MARK: - 0c. BAR PARTS A PAGE HANDS OVER
/// Undo and Redo of a page's text, drawn as two bare glyphs after the saved status. A glyph
/// dims while there is no step for it, and never leaves its place.
struct TranscriberActionBarHistory {
    var canUndo: Bool
    var canRedo: Bool
    var onUndo: () -> Void
    var onRedo: () -> Void

    static let undoShortcut = TranscriberShortcut("z", .command)
    static let redoShortcut = TranscriberShortcut("z", [.command, .shift])
}

/// The one action control that carries a picture's keyboard ring. A forced focus on the whole
/// bar rings this slot alone, since keyboard focus in the app is one control at a time.
enum TranscriberActionBarFocusedSlot: Hashable {
    case hint, secondary, primary, pageAction, ask, actions, close, cancel, save
    case item(String)
}

/// One action on marked items, such as Delete… on three marked words. A bar that carries these
/// never sends one to the Actions panel for room: it takes a second line instead.
struct TranscriberActionBarItem: Identifiable {
    enum Kind: Equatable {
        /// Quiet words in the secondary ink, such as Clear.
        case quiet
        /// Quiet words in white, for what the marked items are there for.
        case leading
        /// Coral words in a border.
        case destructive
    }

    let id: String
    let label: String
    var kind: Kind = .leading
    var shortcut: TranscriberShortcut? = nil
    /// The full sentence for VoiceOver, since the drawn words leave the count to the bar.
    var spoken: String? = nil
    var help: String? = nil
    var isEnabled = true
    /// Choices the action opens under itself. With them `action` never runs, and `shortcut` names
    /// a key the page answers by opening them.
    var choices: [TranscriberActionSection] = []
    var action: () -> Void = {}
}

// MARK: - 1. ACTION BAR
/// The header row of a page: its glyph, its name and a count on the left, or a toast in their
/// place, and on the right the page's own actions, a divider, Ask and Actions. `detail` stands
/// after the name in a header. In a footer, which belongs to a surface that names itself, it
/// stands in place of the name, such as "12 results". The label uses the secondary heading role
/// so it never outgrows the page's own header at any zoom.
struct TranscriberActionBar: View {
    enum Style: Equatable {
        case list, setup
    }

    /// How loud the primary action reads: a quiet label beside its key cap on a list, or the
    /// filled button when it is the one thing an empty page asks for.
    enum PrimaryProminence: Equatable {
        case quiet, filled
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
    /// The selected item after the title and a divider, such as the starter a page shows. The
    /// title stays visible, so the page keeps its name while an item is open.
    var context: String? = nil
    /// The leading glyph of a bar without a `titleSymbol`.
    var detailSymbol: TranscriberPhosphorName? = nil
    /// The page's own glyph before the title. It stays in every form of the bar, also while a
    /// count, a context or an open draft stands beside the title.
    var titleSymbol: TranscriberPhosphorName? = nil
    /// True while the name says that something is still running. It shimmers where the name always
    /// stands, so the glyph and the first letter do not move when the work starts or ends.
    var shimmersTitle = false
    var toast: String? = nil
    var toastActionLabel: String? = nil
    var onToastAction: () -> Void = {}
    /// A standing invitation with its own buttons, shown after the page label while no toast
    /// shows. It is the first thing a narrow header gives up.
    var notice: AnyView? = nil
    /// A standing key hint the screen offers before its item actions, such as a label and its key.
    /// Without a key it keeps its word and draws no cap, as while a recorder would swallow it.
    var hintLabel: String? = nil
    var hintShortcut: TranscriberShortcut? = nil
    var onHint: () -> Void = {}
    /// The second action. It shows whenever it has a label, with a key cap only when it has a key.
    var secondaryLabel: String? = nil
    var secondaryShortcut: TranscriberShortcut? = nil
    /// False while the second action has nothing to act on, such as Move without a selected
    /// meeting. The words stay in their place and dim, so the bar never shifts under the pointer.
    var secondaryEnabled = true
    var onSecondary: () -> Void = {}
    /// Actions on marked items, in place of the hint, secondary, primary and page actions. The
    /// `context` says how many are marked and stays with them.
    var itemActions: [TranscriberActionBarItem] = []
    /// A local saved status after the title, such as "Saved on this Mac" with its check glyph.
    var savedStatus: String? = nil
    /// False while the saved status still says saving, so the check glyph follows the readback.
    var savedStatusShowsCheck = true
    /// Undo and Redo after the saved status, on a page whose text records its steps.
    var history: TranscriberActionBarHistory? = nil
    /// The ink of the standing key hint, primary when the hint is the bar's main copying action.
    var hintInk: Color = TranscriberTheme.textSecondary
    /// The page's own creation action, drawn filled before Ask, such as Edit widgets. It
    /// is the one filled control in the bar, so a page passes it only for its main way in.
    var pageActionLabel: String? = nil
    var pageActionSymbol: TranscriberPhosphorName = .plus
    /// Bordered for a page whose empty state already holds the filled button.
    var pageActionKind: TranscriberButtonStyle.Kind = .primary
    /// False while the page has nothing for the action to act on, so the button stays visible but inert.
    var pageActionEnabled = true
    /// What the action does, for a page whose button needs more words than its label.
    var pageActionHelp = ""
    var onPageAction: () -> Void = {}
    var primaryLabel: String? = nil
    var onPrimary: () -> Void = {}
    /// False while the primary action has nothing to act on, so the button stays visible but inert.
    var primaryEnabled = true
    /// The key cap beside the primary action: Return for editing lists, Command-S in Preview,
    /// or nil for a button that names no key.
    var primaryShortcut: TranscriberShortcut? = .returnKey
    var primaryProminence: PrimaryProminence = .quiet
    /// Kept for a caller that orients an edit. The bar never draws a bare Escape key cap: an
    /// open draft draws Cancel with its Escape word in `editButtons`.
    var primaryEscapeHint = false
    var onAsk: (() -> Void)? = nil
    /// False while the screen cannot open Chat, such as while it records a key. Ask stays in its
    /// place and dims, so the bar never shifts under the pointer.
    var askEnabled = true
    var onActions: () -> Void = {}
    /// False for the bar of a section inside a page whose own header carries the one Actions
    /// button. The section's direct actions stay on its bar and join the page's panel.
    var showsActions = true
    /// A panel of its own names Escape last, "Close esc", as Raycast's window does.
    var onClose: (() -> Void)? = nil
    /// The word before the Escape key cap, "Close" unless a screen names it otherwise.
    var closeLabel = "Close"
    /// The key cap beside Actions. A screen that is capturing keys passes nil, since pressing
    /// the named key would be captured instead of opening the panel.
    var actionsShortcut: TranscriberShortcut? = TranscriberShortcut("k", .command)
    var style: Style = .list
    /// A page header by default, on list and document pages alike. Only floating panels and history
    /// columns pass `.footer`.
    var placement: TranscriberActionBarPlacement = .header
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
    var setupPrimaryKind: TranscriberButtonStyle.Kind = .primary
    /// Lets Return run the setup button, with no key cap drawn beside it.
    var setupPrimaryIsDefault = false
    /// An open draft. While set, the bar shows the draft status after the title and Cancel and
    /// Save in place of the hint, secondary and primary actions.
    var editSession: TranscriberEditSession? = nil
    var onSave: () -> Void = {}
    var onCancel: () -> Void = {}
    /// Reveals and focuses the first problem when the error count is pressed.
    var onShowError: () -> Void = {}
    /// Picks the one action a picture's forced focus rings. Nil rings the main action.
    var pictureFocusedSlot: TranscriberActionBarFocusedSlot? = nil

    static let height: CGFloat = 38

    /// The bar's own small lengths, in unzoomed points.
    private enum Metrics {
        static let statusDotSize: CGFloat = 6
        /// The rule between the page name and what stands beside it.
        static let contextRuleHeight: CGFloat = 12
        /// The rule between the page's own actions and the shared ones.
        static let actionRuleHeight: CGFloat = 16
    }

    /// One line of a two-line bar. The label line and the action line have the bar's own height,
    /// so each extra line adds 38 points.
    static let editLabelLineHeight: CGFloat = 38

    /// How much a bar draws. It gives up its extras one at a time, in the order of these cases,
    /// before the page's name is cut. The name with its glyph, the primary action and Actions
    /// always stay.
    private enum Room: Int, CaseIterable {
        case full
        case withoutNotice
        case withoutHint
        case withoutKeyCaps
        case withoutSecondary
        /// An open draft drops the item's name whole and keeps the field, as "Name".
        case compactContext
        /// The plain title alone: no count, detail, context or "Settings / " crumb beside it.
        case nameOnly
        /// Only a header with no room for Ask beside the main action and Actions gives it up.
        case withoutAsk

        var showsNotice: Bool { self == .full }
        var showsHint: Bool { rawValue < Room.withoutHint.rawValue }
        var showsKeyCaps: Bool { rawValue < Room.withoutKeyCaps.rawValue }
        var showsSecondary: Bool { rawValue < Room.withoutSecondary.rawValue }
        var showsContext: Bool { rawValue < Room.nameOnly.rawValue }
        var showsFullEditContext: Bool { rawValue < Room.compactContext.rawValue }
        var showsNamePrefix: Bool { rawValue < Room.nameOnly.rawValue }
        var showsAsk: Bool { self != .withoutAsk }
    }

    /// The bar height in unzoomed points. The chat history footer keeps its compact 36 point bar.
    var barHeight: CGFloat = TranscriberActionBar.height

    @ViewBuilder
    var body: some View {
        if style == .setup {
            setupBar
        } else if placement.isHeader, editSession != nil || !itemActions.isEmpty {
            // Cancel, Save and the status, or the actions on marked items, all have to stay in
            // sight, so a bar that outgrows one line takes a second instead of dropping one.
            ViewThatFits(in: .horizontal) {
                bar(.full)
                bar(.withoutHint)
                bar(.withoutKeyCaps)
                pinnedTwoLineBar
            }
        } else if placement.isHeader {
            ViewThatFits(in: .horizontal) {
                bar(.full)
                bar(.withoutNotice)
                bar(.withoutHint)
                bar(.withoutKeyCaps)
                bar(.withoutSecondary)
                bar(.nameOnly)
                // Ask leaves last: the actions take a second line with it before any form drops it.
                // That line has room of its own, so the second action comes back where it fits.
                twoLineBar(.nameOnly, showsSecondary: true)
                twoLineBar(.nameOnly)
                bar(.withoutAsk)
                // The last form keeps the page name, main action and Actions on two lines.
                twoLineBar(.nameOnly, showsAsk: false)
            }
        } else {
            ViewThatFits(in: .horizontal) {
                bar(.full)
                bar(.withoutHint)
                bar(.withoutKeyCaps)
                bar(.withoutSecondary)
                bar(.nameOnly)
            }
        }
    }

    private var setupBar: some View {
        HStack(spacing: rem(SetupMetrics.spacing)) {
            if let setupLeadingLabel {
                Button(action: onSetupLeading) {
                    HStack(spacing: rem(SetupMetrics.arrowSpacing)) {
                        if setupLeadingShowsArrow {
                            TranscriberIcon(.arrowLeft, size: rem(SetupMetrics.backArrowSize))
                                .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        Text(setupLeadingLabel)
                            .font(TranscriberTheme.font(size: SetupMetrics.buttonTextSize, weight: .semibold))
                    }
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .frame(height: rem(SetupMetrics.controlHeight))
                }
                .buttonStyle(.transcriber(.secondary, shape: .rounded(TranscriberTheme.cornerMedium)))
                .disabled(!setupLeadingEnabled)
            }
            Spacer(minLength: 0)
            if setupQuietLabel != nil || setupPrimaryLabel != nil {
                HStack(spacing: rem(SetupMetrics.quietSpacing)) {
                    if let setupQuietLabel {
                        Button(action: onSetupQuiet) {
                            Text(setupQuietLabel)
                                .font(TranscriberTheme.font(size: SetupMetrics.quietTextSize, weight: .medium))
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .frame(minHeight: rem(SetupMetrics.controlHeight))
                        }
                        .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerMedium)))
                        .disabled(!setupQuietEnabled)
                    }
                    if let setupPrimaryLabel {
                        Button(action: onSetupPrimary) {
                            HStack(spacing: rem(SetupMetrics.arrowSpacing)) {
                                Text(setupPrimaryLabel)
                                    .font(TranscriberTheme.font(size: SetupMetrics.buttonTextSize, weight: .semibold))
                                if setupPrimaryShowsArrow {
                                    TranscriberIcon(.arrowRight, size: rem(SetupMetrics.forwardArrowSize))
                                }
                            }
                            .padding(.horizontal, TranscriberTheme.spacing12)
                            .frame(height: rem(SetupMetrics.controlHeight))
                        }
                        .buttonStyle(.transcriber(setupPrimaryKind, shape: .rounded(TranscriberTheme.cornerMedium)))
                        .keyboardShortcut(setupPrimaryIsDefault ? .defaultAction : nil)
                        .disabled(!setupPrimaryEnabled)
                    }
                }
            }
        }
        .padding(.horizontal, rem(SetupMetrics.horizontalPadding))
        .frame(height: rem(SetupMetrics.barHeight))
        .frame(maxWidth: .infinity)
        .background(TranscriberTheme.backgroundRaised)
        .overlay(alignment: .top) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline).allowsHitTesting(false)
        }
    }

    private func bar(_ room: Room, showsAsk: Bool = true) -> some View {
        surface {
            HStack(spacing: TranscriberTheme.spacing8) {
                leadingLabel(room)
                    .modifier(TranscriberActionBarLeadingFocus())
                // A footer stands in a narrow column, where a wider least gap would cost a key cap.
                Spacer(minLength: placement == .footer ? 0 : TranscriberTheme.spacing8)
                actions(room, showsAsk: showsAsk)
            }
            .frame(height: rem(barHeight))
        }
    }

    /// The bar on two lines as one candidate of a page's ladder: its label with the whole width, then
    /// the actions at the trailing edge. A line that does not fit moves the ladder on.
    /// `showsSecondary` keeps the second action in a room that would drop it from one line.
    private func twoLineBar(_ room: Room, showsAsk: Bool = true, showsSecondary: Bool = false) -> some View {
        surface {
            VStack(spacing: 0) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    leadingLabel(room)
                        .modifier(TranscriberActionBarLeadingFocus())
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: rem(Self.editLabelLineHeight))
                HStack(spacing: TranscriberTheme.spacing8) {
                    Spacer(minLength: 0)
                    actions(room, showsAsk: showsAsk, showsSecondary: showsSecondary)
                }
                .frame(height: rem(barHeight))
            }
        }
    }

    /// The two lines of a bar whose actions all have to stay. Each line picks its own form, so a
    /// label too wide for its line never costs the action line Ask.
    private var pinnedTwoLineBar: some View {
        surface {
            VStack(spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    // A key cap that has left one line does not come back on the second.
                    labelLine(.withoutKeyCaps)
                    // The item name goes whole first, then the page name is cut at its end.
                    labelLine(.compactContext, truncatesName: true)
                }
                .frame(height: rem(Self.editLabelLineHeight))
                ViewThatFits(in: .horizontal) {
                    actionLine(.withoutKeyCaps)
                    // Ask is the one thing this line can spare.
                    actionLine(.withoutKeyCaps, showsAsk: false)
                }
                .frame(height: rem(barHeight))
            }
        }
    }

    private func labelLine(_ room: Room, truncatesName: Bool = false) -> some View {
        leadingLabel(room, truncatesName: truncatesName)
            .modifier(TranscriberActionBarLeadingFocus())
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func actionLine(_ room: Room, showsAsk: Bool = true) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            actions(room, showsAsk: showsAsk)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    /// The bar's insets, fill and rule around its one or two lines.
    private func surface(@ViewBuilder _ lines: () -> some View) -> some View {
        lines()
            .padding(.leading, rem(TranscriberPageGrid.barTitleInset))
            .padding(.trailing, TranscriberTheme.spacing12)
            .frame(maxWidth: .infinity)
            // A header bar lets a press on its empty parts through to the strip that moves the window.
            .background(placement.fill.allowsHitTesting(!placement.isHeader))
            .overlay(alignment: placement.ruleEdge == .bottom ? .bottom : .top) {
                if placement.ruleEdge != nil {
                    Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline).allowsHitTesting(false)
                }
            }
    }

    /// What the bar says on its leading side: a toast, or the page label or open draft with the
    /// notice after it while there is room.
    @ViewBuilder
    private func leadingLabel(_ room: Room, truncatesName: Bool = false) -> some View {
        if let toast {
            TranscriberNotice(style: .info, presentation: .toast, message: toast,
                         actionTitle: toastActionLabel,
                         action: toastActionLabel == nil ? nil : onToastAction)
        } else {
            HStack(spacing: TranscriberTheme.spacing10) {
                pageLabel(room, truncatesName: truncatesName)
                if room.showsNotice, let notice {
                    notice
                        .layoutPriority(-1)
                }
            }
        }
    }

    /// What stands after the name, or nil when nothing does. A detail that only repeats the name
    /// says nothing new.
    private var aside: String? {
        let text = context ?? detail
        return text == title || text?.isEmpty == true ? nil : text
    }

    /// The label on the leading side, in one order on every page: glyph, name, a divider and the
    /// count or the edited item, the draft status and its errors, the saved status, Undo and Redo.
    private func pageLabel(_ room: Room, truncatesName: Bool) -> some View {
        // A footer hangs on a surface that already names itself, so its detail is its label.
        let replacesTitle = !placement.isHeader && context == nil && editSession == nil && room.showsContext
        let name = replacesTitle ? detail ?? title : title
        // The page's own name stands whole, and only the "Settings / " crumb leaves ahead of it.
        // The one exception is a label line of its own that is still too narrow for it.
        let shownName = replacesTitle || room.showsNamePrefix ? name : Self.shortPageName(name)
        let beside: String? = {
            if let editSession {
                guard room.showsContext, let context = editSession.context else { return nil }
                return room.showsFullEditContext ? context : Self.compactEditContext(context)
            }
            if replacesTitle || !room.showsContext { return nil }
            return aside
        }()
        return HStack(spacing: TranscriberTheme.spacing8) {
            if let glyph = titleSymbol ?? detailSymbol {
                TranscriberIcon(glyph, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            // A page whose header below names it passes no title, and keeps no empty slot.
            if !name.isEmpty {
                Group {
                    if shimmersTitle {
                        // The secondary ink, since a light sweep does not show over white words.
                        TranscriberShimmer(shownName)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    } else {
                        Text(shownName)
                            .foregroundStyle(TranscriberTheme.textPrimary)
                    }
                }
                    .font(TranscriberTheme.calloutSemibold())
                    .lineLimit(1)
                    .fixedSize(horizontal: !truncatesName, vertical: false)
                    .accessibilityLabel(spokenName)
                    // A count the row has no room for is still read after the name.
                    .accessibilityValue(room.showsContext || editSession != nil ? "" : context ?? "")
                    .accessibilityAddTraits(.isHeader)
            }
            if let beside {
                Rectangle()
                    .fill(TranscriberTheme.listBorder)
                    .frame(width: TranscriberTheme.hairline, height: rem(Metrics.contextRuleHeight))
                    .accessibilityHidden(true)
                Text(beside)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    // The name already reads a detail aloud.
                    .accessibilityHidden(editSession == nil && context == nil)
            }
            if let editSession { draftStatus(editSession) }
            if let savedStatus { savedLabel(savedStatus) }
            if let history { historyButtons(history) }
        }
        .accessibilityElement(children: .contain)
    }

    /// The page's own name in the page bar, without a leading place crumb such as "Settings / ".
    private static func shortPageName(_ title: String) -> String {
        guard let range = title.range(of: " / ", options: .backwards) else { return title }
        let tail = String(title[range.upperBound...])
        return tail.isEmpty ? title : tail
    }

    /// An open draft's field alone when its item name no longer fits beside the page name.
    private static func compactEditContext(_ context: String) -> String {
        guard let range = context.range(of: " · ", options: .backwards) else { return context }
        let field = String(context[range.upperBound...])
        return field.isEmpty ? context : field
    }

    private var spokenName: String {
        guard editSession == nil, context == nil, let detail, detail != title, !detail.isEmpty else { return title }
        return title.isEmpty ? detail : "\(title), \(detail)"
    }

    private func savedLabel(_ status: String) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            if savedStatusShowsCheck {
                TranscriberIcon(.check, size: rem(NotesEditorMetrics.savedStatusGlyphSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            Text(status)
                .font(TranscriberTheme.font(size: NotesEditorMetrics.savedStatusSize))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(status)
        .accessibilityIdentifier("action-bar-saved-status")
    }

    private func historyButtons(_ history: TranscriberActionBarHistory) -> some View {
        // The gap keeps the two hit areas, which reach past the drawn squares, apart.
        HStack(spacing: TranscriberTheme.spacing6) {
            historyButton("Undo", shortcut: TranscriberActionBarHistory.undoShortcut, isEnabled: history.canUndo,
                          action: history.onUndo)
            historyButton("Redo", shortcut: TranscriberActionBarHistory.redoShortcut, isMirrored: true,
                          isEnabled: history.canRedo, action: history.onRedo)
        }
        .fixedSize()
    }

    private func historyButton(_ label: String, shortcut: TranscriberShortcut, isMirrored: Bool = false,
                               isEnabled: Bool, action: @escaping () -> Void) -> some View {
        let size = TranscriberControlSize.compact
        return Button(action: action) {
            TranscriberIcon(.arrowUUpLeft, size: rem(size.glyph))
                .scaleEffect(x: isMirrored ? -1 : 1)
                .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                .frame(width: rem(size.height), height: rem(size.height))
        }
        .buttonStyle(.transcriber(.quiet, size: size, disabledPlate: false, extendsHitArea: true))
        .disabled(!isEnabled)
        .help("\(label) (\(shortcut.label))")
        .accessibilityLabel("\(label), \(shortcut.label)")
    }

    /// The actions on the trailing side, as many as the room allows. One divider stands between
    /// the page's own actions and the ones every page shares.
    @ViewBuilder
    private func actions(_ room: Room, showsAsk: Bool = true, showsSecondary: Bool = false) -> some View {
        // A toast passes, so it never costs Ask its place.
        let hasAsk = showsAsk && (room.showsAsk || toast != nil) && onAsk != nil
        let keys = room.showsKeyCaps
        let drawsHint = room.showsHint && hintLabel != nil
        let drawsSecondary = (room.showsSecondary || showsSecondary) && secondaryLabel != nil
        let active = defaultFocusedSlot(room: room, showsAsk: showsAsk, drawsSecondary: drawsSecondary)
        let hasOwn = editSession != nil || !itemActions.isEmpty || drawsHint || drawsSecondary
            || primaryLabel != nil || pageActionLabel != nil
        if let editSession {
            editButtons(editSession, showsKeys: keys, active: active)
        } else if !itemActions.isEmpty {
            ForEach(itemActions) { itemButton($0, showsKey: keys, active: active) }
        } else {
            // The main action comes first on every page, so the first words of the row are the
            // white ones. The second action follows, and the key hint, which leaves first, is last.
            if let primaryLabel {
                primaryButton(primaryLabel, showsKeys: keys, active: active)
            }
            if drawsSecondary, let secondaryLabel {
                focusedSlot(.secondary, active: active) {
                    barButton(secondaryLabel, shortcut: secondaryShortcut, showsKey: keys,
                              ink: secondaryEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary,
                              action: onSecondary)
                        .disabled(!secondaryEnabled)
                }
            }
            if drawsHint, let hintLabel {
                focusedSlot(.hint, active: active) {
                    barButton(hintLabel, shortcut: hintShortcut, showsKey: keys, ink: hintInk, action: onHint)
                }
            }
            if let pageActionLabel {
                pageActionButton(pageActionLabel, active: active)
            }
        }
        if hasOwn, hasAsk || showsActions || onClose != nil { barDivider }
        // A footer's shared actions are chrome under the surface's own focused control, so a
        // picture's forced focus never plates them. A header's actions take the ring as before.
        let footerChrome = !placement.isHeader
        if hasAsk, let onAsk {
            focusedSlot(.ask, active: active) {
                barButton("Ask", shortcut: TranscriberShortcut("j", .command), showsKey: keys,
                          ink: askEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary,
                          action: onAsk)
                    .disabled(!askEnabled)
            }
        }
        if showsActions {
            focusedSlot(.actions, active: active,
                        ignoresForcedFocus: footerChrome && pictureFocusedSlot != .actions) {
                barButton("Actions", shortcut: actionsShortcut, showsKey: keys,
                          ink: TranscriberTheme.textSecondary, action: onActions)
            }
        }
        if let onClose {
            focusedSlot(.close, active: active, ignoresForcedFocus: footerChrome) {
                barButton(closeLabel, shortcut: .escape, showsKey: keys, ink: TranscriberTheme.textSecondary, action: onClose)
            }
        }
    }

    /// The control a forced focus rings: the main action unless the bar has none of its own.
    private func defaultFocusedSlot(room: Room, showsAsk: Bool,
                                    drawsSecondary: Bool) -> TranscriberActionBarFocusedSlot {
        if let pictureFocusedSlot { return pictureFocusedSlot }
        if !itemActions.isEmpty { return .item(itemActions[0].id) }
        if editSession != nil { return .save }
        if primaryLabel != nil { return .primary }
        if pageActionLabel != nil { return .pageAction }
        if drawsSecondary { return .secondary }
        if room.showsHint, hintLabel != nil { return .hint }
        if showsAsk, (room.showsAsk || toast != nil), onAsk != nil { return .ask }
        if showsActions { return .actions }
        if onClose != nil { return .close }
        return .actions
    }

    private func focusedSlot<Content: View>(_ slot: TranscriberActionBarFocusedSlot,
                                            active: TranscriberActionBarFocusedSlot,
                                            ignoresForcedFocus: Bool = false,
                                            @ViewBuilder _ content: () -> Content) -> some View {
        TranscriberActionBarSlotFocus(slot: slot, active: active, ignoresForcedFocus: ignoresForcedFocus, content: content())
    }

    private func primaryButton(_ label: String, showsKeys: Bool,
                               active: TranscriberActionBarFocusedSlot) -> some View {
        focusedSlot(.primary, active: active) {
            Group {
                if primaryProminence == .filled {
                    filledButton(label, shortcut: primaryShortcut, showsKey: showsKeys, isPrimary: true, action: onPrimary)
                } else {
                    barButton(label, shortcut: primaryShortcut, showsKey: showsKeys, ink: TranscriberTheme.textPrimary,
                              action: onPrimary)
                }
            }
            .disabled(!primaryEnabled)
        }
    }

    private func pageActionButton(_ label: String, active: TranscriberActionBarFocusedSlot) -> some View {
        focusedSlot(.pageAction, active: active) {
            Button(action: onPageAction) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(pageActionSymbol, size: TranscriberTheme.glyphSmall)
                        .accessibilityHidden(true)
                    Text(label)
                        .font(TranscriberTheme.captionMedium())
                        .lineLimit(1)
                }
                .padding(.horizontal, TranscriberTheme.spacing10)
            }
            .buttonStyle(.transcriber(pageActionKind, size: .regular))
            .fixedSize()
            .disabled(!pageActionEnabled)
            .help(pageActionHelp)
            .accessibilityLabel(label)
        }
    }

    /// One action on marked items. Its choices open in the Menu panel under it.
    private func itemButton(_ item: TranscriberActionBarItem, showsKey: Bool,
                            active: TranscriberActionBarFocusedSlot) -> some View {
        let ink = item.kind == .leading ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary
        let spoken = item.spoken ?? item.shortcut.map { "\(item.label), \($0.label)" } ?? item.label
        return focusedSlot(.item(item.id), active: active) {
            Group {
                if !item.choices.isEmpty {
                    TranscriberMenuTrigger(itemID: "action-bar.\(item.id)", title: spoken, sections: item.choices,
                                           keepsSectionTitles: true, help: item.help, variant: .list, face: .bare) {
                        HStack(spacing: TranscriberTheme.spacing4) {
                            let cap = showsKey ? item.shortcut : nil
                            TranscriberActionBarWords(label: item.label, shortcut: cap, ink: ink)
                            // The caret says the button opens where no key cap says how.
                            if cap == nil {
                                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                                    .foregroundStyle(TranscriberTheme.textSecondary)
                            }
                        }
                        .padding(.horizontal, TranscriberTheme.spacing4)
                        .frame(minHeight: rem(TranscriberControlSize.regular.height))
                    }
                } else if item.kind == .destructive {
                    Button(action: item.action) { TranscriberButtonLabel(item.label) }
                        .buttonStyle(.transcriber(.destructive, size: .regular))
                        .help(item.help ?? "")
                } else {
                    barButton(item.label, shortcut: item.shortcut, showsKey: showsKey, ink: ink, action: item.action)
                        .help(item.help ?? "")
                }
            }
            .fixedSize()
            .disabled(!item.isEnabled)
            .accessibilityLabel(spoken)
        }
    }

    /// The draft status and the error count, which are never cut.
    @ViewBuilder
    private func draftStatus(_ session: TranscriberEditSession) -> some View {
        if let status = session.statusLabel {
            HStack(spacing: TranscriberTheme.spacing4) {
                if session.showsStatusDot {
                    Circle()
                        .fill(session.statusInk)
                        .frame(width: rem(Metrics.statusDotSize), height: rem(Metrics.statusDotSize))
                        .accessibilityHidden(true)
                }
                Text(status)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(session.statusInk)
                    .lineLimit(1)
            }
            .fixedSize()
            .layoutPriority(1)
        }
        if let errorLabel = session.errorLabel {
            Button(action: onShowError) {
                HStack(spacing: TranscriberTheme.spacing4) {
                    TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall)
                    Text(errorLabel)
                        .font(TranscriberTheme.caption())
                        .lineLimit(1)
                    TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                }
                .foregroundStyle(TranscriberTheme.destructiveText)
                .padding(.horizontal, TranscriberTheme.spacing4)
                .frame(minHeight: rem(TranscriberControlSize.regular.height))
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .fixedSize()
            .layoutPriority(1)
            .help("Go to the first problem")
            .accessibilityLabel("\(errorLabel), go to the first problem")
        }
    }

    /// Cancel with Escape as a quiet action, then Save with Command-S as the one filled button,
    /// bordered and inert until the draft differs and passes its checks.
    private func editButtons(_ session: TranscriberEditSession, showsKeys: Bool,
                             active: TranscriberActionBarFocusedSlot) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            focusedSlot(.cancel, active: active) {
                barButton("Cancel", shortcut: .escape, showsKey: showsKeys, ink: TranscriberTheme.textSecondary,
                          action: onCancel)
                    .disabled(!session.canCancel)
            }
            focusedSlot(.save, active: active) {
                filledButton("Save", shortcut: TranscriberEditSession.saveShortcut, showsKey: showsKeys,
                             isPrimary: session.canSave, action: onSave)
                    .disabled(!session.canSave)
                    .accessibilityIdentifier("action-bar-save")
            }
        }
    }

    /// The bar's one boxed button, filled as a primary action or bordered while it has to wait.
    private func filledButton(_ label: String, shortcut: TranscriberShortcut?, showsKey: Bool, isPrimary: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: TranscriberTheme.spacing6) {
                Text(label)
                    .font(TranscriberTheme.captionMedium())
                    .lineLimit(1)
                if showsKey, let shortcut {
                    TranscriberActionBarKeyCap(shortcut: shortcut)
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing10)
        }
        .buttonStyle(.transcriber(isPrimary ? .primary : .secondary, size: .regular))
        .fixedSize()
        .accessibilityLabel(shortcut.map { "\(label), \($0.label)" } ?? label)
    }

    private var barDivider: some View {
        Rectangle()
            .fill(TranscriberTheme.listBorder)
            .frame(width: TranscriberTheme.hairline, height: rem(Metrics.actionRuleHeight))
            .accessibilityHidden(true)
    }

    /// `showsKey` false drops the key cap for room. VoiceOver still hears the key, which still works.
    private func barButton(_ label: String, shortcut: TranscriberShortcut?, showsKey: Bool = true, ink: Color,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberActionBarWords(label: label, shortcut: showsKey ? shortcut : nil, ink: ink)
                .padding(.horizontal, TranscriberTheme.spacing4)
                .frame(minHeight: rem(TranscriberControlSize.regular.height))
                .contentShape(Rectangle())
        }
        // A resting button is only its muted words: a plate would make it stand out more.
        .buttonStyle(.transcriber(.quiet, disabledPlate: false))
        .fixedSize()
        .accessibilityLabel(shortcut.map { "\(label), \($0.label)" } ?? label)
    }
}

// MARK: - 2. BAR BUTTON PARTS
/// Gives the forced focus of a picture to one slot of the bar. Other forced states keep reaching
/// every control, as hover, press and disabled are drawn for the whole row. A gallery that rings
/// every slot at once sets the render pin, which no keyboard focus can do.
private struct TranscriberActionBarSlotFocus<Content: View>: View {
    let slot: TranscriberActionBarFocusedSlot
    let active: TranscriberActionBarFocusedSlot
    /// True for the shared actions of a footer, which stay quiet under a picture's forced focus:
    /// the ring belongs to the control the surface itself focuses, not to the foot's chrome.
    var ignoresForcedFocus = false
    let content: Content
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.meetingPageRenderRingsAllBarSlots) private var ringsAllBarSlots

    private var resolved: TranscriberForcedInteractionState? {
        guard forced == .focused else { return forced }
        if ignoresForcedFocus { return nil }
        if ringsAllBarSlots { return .focused }
        return slot == active ? .focused : nil
    }

    var body: some View {
        content.environment(\.transcriberForcedInteractionState, resolved)
    }
}

/// Keeps a picture's forced focus off the leading label, its status and its history glyphs.
private struct TranscriberActionBarLeadingFocus: ViewModifier {
    @Environment(\.transcriberForcedInteractionState) private var forced

    func body(content: Content) -> some View {
        content.environment(\.transcriberForcedInteractionState, forced == .focused ? nil : forced)
    }
}

/// The words and key cap of a quiet bar button. They read the enabled state themselves, since an
/// ink set on the words wins over the button style's disabled one.
private struct TranscriberActionBarWords: View {
    let label: String
    let shortcut: TranscriberShortcut?
    let ink: Color
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            Text(label)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(isEnabled ? ink : TranscriberTheme.textTertiary)
                .lineLimit(1)
            if let shortcut {
                TranscriberActionBarKeyCap(shortcut: shortcut)
            }
        }
    }
}

/// A key cap inside a bar button, muted with the button. The cap has no disabled look of its own.
private struct TranscriberActionBarKeyCap: View {
    let shortcut: TranscriberShortcut
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    var body: some View {
        TranscriberShortcutHint(shortcut: shortcut)
            .opacity(isEnabled ? 1 : TranscriberTheme.disabledGraphic)
    }
}
